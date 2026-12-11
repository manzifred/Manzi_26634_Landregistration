# Data Dictionary — Land Registration System

**Student:** Manzi Fred | **ID:** 26634
**Course:** INSY 8311 – Database Development with PL/SQL
**Instructor:** Eric Maniraguha | **Academic Year:** 2026–2027

---

## Table: OWNER

**Why this table exists:**  
Land ownership in Rwanda is tied to a person's national ID. Storing owner details in the PARCEL table would repeat the same person's name, phone and date of birth across every parcel they own. OWNER holds each person once and every parcel points back to it.

**3NF:**  
Every column (full_name, national_id, dob, phone, email) describes the owner directly — none of them depend on another non-key column. No transitive dependencies.

**Key choice:**  
Surrogate key (O001, O002 …). The national_id is a natural candidate key but it is long and sometimes needs correction. A short surrogate key is cheaper to join on and never needs updating. national_id is still declared UNIQUE so duplicates are blocked at the database level.

| Column | Data Type | Null? | Constraint | Why |
|--------|-----------|-------|------------|-----|
| owner_id | VARCHAR2(10) | NOT NULL | PK — pk_owner | Unique identifier for each owner. Format O001, O002. |
| full_name | VARCHAR2(100) | NOT NULL | NOT NULL | An owner record without a name is useless. |
| national_id | VARCHAR2(20) | NOT NULL | UQ — uq_owner_nid | Two different owners cannot share one national ID. |
| dob | DATE | NOT NULL | CK — ck_owner_dob (dob < '2026-12-31') | Stored to verify minimum age for land ownership. |
| phone | VARCHAR2(20) | NULL | — | Contact number; optional because some older records lack it. |
| email | VARCHAR2(100) | NULL | — | Email address; optional. |
| created_date | DATE | NOT NULL | DEFAULT SYSDATE | Records when the owner was added to the system. |

---

## Table: LOCATION

**Why this table exists:**  
The raw CSV stores district, sector and cell on every parcel row. If a sector name changes, every parcel row in that sector would need updating. By moving the three-level address hierarchy into its own table, only one row changes when an address changes. This also removes the transitive dependency cell → sector → district that existed in the flat structure.

**3NF:**  
district, sector and cell all describe the location record directly. The unique constraint on (district, sector, cell) prevents duplicate address combinations.

**Key choice:**  
Surrogate key (L001, L002 …). The three-column combination is unique and could serve as a natural key, but joining on three VARCHAR2 columns in every parcel query is slower and harder to read than joining on a single surrogate.

| Column | Data Type | Null? | Constraint | Why |
|--------|-----------|-------|------------|-----|
| location_id | VARCHAR2(10) | NOT NULL | PK — pk_location | Surrogate key. Format L001, L002. |
| district | VARCHAR2(50) | NOT NULL | NOT NULL | The top level of Rwanda's administrative hierarchy. |
| sector | VARCHAR2(50) | NOT NULL | NOT NULL | Sector within the district. |
| cell | VARCHAR2(50) | NOT NULL | NOT NULL | Cell within the sector. |
| *(district, sector, cell)* | — | — | UQ — uq_location_combo | The same address combination cannot appear twice. |

---

## Table: PARCEL

**Why this table exists:**  
PARCEL is the central entity of the whole system. It holds the physical attributes of each piece of land: its type and size. Owner and location details are referenced by FK rather than stored here directly, which keeps this table clean and avoids data duplication.

**3NF:**  
land_type and size_m2 describe the parcel physically. owner_id and location_id are foreign keys pointing to their own tables. No non-key column depends on another non-key column.

**Key choice:**  
The parcel_id from the raw data (P001, P002 …) is kept as the natural primary key since parcel IDs are assigned by the land authority and must match official documents.

| Column | Data Type | Null? | Constraint | Why |
|--------|-----------|-------|------------|-----|
| parcel_id | VARCHAR2(10) | NOT NULL | PK — pk_parcel | Natural key matching the official parcel reference. |
| owner_id | VARCHAR2(10) | NOT NULL | FK — fk_parcel_owner → OWNER | Identifies the current registered owner. |
| location_id | VARCHAR2(10) | NOT NULL | FK — fk_parcel_location → LOCATION | Identifies where the parcel is located. |
| land_type | VARCHAR2(20) | NOT NULL | CK — ck_parcel_type (Residential / Agricultural / Commercial / Industrial) | Only these four classifications are used by the land authority. |
| size_m2 | NUMBER(10,2) | NOT NULL | CK — ck_parcel_size (> 0) | A parcel cannot have zero or negative area. |
| created_date | DATE | NOT NULL | DEFAULT SYSDATE | Audit trail — when the row was added. |

---

## Table: REGISTRATION

**Why this table exists:**  
reg_date and reg_status describe a legal event (the act of registering), not a physical attribute of the land. A parcel can be deregistered and re-registered multiple times, so storing these fields on PARCEL would only capture the latest state. REGISTRATION stores every registration event as a separate row. Only one row per parcel can have reg_status = 'ACTIVE' at any time — this is enforced by trigger trg_block_double_reg.

