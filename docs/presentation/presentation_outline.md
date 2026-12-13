# Presentation Outline — Land Registration System
# File to name: GrpA_26634_Fred_LandRegistration_presentation.pptx

---

## Slide 1 — Title
- Land Registration System
- Manzi Fred | ID: 26634 | Group A
- INSY 8311 — Database Development with PL/SQL
- Instructor: Eric Maniraguha
- GitHub: https://github.com/manzifred/Manzi_26634_Landregistration
- PDB: man_26634_fred_landregistration_db

---

## Slide 2 — Problem
- Rwanda has 10.4 million registered parcels (RNRA, 2023)
- Paper records cause duplicate registrations and fraudulent transfers
- No single system for registration, transfer, dispute and audit
- Who is affected: citizens, land officers, district courts

---

## Slide 3 — Solution and Objectives
- Oracle 21c database with PL/SQL automation
- 8 tables in 3NF, 500+ real records loaded
- Main objective: automate and secure land registration end-to-end
- Specific: procedures for registration and transfer, triggers for restriction, audit log for every change

---

## Slide 4 — Data and Database Design
- Dataset: 500 records, 20 columns, based on RNRA structure
- Normalised from UNF through 3NF — 8 tables produced
- Show ERD image
- Key tables: OWNER, PARCEL, REGISTRATION, TRANSFER, VALUATION, DISPUTE, AUDIT_LOG

---

## Slide 5 — Business Process
- Show the swimlane diagram from docs/business_process/
- 5 actors: Applicant, Officer, Surveyor, District Office, System
- Key decisions: documents complete? duplicate found? dispute exists?

---

## Slide 6 — PL/SQL Approach
- register_parcel: validates owner, location, size — inserts PARCEL and REGISTRATION
- transfer_ownership: checks for open disputes before allowing the transfer
- get_parcel_value: returns latest valuation using MAX(val_date)
- land_pkg: packages all 5 procedures and 3 functions in one unit
- Cursors: disputed parcels report, district report, transfer history

---

## Slide 7 — Triggers, Security and Auditing
- 5 compound triggers block INSERT, UPDATE, DELETE on weekdays and public holidays
- Every blocked attempt is logged in ACCESS_AUDIT_LOG with user, table, operation and reason
- land_read_role and land_write_role control what users can do
- search_parcel_safe uses bind variables — injection attempt returns 0 rows vs 501 for unsafe version
- SHOW LIVE: insert on Sunday → trigger blocks it → audit log shows the DENIED entry

---

## Slide 8 — Innovation (Live Demo)
- Tool: Oracle APEX
- Switch to browser → show dashboard with district totals and open disputes
- Submit a registration form → show new parcel in PARCEL table
- Try insert on Sunday → trigger fires → APEX shows error from trigger

---

## Slide 9 — Data Pipeline
- Show data_pipeline.png
- Walk through each stage: source → quality → normalization → PDB → loading → PL/SQL → triggers → APEX → results

---

## Slide 10 — Conclusion and Future Work
Challenges faced:
- ORA-02436: SYSDATE not allowed in CHECK — used DATE literals instead
- ORA-01799: outer join with subquery — rewrote using inline view
- ORA-12899: VARCHAR2(10) too short for timestamp IDs — extended to VARCHAR2(20)
- Smart quotes from copy-paste caused ORA-00911 — always typed SQL directly

Future improvements:
- Connect to Rwanda national ID API for real owner verification
- Add DBMS_SCHEDULER for monthly valuation alert emails
- Mobile APEX interface for field surveyors
- Oracle Machine Learning for land value trend prediction by district
