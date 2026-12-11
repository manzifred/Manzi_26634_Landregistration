-- =============================================================================
-- Script   : 01_create_tables.sql
-- Project  : Land Registration System
-- Student  : Manzi Fred
-- ID       : 26634
-- Group    : A
-- Purpose  : Create all tables in 3NF with proper constraints and tablespaces
-- Run as   : fred_admin connected to man_26634_fred_landregistration_db
-- Order    : Parent tables first, then child tables
-- =============================================================================

-- Confirm connection
SHOW USER;
SHOW CON_NAME;

-- =============================================================================
-- TABLE 1: OWNER (Parent — no FK dependencies)
-- Purpose: Stores land owners. One owner can own many parcels.
-- 3NF: All columns depend only on owner_id. No transitive dependencies.
-- =============================================================================
CREATE TABLE owner (
    owner_id        VARCHAR2(10)    NOT NULL,
    full_name       VARCHAR2(100)   NOT NULL,
    national_id     VARCHAR2(20)    NOT NULL,
    dob             DATE            NOT NULL,
    phone           VARCHAR2(20),
    email           VARCHAR2(100),
    created_date    DATE            DEFAULT SYSDATE NOT NULL,
    -- Constraints
    CONSTRAINT pk_owner         PRIMARY KEY (owner_id),
    CONSTRAINT uq_owner_nid     UNIQUE (national_id),
    CONSTRAINT ck_owner_dob     CHECK (dob < DATE '2026-12-31'),
    CONSTRAINT ck_owner_id      CHECK (owner_id LIKE 'O%')
)
TABLESPACE landregistration_data;

-- =============================================================================
-- TABLE 2: LOCATION (Parent — no FK dependencies)
-- Purpose: Stores administrative location details.
-- 3NF: Removed transitive dependency cell->sector->district from PARCEL.
-- =============================================================================
CREATE TABLE location (
    location_id     VARCHAR2(10)    NOT NULL,
    district        VARCHAR2(50)    NOT NULL,
    sector          VARCHAR2(50)    NOT NULL,
    cell            VARCHAR2(50)    NOT NULL,
    -- Constraints
    CONSTRAINT pk_location          PRIMARY KEY (location_id),
    CONSTRAINT uq_location_combo    UNIQUE (district, sector, cell),
    CONSTRAINT ck_location_id       CHECK (location_id LIKE 'L%')
)
TABLESPACE landregistration_data;

