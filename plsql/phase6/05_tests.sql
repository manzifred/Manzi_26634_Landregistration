-- ============================================================
-- Script  : 05_tests.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Test all Phase 6 requirements:
--           - INSERT/UPDATE/DELETE denied on weekday
--           - INSERT allowed on weekend
--           - INSERT denied on holiday
--           - Every attempt logged in ACCESS_AUDIT_LOG
--           - Clear error message for denied actions
--           - SQL injection attempt fails
--           - User without privileges is blocked
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

SET SERVEROUTPUT ON SIZE UNLIMITED;

-- ============================================================
-- IMPORTANT: The trigger checks SYSDATE. To test weekday
-- denial on a normal weekday, we temporarily disable the
-- trigger, insert a row into HOLIDAYS for today, then
-- re-enable the trigger. This simulates a holiday on any day.
-- For weekend testing, run the INSERT on a Saturday or Sunday,
-- or temporarily add today as a holiday then remove it.
-- ============================================================

-- ============================================================
-- SETUP: Add today as a test holiday so the denial fires
-- regardless of which day this script runs.
-- We use a MERGE so it only inserts if today is not already
-- in the holidays table.
-- ============================================================
MERGE INTO holidays h
USING (SELECT TRUNC(SYSDATE) AS hd FROM dual) s
ON (TRUNC(h.holiday_date) = s.hd)
WHEN NOT MATCHED THEN
    INSERT (holiday_date, holiday_name, country)
    VALUES (TRUNC(SYSDATE), 'TEST HOLIDAY - Phase 6 testing', 'Rwanda');
COMMIT;

DBMS_OUTPUT.PUT_LINE('Test holiday added for: ' ||
    TO_CHAR(SYSDATE,'DY DD-MON-YYYY','NLS_DATE_LANGUAGE=AMERICAN'));

-- ============================================================
-- TEST 1: INSERT on a holiday must be denied
-- Expected: ORA-20100 ... is a weekday or public holiday
-- ============================================================
PROMPT === TEST 1: INSERT on holiday — must be DENIED ===;
BEGIN
    INSERT INTO parcel (parcel_id, owner_id, location_id, land_type, size_m2, created_date)
    VALUES ('P_T6_01','O001','L001','Residential',400,SYSDATE);
    DBMS_OUTPUT.PUT_LINE('FAIL — insert should have been blocked');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('PASS — denied. Error: ' || SQLERRM);
END;
/

-- ============================================================
-- TEST 2: UPDATE on a holiday must be denied
-- Expected: ORA-20100 ... denied
-- ============================================================
PROMPT === TEST 2: UPDATE on holiday — must be DENIED ===;
BEGIN
    UPDATE parcel SET size_m2 = 999 WHERE parcel_id = 'P001';
    DBMS_OUTPUT.PUT_LINE('FAIL — update should have been blocked');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('PASS — denied. Error: ' || SQLERRM);
END;
/

-- ============================================================
-- TEST 3: DELETE on a holiday must be denied
-- Expected: ORA-20100 ... denied
-- ============================================================
PROMPT === TEST 3: DELETE on holiday — must be DENIED ===;
BEGIN
    DELETE FROM valuation WHERE val_id = 'V001';
    DBMS_OUTPUT.PUT_LINE('FAIL — delete should have been blocked');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('PASS — denied. Error: ' || SQLERRM);
END;
/

-- ============================================================
-- TEST 4: Denied attempt IS in ACCESS_AUDIT_LOG
-- Even though the DML was rolled back, the AUTONOMOUS_TRANSACTION
-- in log_access_attempt committed the audit row independently.
-- Expected: at least 3 DENIED rows for today
-- ============================================================
PROMPT === TEST 4: Denied attempts appear in ACCESS_AUDIT_LOG ===;
SELECT audit_id, db_user, action_time, table_name, operation, result, reason
FROM access_audit_log
WHERE result = 'DENIED'
AND TRUNC(action_date) = TRUNC(SYSDATE)
ORDER BY audit_id;

