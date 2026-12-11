# Phase V — PL/SQL Development

**Student:** Manzi Fred | **ID:** 26634 | **Group:** A
**Course:** INSY 8311 – Database Development with PL/SQL
**Project:** Land Registration System

---

## Design Questions

### 1. Which business problem does each procedure and function solve, and why should that logic live in the database rather than in the application?

| Object | Business problem it solves |
|--------|---------------------------|
| `register_parcel` | A land officer submits a registration form. The procedure checks the owner and location exist, confirms no duplicate parcel ID exists, inserts both the PARCEL and REGISTRATION rows, and returns the generated registration ID. Without this, an application could insert a parcel without a registration, or the registration could be inserted first and fail the FK check. |
| `transfer_ownership` | An ownership change must do three things atomically: record the transfer, update the parcel's current owner, and update the active registration. If any step fails, all three must roll back. No application-side code can guarantee this atomicity the way a stored procedure can. |
| `add_valuation` | Valuation records must pass a positive-amount check before being stored. The IN OUT parameter lets a caller either supply their own val_id (for importing historical data) or receive a generated one. |
| `raise_dispute` | A dispute must reference a parcel that exists and have a non-empty description. These rules belong at the data layer so they cannot be bypassed by calling the INSERT directly. |
| `resolve_dispute` | Resolving an already-resolved dispute would corrupt the history. The procedure rejects that case with a clear message. |
| `get_parcel_value` | Reports and the APEX dashboard need the latest assessed value for a parcel. Putting this lookup in a function means every consumer uses identical logic — no two parts of the application can produce different "latest valuation" figures. |
| `owner_parcel_count` | Used in the APEX dashboard and in management reports. Centralising it in a function avoids repeating the same COUNT query in multiple places. |
| `has_open_dispute` | Called from `transfer_ownership` before allowing a transfer. Also callable in SQL queries to flag parcels in reports. Putting it in a function means the dispute-check logic exists in exactly one place. |

**Why in the database and not the application?**
Business rules at the application layer can be bypassed — a developer can call an INSERT directly, another team can connect a different front-end, or a batch script can skip the validation. Rules enforced at the database level cannot be bypassed regardless of how data enters the system.

---

### 2. How will the code keep working if the data type or size of a column changes later?

All variables that hold column values are declared using `%TYPE` anchoring where possible (e.g. `v_parcel_id parcel.parcel_id%TYPE`). This means if `parcel_id` changes from `VARCHAR2(10)` to `VARCHAR2(20)`, the variable automatically inherits the new type at next compile — no manual update needed in the procedure code.

Inside the package, the private helper `validate_parcel_id` uses `REGEXP_LIKE` and string operations rather than hard-coded length comparisons, so it adapts to format changes without rewriting the check logic.

---

### 3. Which values in the code might change in the future, and how are they avoided as hard-coded literals?

| Value | How it is handled |
|-------|------------------|
| Error numbers (-20001 to -20050) | Each range is documented in the README and the procedures. The numbers are not scattered — each module owns a defined range. |
| Registration ID format (`R` + timestamp) | The format is built in one place inside each procedure. If the format changes, one line changes. |
| `'ACTIVE'`, `'OPEN'`, `'RESOLVED'` | These match the CHECK constraints defined in the DDL. If the allowed values change, both the DDL CHECK and the procedure references need updating — which is a deliberate design constraint, not a hidden dependency. |
| Valuation minimum amount (> 0) | The CHECK constraint in the DDL owns this rule. The procedure mirrors it with `IF p_val_amount <= 0` so the error message is readable. |

---

### 4. Which Oracle errors can each subprogram raise, and how are they turned into messages a user can understand?

| Subprogram | Errors it can raise |
|------------|---------------------|
| `register_parcel` | -20001 (owner not found), -20002 (location not found), -20003 (duplicate parcel), -20004 (invalid size), -20005/-20006 (bad ID format via package) |
| `transfer_ownership` | -20011 (from_owner does not own parcel), -20012 (to_owner not found), -20013 (open dispute blocks transfer), -20014 (same owner) |
| `add_valuation` | -20010 (parcel not found), -20030 (non-positive amount) |
| `raise_dispute` | -20010 (parcel not found), -20001 (owner not found), -20041 (blank description) |
| `resolve_dispute` | NO_DATA_FOUND → -20040 (dispute ID not found), -20042 (already resolved) |
| `get_parcel_value` | -20020 (parcel not found); NO_DATA_FOUND returns 0 |
| `owner_parcel_count` | -20021 (owner not found) |

Every `RAISE_APPLICATION_ERROR` call includes a human-readable message naming the offending value. The `WHEN OTHERS` handlers in each procedure print the Oracle error text to DBMS_OUTPUT before re-raising, so the calling script sees both the custom message and the Oracle detail.

---

