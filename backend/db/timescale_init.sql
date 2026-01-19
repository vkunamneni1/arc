-- ═══════════════════════════════════════════════════════════════════════════
-- A.R.C. TimescaleDB Schema Initialization
-- Time-Series Telemetry Database
-- ═══════════════════════════════════════════════════════════════════════════

-- Enable TimescaleDB extension
CREATE EXTENSION IF NOT EXISTS timescaledb CASCADE;

-- ═══════════════════════════════════════════════════════════════════════════
-- POWER TELEMETRY HYPERTABLE
-- ═══════════════════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS power_telemetry (
    time TIMESTAMPTZ NOT NULL,
    device_id UUID NOT NULL,
    
    -- Power measurements
    power_kw DECIMAL(10, 3),
    voltage_v DECIMAL(8, 2),
    current_a DECIMAL(8, 3),
    frequency_hz DECIMAL(6, 4),
    power_factor DECIMAL(4, 3),
    
    -- Energy totals
    energy_imported_kwh DECIMAL(12, 4),
    energy_exported_kwh DECIMAL(12, 4),
    
    -- State
    state_of_charge DECIMAL(5, 2),
    temperature_c DECIMAL(5, 2)
);

SELECT create_hypertable('power_telemetry', 'time', if_not_exists => TRUE);

-- Compression policy (compress after 7 days)
ALTER TABLE power_telemetry SET (
    timescaledb.compress,
    timescaledb.compress_segmentby = 'device_id'
);

SELECT add_compression_policy('power_telemetry', INTERVAL '7 days', if_not_exists => TRUE);

-- Retention policy (keep 1 year of data)
SELECT add_retention_policy('power_telemetry', INTERVAL '1 year', if_not_exists => TRUE);

-- Continuous aggregate for hourly power summary
CREATE MATERIALIZED VIEW IF NOT EXISTS power_hourly
WITH (timescaledb.continuous) AS
SELECT 
    time_bucket('1 hour', time) AS bucket,
    device_id,
    AVG(power_kw) AS avg_power_kw,
    MAX(power_kw) AS max_power_kw,
    MIN(power_kw) AS min_power_kw,
    SUM(CASE WHEN power_kw > 0 THEN power_kw * (1.0/3600.0) ELSE 0 END) AS energy_imported_kwh,
    SUM(CASE WHEN power_kw < 0 THEN ABS(power_kw) * (1.0/3600.0) ELSE 0 END) AS energy_exported_kwh,
    AVG(state_of_charge) AS avg_soc,
    AVG(temperature_c) AS avg_temp
FROM power_telemetry
GROUP BY bucket, device_id
WITH NO DATA;

SELECT add_continuous_aggregate_policy('power_hourly',
    start_offset => INTERVAL '3 hours',
    end_offset => INTERVAL '1 hour',
    schedule_interval => INTERVAL '1 hour',
    if_not_exists => TRUE
);

-- ═══════════════════════════════════════════════════════════════════════════
-- GRID FREQUENCY TELEMETRY
-- ═══════════════════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS grid_telemetry (
    time TIMESTAMPTZ NOT NULL,
    
    -- Grid measurements
    frequency_hz DECIMAL(8, 5) NOT NULL,
    voltage_v DECIMAL(8, 2),
    
    -- Market data
    electricity_price DECIMAL(10, 4),
    carbon_intensity DECIMAL(8, 4),
    
    -- Region
    grid_region VARCHAR(20) DEFAULT 'CAISO'
);

SELECT create_hypertable('grid_telemetry', 'time', if_not_exists => TRUE);

-- Index for fast frequency lookups
CREATE INDEX IF NOT EXISTS idx_grid_frequency ON grid_telemetry (time DESC, frequency_hz);

-- ═══════════════════════════════════════════════════════════════════════════
-- ML INFERENCE METRICS
-- ═══════════════════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS ml_metrics (
    time TIMESTAMPTZ NOT NULL,
    model_id UUID NOT NULL,
    
    -- Performance
    inference_latency_ms DECIMAL(10, 3) NOT NULL,
    batch_size INTEGER DEFAULT 1,
    
    -- Accuracy metrics
    prediction_confidence DECIMAL(4, 3),
    prediction_error DECIMAL(10, 6),
    
    -- Resource usage
    memory_mb DECIMAL(10, 2),
    gpu_utilization DECIMAL(5, 2)
);

SELECT create_hypertable('ml_metrics', 'time', if_not_exists => TRUE);

