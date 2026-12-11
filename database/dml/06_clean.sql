-- ============================================================
-- Script  : 06_clean.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Clean the staging table before loading production
--           tables. Each step records how many rows it changed.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

-- ============================================================
-- STEP 1: Add a flag column so we can track clean rows later
-- ============================================================
ALTER TABLE stg_land_records ADD (is_clean VARCHAR2(1) DEFAULT 'N');

-- ============================================================
-- STEP 2: Trim leading/trailing spaces from all text columns
-- ============================================================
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

-- ============================================================
-- STEP 3: Standardise district capitalisation (title case)
-- Some rows have GASABO, gasabo, etc. — INITCAP fixes them all.
-- ============================================================
UPDATE stg_land_records
SET district = INITCAP(LOWER(district))
WHERE district != INITCAP(LOWER(district));

SELECT 'District capitalisation fixed: ' || SQL%ROWCOUNT || ' rows' AS step_result FROM dual;

-- ============================================================
-- STEP 4: Fix land_type capitalisation
-- Raw data sometimes has RESIDENTIAL or residential instead of
-- Residential. INITCAP brings everything to the right format.
-- ============================================================
UPDATE stg_land_records
SET land_type = INITCAP(LOWER(land_type))
WHERE land_type NOT IN ('Residential','Agricultural','Commercial','Industrial');

SELECT 'Land type fixed: ' || SQL%ROWCOUNT || ' rows' AS step_result FROM dual;

-- ============================================================
-- STEP 5: Standardise reg_status to uppercase
-- The CHECK constraint expects ACTIVE, PENDING or INACTIVE.
-- ============================================================
UPDATE stg_land_records
SET reg_status = UPPER(TRIM(reg_status));

SELECT 'Status standardised: ' || SQL%ROWCOUNT || ' rows' AS step_result FROM dual;

-- ============================================================
-- STEP 6: Remove thousands-separator commas from val_amount
-- e.g. 12,000,000 becomes 12000000 so TO_NUMBER works later.
-- ============================================================
UPDATE stg_land_records
SET val_amount = REPLACE(val_amount, ',', '')
WHERE val_amount LIKE '%,%';

SELECT 'Commas removed from val_amount: ' || SQL%ROWCOUNT || ' rows' AS step_result FROM dual;

-- ============================================================
-- STEP 7: Set transfer fields to NULL where no transfer exists
-- ============================================================
UPDATE stg_land_records
SET transfer_date   = NULL,
    prev_owner      = NULL,
    transfer_reason = NULL
WHERE TRIM(transfer_date) IS NULL OR TRIM(transfer_date) = '';

SELECT 'Transfer nulls set: ' || SQL%ROWCOUNT || ' rows' AS step_result FROM dual;

-- ============================================================
-- STEP 8: Null out dispute description where no dispute raised
-- ============================================================
UPDATE stg_land_records
SET dispute_description = NULL
WHERE dispute_status = 'None'
   OR TRIM(dispute_description) IS NULL
   OR TRIM(dispute_description) = '';

-- ============================================================
-- STEP 9: Remove duplicate parcel_id rows, keep first occurrence
-- ============================================================
DELETE FROM stg_land_records
WHERE ROWID NOT IN (
    SELECT MIN(ROWID)
    FROM stg_land_records
    GROUP BY parcel_id
);

SELECT 'Duplicates removed: ' || SQL%ROWCOUNT || ' rows deleted' AS step_result FROM dual;

-- ============================================================
-- STEP 10: Mark all remaining rows as clean
-- ============================================================
UPDATE stg_land_records SET is_clean = 'Y';
COMMIT;

-- ============================================================
-- STEP 11: Quality summary after cleaning
-- ============================================================
SELECT
    COUNT(*)                                                        AS total_clean_rows,
    COUNT(DISTINCT parcel_id)                                       AS unique_parcels,
    COUNT(DISTINCT national_id)                                     AS unique_owners,
    COUNT(DISTINCT district)                                        AS districts,
    SUM(CASE WHEN transfer_date IS NOT NULL THEN 1 ELSE 0 END)      AS rows_with_transfer,
    SUM(CASE WHEN dispute_status NOT IN ('None','')
              AND dispute_status IS NOT NULL THEN 1 ELSE 0 END)     AS rows_with_dispute
FROM stg_land_records
WHERE is_clean = 'Y';
