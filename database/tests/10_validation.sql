-- ============================================================
-- Script  : 10_validation.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Validate the data load — row counts, orphan checks,
--           join queries, GROUP BY and subqueries.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

-- ============================================================
-- SECTION 1: Row count comparison
-- Staging clean rows vs each production table.
-- Some differences are expected: OWNER and LOCATION will have
-- fewer rows because duplicates are collapsed. TRANSFER and
-- DISPUTE will have fewer rows because only records with valid
-- data are loaded.
-- ============================================================
PROMPT === SECTION 1: Row Counts ===;
SELECT 'STG_LAND_RECORDS (clean)' AS table_name,
       COUNT(*) AS row_count FROM stg_land_records WHERE is_clean = 'Y'
UNION ALL
SELECT 'OWNER',        COUNT(*) FROM owner
UNION ALL
SELECT 'LOCATION',     COUNT(*) FROM location
UNION ALL
SELECT 'PARCEL',       COUNT(*) FROM parcel
UNION ALL
SELECT 'REGISTRATION', COUNT(*) FROM registration
UNION ALL
SELECT 'VALUATION',    COUNT(*) FROM valuation
UNION ALL
SELECT 'TRANSFER',     COUNT(*) FROM transfer
UNION ALL
SELECT 'DISPUTE',      COUNT(*) FROM dispute
ORDER BY 1;

-- ============================================================
-- SECTION 2: Orphan checks
-- Every result must return 0.
-- A non-zero count means a child row is missing its parent.
-- ============================================================
PROMPT === SECTION 2: Orphan Checks (all must return 0) ===;
SELECT 'Parcels missing owner'          AS check_name, COUNT(*) AS orphan_count
FROM parcel p
WHERE NOT EXISTS (SELECT 1 FROM owner o WHERE o.owner_id = p.owner_id)
UNION ALL
SELECT 'Parcels missing location', COUNT(*)
FROM parcel p
WHERE NOT EXISTS (SELECT 1 FROM location l WHERE l.location_id = p.location_id)
UNION ALL
SELECT 'Registrations missing parcel', COUNT(*)
FROM registration r
WHERE NOT EXISTS (SELECT 1 FROM parcel p WHERE p.parcel_id = r.parcel_id)
UNION ALL
SELECT 'Valuations missing parcel', COUNT(*)
FROM valuation v
WHERE NOT EXISTS (SELECT 1 FROM parcel p WHERE p.parcel_id = v.parcel_id)
UNION ALL
SELECT 'Transfers missing parcel', COUNT(*)
FROM transfer t
WHERE NOT EXISTS (SELECT 1 FROM parcel p WHERE p.parcel_id = t.parcel_id)
UNION ALL
SELECT 'Disputes missing parcel', COUNT(*)
FROM dispute d
WHERE NOT EXISTS (SELECT 1 FROM parcel p WHERE p.parcel_id = d.parcel_id);

-- ============================================================
-- SECTION 3: JOIN query — full parcel details with owner,
-- location, active registration and latest valuation
-- ============================================================
PROMPT === SECTION 3: JOIN Query ===;
SELECT
    p.parcel_id,
    o.full_name     AS owner,
    l.district,
    l.sector,
    p.land_type,
    p.size_m2,
    r.reg_status,
    v.val_amount
FROM parcel p
JOIN owner o        ON p.owner_id    = o.owner_id
JOIN location l     ON p.location_id = l.location_id
LEFT JOIN registration r ON p.parcel_id = r.parcel_id
    AND r.reg_status = 'ACTIVE'
LEFT JOIN valuation v    ON p.parcel_id = v.parcel_id
    AND v.val_date = (SELECT MAX(val_date) FROM valuation v2
                      WHERE v2.parcel_id = p.parcel_id)
ORDER BY l.district, p.parcel_id
FETCH FIRST 15 ROWS ONLY;

-- ============================================================
-- SECTION 4: GROUP BY query — parcels per district and land type
-- ============================================================
PROMPT === SECTION 4: GROUP BY Query ===;
SELECT
    l.district,
    p.land_type,
    COUNT(p.parcel_id)              AS total_parcels,
    SUM(p.size_m2)                  AS total_area_m2,
    ROUND(AVG(v.val_amount), 2)     AS avg_value_rwf,
    MIN(v.val_amount)               AS min_value_rwf,
    MAX(v.val_amount)               AS max_value_rwf
FROM parcel p
JOIN location l  ON p.location_id = l.location_id
LEFT JOIN valuation v ON p.parcel_id = v.parcel_id
GROUP BY l.district, p.land_type
ORDER BY l.district, total_parcels DESC;

-- ============================================================
-- SECTION 5: Subquery — parcels with above-average valuation
-- ============================================================
PROMPT === SECTION 5: Subquery — above average valuation ===;
SELECT
    p.parcel_id,
    o.full_name     AS owner,
    l.district,
    p.land_type,
    v.val_amount
FROM parcel p
JOIN owner o    ON p.owner_id    = o.owner_id
JOIN location l ON p.location_id = l.location_id
JOIN valuation v ON p.parcel_id  = v.parcel_id
WHERE v.val_amount > (SELECT AVG(val_amount) FROM valuation)
ORDER BY v.val_amount DESC
FETCH FIRST 10 ROWS ONLY;

-- ============================================================
-- SECTION 6: Subquery — owners with more than one parcel
-- ============================================================
PROMPT === SECTION 6: Subquery — owners with multiple parcels ===;
SELECT
    o.owner_id,
    o.full_name,
    o.national_id,
    pc.parcel_count
FROM owner o
JOIN (
    SELECT owner_id, COUNT(*) AS parcel_count
    FROM parcel
    GROUP BY owner_id
    HAVING COUNT(*) > 1
) pc ON o.owner_id = pc.owner_id
ORDER BY pc.parcel_count DESC;

-- ============================================================
-- SECTION 7: View queries
-- ============================================================
PROMPT === SECTION 7: View Queries ===;

SELECT * FROM vw_parcel_full_details
FETCH FIRST 10 ROWS ONLY;

SELECT * FROM vw_registration_summary;

SELECT * FROM vw_active_registrations
FETCH FIRST 10 ROWS ONLY;

SELECT * FROM vw_transfer_history
FETCH FIRST 10 ROWS ONLY;

-- ============================================================
-- SECTION 8: Confirm all constraints are still ENABLED and VALIDATED
-- Zero rows returned = all constraints are healthy.
-- ============================================================
PROMPT === SECTION 8: Constraint Health Check ===;
SELECT
    constraint_name,
    constraint_type,
    table_name,
    status,
    validated
FROM user_constraints
WHERE table_name IN (
    'OWNER','LOCATION','PARCEL','REGISTRATION',
    'VALUATION','TRANSFER','DISPUTE','AUDIT_LOG'
)
AND (status != 'ENABLED' OR validated != 'VALIDATED');

-- Summary count by type
SELECT
    constraint_type,
    COUNT(*)                                                            AS total,
    SUM(CASE WHEN status='ENABLED' AND validated='VALIDATED' THEN 1
             ELSE 0 END)                                               AS healthy
FROM user_constraints
WHERE table_name IN (
    'OWNER','LOCATION','PARCEL','REGISTRATION',
    'VALUATION','TRANSFER','DISPUTE','AUDIT_LOG'
)
GROUP BY constraint_type
ORDER BY constraint_type;
