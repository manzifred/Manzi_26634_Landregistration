-- =============================================================================
-- Script   : 04_views.sql
-- Project  : Land Registration System
-- Student  : Manzi Fred
-- ID       : 26634
-- Group    : A
-- Purpose  : Create reporting, summary and protected views
-- Run as   : fred_admin connected to man_26634_fred_landregistration_db
-- =============================================================================

-- =============================================================================
-- VIEW 1: vw_parcel_full_details (Reporting View)
-- Purpose: Joins PARCEL, OWNER, LOCATION, REGISTRATION, VALUATION into one
--          readable result for land officers to query parcel information.
-- =============================================================================
CREATE OR REPLACE VIEW vw_parcel_full_details AS
SELECT
    p.parcel_id,
    o.full_name          AS owner_name,
    o.national_id,
    o.phone,
    l.district,
    l.sector,
    l.cell,
    p.land_type,
    p.size_m2,
    r.reg_id,
    r.reg_date,
    r.reg_status,
    lv.val_amount        AS latest_valuation,
    lv.val_date          AS valuation_date,
    lv.assessed_by
FROM parcel p
JOIN owner o        ON p.owner_id    = o.owner_id
JOIN location l     ON p.location_id = l.location_id
LEFT JOIN registration r ON p.parcel_id = r.parcel_id
    AND r.reg_status = 'ACTIVE'
LEFT JOIN (
    SELECT v.parcel_id, v.val_amount, v.val_date, v.assessed_by
    FROM valuation v
    JOIN (
        SELECT parcel_id, MAX(val_date) AS max_date
        FROM valuation
        GROUP BY parcel_id
    ) mv ON v.parcel_id = mv.parcel_id AND v.val_date = mv.max_date
) lv ON p.parcel_id = lv.parcel_id;

-- Query the view
SELECT * FROM vw_parcel_full_details
ORDER BY district, parcel_id
FETCH FIRST 20 ROWS ONLY;

-- =============================================================================
-- VIEW 2: vw_registration_summary (Summary View with GROUP BY)
-- Purpose: Shows total registrations, parcels and total land area per district.
--          Used by management for district-level reporting.
-- =============================================================================
CREATE OR REPLACE VIEW vw_registration_summary AS
SELECT
    l.district,
    p.land_type,
    COUNT(DISTINCT p.parcel_id)         AS total_parcels,
    COUNT(DISTINCT r.reg_id)            AS total_registrations,
    SUM(p.size_m2)                      AS total_area_m2,
    ROUND(AVG(v.val_amount), 2)         AS avg_valuation_rwf,
    SUM(v.val_amount)                   AS total_value_rwf,
    COUNT(DISTINCT CASE WHEN r.reg_status = 'ACTIVE'
          THEN r.reg_id END)            AS active_registrations,
    COUNT(DISTINCT CASE WHEN d.dispute_status = 'OPEN'
          THEN d.dispute_id END)        AS open_disputes
FROM parcel p
JOIN location l         ON p.location_id  = l.location_id
LEFT JOIN registration r ON p.parcel_id  = r.parcel_id
LEFT JOIN valuation v    ON p.parcel_id  = v.parcel_id
LEFT JOIN dispute d      ON p.parcel_id  = d.parcel_id
GROUP BY l.district, p.land_type
ORDER BY l.district, p.land_type;

-- Query the view
SELECT * FROM vw_registration_summary;

-- =============================================================================
-- VIEW 3: vw_active_registrations (Protected View — WITH READ ONLY)
-- Purpose: Exposes only ACTIVE registration records to read-only users.
--          WITH READ ONLY prevents any INSERT, UPDATE or DELETE through this view.
--          Used for external reporting tools and Oracle APEX dashboard queries.
-- Why READ ONLY and not CHECK OPTION: READ ONLY is used here because this view
-- is for display only — no data entry happens through it. CHECK OPTION would
-- allow inserts/updates but restrict them to rows matching the WHERE clause,
-- which is not what we want for a security-focused reporting view.
-- =============================================================================
CREATE OR REPLACE VIEW vw_active_registrations AS
SELECT
    r.reg_id,
    r.parcel_id,
    p.land_type,
    p.size_m2,
    o.full_name     AS owner_name,
    o.national_id,
    l.district,
    l.sector,
    l.cell,
    r.reg_date,
    r.reg_status,
    lv.val_amount   AS current_valuation
FROM registration r
JOIN parcel p       ON r.parcel_id   = p.parcel_id
JOIN owner o        ON r.owner_id    = o.owner_id
JOIN location l     ON p.location_id = l.location_id
LEFT JOIN (
    SELECT v.parcel_id, v.val_amount, v.val_date
    FROM valuation v
    JOIN (
        SELECT parcel_id, MAX(val_date) AS max_date
        FROM valuation
        GROUP BY parcel_id
    ) mv ON v.parcel_id = mv.parcel_id AND v.val_date = mv.max_date
) lv ON p.parcel_id = lv.parcel_id
WHERE r.reg_status = 'ACTIVE'
WITH READ ONLY;

-- Query the protected view
SELECT * FROM vw_active_registrations
ORDER BY district
FETCH FIRST 20 ROWS ONLY;

-- Test that READ ONLY works (must fail with ORA-42399)
-- INSERT INTO vw_active_registrations (reg_id, parcel_id, owner_id, reg_date, reg_status)
-- VALUES ('R_TEST', 'P001', 'O001', SYSDATE, 'ACTIVE');

-- =============================================================================
-- VIEW 4: vw_transfer_history (Additional reporting view)
-- Purpose: Shows complete ownership transfer history with owner names.
-- =============================================================================
CREATE OR REPLACE VIEW vw_transfer_history AS
SELECT
    t.transfer_id,
    t.parcel_id,
    l.district,
    p.land_type,
    o_from.full_name    AS previous_owner,
    o_to.full_name      AS new_owner,
    t.transfer_date,
    t.transfer_reason
FROM transfer t
JOIN parcel p           ON t.parcel_id       = p.parcel_id
JOIN location l         ON p.location_id     = l.location_id
JOIN owner o_from       ON t.from_owner_id   = o_from.owner_id
JOIN owner o_to         ON t.to_owner_id     = o_to.owner_id
ORDER BY t.transfer_date DESC;

-- Query the view
SELECT * FROM vw_transfer_history FETCH FIRST 20 ROWS ONLY;

-- =============================================================================
-- Verify all views
-- =============================================================================
SELECT view_name, read_only
FROM user_views
ORDER BY view_name;

-- =============================================================================
-- END OF SCRIPT
-- =============================================================================
