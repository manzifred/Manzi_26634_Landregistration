-- =============================================================================
-- Script   : 08_constraint_tests.sql
-- Project  : Land Registration System
-- Student  : Manzi Fred
-- ID       : 26634
-- Group    : A
-- Purpose  : Test every constraint type — each must be REJECTED with error
-- Run as   : fred_admin connected to man_26634_fred_landregistration_db
-- =============================================================================

-- =============================================================================
-- TEST 1: PRIMARY KEY violation on OWNER
-- Expected: ORA-00001 unique constraint violated
-- =============================================================================
PROMPT TEST 1: PRIMARY KEY violation;
INSERT INTO owner (owner_id, full_name, national_id, dob, phone)
VALUES ('O001', 'Duplicate Owner', 'NID_DUP01',
        TO_DATE('1990-01-01','YYYY-MM-DD'), '+250780000000');

-- =============================================================================
-- TEST 2: NOT NULL violation on OWNER.full_name
-- Expected: ORA-01400 cannot insert NULL into NOT NULL column
-- =============================================================================
PROMPT TEST 2: NOT NULL violation;
INSERT INTO owner (owner_id, full_name, national_id, dob, phone)
VALUES ('O_NULL', NULL, 'NID_NULL01',
        TO_DATE('1990-01-01','YYYY-MM-DD'), '+250780000001');

-- =============================================================================
-- TEST 3: UNIQUE constraint violation on OWNER.national_id
-- Expected: ORA-00001 unique constraint (uq_owner_nid) violated
-- =============================================================================
PROMPT TEST 3: UNIQUE constraint violation;
INSERT INTO owner (owner_id, full_name, national_id, dob, phone)
VALUES ('O_UQ', 'Another Person', 'NID_001',
        TO_DATE('1985-05-05','YYYY-MM-DD'), '+250780000002');

-- =============================================================================
-- TEST 4: CHECK constraint violation on PARCEL.land_type
-- Expected: ORA-02290 check constraint (ck_parcel_type) violated
-- =============================================================================
PROMPT TEST 4: CHECK land_type violation;
INSERT INTO parcel (parcel_id, owner_id, location_id, land_type, size_m2)
VALUES ('P_CK1', 'O001', 'L001', 'WAREHOUSE', 500);

-- =============================================================================
-- TEST 5: CHECK constraint violation on PARCEL.size_m2 <= 0
-- Expected: ORA-02290 check constraint (ck_parcel_size) violated
-- =============================================================================
PROMPT TEST 5: CHECK size_m2 violation;
INSERT INTO parcel (parcel_id, owner_id, location_id, land_type, size_m2)
VALUES ('P_CK2', 'O001', 'L001', 'Residential', -50);

-- =============================================================================
-- TEST 6: FOREIGN KEY violation — parent does not exist
-- Expected: ORA-02291 integrity constraint (fk_parcel_owner) violated
-- =============================================================================
PROMPT TEST 6: FOREIGN KEY violation;
INSERT INTO parcel (parcel_id, owner_id, location_id, land_type, size_m2)
VALUES ('P_FK1', 'O_GHOST', 'L001', 'Residential', 300);

-- =============================================================================
-- TEST 7: CHECK constraint on REGISTRATION.reg_status
-- Expected: ORA-02290 check constraint (ck_registration_status) violated
-- =============================================================================
PROMPT TEST 7: CHECK reg_status violation;
INSERT INTO registration (reg_id, parcel_id, owner_id, reg_date, reg_status)
VALUES ('R_CK1', 'P001', 'O001', SYSDATE, 'EXPIRED');

-- =============================================================================
-- TEST 8: CHECK constraint — transfer to same owner
-- Expected: ORA-02290 check constraint (ck_transfer_owners) violated
-- =============================================================================
PROMPT TEST 8: CHECK same owner transfer violation;
INSERT INTO transfer (transfer_id, parcel_id, from_owner_id,
                      to_owner_id, transfer_date, transfer_reason)
VALUES ('T_CK1', 'P001', 'O001', 'O001', SYSDATE, 'Sale');

-- =============================================================================
-- TEST 9: CHECK constraint on VALUATION.val_amount <= 0
-- Expected: ORA-02290 check constraint (ck_valuation_amount) violated
-- =============================================================================
PROMPT TEST 9: CHECK val_amount violation;
INSERT INTO valuation (val_id, parcel_id, val_date, val_amount, assessed_by)
VALUES ('V_CK1', 'P001', SYSDATE, -1000, 'Assessor_A');

-- =============================================================================
-- TEST 10: READ ONLY view violation
-- Expected: ORA-42399 cannot perform a DML operation on a read-only view
-- =============================================================================
PROMPT TEST 10: READ ONLY view violation;
INSERT INTO vw_active_registrations
    (reg_id, parcel_id, owner_id, reg_date, reg_status)
VALUES ('R_RO1', 'P001', 'O001', SYSDATE, 'ACTIVE');

-- =============================================================================
-- Show all constraints with status after tests
-- =============================================================================
SELECT
    constraint_name,
    constraint_type,
    table_name,
    status,
    validated
FROM user_constraints
WHERE table_name IN (
    'OWNER','LOCATION','PARCEL','REGISTRATION',
    'VALUATION','TRANSFER','DISPUTE','AUDIT_LOG'
)
ORDER BY table_name, constraint_type, constraint_name;

-- =============================================================================
-- END OF SCRIPT
-- =============================================================================
