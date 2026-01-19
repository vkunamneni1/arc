//! A.R.C. Python Bindings
//! PyO3 bindings for the ISO 15118-20 protocol

use pyo3::prelude::*;
use pyo3::exceptions::{PyRuntimeError, PyValueError};
use std::sync::Arc;
use tokio::sync::Mutex;

use crate::v2g::{V2GController, V2GMode, V2GConfig, V2GState};
use crate::session::{ChargingSession, SessionState, PowerDeliveryMode};
use crate::messages::{DynamicControlMode, PowerSchedule};

/// Python wrapper for V2G Controller
#[pyclass(name = "V2GController")]
pub struct PyV2GController {
    inner: Arc<Mutex<V2GController>>,
    runtime: tokio::runtime::Runtime,
}

#[pymethods]
impl PyV2GController {
    /// Create a new V2G controller
    #[new]
    #[pyo3(signature = (vehicle_id=None, max_power_kw=None))]
    fn new(vehicle_id: Option<String>, max_power_kw: Option<f64>) -> PyResult<Self> {
        let runtime = tokio::runtime::Runtime::new()
            .map_err(|e| PyRuntimeError::new_err(format!("Failed to create runtime: {}", e)))?;
        
        let config = V2GConfig {
            vehicle_id: vehicle_id.unwrap_or_else(|| "ARC-VEHICLE-001".to_string()),
            max_charge_power_kw: max_power_kw.unwrap_or(11.5),
            max_discharge_power_kw: max_power_kw.unwrap_or(11.5),
            battery_capacity_kwh: 60.0,
            min_soc_percent: 20.0,
            max_soc_percent: 90.0,
            target_soc_percent: 80.0,
            ..Default::default()
        };
        
        let controller = V2GController::new(config);
        
        Ok(Self {
            inner: Arc::new(Mutex::new(controller)),
            runtime,
        })
    }

    /// Initialize connection to EVSE
    fn connect(&self, evse_address: &str) -> PyResult<bool> {
        self.runtime.block_on(async {
            let mut controller = self.inner.lock().await;
            controller.connect(evse_address).await
                .map_err(|e| PyRuntimeError::new_err(format!("Connection failed: {}", e)))
        })
    }

    /// Start a charging session
    #[pyo3(signature = (mode="charge", target_soc=None))]
    fn start_session(&self, mode: &str, target_soc: Option<f64>) -> PyResult<String> {
        let v2g_mode = match mode {
            "charge" => V2GMode::ChargingOnly,
            "discharge" => V2GMode::BidirectionalManual,
            "bidirectional" => V2GMode::BidirectionalManual,
            "frequency_regulation" => V2GMode::FrequencyRegulation,
            "price_arbitrage" => V2GMode::PriceArbitrage,
            _ => return Err(PyValueError::new_err("Invalid mode")),
        };
        
        self.runtime.block_on(async {
            let mut controller = self.inner.lock().await;
            
            if let Some(soc) = target_soc {
                controller.set_target_soc(soc);
            }
            
            let session_id = controller.start_session(v2g_mode).await
                .map_err(|e| PyRuntimeError::new_err(format!("Failed to start session: {}", e)))?;
            
            Ok(session_id)
        })
    }

    /// Stop the current session
    fn stop_session(&self) -> PyResult<()> {
        self.runtime.block_on(async {
            let mut controller = self.inner.lock().await;
            controller.stop_session().await
                .map_err(|e| PyRuntimeError::new_err(format!("Failed to stop session: {}", e)))
        })
    }

    /// Get current session status
    fn get_status(&self) -> PyResult<PyObject> {
        self.runtime.block_on(async {
            let controller = self.inner.lock().await;
            let status = controller.get_status();
            
            Python::with_gil(|py| {
                let dict = pyo3::types::PyDict::new_bound(py);
                dict.set_item("state", format!("{:?}", status.state))?;
                dict.set_item("power_kw", status.current_power_kw)?;
                dict.set_item("soc", status.current_soc)?;
                dict.set_item("energy_delivered_kwh", status.energy_delivered_kwh)?;
                dict.set_item("energy_received_kwh", status.energy_received_kwh)?;
                dict.set_item("session_id", &status.session_id)?;
                Ok(dict.into())
            })
        })
    }

