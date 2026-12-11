-- ============================================================
-- Script  : 09_cascade_tests.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Demonstrate ON DELETE CASCADE, ON DELETE SET NULL
--           and NO ACTION (default) with real before/after results.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

-- ============================================================
-- TEST A: ON DELETE CASCADE
-- Deleting a PARCEL should automatically delete its
-- REGISTRATION and VALUATION children.
-- ============================================================
PROMPT === TEST A: ON DELETE CASCADE ===;

-- Setup test data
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

-- Count children BEFORE delete (expect 1 each)
PROMPT Children BEFORE deleting P_CAS:;
SELECT 'REGISTRATION' AS child_table, COUNT(*) AS row_count
FROM registration WHERE parcel_id = 'P_CAS'
UNION ALL
SELECT 'VALUATION', COUNT(*)
FROM valuation WHERE parcel_id = 'P_CAS';

-- Delete the parent parcel
DELETE FROM parcel WHERE parcel_id = 'P_CAS';
COMMIT;

-- Count children AFTER delete (must be 0 — cascade worked)
PROMPT Children AFTER deleting P_CAS (expect 0):;
SELECT 'REGISTRATION' AS child_table, COUNT(*) AS row_count
FROM registration WHERE parcel_id = 'P_CAS'
UNION ALL
SELECT 'VALUATION', COUNT(*)
FROM valuation WHERE parcel_id = 'P_CAS';

-- Clean up remaining test rows
DELETE FROM owner    WHERE owner_id    = 'O_CAS';
DELETE FROM location WHERE location_id = 'L_CAS';
COMMIT;

-- ============================================================
-- TEST B: ON DELETE SET NULL
-- Deleting an OWNER should set raised_by_owner_id to NULL in
-- any DISPUTE rows that referenced that owner.
-- The dispute record itself must remain.
-- ============================================================
PROMPT === TEST B: ON DELETE SET NULL ===;

-- Setup test data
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

-- Check owner ID is set BEFORE delete
PROMPT Dispute raised_by_owner_id BEFORE deleting owner:;
SELECT dispute_id, parcel_id, raised_by_owner_id, dispute_status
FROM dispute WHERE dispute_id = 'D_SET';

-- Remove the parcel and registration first (they FK to the owner),
-- then delete the owner (this triggers SET NULL on the dispute).
DELETE FROM registration WHERE reg_id      = 'R_SET';
DELETE FROM parcel       WHERE parcel_id   = 'P_SET';
DELETE FROM owner        WHERE owner_id    = 'O_SET';
COMMIT;

-- Check dispute AFTER delete — raised_by_owner_id must be NULL
PROMPT Dispute raised_by_owner_id AFTER deleting owner (expect NULL):;
SELECT dispute_id, parcel_id, raised_by_owner_id, dispute_status
FROM dispute WHERE dispute_id = 'D_SET';

-- Clean up
DELETE FROM dispute  WHERE dispute_id  = 'D_SET';
DELETE FROM location WHERE location_id = 'L_SET';
COMMIT;

-- ============================================================
-- TEST C: NO ACTION (Oracle default)
-- Trying to delete an OWNER who still has PARCEL rows must fail.
-- Expected: ORA-02292 integrity constraint (fk_parcel_owner)
--           violated - child record found
-- ============================================================
PROMPT === TEST C: NO ACTION — delete must be blocked ===;

-- Find an owner who has at least one parcel
SELECT o.owner_id, o.full_name, COUNT(p.parcel_id) AS parcel_count
FROM owner o
JOIN parcel p ON o.owner_id = p.owner_id
GROUP BY o.owner_id, o.full_name
FETCH FIRST 1 ROW ONLY;

-- Try to delete that owner — Oracle must reject it
DELETE FROM owner WHERE owner_id = 'O001';
-- Expected: ORA-02292 integrity constraint (fk_parcel_owner) violated
