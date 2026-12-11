-- ============================================================
-- Script  : 02_create_user.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Create the PDB admin user and grant all required
--           privileges for the capstone project.
-- Connect : SYSDBA on the PDB
-- ============================================================

-- Confirm you are inside the PDB, not the CDB root
SHOW CON_NAME;

-- Create the admin user
-- Password "fred" is used in the lab environment only.
CREATE USER fred_admin IDENTIFIED BY fred;

-- DBA role covers most needs; additional grants below are
-- listed explicitly so the privileges are visible.
GRANT DBA TO fred_admin;

GRANT CREATE SESSION    TO fred_admin;
GRANT CREATE TABLE      TO fred_admin;
GRANT CREATE VIEW       TO fred_admin;
GRANT CREATE PROCEDURE  TO fred_admin;
GRANT CREATE TRIGGER    TO fred_admin;
GRANT CREATE SEQUENCE   TO fred_admin;
GRANT CREATE TYPE       TO fred_admin;
GRANT UNLIMITED TABLESPACE TO fred_admin;

-- Verify the user
SELECT username, account_status, default_tablespace, temporary_tablespace
FROM dba_users
WHERE username = 'FRED_ADMIN';

-- Verify roles
SELECT grantee, granted_role
FROM dba_role_privs
WHERE grantee = 'FRED_ADMIN';

-- Connect as fred_admin to confirm:
-- connect fred_admin/fred@localhost:1521/mon_26634_fred_landregistration_db
-- SHOW USER;  --> USER is "FRED_ADMIN"
