# Normalization — Land Registration System
## UNF → 1NF → 2NF → 3NF

**Student:** Manzi Fred | **ID:** 26634
**Course:** INSY 8311 – Database Development with PL/SQL

---

## Step 0 — The Raw Record (Unnormalized Form — UNF)

The raw data arrives as one wide CSV row per parcel. One row mixes owner details,
parcel details, registration details, valuation, transfer history, and dispute information
all together — a classic UNF wide table.

**UNF Table: LAND_RECORDS (sample — 5 rows)**

| parcel_id | owner_name | national_id | dob | phone | district | sector | cell | land_type | size_m2 | reg_date | reg_status | val_date | val_amount | assessed_by | transfer_date | prev_owner | transfer_reason | dispute_status | dispute_description |
|-----------|------------|-------------|-----|-------|----------|--------|------|-----------|---------|----------|------------|----------|------------|-------------|---------------|------------|-----------------|----------------|---------------------|
| P001 | Owner_001 | NID_001 | 1980-03-12 | +250780000001 | Nyarugenge | Nyarugenge | Kimisagara | Residential | 450 | 2019-01-15 | ACTIVE | 2020-06-01 | 12000000 | Assessor_A | | | | None | |
| P002 | Owner_002 | NID_002 | 1975-07-22 | +250780000002 | Gasabo | Remera | Remera | Agricultural | 2000 | 2018-05-10 | ACTIVE | 2019-08-15 | 5000000 | Assessor_B | 2021-03-01 | Owner_001 | Sale | None | |
| P003 | Owner_003 | NID_003 | 1990-11-05 | +250780000003 | Kicukiro | Niboye | Niboye | Commercial | 300 | 2020-03-22 | ACTIVE | 2021-07-10 | 25000000 | Assessor_A | | | | None | |
| P009 | Owner_009 | NID_009 | 1982-09-30 | +250780000009 | Kicukiro | Kinamba | Kinamba | Residential | 380 | 2020-11-18 | ACTIVE | 2021-10-22 | 10000000 | Assessor_A | 2023-01-10 | Owner_005 | Inheritance | None | |
| P010 | Owner_010 | NID_010 | 1978-01-07 | +250780000010 | Nyarugenge | Nyarugenge | Nyarugenge | Commercial | 600 | 2019-08-14 | ACTIVE | 2020-12-01 | 30000000 | Assessor_C | | | | None | |

**Problems in UNF:**
- One row holds multiple concerns: owner info + parcel info + registration + valuation + transfer + dispute
- transfer_date, prev_owner, transfer_reason are **repeating groups** — a parcel can have multiple transfers over time, but only the latest is stored here
- val_date and val_amount repeat — a parcel can have multiple valuations over time
- owner details (national_id, dob, phone) repeat wherever an owner has multiple parcels

---

## Step 1 — First Normal Form (1NF)

**Rule:** Remove repeating groups. Every column must hold one atomic (single) value.
Every row must be uniquely identifiable.

**What changed and why:**
The UNF table stores only the most recent transfer and valuation per parcel, hiding the fact
that a parcel can have multiple transfers and valuations over time. These are **repeating groups**.
We split them into separate flat tables. Each row now has a unique key.

**1NF Tables (5 real rows each):**

### LAND_RECORD_1NF (flattened — one row per parcel)
Key: parcel_id

| parcel_id | owner_name | national_id | dob | phone | district | sector | cell | land_type | size_m2 | reg_date | reg_status | dispute_status | dispute_description |
|-----------|------------|-------------|-----|-------|----------|--------|------|-----------|---------|----------|------------|----------------|---------------------|
| P001 | Owner_001 | NID_001 | 1980-03-12 | +250780000001 | Nyarugenge | Nyarugenge | Kimisagara | Residential | 450 | 2019-01-15 | ACTIVE | None | |
| P002 | Owner_002 | NID_002 | 1975-07-22 | +250780000002 | Gasabo | Remera | Remera | Agricultural | 2000 | 2018-05-10 | ACTIVE | None | |
| P003 | Owner_003 | NID_003 | 1990-11-05 | +250780000003 | Kicukiro | Niboye | Niboye | Commercial | 300 | 2020-03-22 | ACTIVE | None | |
| P009 | Owner_009 | NID_009 | 1982-09-30 | +250780000009 | Kicukiro | Kinamba | Kinamba | Residential | 380 | 2020-11-18 | ACTIVE | None | |
| P010 | Owner_010 | NID_010 | 1978-01-07 | +250780000010 | Nyarugenge | Nyarugenge | Nyarugenge | Commercial | 600 | 2019-08-14 | ACTIVE | None | |

