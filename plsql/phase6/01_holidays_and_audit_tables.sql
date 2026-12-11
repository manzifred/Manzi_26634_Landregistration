-- ============================================================
-- Script  : 01_holidays_and_audit_tables.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Create the HOLIDAYS reference table and the
--           ACCESS_AUDIT_LOG table that records every DML
--           attempt, whether allowed or denied.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- Run     : Run this script first, before any triggers.
-- ============================================================

-- ============================================================
-- TABLE 1: HOLIDAYS
-- Stores public holiday dates. The triggers query this table
-- to decide whether today is a restricted day.
-- A unique constraint on holiday_date prevents the same date
-- being entered twice.
-- ============================================================
CREATE TABLE holidays (
    holiday_id      NUMBER          GENERATED ALWAYS AS IDENTITY NOT NULL,
    holiday_date    DATE            NOT NULL,
    holiday_name    VARCHAR2(100)   NOT NULL,
    country         VARCHAR2(50)    DEFAULT 'Rwanda' NOT NULL,
    created_by      VARCHAR2(50)    DEFAULT USER NOT NULL,
    created_date    DATE            DEFAULT SYSDATE NOT NULL,
    CONSTRAINT pk_holidays          PRIMARY KEY (holiday_id),
    CONSTRAINT uq_holidays_date     UNIQUE (holiday_date),
    CONSTRAINT ck_holidays_country  CHECK (country IN ('Rwanda','Global'))
);

-- ============================================================
-- TABLE 2: ACCESS_AUDIT_LOG
-- Records every INSERT, UPDATE and DELETE attempt on the
-- protected tables. The RESULT column stores 'ALLOWED' or
-- 'DENIED'. No foreign keys — this table must keep its rows
-- even if referenced data is later deleted.
-- ============================================================
CREATE TABLE access_audit_log (
    audit_id        NUMBER          GENERATED ALWAYS AS IDENTITY NOT NULL,
    db_user         VARCHAR2(100)   NOT NULL,
    action_date     DATE            DEFAULT SYSDATE NOT NULL,
    action_time     VARCHAR2(8)     NOT NULL,
    table_name      VARCHAR2(50)    NOT NULL,
    operation       VARCHAR2(10)    NOT NULL,
    result          VARCHAR2(7)     NOT NULL,
    reason          VARCHAR2(200),
    CONSTRAINT pk_access_audit_log  PRIMARY KEY (audit_id),
    CONSTRAINT ck_aal_operation     CHECK (operation IN ('INSERT','UPDATE','DELETE')),
    CONSTRAINT ck_aal_result        CHECK (result    IN ('ALLOWED','DENIED'))
);

-- ============================================================
-- Load Rwanda public holidays for the upcoming months.
-- These are the standard Rwandan public holidays.
-- Dates are set to midnight (00:00:00) so the date comparison
-- in the trigger uses TRUNC(SYSDATE) = TRUNC(holiday_date).
-- ============================================================
INSERT INTO holidays (holiday_date, holiday_name) VALUES
    (DATE '2026-01-01', 'New Year''s Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES
    (DATE '2026-02-01', 'Heroes Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES
    (DATE '2026-04-07', 'Genocide Memorial Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES
    (DATE '2026-05-01', 'Labour Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES
    (DATE '2026-07-01', 'Independence Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES
    (DATE '2026-07-04', 'Liberation Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES
    (DATE '2026-08-15', 'Assumption Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES
    (DATE '2026-12-25', 'Christmas Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES
    (DATE '2026-12-26', 'Boxing Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES
    (DATE '2027-01-01', 'New Year''s Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES
    (DATE '2027-04-07', 'Genocide Memorial Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES
    (DATE '2027-05-01', 'Labour Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES
    (DATE '2027-07-01', 'Independence Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES
    (DATE '2027-07-04', 'Liberation Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES
    (DATE '2027-12-25', 'Christmas Day');
INSERT INTO holidays (holiday_date, holiday_name) VALUES
    (DATE '2027-12-26', 'Boxing Day');

COMMIT;

-- Verify
SELECT holiday_date, holiday_name FROM holidays ORDER BY holiday_date;
SELECT COUNT(*) AS total_holidays FROM holidays;
