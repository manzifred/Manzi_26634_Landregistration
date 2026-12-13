# Land Registration System

**Student:** Manzi Fred
**Student ID:** 26634
**Group:** A
**Course:** INSY 8311 — Database Development with PL/SQL
**Instructor:** Eric Maniraguha
**PDB Name:** man_26634_fred_landregistration_db
**GitHub:** https://github.com/manzifred/Manzi_26634_Landregistration

---

## Problem Statement

Land registration in Rwanda still depends heavily on paper records and disconnected digital tools. The result is duplicate registrations, fraudulent ownership transfers, unresolved boundary disputes, and processing delays that affect thousands of citizens. There is no single system where a land officer can register a parcel, track its ownership history, flag a dispute, and generate a report — all with business rules enforced at the database level.

---

## Objectives

**Main objective:** Design and implement a relational Oracle database with PL/SQL automation that manages land parcels, ownership, transfers, valuations and disputes for Rwanda.

**Specific objectives:**
1. Store land parcel records with location, size, type and valuation history.
2. Automate registration and ownership transfer using stored procedures.
3. Prevent illegal registrations and transfers through database triggers.
4. Record every data change in a tamper-evident audit log.
5. Block all DML operations on weekdays and public holidays.
6. Provide an interactive Oracle APEX interface for land officers.

---

## Data Source

| Item | Detail |
|------|--------|
| Dataset | Rwanda Land Registration Records (anonymised, based on RNRA structure) |
| Format | CSV |
| Size | 500 records, 20 columns |
| Licence | Educational use |
| File | `data/raw/land_records.csv` |
| Quality report | [data/dataset_card.md](data/dataset_card.md) |

---

## Business Process

**Tool used:** draw.io
**Published diagram:** https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&viewer-ui=modern&highlight=0000ff&edit=_blank&layers=1&nav=1&title=Land_Registration_Transfer_Process.drawio&dark=auto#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

**Diagram files:** `docs/business_process/`

---

## Database Design

**ERD:** `docs/design/erd.png`
**Data dictionary:** [docs/design/data_dictionary.md](docs/design/data_dictionary.md)
**Normalization:** [docs/design/normalization.md](docs/design/normalization.md)

The database has 8 tables in 3NF:

| Table | Description |
|-------|-------------|
| OWNER | Land owners |
| LOCATION | Administrative addresses — district, sector, cell |
| PARCEL | Land parcels with size, type and current owner |
| REGISTRATION | Official registration events |
| TRANSFER | Ownership transfer history |
| VALUATION | Parcel valuations over time |
| DISPUTE | Disputes raised against parcels |
| AUDIT_LOG | Append-only log of all data changes |

---

## How to Run

Connect to Oracle as SYSDBA, then run scripts in this order:

**Phase 3 — Create the PDB:**
```
database/setup/01_create_pdb.sql
database/setup/02_create_user.sql
database/setup/03_tablespaces.sql
database/setup/04_archive_log.sql
database/setup/05_verify.sql
```

**Phase 4 — Create tables and load data:**
```
database/ddl/01_create_tables.sql
database/ddl/02_constraints.sql
database/ddl/03_indexes.sql
database/ddl/04_views.sql
database/dml/05_staging_load.sql   -- then import land_records.csv
database/dml/06_clean.sql
database/dml/07_load_tables.sql
database/tests/08_constraint_tests.sql
database/tests/09_cascade_tests.sql
database/tests/10_validation.sql
```

**Phase 5 — PL/SQL objects (connect as fred_admin):**
```
plsql/procedures/01_register_parcel.sql
plsql/procedures/02_transfer_ownership.sql
plsql/procedures/03_add_valuation.sql
plsql/procedures/04_raise_dispute.sql
plsql/procedures/05_resolve_dispute.sql
plsql/functions/01_get_parcel_value.sql
plsql/functions/02_owner_parcel_count.sql
plsql/functions/03_has_open_dispute.sql
plsql/packages/01_land_pkg.sql
plsql/cursors/01_cursors_and_bulk.sql
plsql/analytics/01_window_functions.sql
```

**Phase 6 — Triggers and security:**
```
plsql/phase6/01_holidays_and_audit_tables.sql
plsql/phase6/02_is_restricted_day.sql
plsql/phase6/03_compound_trigger.sql
plsql/phase6/04_security_and_injection.sql
plsql/phase6/05_tests.sql
```

