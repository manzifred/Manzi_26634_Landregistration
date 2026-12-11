-- ============================================================
-- Script  : 01_create_tables.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Create all tables in the data tablespace.
--           Parent tables are created before child tables
--           to satisfy foreign key dependencies.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

SHOW USER;
SHOW CON_NAME;

-- ============================================================
-- TABLE 1: OWNER
-- Stores every person or organisation that owns a land parcel.
-- An owner can hold many parcels over time.
-- 3NF: every column depends only on owner_id.
--      No transitive dependencies exist here.
-- PK : surrogate VARCHAR2 key with format O001, O002 ...
-- UQ : national_id — two different owners cannot share one ID.
-- ============================================================
CREATE TABLE owner (
    owner_id        VARCHAR2(10)    NOT NULL,
    full_name       VARCHAR2(100)   NOT NULL,
    national_id     VARCHAR2(20)    NOT NULL,
    dob             DATE            NOT NULL,
    phone           VARCHAR2(20),
    email           VARCHAR2(100),
    created_date    DATE            DEFAULT SYSDATE NOT NULL,
    CONSTRAINT pk_owner         PRIMARY KEY (owner_id),
    CONSTRAINT uq_owner_nid     UNIQUE (national_id),
    CONSTRAINT ck_owner_dob     CHECK (dob < DATE '2026-12-31'),
    CONSTRAINT ck_owner_id      CHECK (owner_id LIKE 'O%')
)
TABLESPACE landregistration_data;

-- ============================================================
-- TABLE 2: LOCATION
-- Stores the administrative address hierarchy used in Rwanda:
-- district > sector > cell.
-- Extracted from PARCEL to remove the transitive dependency
-- cell -> sector -> district that existed in the raw CSV.
-- PK  : surrogate key L001, L002 ...
-- UQ  : (district, sector, cell) combo must be unique.
-- ============================================================
CREATE TABLE location (
    location_id     VARCHAR2(10)    NOT NULL,
    district        VARCHAR2(50)    NOT NULL,
    sector          VARCHAR2(50)    NOT NULL,
    cell            VARCHAR2(50)    NOT NULL,
    CONSTRAINT pk_location          PRIMARY KEY (location_id),
    CONSTRAINT uq_location_combo    UNIQUE (district, sector, cell),
    CONSTRAINT ck_location_id       CHECK (location_id LIKE 'L%')
)
TABLESPACE landregistration_data;

-- ============================================================
-- TABLE 3: PARCEL
-- The central table. Stores the physical attributes of each
-- land parcel. Owner and location details live in their own
-- tables; only their IDs appear here as foreign keys.
-- 3NF: land_type and size_m2 describe the parcel directly.
--      No non-key column depends on another non-key column.
-- ============================================================
CREATE TABLE parcel (
    parcel_id       VARCHAR2(10)    NOT NULL,
    owner_id        VARCHAR2(10)    NOT NULL,
    location_id     VARCHAR2(10)    NOT NULL,
    land_type       VARCHAR2(20)    NOT NULL,
    size_m2         NUMBER(10,2)    NOT NULL,
    created_date    DATE            DEFAULT SYSDATE NOT NULL,
    CONSTRAINT pk_parcel            PRIMARY KEY (parcel_id),
    CONSTRAINT fk_parcel_owner      FOREIGN KEY (owner_id)
                                    REFERENCES owner(owner_id),
    CONSTRAINT fk_parcel_location   FOREIGN KEY (location_id)
                                    REFERENCES location(location_id),
    CONSTRAINT ck_parcel_size       CHECK (size_m2 > 0),
    CONSTRAINT ck_parcel_type       CHECK (land_type IN (
                                        'Residential','Agricultural',
                                        'Commercial','Industrial')),
    CONSTRAINT ck_parcel_id         CHECK (parcel_id LIKE 'P%')
)
TABLESPACE landregistration_data;

-- ============================================================
-- TABLE 4: REGISTRATION
-- Tracks the official registration event for each parcel.
-- Kept separate from PARCEL because reg_date and reg_status
-- describe an event (the act of registering), not a physical
-- attribute of the land itself.
-- A parcel can be deregistered and re-registered, so multiple
-- rows per parcel are possible; only one can be ACTIVE.
-- ============================================================
CREATE TABLE registration (
    reg_id          VARCHAR2(10)    NOT NULL,
    parcel_id       VARCHAR2(10)    NOT NULL,
    owner_id        VARCHAR2(10)    NOT NULL,
    reg_date        DATE            NOT NULL,
    reg_status      VARCHAR2(10)    NOT NULL,
    created_date    DATE            DEFAULT SYSDATE NOT NULL,
    CONSTRAINT pk_registration          PRIMARY KEY (reg_id),
    CONSTRAINT fk_registration_parcel   FOREIGN KEY (parcel_id)
                                        REFERENCES parcel(parcel_id)
                                        ON DELETE CASCADE,
    CONSTRAINT fk_registration_owner    FOREIGN KEY (owner_id)
                                        REFERENCES owner(owner_id),
    CONSTRAINT ck_registration_status   CHECK (reg_status IN (
                                            'ACTIVE','PENDING','INACTIVE')),
    CONSTRAINT ck_registration_date     CHECK (reg_date <= DATE '2026-12-31'),
    CONSTRAINT ck_registration_id       CHECK (reg_id LIKE 'R%')
)
TABLESPACE landregistration_data;

