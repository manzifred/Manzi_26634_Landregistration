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

Land registration in Rwanda still relies heavily on paper records and fragmented digital tools. The result is fraudulent ownership transfers, duplicate parcel registrations, missing audit trails and long delays caused by manual verification. The Rwanda Natural Resources Authority reported ongoing land disputes linked directly to unclear ownership documentation (RNRA, 2023). Citizens, land officers and government institutions have no single rule-enforced, auditable system that automates registration, tracks ownership history and prevents illegal transactions.

---

## 2. Proposed Solution

This project builds a fully relational Oracle database backed by PL/SQL automation for a Land Registration System. The database manages land parcels, owners, registrations, transfers, valuations and disputes. Stored procedures handle registration and transfer workflows. Triggers enforce critical rules — blocking double registration and stopping transfers on disputed parcels. A complete audit log captures every data change. An Oracle APEX application gives land officers an interactive interface and live dashboard without direct database access.

---

## 3. Data Source

| Item | Detail |
|------|--------|
| Source | Anonymised land parcel data adapted from RNRA public records and Kaggle |
| Link | https://www.kaggle.com/datasets |
| Format | CSV |
| Size | 500+ records |
| Licence | CC0 Public Domain — educational use |
| Content | Parcel ID, owner (anonymised), district, sector, land type, parcel size, registration date, valuation amount, transfer history |
| Location | `data/raw/land_records.csv` |

---

## 4. Planned Tables

| Table | Key columns | Purpose |
|-------|-------------|---------|
| OWNER | owner_id (PK), full_name, national_id, dob, phone | Land owners |
| LOCATION | location_id (PK), district, sector, cell | Administrative addresses |
| PARCEL | parcel_id (PK), owner_id (FK), location_id (FK), land_type, size_m2 | Land parcels |
| REGISTRATION | reg_id (PK), parcel_id (FK), owner_id (FK), reg_date, reg_status | Official registration records |
| TRANSFER | transfer_id (PK), parcel_id (FK), from_owner_id (FK), to_owner_id (FK), transfer_date | Ownership transfer history |
| VALUATION | val_id (PK), parcel_id (FK), val_date, val_amount, assessed_by | Parcel valuations over time |
| DISPUTE | dispute_id (PK), parcel_id (FK), raised_by_owner_id (FK), description, dispute_status | Disputes raised against parcels |
| AUDIT_LOG | log_id (PK, identity), table_name, operation, changed_by, change_date | Full audit trail |

---

## 5. Planned PL/SQL Features

| Feature | Purpose |
|---------|---------|
| Procedure `register_parcel` | Validates and registers a new parcel; raises an exception if already registered |
| Procedure `transfer_ownership` | Transfers ownership after checking for active disputes and valid owner IDs |
| Function `get_parcel_value` | Returns the most recent valuation for a given parcel |
| Function `owner_parcel_count` | Returns the total number of parcels held by a specific owner |
| Cursor | Loops through all parcels with an OPEN dispute and produces a summary report |
| Package `land_pkg` | Groups all procedures and functions into one deployable unit |
| Trigger `trg_block_double_reg` | Fires BEFORE INSERT on REGISTRATION; blocks if the parcel already has an ACTIVE row |
| Trigger `trg_audit_transfer` | Fires AFTER INSERT on TRANSFER; writes a record to AUDIT_LOG |
| Exception handling | Custom exceptions: `ex_parcel_not_found`, `ex_duplicate_registration`, `ex_disputed_parcel` |

---

## 6. Innovation

**Option chosen:** User Interface + Analytics Dashboard using Oracle APEX.

The APEX application connects to the Oracle PDB and allows land registration officers to:
- Register new parcels through a form that calls `register_parcel`.
- Process ownership transfers through a form that calls `transfer_ownership`.
- View a live dashboard showing registrations per district, land type distribution, recent transfers and flagged disputes.

All business logic stays in PL/SQL. APEX handles display and data entry only. The dashboard will be demonstrated live in the Phase VII presentation.

---

## 7. References

Deininger, K., & Feder, G. (2009). Land registration, governance, and development. *World Bank Research Observer*, 24(2), 233–266. https://doi.org/10.1093/wbro/lkp007

Enemark, S., Bell, K. C., Lemmen, C., & McLaren, R. (2014). *Fit-for-purpose land administration*. FIG/World Bank. https://www.fig.net/resources/publications/figpub/pub60/Figpub60.pdf

Kaggle. (2024). *Land records dataset*. https://www.kaggle.com/datasets

Oracle Corporation. (2024). *Oracle Database PL/SQL language reference 19c*. https://docs.oracle.com/en/database/oracle/oracle-database/19/lnpls/

Rwanda Natural Resources Authority (RNRA). (2023). *Annual report on land registration in Rwanda*. https://www.rnra.rw

World Bank. (2022). *Land governance in Sub-Saharan Africa: Lessons from Rwanda*. https://www.worldbank.org
