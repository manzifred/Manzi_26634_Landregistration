-- ============================================================
-- Script  : 03_compound_trigger.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Compound trigger on PARCEL, REGISTRATION, TRANSFER,
--           VALUATION and DISPUTE that blocks INSERT, UPDATE and
--           DELETE on weekdays and public holidays, and logs
--           every attempt to ACCESS_AUDIT_LOG.
--
-- Why a compound trigger, not simple triggers?
--   A simple BEFORE ROW trigger cannot insert into a table that
--   is in the same transaction (mutating table error ORA-04091
--   can occur). More importantly, if we used separate simple
--   triggers for the row-level check and the audit-log insert,
--   and the DML is denied, the ROLLBACK that fires to cancel
--   the denied DML would also roll back the audit log insert —
--   leaving no record that the attempt happened.
--   A compound trigger solves this by using an AFTER STATEMENT
--   section with an AUTONOMOUS_TRANSACTION pragma in a helper
--   procedure, so the audit log entry is committed independently
--   of the main transaction. The row-level BEFORE section does
--   the check and raises the error; the AFTER STATEMENT section
--   writes the audit record unconditionally.
-- ============================================================

-- ============================================================
-- Helper procedure: writes one row to ACCESS_AUDIT_LOG using
-- an autonomous transaction so the row is committed even when
-- the calling DML is rolled back (denied attempt).
-- ============================================================
CREATE OR REPLACE PROCEDURE log_access_attempt (
    p_table_name  IN VARCHAR2,
    p_operation   IN VARCHAR2,
    p_result      IN VARCHAR2,
    p_reason      IN VARCHAR2 DEFAULT NULL
) AS
    PRAGMA AUTONOMOUS_TRANSACTION;
BEGIN
    INSERT INTO access_audit_log
        (db_user, action_date, action_time,
         table_name, operation, result, reason)
    VALUES
        (USER, TRUNC(SYSDATE), TO_CHAR(SYSDATE,'HH24:MI:SS'),
         p_table_name, p_operation, p_result, p_reason);
    COMMIT;
END log_access_attempt;
/

SHOW ERRORS PROCEDURE log_access_attempt;

-- ============================================================
-- Compound trigger: PARCEL
-- ============================================================
CREATE OR REPLACE TRIGGER trg_restrict_parcel
FOR INSERT OR UPDATE OR DELETE ON parcel
COMPOUND TRIGGER

    v_operation  VARCHAR2(10);
    v_denied     BOOLEAN := FALSE;
    v_reason     VARCHAR2(200);

BEFORE EACH ROW IS
BEGIN
    -- Determine operation type
    IF    INSERTING THEN v_operation := 'INSERT';
    ELSIF UPDATING  THEN v_operation := 'UPDATE';
    ELSE                 v_operation := 'DELETE';
    END IF;

    -- Check if today is restricted
    IF is_restricted_day(SYSDATE) THEN
        v_denied := TRUE;
        v_reason := v_operation || ' on PARCEL denied: ' ||
                    TO_CHAR(SYSDATE,'DY DD-MON-YYYY',
                            'NLS_DATE_LANGUAGE=AMERICAN') ||
                    ' is a weekday or public holiday.';
        -- Log the denied attempt before raising (autonomous transaction
        -- ensures the log survives the rollback that follows)
        log_access_attempt('PARCEL', v_operation, 'DENIED', v_reason);
        RAISE_APPLICATION_ERROR(-20100, v_reason);
    END IF;
END BEFORE EACH ROW;

AFTER STATEMENT IS
BEGIN
    -- Only log ALLOWED when DML was not denied
    IF NOT v_denied THEN
        log_access_attempt('PARCEL', v_operation, 'ALLOWED', NULL);
    END IF;
END AFTER STATEMENT;

END trg_restrict_parcel;
/

SHOW ERRORS TRIGGER trg_restrict_parcel;

-- ============================================================
-- Compound trigger: REGISTRATION
-- ============================================================
CREATE OR REPLACE TRIGGER trg_restrict_registration
FOR INSERT OR UPDATE OR DELETE ON registration
COMPOUND TRIGGER

    v_operation  VARCHAR2(10);
    v_denied     BOOLEAN := FALSE;
    v_reason     VARCHAR2(200);

BEFORE EACH ROW IS
BEGIN
    IF    INSERTING THEN v_operation := 'INSERT';
    ELSIF UPDATING  THEN v_operation := 'UPDATE';
    ELSE                 v_operation := 'DELETE';
    END IF;

    IF is_restricted_day(SYSDATE) THEN
        v_denied := TRUE;
        v_reason := v_operation || ' on REGISTRATION denied: ' ||
                    TO_CHAR(SYSDATE,'DY DD-MON-YYYY',
                            'NLS_DATE_LANGUAGE=AMERICAN') ||
                    ' is a weekday or public holiday.';
        log_access_attempt('REGISTRATION', v_operation, 'DENIED', v_reason);
        RAISE_APPLICATION_ERROR(-20101, v_reason);
    END IF;
END BEFORE EACH ROW;

