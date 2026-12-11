-- =============================================================================
-- Script   : 06_clean.sql
-- Project  : Land Registration System
-- Student  : Manzi Fred
-- ID       : 26634
-- Group    : A
-- Purpose  : Clean staging data — trim, convert types, fix values
-- Run as   : fred_admin connected to man_26634_fred_landregistration_db
-- =============================================================================

-- =============================================================================
-- STEP 1: Add a cleaned flag column
-- =============================================================================
ALTER TABLE stg_land_records ADD (is_clean VARCHAR2(1) DEFAULT 'N');

-- =============================================================================
-- STEP 2: Trim all text fields (remove leading/trailing spaces)
-- =============================================================================
UPDATE stg_land_records SET
    parcel_id           = TRIM(parcel_id),
    owner_name          = TRIM(owner_name),
    national_id         = TRIM(national_id),
    dob                 = TRIM(dob),
    phone               = TRIM(phone),
    district            = TRIM(district),
    sector              = TRIM(sector),
    cell                = TRIM(cell),
    land_type           = TRIM(land_type),
    size_m2             = TRIM(size_m2),
    reg_date            = TRIM(reg_date),
    reg_status          = TRIM(reg_status),
    val_date            = TRIM(val_date),
    val_amount          = TRIM(val_amount),
    assessed_by         = TRIM(assessed_by),
    transfer_date       = TRIM(transfer_date),
    transfer_reason     = TRIM(transfer_reason),
    dispute_status      = TRIM(dispute_status);

SELECT 'Trimmed: ' || SQL%ROWCOUNT || ' rows' AS step_result FROM dual;

-- =============================================================================
-- STEP 3: Fix capitalisation inconsistencies in district
-- =============================================================================
UPDATE stg_land_records
SET district = INITCAP(LOWER(district))
WHERE district != INITCAP(LOWER(district));

SELECT 'District capitalisation fixed: ' || SQL%ROWCOUNT || ' rows' AS step_result FROM dual;

-- =============================================================================
-- STEP 4: Fix land_type capitalisation
-- =============================================================================
UPDATE stg_land_records
SET land_type = INITCAP(LOWER(land_type))
WHERE land_type NOT IN ('Residential','Agricultural','Commercial','Industrial');

SELECT 'Land type fixed: ' || SQL%ROWCOUNT || ' rows' AS step_result FROM dual;

-- =============================================================================
-- STEP 5: Fix reg_status — standardise to uppercase
-- =============================================================================
UPDATE stg_land_records
SET reg_status = UPPER(TRIM(reg_status));

SELECT 'Status standardised: ' || SQL%ROWCOUNT || ' rows' AS step_result FROM dual;

-- =============================================================================
-- STEP 6: Remove commas from val_amount (e.g. 12,000,000 → 12000000)
-- =============================================================================
UPDATE stg_land_records
SET val_amount = REPLACE(val_amount, ',', '')
WHERE val_amount LIKE '%,%';

SELECT 'Val amount commas removed: ' || SQL%ROWCOUNT || ' rows' AS step_result FROM dual;

-- =============================================================================
-- STEP 7: Set empty transfer fields to NULL
-- =============================================================================
UPDATE stg_land_records
SET transfer_date   = NULL,
    prev_owner      = NULL,
    transfer_reason = NULL
WHERE TRIM(transfer_date) IS NULL OR TRIM(transfer_date) = '';

SELECT 'Transfer nulls set: ' || SQL%ROWCOUNT || ' rows' AS step_result FROM dual;

-- =============================================================================
-- STEP 8: Set empty dispute fields to NULL
-- =============================================================================
UPDATE stg_land_records
SET dispute_description = NULL
WHERE dispute_status = 'None' OR TRIM(dispute_description) IS NULL
   OR TRIM(dispute_description) = '';

-- =============================================================================
-- STEP 9: Remove duplicate parcel_id rows (keep first occurrence)
-- =============================================================================
DELETE FROM stg_land_records
WHERE ROWID NOT IN (
    SELECT MIN(ROWID)
    FROM stg_land_records
    GROUP BY parcel_id
);

SELECT 'Duplicates removed: ' || SQL%ROWCOUNT || ' rows deleted' AS step_result FROM dual;

-- =============================================================================
-- STEP 10: Mark all rows as clean
-- =============================================================================
UPDATE stg_land_records SET is_clean = 'Y';
COMMIT;

-- =============================================================================
-- STEP 11: Final quality check
-- =============================================================================
SELECT
    COUNT(*)                                            AS total_clean_rows,
    COUNT(DISTINCT parcel_id)                           AS unique_parcels,
    COUNT(DISTINCT national_id)                         AS unique_owners,
    COUNT(DISTINCT district)                            AS districts,
    SUM(CASE WHEN transfer_date IS NOT NULL THEN 1 ELSE 0 END) AS with_transfer,
    SUM(CASE WHEN dispute_status NOT IN ('None','') THEN 1 ELSE 0 END) AS with_dispute
FROM stg_land_records
WHERE is_clean = 'Y';

-- =============================================================================
-- END OF SCRIPT
-- =============================================================================