### VALUATION_1NF (removed repeating valuation group)
Key: (parcel_id, val_date)

| parcel_id | val_date | val_amount | assessed_by |
|-----------|----------|------------|-------------|
| P001 | 2020-06-01 | 12000000 | Assessor_A |
| P002 | 2019-08-15 | 5000000 | Assessor_B |
| P003 | 2021-07-10 | 25000000 | Assessor_A |
| P009 | 2021-10-22 | 10000000 | Assessor_A |
| P010 | 2020-12-01 | 30000000 | Assessor_C |

### TRANSFER_1NF (removed repeating transfer group)
Key: (parcel_id, transfer_date)

| parcel_id | transfer_date | prev_owner | transfer_reason |
|-----------|--------------|------------|-----------------|
| P002 | 2021-03-01 | Owner_001 | Sale |
| P009 | 2023-01-10 | Owner_005 | Inheritance |
| P013 | 2022-06-15 | Owner_009 | Sale |
| P029 | 2022-09-14 | Owner_018 | Donation |
| P039 | 2023-07-05 | Owner_025 | Sale |

---

## Step 2 — Second Normal Form (2NF)

**Rule:** Remove partial dependencies. Every non-key column must depend on the
**whole** primary key, not just part of it.

**What changed and why:**
In LAND_RECORD_1NF, the key is parcel_id. Owner details (owner_name, national_id, dob, phone)
depend only on the **owner**, not on the parcel itself — that is a **partial dependency**.
One owner can own multiple parcels, so storing owner details in the parcel table causes
redundancy. We separate OWNER from PARCEL.

Similarly, in TRANSFER_1NF, prev_owner is just a name string, not a foreign key — it needs
to reference the OWNER table properly.

**2NF Tables (5 real rows each):**

### OWNER_2NF
Key: owner_id (derived from owner_name)

| owner_id | owner_name | national_id | dob | phone |
|----------|------------|-------------|-----|-------|
| O001 | Owner_001 | NID_001 | 1980-03-12 | +250780000001 |
| O002 | Owner_002 | NID_002 | 1975-07-22 | +250780000002 |
| O003 | Owner_003 | NID_003 | 1990-11-05 | +250780000003 |
| O009 | Owner_009 | NID_009 | 1982-09-30 | +250780000009 |
| O010 | Owner_010 | NID_010 | 1978-01-07 | +250780000010 |

**Partial dependency removed:** owner_name, national_id, dob, phone depended only on the owner,
not on the parcel. They move to OWNER table.

### PARCEL_2NF
Key: parcel_id | FK: owner_id

| parcel_id | owner_id | district | sector | cell | land_type | size_m2 | reg_date | reg_status |
|-----------|----------|----------|--------|------|-----------|---------|----------|------------|
| P001 | O001 | Nyarugenge | Nyarugenge | Kimisagara | Residential | 450 | 2019-01-15 | ACTIVE |
| P002 | O002 | Gasabo | Remera | Remera | Agricultural | 2000 | 2018-05-10 | ACTIVE |
| P003 | O003 | Kicukiro | Niboye | Niboye | Commercial | 300 | 2020-03-22 | ACTIVE |
| P009 | O009 | Kicukiro | Kinamba | Kinamba | Residential | 380 | 2020-11-18 | ACTIVE |
| P010 | O010 | Nyarugenge | Nyarugenge | Nyarugenge | Commercial | 600 | 2019-08-14 | ACTIVE |

### VALUATION_2NF (unchanged — already fully dependent on composite key)
Key: (parcel_id, val_date)

| parcel_id | val_date | val_amount | assessed_by |
|-----------|----------|------------|-------------|
| P001 | 2020-06-01 | 12000000 | Assessor_A |
| P002 | 2019-08-15 | 5000000 | Assessor_B |
| P003 | 2021-07-10 | 25000000 | Assessor_A |
| P009 | 2021-10-22 | 10000000 | Assessor_A |
| P010 | 2020-12-01 | 30000000 | Assessor_C |

### TRANSFER_2NF
Key: (parcel_id, transfer_date) | FK: parcel_id, from_owner_id, to_owner_id

