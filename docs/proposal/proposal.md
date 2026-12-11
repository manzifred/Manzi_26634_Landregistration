# Project Proposal — Land Registration System

**Student:** Manzi Fred
**Student ID:** 26634
**Course:** INSY 8311 – Database Development with PL/SQL
**Instructor:** Eric Maniraguha
**Institution:** Adventist University of Central Africa (AUCA)
**Academic Year:** 2026–2027, Semester I
**GitHub:** https://github.com/manzifred/Manzi_26634_Landregistration

---

## 1. Problem Statement

Land registration in Rwanda and many developing countries remains a major governance challenge.
Despite efforts to digitise land records, the existing systems still suffer from fraudulent ownership
transfers, duplicate parcel registrations, missing audit trails, and long processing delays caused by
manual verification. The Rwanda Natural Resources Authority (RNRA) reported ongoing land
disputes linked to unclear ownership documentation (RNRA, 2023). Citizens, land officers, and
government institutions lack a centralised, rule-enforced, and auditable database system that
automates registration, tracks ownership history, and prevents illegal transactions.

---

## 2. Proposed Solution

This project designs and implements a fully relational Oracle database backed by PL/SQL automation
for a Land Registration System. The database will manage land parcels, owners, registrations,
transfers, valuations, and disputes. PL/SQL stored procedures will automate registration and
transfer workflows. Triggers will enforce critical business rules such as preventing double
registration and blocking transfers on disputed parcels. A complete audit log will capture every
data change. An Oracle APEX application will provide land officers with an interactive interface and
live dashboard to query, register, and monitor land data without direct database access.

---

## 3. Data Source

- **Source:** Anonymised land parcel dataset adapted from RNRA public records and Kaggle
- **Link:** https://www.kaggle.com/datasets (land records dataset)
- **Format:** CSV
- **Size:** 500+ records
- **Licence:** CC0 Public Domain — educational use permitted
- **Content:** Parcel ID, owner (anonymised), district, sector, land type, parcel size (m²),
  registration date, valuation amount, transfer history
- **Location in repository:** `data/raw/land_records.csv`

---

## 4. Planned Tables

| Table | Key Columns | Purpose |
|-------|-------------|---------|
| `OWNER` | owner_id (PK), full_name, national_id, dob, phone | Stores land owners |
| `PARCEL` | parcel_id (PK), location, district, sector, size_m2, land_type | Stores land parcels |
| `REGISTRATION` | reg_id (PK), parcel_id (FK), owner_id (FK), reg_date, status | Official registration records |
| `TRANSFER` | transfer_id (PK), parcel_id (FK), from_owner (FK), to_owner (FK), transfer_date | Ownership transfer history |
| `VALUATION` | val_id (PK), parcel_id (FK), val_date, amount, assessed_by | Parcel valuations |
| `DISPUTE` | dispute_id (PK), parcel_id (FK), raised_by, description, status | Disputes on parcels |
| `AUDIT_LOG` | log_id (PK), table_name, operation, changed_by, change_date, old_value, new_value | Full audit trail |

---

## 5. Planned PL/SQL Features

| Feature | Specific Use |
|---------|-------------|
| **Procedure** `register_parcel` | Validates and registers a new parcel; raises exception if parcel already registered |
| **Procedure** `transfer_ownership` | Transfers ownership after checking for active disputes and valid owner IDs |
| **Function** `get_parcel_value` | Returns the most recent valuation of a given parcel_id |
| **Function** `owner_parcel_count` | Returns total number of parcels registered to a specific owner |
| **Cursor** | Iterates over all parcels with DISPUTED status and generates a summary report |
| **Package** `land_pkg` | Encapsulates all procedures and functions into one deployable unit |
| **Trigger** `trg_block_double_reg` | Fires BEFORE INSERT on REGISTRATION; blocks if parcel already has an ACTIVE registration |
| **Trigger** `trg_audit_transfer` | Fires AFTER INSERT on TRANSFER; writes a record to AUDIT_LOG |
| **Exception handling** | Custom exceptions: `ex_parcel_not_found`, `ex_duplicate_registration`, `ex_disputed_parcel` |

---

## 6. Innovation

**Option:** User Interface + Analytics Dashboard
**Tool:** Oracle APEX

An Oracle APEX application connected directly to the Oracle PDB will allow land registration
officers to register parcels, process transfers, and view a live dashboard showing:
- Number of registrations per district (bar chart)
- Land type distribution (pie chart)
- Recent transfer activity (table with filters)
- Flagged disputes and audit log alerts

All business logic remains in PL/SQL. APEX forms call `register_parcel` and `transfer_ownership`
procedures. The dashboard queries live Oracle tables using SQL reports. This will be demonstrated
live in the Phase VII presentation.

---

## 7. References

Deininger, K., & Feder, G. (2009). Land registration, governance, and development. *World Bank
Research Observer*, 24(2), 233–266. https://doi.org/10.1093/wbro/lkp007

Enemark, S., Bell, K. C., Lemmen, C., & McLaren, R. (2014). *Fit-for-purpose land administration*.
FIG/World Bank. https://www.fig.net/resources/publications/figpub/pub60/Figpub60.pdf

Kaggle. (2024). *Land records dataset*. https://www.kaggle.com/datasets

Oracle Corporation. (2024). *Oracle Database PL/SQL language reference 19c*.
https://docs.oracle.com/en/database/oracle/oracle-database/19/lnpls/

Rwanda Natural Resources Authority (RNRA). (2023). *Annual report on land registration in Rwanda*.
https://www.rnra.rw

World Bank. (2022). *Land governance in Sub-Saharan Africa: Lessons from Rwanda*.
https://www.worldbank.org
