-- =============================================================================
-- Script   : packages.sql
-- Project  : Land Registration System
-- Student  : Manzi Fred
-- ID       : 26634
-- Group    : A
-- Purpose  : Package grouping all land registration procedures and functions
-- Run as   : fred_admin connected to man_26634_fred_landregistration_db
-- =============================================================================

-- =============================================================================
-- PACKAGE SPECIFICATION: land_pkg
-- =============================================================================
CREATE OR REPLACE PACKAGE land_pkg AS

    -- Procedures
    PROCEDURE register_parcel (
        p_parcel_id     IN VARCHAR2,
        p_owner_id      IN VARCHAR2,
        p_location_id   IN VARCHAR2,
        p_land_type     IN VARCHAR2,
        p_size_m2       IN NUMBER,
        p_reg_date      IN DATE DEFAULT SYSDATE
    );

    PROCEDURE transfer_ownership (
        p_parcel_id     IN VARCHAR2,
        p_from_owner    IN VARCHAR2,
        p_to_owner      IN VARCHAR2,
        p_reason        IN VARCHAR2,
        p_transfer_date IN DATE DEFAULT SYSDATE
    );

    PROCEDURE add_valuation (
        p_parcel_id     IN VARCHAR2,
        p_val_amount    IN NUMBER,
        p_assessed_by   IN VARCHAR2,
        p_val_date      IN DATE DEFAULT SYSDATE
    );

    PROCEDURE raise_dispute (
        p_parcel_id     IN VARCHAR2,
        p_owner_id      IN VARCHAR2,
        p_description   IN VARCHAR2
    );

    PROCEDURE resolve_dispute (
        p_dispute_id    IN VARCHAR2
    );

    -- Functions
    FUNCTION get_parcel_value (
        p_parcel_id IN VARCHAR2
    ) RETURN NUMBER;

    FUNCTION owner_parcel_count (
        p_owner_id IN VARCHAR2
    ) RETURN NUMBER;

    FUNCTION has_open_dispute (
        p_parcel_id IN VARCHAR2
    ) RETURN VARCHAR2;

    -- Cursor report procedure
    PROCEDURE disputed_parcels_report;

END land_pkg;
/

