-- ============================================================
-- Script  : 03_has_open_dispute.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Validation function used before processing a transfer.
--           Returns 'YES' if the parcel has at least one OPEN
--           dispute, 'NO' otherwise.
--           Callable from SQL queries and from PL/SQL blocks.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

CREATE OR REPLACE FUNCTION has_open_dispute (
    p_parcel_id IN VARCHAR2
) RETURN VARCHAR2
AS
    v_count NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_count
    FROM dispute
    WHERE parcel_id    = p_parcel_id
    AND   dispute_status = 'OPEN';

    IF v_count > 0 THEN
        RETURN 'YES';
    ELSE
        RETURN 'NO';
    END IF;

EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('has_open_dispute error: ' || SQLERRM);
        RETURN 'ERROR';
END has_open_dispute;
/

SHOW ERRORS FUNCTION has_open_dispute;
