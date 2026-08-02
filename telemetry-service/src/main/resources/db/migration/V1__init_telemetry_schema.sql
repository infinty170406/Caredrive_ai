CREATE TABLE IF NOT EXISTS ai_interference_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id UUID NOT NULL,
    log_timestamp TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    computed_tilt_angle_degree NUMERIC(4,2) NOT NULL,
    computed_distance_variance_cm NUMERIC(4,2) NOT NULL,
    cheat_warnings_triggered INTEGER NOT NULL DEFAULT 0,
    environment_lighting_status VARCHAR(20) NOT NULL CHECK (environment_lighting_status IN ('LOW', 'NORMAL', 'OVEREXPOSED')),
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_telemetry_session_id ON ai_interference_logs(session_id);
