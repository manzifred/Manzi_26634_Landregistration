-- ============================================================
-- Script  : 02_owner_parcel_count.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Function that returns the total number of parcels
--           currently registered to a specific owner.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

CREATE OR REPLACE FUNCTION owner_parcel_count (
    p_owner_id IN VARCHAR2
) RETURN NUMBER
AS
    v_exists    NUMBER;
    v_count     NUMBER := 0;
BEGIN
    -- Validate the owner exists first so the caller gets a meaningful error
    SELECT COUNT(*) INTO v_exists FROM owner WHERE owner_id = p_owner_id;
    IF v_exists = 0 THEN
        RAISE_APPLICATION_ERROR(-20021, 'Owner not found: ' || p_owner_id);
    END IF;

    SELECT COUNT(*) INTO v_count
    FROM parcel
    WHERE owner_id = p_owner_id;

    RETURN v_count;

EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('owner_parcel_count error: ' || SQLERRM);
        RAISE;
END owner_parcel_count;
/

SHOW ERRORS FUNCTION owner_parcel_count;
