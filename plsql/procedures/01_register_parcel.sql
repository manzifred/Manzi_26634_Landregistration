-- ============================================================
-- Script  : 01_register_parcel.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Procedure to register a new land parcel and create
--           its first ACTIVE registration record.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

CREATE OR REPLACE PROCEDURE register_parcel (
    p_parcel_id     IN  VARCHAR2,
    p_owner_id      IN  VARCHAR2,
    p_location_id   IN  VARCHAR2,
    p_land_type     IN  VARCHAR2,
    p_size_m2       IN  NUMBER,
    p_reg_date      IN  DATE        DEFAULT SYSDATE,
    p_reg_id        OUT VARCHAR2
)
AS
    v_count     NUMBER;
    v_reg_id    VARCHAR2(30);
BEGIN
    -- Reject negative or zero parcel size
    IF p_size_m2 <= 0 THEN
        RAISE_APPLICATION_ERROR(-20004,
            'Parcel size must be greater than 0. Supplied: ' || p_size_m2);
    END IF;

    -- Owner must exist before a parcel can be assigned to them
    SELECT COUNT(*) INTO v_count FROM owner WHERE owner_id = p_owner_id;
    IF v_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Owner not found: ' || p_owner_id);
    END IF;

    -- Location must exist
    SELECT COUNT(*) INTO v_count FROM location WHERE location_id = p_location_id;
    IF v_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Location not found: ' || p_location_id);
    END IF;

    -- Parcel ID must be unique
    SELECT COUNT(*) INTO v_count FROM parcel WHERE parcel_id = p_parcel_id;
    IF v_count > 0 THEN
        RAISE_APPLICATION_ERROR(-20003, 'Parcel already exists: ' || p_parcel_id);
    END IF;

    -- Insert the parcel
    INSERT INTO parcel (parcel_id, owner_id, location_id, land_type, size_m2, created_date)
    VALUES (p_parcel_id, p_owner_id, p_location_id, p_land_type, p_size_m2, SYSDATE);

    -- Generate the registration ID and insert the registration record
    v_reg_id := 'R' || TO_CHAR(SYSDATE, 'YYYYMMDDHH24MISS');
    INSERT INTO registration (reg_id, parcel_id, owner_id, reg_date, reg_status, created_date)
    VALUES (v_reg_id, p_parcel_id, p_owner_id, p_reg_date, 'ACTIVE', SYSDATE);

    -- Return the generated reg_id to the caller (OUT parameter)
    p_reg_id := v_reg_id;

    -- Caller commits; procedure does not auto-commit so it can be rolled back
    -- by the calling block if something fails after this call.
    DBMS_OUTPUT.PUT_LINE('Parcel ' || p_parcel_id ||
        ' registered. Registration ID: ' || v_reg_id);

EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('register_parcel failed: ' || SQLERRM);
        RAISE;
END register_parcel;
/

SHOW ERRORS PROCEDURE register_parcel;
