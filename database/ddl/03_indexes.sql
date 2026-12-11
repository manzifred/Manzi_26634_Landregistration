-- =============================================================================
-- Script   : 03_indexes.sql
-- Project  : Land Registration System
-- Student  : Manzi Fred
-- ID       : 26634
-- Group    : A
-- Purpose  : Create indexes on FK columns and frequently queried columns
-- Run as   : fred_admin connected to man_26634_fred_landregistration_db
-- =============================================================================

-- =============================================================================
-- SECTION 1: Foreign Key Indexes (Oracle does not auto-index FK columns)
-- =============================================================================

-- Index on PARCEL.owner_id — used in joins to find all parcels by owner
CREATE INDEX idx_parcel_owner_id
    ON parcel(owner_id)
    TABLESPACE landregistration_idx;

-- Index on PARCEL.location_id — used in joins to find parcels by location
CREATE INDEX idx_parcel_location_id
    ON parcel(location_id)
    TABLESPACE landregistration_idx;

-- Index on REGISTRATION.parcel_id — used in joins and CASCADE deletes
CREATE INDEX idx_registration_parcel_id
    ON registration(parcel_id)
    TABLESPACE landregistration_idx;

-- Index on REGISTRATION.owner_id — used to find all registrations by owner
CREATE INDEX idx_registration_owner_id
    ON registration(owner_id)
    TABLESPACE landregistration_idx;

-- Index on VALUATION.parcel_id — used in joins for valuation history
CREATE INDEX idx_valuation_parcel_id
    ON valuation(parcel_id)
    TABLESPACE landregistration_idx;

-- Index on TRANSFER.parcel_id — used in transfer history queries
CREATE INDEX idx_transfer_parcel_id
    ON transfer(parcel_id)
    TABLESPACE landregistration_idx;

-- Index on TRANSFER.from_owner_id — used to find transfers by previous owner
CREATE INDEX idx_transfer_from_owner
    ON transfer(from_owner_id)
    TABLESPACE landregistration_idx;

-- Index on TRANSFER.to_owner_id — used to find transfers by new owner
CREATE INDEX idx_transfer_to_owner
    ON transfer(to_owner_id)
    TABLESPACE landregistration_idx;

-- Index on DISPUTE.parcel_id — used to check disputes before allowing transfer
CREATE INDEX idx_dispute_parcel_id
    ON dispute(parcel_id)
    TABLESPACE landregistration_idx;

-- Index on DISPUTE.raised_by_owner_id — used in dispute management queries
CREATE INDEX idx_dispute_owner_id
    ON dispute(raised_by_owner_id)
    TABLESPACE landregistration_idx;

-- =============================================================================
-- SECTION 2: Composite Index
-- On REGISTRATION(parcel_id, reg_status) — used to quickly find ACTIVE
-- registrations for a specific parcel (used by trigger and procedure)
-- =============================================================================
CREATE INDEX idx_registration_parcel_status
    ON registration(parcel_id, reg_status)
    TABLESPACE landregistration_idx;

-- =============================================================================
-- SECTION 3: Function-Based Index
-- On PARCEL(UPPER(land_type)) — allows case-insensitive land type searches
-- =============================================================================
CREATE INDEX idx_parcel_land_type_upper
    ON parcel(UPPER(land_type))
    TABLESPACE landregistration_idx;

-- =============================================================================
-- SECTION 4: Index on frequently searched columns
-- =============================================================================

-- Index on LOCATION.district — used in GROUP BY and WHERE district = ?
CREATE INDEX idx_location_district
    ON location(district)
    TABLESPACE landregistration_idx;

-- Index on REGISTRATION.reg_status — used to filter ACTIVE registrations
CREATE INDEX idx_registration_status
    ON registration(reg_status)
    TABLESPACE landregistration_idx;

-- Index on VALUATION.val_date — used in ORDER BY to find latest valuation
CREATE INDEX idx_valuation_date
    ON valuation(val_date)
    TABLESPACE landregistration_idx;

-- Index on AUDIT_LOG.change_date — used for time-based audit queries
CREATE INDEX idx_audit_change_date
    ON audit_log(change_date)
    TABLESPACE landregistration_idx;

-- =============================================================================
-- SECTION 5: Verify all indexes
-- =============================================================================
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

-- =============================================================================
-- END OF SCRIPT
-- =============================================================================
