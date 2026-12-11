-- =============================================================================
-- Script   : 03_tablespaces.sql
-- Project  : Land Registration System
-- Student  : Manzi Fred
-- ID       : 26634
-- Group    : A
-- Purpose  : Create tablespaces for data, indexes, and temporary segments
-- Run as   : SYSDBA connected to the PDB mon_26634_fred_landregistration_db
-- =============================================================================

-- Step 1: Verify current container
SHOW CON_NAME;

-- -----------------------------------------------------------------------
-- Step 2: Create DATA tablespace
-- Name   : landregistration_data
-- Size   : 100M initial, AUTOEXTEND ON, 10M increments, max 1G
-- -----------------------------------------------------------------------
CREATE TABLESPACE landregistration_data
  DATAFILE 'landregistration_data01.dbf'
  SIZE 100M
  AUTOEXTEND ON NEXT 10M MAXSIZE 1G
  EXTENT MANAGEMENT LOCAL
  SEGMENT SPACE MANAGEMENT AUTO;

-- -----------------------------------------------------------------------
-- Step 3: Create INDEX tablespace
-- Name   : landregistration_idx
-- Size   : 50M initial, AUTOEXTEND ON, 10M increments, max 500M
-- -----------------------------------------------------------------------
CREATE TABLESPACE landregistration_idx
  DATAFILE 'landregistration_idx01.dbf'
  SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M
  EXTENT MANAGEMENT LOCAL
  SEGMENT SPACE MANAGEMENT AUTO;

-- -----------------------------------------------------------------------
-- Step 4: Create TEMPORARY tablespace
-- Name   : landregistration_temp
-- Size   : 50M initial, AUTOEXTEND ON, 10M increments, max 500M
-- -----------------------------------------------------------------------
CREATE TEMPORARY TABLESPACE landregistration_temp
  TEMPFILE 'landregistration_temp01.dbf'
  SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- -----------------------------------------------------------------------
-- Step 5: Assign tablespaces to fred_admin
-- Default tablespace : landregistration_data
-- Temporary tablespace: landregistration_temp
-- -----------------------------------------------------------------------
ALTER USER fred_admin
  DEFAULT TABLESPACE landregistration_data
  TEMPORARY TABLESPACE landregistration_temp;

-- -----------------------------------------------------------------------
-- Step 6: Grant UNLIMITED QUOTA on data and index tablespaces
-- -----------------------------------------------------------------------
ALTER USER fred_admin QUOTA UNLIMITED ON landregistration_data;
ALTER USER fred_admin QUOTA UNLIMITED ON landregistration_idx;

-- -----------------------------------------------------------------------
-- Step 7: Verify tablespaces were created correctly
-- -----------------------------------------------------------------------
SELECT
    tablespace_name,
    status,
    contents,
    ROUND(bytes / 1024 / 1024, 2) AS size_mb,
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
    ROUND(bytes / 1024 / 1024, 2) AS size_mb,
    autoextensible,
    ROUND(maxbytes / 1024 / 1024, 2) AS max_size_mb
FROM dba_temp_files
WHERE tablespace_name = 'LANDREGISTRATION_TEMP'
ORDER BY tablespace_name;

-- Step 8: Verify fred_admin tablespace assignments
SELECT
    username,
    default_tablespace,
    temporary_tablespace
FROM dba_users
WHERE username = 'FRED_ADMIN';

-- Step 9: Verify quota
SELECT
    username,
    tablespace_name,
    DECODE(max_bytes, -1, 'UNLIMITED', ROUND(max_bytes/1024/1024,2)) AS quota_mb
FROM dba_ts_quotas
WHERE username = 'FRED_ADMIN';

-- =============================================================================
-- END OF SCRIPT
-- =============================================================================
