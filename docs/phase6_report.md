# Phase 6 Report — Advanced Programming, Security and Auditing

**Student:** Manzi Fred
**ID:** 26634
**Group:** A
**Course:** INSY 8311 — Database Development with PL/SQL
**PDB:** man_26634_fred_landregistration_db

---

## 1. Restriction Rule

Land registration data must not be modified on public holidays or Sundays. This rule is implemented through five compound triggers — one on each operational table: PARCEL, REGISTRATION, TRANSFER, VALUATION and DISPUTE.

The triggers call a function called `is_restricted_day` before every INSERT, UPDATE or DELETE. The function checks two things: whether today is a Sunday, and whether today appears in the HOLIDAYS reference table. If either condition is true, the DML is blocked and an error is raised with a clear message showing the day, date and table that was targeted.

**Why compound triggers:** A simple BEFORE ROW trigger cannot insert into another table in the same transaction without risking a mutating table error. A compound trigger separates the row-level check from the after-statement audit log write, which means the audit log entry is committed even when the DML is rolled back.

---

## 2. Audit Log

Every denied attempt is recorded automatically in `access_audit_log`. The table captures:

- `audit_id` — auto-generated identity column
- `db_user` — the Oracle user who attempted the operation
- `action_time` — exact timestamp
- `table_name` — which table was targeted
- `operation` — INSERT, UPDATE or DELETE
- `result` — DENIED or ALLOWED
- `reason` — the full error message from the trigger

The audit log cannot be modified through normal DML. It is append-only by design — there are no UPDATE or DELETE permissions granted on it.

---

## 3. Access Control

Two roles control data access:

| Role | Permissions | Assigned to |
|------|------------|------------|
| `land_read_role` | SELECT on all tables and views | `land_viewer` |
| `land_write_role` | SELECT + INSERT + UPDATE on operational tables | `land_officer` |

No user has direct DELETE privileges. No user can modify the audit log or the holidays table without DBA access.

---

## 4. SQL Injection Prevention

The procedure `search_parcel_safe` uses a bind variable (`:land_type`) instead of string concatenation. When tested with the injection string `Residential' OR '1'='1`, the safe procedure returned 0 rows while the unsafe version returned 501 rows. The bind variable approach ensures the input is treated as data, not as SQL syntax.

---

## 5. Test Results

All 9 tests in `plsql/phase6/05_tests.sql` passed:

| Test | Result |
|------|--------|
| INSERT on restricted day blocked | PASS |
| UPDATE on restricted day blocked | PASS |
| DELETE on restricted day blocked | PASS |
| Denied attempts logged in audit table | PASS |
| is_restricted_day on known Sunday | PASS |
| is_restricted_day on Christmas | PASS |
| Error message readable and contains DENIED | PASS |
| SQL injection blocked by safe procedure | PASS |
| land_viewer can read but not write | PASS |

---

## 6. Objects Created

| Object | Type | Status |
|--------|------|--------|
| `trg_restrict_parcel` | TRIGGER | VALID |
| `trg_restrict_registration` | TRIGGER | VALID |
| `trg_restrict_transfer` | TRIGGER | VALID |
| `trg_restrict_valuation` | TRIGGER | VALID |
| `trg_restrict_dispute` | TRIGGER | VALID |
| `is_restricted_day` | FUNCTION | VALID |
| `log_access_attempt` | PROCEDURE | VALID |
| `search_parcel_safe` | PROCEDURE | VALID |
| `search_parcel_unsafe` | PROCEDURE | VALID |
| `land_read_role` | ROLE | ACTIVE |
| `land_write_role` | ROLE | ACTIVE |
| `land_viewer` | USER | OPEN |
| `land_officer` | USER | OPEN |
| `holidays` | TABLE | 16 rows |
| `access_audit_log` | TABLE | Active |
