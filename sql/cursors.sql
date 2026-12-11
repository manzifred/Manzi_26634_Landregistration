-- =============================================================================
-- Script   : cursors.sql
-- Project  : Land Registration System
-- Student  : Manzi Fred
-- ID       : 26634
-- Group    : A
-- Purpose  : Cursors for iterating over disputed parcels and generating reports
-- Run as   : fred_admin connected to man_26634_fred_landregistration_db
-- =============================================================================

SET SERVEROUTPUT ON;

-- =============================================================================
-- CURSOR 1: Explicit cursor — disputed parcels report
-- Loops through all OPEN disputes and prints a summary for land officers
-- =============================================================================
DECLARE
    CURSOR c_disputes IS
        SELECT
            d.dispute_id,
            d.parcel_id,
            p.land_type,
            p.size_m2,
            o.full_name     AS owner_name,
            l.district,
            l.sector,
            d.description,
            d.raised_date,
            d.dispute_status
        FROM dispute d
        JOIN parcel p   ON d.parcel_id          = p.parcel_id
        JOIN owner o    ON p.owner_id            = o.owner_id
        JOIN location l ON p.location_id         = l.location_id
        WHERE d.dispute_status = 'OPEN'
        ORDER BY d.raised_date DESC;

    v_total         NUMBER := 0;
    v_rec           c_disputes%ROWTYPE;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=================================================');
    DBMS_OUTPUT.PUT_LINE('      OPEN DISPUTES REPORT — LAND REGISTRATION   ');
    DBMS_OUTPUT.PUT_LINE('=================================================');

    OPEN c_disputes;
    LOOP
        FETCH c_disputes INTO v_rec;
        EXIT WHEN c_disputes%NOTFOUND;

        v_total := v_total + 1;

        DBMS_OUTPUT.PUT_LINE('---');
        DBMS_OUTPUT.PUT_LINE('Dispute ID  : ' || v_rec.dispute_id);
        DBMS_OUTPUT.PUT_LINE('Parcel      : ' || v_rec.parcel_id ||
                             ' (' || v_rec.land_type || ', ' ||
                             v_rec.size_m2 || ' m2)');
        DBMS_OUTPUT.PUT_LINE('Location    : ' || v_rec.district ||
                             ' / ' || v_rec.sector);
        DBMS_OUTPUT.PUT_LINE('Owner       : ' || v_rec.owner_name);
        DBMS_OUTPUT.PUT_LINE('Description : ' || v_rec.description);
        DBMS_OUTPUT.PUT_LINE('Raised      : ' ||
                             TO_CHAR(v_rec.raised_date, 'DD-MON-YYYY'));
        DBMS_OUTPUT.PUT_LINE('Status      : ' || v_rec.dispute_status);
    END LOOP;
    CLOSE c_disputes;

    DBMS_OUTPUT.PUT_LINE('=================================================');
    DBMS_OUTPUT.PUT_LINE('Total open disputes found: ' || v_total);
    DBMS_OUTPUT.PUT_LINE('=================================================');
END;
/

-- =============================================================================
-- CURSOR 2: Parameterised cursor — parcels by district
-- Loops through all parcels in a given district with their valuations
-- =============================================================================
DECLARE
    CURSOR c_district_parcels (p_district IN VARCHAR2) IS
        SELECT
            p.parcel_id,
            o.full_name     AS owner_name,
            l.sector,
            p.land_type,
            p.size_m2,
            v.val_amount,
            r.reg_status
        FROM parcel p
        JOIN owner o        ON p.owner_id    = o.owner_id
        JOIN location l     ON p.location_id = l.location_id
        JOIN registration r ON p.parcel_id   = r.parcel_id
        LEFT JOIN valuation v ON p.parcel_id = v.parcel_id
            AND v.val_date = (
                SELECT MAX(val_date)
                FROM valuation v2
                WHERE v2.parcel_id = p.parcel_id
            )
        WHERE l.district = p_district
        ORDER BY p.parcel_id;

    v_total_area    NUMBER := 0;
    v_total_value   NUMBER := 0;
    v_count         NUMBER := 0;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=================================================');
    DBMS_OUTPUT.PUT_LINE('  PARCELS IN DISTRICT: Gasabo');
    DBMS_OUTPUT.PUT_LINE('=================================================');

    FOR rec IN c_district_parcels('Gasabo') LOOP
        v_count     := v_count + 1;
        v_total_area  := v_total_area + NVL(rec.size_m2, 0);
        v_total_value := v_total_value + NVL(rec.val_amount, 0);

        DBMS_OUTPUT.PUT_LINE(
            rec.parcel_id || ' | ' ||
            RPAD(rec.land_type, 15) || ' | ' ||
            rec.size_m2 || ' m2 | ' ||
            'RWF ' || TO_CHAR(NVL(rec.val_amount,0), 'FM999,999,999'));
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('---');
    DBMS_OUTPUT.PUT_LINE('Total parcels : ' || v_count);
    DBMS_OUTPUT.PUT_LINE('Total area    : ' || v_total_area || ' m2');
    DBMS_OUTPUT.PUT_LINE('Total value   : RWF ' ||
        TO_CHAR(v_total_value, 'FM999,999,999'));
END;
/

-- =============================================================================
-- CURSOR 3: Cursor FOR loop — transfer history summary
-- =============================================================================
DECLARE
    v_count NUMBER := 0;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=================================================');
    DBMS_OUTPUT.PUT_LINE('        RECENT TRANSFER HISTORY                  ');
    DBMS_OUTPUT.PUT_LINE('=================================================');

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
            rec.parcel_id || ' | ' ||
            rec.from_owner || ' -> ' ||
            rec.to_owner || ' | ' ||
            TO_CHAR(rec.transfer_date,'DD-MON-YYYY') || ' | ' ||
            rec.transfer_reason);
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('Total transfers shown: ' || v_count);
END;
/

-- =============================================================================
-- END OF SCRIPT
-- =============================================================================
