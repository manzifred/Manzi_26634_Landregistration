-- =============================================================================
-- Script   : 01_create_pdb.sql
-- Project  : Land Registration System
-- Student  : Manzi Fred
-- ID       : 26634
-- Group    : A
-- Purpose  : Create the Pluggable Database (PDB) for the capstone project
-- Run as   : SYSDBA on the CDB root (CDB$ROOT)
-- =============================================================================

-- Step 1: Verify you are connected to CDB root
SHOW CON_NAME;

-- Step 2: Check existing PDBs
SELECT pdb_name, status FROM cdb_pdbs ORDER BY pdb_name;

-- Step 3: Create the PDB
-- Naming pattern: GroupName_StudentID_FirstName_ProjectName_DB
-- Group A, ID 26634, Name fred, Project landregistration
CREATE PLUGGABLE DATABASE mon_26634_fred_landregistration_db
  ADMIN USER fred_admin IDENTIFIED BY fred
  ROLES = (DBA)
  DEFAULT TABLESPACE users
    DATAFILE 'mon_26634_fred_landregistration_db_users01.dbf'
    SIZE 100M AUTOEXTEND ON NEXT 10M MAXSIZE UNLIMITED
  PATH_PREFIX = '/opt/oracle/oradata/mon_26634_fred_landregistration_db/'
  FILE_NAME_CONVERT = (
    '/opt/oracle/oradata/ORCLCDB/pdbseed/',
    '/opt/oracle/oradata/mon_26634_fred_landregistration_db/'
  );

-- Step 4: Open the PDB
ALTER PLUGGABLE DATABASE mon_26634_fred_landregistration_db OPEN;

-- Step 5: Save state so the PDB opens automatically after CDB restart
ALTER PLUGGABLE DATABASE mon_26634_fred_landregistration_db SAVE STATE;

-- Step 6: Verify the PDB is open
SELECT name, open_mode FROM v$pdbs
WHERE name = 'MON_26634_FRED_LANDREGISTRATION_DB';

-- =============================================================================
-- END OF SCRIPT
-- =============================================================================
