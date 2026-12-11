-- ============================================================
-- Script  : 01_cursors_and_bulk.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Explicit cursor for OPEN disputes report, a
--           parameterised cursor for district parcels, and
--           BULK COLLECT + FORALL for batch valuation updates.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

SET SERVEROUTPUT ON SIZE UNLIMITED;

-- ============================================================
-- CURSOR 1: Explicit cursor — OPEN disputes report
-- Why explicit cursor and not a simple FOR loop?
-- We need to track totals across iterations (v_total) and
-- we want the cursor declared separately so its %ROWTYPE
-- can be reused in other blocks if needed.
-- ============================================================
DECLARE
    CURSOR c_disputes IS
        SELECT
            d.dispute_id,
            d.parcel_id,
            p.land_type,
            p.size_m2,
            o.full_name         AS owner_name,
            l.district,
            l.sector,
            d.description,
            d.raised_date,
            d.dispute_status
        FROM dispute d
        JOIN parcel   p ON d.parcel_id   = p.parcel_id
        JOIN owner    o ON p.owner_id    = o.owner_id
        JOIN location l ON p.location_id = l.location_id
        WHERE d.dispute_status = 'OPEN'
        ORDER BY d.raised_date DESC;

    v_rec       c_disputes%ROWTYPE;
    v_total     NUMBER := 0;
