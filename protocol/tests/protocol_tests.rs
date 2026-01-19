//! A.R.C. Protocol Test Suite
//! Tests for ISO 15118-20 V2G implementation

use std::time::Duration;

// ═══════════════════════════════════════════════════════════════════════════
// MESSAGE TESTS
// ═══════════════════════════════════════════════════════════════════════════

#[cfg(test)]
mod message_tests {
    use super::*;
    
    #[test]
    fn test_power_delivery_request_creation() {
        // Test PowerDeliveryReq message creation
        let req = crate::messages::PowerDeliveryReq {
            session_id: "test-session".to_string(),
            charging_profile: crate::messages::ChargingProfile {
                power_schedules: vec![
                    crate::messages::PowerScheduleEntry {
                        start_time: 0,
                        duration_seconds: 3600,
                        power_kw: 11.0,
                        min_power_kw: Some(0.0),
                        max_power_kw: Some(11.0),
                    }
                ],
            },
            departure_time: Some(28800),
            target_soc: Some(80.0),
        };
        
        assert_eq!(req.session_id, "test-session");
        assert_eq!(req.charging_profile.power_schedules.len(), 1);
        assert_eq!(req.target_soc, Some(80.0));
    }
    
    #[test]
    fn test_power_delivery_response_success() {
        let res = crate::messages::PowerDeliveryRes {
            response_code: crate::messages::ResponseCode::Ok,
            evse_status: Some(crate::messages::EVSEStatus {
                power_available_kw: 11.0,
                current_power_kw: 7.5,
                status: crate::messages::EVSEStatusCode::Charging,
            }),
            error_message: None,
        };
        
        assert!(matches!(res.response_code, crate::messages::ResponseCode::Ok));
        assert!(res.evse_status.is_some());
        assert!(res.error_message.is_none());
    }
    
    #[test]
    fn test_dynamic_control_request() {
        let req = crate::messages::DynamicControlReq {
            session_id: "dynamic-session".to_string(),
            target_power_kw: -5.0, // Discharging
            frequency_response: Some(crate::messages::FrequencyResponse {
                target_frequency_hz: 60.0,
                deadband_hz: 0.02,
                droop_percent: 5.0,
            }),
            price_signal: Some(0.15),
        };
        
        assert_eq!(req.target_power_kw, -5.0);
        assert!(req.frequency_response.is_some());
    }
}

// ═══════════════════════════════════════════════════════════════════════════
// CODEC TESTS
// ═══════════════════════════════════════════════════════════════════════════

#[cfg(test)]
mod codec_tests {
    use super::*;
    
    #[test]
    fn test_exi_encode_decode_roundtrip() {
        let codec = crate::codec::EXICodec::new();
        
        let original = crate::messages::PowerDeliveryReq {
            session_id: "roundtrip-test".to_string(),
            charging_profile: crate::messages::ChargingProfile {
                power_schedules: vec![],
            },
            departure_time: Some(7200),
            target_soc: Some(90.0),
        };
        
        // Encode
        let encoded = codec.encode(&original).expect("Encoding failed");
        assert!(!encoded.is_empty());
        
        // Decode
        let decoded: crate::messages::PowerDeliveryReq = 
            codec.decode(&encoded).expect("Decoding failed");
        
        assert_eq!(decoded.session_id, original.session_id);
        assert_eq!(decoded.departure_time, original.departure_time);
        assert_eq!(decoded.target_soc, original.target_soc);
    }
    
    #[test]
    fn test_exi_compression() {
        let codec = crate::codec::EXICodec::new();
        
        // Create a larger message
        let req = crate::messages::PowerDeliveryReq {
            session_id: "compression-test-session-with-long-id".to_string(),
            charging_profile: crate::messages::ChargingProfile {
                power_schedules: (0..24).map(|i| {
                    crate::messages::PowerScheduleEntry {
                        start_time: i * 3600,
                        duration_seconds: 3600,
                        power_kw: if i < 8 { 11.0 } else { 7.0 },
                        min_power_kw: Some(0.0),
                        max_power_kw: Some(11.0),
                    }
                }).collect(),
            },
            departure_time: Some(86400),
            target_soc: Some(100.0),
        };
        
        let encoded = codec.encode(&req).expect("Encoding failed");
        
        // EXI should compress well
        // A naive JSON encoding would be much larger
        assert!(encoded.len() < 1000, "EXI encoding should be compact");
    }
}

// ═══════════════════════════════════════════════════════════════════════════
// SESSION TESTS
// ═══════════════════════════════════════════════════════════════════════════

#[cfg(test)]
mod session_tests {
    use super::*;
    