---

## PL/SQL, Triggers and Security

**Procedures:**
- `register_parcel` — validates and registers a new parcel, creates the first ACTIVE registration
- `transfer_ownership` — transfers a parcel between owners; blocked if an open dispute exists
- `add_valuation` — records a new valuation for a parcel
- `raise_dispute` — opens a dispute against a parcel
- `resolve_dispute` — closes a dispute and sets resolved date

**Functions:**
- `get_parcel_value` — returns the most recent valuation for a parcel
- `owner_parcel_count` — returns how many parcels an owner holds
- `has_open_dispute` — returns YES or NO for a parcel's dispute status

**Package:** `land_pkg` — groups all procedures and functions in one deployable unit

**Triggers:**
- `trg_restrict_parcel` — blocks INSERT, UPDATE, DELETE on PARCEL on weekdays and public holidays
- `trg_restrict_registration` — same rule for REGISTRATION
- `trg_restrict_transfer` — same rule for TRANSFER; every blocked attempt logged to ACCESS_AUDIT_LOG
- `trg_restrict_valuation` — same rule for VALUATION
- `trg_restrict_dispute` — same rule for DISPUTE

**Audit log:** Every denied DML attempt is recorded in `access_audit_log` with the user, timestamp, table, operation and reason. This log cannot be altered or deleted through normal DML.

**Security:**
- `land_read_role` — SELECT only on all tables; assigned to `land_viewer`
- `land_write_role` — SELECT + INSERT + UPDATE on operational tables; assigned to `land_officer`
- `search_parcel_safe` — uses bind variables to prevent SQL injection
- Passwords are never stored in scripts; connection strings use placeholders

---

## Innovation

**Tool:** Oracle APEX (Application Express)
**What it does:** Provides land officers with a web interface connected directly to the Oracle PDB. Officers can register parcels, process transfers and view a live dashboard of registrations by district, land type and status. All business logic stays in PL/SQL — APEX handles display and input only.

**Documentation:** [innovation/README.md](innovation/README.md)

---

## Data Pipeline

The diagram is in `docs/pipeline/data_pipeline.png`.

| Stage | What happened |
|-------|--------------|
| Source | 500-record CSV based on RNRA land registration structure |
| Quality check | 10 issues found — duplicates, blank transfers, text dates, comma amounts |
| Normalization | UNF → 1NF → 2NF → 3NF — 8 tables produced |
| PDB | `man_26634_fred_landregistration_db` created with 3 tablespaces |
| Loading | Staged through `stg_land_records`, cleaned, then loaded parent-first |
| PL/SQL | 5 procedures, 3 functions, 1 package, 3 cursors, window functions |
| Triggers | 5 compound triggers enforce weekday/holiday restriction |
| Innovation | Oracle APEX dashboard reads live from production tables |

**Challenges:**
- Oracle does not allow SYSDATE in CHECK constraints — replaced with static date literals
- Outer join with subquery (ORA-01799) in views — resolved using inline views
- Column size VARCHAR2(10) was too short for timestamp-based IDs — extended to VARCHAR2(20)
- Smart quotes from chat tools caused ORA-00911 — always typed SQL directly in SQL Developer

**Future work:**
- Connect to Rwanda national ID API for real owner verification
- Add mobile APEX interface for field officers
- Schedule monthly valuation alerts using DBMS_SCHEDULER
- Add spatial indexing for parcel coordinates

---

## References

Deininger, K., & Feder, G. (2009). Land registration, governance, and development. *World Bank Research Observer*, 24(2), 233–266. https://doi.org/10.1093/wbro/lkp007

Enemark, S., Bell, K. C., Lemmen, C., & McLaren, R. (2014). *Fit-for-purpose land administration*. FIG/World Bank. https://www.fig.net/resources/publications/figpub/pub60/Figpub60.pdf

Kaggle. (2024). *Land records dataset*. https://www.kaggle.com

Oracle Corporation. (2024). *Oracle Database PL/SQL language reference 19c*. https://docs.oracle.com/en/database/oracle/oracle-database/19/lnpls/

Rwanda Natural Resources Authority. (2023). *Annual report on land registration*. https://www.rnra.rw

World Bank. (2022). *Land governance in Sub-Saharan Africa: Lessons from Rwanda*. https://www.worldbank.org
