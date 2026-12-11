-- ============================================================
-- Script  : 03_tablespaces.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Create the data, index and temp tablespaces and
--           assign them to fred_admin.
-- Connect : SYSDBA on the PDB mon_26634_fred_landregistration_db
-- ============================================================

SHOW CON_NAME;

-- Data tablespace — holds all table segments
CREATE TABLESPACE landregistration_data
  DATAFILE 'landregistration_data01.dbf'
  SIZE 100M
  AUTOEXTEND ON NEXT 10M MAXSIZE 1G
  EXTENT MANAGEMENT LOCAL
  SEGMENT SPACE MANAGEMENT AUTO;

-- Index tablespace — holds all index segments
-- Keeping indexes separate from data makes tablespace maintenance
-- easier and allows different storage settings per segment type.
CREATE TABLESPACE landregistration_idx
  DATAFILE 'landregistration_idx01.dbf'
  SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M
  EXTENT MANAGEMENT LOCAL
  SEGMENT SPACE MANAGEMENT AUTO;

-- Temp tablespace — used for sort and hash operations
CREATE TEMPORARY TABLESPACE landregistration_temp
  TEMPFILE 'landregistration_temp01.dbf'
  SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- Assign tablespaces to fred_admin
ALTER USER fred_admin
  DEFAULT TABLESPACE   landregistration_data
  TEMPORARY TABLESPACE landregistration_temp;

-- Grant unlimited quota on both permanent tablespaces
ALTER USER fred_admin QUOTA UNLIMITED ON landregistration_data;
ALTER USER fred_admin QUOTA UNLIMITED ON landregistration_idx;

-- Verify tablespace sizes and autoextend settings
SELECT
    tablespace_name,
    status,
    contents,
    ROUND(bytes / 1024 / 1024, 2)    AS size_mb,
    autoextensible,
    ROUND(maxbytes / 1024 / 1024, 2) AS max_size_mb
FROM dba_data_files
WHERE tablespace_name IN (
    'LANDREGISTRATION_DATA',
    'LANDREGISTRATION_IDX'
)
UNION ALL
SELECT
    tablespace_name,
    status,
    contents,
    ROUND(bytes / 1024 / 1024, 2)    AS size_mb,
    autoextensible,
    ROUND(maxbytes / 1024 / 1024, 2) AS max_size_mb
FROM dba_temp_files
WHERE tablespace_name = 'LANDREGISTRATION_TEMP'
ORDER BY tablespace_name;

-- Verify fred_admin default and temp tablespace
SELECT username, default_tablespace, temporary_tablespace
FROM dba_users
WHERE username = 'FRED_ADMIN';

-- Verify quota
SELECT
    username,
    tablespace_name,
    DECODE(max_bytes, -1, 'UNLIMITED',
           ROUND(max_bytes / 1024 / 1024, 2)) AS quota_mb
FROM dba_ts_quotas
WHERE username = 'FRED_ADMIN';
