//! V2G Controller - Main control interface for bidirectional power flow
//!
//! This module provides the high-level API for controlling Vehicle-to-Grid operations

use pyo3::prelude::*;
use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use std::sync::{Arc, Mutex};

use crate::connection::{ConnectionState, TlsConfig, V2GConnection};
use crate::messages::{DynamicControlReq, PowerDeliveryMode, PowerDeliveryReq, PowerDeliveryRes};
use crate::session::{ChargingSession, SessionState};

/// V2G Operation mode
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[pyclass]
pub enum V2GMode {
    /// Standard charging only
    ChargingOnly,
    /// Bidirectional - manual control
    BidirectionalManual,
    /// Bidirectional - automatic frequency regulation
    FrequencyRegulation,
    /// Bidirectional - automatic arbitrage
    PriceArbitrage,
    /// Bidirectional - backup power for home
    BackupPower,
}

/// Grid condition for arbitrage decisions
#[derive(Debug, Clone, Serialize, Deserialize)]
#[pyclass]
pub struct GridCondition {
    #[pyo3(get, set)]
    pub frequency_hz: f64,
    #[pyo3(get, set)]
    pub voltage_v: f64,
    #[pyo3(get, set)]
    pub price_per_kwh: f64,
    #[pyo3(get, set)]
    pub carbon_intensity_g_per_kwh: f64,
    #[pyo3(get, set)]
    pub timestamp: i64,
}

#[pymethods]
impl GridCondition {
    #[new]
    pub fn new(frequency_hz: f64, voltage_v: f64, price_per_kwh: f64) -> Self {
        use std::time::{SystemTime, UNIX_EPOCH};
        Self {
            frequency_hz,
            voltage_v,
            price_per_kwh,
            carbon_intensity_g_per_kwh: 400.0, // Default US average
            timestamp: SystemTime::now()
                .duration_since(UNIX_EPOCH)
                .unwrap()
                .as_secs() as i64,
        }
    }

    /// Check if grid needs frequency support
    pub fn needs_frequency_support(&self) -> bool {
        (self.frequency_hz - 60.0).abs() > 0.02 // More than 20mHz deviation
    }

    /// Check if grid needs voltage support
    pub fn needs_voltage_support(&self) -> bool {
        self.voltage_v < 228.0 || self.voltage_v > 252.0 // ±5% of 240V nominal
    }

    /// Check if price is favorable for selling
    pub fn favorable_for_discharge(&self, threshold: f64) -> bool {
        self.price_per_kwh > threshold
    }

    /// Check if price is favorable for charging
    pub fn favorable_for_charge(&self, threshold: f64) -> bool {
        self.price_per_kwh < threshold
    }
}

/// Main V2G Controller
#[pyclass]
pub struct V2GController {
    #[pyo3(get)]
    mode: V2GMode,
    #[pyo3(get, set)]
    max_charge_power_kw: f64,
    #[pyo3(get, set)]
    max_discharge_power_kw: f64,
    #[pyo3(get, set)]
    min_soc_percent: f64,
    #[pyo3(get, set)]
    max_soc_percent: f64,
    #[pyo3(get, set)]
    current_soc_percent: f64,
    #[pyo3(get, set)]
    battery_capacity_kwh: f64,
    current_power_kw: f64,
    current_reactive_kvar: f64,
    // Price thresholds for arbitrage
    #[pyo3(get, set)]
    charge_price_threshold: f64,
    #[pyo3(get, set)]
    discharge_price_threshold: f64,
    // Frequency regulation params
    frequency_target_hz: f64,
    frequency_deadband_hz: f64,
    frequency_droop_kw_per_hz: f64,
    // Energy accounting
    #[pyo3(get)]
    total_charged_kwh: f64,
    #[pyo3(get)]
    total_discharged_kwh: f64,
    #[pyo3(get)]
    total_revenue: f64,
}

#[pymethods]
impl V2GController {
    #[new]
    pub fn new(
        battery_capacity_kwh: f64,
        max_charge_kw: f64,
        max_discharge_kw: f64,
    ) -> Self {
        Self {
            mode: V2GMode::ChargingOnly,
            max_charge_power_kw: max_charge_kw,
            max_discharge_power_kw: max_discharge_kw,
            min_soc_percent: 20.0,
            max_soc_percent: 90.0,
            current_soc_percent: 50.0,
            battery_capacity_kwh,
            current_power_kw: 0.0,
            current_reactive_kvar: 0.0,
            charge_price_threshold: 0.10,    // Charge when < $0.10/kWh
            discharge_price_threshold: 0.25, // Discharge when > $0.25/kWh
            frequency_target_hz: 60.0,
            frequency_deadband_hz: 0.02, // ±20mHz
            frequency_droop_kw_per_hz: 5.0, // 5kW per Hz deviation
            total_charged_kwh: 0.0,
            total_discharged_kwh: 0.0,
            total_revenue: 0.0,
        }
    }

