CREATE TABLE IF NOT EXISTS ai_analysis_reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id UUID NOT NULL REFERENCES screening_sessions(id) ON DELETE CASCADE,
    prompt_name VARCHAR(100) NOT NULL,
    prompt_version VARCHAR(50) NOT NULL,
    ai_provider VARCHAR(50) NOT NULL,
    ai_model VARCHAR(100) NOT NULL,
    response_json TEXT NOT NULL,
    confidence NUMERIC(3,2),
    reliability VARCHAR(50),
    overall_risk VARCHAR(50),
    execution_duration_ms BIGINT,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_ai_report_session_id ON ai_analysis_reports(session_id);
