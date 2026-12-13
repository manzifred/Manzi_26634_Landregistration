# Data Pipeline Diagram Instructions

Draw this diagram in draw.io and save it as `data_pipeline.png` in this folder.

## Stages to show (left to right):

1. DATA SOURCE
   - Box: land_records.csv (500 rows, 20 columns)
   - Label: RNRA structure, anonymised, CC0 licence

2. QUALITY CHECK
   - Box: dataset_card.md
   - Label: 10 issues found — blank transfers, text dates, comma amounts

3. NORMALIZATION
   - Box: UNF → 1NF → 2NF → 3NF
   - Label: 8 tables, ERD in docs/design/erd.png

4. PDB CREATION
   - Box: man_26634_fred_landregistration_db
   - Label: 3 tablespaces — data, idx, temp

5. CLEANING AND LOADING
   - Box: stg_land_records → 7 production tables
   - Label: 500 owners, 500 parcels, 500 registrations, 500 valuations, 100 transfers, 200 disputes

6. BUSINESS LOGIC
   - Box: land_pkg package
   - Label: register_parcel, transfer_ownership, get_parcel_value, cursors, window functions

7. RULES AND AUDITING
   - Box: 5 compound triggers + access_audit_log
   - Label: weekday/holiday blocks, denied attempts logged

8. INNOVATION
   - Box: Oracle APEX
   - Label: live dashboard + registration form connected to PDB

9. FINAL RESULTS
   - Box: Land officer sees
   - Label: registration reports, transfer history, dispute list, audit log

## Tips
- Use arrows between each stage
- Color code: blue = data, orange = Oracle objects, green = results
- Save as PNG → upload to this folder as data_pipeline.png
- This diagram goes on slide 9 of the presentation
