-- ============================================================
-- Script  : 01_window_functions.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Window function analyses answering five business
--           questions about land registration data.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

-- ============================================================
-- ANALYSIS 1: Rank parcels by valuation within each district
--
-- Business question:
--   Which parcels are the most and least valuable in each
--   district, and how does each parcel's value compare to
--   others in the same area?
--
-- Decision this supports:
--   Land officers use this to prioritise high-value parcel
--   reviews and to identify under-valued parcels that may
--   need re-assessment.
-- ============================================================
SELECT
    p.parcel_id,
    o.full_name                                     AS owner_name,
    l.district,
    p.land_type,
    v.val_amount,
    RANK() OVER (
        PARTITION BY l.district
        ORDER BY v.val_amount DESC
    )                                               AS rank_in_district,
    DENSE_RANK() OVER (
        PARTITION BY l.district
        ORDER BY v.val_amount DESC
    )                                               AS dense_rank_in_district,
    ROUND(
        v.val_amount /
        SUM(v.val_amount) OVER (PARTITION BY l.district)
        * 100, 2
    )                                               AS pct_of_district_total
FROM parcel p
JOIN owner    o ON p.owner_id    = o.owner_id
JOIN location l ON p.location_id = l.location_id
JOIN valuation v ON p.parcel_id  = v.parcel_id
    AND v.val_date = (
        SELECT MAX(val_date) FROM valuation v2
        WHERE v2.parcel_id = p.parcel_id
    )
ORDER BY l.district, rank_in_district;

-- ============================================================
-- ANALYSIS 2: Running total of registrations per district
--             ordered by registration date
--
-- Business question:
--   How has land registration activity grown over time in
--   each district?
--
-- Decision this supports:
--   Management can see which districts had surges in
--   registration activity and whether growth is slowing down,
--   which guides staffing and resource allocation decisions.
-- ============================================================
SELECT
    l.district,
    r.reg_date,
    COUNT(*) OVER (
        PARTITION BY l.district
        ORDER BY r.reg_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    )                                               AS running_total_registrations,
    COUNT(*) OVER (PARTITION BY l.district)         AS district_total
FROM registration r
JOIN parcel   p ON r.parcel_id   = p.parcel_id
JOIN location l ON p.location_id = l.location_id
WHERE r.reg_status = 'ACTIVE'
ORDER BY l.district, r.reg_date;

-- ============================================================
-- ANALYSIS 3: Compare each parcel's valuation to the
--             previous and next valuation on that same parcel
--
-- Business question:
--   How much did a parcel's value change between assessments,
--   and is it trending up or down?
--
-- Decision this supports:
--   Assessors use the difference to flag parcels where value
--   dropped unexpectedly, which may indicate data errors or
--   land degradation requiring investigation.
-- ============================================================
SELECT
    parcel_id,
    val_date,
    val_amount,
    LAG(val_amount)  OVER (PARTITION BY parcel_id ORDER BY val_date)
                                                    AS previous_valuation,
    LEAD(val_amount) OVER (PARTITION BY parcel_id ORDER BY val_date)
                                                    AS next_valuation,
    val_amount -
        NVL(LAG(val_amount) OVER (
                PARTITION BY parcel_id ORDER BY val_date), val_amount)
                                                    AS change_from_previous,
    assessed_by
FROM valuation
ORDER BY parcel_id, val_date;

-- ============================================================
-- ANALYSIS 4: Owners ranked by number of parcels held
--
-- Business question:
--   Which owners hold the most land, and what percentile does
--   each owner fall in relative to all owners?
--
-- Decision this supports:
--   Identifies potential land concentration issues. Owners in
--   the top percentile may be flagged for compliance review
--   under land ownership limits.
-- ============================================================
SELECT
    o.owner_id,
    o.full_name,
    COUNT(p.parcel_id)                              AS parcel_count,
    RANK() OVER (ORDER BY COUNT(p.parcel_id) DESC)  AS ownership_rank,
    NTILE(4) OVER (ORDER BY COUNT(p.parcel_id) DESC) AS quartile,
    ROUND(
        PERCENT_RANK() OVER (ORDER BY COUNT(p.parcel_id)) * 100, 1
    )                                               AS percentile
FROM owner o
JOIN parcel p ON o.owner_id = p.owner_id
GROUP BY o.owner_id, o.full_name
ORDER BY ownership_rank;

-- ============================================================
-- ANALYSIS 5: Moving average valuation per land type
--             (3-row window)
--
-- Business question:
--   What is the recent average valuation trend for each land
--   type, smoothed over the last three assessments?
--
-- Decision this supports:
--   Land policy makers use moving averages to set reference
--   values for land type categories. A single assessment can
--   be an outlier; a 3-row average is more stable and reliable
--   as a benchmark for new valuation requests.
-- ============================================================
SELECT
    p.land_type,
    v.val_date,
    v.val_amount,
    ROUND(
        AVG(v.val_amount) OVER (
            PARTITION BY p.land_type
            ORDER BY v.val_date
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ), 2
    )                                               AS moving_avg_3_assessments,
    ROUND(
        AVG(v.val_amount) OVER (PARTITION BY p.land_type), 2
    )                                               AS overall_avg_for_type
FROM valuation v
JOIN parcel p ON v.parcel_id = p.parcel_id
ORDER BY p.land_type, v.val_date;
