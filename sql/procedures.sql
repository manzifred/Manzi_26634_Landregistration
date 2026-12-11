-- =============================================================================
-- Script   : procedures.sql
-- Project  : Land Registration System
-- Student  : Manzi Fred
-- ID       : 26634
-- Group    : A
-- Purpose  : Stored procedures for land registration business logic
-- Run as   : fred_admin connected to man_26634_fred_landregistration_db
-- =============================================================================

-- =============================================================================
-- PROCEDURE 1: register_parcel
-- Registers a new land parcel with owner and location
-- Raises exception if parcel already exists or owner not found
-- =============================================================================
CREATE OR REPLACE PROCEDURE register_parcel (
    p_parcel_id     IN VARCHAR2,
    p_owner_id      IN VARCHAR2,
    p_location_id   IN VARCHAR2,
    p_land_type     IN VARCHAR2,
    p_size_m2       IN NUMBER,
    p_reg_date      IN DATE DEFAULT SYSDATE
)
AS
    v_owner_count   NUMBER;
    v_parcel_count  NUMBER;
    v_location_count NUMBER;
    v_reg_id        VARCHAR2(20);

    ex_owner_not_found      EXCEPTION;
    ex_location_not_found   EXCEPTION;
    ex_parcel_exists        EXCEPTION;
    ex_invalid_size         EXCEPTION;

    PRAGMA EXCEPTION_INIT(ex_owner_not_found,    -20001);
    PRAGMA EXCEPTION_INIT(ex_location_not_found, -20002);
    PRAGMA EXCEPTION_INIT(ex_parcel_exists,      -20003);
    PRAGMA EXCEPTION_INIT(ex_invalid_size,       -20004);
BEGIN
    -- Validate size
    IF p_size_m2 <= 0 THEN
        RAISE_APPLICATION_ERROR(-20004,
            'Invalid parcel size: ' || p_size_m2 || '. Size must be greater than 0.');
    END IF;

    -- Check owner exists
    SELECT COUNT(*) INTO v_owner_count
    FROM owner WHERE owner_id = p_owner_id;

    IF v_owner_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20001,
            'Owner not found: ' || p_owner_id);
    END IF;

    -- Check location exists
    SELECT COUNT(*) INTO v_location_count
    FROM location WHERE location_id = p_location_id;

    IF v_location_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20002,
            'Location not found: ' || p_location_id);
    END IF;

    -- Check parcel does not already exist
    SELECT COUNT(*) INTO v_parcel_count
    FROM parcel WHERE parcel_id = p_parcel_id;

    IF v_parcel_count > 0 THEN
        RAISE_APPLICATION_ERROR(-20003,
            'Parcel already exists: ' || p_parcel_id);
    END IF;

    -- Insert parcel
    INSERT INTO parcel (parcel_id, owner_id, location_id, land_type, size_m2, created_date)
    VALUES (p_parcel_id, p_owner_id, p_location_id, p_land_type, p_size_m2, SYSDATE);

    -- Generate registration ID
    v_reg_id := 'R' || TO_CHAR(SYSDATE, 'YYYYMMDDHH24MISS');

    -- Create registration record
    INSERT INTO registration (reg_id, parcel_id, owner_id, reg_date, reg_status, created_date)
    VALUES (v_reg_id, p_parcel_id, p_owner_id, p_reg_date, 'ACTIVE', SYSDATE);

    COMMIT;

    DBMS_OUTPUT.PUT_LINE('SUCCESS: Parcel ' || p_parcel_id ||
        ' registered for owner ' || p_owner_id ||
        ' with registration ID ' || v_reg_id);

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ERROR in register_parcel: ' || SQLERRM);
        RAISE;
END register_parcel;
/

-- =============================================================================
-- PROCEDURE 2: transfer_ownership
-- Transfers ownership of a parcel from one owner to another
-- Blocks if parcel has an OPEN dispute
-- =============================================================================
CREATE OR REPLACE PROCEDURE transfer_ownership (
    p_parcel_id     IN VARCHAR2,
    p_from_owner    IN VARCHAR2,
    p_to_owner      IN VARCHAR2,
    p_reason        IN VARCHAR2,
    p_transfer_date IN DATE DEFAULT SYSDATE
)
AS
    v_dispute_count     NUMBER;
    v_parcel_count      NUMBER;
    v_from_owner_count  NUMBER;
    v_to_owner_count    NUMBER;
    v_reg_count         NUMBER;
    v_transfer_id       VARCHAR2(20);

    ex_parcel_not_found     EXCEPTION;
    ex_from_owner_invalid   EXCEPTION;
    ex_to_owner_not_found   EXCEPTION;
    ex_disputed_parcel      EXCEPTION;
    ex_same_owner           EXCEPTION;

    PRAGMA EXCEPTION_INIT(ex_parcel_not_found,   -20010);
    PRAGMA EXCEPTION_INIT(ex_from_owner_invalid, -20011);
    PRAGMA EXCEPTION_INIT(ex_to_owner_not_found, -20012);
    PRAGMA EXCEPTION_INIT(ex_disputed_parcel,    -20013);
    PRAGMA EXCEPTION_INIT(ex_same_owner,         -20014);
