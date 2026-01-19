//! V2G Charging Session Management
//!
//! Implements the ISO 15118-20 session state machine

use pyo3::prelude::*;
use serde::{Deserialize, Serialize};
use std::time::{Duration, Instant};

use crate::messages::{
    ChargeProgress, DynamicControlReq, EvPowerProfile, MeterInfo, MeteringReceipt,
    PowerDeliveryMode, PowerDeliveryReq, PowerDeliveryRes,
};

/// Session state machine states
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[pyclass]
pub enum SessionState {
    /// Initial state
    Idle,
    /// SDP discovery in progress
    Discovery,
    /// TLS connection established
    Connected,
    /// Session setup complete
    SessionSetup,
    /// Authorization in progress
    Authorization,
    /// Authorized and ready
    Authorized,
    /// Schedule negotiation
    ScheduleExchange,
    /// Cable check (DC only)
    CableCheck,
    /// Pre-charge (DC only)
    PreCharge,
    /// Power delivery active
    PowerDelivery,
    /// Metering/billing
    Metering,
    /// Session stopping
    Stopping,
    /// Session complete
    Complete,
    /// Error state
    Error,
}

/// Charging session for ISO 15118-20
#[derive(Debug, Clone, Serialize, Deserialize)]
#[pyclass]
pub struct ChargingSession {
    #[pyo3(get)]
    pub session_id: String,
    #[pyo3(get)]
    pub evse_id: String,
    #[pyo3(get, set)]
    pub state: SessionState,
    #[pyo3(get, set)]
    pub mode: PowerDeliveryMode,
    #[pyo3(get, set)]
    pub max_power_kw: f64,
    #[pyo3(get, set)]
    pub bidirectional: bool,
    #[pyo3(get, set)]
    pub current_power_kw: f64,
    #[pyo3(get, set)]
    pub current_reactive_kvar: f64,
    #[pyo3(get, set)]
    pub energy_charged_wh: i64,
    #[pyo3(get, set)]
    pub energy_discharged_wh: i64,
    #[pyo3(get)]
    pub start_time: i64,
    schedule: Option<EvPowerProfile>,
    dynamic_control: Option<DynamicControlReq>,
    error_message: Option<String>,
}

#[pymethods]
impl ChargingSession {
    #[new]
    pub fn new(evse_id: String, max_power_kw: f64, bidirectional: bool) -> Self {
        use std::time::{SystemTime, UNIX_EPOCH};
        let now = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_secs() as i64;

        Self {
            session_id: generate_session_id(),
            evse_id,
            state: SessionState::Idle,
            mode: if bidirectional {
                PowerDeliveryMode::DC_Bidirectional
            } else {
                PowerDeliveryMode::DC_Charging
            },
            max_power_kw,
            bidirectional,
            current_power_kw: 0.0,
            current_reactive_kvar: 0.0,
            energy_charged_wh: 0,
            energy_discharged_wh: 0,
            start_time: now,
            schedule: None,
            dynamic_control: None,
            error_message: None,
        }
    }

    /// Start charging with specified power
    pub fn start_charge(&mut self, power_kw: f64) -> PyResult<PowerDeliveryReq> {
        if !matches!(self.state, SessionState::Authorized | SessionState::ScheduleExchange) {
            return Err(pyo3::exceptions::PyRuntimeError::new_err(
                format!("Cannot start charge in state {:?}", self.state)
            ));
        }

        let power = power_kw.min(self.max_power_kw);
        self.current_power_kw = power;
        self.state = SessionState::PowerDelivery;

        Ok(PowerDeliveryReq::new(power, self.bidirectional))
    }

    /// Start discharging (V2G) with specified power
    pub fn start_discharge(&mut self, power_kw: f64) -> PyResult<PowerDeliveryReq> {
        if !self.bidirectional {
            return Err(pyo3::exceptions::PyRuntimeError::new_err(
                "Bidirectional mode not enabled"
            ));
        }

        if !matches!(self.state, SessionState::Authorized | SessionState::ScheduleExchange | SessionState::PowerDelivery) {
            return Err(pyo3::exceptions::PyRuntimeError::new_err(
                format!("Cannot discharge in state {:?}", self.state)
            ));
        }

        let power = power_kw.min(self.max_power_kw);
        self.current_power_kw = -power; // Negative for discharge
        self.state = SessionState::PowerDelivery;

        let mut req = PowerDeliveryReq::new(-power, true);
        req.set_discharge(power);
        Ok(req)
    }

