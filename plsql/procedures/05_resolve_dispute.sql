-- ============================================================
-- Script  : 05_resolve_dispute.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Procedure to mark a dispute as RESOLVED.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

CREATE OR REPLACE PROCEDURE resolve_dispute (
    p_dispute_id IN VARCHAR2
)
AS
    v_status    VARCHAR2(10);
BEGIN
    -- Fetch the current status; NO_DATA_FOUND means the ID does not exist
    SELECT dispute_status INTO v_status
    FROM dispute
    WHERE dispute_id = p_dispute_id;

    -- Resolving an already resolved dispute would be a data error
    IF v_status = 'RESOLVED' THEN
        RAISE_APPLICATION_ERROR(-20042,
            'Dispute ' || p_dispute_id || ' is already resolved.');
    END IF;

    UPDATE dispute
    SET dispute_status = 'RESOLVED',
        resolved_date  = SYSDATE
    WHERE dispute_id = p_dispute_id;

    DBMS_OUTPUT.PUT_LINE('Dispute ' || p_dispute_id || ' marked as RESOLVED.');

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20040,
            'Dispute not found: ' || p_dispute_id);
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('resolve_dispute failed: ' || SQLERRM);
        RAISE;
END resolve_dispute;
/

SHOW ERRORS PROCEDURE resolve_dispute;
