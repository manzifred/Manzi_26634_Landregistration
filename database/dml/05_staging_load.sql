-- ============================================================
-- Script  : 05_staging_load.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Create the staging table and load the raw CSV into it.
--           All columns are VARCHAR2 so no row is rejected during
--           the import step due to type conversion failures.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

-- ============================================================
-- STEP 1: Create staging table
-- Every column is VARCHAR2 regardless of its final type.
-- Type conversion happens later in 06_clean.sql.
-- ============================================================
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

-- ============================================================
-- STEP 2: Load data from the CSV file
-- In SQL Developer: right-click STG_LAND_RECORDS -> Import Data
--   1. Browse to data/raw/land_records.csv
--   2. Map every column to VARCHAR2 (do not let SQL Developer
--      guess types automatically)
--   3. Click Finish
-- After the import runs, verify row count below.
-- ============================================================
SELECT COUNT(*) AS total_rows_loaded FROM stg_land_records;

SELECT * FROM stg_land_records FETCH FIRST 5 ROWS ONLY;

-- ============================================================
-- STEP 3: Check data quality before cleaning
-- ============================================================

-- Missing values per column
SELECT
    COUNT(*)                                                AS total_rows,
    SUM(CASE WHEN parcel_id    IS NULL THEN 1 ELSE 0 END)  AS missing_parcel_id,
    SUM(CASE WHEN owner_name   IS NULL THEN 1 ELSE 0 END)  AS missing_owner,
    SUM(CASE WHEN reg_date     IS NULL THEN 1 ELSE 0 END)  AS missing_reg_date,
    SUM(CASE WHEN val_amount IS NULL
              OR val_amount = ''   THEN 1 ELSE 0 END)       AS missing_val_amount,
    SUM(CASE WHEN transfer_date IS NULL
              OR transfer_date = '' THEN 1 ELSE 0 END)      AS no_transfer,
    SUM(CASE WHEN dispute_status = 'None'
              OR dispute_status IS NULL THEN 1 ELSE 0 END)  AS no_dispute
FROM stg_land_records;

-- Duplicate parcel IDs
SELECT parcel_id, COUNT(*) AS cnt
FROM stg_land_records
GROUP BY parcel_id
HAVING COUNT(*) > 1;

-- Distinct land types (spot bad values before cleaning)
SELECT land_type, COUNT(*) AS cnt
FROM stg_land_records
GROUP BY land_type
ORDER BY cnt DESC;

-- Distinct reg_status values
SELECT reg_status, COUNT(*) AS cnt
FROM stg_land_records
GROUP BY reg_status;