    /// Set operating mode
    pub fn set_mode(&mut self, mode: V2GMode) {
        self.mode = mode;
    }

    /// Update SOC from vehicle
    pub fn update_soc(&mut self, soc_percent: f64) {
        self.current_soc_percent = soc_percent.clamp(0.0, 100.0);
    }

    /// Get available charge headroom in kWh
    pub fn available_charge_kwh(&self) -> f64 {
        let headroom_percent = self.max_soc_percent - self.current_soc_percent;
        (headroom_percent / 100.0) * self.battery_capacity_kwh
    }

    /// Get available discharge energy in kWh
    pub fn available_discharge_kwh(&self) -> f64 {
        let available_percent = self.current_soc_percent - self.min_soc_percent;
        (available_percent.max(0.0) / 100.0) * self.battery_capacity_kwh
    }

    /// Process grid condition and determine power setpoint
    pub fn process_grid_condition(&mut self, condition: &GridCondition) -> f64 {
        match self.mode {
            V2GMode::ChargingOnly => {
                // Standard charging - just charge at max rate if we have headroom
                if self.current_soc_percent < self.max_soc_percent {
                    self.current_power_kw = self.max_charge_power_kw;
                } else {
                    self.current_power_kw = 0.0;
                }
            }
            V2GMode::FrequencyRegulation => {
                self.current_power_kw = self.calculate_frequency_response(condition.frequency_hz);
            }
            V2GMode::PriceArbitrage => {
                self.current_power_kw = self.calculate_arbitrage_response(condition);
            }
            V2GMode::BackupPower => {
                // Maintain minimum SOC for backup
                if self.current_soc_percent < 50.0 {
                    self.current_power_kw = self.max_charge_power_kw;
                } else {
                    self.current_power_kw = 0.0;
                }
            }
            V2GMode::BidirectionalManual => {
                // Manual mode - power is set externally
            }
        }

        // Apply voltage support if needed
        if condition.needs_voltage_support() {
            self.current_reactive_kvar = self.calculate_voltage_support(condition.voltage_v);
        }

        self.current_power_kw
    }

    /// Set manual power setpoint (for BidirectionalManual mode)
    pub fn set_power(&mut self, power_kw: f64) -> f64 {
        let clamped = if power_kw >= 0.0 {
            // Charging
            let max_charge = if self.current_soc_percent >= self.max_soc_percent {
                0.0
            } else {
                self.max_charge_power_kw
            };
            power_kw.min(max_charge)
        } else {
            // Discharging
            let max_discharge = if self.current_soc_percent <= self.min_soc_percent {
                0.0
            } else {
                -self.max_discharge_power_kw
            };
            power_kw.max(max_discharge)
        };

        self.current_power_kw = clamped;
        clamped
    }

    /// Get current power setpoint
    pub fn get_power(&self) -> f64 {
        self.current_power_kw
    }

    /// Get current reactive power
    pub fn get_reactive_power(&self) -> f64 {
        self.current_reactive_kvar
    }

    /// Calculate frequency regulation response
    fn calculate_frequency_response(&self, freq_hz: f64) -> f64 {
        let deviation = self.frequency_target_hz - freq_hz;

        // Apply deadband
        if deviation.abs() < self.frequency_deadband_hz {
            return 0.0;
        }

        // Droop response
        let power_setpoint = deviation * self.frequency_droop_kw_per_hz;

        // Apply limits based on SOC
        if power_setpoint > 0.0 {
            // Discharge (positive power to grid)
            if self.current_soc_percent <= self.min_soc_percent {
                return 0.0;
            }
            power_setpoint.min(self.max_discharge_power_kw)
        } else {
            // Charge (negative power from grid)
            if self.current_soc_percent >= self.max_soc_percent {
                return 0.0;
            }
            power_setpoint.max(-self.max_charge_power_kw)
        }
    }

    /// Calculate price arbitrage response
    fn calculate_arbitrage_response(&self, condition: &GridCondition) -> f64 {
        if condition.favorable_for_discharge(self.discharge_price_threshold) {
            // Price is high - discharge
            if self.current_soc_percent > self.min_soc_percent {
                return self.max_discharge_power_kw; // Positive = discharge
            }
        } else if condition.favorable_for_charge(self.charge_price_threshold) {
            // Price is low - charge
            if self.current_soc_percent < self.max_soc_percent {
                return -self.max_charge_power_kw; // Negative = charge
            }
        }
        0.0 // Neutral - do nothing
    }

