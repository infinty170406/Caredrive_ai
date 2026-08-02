#!/bin/bash
set -e

echo "Creating databases for CareDrive-AI Microservices..."

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
    CREATE DATABASE caredrive_identity_db;
    CREATE DATABASE caredrive_driver_db;
    CREATE DATABASE caredrive_screening_db;
    CREATE DATABASE caredrive_vision_db;
    CREATE DATABASE caredrive_sync_db;
    CREATE DATABASE caredrive_telemetry_db;
    CREATE DATABASE caredrive_notification_db;
    CREATE DATABASE caredrive_storage_db;
    CREATE DATABASE caredrive_audit_db;
EOSQL

echo "Databases created successfully!"