    /// Enable dynamic frequency regulation mode
    pub fn enable_frequency_regulation(&mut self, target_hz: f64, response_kw_per_hz: f64) -> PyResult<()> {
        if !self.bidirectional {
            return Err(pyo3::exceptions::PyRuntimeError::new_err(
                "Frequency regulation requires bidirectional mode"
            ));
        }

        self.dynamic_control = Some(DynamicControlReq {
            target_frequency_hz: target_hz,
            frequency_deviation_hz: 0.5, // ±0.5 Hz deadband
            power_response_kw_per_hz: response_kw_per_hz,
            reactive_response_kvar_per_v: 0.1,
        });

        Ok(())
    }

    /// Update power based on grid frequency (for frequency regulation)
    pub fn update_for_frequency(&mut self, actual_freq_hz: f64) -> f64 {
        if let Some(ref ctrl) = self.dynamic_control {
            let deviation = ctrl.target_frequency_hz - actual_freq_hz;
            
            // Apply deadband
            if deviation.abs() < ctrl.frequency_deviation_hz {
                return self.current_power_kw;
            }

            let power_adjustment = deviation * ctrl.power_response_kw_per_hz;
            self.current_power_kw = power_adjustment.clamp(-self.max_power_kw, self.max_power_kw);
        }
        self.current_power_kw
    }

    /// Set reactive power for voltage support
    pub fn set_reactive_power(&mut self, kvar: f64) {
        self.current_reactive_kvar = kvar;
    }

    /// Update energy meters
    pub fn update_energy(&mut self, delta_wh: i64) {
        if delta_wh >= 0 {
            self.energy_charged_wh += delta_wh;
        } else {
            self.energy_discharged_wh += delta_wh.abs();
        }
    }

    /// Stop power delivery
    pub fn stop(&mut self) -> PowerDeliveryReq {
        self.current_power_kw = 0.0;
        self.current_reactive_kvar = 0.0;
        self.state = SessionState::Stopping;

        let mut req = PowerDeliveryReq::new(0.0, self.bidirectional);
        req.charge_progress = ChargeProgress::Stop;
        req
    }

    /// Get metering receipt for billing
    pub fn get_metering_receipt(&self) -> MeteringReceipt {
        use std::time::{SystemTime, UNIX_EPOCH};
        let now = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_secs() as i64;

        MeteringReceipt {
            session_id: self.session_id.clone(),
            meter_info: MeterInfo {
                meter_id: format!("{}_METER", self.evse_id),
                charged_energy_wh: self.energy_charged_wh,
                discharged_energy_wh: self.energy_discharged_wh,
                meter_reading_wh: self.energy_charged_wh - self.energy_discharged_wh,
            },
            timestamp: now,
            signature: None, // Would be signed in production
        }
    }

    /// Transition session state
    pub fn transition(&mut self, new_state: SessionState) -> PyResult<()> {
        // Validate state transitions
        let valid = match (self.state, new_state) {
            (SessionState::Idle, SessionState::Discovery) => true,
            (SessionState::Discovery, SessionState::Connected) => true,
            (SessionState::Connected, SessionState::SessionSetup) => true,
            (SessionState::SessionSetup, SessionState::Authorization) => true,
            (SessionState::Authorization, SessionState::Authorized) => true,
            (SessionState::Authorized, SessionState::ScheduleExchange) => true,
            (SessionState::ScheduleExchange, SessionState::CableCheck) => true,
            (SessionState::ScheduleExchange, SessionState::PowerDelivery) => true,
            (SessionState::CableCheck, SessionState::PreCharge) => true,
            (SessionState::PreCharge, SessionState::PowerDelivery) => true,
            (SessionState::PowerDelivery, SessionState::Metering) => true,
            (SessionState::PowerDelivery, SessionState::Stopping) => true,
            (SessionState::Metering, SessionState::Stopping) => true,
            (SessionState::Stopping, SessionState::Complete) => true,
            (_, SessionState::Error) => true, // Can always go to error
            _ => false,
        };

        if valid {
            self.state = new_state;
            Ok(())
        } else {
            Err(pyo3::exceptions::PyRuntimeError::new_err(
                format!("Invalid state transition: {:?} -> {:?}", self.state, new_state)
            ))
        }
    }

    /// Set error state with message
    pub fn set_error(&mut self, message: String) {
        self.error_message = Some(message);
        self.state = SessionState::Error;
    }

    /// Get error message if in error state
    pub fn get_error(&self) -> Option<String> {
        self.error_message.clone()
    }

    /// Check if session is active (power can be delivered)
    pub fn is_active(&self) -> bool {
        matches!(self.state, SessionState::PowerDelivery)
    }

