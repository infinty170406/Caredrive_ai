CREATE TABLE IF NOT EXISTS screening_sessions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    driver_id UUID NOT NULL,
    examiner_id UUID NOT NULL,
    session_date TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP,
    device_model VARCHAR(100) NOT NULL,
    ppi_used NUMERIC(6,2) NOT NULL,
    global_eligibility_result BOOLEAN NOT NULL DEFAULT FALSE,
    final_status VARCHAR(20) NOT NULL CHECK (final_status IN ('APTE', 'CONDITIONNEL', 'INAPTE')),
    client_created_at TIMESTAMP WITH TIME ZONE NOT NULL,
    client_updated_at TIMESTAMP WITH TIME ZONE NOT NULL,
    is_synced BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS visual_acuity_tests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id UUID NOT NULL REFERENCES screening_sessions(id) ON DELETE CASCADE,
    eye_tested VARCHAR(15) NOT NULL CHECK (eye_tested IN ('LEFT', 'RIGHT', 'BINOCULAR')),
    physical_distance_cm NUMERIC(5,2) NOT NULL,
    measured_acuity NUMERIC(3,2) NOT NULL,
    is_compliant BOOLEAN NOT NULL,
    total_optotypes_presented INTEGER NOT NULL,
    correct_answers INTEGER NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS low_vision_tests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id UUID NOT NULL REFERENCES screening_sessions(id) ON DELETE CASCADE,
    eye_tested VARCHAR(10) NOT NULL CHECK (eye_tested IN ('OD', 'OG')),
    light_perception BOOLEAN NOT NULL DEFAULT FALSE,
    finger_counting BOOLEAN NOT NULL DEFAULT FALSE,
    hand_movement BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS glare_recovery_tests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    session_id UUID NOT NULL REFERENCES screening_sessions(id) ON DELETE CASCADE,
    recovery_time_seconds NUMERIC(4,2) NOT NULL,
    is_compliant BOOLEAN NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_screening_driver_id ON screening_sessions(driver_id);
CREATE INDEX IF NOT EXISTS idx_screening_examiner_id ON screening_sessions(examiner_id);
