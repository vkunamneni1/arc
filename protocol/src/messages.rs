//! ISO 15118-20 V2G Message Definitions
//!
//! Implements all message types for bidirectional power delivery

use pyo3::prelude::*;
use serde::{Deserialize, Serialize};
use chrono::{DateTime, Utc};

/// Power delivery modes for ISO 15118-20
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[pyclass]
pub enum PowerDeliveryMode {
    /// AC single-phase charging
    AC_SinglePhase,
    /// AC three-phase charging
    AC_ThreePhase,
    /// DC charging
    DC_Charging,
    /// Bidirectional DC (V2G/V2H)
    DC_Bidirectional,
    /// AC bidirectional
    AC_Bidirectional,
}

/// Response codes as per ISO 15118-20
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum ResponseCode {
    OK,
    OK_NewSessionEstablished,
    OK_OldSessionJoined,
    OK_CertificateExpiresSoon,
    Failed,
    Failed_SequenceError,
    Failed_ServiceIDInvalid,
    Failed_UnknownSession,
    Failed_ServiceSelectionInvalid,
    Failed_PaymentSelectionInvalid,
    Failed_CertificateExpired,
    Failed_SignatureError,
    Failed_NoCertificateAvailable,
    Failed_CertChainError,
    Failed_ChallengeInvalid,
    Failed_ContractCanceled,
    Failed_WrongChargeParameter,
    Failed_PowerDeliveryNotApplied,
    Failed_TariffSelectionInvalid,
    Failed_ChargingProfileInvalid,
    Failed_MeteringSignatureNotValid,
    Failed_NoChargeServiceSelected,
    Failed_WrongEnergyTransferMode,
    Failed_ContactorError,
    Failed_EVSEPresentVoltageToLow,
}

/// Power Delivery Request - sent by EV
#[derive(Debug, Clone, Serialize, Deserialize)]
#[pyclass]
pub struct PowerDeliveryReq {
    #[pyo3(get, set)]
    pub charge_progress: ChargeProgress,
    #[pyo3(get, set)]
    pub ev_power_profile: Option<EvPowerProfile>,
    #[pyo3(get, set)]
    pub bidirectional_mode: bool,
    #[pyo3(get, set)]
    pub target_power_kw: f64,
    #[pyo3(get, set)]
    pub reactive_power_kvar: f64,
}

#[pymethods]
impl PowerDeliveryReq {
    #[new]
    pub fn new(target_power_kw: f64, bidirectional: bool) -> Self {
        Self {
            charge_progress: ChargeProgress::Start,
            ev_power_profile: None,
            bidirectional_mode: bidirectional,
            target_power_kw,
            reactive_power_kvar: 0.0,
        }
    }

    pub fn set_discharge(&mut self, power_kw: f64) {
        self.target_power_kw = -power_kw.abs(); // Negative = discharge
        self.charge_progress = ChargeProgress::Start;
    }

    pub fn set_reactive_power(&mut self, kvar: f64) {
        self.reactive_power_kvar = kvar;
    }
}

/// Power Delivery Response - sent by EVSE
#[derive(Debug, Clone, Serialize, Deserialize)]
#[pyclass]
pub struct PowerDeliveryRes {
    #[pyo3(get, set)]
    pub response_code: String,
    #[pyo3(get, set)]
    pub evse_status: Option<EvseStatus>,
    #[pyo3(get, set)]
    pub actual_power_kw: f64,
    #[pyo3(get, set)]
    pub actual_reactive_kvar: f64,
}

#[pymethods]
impl PowerDeliveryRes {
    #[new]
    pub fn new(response_code: String, actual_power_kw: f64) -> Self {
        Self {
            response_code,
            evse_status: None,
            actual_power_kw,
            actual_reactive_kvar: 0.0,
        }
    }

    pub fn is_success(&self) -> bool {
        self.response_code.starts_with("OK")
    }
}

/// Charge progress indicator
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[pyclass]
pub enum ChargeProgress {
    Start,
    Stop,
    Standby,
    ScheduleRenegotiation,
}

/// EV Power Profile for scheduling
#[derive(Debug, Clone, Serialize, Deserialize)]
#[pyclass]
pub struct EvPowerProfile {
    #[pyo3(get, set)]
    pub time_anchor: i64,
    #[pyo3(get, set)]
    pub entries: Vec<PowerScheduleEntry>,
}

#[pymethods]
impl EvPowerProfile {
    #[new]
    pub fn new() -> Self {
        Self {
            time_anchor: Utc::now().timestamp(),
            entries: Vec::new(),
        }
    }

    pub fn add_entry(&mut self, start_offset_s: u32, duration_s: u32, power_kw: f64) {
        self.entries.push(PowerScheduleEntry {
            start_offset_s,
            duration_s,
            power_kw,
        });
    }
}

