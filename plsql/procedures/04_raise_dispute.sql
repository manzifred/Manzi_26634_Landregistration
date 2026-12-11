-- ============================================================
-- Script  : 04_raise_dispute.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Procedure to record a new OPEN dispute against a parcel.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

CREATE OR REPLACE PROCEDURE raise_dispute (
    p_parcel_id     IN  VARCHAR2,
    p_owner_id      IN  VARCHAR2,
    p_description   IN  VARCHAR2,
    p_dispute_id    OUT VARCHAR2
)
AS
    v_count         NUMBER;
    v_dispute_id    VARCHAR2(30);
BEGIN
    -- Description cannot be blank
    IF TRIM(p_description) IS NULL OR TRIM(p_description) = '' THEN
        RAISE_APPLICATION_ERROR(-20041,
            'Dispute description cannot be empty.');
    END IF;

    -- Parcel must exist
    SELECT COUNT(*) INTO v_count FROM parcel WHERE parcel_id = p_parcel_id;
    IF v_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20010, 'Parcel not found: ' || p_parcel_id);
    END IF;

    -- Owner must exist (nullable FK — still validated here for a better message)
    SELECT COUNT(*) INTO v_count FROM owner WHERE owner_id = p_owner_id;
    IF v_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Owner not found: ' || p_owner_id);
    END IF;

    v_dispute_id := 'D' || TO_CHAR(SYSDATE, 'YYYYMMDDHH24MISS');
    INSERT INTO dispute (dispute_id, parcel_id, raised_by_owner_id,
                         description, dispute_status, raised_date, created_date)
    VALUES (v_dispute_id, p_parcel_id, p_owner_id,
            p_description, 'OPEN', SYSDATE, SYSDATE);

    p_dispute_id := v_dispute_id;

    DBMS_OUTPUT.PUT_LINE('Dispute raised. ID: ' || v_dispute_id ||
        ' | Parcel: ' || p_parcel_id);

EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('raise_dispute failed: ' || SQLERRM);
        RAISE;
END raise_dispute;
/

SHOW ERRORS PROCEDURE raise_dispute;
