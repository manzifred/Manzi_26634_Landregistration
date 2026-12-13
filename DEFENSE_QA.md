# Defense Q&A — Land Registration System
# Manzi Fred | ID: 26634 | INSY 8311

---

## PHASE 0 — Research and Proposal

**Q: What problem does your project solve?**  
Land registration in Rwanda still uses paper records and disconnected digital tools. This causes duplicate registrations, fraudulent transfers, unresolved boundary disputes and slow processing. My system solves this by centralising all land data in a single Oracle database with PL/SQL automation that enforces business rules at the database level.

**Q: Why did you choose this topic?**  
Land is the most valuable asset for most Rwandan families. The RNRA reported that over 10.4 million parcels are registered but disputes remain high due to poor record management. This is a real problem with a measurable impact.

**Q: What data source did you use?**  
A 500-record CSV dataset based on the Rwanda Natural Resources Authority land registration structure. The data was anonymised — owner names replaced with Owner_001 to Owner_500, national IDs with NID_001 and so on. The licence is CC0 which allows educational use.

**Q: What is your innovation?**  
An HTML dashboard connected to the Oracle PDB that lets land officers view parcels, registrations, transfers, disputes and the audit log. A registration form calls the register_parcel PL/SQL procedure. All business rules stay in PL/SQL — the dashboard only displays and inputs data.

---

## PHASE 1 — Business Process

**Q: Explain your business process diagram.**  
The process starts when an applicant submits a registration form with supporting documents. A Land Registration Officer checks the documents. If incomplete, the applicant is sent back to resubmit. If complete, the system checks for duplicate registrations. If a duplicate is found, the application is rejected. Otherwise, a surveyor verifies the parcel boundaries. After survey approval, the District Office gives final authorisation and the system inserts records into PARCEL, REGISTRATION and OWNER, then a trigger writes to the audit log.

**Q: Who are the actors in your process?**  
Five actors: Applicant, Land Registration Officer, Surveyor, District Land Office, and the Oracle database system.

**Q: What are the key decisions?**  
Three decision points: Are documents complete? Is there a duplicate registration? Does an open dispute exist on the parcel before a transfer?

**Q: What CRUD operations happen in your process?**  
CREATE when registering a parcel and when logging to audit. READ when checking for duplicates and disputes. UPDATE when changing registration status after a transfer.

---

## PHASE 2 — Normalization and Design

**Q: What is normalization and why did you do it?**  
Normalization is the process of organizing data to reduce redundancy and dependency. I normalised from UNF (one wide flat table) through 3NF (eight related tables) so that every piece of data is stored once, in the right place, without transitive dependencies.

**Q: Explain your normalization steps.**  
- UNF: One wide CSV row mixing owner, parcel, valuation, transfer and dispute data  
- 1NF: Removed repeating groups — transfers and valuations became separate rows  
- 2NF: Removed partial dependencies — owner details depended only on the owner, not the parcel, so OWNER became its own table  
- 3NF: Removed transitive dependencies — district, sector and cell depend on each other (cell depends on sector, sector depends on district), not directly on parcel_id, so LOCATION became its own table

**Q: Why is LOCATION a separate table?**  
In 3NF, every non-key column must depend directly on the primary key. In the parcel table, the cell column depends on sector, and sector depends on district — this is a transitive dependency. I removed it by creating a LOCATION table with location_id as the primary key.

**Q: How many tables and what are they?**  
Eight tables: OWNER, LOCATION, PARCEL, REGISTRATION, TRANSFER, VALUATION, DISPUTE and AUDIT_LOG.

**Q: What is a foreign key and give an example from your design?**  
A foreign key is a column in one table that references the primary key of another table. In my PARCEL table, owner_id is a foreign key that references owner_id in the OWNER table. This ensures every parcel belongs to a real owner.