AFTER STATEMENT IS
BEGIN
    IF NOT v_denied THEN
        log_access_attempt('REGISTRATION', v_operation, 'ALLOWED', NULL);
    END IF;
END AFTER STATEMENT;

END trg_restrict_registration;
/

SHOW ERRORS TRIGGER trg_restrict_registration;

-- ============================================================
-- Compound trigger: TRANSFER
-- ============================================================
CREATE OR REPLACE TRIGGER trg_restrict_transfer
FOR INSERT OR UPDATE OR DELETE ON transfer
COMPOUND TRIGGER

    v_operation  VARCHAR2(10);
    v_denied     BOOLEAN := FALSE;
    v_reason     VARCHAR2(200);

BEFORE EACH ROW IS
BEGIN
    IF    INSERTING THEN v_operation := 'INSERT';
    ELSIF UPDATING  THEN v_operation := 'UPDATE';
    ELSE                 v_operation := 'DELETE';
    END IF;

    IF is_restricted_day(SYSDATE) THEN
        v_denied := TRUE;
        v_reason := v_operation || ' on TRANSFER denied: ' ||
                    TO_CHAR(SYSDATE,'DY DD-MON-YYYY',
                            'NLS_DATE_LANGUAGE=AMERICAN') ||
                    ' is a weekday or public holiday.';
        log_access_attempt('TRANSFER', v_operation, 'DENIED', v_reason);
        RAISE_APPLICATION_ERROR(-20102, v_reason);
    END IF;
END BEFORE EACH ROW;

AFTER STATEMENT IS
BEGIN
    IF NOT v_denied THEN
        log_access_attempt('TRANSFER', v_operation, 'ALLOWED', NULL);
    END IF;
END AFTER STATEMENT;

END trg_restrict_transfer;
/

SHOW ERRORS TRIGGER trg_restrict_transfer;

-- ============================================================
-- Compound trigger: VALUATION
-- ============================================================
CREATE OR REPLACE TRIGGER trg_restrict_valuation
FOR INSERT OR UPDATE OR DELETE ON valuation
COMPOUND TRIGGER

    v_operation  VARCHAR2(10);
    v_denied     BOOLEAN := FALSE;
    v_reason     VARCHAR2(200);

BEFORE EACH ROW IS
BEGIN
    IF    INSERTING THEN v_operation := 'INSERT';
    ELSIF UPDATING  THEN v_operation := 'UPDATE';
    ELSE                 v_operation := 'DELETE';
    END IF;

    IF is_restricted_day(SYSDATE) THEN
        v_denied := TRUE;
        v_reason := v_operation || ' on VALUATION denied: ' ||
                    TO_CHAR(SYSDATE,'DY DD-MON-YYYY',
                            'NLS_DATE_LANGUAGE=AMERICAN') ||
                    ' is a weekday or public holiday.';
        log_access_attempt('VALUATION', v_operation, 'DENIED', v_reason);
        RAISE_APPLICATION_ERROR(-20103, v_reason);
    END IF;
END BEFORE EACH ROW;

AFTER STATEMENT IS
BEGIN
    IF NOT v_denied THEN
        log_access_attempt('VALUATION', v_operation, 'ALLOWED', NULL);
    END IF;
END AFTER STATEMENT;

END trg_restrict_valuation;
/

SHOW ERRORS TRIGGER trg_restrict_valuation;

-- ============================================================
-- Compound trigger: DISPUTE
-- ============================================================
CREATE OR REPLACE TRIGGER trg_restrict_dispute
FOR INSERT OR UPDATE OR DELETE ON dispute
COMPOUND TRIGGER

    v_operation  VARCHAR2(10);
    v_denied     BOOLEAN := FALSE;
    v_reason     VARCHAR2(200);

BEFORE EACH ROW IS
BEGIN
    IF    INSERTING THEN v_operation := 'INSERT';
    ELSIF UPDATING  THEN v_operation := 'UPDATE';
    ELSE                 v_operation := 'DELETE';
    END IF;

    IF is_restricted_day(SYSDATE) THEN
        v_denied := TRUE;
        v_reason := v_operation || ' on DISPUTE denied: ' ||
                    TO_CHAR(SYSDATE,'DY DD-MON-YYYY',
                            'NLS_DATE_LANGUAGE=AMERICAN') ||
                    ' is a weekday or public holiday.';
        log_access_attempt('DISPUTE', v_operation, 'DENIED', v_reason);
        RAISE_APPLICATION_ERROR(-20104, v_reason);
    END IF;
END BEFORE EACH ROW;

AFTER STATEMENT IS
BEGIN
    IF NOT v_denied THEN
        log_access_attempt('DISPUTE', v_operation, 'ALLOWED', NULL);
    END IF;
END AFTER STATEMENT;

END trg_restrict_dispute;
/

SHOW ERRORS TRIGGER trg_restrict_dispute;

-- ============================================================
-- Confirm all Phase 6 triggers compiled
-- ============================================================
SELECT trigger_name, table_name, trigger_type, status
FROM user_triggers
WHERE trigger_name LIKE 'TRG_RESTRICT%'
ORDER BY table_name;
