//! A.R.C. Protocol - ISO 15118-20 Bidirectional V2G Implementation
//!
//! This crate implements the ISO 15118-20 standard for:
//! - Plug & Charge authentication
//! - Bidirectional power flow (V2G/V2H)
//! - Dynamic Reactive Power Support
//! - TLS 1.3 secure communication

pub mod codec;
pub mod connection;
pub mod messages;
pub mod session;
pub mod v2g;

use pyo3::prelude::*;

/// Python module for arc_protocol
#[pymodule]
fn arc_protocol(_py: Python, m: &PyModule) -> PyResult<()> {
    m.add_class::<v2g::V2GController>()?;
    m.add_class::<session::ChargingSession>()?;
    m.add_class::<messages::PowerDeliveryReq>()?;
    m.add_class::<messages::PowerDeliveryRes>()?;
    m.add_function(wrap_pyfunction!(create_v2g_session, m)?)?;
    Ok(())
}

/// Create a new V2G session from Python
#[pyfunction]
fn create_v2g_session(
    evse_id: String,
    max_power_kw: f64,
    bidirectional: bool,
) -> PyResult<session::ChargingSession> {
    Ok(session::ChargingSession::new(evse_id, max_power_kw, bidirectional))
}