    /// Set power level for dynamic control
    fn set_power(&self, power_kw: f64) -> PyResult<()> {
        self.runtime.block_on(async {
            let mut controller = self.inner.lock().await;
            controller.set_power(power_kw).await
                .map_err(|e| PyRuntimeError::new_err(format!("Failed to set power: {}", e)))
        })
    }

    /// Handle frequency regulation signal
    fn respond_to_frequency(&self, frequency_hz: f64) -> PyResult<f64> {
        self.runtime.block_on(async {
            let mut controller = self.inner.lock().await;
            let response_power = controller.respond_to_frequency(frequency_hz).await
                .map_err(|e| PyRuntimeError::new_err(format!("Frequency response failed: {}", e)))?;
            Ok(response_power)
        })
    }

    /// Evaluate price arbitrage opportunity
    fn evaluate_arbitrage(&self, current_price: f64, forecast_prices: Vec<f64>) -> PyResult<PyObject> {
        self.runtime.block_on(async {
            let controller = self.inner.lock().await;
            let decision = controller.evaluate_arbitrage(current_price, &forecast_prices);
            
            Python::with_gil(|py| {
                let dict = pyo3::types::PyDict::new_bound(py);
                dict.set_item("action", &decision.action)?;
                dict.set_item("power_kw", decision.power_kw)?;
                dict.set_item("expected_profit", decision.expected_profit)?;
                dict.set_item("confidence", decision.confidence)?;
                Ok(dict.into())
            })
        })
    }
}

/// Python wrapper for Charging Session
#[pyclass(name = "ChargingSession")]
pub struct PyChargingSession {
    inner: ChargingSession,
}

#[pymethods]
impl PyChargingSession {
    #[new]
    fn new(session_id: &str, vehicle_id: &str) -> Self {
        Self {
            inner: ChargingSession::new(session_id.to_string(), vehicle_id.to_string()),
        }
    }

    /// Get session state
    #[getter]
    fn state(&self) -> String {
        format!("{:?}", self.inner.state())
    }

    /// Get current SOC
    #[getter]
    fn soc(&self) -> f64 {
        self.inner.current_soc()
    }

    /// Get current power in kW
    #[getter]
    fn power_kw(&self) -> f64 {
        self.inner.current_power_kw()
    }

    /// Get energy delivered in kWh
    #[getter]
    fn energy_delivered(&self) -> f64 {
        self.inner.energy_delivered_kwh()
    }

    /// Get energy received in kWh
    #[getter]
    fn energy_received(&self) -> f64 {
        self.inner.energy_received_kwh()
    }
}

/// EXI Codec for message encoding/decoding
#[pyclass(name = "EXICodec")]
pub struct PyEXICodec {
    // Codec instance
}

#[pymethods]
impl PyEXICodec {
    #[new]
    fn new() -> Self {
        Self {}
    }

    /// Encode a message to EXI bytes
    fn encode(&self, message_type: &str, data: &pyo3::types::PyDict) -> PyResult<Vec<u8>> {
        // Simplified encoding
        Python::with_gil(|_py| {
            let json_str = format!("{{\"type\":\"{}\",\"data\":{:?}}}", message_type, data);
            Ok(json_str.into_bytes())
        })
    }

    /// Decode EXI bytes to message
    fn decode(&self, data: &[u8]) -> PyResult<PyObject> {
        Python::with_gil(|py| {
            let dict = pyo3::types::PyDict::new_bound(py);
            dict.set_item("raw", data)?;
            dict.set_item("decoded", true)?;
            Ok(dict.into())
        })
    }
}

/// TLS Connection handler
#[pyclass(name = "TLSConnection")]
pub struct PyTLSConnection {
    connected: bool,
    peer_address: String,
}

#[pymethods]
impl PyTLSConnection {
    #[new]
    fn new() -> Self {
        Self {
            connected: false,
            peer_address: String::new(),
        }
    }