**3NF:**  
reg_date and reg_status depend on reg_id (the registration event), not on parcel_id. The dependency parcel_id → reg_date that existed in the flat data was a transitive dependency; separating this table removes it.

| Column | Data Type | Null? | Constraint | Why |
|--------|-----------|-------|------------|-----|
| reg_id | VARCHAR2(10) | NOT NULL | PK — pk_registration | Unique registration reference. Format R001, R002. |
| parcel_id | VARCHAR2(10) | NOT NULL | FK — fk_registration_parcel → PARCEL (CASCADE) | Links the registration to the parcel it covers. |
| owner_id | VARCHAR2(10) | NOT NULL | FK — fk_registration_owner → OWNER | Records who was the owner at the time of registration. |
| reg_date | DATE | NOT NULL | CK — ck_registration_date (<= '2026-12-31') | The date the parcel was officially registered. |
| reg_status | VARCHAR2(10) | NOT NULL | CK — ck_registration_status (ACTIVE / PENDING / INACTIVE) | Tracks whether this registration is currently valid. |
| created_date | DATE | NOT NULL | DEFAULT SYSDATE | Audit trail. |

---

## Table: VALUATION

**Why this table exists:**  
Land values change over time. Storing a single val_amount on PARCEL would overwrite the previous value and lose the valuation history. VALUATION keeps every assessment as a separate row so the full history is available for reporting and legal purposes.

**3NF:**  
val_date, val_amount and assessed_by all depend on the valuation event (val_id), not on the parcel. No transitive dependencies.

| Column | Data Type | Null? | Constraint | Why |
|--------|-----------|-------|------------|-----|
| val_id | VARCHAR2(10) | NOT NULL | PK — pk_valuation | Unique valuation reference. Format V001, V002. |
| parcel_id | VARCHAR2(10) | NOT NULL | FK — fk_valuation_parcel → PARCEL (CASCADE) | Links this assessment to its parcel. |
| val_date | DATE | NOT NULL | CK — ck_valuation_date (<= '2026-12-31') | Date the valuation was conducted. |
| val_amount | NUMBER(15,2) | NOT NULL | CK — ck_valuation_amount (> 0) | Assessed value in Rwandan Francs. Cannot be zero or negative. |
| assessed_by | VARCHAR2(50) | NOT NULL | NOT NULL | Name or code of the assessor who signed off on the valuation. |
| created_date | DATE | NOT NULL | DEFAULT SYSDATE | Audit trail. |

---

## Table: TRANSFER

**Why this table exists:**  
Every time a parcel changes hands, the land authority needs a legal record of that event. Storing just the current owner on PARCEL loses the chain of custody. TRANSFER records each ownership change with both the previous and new owner, the date, and the legal reason.

**3NF:**  
transfer_date and transfer_reason describe the transfer event (transfer_id). from_owner_id and to_owner_id are foreign keys. No non-key column depends on another non-key column.

**Additional constraint:**  
ck_transfer_owners checks from_owner_id != to_owner_id. A person cannot transfer land to themselves — this would be meaningless and could indicate a data entry error or fraud.

| Column | Data Type | Null? | Constraint | Why |
|--------|-----------|-------|------------|-----|
| transfer_id | VARCHAR2(10) | NOT NULL | PK — pk_transfer | Unique transfer reference. Format T001, T002. |
| parcel_id | VARCHAR2(10) | NOT NULL | FK — fk_transfer_parcel → PARCEL (CASCADE) | The parcel being transferred. |
| from_owner_id | VARCHAR2(10) | NOT NULL | FK — fk_transfer_from_owner → OWNER | The person giving up ownership. |
| to_owner_id | VARCHAR2(10) | NOT NULL | FK — fk_transfer_to_owner → OWNER | The person receiving ownership. |
| transfer_date | DATE | NOT NULL | CK — ck_transfer_date (<= '2026-12-31') | Date the transfer was completed. |
| transfer_reason | VARCHAR2(20) | NOT NULL | CK — ck_transfer_reason (Sale / Inheritance / Donation / Court Order) | Legal basis for the transfer. Only these four grounds are recognised. |
| created_date | DATE | NOT NULL | DEFAULT SYSDATE | Audit trail. |

---

## Table: DISPUTE

**Why this table exists:**  
Boundary or ownership disputes are common in land registration. A parcel can have multiple disputes over time, and disputes must stay on record even after they are resolved. The ON DELETE SET NULL rule on the owner FK means the dispute survives even if the owner who raised it is removed from the system.

**3NF:**  
description, dispute_status, raised_date and resolved_date all describe the dispute event (dispute_id). No transitive dependencies.

