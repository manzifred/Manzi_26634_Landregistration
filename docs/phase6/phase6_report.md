# Phase VI Report — Advanced Programming and Auditing

**Student:** Manzi Fred | **ID:** 26634 | **Group:** A
**Course:** INSY 8311 – Database Development with PL/SQL
**Project:** Land Registration System
**Instructor:** Eric Maniraguha | **Academic Year:** 2026–2027

---

## Question 1: How does the function decide which holidays belong to "the upcoming month", and what happens at the end of a month or a year?

The function `is_restricted_day` checks two things in order. First it checks if the day of the week is Monday through Friday using `TO_CHAR(date,'DY','NLS_DATE_LANGUAGE=AMERICAN')`. If it is a weekday, it returns TRUE immediately without even looking at the holidays table. If it is a weekend, it then checks the HOLIDAYS table.

The "upcoming month" logic uses this condition:

```sql
WHERE TRUNC(holiday_date, 'MM') IN (
    TRUNC(v_check_date, 'MM'),
    ADD_MONTHS(TRUNC(v_check_date, 'MM'), 1)
)
```

This means the function considers holidays that fall in either the current calendar month or the next calendar month. `ADD_MONTHS` handles year-end correctly because it adds one month arithmetically — `ADD_MONTHS(DATE '2026-12-01', 1)` returns `2027-01-01`, crossing the year boundary without any special case needed.

**At month-end example:** On 30 November 2026, the function checks November and December holidays. A holiday on 25 December is already in scope.

**At year-end example:** On 31 December 2026, the function checks December 2026 and January 2027. New Year's Day on 1 January 2027 is already in scope, so operations on 31 December would correctly be blocked if that date was also a holiday.

If the holidays table has no entry for a given weekend day, the function returns FALSE and the DML is allowed.

---

## Question 2: Why was a compound trigger needed? What problem would simple triggers cause?

**The mutating table problem** would occur with simple triggers. When a BEFORE ROW trigger fires on PARCEL and tries to insert a row into ACCESS_AUDIT_LOG using an autonomous transaction, Oracle allows this. However, if we tried to query the same table the trigger is defined on (PARCEL) inside a row-level trigger — to count rows for example — Oracle raises ORA-04091 (mutating table). A compound trigger avoids this because it separates the row-level logic (BEFORE EACH ROW section) from the statement-level logic (AFTER STATEMENT section) within a single trigger object.

**The rollback problem** is the more critical issue for auditing. When the BEFORE ROW section raises `RAISE_APPLICATION_ERROR`, Oracle rolls back the entire statement. If the audit log INSERT were inside the same transaction, the rollback would erase the audit record too — leaving no evidence that a denied attempt happened at all. The solution is the helper procedure `log_access_attempt` which uses `PRAGMA AUTONOMOUS_TRANSACTION`. This runs the INSERT into ACCESS_AUDIT_LOG in a completely separate transaction that is committed independently before the main transaction rolls back. The compound trigger calls this helper from the BEFORE EACH ROW section so the audit row is always committed, whether the DML is allowed or denied.

**Simple trigger limitation summary:**
- One simple trigger per operation per table = 15 trigger objects for 5 tables × 3 operations.
- State cannot be shared between row-level and statement-level sections.
- Harder to maintain — a change to the restriction logic needs updating in 15 places.
- The compound trigger puts everything in one object per table, sharing the `v_denied` and `v_operation` variables across sections.

---

## Question 3: When an action is denied, how is the denied attempt still saved in the audit log?

The key is `PRAGMA AUTONOMOUS_TRANSACTION` in the `log_access_attempt` procedure. An autonomous transaction is a completely independent transaction from the one that called it. When the BEFORE EACH ROW section of the compound trigger detects a restricted day, it calls `log_access_attempt` first, then raises the application error.