-- Continuous aggregate for model performance monitoring
CREATE MATERIALIZED VIEW IF NOT EXISTS ml_performance_5min
WITH (timescaledb.continuous) AS
SELECT 
    time_bucket('5 minutes', time) AS bucket,
    model_id,
    AVG(inference_latency_ms) AS avg_latency_ms,
    PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY inference_latency_ms) AS p95_latency_ms,
    MAX(inference_latency_ms) AS max_latency_ms,
    COUNT(*) AS inference_count,
    AVG(prediction_confidence) AS avg_confidence
FROM ml_metrics
GROUP BY bucket, model_id
WITH NO DATA;

SELECT add_continuous_aggregate_policy('ml_performance_5min',
    start_offset => INTERVAL '15 minutes',
    end_offset => INTERVAL '5 minutes',
    schedule_interval => INTERVAL '5 minutes',
    if_not_exists => TRUE
);

-- ═══════════════════════════════════════════════════════════════════════════
-- V2G SESSION TELEMETRY
-- ═══════════════════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS v2g_telemetry (
    time TIMESTAMPTZ NOT NULL,
    session_id UUID NOT NULL,
    device_id UUID NOT NULL,
    
    -- Power flow
    power_kw DECIMAL(10, 3) NOT NULL,
    direction VARCHAR(10) NOT NULL, -- 'import' or 'export'
    
    -- State
    state_of_charge DECIMAL(5, 2),
    session_status VARCHAR(20),
    
    -- Economics
    cumulative_revenue DECIMAL(12, 4),
    current_price DECIMAL(10, 4),
    
    CONSTRAINT valid_direction CHECK (direction IN ('import', 'export', 'idle'))
);

SELECT create_hypertable('v2g_telemetry', 'time', if_not_exists => TRUE);

CREATE INDEX IF NOT EXISTS idx_v2g_telemetry_session ON v2g_telemetry (session_id, time DESC);

-- ═══════════════════════════════════════════════════════════════════════════
-- ARBITRAGE DECISION LOG
-- ═══════════════════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS arbitrage_log (
    time TIMESTAMPTZ NOT NULL,
    
    -- Decision context
    grid_frequency_hz DECIMAL(6, 4) NOT NULL,
    electricity_price DECIMAL(10, 4) NOT NULL,
    available_capacity_kwh DECIMAL(10, 2),
    state_of_charge DECIMAL(5, 2),
    
    -- Decision
    action VARCHAR(20) NOT NULL,
    power_kw DECIMAL(10, 2) NOT NULL,
    confidence DECIMAL(4, 3) NOT NULL,
    
    -- Model info
    model_version VARCHAR(50),
    
    -- Outcome (filled later)
    actual_revenue DECIMAL(12, 4),
    was_optimal BOOLEAN
);

SELECT create_hypertable('arbitrage_log', 'time', if_not_exists => TRUE);

-- ═══════════════════════════════════════════════════════════════════════════
-- HELPER FUNCTIONS
-- ═══════════════════════════════════════════════════════════════════════════

-- Get latest power reading for a device
CREATE OR REPLACE FUNCTION get_latest_power(p_device_id UUID)
RETURNS TABLE (
    power_kw DECIMAL,
    state_of_charge DECIMAL,
    last_updated TIMESTAMPTZ
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        pt.power_kw,
        pt.state_of_charge,
        pt.time as last_updated
    FROM power_telemetry pt
    WHERE pt.device_id = p_device_id
    ORDER BY pt.time DESC
    LIMIT 1;
END;
$$ LANGUAGE plpgsql;

-- Get energy summary for time range
CREATE OR REPLACE FUNCTION get_energy_summary(
    p_device_id UUID,
    p_start TIMESTAMPTZ,
    p_end TIMESTAMPTZ
)
RETURNS TABLE (
    total_imported_kwh DECIMAL,
    total_exported_kwh DECIMAL,
    avg_power_kw DECIMAL,
    max_power_kw DECIMAL
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        SUM(CASE WHEN power_kw > 0 THEN power_kw * (EXTRACT(EPOCH FROM (LEAD(time) OVER (ORDER BY time) - time)) / 3600.0) ELSE 0 END)::DECIMAL as total_imported_kwh,
        SUM(CASE WHEN power_kw < 0 THEN ABS(power_kw) * (EXTRACT(EPOCH FROM (LEAD(time) OVER (ORDER BY time) - time)) / 3600.0) ELSE 0 END)::DECIMAL as total_exported_kwh,
        AVG(power_kw)::DECIMAL as avg_power_kw,
        MAX(ABS(power_kw))::DECIMAL as max_power_kw
    FROM power_telemetry
    WHERE device_id = p_device_id
      AND time BETWEEN p_start AND p_end;
END;
$$ LANGUAGE plpgsql;

-- ═══════════════════════════════════════════════════════════════════════════
-- GRANTS
-- ═══════════════════════════════════════════════════════════════════════════
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO arc;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO arc;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO arc;
