-- ═══════════════════════════════════════════════════════════════════════════
-- A.R.C. Database Schema Initialization
-- Autonomous Resilient Circuit - Main Database
-- ═══════════════════════════════════════════════════════════════════════════

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ═══════════════════════════════════════════════════════════════════════════
-- DEVICES TABLE
-- ═══════════════════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS devices (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    device_type VARCHAR(50) NOT NULL,
    name VARCHAR(255) NOT NULL,
    manufacturer VARCHAR(255),
    model VARCHAR(255),
    firmware_version VARCHAR(50),
    ip_address INET,
    mac_address MACADDR,
    
    -- Capabilities
    max_power_kw DECIMAL(10, 2),
    min_power_kw DECIMAL(10, 2),
    capacity_kwh DECIMAL(10, 2),
    supports_v2g BOOLEAN DEFAULT FALSE,
    supports_bidirectional BOOLEAN DEFAULT FALSE,
    
    -- State
    status VARCHAR(20) DEFAULT 'offline',
    current_power_kw DECIMAL(10, 2),
    state_of_charge DECIMAL(5, 2),
    
    -- Metadata
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_seen_at TIMESTAMP WITH TIME ZONE,
    
    CONSTRAINT valid_status CHECK (status IN ('online', 'offline', 'charging', 'discharging', 'idle', 'error'))
);

CREATE INDEX idx_devices_type ON devices(device_type);
CREATE INDEX idx_devices_status ON devices(status);

-- ═══════════════════════════════════════════════════════════════════════════
-- V2G SESSIONS TABLE
-- ═══════════════════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS v2g_sessions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    device_id UUID NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
    vehicle_id VARCHAR(50),
    
    -- Session details
    mode VARCHAR(30) NOT NULL,
    status VARCHAR(30) DEFAULT 'initializing',
    
    -- Energy tracking
    target_soc DECIMAL(5, 2),
    current_soc DECIMAL(5, 2),
    energy_imported_kwh DECIMAL(10, 3) DEFAULT 0,
    energy_exported_kwh DECIMAL(10, 3) DEFAULT 0,
    
    -- Power constraints
    max_import_power_kw DECIMAL(10, 2),
    max_export_power_kw DECIMAL(10, 2),
    current_power_kw DECIMAL(10, 2) DEFAULT 0,
    
    -- Financial
    revenue_earned DECIMAL(12, 4) DEFAULT 0,
    cost_incurred DECIMAL(12, 4) DEFAULT 0,
    
    -- Timestamps
    started_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    ended_at TIMESTAMP WITH TIME ZONE,
    
    CONSTRAINT valid_mode CHECK (mode IN ('charging_only', 'bidirectional_manual', 'frequency_regulation', 'price_arbitrage', 'backup_power')),
    CONSTRAINT valid_session_status CHECK (status IN ('initializing', 'connected', 'charging', 'discharging', 'idle', 'paused', 'completed', 'error'))
);

CREATE INDEX idx_v2g_sessions_device ON v2g_sessions(device_id);
CREATE INDEX idx_v2g_sessions_status ON v2g_sessions(status);
CREATE INDEX idx_v2g_sessions_started ON v2g_sessions(started_at);

-- ═══════════════════════════════════════════════════════════════════════════
-- ZK ATTESTATIONS TABLE
-- ═══════════════════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS zk_attestations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    commitment BYTEA NOT NULL UNIQUE,
    nullifier_hash BYTEA,
    
    -- Attestation type
    attestation_type VARCHAR(30) NOT NULL,
    
    -- On-chain reference
    tx_hash VARCHAR(66),
    block_number BIGINT,
    
    -- Status
    status VARCHAR(20) DEFAULT 'pending',
    verified_at TIMESTAMP WITH TIME ZONE,
    
    -- Metadata (non-sensitive)
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT valid_attestation_type CHECK (attestation_type IN ('energy_generation', 'energy_consumption', 'grid_export', 'grid_import', 'v2g_session')),
    CONSTRAINT valid_attestation_status CHECK (status IN ('pending', 'submitted', 'confirmed', 'failed', 'spent'))
);

CREATE INDEX idx_zk_attestations_commitment ON zk_attestations(commitment);
CREATE INDEX idx_zk_attestations_status ON zk_attestations(status);