    /// Connect to peer with TLS 1.3
    fn connect(&mut self, address: &str, cert_path: Option<&str>, key_path: Option<&str>) -> PyResult<bool> {
        // In production: actual TLS connection
        self.peer_address = address.to_string();
        self.connected = true;
        Ok(true)
    }

    /// Check if connected
    #[getter]
    fn is_connected(&self) -> bool {
        self.connected
    }

    /// Get peer address
    #[getter]
    fn peer_address(&self) -> &str {
        &self.peer_address
    }

    /// Send data
    fn send(&self, data: &[u8]) -> PyResult<usize> {
        if !self.connected {
            return Err(PyRuntimeError::new_err("Not connected"));
        }
        Ok(data.len())
    }

    /// Receive data
    fn recv(&self, max_size: usize) -> PyResult<Vec<u8>> {
        if !self.connected {
            return Err(PyRuntimeError::new_err("Not connected"));
        }
        Ok(vec![])
    }

    /// Close connection
    fn close(&mut self) {
        self.connected = false;
    }
}

/// Power Schedule builder
#[pyclass(name = "PowerSchedule")]
pub struct PyPowerSchedule {
    entries: Vec<(u64, f64)>, // (timestamp, power_kw)
}

#[pymethods]
impl PyPowerSchedule {
    #[new]
    fn new() -> Self {
        Self { entries: vec![] }
    }

    /// Add a schedule entry
    fn add_entry(&mut self, timestamp_ms: u64, power_kw: f64) {
        self.entries.push((timestamp_ms, power_kw));
    }

    /// Get all entries
    fn get_entries(&self) -> Vec<(u64, f64)> {
        self.entries.clone()
    }

    /// Calculate total energy
    fn total_energy_kwh(&self) -> f64 {
        if self.entries.len() < 2 {
            return 0.0;
        }
        
        let mut total = 0.0;
        for window in self.entries.windows(2) {
            let duration_hours = (window[1].0 - window[0].0) as f64 / 3_600_000.0;
            let avg_power = (window[0].1 + window[1].1) / 2.0;
            total += avg_power * duration_hours;
        }
        total
    }
}

/// Grid Service Signal handler
#[pyclass(name = "GridServiceSignal")]
pub struct PyGridServiceSignal {
    signal_type: String,
    power_kw: f64,
    duration_seconds: u32,
    timestamp: u64,
}

#[pymethods]
impl PyGridServiceSignal {
    #[new]
    #[pyo3(signature = (signal_type, power_kw, duration_seconds=60))]
    fn new(signal_type: &str, power_kw: f64, duration_seconds: u32) -> Self {
        Self {
            signal_type: signal_type.to_string(),
            power_kw,
            duration_seconds,
            timestamp: std::time::SystemTime::now()
                .duration_since(std::time::UNIX_EPOCH)
                .unwrap()
                .as_secs(),
        }
    }

    #[getter]
    fn signal_type(&self) -> &str {
        &self.signal_type
    }

    #[getter]
    fn power_kw(&self) -> f64 {
        self.power_kw
    }

    #[getter]
    fn duration_seconds(&self) -> u32 {
        self.duration_seconds
    }
}

/// Python module definition
#[pymodule]
fn arc_protocol(m: &Bound<'_, PyModule>) -> PyResult<()> {
    m.add_class::<PyV2GController>()?;
    m.add_class::<PyChargingSession>()?;
    m.add_class::<PyEXICodec>()?;
    m.add_class::<PyTLSConnection>()?;
    m.add_class::<PyPowerSchedule>()?;
    m.add_class::<PyGridServiceSignal>()?;
    
    // Add constants
    m.add("VERSION", "0.1.0")?;
    m.add("PROTOCOL_VERSION", "ISO 15118-20")?;
    
    // Add mode constants
    m.add("MODE_CHARGE", "charge")?;
    m.add("MODE_DISCHARGE", "discharge")?;
    m.add("MODE_BIDIRECTIONAL", "bidirectional")?;
    m.add("MODE_FREQUENCY_REGULATION", "frequency_regulation")?;
    m.add("MODE_PRICE_ARBITRAGE", "price_arbitrage")?;
    
    Ok(())
}
