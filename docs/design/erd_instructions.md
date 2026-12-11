# ERD Instructions — Land Registration System

**Student:** Manzi Fred | **ID:** 26634
**Tool:** draw.io (https://app.diagrams.net)
**Output file:** docs/design/erd.png

---

## Entities and attributes

### OWNER
- **owner_id** (PK)
- full_name
- national_id (UQ)
- dob
- phone
- email

### LOCATION
- **location_id** (PK)
- district
- sector
- cell

### PARCEL
- **parcel_id** (PK)
- owner_id (FK)
- location_id (FK)
- land_type
- size_m2

### REGISTRATION
- **reg_id** (PK)
- parcel_id (FK)
- owner_id (FK)
- reg_date
- reg_status

### VALUATION
- **val_id** (PK)
- parcel_id (FK)
- val_date
- val_amount
- assessed_by

### TRANSFER
- **transfer_id** (PK)
- parcel_id (FK)
- from_owner_id (FK → OWNER)
- to_owner_id (FK → OWNER)
- transfer_date
- transfer_reason

### DISPUTE
- **dispute_id** (PK)
- parcel_id (FK)
- raised_by_owner_id (FK → OWNER)
- description
- dispute_status
- raised_date
- resolved_date

### AUDIT_LOG
- **log_id** (PK, identity)
- table_name
- operation
- changed_by
- change_date
- record_id
- old_value
- new_value

---

## Relationships (crow's foot notation)

| From | To | Cardinality | Delete rule | Label |
|------|----|-------------|-------------|-------|
| OWNER | PARCEL | One mandatory → Many optional | NO ACTION | owns |
| LOCATION | PARCEL | One mandatory → Many optional | NO ACTION | located in |
| PARCEL | REGISTRATION | One mandatory → Many optional | ON DELETE CASCADE | registered as |
| OWNER | REGISTRATION | One mandatory → Many optional | NO ACTION | registered by |
| PARCEL | VALUATION | One mandatory → Many optional | ON DELETE CASCADE | valued as |
| PARCEL | TRANSFER | One mandatory → Many optional | ON DELETE CASCADE | transferred via |
| OWNER | TRANSFER (from) | One mandatory → Many optional | NO ACTION | transfers from |
| OWNER | TRANSFER (to) | One mandatory → Many optional | NO ACTION | transfers to |
| PARCEL | DISPUTE | One mandatory → Many optional | ON DELETE CASCADE | disputed in |
| OWNER | DISPUTE | One optional → Many optional | ON DELETE SET NULL | raises |

---

## Drawing steps in draw.io

1. Open https://app.diagrams.net and start a blank diagram.
2. Search "ERD" in the shape panel on the left and use the Entity Relationship shapes.
3. Use crow's foot connectors — right-click a connector → Edit Connection → select crow's foot style.
4. Mark PK columns in **bold**. Mark FK columns with *(FK)*.
5. Label each relationship line with the delete rule from the table above.
6. Colour coding to make the diagram easier to read:
   - OWNER, LOCATION → blue (parent/reference tables)
   - PARCEL → orange (central entity)
   - REGISTRATION, VALUATION, TRANSFER, DISPUTE → green (child tables)
   - AUDIT_LOG → red (append-only log)
7. Export: File → Export As → PNG → save as `erd.png`.
8. Place `erd.png` in the `docs/design/` folder.
