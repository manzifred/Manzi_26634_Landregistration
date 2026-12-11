-- =============================================================================
-- Script   : 02_constraints.sql
-- Project  : Land Registration System
-- Student  : Manzi Fred
-- ID       : 26634
-- Group    : A
-- Purpose  : Verify all constraints, show FK decision table, test violations
-- Run as   : fred_admin connected to man_26634_fred_landregistration_db
-- =============================================================================

-- =============================================================================
-- SECTION 1: Show all constraints with status
-- =============================================================================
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

-- =============================================================================
-- SECTION 2: Foreign Key Decision Table
-- =============================================================================
-- | FK Name                    | Child Table  | Parent Table | Rule             | Why                                              |
-- |----------------------------|-------------|-------------|------------------|--------------------------------------------------|
-- | fk_parcel_owner            | PARCEL       | OWNER        | NO ACTION        | Cannot delete owner who still owns parcels       |
-- | fk_parcel_location         | PARCEL       | LOCATION     | NO ACTION        | Location record must stay as long as parcels exist|
-- | fk_registration_parcel     | REGISTRATION | PARCEL       | ON DELETE CASCADE| Registration has no meaning without its parcel   |
-- | fk_registration_owner      | REGISTRATION | OWNER        | NO ACTION        | Registration history must be preserved           |
-- | fk_valuation_parcel        | VALUATION    | PARCEL       | ON DELETE CASCADE| Valuation has no meaning without its parcel      |
-- | fk_transfer_parcel         | TRANSFER     | PARCEL       | ON DELETE CASCADE| Transfer record tied to parcel existence         |
-- | fk_transfer_from_owner     | TRANSFER     | OWNER        | NO ACTION        | Transfer history must never be lost              |
-- | fk_transfer_to_owner       | TRANSFER     | OWNER        | NO ACTION        | Transfer history must never be lost              |
-- | fk_dispute_parcel          | DISPUTE      | PARCEL       | ON DELETE CASCADE| Dispute tied to parcel — if parcel removed, dispute goes too |
-- | fk_dispute_owner           | DISPUTE      | OWNER        | ON DELETE SET NULL| Dispute stays on record even if owner removed   |

-- =============================================================================
-- SECTION 3: Constraint Violation Tests
-- Each test must FAIL with the correct Oracle error
-- =============================================================================

-- TEST 1: PRIMARY KEY violation
-- Expected error: ORA-00001 unique constraint violated
INSERT INTO owner (owner_id, full_name, national_id, dob, phone)
VALUES ('O001', 'Test Owner', 'NID_TEST', TO_DATE('1990-01-01','YYYY-MM-DD'), '+250780000000');
-- Run once to insert, run again to get the PK error

-- TEST 2: NOT NULL violation
-- Expected error: ORA-01400 cannot insert NULL
INSERT INTO owner (owner_id, full_name, national_id, dob, phone)
VALUES ('O999', NULL, 'NID_999', TO_DATE('1990-01-01','YYYY-MM-DD'), '+250780000000');

-- TEST 3: CHECK constraint violation on land_type
-- Expected error: ORA-02290 check constraint violated
INSERT INTO parcel (parcel_id, owner_id, location_id, land_type, size_m2)
VALUES ('P999', 'O001', 'L001', 'INVALID_TYPE', 500);

-- TEST 4: CHECK constraint violation on size_m2
-- Expected error: ORA-02290 check constraint violated
INSERT INTO parcel (parcel_id, owner_id, location_id, land_type, size_m2)
VALUES ('P998', 'O001', 'L001', 'Residential', -100);

-- TEST 5: FOREIGN KEY violation
-- Expected error: ORA-02291 integrity constraint violated - parent key not found
INSERT INTO parcel (parcel_id, owner_id, location_id, land_type, size_m2)
VALUES ('P997', 'OXXXXX', 'L001', 'Residential', 500);

