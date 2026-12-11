-- =============================================================================
-- Script   : 05_verify.sql
-- Project  : Land Registration System
-- Student  : Manzi Fred
-- ID       : 26634
-- Group    : A
-- Purpose  : Verify all Phase 3 objects — PDB, user, tablespaces, archive log
-- Run as   : SYSDBA on CDB for PDB checks; fred_admin on PDB for user checks
-- =============================================================================

-- -----------------------------------------------------------------------
-- SECTION 1: Verify PDB exists and is OPEN
-- Run as: SYSDBA on CDB root
-- -----------------------------------------------------------------------
PROMPT ============================================================
PROMPT  VERIFICATION 1: PDB Status
PROMPT ============================================================

SELECT
    name            AS pdb_name,
    open_mode       AS status,
    restricted,
    con_id
FROM v$pdbs
WHERE UPPER(name) = 'MON_26634_FRED_LANDREGISTRATION_DB';

-- Expected output:
-- PDB_NAME                              STATUS  RESTRICTED  CON_ID
-- MON_26634_FRED_LANDREGISTRATION_DB    READ WRITE  NO      3

-- -----------------------------------------------------------------------
-- SECTION 2: Verify PDB saves state (auto-opens after restart)
-- -----------------------------------------------------------------------
PROMPT ============================================================
PROMPT  VERIFICATION 2: PDB Save State
PROMPT ============================================================

SELECT con_name, state
FROM dba_pdb_saved_states
WHERE UPPER(con_name) = 'MON_26634_FRED_LANDREGISTRATION_DB';

-- Expected output:
-- CON_NAME                              STATE
-- MON_26634_FRED_LANDREGISTRATION_DB    OPEN

-- -----------------------------------------------------------------------
-- SECTION 3: Verify admin user exists and settings are correct
-- Run as: SYSDBA inside the PDB
-- ALTER SESSION SET CONTAINER = mon_26634_fred_landregistration_db;
-- -----------------------------------------------------------------------
PROMPT ============================================================
PROMPT  VERIFICATION 3: Admin User
PROMPT ============================================================

SELECT
    username,
    account_status,
    default_tablespace,
    temporary_tablespace,
    created
FROM dba_users
WHERE username = 'FRED_ADMIN';

-- Expected output:
-- USERNAME   ACCOUNT_STATUS  DEFAULT_TABLESPACE       TEMPORARY_TABLESPACE      CREATED
-- FRED_ADMIN OPEN            LANDREGISTRATION_DATA    LANDREGISTRATION_TEMP     [date]

-- -----------------------------------------------------------------------
-- SECTION 4: Verify DBA role granted to fred_admin
-- -----------------------------------------------------------------------
PROMPT ============================================================
PROMPT  VERIFICATION 4: User Roles
PROMPT ============================================================

SELECT grantee, granted_role, admin_option, default_role
FROM dba_role_privs
WHERE grantee = 'FRED_ADMIN';

-- Expected output:
-- GRANTEE     GRANTED_ROLE  ADMIN_OPTION  DEFAULT_ROLE
-- FRED_ADMIN  DBA           NO            YES

-- -----------------------------------------------------------------------
-- SECTION 5: Verify all tablespaces with size, autoextend and max size
-- -----------------------------------------------------------------------
PROMPT ============================================================
PROMPT  VERIFICATION 5: Tablespaces
PROMPT ============================================================

-- Data and Index tablespaces
SELECT
    df.tablespace_name,
    t.contents,
    t.status,
    ROUND(df.bytes / 1024 / 1024, 2)      AS initial_size_mb,
    df.autoextensible,
    ROUND(df.increment_by * 8192 / 1024 / 1024, 2) AS next_extent_mb,
    DECODE(df.maxbytes, 0, 'UNLIMITED',
        ROUND(df.maxbytes / 1024 / 1024, 2)) AS max_size_mb
FROM dba_data_files df
JOIN dba_tablespaces t ON df.tablespace_name = t.tablespace_name
WHERE df.tablespace_name IN (
    'LANDREGISTRATION_DATA',
    'LANDREGISTRATION_IDX'
)
UNION ALL
-- Temp tablespace
SELECT
    tf.tablespace_name,
    t.contents,
    t.status,
    ROUND(tf.bytes / 1024 / 1024, 2)      AS initial_size_mb,
    tf.autoextensible,
    ROUND(tf.increment_by * 8192 / 1024 / 1024, 2) AS next_extent_mb,
    DECODE(tf.maxbytes, 0, 'UNLIMITED',
        ROUND(tf.maxbytes / 1024 / 1024, 2)) AS max_size_mb
FROM dba_temp_files tf
JOIN dba_tablespaces t ON tf.tablespace_name = t.tablespace_name
WHERE tf.tablespace_name = 'LANDREGISTRATION_TEMP'
ORDER BY tablespace_name;

-- Expected output:
-- TABLESPACE_NAME         CONTENTS   STATUS  INITIAL_SIZE_MB  AUTOEXT  NEXT_MB  MAX_MB
-- LANDREGISTRATION_DATA   PERMANENT  ONLINE  100              YES      10       1024
-- LANDREGISTRATION_IDX    PERMANENT  ONLINE  50               YES      10       500
-- LANDREGISTRATION_TEMP   TEMPORARY  ONLINE  50               YES      10       500

-- -----------------------------------------------------------------------
-- SECTION 6: Verify quota on tablespaces
-- -----------------------------------------------------------------------
PROMPT ============================================================
PROMPT  VERIFICATION 6: Tablespace Quota
PROMPT ============================================================

SELECT
    username,
    tablespace_name,
    DECODE(max_bytes, -1, 'UNLIMITED',
        ROUND(max_bytes / 1024 / 1024, 2)) AS quota_mb,
    ROUND(bytes / 1024 / 1024, 2) AS used_mb
FROM dba_ts_quotas
WHERE username = 'FRED_ADMIN';

-- -----------------------------------------------------------------------
-- SECTION 7: Verify Archive Log mode
-- Run as: SYSDBA on CDB root
-- -----------------------------------------------------------------------
PROMPT ============================================================
PROMPT  VERIFICATION 7: Archive Log Mode
PROMPT ============================================================

SELECT
    name            AS database_name,
    log_mode        AS archive_mode,
    db_unique_name
FROM v$database;

-- -----------------------------------------------------------------------
-- SECTION 8: Connection test — connect as fred_admin
-- Run these manually to confirm connection
-- -----------------------------------------------------------------------
PROMPT ============================================================
PROMPT  VERIFICATION 8: Connection as fred_admin
PROMPT ============================================================
-- connect fred_admin/fred@localhost:1521/mon_26634_fred_landregistration_db
SHOW USER;
SHOW CON_NAME;
SELECT SYSDATE AS current_date FROM dual;

-- =============================================================================
-- END OF VERIFICATION SCRIPT
-- =============================================================================
