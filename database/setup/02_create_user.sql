-- =============================================================================
-- Script   : 02_create_user.sql
-- Project  : Land Registration System
-- Student  : Manzi Fred
-- ID       : 26634
-- Group    : A
-- Purpose  : Create the PDB admin user and grant required privileges
-- Run as   : SYSDBA connected to the PDB
-- =============================================================================

-- Step 1: Connect to the PDB (run this in SQL*Plus or SQL Developer)
-- ALTER SESSION SET CONTAINER = mon_26634_fred_landregistration_db;
-- Or connect directly:
-- connect sys/password@localhost:1521/mon_26634_fred_landregistration_db as sysdba

-- Step 2: Verify current container
SHOW CON_NAME;

-- Step 3: Create the PDB admin user
-- Username: firstname_admin = fred_admin
-- Password: fred (lab-only convention — NEVER use weak passwords in production)
CREATE USER fred_admin IDENTIFIED BY fred;

-- Step 4: Grant the DBA role to the admin user
GRANT DBA TO fred_admin;

-- Step 5: Grant additional privileges for full project access
GRANT CREATE SESSION TO fred_admin;
GRANT CREATE TABLE TO fred_admin;
GRANT CREATE VIEW TO fred_admin;
GRANT CREATE PROCEDURE TO fred_admin;
GRANT CREATE TRIGGER TO fred_admin;
GRANT CREATE SEQUENCE TO fred_admin;
GRANT CREATE TYPE TO fred_admin;
GRANT UNLIMITED TABLESPACE TO fred_admin;

-- Step 6: Verify the user was created
SELECT username, account_status, default_tablespace, temporary_tablespace
FROM dba_users
WHERE username = 'FRED_ADMIN';

-- Step 7: Verify roles granted
SELECT grantee, granted_role
FROM dba_role_privs
WHERE grantee = 'FRED_ADMIN';

-- =============================================================================
-- NOTE: Connect as fred_admin to confirm connection
-- connect fred_admin/fred@localhost:1521/mon_26634_fred_landregistration_db
-- SHOW USER;  -- Should display: USER is "FRED_ADMIN"
-- =============================================================================
