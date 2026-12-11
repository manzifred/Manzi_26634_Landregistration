-- ============================================================
-- Script  : 03_indexes.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Create indexes on FK columns and frequently queried
--           columns. All indexes go in the index tablespace.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- Note    : Oracle does not auto-create indexes on FK columns.
--           Without them, a parent delete with ON DELETE CASCADE
--           causes a full scan of the child table.
-- ============================================================

-- ============================================================
-- SECTION 1: Foreign key indexes
-- ============================================================

-- PARCEL.owner_id: used in joins to find all parcels for an owner
CREATE INDEX idx_parcel_owner_id
    ON parcel(owner_id)
    TABLESPACE landregistration_idx;

-- PARCEL.location_id: used in joins when filtering by location
CREATE INDEX idx_parcel_location_id
    ON parcel(location_id)
    TABLESPACE landregistration_idx;

-- REGISTRATION.parcel_id: used in joins and ON DELETE CASCADE
CREATE INDEX idx_registration_parcel_id
    ON registration(parcel_id)
    TABLESPACE landregistration_idx;

-- REGISTRATION.owner_id: used to list all registrations per owner
CREATE INDEX idx_registration_owner_id
    ON registration(owner_id)
    TABLESPACE landregistration_idx;

-- VALUATION.parcel_id: used when fetching valuation history
CREATE INDEX idx_valuation_parcel_id
    ON valuation(parcel_id)
    TABLESPACE landregistration_idx;

-- TRANSFER.parcel_id: used in transfer history queries
CREATE INDEX idx_transfer_parcel_id
    ON transfer(parcel_id)
    TABLESPACE landregistration_idx;

-- TRANSFER.from_owner_id: used to find transfers by previous owner
CREATE INDEX idx_transfer_from_owner
    ON transfer(from_owner_id)
    TABLESPACE landregistration_idx;

-- TRANSFER.to_owner_id: used to find transfers received by an owner
CREATE INDEX idx_transfer_to_owner
    ON transfer(to_owner_id)
    TABLESPACE landregistration_idx;

-- DISPUTE.parcel_id: checked before allowing a transfer to proceed
CREATE INDEX idx_dispute_parcel_id
    ON dispute(parcel_id)
    TABLESPACE landregistration_idx;

-- DISPUTE.raised_by_owner_id: used in dispute management queries
CREATE INDEX idx_dispute_owner_id
    ON dispute(raised_by_owner_id)
    TABLESPACE landregistration_idx;

-- ============================================================
-- SECTION 2: Composite index
-- (parcel_id, reg_status) on REGISTRATION
-- The trigger that blocks double registration and the reporting
-- view both filter on parcel_id WHERE reg_status = 'ACTIVE'.
-- A composite index covers both columns in one lookup.
-- ============================================================
CREATE INDEX idx_registration_parcel_status
    ON registration(parcel_id, reg_status)
    TABLESPACE landregistration_idx;

-- ============================================================
-- SECTION 3: Function-based index
-- UPPER(land_type) on PARCEL
-- Land officers sometimes search by land type without worrying
-- about case. The function-based index makes those queries fast.
-- ============================================================
CREATE INDEX idx_parcel_land_type_upper
    ON parcel(UPPER(land_type))
    TABLESPACE landregistration_idx;

-- ============================================================
-- SECTION 4: Other frequently queried columns
-- ============================================================

-- LOCATION.district: used in GROUP BY and WHERE district = ?
CREATE INDEX idx_location_district
    ON location(district)
    TABLESPACE landregistration_idx;

-- REGISTRATION.reg_status: used to filter ACTIVE registrations
CREATE INDEX idx_registration_status
    ON registration(reg_status)
    TABLESPACE landregistration_idx;

-- VALUATION.val_date: used in ORDER BY to find the latest entry
CREATE INDEX idx_valuation_date
    ON valuation(val_date)
    TABLESPACE landregistration_idx;

-- AUDIT_LOG.change_date: used in time-based audit queries
CREATE INDEX idx_audit_change_date
    ON audit_log(change_date)
    TABLESPACE landregistration_idx;

-- ============================================================
-- Confirm all indexes
-- ============================================================
SELECT
    index_name,
    table_name,
    index_type,
    uniqueness,
    tablespace_name,
    status
FROM user_indexes
WHERE table_name IN (
    'OWNER','LOCATION','PARCEL','REGISTRATION',
    'VALUATION','TRANSFER','DISPUTE','AUDIT_LOG'
)
ORDER BY table_name, index_name;