-- =============================================================================
-- PACKAGE BODY: land_pkg
-- =============================================================================
CREATE OR REPLACE PACKAGE BODY land_pkg AS

    -- -----------------------------------------------------------------------
    -- PROCEDURE: register_parcel
    -- -----------------------------------------------------------------------
    PROCEDURE register_parcel (
        p_parcel_id     IN VARCHAR2,
        p_owner_id      IN VARCHAR2,
        p_location_id   IN VARCHAR2,
        p_land_type     IN VARCHAR2,
        p_size_m2       IN NUMBER,
        p_reg_date      IN DATE DEFAULT SYSDATE
    ) AS
        v_count     NUMBER;
        v_reg_id    VARCHAR2(30);
    BEGIN
        IF p_size_m2 <= 0 THEN
            RAISE_APPLICATION_ERROR(-20004, 'Size must be > 0');
        END IF;

        SELECT COUNT(*) INTO v_count FROM owner WHERE owner_id = p_owner_id;
        IF v_count = 0 THEN
            RAISE_APPLICATION_ERROR(-20001, 'Owner not found: ' || p_owner_id);
        END IF;

        SELECT COUNT(*) INTO v_count FROM location WHERE location_id = p_location_id;
        IF v_count = 0 THEN
            RAISE_APPLICATION_ERROR(-20002, 'Location not found: ' || p_location_id);
        END IF;

        SELECT COUNT(*) INTO v_count FROM parcel WHERE parcel_id = p_parcel_id;
        IF v_count > 0 THEN
            RAISE_APPLICATION_ERROR(-20003, 'Parcel already exists: ' || p_parcel_id);
        END IF;

        INSERT INTO parcel (parcel_id, owner_id, location_id, land_type, size_m2, created_date)
        VALUES (p_parcel_id, p_owner_id, p_location_id, p_land_type, p_size_m2, SYSDATE);

        v_reg_id := 'R' || TO_CHAR(SYSDATE, 'YYYYMMDDHH24MISS');
        INSERT INTO registration (reg_id, parcel_id, owner_id, reg_date, reg_status, created_date)
        VALUES (v_reg_id, p_parcel_id, p_owner_id, p_reg_date, 'ACTIVE', SYSDATE);

        COMMIT;
        DBMS_OUTPUT.PUT_LINE('Parcel ' || p_parcel_id || ' registered. Reg ID: ' || v_reg_id);
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            RAISE;
    END register_parcel;

    -- -----------------------------------------------------------------------
    -- PROCEDURE: transfer_ownership
    -- -----------------------------------------------------------------------
    PROCEDURE transfer_ownership (
        p_parcel_id     IN VARCHAR2,
        p_from_owner    IN VARCHAR2,
        p_to_owner      IN VARCHAR2,
        p_reason        IN VARCHAR2,
        p_transfer_date IN DATE DEFAULT SYSDATE
    ) AS
        v_count         NUMBER;
        v_transfer_id   VARCHAR2(30);
    BEGIN
        IF p_from_owner = p_to_owner THEN
            RAISE_APPLICATION_ERROR(-20014, 'Cannot transfer to same owner');
        END IF;

        SELECT COUNT(*) INTO v_count FROM parcel
        WHERE parcel_id = p_parcel_id AND owner_id = p_from_owner;
        IF v_count = 0 THEN
            RAISE_APPLICATION_ERROR(-20011,
                p_from_owner || ' does not own ' || p_parcel_id);
        END IF;

        SELECT COUNT(*) INTO v_count FROM owner WHERE owner_id = p_to_owner;
        IF v_count = 0 THEN
            RAISE_APPLICATION_ERROR(-20012, 'New owner not found: ' || p_to_owner);
        END IF;

        SELECT COUNT(*) INTO v_count FROM dispute
        WHERE parcel_id = p_parcel_id AND dispute_status = 'OPEN';
        IF v_count > 0 THEN
            RAISE_APPLICATION_ERROR(-20013,
                'Transfer blocked: ' || v_count || ' open dispute(s) on ' || p_parcel_id);
        END IF;

        v_transfer_id := 'T' || TO_CHAR(SYSDATE, 'YYYYMMDDHH24MISS');
        INSERT INTO transfer (transfer_id, parcel_id, from_owner_id, to_owner_id,
                              transfer_date, transfer_reason, created_date)
        VALUES (v_transfer_id, p_parcel_id, p_from_owner, p_to_owner,
                p_transfer_date, p_reason, SYSDATE);

        UPDATE parcel SET owner_id = p_to_owner WHERE parcel_id = p_parcel_id;
        UPDATE registration SET owner_id = p_to_owner
        WHERE parcel_id = p_parcel_id AND reg_status = 'ACTIVE';

        COMMIT;
        DBMS_OUTPUT.PUT_LINE('Transfer complete. ID: ' || v_transfer_id);
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            RAISE;
    END transfer_ownership;

    -- -----------------------------------------------------------------------
    -- PROCEDURE: add_valuation
    -- -----------------------------------------------------------------------
    PROCEDURE add_valuation (
        p_parcel_id     IN VARCHAR2,
        p_val_amount    IN NUMBER,
        p_assessed_by   IN VARCHAR2,
        p_val_date      IN DATE DEFAULT SYSDATE
    ) AS
        v_count     NUMBER;
        v_val_id    VARCHAR2(30);
    BEGIN
        IF p_val_amount <= 0 THEN
            RAISE_APPLICATION_ERROR(-20030, 'Valuation must be > 0');
        END IF;

        SELECT COUNT(*) INTO v_count FROM parcel WHERE parcel_id = p_parcel_id;
        IF v_count = 0 THEN
            RAISE_APPLICATION_ERROR(-20010, 'Parcel not found: ' || p_parcel_id);
        END IF;

        v_val_id := 'V' || TO_CHAR(SYSDATE, 'YYYYMMDDHH24MISS');
        INSERT INTO valuation (val_id, parcel_id, val_date, val_amount, assessed_by, created_date)
        VALUES (v_val_id, p_parcel_id, p_val_date, p_val_amount, p_assessed_by, SYSDATE);

        COMMIT;
        DBMS_OUTPUT.PUT_LINE('Valuation added. ID: ' || v_val_id ||
            ' | Amount: RWF ' || TO_CHAR(p_val_amount,'FM999,999,999'));
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            RAISE;
    END add_valuation;

    -- -----------------------------------------------------------------------
    -- PROCEDURE: raise_dispute
    -- -----------------------------------------------------------------------
    PROCEDURE raise_dispute (
        p_parcel_id     IN VARCHAR2,
        p_owner_id      IN VARCHAR2,
        p_description   IN VARCHAR2
    ) AS
        v_count         NUMBER;
        v_dispute_id    VARCHAR2(30);
    BEGIN
        SELECT COUNT(*) INTO v_count FROM parcel WHERE parcel_id = p_parcel_id;
        IF v_count = 0 THEN
            RAISE_APPLICATION_ERROR(-20010, 'Parcel not found: ' || p_parcel_id);
        END IF;

        v_dispute_id := 'D' || TO_CHAR(SYSDATE, 'YYYYMMDDHH24MISS');
        INSERT INTO dispute (dispute_id, parcel_id, raised_by_owner_id,
                             description, dispute_status, raised_date, created_date)
        VALUES (v_dispute_id, p_parcel_id, p_owner_id,
                p_description, 'OPEN', SYSDATE, SYSDATE);

        COMMIT;
        DBMS_OUTPUT.PUT_LINE('Dispute raised. ID: ' || v_dispute_id);
    END raise_dispute;

    -- -----------------------------------------------------------------------
    -- PROCEDURE: resolve_dispute
    -- -----------------------------------------------------------------------
    PROCEDURE resolve_dispute (
        p_dispute_id IN VARCHAR2
    ) AS
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_count FROM dispute WHERE dispute_id = p_dispute_id;
        IF v_count = 0 THEN
            RAISE_APPLICATION_ERROR(-20040, 'Dispute not found: ' || p_dispute_id);
        END IF;

        UPDATE dispute
        SET dispute_status = 'RESOLVED', resolved_date = SYSDATE
        WHERE dispute_id = p_dispute_id;

        COMMIT;
        DBMS_OUTPUT.PUT_LINE('Dispute ' || p_dispute_id || ' resolved.');
    END resolve_dispute;

    -- -----------------------------------------------------------------------
    -- FUNCTION: get_parcel_value
    -- -----------------------------------------------------------------------
    FUNCTION get_parcel_value (p_parcel_id IN VARCHAR2) RETURN NUMBER AS
        v_value NUMBER := 0;
    BEGIN
        SELECT val_amount INTO v_value FROM valuation
        WHERE parcel_id = p_parcel_id
        AND val_date = (SELECT MAX(val_date) FROM valuation WHERE parcel_id = p_parcel_id)
        AND ROWNUM = 1;
        RETURN v_value;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN RETURN 0;
        WHEN OTHERS THEN RETURN -1;
    END get_parcel_value;

    -- -----------------------------------------------------------------------
    -- FUNCTION: owner_parcel_count
    -- -----------------------------------------------------------------------
    FUNCTION owner_parcel_count (p_owner_id IN VARCHAR2) RETURN NUMBER AS
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_count FROM parcel WHERE owner_id = p_owner_id;
        RETURN v_count;
    EXCEPTION
        WHEN OTHERS THEN RETURN -1;
    END owner_parcel_count;

    -- -----------------------------------------------------------------------
    -- FUNCTION: has_open_dispute
    -- -----------------------------------------------------------------------
    FUNCTION has_open_dispute (p_parcel_id IN VARCHAR2) RETURN VARCHAR2 AS
        v_count NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_count FROM dispute
        WHERE parcel_id = p_parcel_id AND dispute_status = 'OPEN';
        IF v_count > 0 THEN RETURN 'YES'; ELSE RETURN 'NO'; END IF;
    END has_open_dispute;

    -- -----------------------------------------------------------------------
    -- PROCEDURE: disputed_parcels_report
    -- -----------------------------------------------------------------------
    PROCEDURE disputed_parcels_report AS
        v_total NUMBER := 0;
    BEGIN
        DBMS_OUTPUT.PUT_LINE('=== OPEN DISPUTES REPORT ===');
        FOR rec IN (
            SELECT d.dispute_id, d.parcel_id, o.full_name, l.district,
                   d.description, d.raised_date
            FROM dispute d
            JOIN parcel p   ON d.parcel_id   = p.parcel_id
            JOIN owner o    ON p.owner_id    = o.owner_id
            JOIN location l ON p.location_id = l.location_id
            WHERE d.dispute_status = 'OPEN'
            ORDER BY d.raised_date DESC
        ) LOOP
            v_total := v_total + 1;
            DBMS_OUTPUT.PUT_LINE(rec.dispute_id || ' | ' || rec.parcel_id ||
                ' | ' || rec.district || ' | ' || rec.full_name);
        END LOOP;
        DBMS_OUTPUT.PUT_LINE('Total: ' || v_total || ' open disputes');
    END disputed_parcels_report;

END land_pkg;
/

-- =============================================================================
-- Test the package
-- =============================================================================
SET SERVEROUTPUT ON;

-- Test add_valuation via package
BEGIN
    land_pkg.add_valuation('P001', 15000000, 'Assessor_A');
END;
/

-- Test raise_dispute via package
BEGIN
    land_pkg.raise_dispute('P002', 'O002', 'Boundary encroachment by neighbor');
END;
/

-- Test get_parcel_value via package
DECLARE
    v_val NUMBER;
BEGIN
    v_val := land_pkg.get_parcel_value('P001');
    DBMS_OUTPUT.PUT_LINE('P001 value: RWF ' || TO_CHAR(v_val, 'FM999,999,999'));
END;
/

-- Test report via package
BEGIN
    land_pkg.disputed_parcels_report;
END;
/

-- Verify package objects
SELECT object_name, object_type, status
FROM user_objects
WHERE object_name = 'LAND_PKG';

-- =============================================================================
-- END OF SCRIPT
-- =============================================================================