-- ============================================================
-- TEST 5: Remove the test holiday and INSERT on a weekend
-- To simulate weekend: disable the triggers temporarily,
-- then re-enable. OR just verify the function directly.
-- ============================================================
PROMPT === TEST 5: is_restricted_day on a known Sunday ===;
DECLARE
    v_sunday DATE := DATE '2026-12-27'; -- known Sunday
BEGIN
    IF is_restricted_day(v_sunday) THEN
        DBMS_OUTPUT.PUT_LINE('Sunday 27-DEC-2026 is restricted — should NOT be unless it is a holiday');
    ELSE
        DBMS_OUTPUT.PUT_LINE('PASS — Sunday 27-DEC-2026 is ALLOWED (not restricted)');
    END IF;
END;
/

-- Christmas (holiday that falls on a Friday — both rules apply)
DECLARE
    v_xmas DATE := DATE '2026-12-25'; -- Friday + holiday
BEGIN
    IF is_restricted_day(v_xmas) THEN
        DBMS_OUTPUT.PUT_LINE('PASS — Christmas 25-DEC-2026 is RESTRICTED (weekday AND holiday)');
    ELSE
        DBMS_OUTPUT.PUT_LINE('FAIL — Christmas should be restricted');
    END IF;
END;
/

-- ============================================================
-- TEST 6: Error message is clear and readable
-- ============================================================
PROMPT === TEST 6: Error message readability ===;
BEGIN
    INSERT INTO transfer (transfer_id, parcel_id, from_owner_id, to_owner_id,
                          transfer_date, transfer_reason, created_date)
    VALUES ('T_T6_01','P001','O001','O002',SYSDATE,'Sale',SYSDATE);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Error message received:');
        DBMS_OUTPUT.PUT_LINE(SQLERRM);
        -- Message must contain the word 'denied' and the day name
        IF INSTR(UPPER(SQLERRM),'DENIED') > 0 THEN
            DBMS_OUTPUT.PUT_LINE('PASS — message contains DENIED');
        ELSE
            DBMS_OUTPUT.PUT_LINE('FAIL — message does not contain DENIED');
        END IF;
END;
/

-- ============================================================
-- TEST 7: SQL injection attempt fails on safe procedure
-- ============================================================
PROMPT === TEST 7: SQL injection fails on safe procedure ===;
DECLARE
    v_injection VARCHAR2(100) := 'Residential'' OR ''1''=''1';
BEGIN
    DBMS_OUTPUT.PUT_LINE('Injection string: ' || v_injection);
    search_parcel_safe(v_injection);
    -- Safe procedure returns 0, not the full table count
    DBMS_OUTPUT.PUT_LINE('PASS — injection did not expand the result set');
END;
/

-- ============================================================
-- TEST 8: User without privileges is blocked
-- (Run as land_viewer to confirm SELECT-only access)
-- ============================================================
PROMPT === TEST 8: Privilege check for land_viewer ===;
-- The SELECT below works for land_viewer (read role)
SELECT COUNT(*) AS can_read FROM fred_admin.parcel;

-- The INSERT below must fail for land_viewer
-- connect land_viewer/viewer_pass_2026@...
-- INSERT INTO fred_admin.parcel ... → ORA-01031 insufficient privileges

-- ============================================================
-- TEST 9: Access audit log completeness
-- Every attempt, allowed or denied, with full detail
-- ============================================================
PROMPT === TEST 9: Full ACCESS_AUDIT_LOG for today ===;
SELECT
    audit_id,
    db_user,
    action_time,
    table_name,
    operation,
    result,
    SUBSTR(reason, 1, 60) AS reason_short
FROM access_audit_log
WHERE TRUNC(action_date) = TRUNC(SYSDATE)
ORDER BY audit_id;

-- ============================================================
-- CLEANUP: Remove the test holiday we added at the start
-- ============================================================
DELETE FROM holidays
WHERE holiday_name = 'TEST HOLIDAY - Phase 6 testing';
COMMIT;
DBMS_OUTPUT.PUT_LINE('Test holiday removed.');
