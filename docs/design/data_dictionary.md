# Data Dictionary — Land Registration System
## Logical Design (No Oracle types — added in Phase IV)

**Student:** Manzi Fred | **ID:** 26634
**Course:** INSY 8311 – Database Development with PL/SQL

---

## Table: OWNER
**Description:** Stores information about individuals or organisations that own land parcels.
One owner can own many parcels.

| Column | Meaning | Required | Unique | Notes |
|--------|---------|----------|--------|-------|
| owner_id | Unique identifier for the owner | YES | YES | Primary Key. Format: O001, O002... |
| full_name | Full name of the owner (anonymised) | YES | NO | Cannot be NULL |
| national_id | Owner's national identification number | YES | YES | Anonymised. Must be unique per person |
| dob | Date of birth of the owner | YES | NO | Used to verify owner is of legal age (18+) |
| phone | Contact phone number of the owner | NO | NO | Synthetic in dataset |

**Primary Key:** owner_id
**Relationships:** One OWNER → many REGISTRATION, many TRANSFER (as from/to), many DISPUTE

---

## Table: LOCATION
**Description:** Stores administrative location details. Separated from PARCEL to remove
the transitive dependency cell → sector → district.

| Column | Meaning | Required | Unique | Notes |
|--------|---------|----------|--------|-------|
| location_id | Unique identifier for the location record | YES | YES | Primary Key |
| district | Administrative district in Rwanda | YES | NO | e.g. Nyarugenge, Gasabo, Kicukiro |
| sector | Administrative sector within the district | YES | NO | e.g. Remera, Kimironko |
| cell | Administrative cell within the sector | YES | NO | e.g. Kibagabaga, Kimisagara |

**Primary Key:** location_id
**Relationships:** One LOCATION → many PARCEL

---

## Table: PARCEL
**Description:** Stores physical attributes of each land parcel. Each parcel belongs to one
owner and one location. This is the central table of the system.

| Column | Meaning | Required | Unique | Notes |
|--------|---------|----------|--------|-------|
| parcel_id | Unique identifier for the parcel | YES | YES | Primary Key. Format: P001, P002... |
| owner_id | Reference to the current registered owner | YES | NO | Foreign Key → OWNER.owner_id |
| location_id | Reference to the parcel's location | YES | NO | Foreign Key → LOCATION.location_id |
| land_type | Classification of the land use | YES | NO | Values: Residential, Agricultural, Commercial, Industrial |
| size_m2 | Size of the parcel in square metres | YES | NO | Must be > 0 |

**Primary Key:** parcel_id
**Foreign Keys:** owner_id → OWNER, location_id → LOCATION
**Relationships:** One PARCEL → one active REGISTRATION, many VALUATION, many TRANSFER, many DISPUTE

---

## Table: REGISTRATION
**Description:** Stores the official registration record for each parcel. Each parcel has one
active registration at a time. A new registration is created when a parcel is first registered
or re-registered after deregistration.

| Column | Meaning | Required | Unique | Notes |
|--------|---------|----------|--------|-------|
| reg_id | Unique identifier for the registration | YES | YES | Primary Key |
| parcel_id | Reference to the registered parcel | YES | NO | Foreign Key → PARCEL.parcel_id |
| owner_id | Reference to the owner at time of registration | YES | NO | Foreign Key → OWNER.owner_id |
| reg_date | Date the parcel was officially registered | YES | NO | Cannot be a future date |
| reg_status | Current status of the registration | YES | NO | Values: ACTIVE, PENDING, INACTIVE |

**Primary Key:** reg_id
**Foreign Keys:** parcel_id → PARCEL, owner_id → OWNER
**Business Rule:** Only one REGISTRATION per parcel can have reg_status = 'ACTIVE' at any time.
This is enforced by trigger `trg_block_double_reg`.

---

## Table: VALUATION
**Description:** Stores valuations of parcels over time. A parcel can be revalued multiple times.
Each valuation record captures the assessed value at a specific point in time.

| Column | Meaning | Required | Unique | Notes |
|--------|---------|----------|--------|-------|
| val_id | Unique identifier for the valuation | YES | YES | Primary Key |
| parcel_id | Reference to the valued parcel | YES | NO | Foreign Key → PARCEL.parcel_id |
| val_date | Date the valuation was conducted | YES | NO | Cannot be before parcel registration date |
| val_amount | Assessed monetary value of the parcel in RWF | YES | NO | Must be > 0 |
| assessed_by | Name or ID of the assessor who conducted the valuation | YES | NO | e.g. Assessor_A, Assessor_B |

**Primary Key:** val_id
**Foreign Keys:** parcel_id → PARCEL

---

## Table: TRANSFER
**Description:** Records ownership transfer history for parcels. Each time ownership changes,
a new transfer record is created. This provides a complete chain of custody for every parcel.

