-- =============================================================================
-- Script   : 05_staging_load.sql
-- Project  : Land Registration System
-- Student  : Manzi Fred
-- ID       : 26634
-- Group    : A
-- Purpose  : Create staging table and load raw CSV data
-- Run as   : fred_admin connected to man_26634_fred_landregistration_db
-- =============================================================================

-- =============================================================================
-- STEP 1: Create staging table — ALL columns as VARCHAR2 to accept any data
-- =============================================================================
CREATE TABLE stg_land_records (
    parcel_id           VARCHAR2(50),
    owner_name          VARCHAR2(200),
    national_id         VARCHAR2(50),
    dob                 VARCHAR2(50),
    phone               VARCHAR2(50),
    district            VARCHAR2(100),
    sector              VARCHAR2(100),
    cell                VARCHAR2(100),
    land_type           VARCHAR2(50),
    size_m2             VARCHAR2(50),
    reg_date            VARCHAR2(50),
    reg_status          VARCHAR2(50),
    val_date            VARCHAR2(50),
    val_amount          VARCHAR2(50),
    assessed_by         VARCHAR2(100),
    transfer_date       VARCHAR2(50),
    prev_owner          VARCHAR2(200),
    transfer_reason     VARCHAR2(100),
    dispute_status      VARCHAR2(50),
    dispute_description VARCHAR2(500),
    load_date           DATE DEFAULT SYSDATE
)
TABLESPACE landregistration_data;

-- =============================================================================
-- STEP 2: Load data using INSERT statements from the raw CSV
-- (In class: use SQL Developer Import Wizard on land_records.csv)
-- Instructions for SQL Developer Import:
-- 1. Right-click STG_LAND_RECORDS → Import Data
-- 2. Browse to data/raw/land_records.csv
-- 3. Set all column mappings to VARCHAR2
-- 4. Click Finish
-- =============================================================================

-- After import, verify row count
SELECT COUNT(*) AS total_rows_loaded FROM stg_land_records;

-- Preview first 5 rows
SELECT * FROM stg_land_records FETCH FIRST 5 ROWS ONLY;

-- =============================================================================
-- STEP 3: Check data quality issues
-- =============================================================================

-- Missing values
SELECT
    COUNT(*) AS total_rows,
    SUM(CASE WHEN parcel_id IS NULL THEN 1 ELSE 0 END) AS missing_parcel_id,
    SUM(CASE WHEN owner_name IS NULL THEN 1 ELSE 0 END) AS missing_owner,
    SUM(CASE WHEN reg_date IS NULL THEN 1 ELSE 0 END) AS missing_reg_date,
    SUM(CASE WHEN val_amount IS NULL OR val_amount = '' THEN 1 ELSE 0 END) AS missing_val_amount,
    SUM(CASE WHEN transfer_date IS NULL OR transfer_date = '' THEN 1 ELSE 0 END) AS no_transfer,
    SUM(CASE WHEN dispute_status = 'None' OR dispute_status IS NULL THEN 1 ELSE 0 END) AS no_dispute
FROM stg_land_records;

-- Duplicate parcel IDs
SELECT parcel_id, COUNT(*) AS cnt
FROM stg_land_records
GROUP BY parcel_id
HAVING COUNT(*) > 1;

-- Distinct land types (check for bad values)
SELECT land_type, COUNT(*) AS cnt
FROM stg_land_records
GROUP BY land_type
ORDER BY cnt DESC;

-- Distinct reg_status values
SELECT reg_status, COUNT(*) AS cnt
FROM stg_land_records
GROUP BY reg_status;

-- =============================================================================
-- END OF SCRIPT
-- =============================================================================
