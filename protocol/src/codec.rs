//! EXI (Efficient XML Interchange) Codec for ISO 15118-20
//!
//! Implements encoding/decoding of EXI streams used in V2G communication

use bitstream_io::{BigEndian, BitRead, BitReader, BitWrite, BitWriter};
use serde::{Deserialize, Serialize};
use std::io::{Cursor, Read, Write};
use thiserror::Error;

#[derive(Error, Debug)]
pub enum ExiError {
    #[error("Invalid EXI header")]
    InvalidHeader,
    #[error("Unsupported EXI version: {0}")]
    UnsupportedVersion(u8),
    #[error("Decode error: {0}")]
    DecodeError(String),
    #[error("Encode error: {0}")]
    EncodeError(String),
    #[error("IO error: {0}")]
    IoError(#[from] std::io::Error),
}

/// EXI Options as defined in ISO 15118-20
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ExiOptions {
    pub alignment: Alignment,
    pub preserve_comments: bool,
    pub preserve_pis: bool,
    pub preserve_dtd: bool,
    pub preserve_prefixes: bool,
    pub preserve_lexical_values: bool,
    pub strict_mode: bool,
    pub schema_id: Option<String>,
}

impl Default for ExiOptions {
    fn default() -> Self {
        Self {
            alignment: Alignment::BitPacked,
            preserve_comments: false,
            preserve_pis: false,
            preserve_dtd: false,
            preserve_prefixes: false,
            preserve_lexical_values: false,
            strict_mode: true,
            schema_id: Some("urn:iso:15118:20:CommonMessages".to_string()),
        }
    }
}

#[derive(Debug, Clone, Copy, Serialize, Deserialize, PartialEq)]
pub enum Alignment {
    BitPacked,
    ByteAligned,
    PreCompression,
    Compression,
}

/// EXI Event types for V2G messages
#[derive(Debug, Clone, PartialEq)]
pub enum ExiEvent {
    StartDocument,
    EndDocument,
    StartElement(String, Option<String>), // (name, namespace)
    EndElement,
    Attribute(String, String),            // (name, value)
    Characters(String),
    Comment(String),
    ProcessingInstruction(String, String),
}

/// EXI Codec for ISO 15118-20 V2G messages
pub struct ExiCodec {
    options: ExiOptions,
}

impl ExiCodec {
    pub fn new(options: ExiOptions) -> Self {
        Self { options }
    }

    pub fn with_iso15118_defaults() -> Self {
        Self::new(ExiOptions {
            alignment: Alignment::BitPacked,
            strict_mode: true,
            schema_id: Some("urn:iso:15118:20:CommonMessages".to_string()),
            ..Default::default()
        })
    }

    /// Encode a V2G message to EXI bytes
    pub fn encode(&self, events: &[ExiEvent]) -> Result<Vec<u8>, ExiError> {
        let mut buffer = Vec::new();
        {
            let mut writer = BitWriter::endian(&mut buffer, BigEndian);

            // Write EXI header
            self.write_header(&mut writer)?;

            // Encode events
            for event in events {
                self.encode_event(&mut writer, event)?;
            }
        }
        Ok(buffer)
    }

    /// Decode EXI bytes to V2G events
    pub fn decode(&self, data: &[u8]) -> Result<Vec<ExiEvent>, ExiError> {
        let cursor = Cursor::new(data);
        let mut reader = BitReader::endian(cursor, BigEndian);

        // Read and validate header
        self.read_header(&mut reader)?;

        // Decode events
        let mut events = Vec::new();
        while let Ok(event) = self.decode_event(&mut reader) {
            events.push(event);
        }

        Ok(events)
    }

    fn write_header<W: Write>(&self, writer: &mut BitWriter<W, BigEndian>) -> Result<(), ExiError> {
        // EXI Cookie: $ (0x24) - optional distinguishing bits
        writer.write(8, 0x24u8)?;

        // EXI Version: 1 (ISO 15118-20 uses EXI 1.0)
        writer.write(1, 0u8)?; // Version number follows
        writer.write(4, 0u8)?; // Version 1.0 = 0b0000

        // Options presence bit
        writer.write(1, 1u8)?; // Options present

        // Alignment option
        let alignment_bits = match self.options.alignment {
            Alignment::BitPacked => 0b00,
            Alignment::ByteAligned => 0b01,
            Alignment::PreCompression => 0b10,
            Alignment::Compression => 0b11,
        };
        writer.write(2, alignment_bits)?;

        // Strict mode
        writer.write(1, if self.options.strict_mode { 1u8 } else { 0u8 })?;

        Ok(())
    }

