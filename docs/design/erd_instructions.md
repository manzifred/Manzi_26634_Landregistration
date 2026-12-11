# ERD Instructions — Land Registration System
## Draw this in draw.io → export as erd.png

Go to https://app.diagrams.net/ and draw the following logical ERD in crow's-foot notation.

---

## Entities and Their Attributes

### OWNER
- **owner_id** (PK)
- full_name
- national_id (UNIQUE)
- dob
- phone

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

### AUDIT_LOG
- **log_id** (PK)
- table_name
- operation
- changed_by
- change_date
- old_value
- new_value

---

## Relationships to Draw (Crow's Foot Notation)

| From | To | Cardinality | Label |
|------|----|-------------|-------|
| OWNER | PARCEL | One(mandatory) to Many(optional) | owns |
| LOCATION | PARCEL | One(mandatory) to Many(optional) | located in |
| PARCEL | REGISTRATION | One(mandatory) to Many(optional) | registered as |
| OWNER | REGISTRATION | One(mandatory) to Many(optional) | registered by |
| PARCEL | VALUATION | One(mandatory) to Many(optional) | valued as |
| PARCEL | TRANSFER | One(mandatory) to Many(optional) | transferred via |
| OWNER | TRANSFER (from) | One(mandatory) to Many(optional) | transfers from |
| OWNER | TRANSFER (to) | One(mandatory) to Many(optional) | transfers to |
| PARCEL | DISPUTE | One(mandatory) to Many(optional) | disputed in |
| OWNER | DISPUTE | One(mandatory) to Many(optional) | raises |

---

## Tips for Drawing in draw.io

1. Use **Entity Relationship** shapes from the sidebar (search "ERD")
2. Use **crow's foot** connectors — right-click connector → Edit Connection → select crow's foot style
3. Mark PK columns in **bold**
4. Mark FK columns with *(FK)* label
5. Use different colors per entity group:
   - OWNER, LOCATION → Blue
   - PARCEL → Orange (central entity)
   - REGISTRATION, VALUATION, TRANSFER, DISPUTE → Green
   - AUDIT_LOG → Red
6. Export: File → Export As → PNG → save as `erd.png`
7. Upload `erd.png` to `docs/design/` folder on GitHub
