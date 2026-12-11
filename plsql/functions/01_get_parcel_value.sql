-- ============================================================
-- Script  : 01_get_parcel_value.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Function that returns the most recent valuation
--           amount for a given parcel. Returns 0 if no
--           valuation has been recorded yet.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

CREATE OR REPLACE FUNCTION get_parcel_value (
    p_parcel_id IN VARCHAR2
) RETURN NUMBER
AS
    v_value NUMBER := 0;
    v_count NUMBER;
BEGIN
    -- Raise an error if the parcel does not exist at all
    SELECT COUNT(*) INTO v_count FROM parcel WHERE parcel_id = p_parcel_id;
    IF v_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20020, 'Parcel not found: ' || p_parcel_id);
    END IF;

    -- Pick the valuation with the latest date; ROWNUM = 1 handles ties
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
        -- Parcel exists but has no valuation yet — return 0, not an error
        RETURN 0;
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('get_parcel_value error: ' || SQLERRM);
        RAISE;
END get_parcel_value;
/

SHOW ERRORS FUNCTION get_parcel_value;
