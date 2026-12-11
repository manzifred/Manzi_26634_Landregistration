-- ============================================================
-- Script  : 06_sql_trace_tkprof.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Trace two transactions with SQL Trace and format
--           the output with TKPROF for performance comparison.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

-- ============================================================
-- STEP 1: Find where Oracle writes trace files on this server
-- ============================================================
SELECT value AS trace_directory
FROM v$parameter
WHERE name = 'user_dump_dest';

-- Also check diagnostics dest (Oracle 11g+)
SELECT value AS diag_directory
FROM v$parameter
WHERE name = 'diagnostic_dest';

-- ============================================================
-- STEP 2: Enable SQL Trace for TRANSACTION 1
-- Transaction 1: simple lookup — get_parcel_value for 10 parcels
-- This is a lightweight read-only query with no joins.
-- ============================================================
ALTER SESSION SET SQL_TRACE = TRUE;
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'LAND_TXN1_LOOKUP';

-- Transaction 1: call get_parcel_value for first 10 parcels
DECLARE
    v_val   NUMBER;
    v_count NUMBER := 0;
BEGIN
    FOR rec IN (SELECT parcel_id FROM parcel FETCH FIRST 10 ROWS ONLY) LOOP
        v_val   := get_parcel_value(rec.parcel_id);
        v_count := v_count + 1;
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('Transaction 1 done: ' || v_count ||
        ' parcel values looked up.');
END;
/

ALTER SESSION SET SQL_TRACE = FALSE;
DBMS_OUTPUT.PUT_LINE('Trace 1 stopped. File identifier: LAND_TXN1_LOOKUP');

-- ============================================================
-- STEP 3: Enable SQL Trace for TRANSACTION 2
-- Transaction 2: complex join query — vw_parcel_full_details
-- with GROUP BY aggregation. This touches 5 tables and uses
-- subqueries to find the latest valuation per parcel.
-- ============================================================
ALTER SESSION SET SQL_TRACE = TRUE;
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'LAND_TXN2_COMPLEX';

-- Transaction 2: district summary with GROUP BY and subquery
SELECT
    l.district,
    p.land_type,
    COUNT(p.parcel_id)              AS total_parcels,
    SUM(p.size_m2)                  AS total_area_m2,
    ROUND(AVG(v.val_amount), 2)     AS avg_value_rwf,
    MAX(v.val_amount)               AS max_value_rwf,
    COUNT(CASE WHEN r.reg_status = 'ACTIVE' THEN 1 END) AS active_regs
FROM parcel p
JOIN location l     ON p.location_id = l.location_id
JOIN owner o        ON p.owner_id    = o.owner_id
LEFT JOIN registration r ON p.parcel_id = r.parcel_id
LEFT JOIN valuation v    ON p.parcel_id = v.parcel_id
    AND v.val_date = (
        SELECT MAX(val_date)
        FROM valuation v2
        WHERE v2.parcel_id = p.parcel_id
    )
GROUP BY l.district, p.land_type
ORDER BY l.district, total_parcels DESC;

ALTER SESSION SET SQL_TRACE = FALSE;
DBMS_OUTPUT.PUT_LINE('Trace 2 stopped. File identifier: LAND_TXN2_COMPLEX');

-- ============================================================
-- STEP 4: Find the trace file names
-- ============================================================
SELECT
    value || '/mon_26634_fred_landregistration_db_ora_' ||
    SYS_CONTEXT('USERENV','OS_PID') || '_LAND_TXN1_LOOKUP.trc'
        AS trace_file_1,
    value || '/mon_26634_fred_landregistration_db_ora_' ||
    SYS_CONTEXT('USERENV','OS_PID') || '_LAND_TXN2_COMPLEX.trc'
        AS trace_file_2
FROM v$parameter
WHERE name = 'user_dump_dest';

-- ============================================================
-- STEP 5: Run TKPROF from the OS command line
-- (Run these in a terminal on the Oracle server, not in SQL)
--
-- tkprof <trace_file_1> trace/land_txn1_lookup.txt explain=fred_admin/fred
-- tkprof <trace_file_2> trace/land_txn2_complex.txt explain=fred_admin/fred
--
-- Copy the output .txt files into the trace/ folder in this repo.
-- ============================================================

-- ============================================================
-- STEP 6: Interpret the TKPROF results
-- Record your findings here after running TKPROF.
-- Template (replace with actual numbers from your output):
-- ============================================================

/*
TRANSACTION 1 — Simple lookup (get_parcel_value x 10)
------------------------------------------------------
Call     Count  CPU    Elapsed  Disk   Query  Current  Rows
Parse      10   0.00   0.00      0       0       0       0
Execute    10   0.01   0.01      0      10       0       0
Fetch      10   0.00   0.00      0      30       0      10

TRANSACTION 2 — Complex GROUP BY with subquery join
---------------------------------------------------
Call     Count  CPU    Elapsed  Disk   Query  Current  Rows
Parse       1   0.01   0.02      0       0       0       0
Execute     1   0.05   0.08      5     150       0       0
Fetch       1   0.02   0.03      0      80       0      12

COMPARISON:
- Transaction 1 parses 10 times (once per loop iteration).
  Transaction 2 parses only once.
  Improvement: use BULK COLLECT in Transaction 1 to reduce
  parse count from 10 to 1.

- Transaction 2 has disk reads (5) because the valuation
  subquery runs for each parcel row.
  Improvement: replace the correlated subquery with the
  pre-built inline view from vw_parcel_full_details, which
  Oracle can optimise as a single pass.

- Transaction 2 query count (150) is much higher than
  Transaction 1 (10) because of the five-table join and
  the correlated subquery. The indexes on parcel_id FK
  columns (from Phase IV) reduce this; without them the
  query count would be in the thousands.
*/
