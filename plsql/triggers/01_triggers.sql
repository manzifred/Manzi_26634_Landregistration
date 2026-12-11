-- ============================================================
-- Script  : 01_triggers.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Database triggers that enforce business rules and
--           maintain the audit log automatically.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- Run order: run AFTER all tables and procedures are created.
-- ============================================================

-- ============================================================
-- TRIGGER 1: trg_block_double_reg
-- Fires BEFORE INSERT on REGISTRATION.
-- A parcel can only have one ACTIVE registration at a time.
-- If we try to insert another ACTIVE row for the same parcel,
-- this trigger raises an error before the row is written.
-- ============================================================
CREATE OR REPLACE TRIGGER trg_block_double_reg
BEFORE INSERT ON registration
FOR EACH ROW
DECLARE
    v_active_count NUMBER;
BEGIN
    -- Only check rows that are being inserted with ACTIVE status
    IF :NEW.reg_status = 'ACTIVE' THEN
        SELECT COUNT(*) INTO v_active_count
        FROM registration
        WHERE parcel_id  = :NEW.parcel_id
        AND   reg_status = 'ACTIVE';

        IF v_active_count > 0 THEN
            RAISE_APPLICATION_ERROR(-20050,
                'Parcel ' || :NEW.parcel_id ||
                ' already has an ACTIVE registration. ' ||
                'Set the existing one to INACTIVE before creating a new one.');
        END IF;
    END IF;
END trg_block_double_reg;
/

SHOW ERRORS TRIGGER trg_block_double_reg;

-- ============================================================
-- TRIGGER 2: trg_audit_registration
-- Fires AFTER INSERT, UPDATE or DELETE on REGISTRATION.
-- Writes one row to AUDIT_LOG for every change so the full
-- history of registration events is preserved automatically.
-- ============================================================
CREATE OR REPLACE TRIGGER trg_audit_registration
AFTER INSERT OR UPDATE OR DELETE ON registration
FOR EACH ROW
DECLARE
    v_operation VARCHAR2(10);
    v_old_val   VARCHAR2(200);
    v_new_val   VARCHAR2(200);
    v_record_id VARCHAR2(50);
BEGIN
    IF INSERTING THEN
        v_operation := 'INSERT';
        v_record_id := :NEW.reg_id;
        v_old_val   := NULL;
        v_new_val   := 'parcel=' || :NEW.parcel_id ||
                       ',owner=' || :NEW.owner_id ||
                       ',status=' || :NEW.reg_status;
    ELSIF UPDATING THEN
        v_operation := 'UPDATE';
        v_record_id := :OLD.reg_id;
        v_old_val   := 'status=' || :OLD.reg_status ||
                       ',owner=' || :OLD.owner_id;
        v_new_val   := 'status=' || :NEW.reg_status ||
                       ',owner=' || :NEW.owner_id;
    ELSE
        v_operation := 'DELETE';
        v_record_id := :OLD.reg_id;
        v_old_val   := 'parcel=' || :OLD.parcel_id ||
                       ',status=' || :OLD.reg_status;
        v_new_val   := NULL;
    END IF;

    INSERT INTO audit_log
        (table_name, operation, changed_by, change_date,
         record_id, old_value, new_value)
    VALUES
        ('REGISTRATION', v_operation, USER, SYSDATE,
         v_record_id, v_old_val, v_new_val);
END trg_audit_registration;
/

SHOW ERRORS TRIGGER trg_audit_registration;

-- ============================================================
-- TRIGGER 3: trg_audit_transfer
-- Fires AFTER INSERT on TRANSFER.
-- Every ownership transfer is logged to AUDIT_LOG immediately.
-- ============================================================
CREATE OR REPLACE TRIGGER trg_audit_transfer
AFTER INSERT ON transfer
FOR EACH ROW
BEGIN
    INSERT INTO audit_log
        (table_name, operation, changed_by, change_date,
         record_id, old_value, new_value)
    VALUES
        ('TRANSFER', 'INSERT', USER, SYSDATE,
         :NEW.transfer_id,
         'from_owner=' || :NEW.from_owner_id,
         'to_owner='   || :NEW.to_owner_id ||
         ',parcel='    || :NEW.parcel_id ||
         ',reason='    || :NEW.transfer_reason);
END trg_audit_transfer;
/

SHOW ERRORS TRIGGER trg_audit_transfer;

-- ============================================================
-- TRIGGER 4: trg_audit_dispute
-- Fires AFTER INSERT or UPDATE on DISPUTE.
-- Logs dispute creation and status changes to AUDIT_LOG.
-- ============================================================
CREATE OR REPLACE TRIGGER trg_audit_dispute
AFTER INSERT OR UPDATE ON dispute
FOR EACH ROW
DECLARE
    v_operation VARCHAR2(10);
    v_old_val   VARCHAR2(200);
    v_new_val   VARCHAR2(200);
BEGIN
    IF INSERTING THEN
        v_operation := 'INSERT';
        v_old_val   := NULL;
        v_new_val   := 'parcel=' || :NEW.parcel_id ||
                       ',status=' || :NEW.dispute_status;
    ELSE
        v_operation := 'UPDATE';
        v_old_val   := 'status=' || :OLD.dispute_status;
        v_new_val   := 'status=' || :NEW.dispute_status;
    END IF;

    INSERT INTO audit_log
        (table_name, operation, changed_by, change_date,
         record_id, old_value, new_value)
    VALUES
        ('DISPUTE', v_operation, USER, SYSDATE,
         :NEW.dispute_id, v_old_val, v_new_val);
END trg_audit_dispute;
/

SHOW ERRORS TRIGGER trg_audit_dispute;

-- ============================================================
-- Confirm all triggers compiled successfully
-- ============================================================
SELECT trigger_name, trigger_type, triggering_event,
       table_name, status
FROM user_triggers
WHERE table_name IN ('REGISTRATION','TRANSFER','DISPUTE')
ORDER BY table_name, trigger_name;
