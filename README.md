# Land Registration System

**Student:** Manzi Fred  
**ID:** 26634  
**Group:** A  
**Course:** INSY 8311 - Database Development with PL/SQL  
**Instructor:** Eric Maniraguha  
**PDB:** man_26634_fred_landregistration_db  
**GitHub:** https://github.com/manzifred/Manzi_26634_Landregistration

---

## Problem Statement

Land registration in Rwanda still relies on paper records and disconnected digital tools. This causes duplicate registrations, fraudulent transfers, unresolved boundary disputes, and slow processing that affects thousands of citizens. There is no single system where a land officer can register a parcel, track ownership history, flag a dispute, and generate a report with business rules enforced at the database level.

---

## Objectives

**Main objective:** Design and implement a relational Oracle database with PL/SQL automation that manages land parcels, ownership, transfers, valuations and disputes for Rwanda.

**Specific objectives:**
1. Store land parcel records with location, size, type and valuation history.
2. Automate registration and ownership transfer using stored procedures.
3. Prevent illegal registrations and transfers through database triggers.
4. Record every data change in a tamper-evident audit log.
5. Block all DML operations on weekdays and public holidays.
6. Provide an interactive Oracle APEX dashboard for land officers.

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

**Tool:** draw.io  
**Published diagram:** [Open in draw.io viewer](https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&highlight=0000ff&edit=_blank&layers=1&nav=1&title=Land_Registration_Transfer_Process.drawio)  
**Local file:** `docs/business_process/business_process_diagram.pdf`

![Business Process Diagram](docs/business_process/business_process_diagram.pdf)

---

## Database Design

**Data dictionary:** [docs/design/data_dictionary.md](docs/design/data_dictionary.md)  
**Normalization steps:** [docs/design/normalization.md](docs/design/normalization.md)

![ERD](docs/design/erd.png)

![ERD](docs/design/erd.png)

The database has 8 tables in 3NF:

| Table | Description |
|-------|-------------|
| OWNER | Land owners |
| LOCATION | Administrative addresses (district, sector, cell) |
| PARCEL | Land parcels with size, type and current owner |
| REGISTRATION | Official registration events |
| TRANSFER | Ownership transfer history |
| VALUATION | Parcel valuations over time |
| DISPUTE | Disputes raised against parcels |
| AUDIT_LOG | Append-only log of all data changes |

---

## How to Run

Connect to Oracle as SYSDBA, then run scripts in this order:

**Phase 3 - Create the PDB:**
```
database/setup/01_create_pdb.sql
database/setup/02_create_user.sql
database/setup/03_tablespaces.sql
database/setup/04_archive_log.sql
database/setup/05_verify.sql
```

**Phase 4 - Create tables and load data (connect as fred_admin):**
```
database/ddl/01_create_tables.sql
database/ddl/02_constraints.sql
database/ddl/03_indexes.sql
database/ddl/04_views.sql
database/dml/05_staging_load.sql
database/dml/06_clean.sql
database/dml/07_load_tables.sql
tests/08_constraint_tests.sql
tests/09_cascade_tests.sql
tests/10_validation.sql
```

**Phase 5 - PL/SQL objects:**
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

**Phase 6 - Triggers and security:**
```
plsql/phase6/01_holidays_and_audit_tables.sql
plsql/phase6/02_is_restricted_day.sql
plsql/phase6/03_compound_trigger.sql
plsql/phase6/04_security_and_injection.sql
plsql/phase6/05_tests.sql
```

---

## PL/SQL Summary

**Procedures:**
- `register_parcel` - validates and registers a new parcel, creates the first ACTIVE registration
- `transfer_ownership` - transfers a parcel between owners; blocked if an open dispute exists
- `add_valuation` - records a new valuation for a parcel
- `raise_dispute` - opens a dispute against a parcel
- `resolve_dispute` - closes a dispute and sets the resolved date

**Functions:**
- `get_parcel_value` - returns the most recent valuation for a parcel
- `owner_parcel_count` - returns how many parcels an owner holds
- `has_open_dispute` - returns YES or NO for a parcel's dispute status

**Package:** `land_pkg` - groups all procedures and functions in one deployable unit

**Triggers:**
- `trg_restrict_parcel` - blocks INSERT, UPDATE, DELETE on PARCEL on weekdays and public holidays
- `trg_restrict_registration` - same rule for REGISTRATION
- `trg_restrict_transfer` - same rule for TRANSFER
- `trg_restrict_valuation` - same rule for VALUATION
- `trg_restrict_dispute` - same rule for DISPUTE

**Audit log:** Every denied DML attempt is recorded in `access_audit_log` with the user, timestamp, table, operation and reason.

**Security:**
- `land_read_role` - SELECT only; assigned to `land_viewer`
- `land_write_role` - SELECT + INSERT + UPDATE; assigned to `land_officer`
- `search_parcel_safe` - uses bind variables to prevent SQL injection

---

## Innovation

**Tool:** Oracle APEX + HTML dashboard  
**Location:** `innovation/dashboard/index.html`  
**Documentation:** [innovation/README.md](innovation/README.md)

The HTML dashboard connects to the Oracle PDB and allows land officers to view parcels, registrations, transfers, disputes and the audit log. The registration form calls the `register_parcel` procedure. All business rules remain in PL/SQL - the dashboard only displays and inputs data.

---

## Data Pipeline

The diagram is in `docs/pipeline/data_pipeline.png`.

![Data Pipeline](docs/pipeline/data_pipeline.png)

| Stage | What happened |
|-------|--------------|
| Source | 500-record CSV based on RNRA land registration structure |
| Quality check | 10 issues found - blank transfers, text dates, comma amounts |
| Normalization | UNF to 3NF - 8 tables produced |
| PDB | man_26634_fred_landregistration_db with 3 tablespaces |
| Loading | Staged through stg_land_records, cleaned, loaded parent-first |
| PL/SQL | 5 procedures, 3 functions, 1 package, 3 cursors, window functions |
| Triggers | 5 compound triggers enforce weekday/holiday restriction |
| Innovation | HTML dashboard reads live from production tables |

**Challenges:**
- Oracle does not allow SYSDATE in CHECK constraints - replaced with static date literals
- Outer join with subquery (ORA-01799) in views - resolved by using inline views
- VARCHAR2(10) was too short for timestamp-based IDs - extended to VARCHAR2(20)
- Smart quotes from copy-paste caused ORA-00911 - always typed SQL directly in SQL Developer

**Future work:**
- Connect to Rwanda national ID API for real owner verification
- Add DBMS_SCHEDULER for monthly valuation alert emails
- Mobile APEX interface for field surveyors
- Oracle Machine Learning for land value trend prediction by district

---

## References

Deininger, K., & Feder, G. (2009). Land registration, governance, and development. *World Bank Research Observer*, 24(2), 233-266. https://doi.org/10.1093/wbro/lkp007

Enemark, S., Bell, K. C., Lemmen, C., & McLaren, R. (2014). *Fit-for-purpose land administration*. FIG/World Bank. https://www.fig.net/resources/publications/figpub/pub60/Figpub60.pdf

Kaggle. (2024). *Land records dataset*. https://www.kaggle.com

Oracle Corporation. (2024). *Oracle Database PL/SQL language reference 19c*. https://docs.oracle.com/en/database/oracle/oracle-database/19/lnpls/

Rwanda Natural Resources Authority. (2023). *Annual report on land registration*. https://www.rnra.rw

World Bank. (2022). *Land governance in Sub-Saharan Africa: Lessons from Rwanda*. https://www.worldbank.org