    fn read_header<R: Read>(&self, reader: &mut BitReader<R, BigEndian>) -> Result<(), ExiError> {
        // Read EXI Cookie
        let cookie: u8 = reader.read(8)?;
        if cookie != 0x24 {
            return Err(ExiError::InvalidHeader);
        }

        // Read version
        let has_version: u8 = reader.read(1)?;
        if has_version == 0 {
            let version: u8 = reader.read(4)?;
            if version > 1 {
                return Err(ExiError::UnsupportedVersion(version));
            }
        }

        // Read options presence
        let _has_options: u8 = reader.read(1)?;

        Ok(())
    }

    fn encode_event<W: Write>(
        &self,
        writer: &mut BitWriter<W, BigEndian>,
        event: &ExiEvent,
    ) -> Result<(), ExiError> {
        match event {
            ExiEvent::StartDocument => {
                writer.write(3, 0b000u8)?; // SD event code
            }
            ExiEvent::EndDocument => {
                writer.write(3, 0b001u8)?; // ED event code
            }
            ExiEvent::StartElement(name, namespace) => {
                writer.write(3, 0b010u8)?; // SE event code
                self.write_string(writer, name)?;
                if let Some(ns) = namespace {
                    writer.write(1, 1u8)?;
                    self.write_string(writer, ns)?;
                } else {
                    writer.write(1, 0u8)?;
                }
            }
            ExiEvent::EndElement => {
                writer.write(3, 0b011u8)?; // EE event code
            }
            ExiEvent::Attribute(name, value) => {
                writer.write(3, 0b100u8)?; // AT event code
                self.write_string(writer, name)?;
                self.write_string(writer, value)?;
            }
            ExiEvent::Characters(text) => {
                writer.write(3, 0b101u8)?; // CH event code
                self.write_string(writer, text)?;
            }
            ExiEvent::Comment(text) => {
                writer.write(3, 0b110u8)?; // CM event code
                self.write_string(writer, text)?;
            }
            ExiEvent::ProcessingInstruction(target, data) => {
                writer.write(3, 0b111u8)?; // PI event code
                self.write_string(writer, target)?;
                self.write_string(writer, data)?;
            }
        }
        Ok(())
    }

    fn decode_event<R: Read>(
        &self,
        reader: &mut BitReader<R, BigEndian>,
    ) -> Result<ExiEvent, ExiError> {
        let event_code: u8 = reader.read(3)?;

        match event_code {
            0b000 => Ok(ExiEvent::StartDocument),
            0b001 => Ok(ExiEvent::EndDocument),
            0b010 => {
                let name = self.read_string(reader)?;
                let has_ns: u8 = reader.read(1)?;
                let namespace = if has_ns == 1 {
                    Some(self.read_string(reader)?)
                } else {
                    None
                };
                Ok(ExiEvent::StartElement(name, namespace))
            }
            0b011 => Ok(ExiEvent::EndElement),
            0b100 => {
                let name = self.read_string(reader)?;
                let value = self.read_string(reader)?;
                Ok(ExiEvent::Attribute(name, value))
            }
            0b101 => {
                let text = self.read_string(reader)?;
                Ok(ExiEvent::Characters(text))
            }
            0b110 => {
                let text = self.read_string(reader)?;
                Ok(ExiEvent::Comment(text))
            }
            0b111 => {
                let target = self.read_string(reader)?;
                let data = self.read_string(reader)?;
                Ok(ExiEvent::ProcessingInstruction(target, data))
            }
            _ => Err(ExiError::DecodeError(format!(
                "Unknown event code: {}",
                event_code
            ))),
        }
    }

    fn write_string<W: Write>(
        &self,
        writer: &mut BitWriter<W, BigEndian>,
        s: &str,
    ) -> Result<(), ExiError> {
        let bytes = s.as_bytes();
        // Write length as unsigned integer
        self.write_unsigned(writer, bytes.len() as u64)?;
        // Write string bytes
        for byte in bytes {
            writer.write(8, *byte)?;
        }
        Ok(())
    }

    fn read_string<R: Read>(&self, reader: &mut BitReader<R, BigEndian>) -> Result<String, ExiError> {
        let len = self.read_unsigned(reader)? as usize;
        let mut bytes = vec![0u8; len];
        for byte in bytes.iter_mut() {
            *byte = reader.read(8)?;
        }
        String::from_utf8(bytes).map_err(|e| ExiError::DecodeError(e.to_string()))
    }

    fn write_unsigned<W: Write>(
        &self,
        writer: &mut BitWriter<W, BigEndian>,
        value: u64,
    ) -> Result<(), ExiError> {
        // EXI Unsigned Integer encoding
        let mut val = value;
        loop {
            let byte = (val & 0x7F) as u8;
            val >>= 7;
            if val == 0 {
                writer.write(8, byte)?;
                break;
            } else {
                writer.write(8, byte | 0x80)?;
            }
        }
        Ok(())
    }

