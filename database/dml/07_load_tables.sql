-- =============================================================================
-- Script   : 07_load_tables.sql
-- Project  : Land Registration System
-- Student  : Manzi Fred
-- ID       : 26634
-- Group    : A
-- Purpose  : Load cleaned data from staging into production tables
-- Run as   : fred_admin connected to man_26634_fred_landregistration_db
-- Order    : Parent tables first (OWNER, LOCATION), then child tables
-- =============================================================================

-- =============================================================================
-- STEP 1: Load OWNER table (parent)
-- Source: distinct owners from staging
-- =============================================================================
INSERT INTO owner (owner_id, full_name, national_id, dob, phone, created_date)
SELECT DISTINCT
    'O' || LPAD(ROWNUM, 3, '0')             AS owner_id,
    TRIM(owner_name)                         AS full_name,
    TRIM(national_id)                        AS national_id,
    TO_DATE(TRIM(dob), 'YYYY-MM-DD')         AS dob,
    TRIM(phone)                              AS phone,
    SYSDATE                                  AS created_date
FROM (
    SELECT DISTINCT owner_name, national_id, dob, phone
    FROM stg_land_records
    WHERE is_clean = 'Y'
    AND owner_name IS NOT NULL
    ORDER BY national_id
);

SELECT 'OWNER rows inserted: ' || SQL%ROWCOUNT FROM dual;

-- =============================================================================
-- STEP 2: Load LOCATION table (parent)
-- Source: distinct district/sector/cell combinations
-- =============================================================================
INSERT INTO location (location_id, district, sector, cell)
SELECT
    'L' || LPAD(ROWNUM, 3, '0')     AS location_id,
    district,
    sector,
    cell
FROM (
    SELECT DISTINCT district, sector, cell
    FROM stg_land_records
    WHERE is_clean = 'Y'
    AND district IS NOT NULL
    ORDER BY district, sector, cell
);

SELECT 'LOCATION rows inserted: ' || SQL%ROWCOUNT FROM dual;

-- =============================================================================
-- STEP 3: Load PARCEL table (child of OWNER and LOCATION)
-- =============================================================================
INSERT INTO parcel (parcel_id, owner_id, location_id, land_type, size_m2, created_date)
SELECT
    s.parcel_id,
    o.owner_id,
    l.location_id,
    s.land_type,
    TO_NUMBER(s.size_m2)        AS size_m2,
    SYSDATE                     AS created_date
FROM stg_land_records s
JOIN owner o    ON s.national_id = o.national_id
JOIN location l ON s.district    = l.district
               AND s.sector      = l.sector
               AND s.cell        = l.cell
WHERE s.is_clean = 'Y'
AND s.parcel_id IS NOT NULL;

SELECT 'PARCEL rows inserted: ' || SQL%ROWCOUNT FROM dual;

-- =============================================================================
-- STEP 4: Load REGISTRATION table (child of PARCEL and OWNER)
-- =============================================================================
INSERT INTO registration (reg_id, parcel_id, owner_id, reg_date, reg_status, created_date)
SELECT
    'R' || LPAD(ROWNUM, 3, '0')             AS reg_id,
    s.parcel_id,
    o.owner_id,
    TO_DATE(TRIM(s.reg_date), 'YYYY-MM-DD') AS reg_date,
    s.reg_status,
    SYSDATE                                  AS created_date
FROM stg_land_records s
JOIN owner o ON s.national_id = o.national_id
WHERE s.is_clean = 'Y'
AND s.reg_date IS NOT NULL
AND s.reg_status IN ('ACTIVE','PENDING','INACTIVE');

SELECT 'REGISTRATION rows inserted: ' || SQL%ROWCOUNT FROM dual;

