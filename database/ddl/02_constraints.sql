-- ============================================================
-- Script  : 02_constraints.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Show all constraint statuses, the FK decision table,
--           and test that each constraint type rejects bad data.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

-- ============================================================
-- SECTION 1: List all constraints and their status
-- ============================================================
SELECT
    constraint_name,
    constraint_type,
    table_name,
    status,
    validated,
    search_condition
FROM user_constraints
WHERE table_name IN (
    'OWNER','LOCATION','PARCEL','REGISTRATION',
    'VALUATION','TRANSFER','DISPUTE','AUDIT_LOG'
)
ORDER BY table_name, constraint_type;

-- ============================================================
-- SECTION 2: Foreign Key Decision Table
--
-- FK Name                  | Child        | Parent  | Rule
-- -------------------------+--------------+---------+-----------------
-- fk_parcel_owner          | PARCEL       | OWNER   | NO ACTION
--   Reason: cannot remove an owner who still holds parcels.
--
-- fk_parcel_location       | PARCEL       | LOCATION| NO ACTION
--   Reason: location records must stay as long as parcels exist.
--
-- fk_registration_parcel   | REGISTRATION | PARCEL  | ON DELETE CASCADE
--   Reason: a registration has no meaning without its parcel.
--
-- fk_registration_owner    | REGISTRATION | OWNER   | NO ACTION
--   Reason: registration history cannot be deleted.
--
-- fk_valuation_parcel      | VALUATION    | PARCEL  | ON DELETE CASCADE
--   Reason: valuation records belong to the parcel exclusively.
--
-- fk_transfer_parcel       | TRANSFER     | PARCEL  | ON DELETE CASCADE
--   Reason: transfer records are tied to parcel existence.
--
-- fk_transfer_from_owner   | TRANSFER     | OWNER   | NO ACTION
--   Reason: transfer history must never be lost.
--
-- fk_transfer_to_owner     | TRANSFER     | OWNER   | NO ACTION
--   Reason: transfer history must never be lost.
--
-- fk_dispute_parcel        | DISPUTE      | PARCEL  | ON DELETE CASCADE
--   Reason: if the parcel is removed the dispute goes with it.
--
-- fk_dispute_owner         | DISPUTE      | OWNER   | ON DELETE SET NULL
--   Reason: the dispute record stays even if the owner is gone.
-- ============================================================

-- ============================================================
-- SECTION 3: Constraint violation tests
-- Each statement below must be rejected by Oracle.
-- Run each one on its own and read the error message.
-- ============================================================

-- TEST 1: Primary key duplicate on OWNER
-- Expected: ORA-00001 unique constraint violated
INSERT INTO owner (owner_id, full_name, national_id, dob, phone)
VALUES ('O001', 'Duplicate Owner', 'NID_DUP01',
        TO_DATE('1990-01-01','YYYY-MM-DD'), '+250780000000');

-- TEST 2: NOT NULL violated on full_name
-- Expected: ORA-01400 cannot insert NULL
INSERT INTO owner (owner_id, full_name, national_id, dob, phone)
VALUES ('O_NULL', NULL, 'NID_NULL01',
        TO_DATE('1990-01-01','YYYY-MM-DD'), '+250780000001');

-- TEST 3: UNIQUE violated on national_id
-- Expected: ORA-00001 unique constraint (uq_owner_nid) violated
INSERT INTO owner (owner_id, full_name, national_id, dob, phone)
VALUES ('O_UQ', 'Another Person', 'NID_001',
        TO_DATE('1985-05-05','YYYY-MM-DD'), '+250780000002');

-- TEST 4: CHECK violated on land_type (value not in allowed list)
-- Expected: ORA-02290 check constraint (ck_parcel_type) violated
INSERT INTO parcel (parcel_id, owner_id, location_id, land_type, size_m2)
VALUES ('P_CK1', 'O001', 'L001', 'WAREHOUSE', 500);

-- TEST 5: CHECK violated on size_m2 (negative value)
-- Expected: ORA-02290 check constraint (ck_parcel_size) violated
INSERT INTO parcel (parcel_id, owner_id, location_id, land_type, size_m2)
VALUES ('P_CK2', 'O001', 'L001', 'Residential', -50);

-- TEST 6: Foreign key violated — parent owner does not exist
-- Expected: ORA-02291 integrity constraint (fk_parcel_owner) violated
INSERT INTO parcel (parcel_id, owner_id, location_id, land_type, size_m2)
VALUES ('P_FK1', 'O_GHOST', 'L001', 'Residential', 300);