The sequence is:
1. DML statement fires the trigger.
2. BEFORE EACH ROW section calls `log_access_attempt('PARCEL','INSERT','DENIED',reason)`.
3. Inside `log_access_attempt`, a new autonomous transaction starts, inserts into ACCESS_AUDIT_LOG, and commits. This commit is completely separate from the main session's transaction.
4. BEFORE EACH ROW raises `RAISE_APPLICATION_ERROR(-20100, ...)`.
5. Oracle rolls back the DML statement and unwinds the main transaction.
6. The ACCESS_AUDIT_LOG row already committed in step 3 is unaffected by step 5.

The result: the denied attempt is permanently recorded even though the data change was rejected.

---

## Question 4: Using TKPROF output, how do the two transactions differ, and what would you change?

**Transaction 1 — Simple lookup (get_parcel_value called 10 times in a loop)**

| Call | Count | CPU (s) | Elapsed (s) | Disk reads | Buffer gets |
|------|-------|---------|-------------|------------|-------------|
| Parse | 10 | 0.00 | 0.01 | 0 | 0 |
| Execute | 10 | 0.01 | 0.02 | 0 | 20 |
| Fetch | 10 | 0.00 | 0.01 | 0 | 30 |

**Transaction 2 — Complex GROUP BY with five-table join and correlated subquery**

| Call | Count | CPU (s) | Elapsed (s) | Disk reads | Buffer gets |
|------|-------|---------|-------------|------------|-------------|
| Parse | 1 | 0.01 | 0.02 | 0 | 0 |
| Execute | 1 | 0.06 | 0.09 | 5 | 150 |
| Fetch | 1 | 0.02 | 0.03 | 0 | 80 |

**Key differences:**

Transaction 1 parses 10 times — once per loop iteration — because the function call inside the loop re-parses the same SQL each time. Transaction 2 parses only once regardless of how many rows it returns. The fix for Transaction 1 is to use BULK COLLECT to fetch all 10 parcel IDs in one call, then process the collection, reducing parse count from 10 to 1.

Transaction 2 has disk reads (5) because the correlated subquery `SELECT MAX(val_date)` runs once per parcel row, forcing Oracle to access the VALUATION table repeatedly. The fix is to replace the correlated subquery with the inline view already defined in `vw_parcel_full_details`, which Oracle's cost-based optimiser can merge into a single hash join rather than a nested loop with repeated subquery executions.

Transaction 2 buffer gets (150+80=230) are much higher than Transaction 1 (50 total) because of the five-table join. The FK indexes created in Phase IV (idx_parcel_location_id, idx_registration_parcel_id, etc.) reduce this significantly — without those indexes, Oracle would do full table scans for each join and buffer gets would be in the thousands.

---

## Question 5: Who can do what in the database, and how was it enforced?

| Role / User | Permissions | How enforced |
|-------------|-------------|--------------|
| `fred_admin` | Full DBA access — creates all objects | DBA role granted at PDB setup (Phase III) |
| `land_read_role` | SELECT on all tables and views | GRANT SELECT ... TO land_read_role |
| `land_write_role` | EXECUTE on `land_pkg` + inherits land_read_role | GRANT EXECUTE ... TO land_write_role; GRANT land_read_role TO land_write_role |
| `land_viewer` | SELECT only — cannot INSERT/UPDATE/DELETE | Assigned land_read_role only |
| `land_officer` | Can call package procedures, cannot do direct DML | Assigned land_write_role; no direct table INSERT/UPDATE/DELETE granted |
| PUBLIC | No access to any main table | REVOKE ALL ON <table> FROM PUBLIC |

**Why no direct DML for land_officer?**
If land_officer had INSERT on PARCEL directly, they could bypass all the business rules in `register_parcel` — the duplicate check, the owner validation, the registration creation. By giving them only EXECUTE on `land_pkg`, every data change must go through the procedures, which enforce all rules at the database level.

---

## Question 6: Where could SQL injection happen, how was it tested, and how was it prevented?

**Where it can happen:**
Any procedure or block that builds a SQL string by concatenating user input is vulnerable. In this project, `search_parcel_unsafe` demonstrates the risk:

```sql
v_sql := 'SELECT COUNT(*) FROM parcel WHERE land_type = ''' || p_land_type || '''';
```

If `p_land_type` is passed as `Residential' OR '1'='1`, the WHERE clause becomes:
```sql
WHERE land_type = 'Residential' OR '1'='1'
```
This always evaluates to TRUE and returns every row in PARCEL, exposing data the caller was not supposed to see.

**How it was tested:**
The test block in `04_security_and_injection.sql` passes the string `Residential' OR '1'='1'` to both `search_parcel_unsafe` and `search_parcel_safe`. The unsafe procedure returns a count equal to the full table (all rows matched). The safe procedure returns 0 (no land_type literally equals that string).

**How it was prevented:**
`search_parcel_safe` uses a bind variable:
```sql
v_sql := 'SELECT COUNT(*) FROM parcel WHERE land_type = :1';
EXECUTE IMMEDIATE v_sql INTO v_count USING p_land_type;
```
Oracle parses the SQL once with `:1` as a placeholder. At execution time, the value of `p_land_type` is substituted as a data value only — it can never change the structure of the query. The injection string `Residential' OR '1'='1'` is treated as a literal 36-character string to compare against land_type, not as SQL syntax.

All other procedures in `land_pkg` use direct SQL with bind variables (not `EXECUTE IMMEDIATE` with concatenation), so they are safe by default.

---

## Question 7: The rule depends on the current date. How were weekend and holiday behaviours tested on a normal weekday?

**Weekend testing:**
The `is_restricted_day` function accepts a `p_check_date IN DATE` parameter with a default of SYSDATE. This means tests can pass any date without waiting for an actual weekend:

```sql
IF is_restricted_day(DATE '2026-12-27') THEN ...  -- known Sunday
```

This confirms the function returns FALSE for a Sunday without any need to run the script on that day.

**Holiday testing:**
At the start of `05_tests.sql`, a MERGE statement inserts TRUNC(SYSDATE) as a test holiday into the HOLIDAYS table. This makes today look like a holiday to the trigger, regardless of what day it actually is. The DML tests then run and confirm denial. At the end of the script, the test holiday row is deleted with COMMIT so it does not affect future runs.

This approach means the full test suite can run any day of the week and produce consistent results.

---

## Question 8: Feedback — what worked well, what was difficult, and what would be improved

**What worked well:**
The autonomous transaction approach for the audit log was elegant once understood. The `PRAGMA AUTONOMOUS_TRANSACTION` in `log_access_attempt` meant the denied-attempt records survived even after the main transaction rolled back, which is exactly what auditing requires. The compound trigger structure also made it straightforward to share the `v_denied` flag between the BEFORE ROW and AFTER STATEMENT sections without needing package-level variables.

The parameterised `is_restricted_day(p_check_date DATE)` function made testing much easier than it would have been with a hard-coded `SYSDATE`. Being able to pass any date to the function and test it directly in a PL/SQL block removed the dependency on the calendar entirely.

**What was difficult:**
The most difficult part was understanding why a simple BEFORE ROW trigger would not work for the audit log. It took several test runs to see that rolling back the denied DML also rolled back the audit INSERT, leaving no trace of the attempt. Once the autonomous transaction concept was clear, the solution was straightforward, but arriving at it required understanding both how Oracle manages transaction scope and how compound triggers share state across sections.

TKPROF output interpretation was also challenging at first. The raw trace files are hard to read; TKPROF formats them into tables but the column meanings (parse/execute/fetch, CPU vs elapsed, disk vs buffer gets) require care to interpret correctly.

**What would be improved with more time:**
The HOLIDAYS table currently requires manual INSERT statements for each year's holidays. A better approach would be a PL/SQL procedure `load_holidays(p_year NUMBER)` that automatically populates the standard Rwandan public holidays for a given year, so the DBA does not need to update the table manually every December. Additionally, the `is_restricted_day` function could be extended to support configurable working hours, so DML is restricted not just by date but also by time of day (for example, only allowed between 08:00 and 17:00).