| transfer_id | parcel_id | transfer_date | from_owner_id | to_owner_id | transfer_reason |
|-------------|-----------|--------------|---------------|-------------|-----------------|
| T001 | P002 | 2021-03-01 | O001 | O002 | Sale |
| T002 | P009 | 2023-01-10 | O005 | O009 | Inheritance |
| T003 | P013 | 2022-06-15 | O009 | O013 | Sale |
| T004 | P029 | 2022-09-14 | O018 | O029 | Donation |
| T005 | P039 | 2023-07-05 | O025 | O039 | Sale |

---

## Step 3 — Third Normal Form (3NF)

**Rule:** Remove transitive dependencies. Every non-key column must depend
**directly** on the primary key, not on another non-key column.

**What changed and why:**

**1. Location transitive dependency:**
In PARCEL_2NF, the columns sector and cell depend on district, not directly on parcel_id.
Specifically: cell → sector → district. This is a **transitive dependency**.
district, sector, cell move to a LOCATION table.

**2. Assessor transitive dependency:**
In VALUATION_2NF, assessed_by is just a name string. If we ever need assessor details
(phone, qualification), they would repeat across many valuations. This is a transitive
dependency: val_amount and assessed_by depend on the valuation, but assessor details
would depend on assessed_by. We create an ASSESSOR reference or keep assessed_by as
a simple VARCHAR (acceptable at logical level since assessor details are out of scope).

**3. Registration as a separate entity:**
reg_date and reg_status in PARCEL_2NF describe a registration event, not a parcel attribute.
A parcel could theoretically be deregistered and re-registered. We separate REGISTRATION.

**4. Dispute as a separate table:**
dispute_status and dispute_description were in the flat table. A parcel can have multiple
disputes over time — this is a **repeating group** that also contains a transitive dependency
on the dispute itself. DISPUTE becomes its own table.

**3NF Final Tables (5 real rows each):**

### OWNER (3NF)
Key: owner_id

| owner_id | full_name | national_id | dob | phone |
|----------|-----------|-------------|-----|-------|
| O001 | Owner_001 | NID_001 | 1980-03-12 | +250780000001 |
| O002 | Owner_002 | NID_002 | 1975-07-22 | +250780000002 |
| O003 | Owner_003 | NID_003 | 1990-11-05 | +250780000003 |
| O009 | Owner_009 | NID_009 | 1982-09-30 | +250780000009 |
| O010 | Owner_010 | NID_010 | 1978-01-07 | +250780000010 |

### LOCATION (3NF) — transitive dependency removed from PARCEL
Key: location_id

| location_id | district | sector | cell |
|-------------|----------|--------|------|
| L001 | Nyarugenge | Nyarugenge | Kimisagara |
| L002 | Gasabo | Remera | Remera |
| L003 | Kicukiro | Niboye | Niboye |
| L004 | Kicukiro | Kinamba | Kinamba |
| L005 | Nyarugenge | Nyarugenge | Nyarugenge |

**Transitive dependency removed:** sector and cell depended on district (cell → sector → district),
not directly on parcel_id. They move to LOCATION table.

### PARCEL (3NF)
Key: parcel_id | FK: owner_id, location_id

| parcel_id | owner_id | location_id | land_type | size_m2 |
|-----------|----------|-------------|-----------|---------|
| P001 | O001 | L001 | Residential | 450 |
| P002 | O002 | L002 | Agricultural | 2000 |
| P003 | O003 | L003 | Commercial | 300 |
| P009 | O009 | L004 | Residential | 380 |
| P010 | O010 | L005 | Commercial | 600 |

### REGISTRATION (3NF) — separated from PARCEL
Key: reg_id | FK: parcel_id, owner_id

| reg_id | parcel_id | owner_id | reg_date | reg_status |
|--------|-----------|----------|----------|------------|
| R001 | P001 | O001 | 2019-01-15 | ACTIVE |
| R002 | P002 | O002 | 2018-05-10 | ACTIVE |
| R003 | P003 | O003 | 2020-03-22 | ACTIVE |
| R009 | P009 | O009 | 2020-11-18 | ACTIVE |
| R010 | P010 | O010 | 2019-08-14 | ACTIVE |

**Transitive dependency removed:** reg_date and reg_status describe a registration event,
not a property of the parcel. They depend on reg_id, not parcel_id directly.

### VALUATION (3NF)
Key: val_id | FK: parcel_id

| val_id | parcel_id | val_date | val_amount | assessed_by |
|--------|-----------|----------|------------|-------------|
| V001 | P001 | 2020-06-01 | 12000000 | Assessor_A |
| V002 | P002 | 2019-08-15 | 5000000 | Assessor_B |
| V003 | P003 | 2021-07-10 | 25000000 | Assessor_A |
| V009 | P009 | 2021-10-22 | 10000000 | Assessor_A |
| V010 | P010 | 2020-12-01 | 30000000 | Assessor_C |

