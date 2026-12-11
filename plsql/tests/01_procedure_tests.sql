-- ============================================================
-- Script  : 01_procedure_tests.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Test all procedures and functions — normal inputs,
--           edge cases and invalid inputs.
--           Each test shows: Input | Expected | Actual result.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

SET SERVEROUTPUT ON SIZE UNLIMITED;

-- ============================================================
-- SECTION 1: register_parcel tests
-- ============================================================

-- TEST 1-A: Normal — register a new valid parcel
-- Input   : P_T001, O001, L001, Residential, 500 m2
-- Expected: SUCCESS — parcel and registration inserted
PROMPT TEST 1-A: register_parcel — normal success;
DECLARE
    v_reg_id VARCHAR2(30);
BEGIN
    register_parcel('P_T001','O001','L001','Residential',500, SYSDATE, v_reg_id);
    DBMS_OUTPUT.PUT_LINE('PASS — reg_id returned: ' || v_reg_id);
END;
/

-- TEST 1-B: Edge case — size exactly 1 m2 (boundary of CHECK > 0)
-- Input   : P_T002, O001, L001, Agricultural, 1
-- Expected: SUCCESS
PROMPT TEST 1-B: register_parcel — minimum size (1 m2);
DECLARE
    v_reg_id VARCHAR2(30);
BEGIN
    register_parcel('P_T002','O001','L001','Agricultural',1, SYSDATE, v_reg_id);
    DBMS_OUTPUT.PUT_LINE('PASS — size=1 accepted. Reg ID: ' || v_reg_id);
END;
/

-- TEST 1-C: Invalid — duplicate parcel ID (P_T001 already exists)
-- Input   : P_T001 again
-- Expected: ORA-20003 Parcel already exists
PROMPT TEST 1-C: register_parcel — duplicate parcel;
DECLARE
    v_reg_id VARCHAR2(30);
BEGIN
    register_parcel('P_T001','O001','L001','Residential',500, SYSDATE, v_reg_id);
    DBMS_OUTPUT.PUT_LINE('FAIL — should have raised error');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('PASS — error caught: ' || SQLERRM);
END;
/

-- TEST 1-D: Invalid — size = 0
-- Expected: ORA-20004 Size must be > 0
PROMPT TEST 1-D: register_parcel — zero size;
DECLARE
    v_reg_id VARCHAR2(30);
BEGIN
    register_parcel('P_T003','O001','L001','Residential',0, SYSDATE, v_reg_id);
    DBMS_OUTPUT.PUT_LINE('FAIL — should have raised error');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('PASS — error caught: ' || SQLERRM);
END;
/

-- TEST 1-E: Invalid — owner does not exist
-- Expected: ORA-20001 Owner not found
PROMPT TEST 1-E: register_parcel — unknown owner;
DECLARE
    v_reg_id VARCHAR2(30);
BEGIN
    register_parcel('P_T004','O_GHOST','L001','Residential',300, SYSDATE, v_reg_id);
    DBMS_OUTPUT.PUT_LINE('FAIL — should have raised error');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('PASS — error caught: ' || SQLERRM);
END;
/

-- ============================================================
-- SECTION 2: transfer_ownership tests
-- ============================================================

-- TEST 2-A: Normal — transfer P_T001 from O001 to O002
-- Expected: SUCCESS — transfer record inserted, parcel owner updated
PROMPT TEST 2-A: transfer_ownership — normal success;
DECLARE
    v_tid VARCHAR2(30);
BEGIN
    transfer_ownership('P_T001','O001','O002','Sale', SYSDATE, v_tid);
    DBMS_OUTPUT.PUT_LINE('PASS — transfer_id: ' || v_tid);
END;
/
-- Confirm owner changed
SELECT parcel_id, owner_id FROM parcel WHERE parcel_id = 'P_T001';

-- TEST 2-B: Invalid — same from and to owner
-- Expected: ORA-20014 Cannot transfer to same owner
PROMPT TEST 2-B: transfer_ownership — same owner;
DECLARE
    v_tid VARCHAR2(30);
BEGIN
    transfer_ownership('P_T002','O001','O001','Sale', SYSDATE, v_tid);
    DBMS_OUTPUT.PUT_LINE('FAIL — should have raised error');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('PASS — error caught: ' || SQLERRM);
END;
/

-- TEST 2-C: Invalid — parcel has open dispute
-- Setup: add a dispute then try to transfer
PROMPT TEST 2-C: transfer_ownership — blocked by open dispute;
DECLARE
    v_did VARCHAR2(30);
    v_tid VARCHAR2(30);
BEGIN
    -- Create a dispute on P_T002
    raise_dispute('P_T002','O001','Boundary encroachment test', v_did);
    DBMS_OUTPUT.PUT_LINE('Dispute created: ' || v_did);

    -- Try transfer — must be blocked
    BEGIN
        transfer_ownership('P_T002','O001','O002','Sale', SYSDATE, v_tid);
        DBMS_OUTPUT.PUT_LINE('FAIL — should have raised error');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('PASS — blocked: ' || SQLERRM);
    END;

    -- Resolve the dispute and retry
    resolve_dispute(v_did);
    transfer_ownership('P_T002','O001','O002','Sale', SYSDATE, v_tid);
    DBMS_OUTPUT.PUT_LINE('PASS — transfer after resolution: ' || v_tid);