/// Single entry in power schedule
#[derive(Debug, Clone, Serialize, Deserialize)]
#[pyclass]
pub struct PowerScheduleEntry {
    #[pyo3(get, set)]
    pub start_offset_s: u32,
    #[pyo3(get, set)]
    pub duration_s: u32,
    #[pyo3(get, set)]
    pub power_kw: f64,
}

/// EVSE Status information
#[derive(Debug, Clone, Serialize, Deserialize)]
#[pyclass]
pub struct EvseStatus {
    #[pyo3(get, set)]
    pub notification_max_delay: u32,
    #[pyo3(get, set)]
    pub evse_notification: EvseNotification,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[pyclass]
pub enum EvseNotification {
    None,
    StopCharging,
    ReNegotiation,
    ServiceRenegotiation,
}

/// Metering Receipt for energy accounting
#[derive(Debug, Clone, Serialize, Deserialize)]
#[pyclass]
pub struct MeteringReceipt {
    #[pyo3(get, set)]
    pub session_id: String,
    #[pyo3(get, set)]
    pub meter_info: MeterInfo,
    #[pyo3(get, set)]
    pub timestamp: i64,
    #[pyo3(get, set)]
    pub signature: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[pyclass]
pub struct MeterInfo {
    #[pyo3(get, set)]
    pub meter_id: String,
    #[pyo3(get, set)]
    pub charged_energy_wh: i64,
    #[pyo3(get, set)]
    pub discharged_energy_wh: i64,
    #[pyo3(get, set)]
    pub meter_reading_wh: i64,
}

/// Dynamic Control Mode for frequency regulation
#[derive(Debug, Clone, Serialize, Deserialize)]
#[pyclass]
pub struct DynamicControlReq {
    #[pyo3(get, set)]
    pub target_frequency_hz: f64,
    #[pyo3(get, set)]
    pub frequency_deviation_hz: f64,
    #[pyo3(get, set)]
    pub power_response_kw_per_hz: f64,
    #[pyo3(get, set)]
    pub reactive_response_kvar_per_v: f64,
}

#[pymethods]
impl DynamicControlReq {
    #[new]
    pub fn new(target_freq: f64, deviation: f64) -> Self {
        Self {
            target_frequency_hz: target_freq,
            frequency_deviation_hz: deviation,
            power_response_kw_per_hz: 1.0, // 1kW per Hz deviation
            reactive_response_kvar_per_v: 0.1, // 100W reactive per V
        }
    }

    /// Calculate power adjustment for given frequency
    pub fn calculate_power_response(&self, actual_freq_hz: f64) -> f64 {
        let deviation = self.target_frequency_hz - actual_freq_hz;
        deviation * self.power_response_kw_per_hz
    }
}

/// Session Setup Request
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SessionSetupReq {
    pub evcc_id: String,
}

/// Session Setup Response
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SessionSetupRes {
    pub response_code: ResponseCode,
    pub evse_id: String,
    pub session_id: String,
}

/// Authorization Request (Plug & Charge)
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AuthorizationReq {
    pub selected_auth_service: AuthService,
    pub pnc_auth_req: Option<PncAuthReq>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum AuthService {
    ExternalPayment,
    Certificate,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PncAuthReq {
    pub contract_certificate_chain: Vec<Vec<u8>>,
    pub challenge: Vec<u8>,
}

/// Schedule Exchange for bidirectional power
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ScheduleExchangeReq {
    pub max_supporting_points: u8,
    pub ev_power_schedule: Option<EvPowerProfile>,
    pub ev_power_schedule_input: Option<EvPowerScheduleInput>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct EvPowerScheduleInput {
    pub departure_time: i64,
    pub min_soc_percent: u8,
    pub target_soc_percent: u8,
    pub ev_max_v2x_energy_wh: i64,
    pub ev_min_v2x_soc_percent: u8,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_power_delivery_req() {
        let mut req = PowerDeliveryReq::new(11.0, true);
        assert_eq!(req.target_power_kw, 11.0);
        assert!(req.bidirectional_mode);

        req.set_discharge(5.0);
        assert_eq!(req.target_power_kw, -5.0);
    }

    #[test]
    fn test_dynamic_control() {
        let ctrl = DynamicControlReq::new(60.0, 0.5);
        
        // Grid frequency is low, need to discharge to support
        let response = ctrl.calculate_power_response(59.8);
        assert!(response > 0.0); // Positive = discharge to grid
        
        // Grid frequency is high, need to charge to absorb
        let response = ctrl.calculate_power_response(60.2);
        assert!(response < 0.0); // Negative = charge from grid
    }

    #[test]
    fn test_ev_power_profile() {
        let mut profile = EvPowerProfile::new();
        profile.add_entry(0, 3600, -7.0);    // Hour 1: discharge 7kW
        profile.add_entry(3600, 7200, 11.0); // Hour 2-3: charge 11kW
        
        assert_eq!(profile.entries.len(), 2);
        assert_eq!(profile.entries[0].power_kw, -7.0);
    }
}