-- TEST 6: UNIQUE constraint violation on national_id
-- Expected error: ORA-00001 unique constraint violated
INSERT INTO owner (owner_id, full_name, national_id, dob, phone)
VALUES ('O998', 'Another Owner', 'NID_001', TO_DATE('1985-05-05','YYYY-MM-DD'), '+250780000099');

-- TEST 7: CHECK constraint on registration status
-- Expected error: ORA-02290 check constraint violated
INSERT INTO registration (reg_id, parcel_id, owner_id, reg_date, reg_status)
VALUES ('R999', 'P001', 'O001', SYSDATE, 'WRONG_STATUS');

-- TEST 8: CHECK constraint — transfer to same owner
-- Expected error: ORA-02290 check constraint violated
INSERT INTO transfer (transfer_id, parcel_id, from_owner_id, to_owner_id, transfer_date, transfer_reason)
VALUES ('T999', 'P001', 'O001', 'O001', SYSDATE, 'Sale');

-- =============================================================================
-- SECTION 4: Demonstrate ON DELETE CASCADE
-- Delete a parcel and show its registration/valuation/transfer are also deleted
-- =============================================================================
-- Step 1: Insert a test parcel and its children
INSERT INTO owner VALUES ('O_TEST','Test Owner','NID_TEST99',
    TO_DATE('1990-01-01','YYYY-MM-DD'),'+250780000099',NULL,SYSDATE);
INSERT INTO location VALUES ('L_TEST','TestDistrict','TestSector','TestCell');
INSERT INTO parcel VALUES ('P_TEST','O_TEST','L_TEST','Residential',300,SYSDATE);
INSERT INTO registration VALUES ('R_TEST','P_TEST','O_TEST',SYSDATE,'ACTIVE',SYSDATE);
INSERT INTO valuation VALUES ('V_TEST','P_TEST',SYSDATE,5000000,'Assessor_A',SYSDATE);
COMMIT;

-- Step 2: Check children exist
SELECT 'REGISTRATION' tbl, COUNT(*) cnt FROM registration WHERE parcel_id='P_TEST'
UNION ALL
SELECT 'VALUATION', COUNT(*) FROM valuation WHERE parcel_id='P_TEST';

-- Step 3: Delete the parent parcel
DELETE FROM parcel WHERE parcel_id = 'P_TEST';
COMMIT;

-- Step 4: Confirm children are also deleted (CASCADE worked)
SELECT 'REGISTRATION' tbl, COUNT(*) cnt FROM registration WHERE parcel_id='P_TEST'
UNION ALL
SELECT 'VALUATION', COUNT(*) FROM valuation WHERE parcel_id='P_TEST';

-- =============================================================================
-- SECTION 5: Demonstrate ON DELETE SET NULL
-- Delete an owner and show dispute raised_by_owner_id becomes NULL
-- =============================================================================
-- Step 1: Insert test dispute
INSERT INTO dispute VALUES ('D_TEST','P001','O001',
    'Test dispute',  'OPEN', SYSDATE, NULL, SYSDATE);
COMMIT;

-- Step 2: Verify owner is set
SELECT dispute_id, raised_by_owner_id FROM dispute WHERE dispute_id = 'D_TEST';

-- Note: Cannot demo SET NULL without deleting owner who has parcels (FK blocks it)
-- Clean up test data
DELETE FROM dispute WHERE dispute_id = 'D_TEST';
COMMIT;

-- =============================================================================
-- SECTION 6: ON UPDATE CASCADE — Oracle does not support this
-- =============================================================================
-- Oracle does not support ON UPDATE CASCADE on foreign keys.
-- To handle primary key changes in Oracle, the correct approach is:
-- 1. Disable the FK constraints on child tables temporarily
-- 2. Update the parent PK value
-- 3. Update all child FK values manually using UPDATE statements
-- 4. Re-enable and validate the FK constraints
-- 5. In practice, we avoid PK updates by using surrogate keys (sequences/identity)
--    which never need to change. All PKs in this system use generated identifiers.
-- This is why audit_log uses GENERATED ALWAYS AS IDENTITY — the PK never changes.

-- =============================================================================
-- END OF SCRIPT
-- =============================================================================
