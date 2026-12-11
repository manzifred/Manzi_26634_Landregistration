# Land Registration System

## Student Information
- **Name:** Manzi Fred
- **Student ID:** 26634
- **Course:** INSY 8311 – Database Development with PL/SQL
- **Instructor:** Eric Maniraguha
- **Academic Year:** 2026–2027 (Semester I)
- **GitHub Repository:** https://github.com/manzifred/Manzi_26634_Landregistration

---

## Problem Statement

Land registration in Rwanda and many developing countries still relies heavily on paper-based or
fragmented digital records. This leads to land disputes, fraudulent transfers, duplicate registrations,
and slow processing times. Citizens, government officials, and surveyors lack a centralised,
reliable, and auditable system to register, transfer, and query land ownership records. The absence
of a structured database causes delays, corruption, and loss of public trust in land governance.

---

## Proposed Solution

A relational Oracle database with PL/SQL automation that manages land parcels, owners,
registrations, transfers, valuations, and disputes. The system enforces business rules through
triggers and procedures, maintains a full audit trail of every change, and exposes land data through
an interactive analytics dashboard built in Oracle APEX.

---

## Objectives

**Main Objective:**
To design and implement a robust Oracle PL/SQL database system that digitalises land registration,
ownership transfer, and dispute management in Rwanda.

**Specific Objectives:**
1. Model and store land parcel records including location, size, type, and valuation.
2. Track ownership history and automate transfer procedures using PL/SQL stored procedures.
3. Enforce registration rules and prevent illegal transfers through database triggers.
4. Maintain a complete audit log of all INSERT, UPDATE, and DELETE operations on critical tables.
5. Provide an interactive Oracle APEX dashboard for land officers to query and visualise land data.

---

## Data Source

- **Dataset:** Rwanda Land Registration Records (synthetic/anonymised dataset based on RNRA structure)
- **Source:** Collected and anonymised based on Rwanda Natural Resources Authority (RNRA) public data and Kaggle land datasets
- **Format:** CSV
- **Size:** 500+ records
- **Licence:** Educational use
- **Location in repo:** `data/raw/`

---

## Innovation

**Option chosen:** User Interface + Analytics Dashboard
**Tool:** Oracle APEX

An Oracle APEX application connected to the Oracle database allows land registration officers to:
- Register new land parcels through a form that calls the `register_parcel` PL/SQL procedure
- View ownership history and transfer records
- See a live dashboard of land registrations by district, land type, and registration status
- Monitor audit logs for suspicious activity

Business rules (duplicate checks, transfer validations, ownership conflicts) remain entirely in
PL/SQL. APEX only displays and inputs data.

---

## Planned Tables

| Table | Description |
|-------|-------------|
| `OWNER` | Land owners (persons or organisations) |
| `PARCEL` | Land parcels with location, size, type |
| `REGISTRATION` | Official registration records per parcel |
| `TRANSFER` | Ownership transfer history |
| `VALUATION` | Parcel valuations over time |
| `DISPUTE` | Disputes raised against parcels |
| `AUDIT_LOG` | Audit trail for all critical changes |

---

## Planned PL/SQL Features

| Feature | Purpose |
|---------|---------|
| Procedure `register_parcel` | Registers a new land parcel and creates the initial ownership record |
| Procedure `transfer_ownership` | Transfers a parcel from one owner to another with validation |
| Function `get_parcel_value` | Returns the latest valuation of a given parcel |
| Function `owner_parcel_count` | Returns the number of parcels owned by a specific owner |
| Cursor | Loops through all disputed parcels and flags them for review |
| Package `land_pkg` | Groups all land management procedures and functions |
| Trigger `trg_prevent_double_registration` | Blocks registration of a parcel that already has an active registration |
| Trigger `trg_audit_transfer` | Logs every ownership transfer to the AUDIT_LOG table |
| Exception handling | Custom exceptions for invalid parcel size, duplicate ID, underage owner |

---

## Repository Structure

```
Manzi_26634_Landregistration/
│
├── README.md
├── data/
│   └── raw/                        # Raw dataset (CSV, never edited)
│
├── docs/
│   ├── research/
│   │   └── research_log.md         # 6+ sources
│   ├── proposal/
│   │   └── proposal.md             # 2-page project proposal
│   ├── business_process/
│   │   ├── business_process_diagram.pdf
│   │   └── business_process_explanation.pdf
│   ├── design/
│   │   ├── normalization.md
│   │   ├── erd.png
│   │   └── data_dictionary.md
│   └── presentation/
│       └── presentation.pdf        # 10-12 slide presentation
│
├── sql/
│   ├── create_pdb.sql
│   ├── create_tables.sql
│   ├── load_data.sql
│   ├── procedures.sql
│   ├── functions.sql
│   ├── cursors.sql
│   ├── packages.sql
│   ├── triggers.sql
│   └── audit.sql
│
└── innovation/
    ├── README.md                   # How to run the APEX app
    └── screenshots/
```

---

## References

1. Deininger, K., & Feder, G. (2009). Land registration, governance, and development. *World Bank Research Observer*, 24(2), 233–266. https://doi.org/10.1093/wbro/lkp007
2. Enemark, S., Bell, K. C., Lemmen, C., & McLaren, R. (2014). *Fit-for-purpose land administration*. FIG/World Bank. https://www.fig.net/resources/publications/figpub/pub60/Figpub60.pdf
3. Rwanda Natural Resources Authority (RNRA). (2023). *Annual report on land registration in Rwanda*. https://www.rnra.rw
4. Kaggle. (2024). *Land records dataset*. https://www.kaggle.com
5. Oracle Corporation. (2024). *Oracle Database PL/SQL language reference 19c*. https://docs.oracle.com/en/database/oracle/oracle-database/19/lnpls/
6. World Bank. (2022). *Land governance in Sub-Saharan Africa: Lessons from Rwanda*. https://www.worldbank.org