| Column | Meaning | Required | Unique | Notes |
|--------|---------|----------|--------|-------|
| transfer_id | Unique identifier for the transfer | YES | YES | Primary Key |
| parcel_id | Reference to the transferred parcel | YES | NO | Foreign Key → PARCEL.parcel_id |
| from_owner_id | Reference to the previous owner | YES | NO | Foreign Key → OWNER.owner_id |
| to_owner_id | Reference to the new owner | YES | NO | Foreign Key → OWNER.owner_id |
| transfer_date | Date the ownership transfer was completed | YES | NO | Must be after parcel registration date |
| transfer_reason | Legal reason for the transfer | YES | NO | Values: Sale, Inheritance, Donation, Court Order |

**Primary Key:** transfer_id
**Foreign Keys:** parcel_id → PARCEL, from_owner_id → OWNER, to_owner_id → OWNER
**Business Rule:** Transfer is blocked if parcel has an OPEN dispute. Enforced by procedure
`transfer_ownership`.

---

## Table: DISPUTE
**Description:** Records disputes raised against land parcels. A parcel can have multiple
disputes over time. Each dispute tracks who raised it, the description, and current status.

| Column | Meaning | Required | Unique | Notes |
|--------|---------|----------|--------|-------|
| dispute_id | Unique identifier for the dispute | YES | YES | Primary Key |
| parcel_id | Reference to the disputed parcel | YES | NO | Foreign Key → PARCEL.parcel_id |
| raised_by_owner_id | Reference to the owner who raised the dispute | YES | NO | Foreign Key → OWNER.owner_id |
| description | Detailed description of the dispute | YES | NO | Free text |
| dispute_status | Current status of the dispute | YES | NO | Values: OPEN, RESOLVED |
| raised_date | Date the dispute was formally raised | YES | NO | Cannot be a future date |

**Primary Key:** dispute_id
**Foreign Keys:** parcel_id → PARCEL, raised_by_owner_id → OWNER

---

## Table: AUDIT_LOG
**Description:** Automatically populated by database triggers. Records every INSERT, UPDATE,
and DELETE operation on critical tables (REGISTRATION, TRANSFER, DISPUTE, VALUATION).
Provides a complete, tamper-evident history of all changes.

| Column | Meaning | Required | Unique | Notes |
|--------|---------|----------|--------|-------|
| log_id | Unique identifier for the log entry | YES | YES | Primary Key. Auto-generated by sequence |
| table_name | Name of the table that was modified | YES | NO | e.g. REGISTRATION, TRANSFER |
| operation | Type of operation performed | YES | NO | Values: INSERT, UPDATE, DELETE |
| changed_by | Database user who performed the operation | YES | NO | Captured from USER system variable |
| change_date | Date and time of the change | YES | NO | Captured from SYSDATE |
| old_value | Previous value before change (for UPDATE/DELETE) | NO | NO | NULL for INSERT operations |
| new_value | New value after change (for INSERT/UPDATE) | NO | NO | NULL for DELETE operations |

**Primary Key:** log_id
**Foreign Keys:** None — this table is never updated or deleted once written.
**Populated by:** Triggers `trg_audit_registration`, `trg_audit_transfer`, `trg_audit_dispute`

---

## Entity Summary

| Table | Records (approx.) | PK | FKs |
|-------|-------------------|----|----|
| OWNER | 500 | owner_id | — |
| LOCATION | ~50 | location_id | — |
| PARCEL | 500 | parcel_id | owner_id, location_id |
| REGISTRATION | 500 | reg_id | parcel_id, owner_id |
| VALUATION | 500+ | val_id | parcel_id |
| TRANSFER | ~85 | transfer_id | parcel_id, from_owner_id, to_owner_id |
| DISPUTE | ~45 | dispute_id | parcel_id, raised_by_owner_id |
| AUDIT_LOG | grows over time | log_id | — |

---

## Relationships Summary

| Relationship | Type | Description |
|-------------|------|-------------|
| OWNER → PARCEL | One-to-Many | One owner can own many parcels |
| LOCATION → PARCEL | One-to-Many | One location can have many parcels |
| PARCEL → REGISTRATION | One-to-One (active) | One parcel has one active registration |
| PARCEL → VALUATION | One-to-Many | One parcel can have many valuations over time |
| PARCEL → TRANSFER | One-to-Many | One parcel can be transferred many times |
| PARCEL → DISPUTE | One-to-Many | One parcel can have many disputes |
| OWNER → TRANSFER (from) | One-to-Many | One owner can transfer many parcels |
| OWNER → TRANSFER (to) | One-to-Many | One owner can receive many parcels |
| OWNER → DISPUTE | One-to-Many | One owner can raise many disputes |