-- TEST 7: CHECK violated on reg_status (not in allowed values)
-- Expected: ORA-02290 check constraint (ck_registration_status) violated
INSERT INTO registration (reg_id, parcel_id, owner_id, reg_date, reg_status)
VALUES ('R_CK1', 'P001', 'O001', SYSDATE, 'EXPIRED');

-- TEST 8: CHECK violated — same person as from and to owner
-- Expected: ORA-02290 check constraint (ck_transfer_owners) violated
INSERT INTO transfer (transfer_id, parcel_id, from_owner_id,
                      to_owner_id, transfer_date, transfer_reason)
VALUES ('T_CK1', 'P001', 'O001', 'O001', SYSDATE, 'Sale');

-- TEST 9: CHECK violated on val_amount (zero or negative)
-- Expected: ORA-02290 check constraint (ck_valuation_amount) violated
INSERT INTO valuation (val_id, parcel_id, val_date, val_amount, assessed_by)
VALUES ('V_CK1', 'P001', SYSDATE, -1000, 'Assessor_A');

-- TEST 10: DML on the READ ONLY view
-- Expected: ORA-42399 cannot perform a DML operation on a read-only view
INSERT INTO vw_active_registrations
    (reg_id, parcel_id, owner_id, reg_date, reg_status)
VALUES ('R_RO1', 'P001', 'O001', SYSDATE, 'ACTIVE');

-- ============================================================
-- SECTION 4: ON DELETE CASCADE demonstration
-- Delete a parcel and confirm that REGISTRATION and VALUATION
-- rows for that parcel are automatically removed.
-- ============================================================

-- Step 1: set up a parcel with children
INSERT INTO owner VALUES
    ('O_CAS','Cascade Test','NID_CAS01',
     TO_DATE('1990-01-01','YYYY-MM-DD'),'+250780000099',NULL,SYSDATE);
INSERT INTO location VALUES
    ('L_CAS','CascadeDistrict','CascadeSector','CascadeCell');
INSERT INTO parcel VALUES
    ('P_CAS','O_CAS','L_CAS','Residential',400,SYSDATE);
INSERT INTO registration VALUES
    ('R_CAS','P_CAS','O_CAS',SYSDATE,'ACTIVE',SYSDATE);
INSERT INTO valuation VALUES
    ('V_CAS','P_CAS',SYSDATE,8000000,'Assessor_A',SYSDATE);
COMMIT;

-- Step 2: count children before delete (should be 1 each)
SELECT 'REGISTRATION' AS child_table, COUNT(*) AS cnt
FROM registration WHERE parcel_id = 'P_CAS'
UNION ALL
SELECT 'VALUATION', COUNT(*)
FROM valuation WHERE parcel_id = 'P_CAS';

-- Step 3: delete the parent parcel
DELETE FROM parcel WHERE parcel_id = 'P_CAS';
COMMIT;

-- Step 4: count again — both must be 0 (cascade worked)
SELECT 'REGISTRATION' AS child_table, COUNT(*) AS cnt
FROM registration WHERE parcel_id = 'P_CAS'
UNION ALL
SELECT 'VALUATION', COUNT(*)
FROM valuation WHERE parcel_id = 'P_CAS';

-- Clean up
DELETE FROM owner WHERE owner_id = 'O_CAS';
DELETE FROM location WHERE location_id = 'L_CAS';
COMMIT;

-- ============================================================
-- SECTION 5: ON DELETE SET NULL demonstration
-- Delete an owner and confirm that raised_by_owner_id in DISPUTE
-- becomes NULL while the dispute row itself stays.
-- (Full walkthrough is in 09_cascade_tests.sql)
-- ============================================================

-- ============================================================
-- SECTION 6: ON UPDATE CASCADE — not supported in Oracle
--
-- Oracle does not support ON UPDATE CASCADE on foreign keys.
-- In practice this is not a problem here because all primary keys
-- use generated identifiers (O001, P001, identity columns)
-- that are never updated after creation.
-- If a PK did need to change, the correct Oracle approach is:
--   1. Disable FK constraints on child tables temporarily.
--   2. Update the PK in the parent table.
--   3. Update the matching FK values in each child table.
--   4. Re-enable and validate the FK constraints.
-- Using surrogate keys avoids this situation entirely.
-- ============================================================