END;
/

-- ============================================================
-- SECTION 3: add_valuation tests (IN OUT parameter)
-- ============================================================

-- TEST 3-A: Normal — let procedure generate the val_id
-- Expected: SUCCESS, v_vid populated with generated ID
PROMPT TEST 3-A: add_valuation — generated ID;
DECLARE
    v_vid VARCHAR2(30) := NULL;
BEGIN
    add_valuation('P001', 18000000, 'Assessor_B', SYSDATE, v_vid);
    DBMS_OUTPUT.PUT_LINE('PASS — val_id generated: ' || v_vid);
END;
/

-- TEST 3-B: Normal — caller provides their own val_id (IN OUT)
-- Expected: SUCCESS, their ID is used
PROMPT TEST 3-B: add_valuation — caller-supplied ID;
DECLARE
    v_vid VARCHAR2(30) := 'V_CUSTOM01';
BEGIN
    add_valuation('P002', 7500000, 'Assessor_C', SYSDATE, v_vid);
    DBMS_OUTPUT.PUT_LINE('PASS — val_id used: ' || v_vid);
END;
/

-- TEST 3-C: Invalid — negative amount
-- Expected: ORA-20030 Valuation must be > 0
PROMPT TEST 3-C: add_valuation — negative amount;
DECLARE
    v_vid VARCHAR2(30) := NULL;
BEGIN
    add_valuation('P001', -5000, 'Assessor_A', SYSDATE, v_vid);
    DBMS_OUTPUT.PUT_LINE('FAIL — should have raised error');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('PASS — error caught: ' || SQLERRM);
END;
/

-- ============================================================
-- SECTION 4: Functions
-- ============================================================

-- TEST 4-A: get_parcel_value — parcel with valuation
PROMPT TEST 4-A: get_parcel_value — existing parcel;
DECLARE
    v_val NUMBER;
BEGIN
    v_val := get_parcel_value('P001');
    DBMS_OUTPUT.PUT_LINE('P001 value: RWF ' || TO_CHAR(v_val,'FM999,999,999'));
    IF v_val > 0 THEN DBMS_OUTPUT.PUT_LINE('PASS');
    ELSE DBMS_OUTPUT.PUT_LINE('FAIL — expected > 0'); END IF;
END;
/

-- TEST 4-B: get_parcel_value — parcel does not exist
-- Expected: ORA-20020 Parcel not found
PROMPT TEST 4-B: get_parcel_value — unknown parcel;
DECLARE
    v_val NUMBER;
BEGIN
    v_val := get_parcel_value('P_GHOST');
    DBMS_OUTPUT.PUT_LINE('FAIL — should have raised error');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('PASS — error caught: ' || SQLERRM);
END;
/

-- TEST 4-C: owner_parcel_count
PROMPT TEST 4-C: owner_parcel_count;
DECLARE
    v_cnt NUMBER;
BEGIN
    v_cnt := owner_parcel_count('O001');
    DBMS_OUTPUT.PUT_LINE('O001 parcel count: ' || v_cnt);
    IF v_cnt >= 0 THEN DBMS_OUTPUT.PUT_LINE('PASS');
    ELSE DBMS_OUTPUT.PUT_LINE('FAIL'); END IF;
END;
/

-- TEST 4-D: has_open_dispute — in a SQL query context
PROMPT TEST 4-D: has_open_dispute in SQL;
SELECT p.parcel_id, has_open_dispute(p.parcel_id) AS open_dispute
FROM parcel p
FETCH FIRST 10 ROWS ONLY;

-- ============================================================
-- SECTION 5: Package tests
-- ============================================================
PROMPT TEST 5-A: land_pkg.disputed_parcels_report;
BEGIN
    land_pkg.disputed_parcels_report;
END;
/

PROMPT TEST 5-B: land_pkg.get_parcel_value;
DECLARE
    v_val NUMBER;
BEGIN
    v_val := land_pkg.get_parcel_value('P001');
    DBMS_OUTPUT.PUT_LINE('Package function result: RWF ' ||
        TO_CHAR(v_val,'FM999,999,999'));
    DBMS_OUTPUT.PUT_LINE('PASS');
END;
/

-- ============================================================
-- Clean up test parcels
-- ============================================================
DELETE FROM registration WHERE parcel_id IN ('P_T001','P_T002');
DELETE FROM valuation    WHERE parcel_id IN ('P_T001','P_T002');
DELETE FROM transfer     WHERE parcel_id IN ('P_T001','P_T002');
DELETE FROM dispute      WHERE parcel_id IN ('P_T001','P_T002');
DELETE FROM parcel       WHERE parcel_id IN ('P_T001','P_T002');
COMMIT;
DBMS_OUTPUT.PUT_LINE('Test data cleaned up.');