### TRANSFER (3NF)
Key: transfer_id | FK: parcel_id, from_owner_id, to_owner_id

| transfer_id | parcel_id | from_owner_id | to_owner_id | transfer_date | transfer_reason |
|-------------|-----------|---------------|-------------|--------------|-----------------|
| T001 | P002 | O001 | O002 | 2021-03-01 | Sale |
| T002 | P009 | O005 | O009 | 2023-01-10 | Inheritance |
| T003 | P013 | O009 | O013 | 2022-06-15 | Sale |
| T004 | P029 | O018 | O029 | 2022-09-14 | Donation |
| T005 | P039 | O025 | O039 | 2023-07-05 | Sale |

### DISPUTE (3NF)
Key: dispute_id | FK: parcel_id, raised_by_owner_id

| dispute_id | parcel_id | raised_by_owner_id | description | dispute_status | raised_date |
|------------|-----------|-------------------|-------------|----------------|-------------|
| D001 | P045 | O033 | Boundary dispute with neighbor | OPEN | 2023-05-10 |
| D002 | P021 | O012 | Overlapping parcel boundaries | RESOLVED | 2022-11-01 |
| D003 | P013 | O009 | Ownership claim after transfer | OPEN | 2023-02-14 |
| D004 | P032 | O028 | Disputed inheritance claim | RESOLVED | 2021-07-20 |
| D005 | P067 | O055 | Boundary dispute with neighbor | OPEN | 2024-01-08 |

### AUDIT_LOG (3NF — added for PL/SQL auditing in Phase VI)
Key: log_id

| log_id | table_name | operation | changed_by | change_date | old_value | new_value |
|--------|------------|-----------|------------|-------------|-----------|-----------|
| A001 | REGISTRATION | INSERT | land_officer_01 | 2019-01-15 | NULL | P001/ACTIVE |
| A002 | TRANSFER | INSERT | land_officer_02 | 2021-03-01 | Owner_001 | Owner_002 |
| A003 | REGISTRATION | UPDATE | land_officer_01 | 2022-06-15 | ACTIVE | INACTIVE |
| A004 | DISPUTE | INSERT | land_officer_03 | 2023-05-10 | NULL | P045/OPEN |
| A005 | VALUATION | INSERT | assessor_A | 2020-06-01 | NULL | 12000000 |

---

## Summary of Normalization Steps

| Step | Form | What Was Removed | Why |
|------|------|-----------------|-----|
| UNF → 1NF | First Normal Form | Repeating groups (transfers, valuations stored as single columns per row) | Each row must have one value per column; multiple transfers per parcel is a repeating group |
| 1NF → 2NF | Second Normal Form | Partial dependencies (owner details depending only on owner, not parcel) | In a table with composite key, every column must depend on the whole key |
| 2NF → 3NF | Third Normal Form | Transitive dependencies (cell → sector → district; reg_date/status describing event not parcel) | Every non-key column must depend directly on the primary key, not through another column |

---

## Field Mapping: Raw CSV → 3NF Tables

| Raw CSV Column | Target Table | Target Column | Type Conversion |
|----------------|-------------|---------------|-----------------|
| parcel_id | PARCEL | parcel_id | None (keep as VARCHAR) |
| owner_name | OWNER | full_name | None |
| national_id | OWNER | national_id | None |
| dob | OWNER | dob | TEXT → DATE (TO_DATE) |
| phone | OWNER | phone | None |
| district | LOCATION | district | None |
| sector | LOCATION | sector | None |
| cell | LOCATION | cell | None |
| land_type | PARCEL | land_type | None |
| size_m2 | PARCEL | size_m2 | TEXT → NUMBER |
| reg_date | REGISTRATION | reg_date | TEXT → DATE |
| reg_status | REGISTRATION | reg_status | None (add CHECK constraint) |
| val_date | VALUATION | val_date | TEXT → DATE |
| val_amount | VALUATION | val_amount | TEXT → NUMBER (remove commas) |
| assessed_by | VALUATION | assessed_by | None |
| transfer_date | TRANSFER | transfer_date | TEXT → DATE (NULL if blank) |
| prev_owner | TRANSFER | from_owner_id | TEXT → FK lookup in OWNER |
| transfer_reason | TRANSFER | transfer_reason | None |
| dispute_status | DISPUTE | dispute_status | None (add CHECK constraint) |
| dispute_description | DISPUTE | description | None |
