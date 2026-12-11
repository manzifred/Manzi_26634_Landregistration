-- ============================================================
-- Script  : 02_transaction_tests.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Demonstrate COMMIT, ROLLBACK and SAVEPOINT.
--           Prove that a partially failed transaction leaves
--           the database unchanged.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

SET SERVEROUTPUT ON SIZE UNLIMITED;

-- ============================================================
-- TEST A: Successful transaction — COMMIT
-- Register a parcel and valuation in one transaction.
-- Both must be committed together.
-- ============================================================
PROMPT === TEST A: Full COMMIT — both inserts succeed ===;
DECLARE
    v_reg_id VARCHAR2(30);
    v_vid    VARCHAR2(30) := NULL;
BEGIN
    -- Insert parcel and registration
    register_parcel('P_TXN01','O001','L001','Commercial',800, SYSDATE, v_reg_id);

    -- Add a valuation in the same transaction
    add_valuation('P_TXN01', 20000000, 'Assessor_A', SYSDATE, v_vid);

    -- Commit both together — one unit of work
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('PASS — COMMIT successful. Reg: ' || v_reg_id ||
        ' | Val: ' || v_vid);
END;
/

-- Confirm both rows exist
SELECT 'PARCEL' AS tbl, COUNT(*) AS cnt
FROM parcel WHERE parcel_id = 'P_TXN01'
UNION ALL
SELECT 'VALUATION', COUNT(*)
FROM valuation WHERE parcel_id = 'P_TXN01';

-- ============================================================
-- TEST B: Failed transaction — ROLLBACK
-- Start inserting a transfer, then force an error.
-- The transfer INSERT must be rolled back completely.
-- ============================================================
PROMPT === TEST B: ROLLBACK — partial work undone ===;
DECLARE
    v_count_before NUMBER;
    v_count_after  NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_count_before FROM transfer;
    DBMS_OUTPUT.PUT_LINE('Transfer rows before: ' || v_count_before);

    BEGIN
        -- Valid transfer insert
        INSERT INTO transfer (transfer_id, parcel_id, from_owner_id, to_owner_id,
                              transfer_date, transfer_reason, created_date)
        VALUES ('T_TXN01','P_TXN01','O001','O002',SYSDATE,'Sale',SYSDATE);

        -- Force an error by inserting a duplicate transfer_id
        INSERT INTO transfer (transfer_id, parcel_id, from_owner_id, to_owner_id,
                              transfer_date, transfer_reason, created_date)
        VALUES ('T_TXN01','P_TXN01','O001','O002',SYSDATE,'Sale',SYSDATE);

        COMMIT;
        DBMS_OUTPUT.PUT_LINE('FAIL — should have raised a PK error');
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            DBMS_OUTPUT.PUT_LINE('Error caught — rolling back: ' || SQLERRM);
    END;

    SELECT COUNT(*) INTO v_count_after FROM transfer;
    DBMS_OUTPUT.PUT_LINE('Transfer rows after rollback: ' || v_count_after);

    IF v_count_before = v_count_after THEN
        DBMS_OUTPUT.PUT_LINE('PASS — no rows were added after the rollback.');
    ELSE
        DBMS_OUTPUT.PUT_LINE('FAIL — row count changed unexpectedly.');
    END IF;
END;
/

-- ============================================================
-- TEST C: SAVEPOINT — partial rollback
-- Insert a parcel successfully, set a SAVEPOINT, then try
-- an invalid valuation. Roll back to the SAVEPOINT only.
-- The parcel insert must survive; the bad valuation must not.
-- ============================================================
PROMPT === TEST C: SAVEPOINT — partial rollback ===;
DECLARE
    v_reg_id    VARCHAR2(30);
    v_vid       VARCHAR2(30) := NULL;
    v_p_before  NUMBER;
    v_v_before  NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_p_before FROM parcel    WHERE parcel_id = 'P_TXN02';
    SELECT COUNT(*) INTO v_v_before FROM valuation WHERE parcel_id = 'P_TXN02';

    -- Step 1: register a new parcel
    register_parcel('P_TXN02','O001','L001','Industrial',1200, SYSDATE, v_reg_id);
    DBMS_OUTPUT.PUT_LINE('Step 1 done: parcel P_TXN02 inserted, reg=' || v_reg_id);

    -- Step 2: set a savepoint after the parcel is in
    SAVEPOINT after_parcel_insert;
    DBMS_OUTPUT.PUT_LINE('SAVEPOINT set: after_parcel_insert');

    -- Step 3: attempt an invalid valuation (negative amount)
    BEGIN
        add_valuation('P_TXN02', -999, 'Assessor_A', SYSDATE, v_vid);
        DBMS_OUTPUT.PUT_LINE('FAIL — should have raised error');
    EXCEPTION
        WHEN OTHERS THEN
            -- Roll back only to the savepoint — the parcel insert is preserved
            ROLLBACK TO SAVEPOINT after_parcel_insert;
            DBMS_OUTPUT.PUT_LINE('Rolled back to savepoint. Error was: ' || SQLERRM);
    END;

    -- Step 4: add a valid valuation now
    v_vid := NULL;
    add_valuation('P_TXN02', 15000000, 'Assessor_A', SYSDATE, v_vid);
    DBMS_OUTPUT.PUT_LINE('Valid valuation added: ' || v_vid);

    -- Commit the whole thing
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('COMMIT done.');

    -- Verify
    DECLARE
        v_p_after NUMBER;
        v_v_after NUMBER;
    BEGIN
        SELECT COUNT(*) INTO v_p_after FROM parcel    WHERE parcel_id = 'P_TXN02';
        SELECT COUNT(*) INTO v_v_after FROM valuation WHERE parcel_id = 'P_TXN02';
        DBMS_OUTPUT.PUT_LINE('Parcel rows : before=' || v_p_before ||
                             ', after=' || v_p_after);
        DBMS_OUTPUT.PUT_LINE('Valuation rows: before=' || v_v_before ||
                             ', after=' || v_v_after);
        IF v_p_after = 1 AND v_v_after = 1 THEN
            DBMS_OUTPUT.PUT_LINE('PASS — parcel and valid valuation committed; ' ||
                                 'bad valuation rolled back to savepoint.');
        ELSE
            DBMS_OUTPUT.PUT_LINE('FAIL — unexpected row counts.');
        END IF;
    END;
END;
/

-- Confirm final state
SELECT p.parcel_id, p.land_type, v.val_amount, v.assessed_by
FROM parcel p
LEFT JOIN valuation v ON p.parcel_id = v.parcel_id
WHERE p.parcel_id IN ('P_TXN01','P_TXN02');

-- ============================================================
-- Clean up transaction test data
-- ============================================================
DELETE FROM valuation    WHERE parcel_id IN ('P_TXN01','P_TXN02');
DELETE FROM registration WHERE parcel_id IN ('P_TXN01','P_TXN02');
DELETE FROM parcel       WHERE parcel_id IN ('P_TXN01','P_TXN02');
COMMIT;
DBMS_OUTPUT.PUT_LINE('Transaction test data cleaned up.');