### 5. Where should each COMMIT happen: inside the procedure or in the calling program? Why?

**Standalone procedures** (`register_parcel`, `transfer_ownership`, `add_valuation`) commit at the end of their own body because each one performs a complete, self-contained unit of work. If the caller had to commit, it would be possible for a procedure to succeed but the caller to forget the COMMIT, leaving data in a half-inserted state.

**Package procedures** do not commit internally. They are designed to be called together — for example, `register_parcel` followed immediately by `add_valuation` in a single transaction. The caller commits after both succeed. ROLLBACK is in the `WHEN OTHERS` handler of each procedure so a failure inside any step rolls back only that procedure's work, and the caller decides whether to retry or abort the whole sequence.

**Triggers** never commit. A trigger fires inside the transaction that caused it and must not issue its own COMMIT or ROLLBACK, as that would affect the calling statement's transaction.

---

### 6. What does each window-function result tell you about the business, and what decision could someone make from it?

| Analysis | Business meaning | Decision it supports |
|----------|-----------------|---------------------|
| Rank by valuation within district | Shows which parcels are the most and least valuable in each district relative to their neighbours | Land officers prioritise high-value parcel reviews; identify under-valued parcels for re-assessment |
| Running total of registrations | Shows how registration activity has grown over time per district | Management can see which districts had surges in activity and whether growth is slowing, to guide staffing decisions |
| LAG/LEAD on valuations | Shows how much a parcel's value changed between assessments | Assessors flag parcels where value dropped unexpectedly, which may indicate data errors or land degradation |
| Owner rank by parcel count + NTILE | Shows land concentration — which owners hold the most parcels and what percentile they fall in | Compliance officers flag top-percentile owners for review under land ownership limit regulations |
| 3-row moving average by land type | Smooths out outlier valuations to show the recent trend for each land type category | Land policy makers use the moving average to set reference values for new valuation requests |

---

### 7. How can you prove that every object was created without errors?

After every `CREATE OR REPLACE` statement, the script runs:
```sql
SHOW ERRORS PROCEDURE <name>;
SHOW ERRORS FUNCTION <name>;
SHOW ERRORS TRIGGER <name>;
SHOW ERRORS PACKAGE <name>;
SHOW ERRORS PACKAGE BODY <name>;
```
If the output is `No errors`, the object compiled cleanly. At the end of the packages script:
```sql
SELECT object_name, object_type, status FROM user_objects
WHERE object_name = 'LAND_PKG';
```
Both the PACKAGE (spec) and PACKAGE BODY must show `VALID`. Screenshots of these results are in `plsql/tests/screenshots/`.

---

### 8. What naming convention is used, and why does it matter?

| Item | Convention | Example |
|------|-----------|---------|
| Procedures | `snake_case` verb_noun | `register_parcel`, `transfer_ownership` |
| Functions | `snake_case` noun or verb_noun | `get_parcel_value`, `has_open_dispute` |
| Package | `snake_case` with `_pkg` suffix | `land_pkg` |
| Cursors | `c_` prefix | `c_disputes`, `c_district_parcels` |
| Triggers | `trg_` prefix, table or action in name | `trg_block_double_reg`, `trg_audit_transfer` |
| IN parameters | `p_` prefix | `p_parcel_id`, `p_owner_id` |
| OUT / IN OUT parameters | `p_` prefix (same as IN — type shown in signature) | `p_reg_id OUT`, `p_val_id IN OUT` |
| Local variables | `v_` prefix | `v_count`, `v_transfer_id` |
| Exceptions | `ex_` prefix | `ex_parcel_not_found` |
| Collections (TYPE) | `t_` prefix | `t_parcel_id_list` |

**Why conventions matter:** When multiple developers (or the same developer months later) read the code, the prefix immediately tells them what kind of object a name refers to — a local variable (`v_`) is different from a parameter (`p_`) is different from a cursor (`c_`). This reduces mistakes like accidentally assigning a column value to a parameter instead of a local variable, which is a common silent bug in PL/SQL when names shadow each other.

---

## Run order

```
1. plsql/procedures/01_register_parcel.sql
2. plsql/procedures/02_transfer_ownership.sql
3. plsql/procedures/03_add_valuation.sql
4. plsql/procedures/04_raise_dispute.sql
5. plsql/procedures/05_resolve_dispute.sql
6. plsql/functions/01_get_parcel_value.sql
7. plsql/functions/02_owner_parcel_count.sql
8. plsql/functions/03_has_open_dispute.sql
9. plsql/packages/01_land_pkg.sql
10. plsql/cursors/01_cursors_and_bulk.sql
11. plsql/triggers/01_triggers.sql
12. plsql/analytics/01_window_functions.sql
13. plsql/tests/01_procedure_tests.sql
14. plsql/tests/02_transaction_tests.sql
```
