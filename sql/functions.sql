-- =============================================================================
-- Script   : functions.sql
-- Project  : Land Registration System
-- Student  : Manzi Fred
-- ID       : 26634
-- Group    : A
-- Purpose  : Functions for land registration queries and calculations
-- Run as   : fred_admin connected to man_26634_fred_landregistration_db
-- =============================================================================

-- =============================================================================
-- FUNCTION 1: get_parcel_value
-- Returns the most recent valuation amount for a given parcel
-- Returns 0 if no valuation found
-- =============================================================================
CREATE OR REPLACE FUNCTION get_parcel_value (
    p_parcel_id IN VARCHAR2
) RETURN NUMBER
AS
    v_value     NUMBER := 0;
    v_count     NUMBER;
BEGIN
    -- Check parcel exists
    SELECT COUNT(*) INTO v_count
    FROM parcel WHERE parcel_id = p_parcel_id;

    IF v_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20020,
            'Parcel not found: ' || p_parcel_id);
    END IF;

    -- Get most recent valuation
    SELECT val_amount INTO v_value
    FROM valuation
    WHERE parcel_id = p_parcel_id
    AND val_date = (
        SELECT MAX(val_date)
        FROM valuation
        WHERE parcel_id = p_parcel_id
    )
    AND ROWNUM = 1;

    RETURN v_value;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN 0;
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ERROR in get_parcel_value: ' || SQLERRM);
        RETURN -1;
END get_parcel_value;
/

-- =============================================================================
-- FUNCTION 2: owner_parcel_count
-- Returns the total number of parcels registered to a specific owner
-- =============================================================================
CREATE OR REPLACE FUNCTION owner_parcel_count (
    p_owner_id IN VARCHAR2
) RETURN NUMBER
AS
    v_count     NUMBER := 0;
    v_exists    NUMBER;
BEGIN
    -- Check owner exists
    SELECT COUNT(*) INTO v_exists
    FROM owner WHERE owner_id = p_owner_id;

    IF v_exists = 0 THEN
        RAISE_APPLICATION_ERROR(-20021,
            'Owner not found: ' || p_owner_id);
    END IF;

    -- Count parcels
    SELECT COUNT(*) INTO v_count
    FROM parcel
    WHERE owner_id = p_owner_id;

    RETURN v_count;

EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ERROR in owner_parcel_count: ' || SQLERRM);
        RETURN -1;
END owner_parcel_count;
/

-- =============================================================================
-- FUNCTION 3: has_open_dispute
-- Returns 'YES' if parcel has an open dispute, 'NO' otherwise
-- Used in validation logic before transfers
-- =============================================================================
CREATE OR REPLACE FUNCTION has_open_dispute (
    p_parcel_id IN VARCHAR2
) RETURN VARCHAR2
AS
    v_count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_count
    FROM dispute
    WHERE parcel_id = p_parcel_id
    AND dispute_status = 'OPEN';

    IF v_count > 0 THEN
        RETURN 'YES';
    ELSE
        RETURN 'NO';
    END IF;

EXCEPTION
    WHEN OTHERS THEN
        RETURN 'ERROR';
END has_open_dispute;
/

-- =============================================================================
-- Test all functions
-- =============================================================================
SET SERVEROUTPUT ON;

-- Test get_parcel_value
DECLARE
    v_val NUMBER;
BEGIN
    v_val := get_parcel_value('P001');
    DBMS_OUTPUT.PUT_LINE('P001 latest value: RWF ' ||
        TO_CHAR(v_val, 'FM999,999,999'));
END;
/

-- Test owner_parcel_count
DECLARE
    v_cnt NUMBER;
BEGIN
    v_cnt := owner_parcel_count('O001');
    DBMS_OUTPUT.PUT_LINE('O001 owns ' || v_cnt || ' parcel(s)');
END;
/

-- Test has_open_dispute
DECLARE
    v_result VARCHAR2(5);
BEGIN
    v_result := has_open_dispute('P001');
    DBMS_OUTPUT.PUT_LINE('P001 open dispute: ' || v_result);
END;
/

-- Use functions in SQL queries
SELECT
    p.parcel_id,
    p.owner_id,
    get_parcel_value(p.parcel_id)   AS current_value,
    owner_parcel_count(p.owner_id)  AS owner_total_parcels,
    has_open_dispute(p.parcel_id)   AS has_dispute
FROM parcel p
FETCH FIRST 10 ROWS ONLY;

-- =============================================================================
-- END OF SCRIPT
-- =============================================================================
