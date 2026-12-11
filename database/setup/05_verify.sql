-- ============================================================
-- Script  : 05_verify.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Verify Phase III setup — PDB, user, tablespaces
--           and archive log.
-- Connect : SYSDBA on CDB for PDB-level checks;
--           fred_admin on PDB for user-level checks.
-- ============================================================

-- ============================================================
-- CHECK 1: PDB exists and is READ WRITE
-- ============================================================
SELECT
    name            AS pdb_name,
    open_mode       AS status,
    restricted,
    con_id
FROM v$pdbs
WHERE UPPER(name) = 'MON_26634_FRED_LANDREGISTRATION_DB';

-- ============================================================
-- CHECK 2: PDB state is saved (auto-opens after restart)
-- ============================================================
SELECT con_name, state
FROM dba_pdb_saved_states
WHERE UPPER(con_name) = 'MON_26634_FRED_LANDREGISTRATION_DB';

-- ============================================================
-- CHECK 3: Admin user account status and tablespace assignments
-- ============================================================
SELECT
    username,
    account_status,
    default_tablespace,
    temporary_tablespace,
    created
FROM dba_users
WHERE username = 'FRED_ADMIN';

-- ============================================================
-- CHECK 4: DBA role granted to fred_admin
-- ============================================================
SELECT grantee, granted_role, admin_option, default_role
FROM dba_role_privs
WHERE grantee = 'FRED_ADMIN';

-- ============================================================
-- CHECK 5: Tablespace sizes and autoextend settings
-- ============================================================
SELECT
    df.tablespace_name,
    t.contents,
    t.status,
    ROUND(df.bytes / 1024 / 1024, 2)                        AS initial_mb,
    df.autoextensible,
    ROUND(df.increment_by * 8192 / 1024 / 1024, 2)          AS next_mb,
    DECODE(df.maxbytes, 0, 'UNLIMITED',
        ROUND(df.maxbytes / 1024 / 1024, 2))                AS max_mb
FROM dba_data_files df
JOIN dba_tablespaces t ON df.tablespace_name = t.tablespace_name
WHERE df.tablespace_name IN (
    'LANDREGISTRATION_DATA','LANDREGISTRATION_IDX'
)
UNION ALL
SELECT
    tf.tablespace_name,
    t.contents,
    t.status,
    ROUND(tf.bytes / 1024 / 1024, 2),
    tf.autoextensible,
    ROUND(tf.increment_by * 8192 / 1024 / 1024, 2),
    DECODE(tf.maxbytes, 0, 'UNLIMITED',
        ROUND(tf.maxbytes / 1024 / 1024, 2))
FROM dba_temp_files tf
JOIN dba_tablespaces t ON tf.tablespace_name = t.tablespace_name
WHERE tf.tablespace_name = 'LANDREGISTRATION_TEMP'
ORDER BY tablespace_name;

-- ============================================================
-- CHECK 6: Tablespace quota for fred_admin
-- ============================================================
SELECT
    username,
    tablespace_name,
    DECODE(max_bytes, -1, 'UNLIMITED',
        ROUND(max_bytes / 1024 / 1024, 2)) AS quota_mb,
    ROUND(bytes / 1024 / 1024, 2)          AS used_mb
FROM dba_ts_quotas
WHERE username = 'FRED_ADMIN';

-- ============================================================
-- CHECK 7: Archive log mode
-- ============================================================
SELECT
    name        AS database_name,
    log_mode    AS archive_mode
FROM v$database;

-- ============================================================
-- CHECK 8: Connection as fred_admin (run manually)
-- connect fred_admin/fred@localhost:1521/mon_26634_fred_landregistration_db
-- ============================================================
SHOW USER;
SHOW CON_NAME;
SELECT SYSDATE AS current_date FROM dual;