BEGIN
    DBMS_OUTPUT.PUT_LINE('================================================');
    DBMS_OUTPUT.PUT_LINE('  OPEN DISPUTES REPORT');
    DBMS_OUTPUT.PUT_LINE('  Generated: ' || TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI'));
    DBMS_OUTPUT.PUT_LINE('================================================');

    OPEN c_disputes;
    LOOP
        FETCH c_disputes INTO v_rec;
        EXIT WHEN c_disputes%NOTFOUND;
        v_total := v_total + 1;

        DBMS_OUTPUT.PUT_LINE('--- Dispute #' || v_total);
        DBMS_OUTPUT.PUT_LINE('  ID       : ' || v_rec.dispute_id);
        DBMS_OUTPUT.PUT_LINE('  Parcel   : ' || v_rec.parcel_id ||
                             ' (' || v_rec.land_type ||
                             ', ' || v_rec.size_m2 || ' m2)');
        DBMS_OUTPUT.PUT_LINE('  Location : ' || v_rec.district ||
                             ' / ' || v_rec.sector);
        DBMS_OUTPUT.PUT_LINE('  Owner    : ' || v_rec.owner_name);
        DBMS_OUTPUT.PUT_LINE('  Raised   : ' ||
                             TO_CHAR(v_rec.raised_date,'DD-MON-YYYY'));
        DBMS_OUTPUT.PUT_LINE('  Desc     : ' || v_rec.description);
    END LOOP;
    CLOSE c_disputes;

    DBMS_OUTPUT.PUT_LINE('================================================');
    DBMS_OUTPUT.PUT_LINE('Total open disputes: ' || v_total);
    DBMS_OUTPUT.PUT_LINE('================================================');
END;
/

-- ============================================================
-- CURSOR 2: Parameterised cursor — parcels by district
-- Accepts a district name as parameter so the same cursor
-- definition can be reused for any district without rewriting.
-- ============================================================
DECLARE
    CURSOR c_district_parcels (p_district IN VARCHAR2) IS
        SELECT
            p.parcel_id,
            o.full_name         AS owner_name,
            l.sector,
            p.land_type,
            p.size_m2,
            v.val_amount,
            r.reg_status
        FROM parcel p
        JOIN owner    o ON p.owner_id    = o.owner_id
        JOIN location l ON p.location_id = l.location_id
        LEFT JOIN registration r ON p.parcel_id = r.parcel_id
            AND r.reg_status = 'ACTIVE'
        LEFT JOIN valuation v ON p.parcel_id = v.parcel_id
            AND v.val_date = (SELECT MAX(val_date) FROM valuation v2
                              WHERE v2.parcel_id = p.parcel_id)
        WHERE l.district = p_district
        ORDER BY p.parcel_id;

    v_total_area    NUMBER := 0;
    v_total_value   NUMBER := 0;
    v_count         NUMBER := 0;
BEGIN
    DBMS_OUTPUT.PUT_LINE('================================================');
    DBMS_OUTPUT.PUT_LINE('  PARCELS IN DISTRICT: Gasabo');
    DBMS_OUTPUT.PUT_LINE('================================================');

    FOR rec IN c_district_parcels('Gasabo') LOOP
        v_count       := v_count + 1;
        v_total_area  := v_total_area  + NVL(rec.size_m2, 0);
        v_total_value := v_total_value + NVL(rec.val_amount, 0);

        DBMS_OUTPUT.PUT_LINE(
            RPAD(rec.parcel_id, 8) || ' | ' ||
            RPAD(rec.land_type, 14) || ' | ' ||
            LPAD(rec.size_m2, 7) || ' m2 | ' ||
            'RWF ' || TO_CHAR(NVL(rec.val_amount,0), 'FM999,999,999'));
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('Total parcels : ' || v_count);
    DBMS_OUTPUT.PUT_LINE('Total area    : ' || v_total_area || ' m2');
    DBMS_OUTPUT.PUT_LINE('Total value   : RWF ' ||
        TO_CHAR(v_total_value, 'FM999,999,999'));
END;
/

-- ============================================================
-- CURSOR 3: Implicit cursor FOR loop — recent transfers
-- A FOR loop is simpler when we do not need %ISOPEN or manual
-- OPEN/FETCH/CLOSE. Oracle manages the cursor lifecycle.
-- ============================================================
DECLARE
    v_count NUMBER := 0;
BEGIN
    DBMS_OUTPUT.PUT_LINE('================================================');
    DBMS_OUTPUT.PUT_LINE('  RECENT TRANSFER HISTORY (last 10)');
    DBMS_OUTPUT.PUT_LINE('================================================');

    FOR rec IN (
        SELECT
            t.transfer_id,
            t.parcel_id,
            o_from.full_name    AS from_owner,
            o_to.full_name      AS to_owner,
            t.transfer_date,
            t.transfer_reason
        FROM transfer t
        JOIN owner o_from ON t.from_owner_id = o_from.owner_id
        JOIN owner o_to   ON t.to_owner_id   = o_to.owner_id
        ORDER BY t.transfer_date DESC
        FETCH FIRST 10 ROWS ONLY
    ) LOOP
        v_count := v_count + 1;
        DBMS_OUTPUT.PUT_LINE(
            rec.transfer_id || ' | ' ||
            rec.parcel_id   || ' | ' ||
            rec.from_owner  || ' -> ' || rec.to_owner  || ' | ' ||
            TO_CHAR(rec.transfer_date,'DD-MON-YYYY') || ' | ' ||
            rec.transfer_reason);
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('Total transfers shown: ' || v_count);
END;
/

-- ============================================================
-- BULK COLLECT — read all OPEN dispute parcel IDs into a
-- collection in one round-trip instead of row by row.
-- Why bulk: if there are hundreds of open disputes, fetching
-- one row at a time causes one context switch per row between
-- the SQL engine and the PL/SQL engine. BULK COLLECT does it
-- in a single call, which is significantly faster.
-- ============================================================
DECLARE
    TYPE t_parcel_id_list IS TABLE OF dispute.parcel_id%TYPE;
    TYPE t_dispute_id_list IS TABLE OF dispute.dispute_id%TYPE;

    v_parcel_ids    t_parcel_id_list;
    v_dispute_ids   t_dispute_id_list;
    v_count         NUMBER;
BEGIN
    -- Collect all open dispute data in one SQL call
    SELECT parcel_id, dispute_id
    BULK COLLECT INTO v_parcel_ids, v_dispute_ids
    FROM dispute
    WHERE dispute_status = 'OPEN'
    ORDER BY raised_date DESC;

    v_count := v_parcel_ids.COUNT;
    DBMS_OUTPUT.PUT_LINE('BULK COLLECT loaded ' || v_count || ' open dispute(s).');

    -- Print what was collected
    FOR i IN 1 .. v_count LOOP
        DBMS_OUTPUT.PUT_LINE('  ' || i || ': ' ||
            v_dispute_ids(i) || ' -> Parcel ' || v_parcel_ids(i));
    END LOOP;
END;
/

-- ============================================================
-- FORALL — batch-insert audit log entries for all parcels
-- that have no valuation on record (they need an assessment).
-- Why FORALL: inserting N rows with a single FORALL statement
-- issues one SQL call regardless of how many rows there are.
-- A regular FOR loop would issue N separate INSERT calls.
-- ============================================================
DECLARE
    TYPE t_parcel_tab IS TABLE OF parcel.parcel_id%TYPE;
    v_unvalued_parcels  t_parcel_tab;
BEGIN
    -- Collect parcels that have no valuation at all
    SELECT parcel_id
    BULK COLLECT INTO v_unvalued_parcels
    FROM parcel p
    WHERE NOT EXISTS (
        SELECT 1 FROM valuation v WHERE v.parcel_id = p.parcel_id
    );

    DBMS_OUTPUT.PUT_LINE('Parcels with no valuation: ' ||
        v_unvalued_parcels.COUNT);

    IF v_unvalued_parcels.COUNT > 0 THEN
        -- Insert a flag entry into audit_log for each unvalued parcel
        -- using FORALL — one SQL call for all rows
        FORALL i IN 1 .. v_unvalued_parcels.COUNT
            INSERT INTO audit_log
                (table_name, operation, changed_by, change_date,
                 record_id, old_value, new_value)
            VALUES
                ('PARCEL', 'INSERT', USER, SYSDATE,
                 v_unvalued_parcels(i),
                 NULL,
                 'Flagged: no valuation recorded');

        COMMIT;
        DBMS_OUTPUT.PUT_LINE('Audit flags written for ' ||
            v_unvalued_parcels.COUNT || ' unvalued parcel(s).');
    END IF;
END;
/