-- =============================================================================
-- TABLE 3: PARCEL (Child of OWNER and LOCATION)
-- Purpose: Stores physical attributes of each land parcel.
-- 3NF: Only parcel attributes here. Owner and location details are in their own tables.
-- =============================================================================
CREATE TABLE parcel (
    parcel_id       VARCHAR2(10)    NOT NULL,
    owner_id        VARCHAR2(10)    NOT NULL,
    location_id     VARCHAR2(10)    NOT NULL,
    land_type       VARCHAR2(20)    NOT NULL,
    size_m2         NUMBER(10,2)    NOT NULL,
    created_date    DATE            DEFAULT SYSDATE NOT NULL,
    -- Constraints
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

-- =============================================================================
-- TABLE 4: REGISTRATION (Child of PARCEL and OWNER)
-- Purpose: Stores official registration records. Separated from PARCEL
--          because reg_date/status describe an event, not the parcel itself.
-- 3NF: Transitive dependency removed — reg event != parcel attributes.
-- =============================================================================
CREATE TABLE registration (
    reg_id          VARCHAR2(10)    NOT NULL,
    parcel_id       VARCHAR2(10)    NOT NULL,
    owner_id        VARCHAR2(10)    NOT NULL,
    reg_date        DATE            NOT NULL,
    reg_status      VARCHAR2(10)    NOT NULL,
    created_date    DATE            DEFAULT SYSDATE NOT NULL,
    -- Constraints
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

-- =============================================================================
-- TABLE 5: VALUATION (Child of PARCEL)
-- Purpose: Stores parcel valuations over time.
--          Separated from PARCEL — a parcel can have many valuations.
-- =============================================================================
CREATE TABLE valuation (
    val_id          VARCHAR2(10)    NOT NULL,
    parcel_id       VARCHAR2(10)    NOT NULL,
    val_date        DATE            NOT NULL,
    val_amount      NUMBER(15,2)    NOT NULL,
    assessed_by     VARCHAR2(50)    NOT NULL,
    created_date    DATE            DEFAULT SYSDATE NOT NULL,
    -- Constraints
    CONSTRAINT pk_valuation         PRIMARY KEY (val_id),
    CONSTRAINT fk_valuation_parcel  FOREIGN KEY (parcel_id)
                                    REFERENCES parcel(parcel_id)
                                    ON DELETE CASCADE,
    CONSTRAINT ck_valuation_amount  CHECK (val_amount > 0),
    CONSTRAINT ck_valuation_date    CHECK (val_date <= DATE '2026-12-31'),
    CONSTRAINT ck_valuation_id      CHECK (val_id LIKE 'V%')
)
TABLESPACE landregistration_data;

-- =============================================================================
-- TABLE 6: TRANSFER (Child of PARCEL and OWNER x2)
-- Purpose: Records ownership transfer history.
--          from_owner_id and to_owner_id both FK to OWNER.
-- =============================================================================
CREATE TABLE transfer (
    transfer_id     VARCHAR2(10)    NOT NULL,
    parcel_id       VARCHAR2(10)    NOT NULL,
    from_owner_id   VARCHAR2(10)    NOT NULL,
    to_owner_id     VARCHAR2(10)    NOT NULL,
    transfer_date   DATE            NOT NULL,
    transfer_reason VARCHAR2(20)    NOT NULL,
    created_date    DATE            DEFAULT SYSDATE NOT NULL,
    -- Constraints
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

-- =============================================================================
-- TABLE 7: DISPUTE (Child of PARCEL and OWNER)
-- Purpose: Records disputes raised against parcels.
--          ON DELETE SET NULL on owner — disputes stay even if owner removed.
-- =============================================================================
CREATE TABLE dispute (
    dispute_id          VARCHAR2(10)    NOT NULL,
    parcel_id           VARCHAR2(10)    NOT NULL,
    raised_by_owner_id  VARCHAR2(10),
    description         VARCHAR2(500)   NOT NULL,
    dispute_status      VARCHAR2(10)    NOT NULL,
    raised_date         DATE            NOT NULL,
    resolved_date       DATE,
    created_date        DATE            DEFAULT SYSDATE NOT NULL,
    -- Constraints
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

-- =============================================================================
-- TABLE 8: AUDIT_LOG (Standalone — populated only by triggers)
-- Purpose: Tamper-evident log of all critical changes.
--          No FK — log entries must survive even if referenced rows are deleted.
-- =============================================================================
CREATE TABLE audit_log (
    log_id          NUMBER          GENERATED ALWAYS AS IDENTITY NOT NULL,
    table_name      VARCHAR2(50)    NOT NULL,
    operation       VARCHAR2(10)    NOT NULL,
    changed_by      VARCHAR2(50)    NOT NULL,
    change_date     DATE            DEFAULT SYSDATE NOT NULL,
    record_id       VARCHAR2(50),
    old_value       VARCHAR2(4000),
    new_value       VARCHAR2(4000),
    -- Constraints
    CONSTRAINT pk_audit_log         PRIMARY KEY (log_id),
    CONSTRAINT ck_audit_operation   CHECK (operation IN (
                                        'INSERT','UPDATE','DELETE'))
)
TABLESPACE landregistration_data;

-- =============================================================================
-- Verify all tables created
-- =============================================================================
SELECT table_name, tablespace_name, num_rows
FROM user_tables
ORDER BY table_name;

-- =============================================================================
-- END OF SCRIPT
-- =============================================================================
