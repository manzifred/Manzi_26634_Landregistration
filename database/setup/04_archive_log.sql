-- =============================================================================
-- Script   : 04_archive_log.sql
-- Project  : Land Registration System
-- Student  : Manzi Fred
-- ID       : 26634
-- Group    : A
-- Purpose  : Check archive log mode and explain CDB vs PDB scope
-- Run as   : SYSDBA on the CDB root (CDB$ROOT)
-- =============================================================================

-- -----------------------------------------------------------------------
-- IMPORTANT EXPLANATION — Why ARCHIVELOG cannot be set per PDB
-- -----------------------------------------------------------------------
--
-- ARCHIVELOG mode is a setting that belongs to the entire Container Database
-- (CDB), not to any individual Pluggable Database (PDB).
--
-- When Oracle redo logs are written, they are written at the CDB level by the
-- LGWR background process — all PDBs inside one CDB share the same redo log
-- stream. Because the redo logs are global to the CDB, the decision to archive
-- them (ARCHIVELOG mode) or not (NOARCHIVELOG mode) can only be made at the
-- CDB level by a user with SYSDBA privilege on the CDB root.
--
-- Enabling ARCHIVELOG mode requires:
--   1. Shutting down the entire CDB (all PDBs go offline)
--   2. Starting the CDB in MOUNT mode
--   3. Running: ALTER DATABASE ARCHIVELOG;
--   4. Opening the CDB and all PDBs again
--
-- A PDB admin user (like fred_admin) does not have the authority to change
-- this setting — it would affect all other PDBs on the same server.
-- On a shared lab server, this must NEVER be changed without DBA approval.
-- -----------------------------------------------------------------------

-- Step 1: Connect to CDB root to check archive log mode
-- connect sys/password@localhost:1521/ORCLCDB as sysdba

-- Step 2: Check current archive log mode
ARCHIVE LOG LIST;

-- Alternative query:
SELECT
    name       AS db_name,
    log_mode   AS archive_log_mode,
    db_unique_name
FROM v$database;

-- Step 3: Check if running on CDB root
SHOW CON_NAME;
SELECT cdb FROM v$database;

-- -----------------------------------------------------------------------
-- Steps to enable ARCHIVELOG mode (LOCAL installation only)
-- DO NOT run on shared lab server
-- -----------------------------------------------------------------------

-- Step A: Shut down the CDB cleanly
-- SHUTDOWN IMMEDIATE;

-- Step B: Start CDB in MOUNT mode (not OPEN)
-- STARTUP MOUNT;

-- Step C: Enable ARCHIVELOG mode
-- ALTER DATABASE ARCHIVELOG;

-- Step D: Open the CDB
-- ALTER DATABASE OPEN;

-- Step E: Verify
-- ARCHIVE LOG LIST;

-- Step F: Re-open all PDBs
-- ALTER PLUGGABLE DATABASE ALL OPEN;

-- Step G: Verify archive log mode is now ARCHIVELOG
-- SELECT name, log_mode FROM v$database;

-- -----------------------------------------------------------------------
-- Step 4: Check archive log destinations (informational)
-- -----------------------------------------------------------------------
SELECT dest_id, dest_name, status, target, archiver, schedule
FROM v$archive_dest
WHERE status = 'VALID'
ORDER BY dest_id;

-- =============================================================================
-- END OF SCRIPT
-- =============================================================================