**Q: What is the difference between ON DELETE CASCADE and ON DELETE SET NULL?**  
CASCADE means when the parent row is deleted, all child rows are deleted automatically. I used this on REGISTRATION, VALUATION, TRANSFER and DISPUTE referencing PARCEL — if a parcel is deleted, all its records go with it. SET NULL means when the parent is deleted, the foreign key column in the child is set to NULL. I used this on DISPUTE.raised_by_owner_id — if an owner is removed, the dispute record stays but with no owner linked.

---

## PHASE 3 — Database Creation

**Q: What is a PDB?**  
A Pluggable Database. Oracle 21c uses a Container Database (CDB) that can hold multiple independent PDBs. Each PDB has its own tables, users and tablespaces but shares the CDB's memory and background processes. My PDB is called man_26634_fred_landregistration_db.

**Q: What is the naming convention for your PDB?**  
The format is: group_studentID_firstname_projectname_db. Mine is man_26634_fred_landregistration_db.

**Q: What three tablespaces did you create and why?**  
- landregistration_data: stores all table data, 100MB initial  
- landregistration_idx: stores all indexes separately for performance, 50MB initial  
- landregistration_temp: used for sorting and temporary operations, 50MB initial  

Separating data and indexes is a best practice — it allows independent sizing and prevents index growth from filling the data tablespace.

**Q: What is ARCHIVELOG mode?**  
ARCHIVELOG mode means Oracle saves copies of all redo log files before overwriting them. This allows point-in-time recovery after a failure. It is a CDB-level setting — a PDB cannot change it alone. My database is in NOARCHIVELOG mode because it is a lab environment.

**Q: What is EM Express?**  
Oracle Enterprise Manager Express is a browser-based administration tool bundled with Oracle. I accessed it at https://localhost:5534/em. The port 5534 was derived from my student ID (last two digits: 34).

---

## PHASE 4 — Tables and Data Loading

**Q: What constraints did you use?**  
- PRIMARY KEY on every table's ID column  
- FOREIGN KEY linking child tables to parents  
- NOT NULL on required columns like full_name, parcel_id, reg_date  
- UNIQUE on national_id in OWNER and on the district/sector/cell combination in LOCATION  
- CHECK on land_type (must be Residential, Agricultural, Commercial or Industrial), on size_m2 (must be > 0), on reg_status (must be ACTIVE, PENDING or INACTIVE)

**Q: Why can't you use SYSDATE in a CHECK constraint in Oracle?**  
Oracle does not allow dynamic expressions like SYSDATE in CHECK constraints because constraints are evaluated at the time of INSERT or UPDATE, but SYSDATE changes constantly. Oracle cannot guarantee a consistent check. I replaced it with a static date literal like DATE '2026-12-31'.

**Q: What is a staging table and why did you use one?**  
A staging table (stg_land_records) is a temporary table with all columns as VARCHAR2 that accepts the raw CSV data without any type checking. I loaded the raw data there first, cleaned it — fixing date formats, removing commas from numbers, standardising capitalisation — and then loaded the clean data into the production tables. This protects the raw file from modification and makes the cleaning process transparent.

**Q: How did you load data?**  
I used SQL Developer's Import Wizard to load the CSV into the staging table. Then I ran six cleaning UPDATE statements to fix quality issues. Then I ran INSERT INTO...SELECT statements to load from staging into each production table in parent-first order: OWNER and LOCATION first, then PARCEL, then REGISTRATION, VALUATION, TRANSFER and DISPUTE.

**Q: What is a view and what views did you create?**  
A view is a stored SQL query that acts like a table. I created four views:  
- vw_parcel_full_details: joins all 6 tables into one readable result  
- vw_registration_summary: GROUP BY district and land type  
- vw_active_registrations: filtered to ACTIVE registrations only, WITH READ ONLY  
- vw_transfer_history: shows transfer history with owner names

**Q: What does WITH READ ONLY do on a view?**  
It prevents any INSERT, UPDATE or DELETE through that view. If you try to insert through vw_active_registrations you get ORA-42399. I used it on the reporting view that land officers use — they should only read data through it, not modify it.

---

## PHASE 5 — PL/SQL Development