    /// Check if session supports V2G
    pub fn supports_v2g(&self) -> bool {
        self.bidirectional && matches!(self.mode, PowerDeliveryMode::DC_Bidirectional | PowerDeliveryMode::AC_Bidirectional)
    }

    /// Get session duration in seconds
    pub fn duration_secs(&self) -> i64 {
        use std::time::{SystemTime, UNIX_EPOCH};
        let now = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_secs() as i64;
        now - self.start_time
    }

    /// Serialize session to JSON
    pub fn to_json(&self) -> PyResult<String> {
        serde_json::to_string(self)
            .map_err(|e| pyo3::exceptions::PyValueError::new_err(e.to_string()))
    }

    /// Create session from JSON
    #[staticmethod]
    pub fn from_json(json: &str) -> PyResult<Self> {
        serde_json::from_str(json)
            .map_err(|e| pyo3::exceptions::PyValueError::new_err(e.to_string()))
    }
}

/// Generate unique session ID
fn generate_session_id() -> String {
    use std::time::{SystemTime, UNIX_EPOCH};
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    format!("ARC{:016X}", nanos & 0xFFFFFFFFFFFFFFFF)
}

/// Session manager for multiple concurrent sessions
#[pyclass]
pub struct SessionManager {
    sessions: std::collections::HashMap<String, ChargingSession>,
}

#[pymethods]
impl SessionManager {
    #[new]
    pub fn new() -> Self {
        Self {
            sessions: std::collections::HashMap::new(),
        }
    }

    /// Create a new charging session
    pub fn create_session(&mut self, evse_id: String, max_power_kw: f64, bidirectional: bool) -> ChargingSession {
        let session = ChargingSession::new(evse_id, max_power_kw, bidirectional);
        let session_id = session.session_id.clone();
        self.sessions.insert(session_id, session.clone());
        session
    }

    /// Get session by ID
    pub fn get_session(&self, session_id: &str) -> Option<ChargingSession> {
        self.sessions.get(session_id).cloned()
    }

    /// Remove completed session
    pub fn remove_session(&mut self, session_id: &str) -> Option<ChargingSession> {
        self.sessions.remove(session_id)
    }

    /// Get all active sessions
    pub fn active_sessions(&self) -> Vec<ChargingSession> {
        self.sessions
            .values()
            .filter(|s| s.is_active())
            .cloned()
            .collect()
    }

    /// Get total power across all sessions
    pub fn total_power_kw(&self) -> f64 {
        self.sessions.values().map(|s| s.current_power_kw).sum()
    }

    /// Get total V2G capacity (discharge potential)
    pub fn v2g_capacity_kw(&self) -> f64 {
        self.sessions
            .values()
            .filter(|s| s.supports_v2g())
            .map(|s| s.max_power_kw)
            .sum()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_session_creation() {
        let session = ChargingSession::new("EVSE001".to_string(), 22.0, true);
        assert_eq!(session.state, SessionState::Idle);
        assert!(session.bidirectional);
        assert_eq!(session.max_power_kw, 22.0);
    }

    #[test]
    fn test_state_transitions() {
        let mut session = ChargingSession::new("EVSE001".to_string(), 22.0, true);
        
        assert!(session.transition(SessionState::Discovery).is_ok());
        assert!(session.transition(SessionState::Connected).is_ok());
        assert!(session.transition(SessionState::SessionSetup).is_ok());
        assert!(session.transition(SessionState::Authorization).is_ok());
        assert!(session.transition(SessionState::Authorized).is_ok());
        
        // Invalid transition
        assert!(session.transition(SessionState::Complete).is_err());
    }

    #[test]
    fn test_frequency_regulation() {
        let mut session = ChargingSession::new("EVSE001".to_string(), 10.0, true);
        session.state = SessionState::Authorized;
        
        session.enable_frequency_regulation(60.0, 2.0).unwrap();
        
        // Grid frequency low - should discharge
        let power = session.update_for_frequency(59.0);
        assert!(power > 0.0); // Discharging to support grid
        
        // Grid frequency high - should charge
        let power = session.update_for_frequency(61.0);
        assert!(power < 0.0); // Charging to absorb excess
    }

    #[test]
    fn test_session_manager() {
        let mut manager = SessionManager::new();
        
        let s1 = manager.create_session("EVSE001".to_string(), 22.0, true);
        let s2 = manager.create_session("EVSE002".to_string(), 11.0, false);
        
        assert!(manager.get_session(&s1.session_id).is_some());
        assert!(manager.get_session(&s2.session_id).is_some());
        
        assert_eq!(manager.v2g_capacity_kw(), 22.0); // Only s1 is bidirectional
    }
}
