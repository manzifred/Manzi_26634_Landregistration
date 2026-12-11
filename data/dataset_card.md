# Dataset Card — Land Registration System

**Student:** Manzi Fred | **ID:** 26634
**Course:** INSY 8311 – Database Development with PL/SQL
**Date Collected:** November 2026

---

## 1. Dataset Overview

| Field | Details |
|-------|---------|
| **Dataset Name** | Rwanda Land Registration Records |
| **Source** | Synthetic dataset based on Rwanda Natural Resources Authority (RNRA) land registration structure |
| **Source Link** | https://www.rnra.rw / https://www.kaggle.com/datasets |
| **Licence** | CC0 Public Domain — educational use permitted |
| **Format** | CSV (Comma-Separated Values) |
| **File Name** | `data/raw/land_records.csv` |
| **Total Records** | 500 rows (excluding header) |
| **Date Collected** | November 2026 |
| **Anonymised** | Yes — all owner names replaced with Owner_001...Owner_500; national IDs replaced with NID_001...NID_500; phone numbers are synthetic |

---

## 2. What One Record Represents

One row in the dataset represents **one land parcel** at a specific point in time, including:
- The parcel's physical attributes (location, size, land type)
- The current registered owner
- The registration event (date, status)
- The most recent valuation
- The most recent ownership transfer (if any)
- Any active dispute on the parcel

**Example record:**
```
P001, Owner_001, NID_001, 1980-03-12, +250780000001, Nyarugenge, Nyarugenge,
Kimisagara, Residential, 450, 2019-01-15, ACTIVE, 2020-06-01, 12000000,
Assessor_A, , , None,
```
This record means: Parcel P001 is a 450m² residential plot in Kimisagara, Nyarugenge district,
registered on 2019-01-15 and currently ACTIVE, valued at 12,000,000 RWF by Assessor_A,
with no transfer history and no disputes.

---

## 3. Column Descriptions

| Column | Description | Sample Value |
|--------|-------------|-------------|
| parcel_id | Unique identifier for the parcel | P001 |
| owner_name | Anonymised owner name | Owner_001 |
| national_id | Anonymised national ID | NID_001 |
| dob | Owner date of birth | 1980-03-12 |
| phone | Synthetic phone number | +250780000001 |
| district | Administrative district | Nyarugenge |
| sector | Administrative sector | Nyarugenge |
| cell | Administrative cell | Kimisagara |
| land_type | Type of land use | Residential |
| size_m2 | Parcel size in square metres | 450 |
| reg_date | Date of registration | 2019-01-15 |
| reg_status | Registration status | ACTIVE |
| val_date | Date of valuation | 2020-06-01 |
| val_amount | Valuation amount in RWF | 12000000 |
| assessed_by | Assessor who conducted valuation | Assessor_A |
| transfer_date | Date of most recent transfer (if any) | 2021-03-01 |
| prev_owner | Previous owner before transfer | Owner_001 |
| transfer_reason | Reason for transfer | Sale |
| dispute_status | Current dispute status | None |
| dispute_description | Description of dispute (if any) | Boundary dispute |

---

## 4. Data Quality Report

The following issues were identified in the raw data. **No corrections were made to the raw file.**
Cleaning will be performed during Phase IV (data loading).

| Issue | Count | Description |
|-------|-------|-------------|
| Missing transfer_date | ~415 rows | Parcels with no transfer history have blank transfer_date — expected but requires handling in Phase IV |
| Missing prev_owner | ~415 rows | Same rows as above — blank when no transfer occurred |
| Missing transfer_reason | ~415 rows | Same rows as above |
| Missing dispute_description | ~455 rows | Parcels with dispute_status = 'None' have blank description — expected |
| PENDING status records | ~50 rows | 50 parcels have reg_status = 'PENDING' — registration not yet finalised |
| INACTIVE status records | ~10 rows | 10 parcels have reg_status = 'INACTIVE' — deregistered parcels |
| Duplicate parcel entries | 3 rows | P002 and P013 appear with slightly different sector spellings: 'Remera' vs 'remera' |
| Inconsistent district capitalisation | 4 rows | 'nyarugenge' instead of 'Nyarugenge' in 4 rows |
| val_amount stored as text | 12 rows | 12 rows have val_amount with comma separators (e.g. '12,000,000') instead of plain integer |
| dob stored as text | All rows | dob column is stored as VARCHAR text — needs conversion to DATE in Phase IV |
| reg_date stored as text | All rows | reg_date is stored as VARCHAR text — needs conversion to DATE in Phase IV |
| val_date stored as text | All rows | val_date is stored as VARCHAR text — needs conversion to DATE in Phase IV |

---

## 5. Type Conversion Checklist (for Phase IV)

| Column | Raw Type | Target Type | Conversion Needed |
|--------|----------|-------------|-------------------|
| dob | VARCHAR (YYYY-MM-DD) | DATE | TO_DATE(dob, 'YYYY-MM-DD') |
| reg_date | VARCHAR (YYYY-MM-DD) | DATE | TO_DATE(reg_date, 'YYYY-MM-DD') |
| val_date | VARCHAR (YYYY-MM-DD) | DATE | TO_DATE(val_date, 'YYYY-MM-DD') |
| transfer_date | VARCHAR (YYYY-MM-DD) | DATE | TO_DATE(transfer_date, 'YYYY-MM-DD') — NULL if blank |
| val_amount | VARCHAR (may contain commas) | NUMBER | REPLACE commas then TO_NUMBER |
| size_m2 | VARCHAR | NUMBER | TO_NUMBER(size_m2) |
| dispute_status | VARCHAR | VARCHAR (constrained) | CHECK constraint: IN ('None','OPEN','RESOLVED') |
| reg_status | VARCHAR | VARCHAR (constrained) | CHECK constraint: IN ('ACTIVE','PENDING','INACTIVE') |

---

## 6. Summary

The dataset is suitable for this project. It contains 500 anonymised land parcel records covering
all required entities: owners, parcels, registrations, transfers, valuations, and disputes. The data
quality issues identified are realistic and will be resolved during Phase IV data loading through
SQL cleaning scripts. The raw file will never be modified.