    /// Calculate reactive power for voltage support
    fn calculate_voltage_support(&self, voltage_v: f64) -> f64 {
        let nominal = 240.0;
        let deviation_percent = (voltage_v - nominal) / nominal * 100.0;

        // Simple droop: 1 kVAR per % deviation
        -deviation_percent * 1.0
    }

    /// Record energy transaction
    pub fn record_transaction(&mut self, energy_kwh: f64, price_per_kwh: f64) {
        if energy_kwh > 0.0 {
            // Discharged energy
            self.total_discharged_kwh += energy_kwh;
            self.total_revenue += energy_kwh * price_per_kwh;
        } else {
            // Charged energy
            self.total_charged_kwh += energy_kwh.abs();
            self.total_revenue -= energy_kwh.abs() * price_per_kwh;
        }
    }

    /// Get net energy balance
    pub fn net_energy_kwh(&self) -> f64 {
        self.total_discharged_kwh - self.total_charged_kwh
    }

    /// Configure frequency regulation parameters
    pub fn configure_frequency_regulation(
        &mut self,
        target_hz: f64,
        deadband_hz: f64,
        droop_kw_per_hz: f64,
    ) {
        self.frequency_target_hz = target_hz;
        self.frequency_deadband_hz = deadband_hz;
        self.frequency_droop_kw_per_hz = droop_kw_per_hz;
    }

    /// Get status summary
    pub fn status(&self) -> String {
        format!(
            "V2G Controller Status:\n\
             Mode: {:?}\n\
             SOC: {:.1}%\n\
             Power: {:.2} kW ({})\n\
             Reactive: {:.2} kVAR\n\
             Charged: {:.1} kWh\n\
             Discharged: {:.1} kWh\n\
             Net Revenue: ${:.2}",
            self.mode,
            self.current_soc_percent,
            self.current_power_kw.abs(),
            if self.current_power_kw > 0.0 { "discharging" } else if self.current_power_kw < 0.0 { "charging" } else { "idle" },
            self.current_reactive_kvar,
            self.total_charged_kwh,
            self.total_discharged_kwh,
            self.total_revenue
        )
    }

    /// Serialize to JSON
    pub fn to_json(&self) -> PyResult<String> {
        let data = serde_json::json!({
            "mode": format!("{:?}", self.mode),
            "soc_percent": self.current_soc_percent,
            "power_kw": self.current_power_kw,
            "reactive_kvar": self.current_reactive_kvar,
            "total_charged_kwh": self.total_charged_kwh,
            "total_discharged_kwh": self.total_discharged_kwh,
            "total_revenue": self.total_revenue,
        });
        Ok(data.to_string())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_v2g_controller() {
        let mut ctrl = V2GController::new(75.0, 11.0, 11.0);
        ctrl.update_soc(50.0);

        assert_eq!(ctrl.available_charge_kwh(), 30.0); // 40% of 75kWh
        assert_eq!(ctrl.available_discharge_kwh(), 22.5); // 30% of 75kWh
    }

    #[test]
    fn test_frequency_regulation() {
        let mut ctrl = V2GController::new(75.0, 11.0, 11.0);
        ctrl.set_mode(V2GMode::FrequencyRegulation);
        ctrl.update_soc(50.0);

        // Low frequency - should discharge
        let condition = GridCondition::new(59.9, 240.0, 0.15);
        let power = ctrl.process_grid_condition(&condition);
        assert!(power > 0.0);

        // High frequency - should charge
        let condition = GridCondition::new(60.1, 240.0, 0.15);
        let power = ctrl.process_grid_condition(&condition);
        assert!(power < 0.0);
    }

    #[test]
    fn test_price_arbitrage() {
        let mut ctrl = V2GController::new(75.0, 11.0, 11.0);
        ctrl.set_mode(V2GMode::PriceArbitrage);
        ctrl.update_soc(50.0);

        // High price - should discharge
        let condition = GridCondition::new(60.0, 240.0, 0.30);
        let power = ctrl.process_grid_condition(&condition);
        assert!(power > 0.0);

        // Low price - should charge
        let condition = GridCondition::new(60.0, 240.0, 0.05);
        let power = ctrl.process_grid_condition(&condition);
        assert!(power < 0.0);
    }

    #[test]
    fn test_soc_limits() {
        let mut ctrl = V2GController::new(75.0, 11.0, 11.0);
        ctrl.set_mode(V2GMode::PriceArbitrage);

        // At min SOC - should not discharge even with high price
        ctrl.update_soc(20.0);
        let condition = GridCondition::new(60.0, 240.0, 0.50);
        let power = ctrl.process_grid_condition(&condition);
        assert!(power <= 0.0);

        // At max SOC - should not charge even with low price
        ctrl.update_soc(90.0);
        let condition = GridCondition::new(60.0, 240.0, 0.01);
        let power = ctrl.process_grid_condition(&condition);
        assert!(power >= 0.0);
    }
}
