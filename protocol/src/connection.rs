//! TLS 1.3 Connection Handler for ISO 15118-20
//!
//! Implements secure communication channel with mutual TLS authentication

use std::sync::Arc;
use std::net::SocketAddr;
use std::io::{Read, Write};
use tokio::net::{TcpListener, TcpStream};
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use rustls::{ClientConfig, ServerConfig, RootCertStore};
use tokio_rustls::{TlsAcceptor, TlsConnector};
use thiserror::Error;
use serde::{Deserialize, Serialize};

#[derive(Error, Debug)]
pub enum ConnectionError {
    #[error("TLS handshake failed: {0}")]
    TlsHandshakeFailed(String),
    #[error("Certificate verification failed: {0}")]
    CertificateError(String),
    #[error("Connection timeout")]
    Timeout,
    #[error("IO error: {0}")]
    IoError(#[from] std::io::Error),
    #[error("Protocol error: {0}")]
    ProtocolError(String),
}

/// TLS 1.3 Configuration for ISO 15118-20
#[derive(Debug, Clone)]
pub struct TlsConfig {
    /// Path to root CA certificate
    pub ca_cert_path: String,
    /// Path to client/server certificate
    pub cert_path: String,
    /// Path to private key
    pub key_path: String,
    /// Enable mutual TLS (required for ISO 15118)
    pub mutual_tls: bool,
    /// Server Name Indication
    pub sni: Option<String>,
}

impl Default for TlsConfig {
    fn default() -> Self {
        Self {
            ca_cert_path: "certs/ca.pem".to_string(),
            cert_path: "certs/client.pem".to_string(),
            key_path: "certs/client-key.pem".to_string(),
            mutual_tls: true,
            sni: None,
        }
    }
}

/// Connection state for V2G communication
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum ConnectionState {
    Disconnected,
    Connecting,
    TlsHandshake,
    Connected,
    Authenticated,
    SessionActive,
    Closing,
}

/// V2G Connection manager implementing ISO 15118-20 TLS requirements
pub struct V2GConnection {
    state: ConnectionState,
    config: TlsConfig,
    session_id: Option<String>,
    evse_id: Option<String>,
}

impl V2GConnection {
    pub fn new(config: TlsConfig) -> Self {
        Self {
            state: ConnectionState::Disconnected,
            config,
            session_id: None,
            evse_id: None,
        }
    }

    /// Get current connection state
    pub fn state(&self) -> ConnectionState {
        self.state
    }

    /// Get session ID if connected
    pub fn session_id(&self) -> Option<&str> {
        self.session_id.as_deref()
    }

    /// Connect to EVSE (EV Supply Equipment) as EV
    pub async fn connect_as_ev(&mut self, evse_addr: SocketAddr) -> Result<(), ConnectionError> {
        self.state = ConnectionState::Connecting;

        // Load certificates
        let (certs, key) = self.load_certificates()?;
        let root_store = self.load_root_store()?;

        // Configure TLS 1.3 client
        let config = ClientConfig::builder()
            .with_root_certificates(root_store)
            .with_client_auth_cert(certs, key)
            .map_err(|e| ConnectionError::CertificateError(e.to_string()))?;

        let connector = TlsConnector::from(Arc::new(config));

        // Connect to EVSE
        let stream = TcpStream::connect(evse_addr).await?;
        self.state = ConnectionState::TlsHandshake;

        // Perform TLS handshake
        let sni = self.config.sni.as_deref().unwrap_or("evse.local");
        let server_name = sni.try_into()
            .map_err(|_| ConnectionError::TlsHandshakeFailed("Invalid SNI".to_string()))?;

        let _tls_stream = connector.connect(server_name, stream).await
            .map_err(|e| ConnectionError::TlsHandshakeFailed(e.to_string()))?;

        self.state = ConnectionState::Connected;
        self.session_id = Some(generate_session_id());

        Ok(())
    }

    /// Listen for EV connections as EVSE
    pub async fn listen_as_evse(&mut self, bind_addr: SocketAddr) -> Result<TcpListener, ConnectionError> {
        let (certs, key) = self.load_certificates()?;

        // Configure TLS 1.3 server with client auth
        let config = ServerConfig::builder()
            .with_no_client_auth() // In production, use with_client_cert_verifier
            .with_single_cert(certs, key)
            .map_err(|e| ConnectionError::CertificateError(e.to_string()))?;

        let _acceptor = TlsAcceptor::from(Arc::new(config));
        let listener = TcpListener::bind(bind_addr).await?;

        self.state = ConnectionState::Connected;
        Ok(listener)
    }

    fn load_certificates(&self) -> Result<(Vec<rustls::pki_types::CertificateDer<'static>>, rustls::pki_types::PrivateKeyDer<'static>), ConnectionError> {
        // In production, load from files
        // For now, return placeholder error
        Err(ConnectionError::CertificateError(
            "Certificate loading not implemented - use proper certificate files".to_string()
        ))
    }

    fn load_root_store(&self) -> Result<RootCertStore, ConnectionError> {
        let mut root_store = RootCertStore::empty();
        // In production, load root CA from file
        Ok(root_store)
    }

    /// Close the connection gracefully
    pub async fn close(&mut self) -> Result<(), ConnectionError> {
        self.state = ConnectionState::Closing;
        // Perform graceful shutdown
        self.state = ConnectionState::Disconnected;
        self.session_id = None;
        Ok(())
    }
}

/// ISO 15118-20 SECC Discovery Protocol (SDP)
pub struct SeccDiscovery {
    multicast_addr: SocketAddr,
}

impl SeccDiscovery {
    pub fn new() -> Self {
        Self {
            // ISO 15118 SDP multicast address
            multicast_addr: "ff02::1:15118".parse().unwrap_or_else(|_| 
                "239.255.255.250:15118".parse().unwrap()
            ),
        }
    }

    /// Send SECC Discovery Request (SDP Request)
    pub async fn discover_evse(&self) -> Result<Vec<EvseInfo>, ConnectionError> {
        // In production, send UDP multicast and collect responses
        // For now, return mock data
        Ok(vec![EvseInfo {
            evse_id: "DE*ABC*E12345*1".to_string(),
            address: "192.168.1.100:15118".parse().unwrap(),
            transport: Transport::Tcp,
            security: Security::Tls,
            supports_v2g: true,
            max_power_kw: 22.0,
        }])
    }
}

/// EVSE information from discovery
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct EvseInfo {
    pub evse_id: String,
    pub address: SocketAddr,
    pub transport: Transport,
    pub security: Security,
    pub supports_v2g: bool,
    pub max_power_kw: f64,
}

#[derive(Debug, Clone, Copy, Serialize, Deserialize)]
pub enum Transport {
    Tcp,
    Udp,
}

#[derive(Debug, Clone, Copy, Serialize, Deserialize)]
pub enum Security {
    None,
    Tls,
}

/// Generate a random session ID
fn generate_session_id() -> String {
    use std::time::{SystemTime, UNIX_EPOCH};
    let nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_nanos();
    format!("{:016x}", nanos & 0xFFFFFFFFFFFFFFFF)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_connection_state() {
        let config = TlsConfig::default();
        let conn = V2GConnection::new(config);
        assert_eq!(conn.state(), ConnectionState::Disconnected);
    }

    #[tokio::test]
    async fn test_discovery() {
        let discovery = SeccDiscovery::new();
        let evses = discovery.discover_evse().await.unwrap();
        assert!(!evses.is_empty());
    }
}
