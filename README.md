# Land Registration System

**Student:** Manzi Fred  
**ID:** 26634  
**Course:** INSY 8311 – Database Development with PL/SQL  
**Instructor:** Eric Maniraguha  
**Academic Year:** 2026–2027 (Semester I)  
**Repository:** https://github.com/manzifred/Manzi_26634_Landregistration

---

## Problem Statement

Land registration in Rwanda still relies heavily on paper records and fragmented digital systems. The result is land disputes, fraudulent transfers, duplicate registrations, and slow processing. Citizens, government officers and surveyors have no single reliable place to register, transfer or query land ownership records. The lack of a structured database causes delays, corruption risks and loss of public trust in land governance.

---

## Proposed Solution

A relational Oracle database managed with PL/SQL that covers land parcels, owners, registrations, transfers, valuations and disputes. Business rules are enforced through triggers and stored procedures. Every change to critical data is captured in an audit log. Land officers interact with the data through an Oracle APEX dashboard.

---

## Objectives

**Main objective:**  
Design and implement an Oracle PL/SQL database that digitalises land registration, ownership transfer and dispute management in Rwanda.

**Specific objectives:**
1. Store land parcel records with location, size, type and valuation.
2. Track ownership history and automate transfer procedures using stored procedures.
3. Block illegal registrations and transfers through database triggers.
4. Maintain a complete audit log of every INSERT, UPDATE and DELETE on the main tables.
5. Provide an Oracle APEX dashboard for land officers to query and visualise land data.

---

## Data Source

| Item | Detail |
|------|--------|
| Dataset | Rwanda Land Registration Records (synthetic/anonymised, based on RNRA structure) |
| Source | Anonymised from Rwanda Natural Resources Authority public data and Kaggle land datasets |
| Format | CSV |
| Size | 500+ records |
| Licence | Educational use |
| Location | `data/raw/land_records.csv` |

---

## Innovation

**Option chosen:** User Interface + Analytics Dashboard using Oracle APEX.

The APEX application connects directly to the Oracle database and allows land officers to:
- Register new parcels through a form that calls the `register_parcel` procedure.
- View ownership history and transfer records.
- See a live dashboard of registrations grouped by district, land type and status.
- Monitor the audit log for unusual activity.

All business logic (duplicate checks, transfer validations, ownership conflicts) stays in PL/SQL. APEX handles display and data entry only.

---

## Tables

| Table | Description |
|-------|-------------|
| OWNER | Land owners — persons or organisations |
| LOCATION | Administrative addresses (district, sector, cell) |
| PARCEL | Land parcels with size, type and current owner |
| REGISTRATION | Official registration events per parcel |
| TRANSFER | Ownership transfer history |
| VALUATION | Parcel valuations over time |
| DISPUTE | Disputes raised against parcels |
| AUDIT_LOG | Append-only log of all changes to main tables |

---

## PL/SQL Features

| Feature | Purpose |
|---------|---------|
| Procedure `register_parcel` | Registers a new parcel and creates the first ownership record |
| Procedure `transfer_ownership` | Transfers a parcel between owners with validation |
| Function `get_parcel_value` | Returns the latest assessed value for a given parcel |
| Function `owner_parcel_count` | Returns the number of parcels held by a specific owner |
| Cursor | Loops through all disputed parcels and flags them for review |
| Package `land_pkg` | Groups all land management procedures and functions |
| Trigger `trg_prevent_double_registration` | Blocks a second ACTIVE registration for a parcel |
| Trigger `trg_audit_transfer` | Writes every ownership transfer to AUDIT_LOG |
| Exception handling | Custom exceptions for invalid parcel size, duplicate ID, underage owner |

---

## Repository Structure

```
Manzi_26634_Landregistration/
├── README.md
├── data/
│   └── raw/
│       └── land_records.csv
├── docs/
│   ├── design/
│   │   ├── erd.png
│   │   ├── data_dictionary.md
│   │   └── normalization.md
│   ├── business_process/
│   │   ├── business_process_diagram.pdf
│   │   └── business_process_explanation.md
│   ├── proposal/
│   │   └── proposal.md
│   └── research/
│       └── research_log.md
├── database/
│   ├── setup/
│   │   ├── 01_create_pdb.sql
│   │   ├── 02_create_user.sql
│   │   ├── 03_tablespaces.sql
│   │   ├── 04_archive_log.sql
│   │   └── 05_verify.sql
│   ├── ddl/
│   │   ├── 01_create_tables.sql
│   │   ├── 02_constraints.sql
│   │   ├── 03_indexes.sql
│   │   └── 04_views.sql
│   ├── dml/
│   │   ├── 05_staging_load.sql
│   │   ├── 06_clean.sql
│   │   └── 07_load_tables.sql
│   └── tests/
│       ├── 08_constraint_tests.sql
│       ├── 09_cascade_tests.sql
│       └── 10_validation.sql
├── sql/
│   ├── procedures.sql
│   ├── functions.sql
│   ├── cursors.sql
│   ├── packages.sql
│   └── triggers.sql
└── innovation/
    └── README.md
```

---

## References

1. Deininger, K., & Feder, G. (2009). Land registration, governance, and development. *World Bank Research Observer*, 24(2), 233–266. https://doi.org/10.1093/wbro/lkp007
2. Enemark, S., Bell, K. C., Lemmen, C., & McLaren, R. (2014). *Fit-for-purpose land administration*. FIG/World Bank. https://www.fig.net/resources/publications/figpub/pub60/Figpub60.pdf
3. Rwanda Natural Resources Authority (RNRA). (2023). *Annual report on land registration in Rwanda*. https://www.rnra.rw
4. Kaggle. (2024). *Land records dataset*. https://www.kaggle.com
5. Oracle Corporation. (2024). *Oracle Database PL/SQL language reference 19c*. https://docs.oracle.com/en/database/oracle/oracle-database/19/lnpls/
6. World Bank. (2022). *Land governance in Sub-Saharan Africa: Lessons from Rwanda*. https://www.worldbank.org