-- ═══════════════════════════════════════════════════════════════════════════
-- ARBITRAGE ACTIONS TABLE
-- ═══════════════════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS arbitrage_actions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    device_id UUID REFERENCES devices(id) ON DELETE SET NULL,
    session_id UUID REFERENCES v2g_sessions(id) ON DELETE SET NULL,
    
    -- Action details
    action_type VARCHAR(30) NOT NULL,
    power_kw DECIMAL(10, 2) NOT NULL,
    duration_seconds INTEGER NOT NULL,
    
    -- Decision factors
    grid_frequency_hz DECIMAL(6, 4),
    electricity_price DECIMAL(8, 4),
    state_of_charge DECIMAL(5, 2),
    confidence DECIMAL(3, 2),
    
    -- Outcome
    executed BOOLEAN DEFAULT FALSE,
    revenue_impact DECIMAL(12, 4),
    
    -- Timestamps
    decided_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    executed_at TIMESTAMP WITH TIME ZONE,
    
    CONSTRAINT valid_action_type CHECK (action_type IN ('charge', 'discharge', 'hold', 'frequency_up', 'frequency_down'))
);

CREATE INDEX idx_arbitrage_actions_device ON arbitrage_actions(device_id);
CREATE INDEX idx_arbitrage_actions_decided ON arbitrage_actions(decided_at);

-- ═══════════════════════════════════════════════════════════════════════════
-- ML MODEL METADATA TABLE
-- ═══════════════════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS ml_models (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(255) NOT NULL,
    version VARCHAR(50) NOT NULL,
    model_type VARCHAR(50) NOT NULL,
    
    -- Configuration
    config JSONB,
    
    -- Performance metrics
    accuracy DECIMAL(5, 4),
    inference_latency_ms DECIMAL(10, 3),
    
    -- Status
    is_active BOOLEAN DEFAULT FALSE,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    deployed_at TIMESTAMP WITH TIME ZONE,
    
    CONSTRAINT unique_model_version UNIQUE (name, version)
);

-- ═══════════════════════════════════════════════════════════════════════════
-- USER PREFERENCES TABLE
-- ═══════════════════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS user_preferences (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL,
    
    -- Energy preferences
    min_soc_threshold DECIMAL(5, 2) DEFAULT 20.0,
    max_soc_threshold DECIMAL(5, 2) DEFAULT 80.0,
    allow_v2g BOOLEAN DEFAULT TRUE,
    allow_frequency_regulation BOOLEAN DEFAULT TRUE,
    
    -- Price thresholds
    max_charge_price DECIMAL(8, 4),
    min_discharge_price DECIMAL(8, 4),
    
    -- Schedule
    preferred_charge_start TIME,
    preferred_charge_end TIME,
    
    -- UI preferences
    theme VARCHAR(20) DEFAULT 'dark',
    generative_ui_enabled BOOLEAN DEFAULT TRUE,
    
    -- Notifications
    notify_session_complete BOOLEAN DEFAULT TRUE,
    notify_price_alerts BOOLEAN DEFAULT TRUE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ═══════════════════════════════════════════════════════════════════════════
-- FUNCTIONS
-- ═══════════════════════════════════════════════════════════════════════════

-- Auto-update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply triggers
CREATE TRIGGER update_devices_updated_at
    BEFORE UPDATE ON devices
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_user_preferences_updated_at
    BEFORE UPDATE ON user_preferences
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- ═══════════════════════════════════════════════════════════════════════════
-- SEED DATA (Development)
-- ═══════════════════════════════════════════════════════════════════════════

-- Insert sample devices
INSERT INTO devices (device_type, name, manufacturer, model, max_power_kw, capacity_kwh, supports_v2g, supports_bidirectional, status)
VALUES 
    ('ev_charger', 'Main EV Charger', 'Wallbox', 'Pulsar Plus', 11.0, NULL, TRUE, TRUE, 'online'),
    ('battery', 'Home Battery', 'Tesla', 'Powerwall 2', 5.0, 13.5, FALSE, TRUE, 'online'),
    ('solar_inverter', 'Solar Inverter', 'Enphase', 'IQ8+', 7.6, NULL, FALSE, FALSE, 'online'),
    ('smart_meter', 'Grid Meter', 'Sense', 'Home Energy Monitor', NULL, NULL, FALSE, FALSE, 'online')
ON CONFLICT DO NOTHING;

-- ═══════════════════════════════════════════════════════════════════════════
-- GRANTS
-- ═══════════════════════════════════════════════════════════════════════════
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO arc;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO arc;