-- =============================================================================
-- STEP 5: Load VALUATION table (child of PARCEL)
-- =============================================================================
INSERT INTO valuation (val_id, parcel_id, val_date, val_amount, assessed_by, created_date)
SELECT
    'V' || LPAD(ROWNUM, 3, '0')              AS val_id,
    s.parcel_id,
    TO_DATE(TRIM(s.val_date), 'YYYY-MM-DD')  AS val_date,
    TO_NUMBER(REPLACE(s.val_amount,',',''))   AS val_amount,
    s.assessed_by,
    SYSDATE                                   AS created_date
FROM stg_land_records s
WHERE s.is_clean = 'Y'
AND s.val_date IS NOT NULL
AND s.val_amount IS NOT NULL
AND TRIM(s.val_amount) != '';

SELECT 'VALUATION rows inserted: ' || SQL%ROWCOUNT FROM dual;

-- =============================================================================
-- STEP 6: Load TRANSFER table (child of PARCEL and OWNER)
-- Only rows that have a transfer_date
-- =============================================================================
INSERT INTO transfer (transfer_id, parcel_id, from_owner_id, to_owner_id,
                      transfer_date, transfer_reason, created_date)
SELECT
    'T' || LPAD(ROWNUM, 3, '0')                      AS transfer_id,
    s.parcel_id,
    o_from.owner_id                                   AS from_owner_id,
    o_to.owner_id                                     AS to_owner_id,
    TO_DATE(TRIM(s.transfer_date), 'YYYY-MM-DD')      AS transfer_date,
    s.transfer_reason,
    SYSDATE                                           AS created_date
FROM stg_land_records s
JOIN owner o_from ON s.prev_owner    = o_from.full_name
JOIN owner o_to   ON s.owner_name    = o_to.full_name
WHERE s.is_clean = 'Y'
AND s.transfer_date IS NOT NULL
AND s.transfer_reason IN ('Sale','Inheritance','Donation','Court Order')
AND s.prev_owner != s.owner_name;

SELECT 'TRANSFER rows inserted: ' || SQL%ROWCOUNT FROM dual;

-- =============================================================================
-- STEP 7: Load DISPUTE table (child of PARCEL and OWNER)
-- Only rows with an actual dispute (not 'None')
-- =============================================================================
INSERT INTO dispute (dispute_id, parcel_id, raised_by_owner_id,
                     description, dispute_status, raised_date, created_date)
SELECT
    'D' || LPAD(ROWNUM, 3, '0')     AS dispute_id,
    s.parcel_id,
    o.owner_id                       AS raised_by_owner_id,
    NVL(s.dispute_description,
        'Dispute raised on parcel ' || s.parcel_id) AS description,
    s.dispute_status,
    TO_DATE(TRIM(s.reg_date), 'YYYY-MM-DD') AS raised_date,
    SYSDATE                          AS created_date
FROM stg_land_records s
JOIN owner o ON s.national_id = o.national_id
WHERE s.is_clean = 'Y'
AND s.dispute_status NOT IN ('None')
AND s.dispute_status IS NOT NULL;

SELECT 'DISPUTE rows inserted: ' || SQL%ROWCOUNT FROM dual;

-- =============================================================================
-- STEP 8: Commit all inserts
-- =============================================================================
COMMIT;

-- =============================================================================
-- STEP 9: Row count verification
-- =============================================================================
SELECT 'STG_LAND_RECORDS'  AS tbl, COUNT(*) AS rows FROM stg_land_records WHERE is_clean='Y'
UNION ALL
SELECT 'OWNER',       COUNT(*) FROM owner
UNION ALL
SELECT 'LOCATION',    COUNT(*) FROM location
UNION ALL
SELECT 'PARCEL',      COUNT(*) FROM parcel
UNION ALL
SELECT 'REGISTRATION',COUNT(*) FROM registration
UNION ALL
SELECT 'VALUATION',   COUNT(*) FROM valuation
UNION ALL
SELECT 'TRANSFER',    COUNT(*) FROM transfer
UNION ALL
SELECT 'DISPUTE',     COUNT(*) FROM dispute
ORDER BY 1;

-- =============================================================================
-- END OF SCRIPT
-- =============================================================================