    fn read_unsigned<R: Read>(&self, reader: &mut BitReader<R, BigEndian>) -> Result<u64, ExiError> {
        let mut result: u64 = 0;
        let mut shift = 0;
        loop {
            let byte: u8 = reader.read(8)?;
            result |= ((byte & 0x7F) as u64) << shift;
            if byte & 0x80 == 0 {
                break;
            }
            shift += 7;
        }
        Ok(result)
    }
}

/// ISO 15118-20 specific message encoder
pub struct Iso15118Codec {
    exi: ExiCodec,
}

impl Iso15118Codec {
    pub fn new() -> Self {
        Self {
            exi: ExiCodec::with_iso15118_defaults(),
        }
    }

    /// Encode a V2G message body
    pub fn encode_v2g_message(&self, message_type: &str, body: &[ExiEvent]) -> Result<Vec<u8>, ExiError> {
        let mut events = vec![
            ExiEvent::StartDocument,
            ExiEvent::StartElement(
                "V2G_Message".to_string(),
                Some("urn:iso:15118:20:CommonMessages".to_string()),
            ),
            ExiEvent::StartElement("Header".to_string(), None),
            ExiEvent::StartElement("SessionID".to_string(), None),
            ExiEvent::Characters(uuid::Uuid::new_v4().to_string()),
            ExiEvent::EndElement, // SessionID
            ExiEvent::StartElement("TimeStamp".to_string(), None),
            ExiEvent::Characters(chrono::Utc::now().timestamp().to_string()),
            ExiEvent::EndElement, // TimeStamp
            ExiEvent::EndElement, // Header
            ExiEvent::StartElement("Body".to_string(), None),
            ExiEvent::StartElement(message_type.to_string(), None),
        ];

        events.extend(body.iter().cloned());

        events.extend(vec![
            ExiEvent::EndElement, // message_type
            ExiEvent::EndElement, // Body
            ExiEvent::EndElement, // V2G_Message
            ExiEvent::EndDocument,
        ]);

        self.exi.encode(&events)
    }

    /// Decode a V2G message
    pub fn decode_v2g_message(&self, data: &[u8]) -> Result<(String, Vec<ExiEvent>), ExiError> {
        let events = self.exi.decode(data)?;
        
        // Extract message type and body events
        let mut message_type = String::new();
        let mut body_events = Vec::new();
        let mut in_body = false;
        let mut depth = 0;

        for event in events {
            match &event {
                ExiEvent::StartElement(name, _) => {
                    if name == "Body" {
                        in_body = true;
                    } else if in_body && depth == 0 {
                        message_type = name.clone();
                        depth = 1;
                    } else if in_body && depth > 0 {
                        body_events.push(event);
                        depth += 1;
                    }
                }
                ExiEvent::EndElement => {
                    if in_body && depth > 1 {
                        body_events.push(event);
                        depth -= 1;
                    } else if in_body && depth == 1 {
                        depth = 0;
                    } else if in_body && depth == 0 {
                        in_body = false;
                    }
                }
                _ if in_body && depth > 0 => {
                    body_events.push(event);
                }
                _ => {}
            }
        }

        Ok((message_type, body_events))
    }
}

// Add uuid dependency
mod uuid {
    pub struct Uuid;
    impl Uuid {
        pub fn new_v4() -> Self {
            Uuid
        }
    }
    impl std::fmt::Display for Uuid {
        fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
            // Simple UUID v4 generation
            use std::time::{SystemTime, UNIX_EPOCH};
            let nanos = SystemTime::now()
                .duration_since(UNIX_EPOCH)
                .unwrap()
                .as_nanos();
            write!(f, "{:032x}", nanos)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_exi_roundtrip() {
        let codec = ExiCodec::with_iso15118_defaults();
        
        let events = vec![
            ExiEvent::StartDocument,
            ExiEvent::StartElement("Test".to_string(), None),
            ExiEvent::Characters("Hello V2G".to_string()),
            ExiEvent::EndElement,
            ExiEvent::EndDocument,
        ];

        let encoded = codec.encode(&events).unwrap();
        let decoded = codec.decode(&encoded).unwrap();

        assert_eq!(events.len(), decoded.len());
    }

    #[test]
    fn test_iso15118_message() {
        let codec = Iso15118Codec::new();
        
        let body = vec![
            ExiEvent::StartElement("EVPowerDeliveryMode".to_string(), None),
            ExiEvent::Characters("DC_BidirectionalPowerDelivery".to_string()),
            ExiEvent::EndElement,
        ];

        let encoded = codec.encode_v2g_message("PowerDeliveryReq", &body).unwrap();
        assert!(!encoded.is_empty());
    }
}