    #[test]
    fn test_session_state_transitions() {
        let mut session = crate::session::ChargingSession::new(
            "state-test".to_string(),
            crate::session::V2GMode::ChargingOnly,
        );
        
        // Initial state
        assert!(matches!(session.state(), crate::session::SessionState::Initializing));
        
        // Connect
        session.transition(crate::session::SessionEvent::Connected);
        assert!(matches!(session.state(), crate::session::SessionState::Connected));
        
        // Start charging
        session.transition(crate::session::SessionEvent::ChargingStarted);
        assert!(matches!(session.state(), crate::session::SessionState::Charging));
        
        // Complete
        session.transition(crate::session::SessionEvent::TargetReached);
        assert!(matches!(session.state(), crate::session::SessionState::Completed));
    }
    
    #[test]
    fn test_bidirectional_session() {
        let mut session = crate::session::ChargingSession::new(
            "bidirectional-test".to_string(),
            crate::session::V2GMode::BidirectionalManual,
        );
        
        session.transition(crate::session::SessionEvent::Connected);
        
        // Can transition to either charging or discharging
        session.transition(crate::session::SessionEvent::DischargingStarted);
        assert!(matches!(session.state(), crate::session::SessionState::Discharging));
        
        // Can switch to charging
        session.transition(crate::session::SessionEvent::ChargingStarted);
        assert!(matches!(session.state(), crate::session::SessionState::Charging));
    }
    
    #[test]
    fn test_session_energy_tracking() {
        let mut session = crate::session::ChargingSession::new(
            "energy-test".to_string(),
            crate::session::V2GMode::FrequencyRegulation,
        );
        
        session.transition(crate::session::SessionEvent::Connected);
        session.transition(crate::session::SessionEvent::ChargingStarted);
        
        // Simulate energy import
        session.update_energy(10.0, 0.0);
        assert_eq!(session.energy_imported_kwh(), 10.0);
        assert_eq!(session.energy_exported_kwh(), 0.0);
        
        // Simulate energy export
        session.update_energy(0.0, 5.0);
        assert_eq!(session.energy_imported_kwh(), 10.0);
        assert_eq!(session.energy_exported_kwh(), 5.0);
        
        // Net energy
        assert_eq!(session.net_energy_kwh(), 5.0);
    }
    
    #[test]
    fn test_session_soc_tracking() {
        let mut session = crate::session::ChargingSession::new(
            "soc-test".to_string(),
            crate::session::V2GMode::PriceArbitrage,
        );
        
        session.set_initial_soc(30.0);
        session.set_target_soc(80.0);
        
        assert_eq!(session.current_soc(), 30.0);
        assert_eq!(session.target_soc(), 80.0);
        
        session.update_soc(50.0);
        assert_eq!(session.current_soc(), 50.0);
        assert!(!session.target_reached());
        
        session.update_soc(80.0);
        assert!(session.target_reached());
    }
}

// ═══════════════════════════════════════════════════════════════════════════
// V2G CONTROLLER TESTS
// ═══════════════════════════════════════════════════════════════════════════

#[cfg(test)]
mod controller_tests {
    use super::*;
    
    #[test]
    fn test_frequency_regulation_response() {
        let controller = crate::v2g::V2GController::new(
            crate::v2g::V2GConfig {
                max_power_kw: 11.0,
                min_power_kw: -11.0,
                frequency_target: 60.0,
                frequency_deadband: 0.02,
                droop_percent: 5.0,
            }
        );
        
        // Low frequency - should discharge
        let power = controller.calculate_frequency_response(59.95);
        assert!(power < 0.0, "Should discharge when frequency is low");
        
        // High frequency - should charge
        let power = controller.calculate_frequency_response(60.05);
        assert!(power > 0.0, "Should charge when frequency is high");
        
        // Within deadband - should be minimal
        let power = controller.calculate_frequency_response(60.01);
        assert!(power.abs() < 1.0, "Should be minimal within deadband");
    }
    
    #[test]
    fn test_power_limits() {
        let controller = crate::v2g::V2GController::new(
            crate::v2g::V2GConfig {
                max_power_kw: 11.0,
                min_power_kw: -11.0,
                frequency_target: 60.0,
                frequency_deadband: 0.02,
                droop_percent: 5.0,
            }
        );
        
        // Very low frequency - should be capped at min power
        let power = controller.calculate_frequency_response(59.0);
        assert!(power >= -11.0, "Should not exceed min power limit");
        
        // Very high frequency - should be capped at max power
        let power = controller.calculate_frequency_response(61.0);
        assert!(power <= 11.0, "Should not exceed max power limit");
    }
    
    #[test]
    fn test_price_arbitrage_decision() {
        let controller = crate::v2g::V2GController::new(
            crate::v2g::V2GConfig::default()
        );
        
        // High price - should discharge
        let action = controller.calculate_price_response(0.50, 70.0);
        assert!(action.power_kw < 0.0 || action.hold, "Should discharge at high price");
        
        // Low price - should charge
        let action = controller.calculate_price_response(0.05, 30.0);
        assert!(action.power_kw > 0.0 || action.hold, "Should charge at low price");
        
        // Low SOC - should not discharge even at high price
        let action = controller.calculate_price_response(0.50, 15.0);
        assert!(action.power_kw >= 0.0, "Should not discharge at low SOC");
    }
}

