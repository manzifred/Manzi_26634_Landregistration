-- ============================================================
-- Script  : 03_add_valuation.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Procedure to record a new parcel valuation.
--           Uses IN OUT parameter to allow the caller to pass
--           a preferred val_id or receive a generated one.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

CREATE OR REPLACE PROCEDURE add_valuation (
    p_parcel_id     IN      VARCHAR2,
    p_val_amount    IN      NUMBER,
    p_assessed_by   IN      VARCHAR2,
    p_val_date      IN      DATE        DEFAULT SYSDATE,
    p_val_id        IN OUT  VARCHAR2
)
AS
    v_count     NUMBER;
BEGIN
    -- Valuation amount must be positive
    IF p_val_amount <= 0 THEN
        RAISE_APPLICATION_ERROR(-20030,
            'Valuation amount must be greater than 0. Supplied: ' || p_val_amount);
    END IF;

    -- Parcel must exist
    SELECT COUNT(*) INTO v_count FROM parcel WHERE parcel_id = p_parcel_id;
    IF v_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20010, 'Parcel not found: ' || p_parcel_id);
    END IF;

    -- If caller passed a val_id use it, otherwise generate one.
    -- IN OUT lets the caller supply their own ID or receive the generated one back.
    IF p_val_id IS NULL OR TRIM(p_val_id) = '' THEN
        p_val_id := 'V' || TO_CHAR(SYSDATE, 'YYYYMMDDHH24MISS');
    END IF;

    INSERT INTO valuation (val_id, parcel_id, val_date, val_amount, assessed_by, created_date)
    VALUES (p_val_id, p_parcel_id, p_val_date, p_val_amount, p_assessed_by, SYSDATE);

    DBMS_OUTPUT.PUT_LINE('Valuation recorded. ID: ' || p_val_id ||
        ' | Parcel: ' || p_parcel_id ||
        ' | Amount: RWF ' || TO_CHAR(p_val_amount, 'FM999,999,999'));

EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('add_valuation failed: ' || SQLERRM);
        RAISE;
END add_valuation;
/

SHOW ERRORS PROCEDURE add_valuation;