BEGIN
    -- Validate same owner
    IF p_from_owner = p_to_owner THEN
        RAISE_APPLICATION_ERROR(-20014,
            'Transfer rejected: from_owner and to_owner cannot be the same.');
    END IF;

    -- Check parcel exists
    SELECT COUNT(*) INTO v_parcel_count
    FROM parcel WHERE parcel_id = p_parcel_id;

    IF v_parcel_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20010,
            'Parcel not found: ' || p_parcel_id);
    END IF;

    -- Check from_owner currently owns the parcel
    SELECT COUNT(*) INTO v_from_owner_count
    FROM parcel
    WHERE parcel_id = p_parcel_id AND owner_id = p_from_owner;

    IF v_from_owner_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20011,
            'Owner ' || p_from_owner || ' does not currently own parcel ' || p_parcel_id);
    END IF;

    -- Check to_owner exists
    SELECT COUNT(*) INTO v_to_owner_count
    FROM owner WHERE owner_id = p_to_owner;

    IF v_to_owner_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20012,
            'New owner not found: ' || p_to_owner);
    END IF;

    -- Check for OPEN disputes
    SELECT COUNT(*) INTO v_dispute_count
    FROM dispute
    WHERE parcel_id = p_parcel_id AND dispute_status = 'OPEN';

    IF v_dispute_count > 0 THEN
        RAISE_APPLICATION_ERROR(-20013,
            'Transfer blocked: Parcel ' || p_parcel_id ||
            ' has ' || v_dispute_count || ' open dispute(s). Resolve disputes before transfer.');
    END IF;

    -- Generate transfer ID
    v_transfer_id := 'T' || TO_CHAR(SYSDATE, 'YYYYMMDDHH24MISS');

    -- Insert transfer record
    INSERT INTO transfer (transfer_id, parcel_id, from_owner_id, to_owner_id,
                          transfer_date, transfer_reason, created_date)
    VALUES (v_transfer_id, p_parcel_id, p_from_owner, p_to_owner,
            p_transfer_date, p_reason, SYSDATE);

    -- Update parcel owner
    UPDATE parcel SET owner_id = p_to_owner WHERE parcel_id = p_parcel_id;

    -- Update registration
    UPDATE registration
    SET owner_id = p_to_owner, reg_date = p_transfer_date
    WHERE parcel_id = p_parcel_id AND reg_status = 'ACTIVE';

    COMMIT;

    DBMS_OUTPUT.PUT_LINE('SUCCESS: Parcel ' || p_parcel_id ||
        ' transferred from ' || p_from_owner ||
        ' to ' || p_to_owner ||
        ' | Transfer ID: ' || v_transfer_id);

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ERROR in transfer_ownership: ' || SQLERRM);
        RAISE;
END transfer_ownership;
/

-- =============================================================================
-- Test PROCEDURE 1: register_parcel
-- =============================================================================
SET SERVEROUTPUT ON;

-- Test 1: Successful registration
BEGIN
    register_parcel('P_NEW01', 'O001', 'L001', 'Residential', 450);
END;
/

-- Test 2: Duplicate parcel (must fail with -20003)
BEGIN
    register_parcel('P_NEW01', 'O001', 'L001', 'Residential', 450);
END;
/

-- Test 3: Invalid size (must fail with -20004)
BEGIN
    register_parcel('P_NEW02', 'O001', 'L001', 'Residential', -100);
END;
/

-- Test 4: Owner not found (must fail with -20001)
BEGIN
    register_parcel('P_NEW03', 'O_GHOST', 'L001', 'Residential', 300);
END;
/

-- =============================================================================
-- Test PROCEDURE 2: transfer_ownership
-- =============================================================================

-- Test 5: Successful transfer
BEGIN
    transfer_ownership('P_NEW01', 'O001', 'O002', 'Sale');
END;
/

-- Test 6: Transfer with dispute (must fail with -20013)
-- First add a dispute on P001
INSERT INTO dispute VALUES ('D_TEST2','P001','O001','Test dispute','OPEN',SYSDATE,NULL,SYSDATE);
COMMIT;

BEGIN
    transfer_ownership('P001', 'O001', 'O002', 'Sale');
END;
/

-- Clean up test dispute
DELETE FROM dispute WHERE dispute_id = 'D_TEST2';
COMMIT;

-- Verify test parcel transfer
SELECT parcel_id, owner_id FROM parcel WHERE parcel_id = 'P_NEW01';
SELECT * FROM transfer WHERE parcel_id = 'P_NEW01';

-- =============================================================================
-- END OF SCRIPT
-- =============================================================================
