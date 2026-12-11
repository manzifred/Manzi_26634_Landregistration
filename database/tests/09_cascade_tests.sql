-- =============================================================================
-- Script   : 09_cascade_tests.sql
-- Project  : Land Registration System
-- Student  : Manzi Fred
-- ID       : 26634
-- Group    : A
-- Purpose  : Demonstrate ON DELETE CASCADE, ON DELETE SET NULL, NO ACTION
-- Run as   : fred_admin connected to man_26634_fred_landregistration_db
-- =============================================================================

-- =============================================================================
-- TEST A: ON DELETE CASCADE
-- Delete a PARCEL → its REGISTRATION, VALUATION, TRANSFER, DISPUTE all deleted
-- =============================================================================
PROMPT === TEST A: ON DELETE CASCADE ===;

-- Step 1: Create test data
INSERT INTO owner VALUES
    ('O_CAS','Cascade Test Owner','NID_CAS01',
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

-- Step 2: Count children BEFORE delete
PROMPT Children BEFORE deleting parcel P_CAS:;
SELECT 'REGISTRATION' AS child_table, COUNT(*) AS row_count
FROM registration WHERE parcel_id = 'P_CAS'
UNION ALL
SELECT 'VALUATION', COUNT(*)
FROM valuation WHERE parcel_id = 'P_CAS';

-- Step 3: Delete the parent PARCEL
DELETE FROM parcel WHERE parcel_id = 'P_CAS';
COMMIT;

-- Step 4: Count children AFTER delete — must be 0 (CASCADE worked)
PROMPT Children AFTER deleting parcel P_CAS (must be 0):;
SELECT 'REGISTRATION' AS child_table, COUNT(*) AS row_count
FROM registration WHERE parcel_id = 'P_CAS'
UNION ALL
SELECT 'VALUATION', COUNT(*)
FROM valuation WHERE parcel_id = 'P_CAS';

-- Clean up
DELETE FROM owner WHERE owner_id = 'O_CAS';
DELETE FROM location WHERE location_id = 'L_CAS';
COMMIT;

-- =============================================================================
-- TEST B: ON DELETE SET NULL
-- Delete an OWNER → dispute raised_by_owner_id becomes NULL
-- =============================================================================
PROMPT === TEST B: ON DELETE SET NULL ===;

-- Step 1: Create test owner and dispute
INSERT INTO owner VALUES
    ('O_SET','SetNull Test Owner','NID_SET01',
     TO_DATE('1988-06-15','YYYY-MM-DD'),'+250780000088',NULL,SYSDATE);

INSERT INTO location VALUES
    ('L_SET','SetNullDistrict','SetNullSector','SetNullCell');

INSERT INTO parcel VALUES
    ('P_SET','O_SET','L_SET','Commercial',600,SYSDATE);

INSERT INTO registration VALUES
    ('R_SET','P_SET','O_SET',SYSDATE,'ACTIVE',SYSDATE);

INSERT INTO dispute VALUES
    ('D_SET','P_SET','O_SET','Test boundary dispute',
     'OPEN',SYSDATE,NULL,SYSDATE);

COMMIT;

-- Step 2: Check owner set BEFORE delete
PROMPT Dispute raised_by_owner_id BEFORE deleting owner:;
SELECT dispute_id, parcel_id, raised_by_owner_id, dispute_status
FROM dispute WHERE dispute_id = 'D_SET';

-- Step 3: To delete owner, must first remove parcel FK dependency
-- Remove registration and parcel, then owner
DELETE FROM registration WHERE reg_id = 'R_SET';
DELETE FROM parcel WHERE parcel_id = 'P_SET';
-- Now owner can be deleted (dispute SET NULL will fire)
DELETE FROM owner WHERE owner_id = 'O_SET';
COMMIT;

-- Step 4: Check dispute — raised_by_owner_id must now be NULL
PROMPT Dispute raised_by_owner_id AFTER deleting owner (must be NULL):;
SELECT dispute_id, parcel_id, raised_by_owner_id, dispute_status
FROM dispute WHERE dispute_id = 'D_SET';

-- Clean up
DELETE FROM dispute WHERE dispute_id = 'D_SET';
DELETE FROM location WHERE location_id = 'L_SET';
COMMIT;

-- =============================================================================
-- TEST C: NO ACTION (default)
-- Try to delete an OWNER who still has PARCELS — must be REJECTED
-- Expected: ORA-02292 integrity constraint violated - child record found
-- =============================================================================
PROMPT === TEST C: NO ACTION — delete blocked ===;

-- Step 1: Find an owner who has parcels
SELECT o.owner_id, o.full_name, COUNT(p.parcel_id) AS parcel_count
FROM owner o
JOIN parcel p ON o.owner_id = p.owner_id
GROUP BY o.owner_id, o.full_name
FETCH FIRST 1 ROW ONLY;

-- Step 2: Try to delete that owner — must fail
DELETE FROM owner WHERE owner_id = 'O001';
-- Expected: ORA-02292 integrity constraint (fk_parcel_owner) violated

-- =============================================================================
-- END OF SCRIPT
-- =============================================================================