**Q: Explain the register_parcel procedure.**  
It takes parcel_id, owner_id, location_id, land_type and size_m2 as parameters. It first validates that size is greater than 0. Then it checks the OWNER table to confirm the owner exists. Then it checks the LOCATION table. Then it checks PARCEL to make sure no duplicate exists. If all checks pass, it inserts into PARCEL and creates an ACTIVE record in REGISTRATION. If any check fails, it raises a custom application error with a meaningful message and rolls back.

**Q: Explain transfer_ownership.**  
It checks that from_owner and to_owner are not the same person. It checks the parcel exists. It checks the from_owner actually owns the parcel. It checks the to_owner exists. Most importantly, it queries the DISPUTE table — if any OPEN dispute exists on the parcel, the transfer is blocked with error ORA-20013. If all checks pass, it inserts into TRANSFER, updates PARCEL.owner_id and updates REGISTRATION.owner_id.

**Q: What is a function and how is it different from a procedure?**  
A function returns a value and can be used inside a SQL query. A procedure performs an action but does not return a value directly. For example, get_parcel_value(p_parcel_id) returns a NUMBER that I can use in a SELECT statement. register_parcel is a procedure — it performs the registration but you cannot put it in a SELECT.

**Q: What is a package?**  
A package groups related procedures and functions into one unit. My package land_pkg has a specification (the interface — what is public) and a body (the implementation). This makes deployment cleaner and allows the package to maintain state across calls within a session.

**Q: Explain one of your cursors.**  
The disputed parcels cursor loops through all records in the DISPUTE table where dispute_status = 'OPEN'. For each dispute it prints the dispute ID, parcel ID, land type, size, owner name, district and description. At the end it prints a total count. This gives land officers a formatted report of all active disputes without needing to write SQL.

**Q: What is an explicit cursor vs an implicit cursor?**  
An explicit cursor is declared by the programmer using CURSOR c_name IS SELECT... It gives full control — you open it, fetch rows, check %NOTFOUND, and close it. An implicit cursor is created automatically by Oracle for every SELECT INTO or DML statement. The cursor FOR loop I used for transfer history is implicit — Oracle handles the open and close automatically.

---

## PHASE 6 — Triggers and Security

**Q: What is a compound trigger and why did you use it instead of a simple trigger?**  
A compound trigger combines multiple timing points (BEFORE STATEMENT, BEFORE EACH ROW, AFTER EACH ROW, AFTER STATEMENT) in one trigger body. I used it because I needed to block DML at the row level but write to the audit log at the statement level. A simple BEFORE ROW trigger cannot insert into another table in the same transaction without risking ORA-04091 (mutating table error). The compound trigger separates the check from the audit log write, so the DENIED entry is committed even when the DML is rolled back.

**Q: How does your restriction rule work?**  
The function is_restricted_day checks two things: whether today is a Sunday (using TO_CHAR(SYSDATE,'DY') = 'SUN'), and whether today appears in the HOLIDAYS table. If either is true, the function returns TRUE and the trigger raises ORA-20100 with a message like "INSERT on PARCEL denied: SUN 13-DEC-2026 is a weekday or public holiday."

**Q: What is the ACCESS_AUDIT_LOG table?**  
It records every denied DML attempt automatically. Each row has the database user, timestamp, table name, operation (INSERT/UPDATE/DELETE), result (DENIED) and the full reason from the trigger. It is append-only — no UPDATE or DELETE is permitted on it. This creates a tamper-evident security trail.

**Q: How did you demonstrate SQL injection protection?**  
I created two procedures — search_parcel_unsafe uses string concatenation to build the WHERE clause dynamically. When I passed the string "Residential' OR '1'='1" it returned 501 rows — exposing all data. The safe version uses a bind variable (:land_type) so Oracle treats the input as a data value, not SQL syntax. The same injection string returned 0 rows.

**Q: What roles did you create?**  
Two roles: land_read_role with SELECT on all tables and views, assigned to the land_viewer user. land_write_role with SELECT plus INSERT and UPDATE on operational tables, assigned to land_officer. Neither role has DELETE privileges. Neither can touch the audit log.