// ═══════════════════════════════════════════════════════════════════════════
// PYTHON BINDINGS TESTS
// ═══════════════════════════════════════════════════════════════════════════

#[cfg(test)]
mod python_binding_tests {
    use super::*;
    
    #[test]
    fn test_py_v2g_controller_creation() {
        // Test that PyO3 wrapper can be instantiated
        let controller = crate::python_bindings::PyV2GController::new(
            "127.0.0.1:61341".to_string()
        );
        
        assert!(!controller.is_connected());
    }
    
    #[test]
    fn test_py_power_schedule() {
        let schedule = crate::python_bindings::PyPowerSchedule {
            start_time: std::time::SystemTime::now(),
            end_time: std::time::SystemTime::now() + Duration::from_secs(3600),
            min_power_kw: 0.0,
            max_power_kw: 11.0,
            target_energy_kwh: 50.0,
        };
        
        assert_eq!(schedule.target_energy_kwh, 50.0);
        assert_eq!(schedule.max_power_kw, 11.0);
    }
}

// ═══════════════════════════════════════════════════════════════════════════
// INTEGRATION TESTS
// ═══════════════════════════════════════════════════════════════════════════

#[cfg(test)]
mod integration_tests {
    use super::*;
    
    #[tokio::test]
    async fn test_full_charging_session_flow() {
        // Create controller
        let config = crate::v2g::V2GConfig::default();
        let controller = crate::v2g::V2GController::new(config);
        
        // Create session
        let mut session = crate::session::ChargingSession::new(
            "integration-test".to_string(),
            crate::session::V2GMode::ChargingOnly,
        );
        
        // Simulate connection
        session.transition(crate::session::SessionEvent::Connected);
        
        // Create power delivery request
        let req = crate::messages::PowerDeliveryReq {
            session_id: session.id().to_string(),
            charging_profile: crate::messages::ChargingProfile {
                power_schedules: vec![
                    crate::messages::PowerScheduleEntry {
                        start_time: 0,
                        duration_seconds: 3600,
                        power_kw: 7.4,
                        min_power_kw: Some(0.0),
                        max_power_kw: Some(11.0),
                    }
                ],
            },
            departure_time: Some(28800),
            target_soc: Some(80.0),
        };
        
        // Encode message
        let codec = crate::codec::EXICodec::new();
        let encoded = codec.encode(&req).expect("Encoding failed");
        
        // Decode message
        let decoded: crate::messages::PowerDeliveryReq = 
            codec.decode(&encoded).expect("Decoding failed");
        
        // Process request
        session.set_target_soc(decoded.target_soc.unwrap_or(100.0));
        session.transition(crate::session::SessionEvent::ChargingStarted);
        
        // Simulate charging progress
        for soc in (30..=80).step_by(10) {
            session.update_soc(soc as f32);
            session.update_energy((soc - 20) as f32 * 0.5, 0.0);
            
            if session.target_reached() {
                session.transition(crate::session::SessionEvent::TargetReached);
                break;
            }
        }
        
        // Verify final state
        assert!(matches!(session.state(), crate::session::SessionState::Completed));
        assert!(session.energy_imported_kwh() > 0.0);
    }
    
    #[tokio::test]
    async fn test_frequency_regulation_flow() {
        let config = crate::v2g::V2GConfig {
            max_power_kw: 11.0,
            min_power_kw: -11.0,
            frequency_target: 60.0,
            frequency_deadband: 0.02,
            droop_percent: 5.0,
        };
        let controller = crate::v2g::V2GController::new(config);
        
        let mut session = crate::session::ChargingSession::new(
            "freq-reg-test".to_string(),
            crate::session::V2GMode::FrequencyRegulation,
        );
        
        session.transition(crate::session::SessionEvent::Connected);
        session.set_initial_soc(50.0);
        
        // Simulate frequency variations
        let frequencies = vec![59.95, 60.02, 59.98, 60.05, 60.00];
        
        for freq in frequencies {
            let power = controller.calculate_frequency_response(freq);
            
            // Update session based on power direction
            if power > 0.0 {
                session.update_energy(power * 0.1, 0.0); // Charging
            } else if power < 0.0 {
                session.update_energy(0.0, -power * 0.1); // Discharging
            }
        }
        
        // Should have both imported and exported energy
        // (depending on frequency variations)
        let total_energy = session.energy_imported_kwh() + session.energy_exported_kwh();
        assert!(total_energy > 0.0, "Should have processed some energy");
    }
}
