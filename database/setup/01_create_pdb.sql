-- ============================================================
-- Script  : 01_create_pdb.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Create the PDB for the capstone project.
-- Connect : SYSDBA on CDB root (CDB$ROOT)
-- ============================================================

-- Confirm you are on the CDB root before running anything
SHOW CON_NAME;

-- Check which PDBs already exist
SELECT pdb_name, status FROM cdb_pdbs ORDER BY pdb_name;

-- Create the PDB
-- Naming: GroupName_StudentID_FirstName_ProjectName_DB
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

-- Open the PDB
ALTER PLUGGABLE DATABASE mon_26634_fred_landregistration_db OPEN;

-- Save state so it opens automatically after a CDB restart
ALTER PLUGGABLE DATABASE mon_26634_fred_landregistration_db SAVE STATE;

-- Confirm the PDB is open
SELECT name, open_mode FROM v$pdbs
WHERE name = 'MON_26634_FRED_LANDREGISTRATION_DB';
