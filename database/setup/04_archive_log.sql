-- ============================================================
-- Script  : 04_archive_log.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Check archive log mode and explain why it is a CDB-
--           level setting, not a PDB-level one.
-- Connect : SYSDBA on CDB root (CDB$ROOT)
-- ============================================================

-- ============================================================
-- Why ARCHIVELOG cannot be set per PDB
--
-- ARCHIVELOG mode belongs to the entire Container Database, not
-- to an individual PDB. Oracle redo logs are written at the CDB
-- level by the LGWR process — all PDBs inside a CDB share the
-- same redo stream. The decision to archive those logs can only
-- be made at the CDB level by a user with SYSDBA on the root.
--
-- Enabling ARCHIVELOG requires:
--   1. Shut down the whole CDB (all PDBs go offline).
--   2. Start the CDB in MOUNT mode.
--   3. ALTER DATABASE ARCHIVELOG;
--   4. Open the CDB and re-open the PDBs.
--
-- A PDB admin like fred_admin cannot do this — it would affect
-- every other PDB on the same server. On a shared lab machine,
-- do not change this setting without the DBA's permission.
-- ============================================================

-- Check current container
SHOW CON_NAME;

-- Check archive log mode
ARCHIVE LOG LIST;

SELECT
    name        AS db_name,
    log_mode    AS archive_log_mode,
    db_unique_name
FROM v$database;

-- ============================================================
-- Steps to enable ARCHIVELOG — local installation only
-- Do NOT run on a shared lab server.
-- ============================================================
-- SHUTDOWN IMMEDIATE;
-- STARTUP MOUNT;
-- ALTER DATABASE ARCHIVELOG;
-- ALTER DATABASE OPEN;
-- ALTER PLUGGABLE DATABASE ALL OPEN;
-- ARCHIVE LOG LIST;

-- Check active archive destinations
SELECT dest_id, dest_name, status, target, archiver
FROM v$archive_dest
WHERE status = 'VALID'
ORDER BY dest_id;