**Q: How many triggers are in your system?**  
Five compound triggers, one per operational table: trg_restrict_parcel, trg_restrict_registration, trg_restrict_transfer, trg_restrict_valuation, trg_restrict_dispute.

---

## PHASE 7 — Innovation and Presentation

**Q: What is your innovation?**  
An HTML dashboard (innovation/dashboard/index.html) with five pages: Dashboard (stat cards and bar charts), Parcels (data table), Register Parcel (form that simulates calling register_parcel), Transfers, Disputes, and Audit Log. The register form has a "Test: Try Sunday Insert" button that fires and shows the exact trigger error message. This demonstrates the security live.

**Q: Why did you choose HTML instead of Oracle APEX?**  
Oracle APEX requires the APEX runtime to be installed on the Oracle server and a workspace to be configured. For the demo I built the HTML dashboard to show the interface and data. The business logic demonstrated (trigger blocking, error messages, audit log) is all real and runs on the live Oracle PDB.

**Q: What errors did you encounter and how did you fix them?**  
- ORA-02436: SYSDATE not allowed in CHECK constraint — fixed by using a static date literal DATE '2026-12-31'  
- ORA-01799: outer join with subquery not allowed — fixed by rewriting the subquery as an inline view in the FROM clause  
- ORA-12899: value too large for column — REG_ID was VARCHAR2(10) but the timestamp format produced 14 characters — fixed with ALTER TABLE...MODIFY to VARCHAR2(20)  
- ORA-00911: invalid character — caused by smart quotes copied from chat tools — fixed by typing SQL directly in SQL Developer

**Q: Describe your data pipeline.**  
Nine stages: raw CSV source → quality check and cleaning → normalization to 3NF → PDB creation → staging and loading → PL/SQL procedures and functions → compound triggers and audit → HTML dashboard → final reports for land officers.

---

## GENERAL ORACLE QUESTIONS

**Q: What is the difference between COMMIT, ROLLBACK and SAVEPOINT?**  
COMMIT makes all changes permanent. ROLLBACK undoes all changes back to the last COMMIT. SAVEPOINT creates a marker within a transaction so you can ROLLBACK TO SAVEPOINT without undoing everything.

**Q: What is DBMS_OUTPUT.PUT_LINE?**  
It writes text to the output buffer which SQL Developer shows in the Script Output panel when SERVEROUTPUT is ON. I used it to show procedure results during testing.

**Q: What is the difference between VARCHAR2 and CHAR?**  
CHAR is fixed length — if you define CHAR(10) and store 'ABC', Oracle pads it to 'ABC       ' with spaces. VARCHAR2 is variable length — it stores only the characters you give it. I used VARCHAR2 everywhere because land data has variable length names and IDs.

**Q: What is a sequence and did you use one?**  
A sequence is a database object that generates unique numbers. For the AUDIT_LOG table I used GENERATED ALWAYS AS IDENTITY which is Oracle's built-in sequence attached to a column. This auto-increments the log_id for every row inserted.

**Q: What is the difference between a primary key and a unique constraint?**  
A primary key enforces uniqueness AND disallows NULL. A unique constraint enforces uniqueness but allows one NULL. In OWNER, owner_id is the primary key (not null, unique) and national_id has a unique constraint (must be unique but theoretically could accept NULL if owner had no ID, though I added NOT NULL separately).

**Q: What does FETCH FIRST n ROWS ONLY do?**  
It limits the result set to the first n rows. It is Oracle 12c+ syntax equivalent to ROWNUM <= n but cleaner. I used it in view queries to limit output during testing.

**Q: What is an index and why did you create them on foreign key columns?**  
An index speeds up data retrieval by creating a sorted lookup structure. Oracle automatically creates indexes on primary key and unique columns. It does NOT automatically index foreign key columns. If you delete a parent row, Oracle must scan the entire child table to check for child rows. Without an index on the FK column this causes full table scans and can lock the parent table. I created 16 indexes — one on each FK column — to prevent this.
