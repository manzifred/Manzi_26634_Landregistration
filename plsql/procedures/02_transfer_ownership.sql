-- ============================================================
-- Script  : 02_transfer_ownership.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Procedure to transfer a parcel from one owner to
--           another. Blocked if an OPEN dispute exists.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

CREATE OR REPLACE PROCEDURE transfer_ownership (
    p_parcel_id       IN  VARCHAR2,
    p_from_owner      IN  VARCHAR2,
    p_to_owner        IN  VARCHAR2,
    p_reason          IN  VARCHAR2,
    p_transfer_date   IN  DATE        DEFAULT SYSDATE,
    p_transfer_id     OUT VARCHAR2
)
AS
    v_count         NUMBER;
    v_transfer_id   VARCHAR2(30);
BEGIN
    -- A person cannot transfer a parcel to themselves
    IF p_from_owner = p_to_owner THEN
        RAISE_APPLICATION_ERROR(-20014,
            'Transfer rejected: from_owner and to_owner cannot be the same person.');
    END IF;

    -- from_owner must currently own the parcel
    SELECT COUNT(*) INTO v_count
    FROM parcel WHERE parcel_id = p_parcel_id AND owner_id = p_from_owner;
    IF v_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20011,
            p_from_owner || ' does not currently own parcel ' || p_parcel_id);
    END IF;

    -- to_owner must exist in the system
    SELECT COUNT(*) INTO v_count FROM owner WHERE owner_id = p_to_owner;
    IF v_count = 0 THEN
        RAISE_APPLICATION_ERROR(-20012, 'New owner not found: ' || p_to_owner);
    END IF;

    -- Block the transfer if the parcel has any OPEN disputes
    SELECT COUNT(*) INTO v_count
    FROM dispute WHERE parcel_id = p_parcel_id AND dispute_status = 'OPEN';
    IF v_count > 0 THEN
        RAISE_APPLICATION_ERROR(-20013,
            'Transfer blocked: parcel ' || p_parcel_id ||
            ' has ' || v_count || ' open dispute(s). Resolve them first.');
    END IF;

    -- Write the transfer record
    v_transfer_id := 'T' || TO_CHAR(SYSDATE, 'YYYYMMDDHH24MISS');
    INSERT INTO transfer (transfer_id, parcel_id, from_owner_id, to_owner_id,
                          transfer_date, transfer_reason, created_date)
    VALUES (v_transfer_id, p_parcel_id, p_from_owner, p_to_owner,
            p_transfer_date, p_reason, SYSDATE);

    -- Update the parcel's current owner
    UPDATE parcel SET owner_id = p_to_owner WHERE parcel_id = p_parcel_id;

    -- Update the active registration to reflect the new owner
    UPDATE registration
    SET owner_id = p_to_owner
    WHERE parcel_id = p_parcel_id AND reg_status = 'ACTIVE';

    -- Return the transfer ID to the caller
    p_transfer_id := v_transfer_id;

    DBMS_OUTPUT.PUT_LINE('Transfer complete. ID: ' || v_transfer_id ||
        ' | ' || p_from_owner || ' -> ' || p_to_owner);

EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('transfer_ownership failed: ' || SQLERRM);
        RAISE;
END transfer_ownership;
/

SHOW ERRORS PROCEDURE transfer_ownership;