| Column | Data Type | Null? | Constraint | Why |
|--------|-----------|-------|------------|-----|
| dispute_id | VARCHAR2(10) | NOT NULL | PK — pk_dispute | Unique dispute reference. Format D001, D002. |
| parcel_id | VARCHAR2(10) | NOT NULL | FK — fk_dispute_parcel → PARCEL (CASCADE) | The parcel the dispute is raised against. |
| raised_by_owner_id | VARCHAR2(10) | NULL | FK — fk_dispute_owner → OWNER (SET NULL) | Nullable — SET NULL when the owner is deleted. |
| description | VARCHAR2(500) | NOT NULL | NOT NULL | Full description of the dispute. Must be recorded. |
| dispute_status | VARCHAR2(10) | NOT NULL | CK — ck_dispute_status (OPEN / RESOLVED) | Current status of the dispute. |
| raised_date | DATE | NOT NULL | NOT NULL | Date the dispute was formally raised. |
| resolved_date | DATE | NULL | CK — ck_dispute_dates (resolved >= raised) | Only populated when resolved. Cannot be before raised_date. |
| created_date | DATE | NOT NULL | DEFAULT SYSDATE | Audit trail. |

---

## Table: AUDIT_LOG

**Why this table exists:**  
Land registration data is sensitive and legally significant. AUDIT_LOG records every INSERT, UPDATE and DELETE on the main tables, written only by triggers. Because it is append-only and has no foreign keys, log entries survive even if the rows they describe are later deleted.

**3NF:**  
Every column depends on log_id. No transitive dependencies. GENERATED ALWAYS AS IDENTITY on log_id means the value is always generated by Oracle — it cannot be supplied manually or reused.

| Column | Data Type | Null? | Constraint | Why |
|--------|-----------|-------|------------|-----|
| log_id | NUMBER | NOT NULL | PK — pk_audit_log (identity) | Auto-generated, never reused. |
| table_name | VARCHAR2(50) | NOT NULL | NOT NULL | Which table was changed. |
| operation | VARCHAR2(10) | NOT NULL | CK — ck_audit_operation (INSERT / UPDATE / DELETE) | The type of change. |
| changed_by | VARCHAR2(50) | NOT NULL | NOT NULL | The database user who made the change (from USER). |
| change_date | DATE | NOT NULL | DEFAULT SYSDATE | When the change happened. |
| record_id | VARCHAR2(50) | NULL | — | The primary key value of the changed row. |
| old_value | VARCHAR2(4000) | NULL | — | Previous value before the change (NULL for INSERT). |
| new_value | VARCHAR2(4000) | NULL | — | New value after the change (NULL for DELETE). |

---

## Foreign Key Decision Table

| FK Name | Child Table | Parent Table | Rule | Why |
|---------|-------------|--------------|------|-----|
| fk_parcel_owner | PARCEL | OWNER | NO ACTION | An owner cannot be deleted while they still hold parcels. The land authority must reassign the parcels first. |
| fk_parcel_location | PARCEL | LOCATION | NO ACTION | A location record cannot be removed as long as parcels are assigned to it. |
| fk_registration_parcel | REGISTRATION | PARCEL | ON DELETE CASCADE | A registration only exists because the parcel exists. If the parcel is removed, the registration has no meaning. |
| fk_registration_owner | REGISTRATION | OWNER | NO ACTION | Registration history is a legal record and must be preserved. |
| fk_valuation_parcel | VALUATION | PARCEL | ON DELETE CASCADE | Valuation records belong to the parcel. Without the parcel they serve no purpose. |
| fk_transfer_parcel | TRANSFER | PARCEL | ON DELETE CASCADE | A transfer record describes an event on a specific parcel. Without the parcel it has no context. |
| fk_transfer_from_owner | TRANSFER | OWNER | NO ACTION | Transfer history is a legal record. Deleting either owner does not erase the fact that a transfer happened. |
| fk_transfer_to_owner | TRANSFER | OWNER | NO ACTION | Same reason as above. |
| fk_dispute_parcel | DISPUTE | PARCEL | ON DELETE CASCADE | A dispute is raised against a parcel. If the parcel is removed the dispute goes with it. |
| fk_dispute_owner | DISPUTE | OWNER | ON DELETE SET NULL | The dispute record stays even if the owner who raised it is removed. The parcel history must be complete. |

---

## ON UPDATE CASCADE — Oracle limitation

Oracle does not support ON UPDATE CASCADE. This is not a problem in this design because all primary keys use generated surrogate values (O001, L001, identity columns on AUDIT_LOG) that are never updated after creation. If a PK correction were ever needed, the correct approach in Oracle would be to disable the FK constraints on the affected child tables, update the PK and all matching FK values manually, then re-enable and validate the constraints.

---

## Entity and row count summary

| Table | Expected rows | PK | FK count |
|-------|---------------|-----|----------|
| OWNER | ~250–500 | owner_id | 0 |
| LOCATION | ~30–60 | location_id | 0 |
| PARCEL | 500 | parcel_id | 2 |
| REGISTRATION | 500 | reg_id | 2 |
| VALUATION | 500+ | val_id | 1 |
| TRANSFER | ~80–100 | transfer_id | 3 |
| DISPUTE | ~40–60 | dispute_id | 2 |
| AUDIT_LOG | grows over time | log_id (identity) | 0 |
