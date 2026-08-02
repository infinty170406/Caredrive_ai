CREATE TABLE IF NOT EXISTS stored_documents (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id UUID NOT NULL,
    driver_id UUID NOT NULL,
    document_type VARCHAR(50) NOT NULL CHECK (document_type IN ('MEDICAL_CERTIFICATE_PDF', 'RAW_TELEMETRY_JSON')),
    file_name VARCHAR(255) NOT NULL,
    storage_path VARCHAR(500) NOT NULL,
    file_size_bytes BIGINT NOT NULL,
    sha256_hash VARCHAR(64) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_storage_session_id ON stored_documents(session_id);
CREATE INDEX IF NOT EXISTS idx_storage_driver_id ON stored_documents(driver_id);