-- ============================================================
-- TABLE 5: VALUATION
-- A parcel gets revalued over time, so storing a single value
-- on PARCEL would lose history. Each row is one assessment.
-- val_amount > 0 is enforced because a negative or zero land
-- value makes no sense in this context.
-- ============================================================
CREATE TABLE valuation (
    val_id          VARCHAR2(10)    NOT NULL,
    parcel_id       VARCHAR2(10)    NOT NULL,
    val_date        DATE            NOT NULL,
    val_amount      NUMBER(15,2)    NOT NULL,
    assessed_by     VARCHAR2(50)    NOT NULL,
    created_date    DATE            DEFAULT SYSDATE NOT NULL,
    CONSTRAINT pk_valuation         PRIMARY KEY (val_id),
    CONSTRAINT fk_valuation_parcel  FOREIGN KEY (parcel_id)
                                    REFERENCES parcel(parcel_id)
                                    ON DELETE CASCADE,
    CONSTRAINT ck_valuation_amount  CHECK (val_amount > 0),
    CONSTRAINT ck_valuation_date    CHECK (val_date <= DATE '2026-12-31'),
    CONSTRAINT ck_valuation_id      CHECK (val_id LIKE 'V%')
)
TABLESPACE landregistration_data;

-- ============================================================
-- TABLE 6: TRANSFER
-- Records every ownership change for a parcel. Two FK columns
-- point to OWNER: from_owner_id (seller/donor) and to_owner_id
-- (buyer/recipient). The check on from != to prevents a person
-- from transferring land to themselves.
-- ============================================================
CREATE TABLE transfer (
    transfer_id     VARCHAR2(10)    NOT NULL,
    parcel_id       VARCHAR2(10)    NOT NULL,
    from_owner_id   VARCHAR2(10)    NOT NULL,
    to_owner_id     VARCHAR2(10)    NOT NULL,
    transfer_date   DATE            NOT NULL,
    transfer_reason VARCHAR2(20)    NOT NULL,
    created_date    DATE            DEFAULT SYSDATE NOT NULL,
    CONSTRAINT pk_transfer              PRIMARY KEY (transfer_id),
    CONSTRAINT fk_transfer_parcel       FOREIGN KEY (parcel_id)
                                        REFERENCES parcel(parcel_id)
                                        ON DELETE CASCADE,
    CONSTRAINT fk_transfer_from_owner   FOREIGN KEY (from_owner_id)
                                        REFERENCES owner(owner_id),
    CONSTRAINT fk_transfer_to_owner     FOREIGN KEY (to_owner_id)
                                        REFERENCES owner(owner_id),
    CONSTRAINT ck_transfer_reason       CHECK (transfer_reason IN (
                                            'Sale','Inheritance',
                                            'Donation','Court Order')),
    CONSTRAINT ck_transfer_owners       CHECK (from_owner_id != to_owner_id),
    CONSTRAINT ck_transfer_date         CHECK (transfer_date <= DATE '2026-12-31'),
    CONSTRAINT ck_transfer_id           CHECK (transfer_id LIKE 'T%')
)
TABLESPACE landregistration_data;

-- ============================================================
-- TABLE 7: DISPUTE
-- Records boundary or ownership disputes raised against a parcel.
-- raised_by_owner_id uses ON DELETE SET NULL so that if the
-- owner who raised the dispute is later removed, the dispute
-- record stays (we still need the history of the parcel itself).
-- resolved_date must be >= raised_date if it is not NULL.
-- ============================================================
CREATE TABLE dispute (
    dispute_id          VARCHAR2(10)    NOT NULL,
    parcel_id           VARCHAR2(10)    NOT NULL,
    raised_by_owner_id  VARCHAR2(10),
    description         VARCHAR2(500)   NOT NULL,
    dispute_status      VARCHAR2(10)    NOT NULL,
    raised_date         DATE            NOT NULL,
    resolved_date       DATE,
    created_date        DATE            DEFAULT SYSDATE NOT NULL,
    CONSTRAINT pk_dispute               PRIMARY KEY (dispute_id),
    CONSTRAINT fk_dispute_parcel        FOREIGN KEY (parcel_id)
                                        REFERENCES parcel(parcel_id)
                                        ON DELETE CASCADE,
    CONSTRAINT fk_dispute_owner         FOREIGN KEY (raised_by_owner_id)
                                        REFERENCES owner(owner_id)
                                        ON DELETE SET NULL,
    CONSTRAINT ck_dispute_status        CHECK (dispute_status IN (
                                            'OPEN','RESOLVED')),
    CONSTRAINT ck_dispute_dates         CHECK (
                                            resolved_date IS NULL OR
                                            resolved_date >= raised_date),
    CONSTRAINT ck_dispute_id            CHECK (dispute_id LIKE 'D%')
)
TABLESPACE landregistration_data;

-- ============================================================
-- TABLE 8: AUDIT_LOG
-- Written to only by triggers. Keeps a record of every INSERT,
-- UPDATE and DELETE on the main tables.
-- No FK columns here on purpose: log entries must survive even
-- if the rows they describe are later deleted.
-- log_id uses GENERATED ALWAYS AS IDENTITY so it never needs
-- to be supplied manually and can never be reused.
-- ============================================================
CREATE TABLE audit_log (
    log_id          NUMBER          GENERATED ALWAYS AS IDENTITY NOT NULL,
    table_name      VARCHAR2(50)    NOT NULL,
    operation       VARCHAR2(10)    NOT NULL,
    changed_by      VARCHAR2(50)    NOT NULL,
    change_date     DATE            DEFAULT SYSDATE NOT NULL,
    record_id       VARCHAR2(50),
    old_value       VARCHAR2(4000),
    new_value       VARCHAR2(4000),
    CONSTRAINT pk_audit_log         PRIMARY KEY (log_id),
    CONSTRAINT ck_audit_operation   CHECK (operation IN (
                                        'INSERT','UPDATE','DELETE'))
)
TABLESPACE landregistration_data;

-- Confirm tables were created
SELECT table_name, tablespace_name
FROM user_tables
ORDER BY table_name;
