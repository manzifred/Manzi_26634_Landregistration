-- ============================================================
-- Script  : audit_log_queries.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Queries against ACCESS_AUDIT_LOG and AUDIT_LOG
--           for monitoring, reporting and investigation.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

-- ============================================================
-- QUERY 1: All attempts today (allowed and denied)
-- ============================================================
SELECT
    audit_id,
    db_user,
    action_date,
    action_time,
    table_name,
    operation,
    result,
    reason
FROM access_audit_log
WHERE TRUNC(action_date) = TRUNC(SYSDATE)
ORDER BY audit_id;

-- ============================================================
-- QUERY 2: All denied attempts (any date)
-- ============================================================
SELECT
    audit_id,
    db_user,
    action_date,
    action_time,
    table_name,
    operation,
    reason
FROM access_audit_log
WHERE result = 'DENIED'
ORDER BY action_date DESC, audit_id DESC;

-- ============================================================
-- QUERY 3: Summary — denied vs allowed per table
-- ============================================================
SELECT
    table_name,
    operation,
    result,
    COUNT(*) AS attempt_count
FROM access_audit_log
GROUP BY table_name, operation, result
ORDER BY table_name, operation, result;

-- ============================================================
-- QUERY 4: Which users tried to do DML on restricted days?
-- ============================================================
SELECT
    db_user,
    COUNT(*) AS denied_attempts,
    MIN(action_date) AS first_attempt,
    MAX(action_date) AS last_attempt
FROM access_audit_log
WHERE result = 'DENIED'
GROUP BY db_user
ORDER BY denied_attempts DESC;

-- ============================================================
-- QUERY 5: Cross-reference with the main AUDIT_LOG
-- Show all data changes (from Phase 5 triggers) alongside
-- the access audit to get a full picture of activity.
-- ============================================================
SELECT
    'ACCESS' AS log_source,
    TO_CHAR(action_date,'DD-MON-YYYY') AS log_date,
    action_time AS log_time,
    db_user AS changed_by,
    table_name,
    operation,
    result,
    reason AS detail
FROM access_audit_log
WHERE TRUNC(action_date) = TRUNC(SYSDATE)
UNION ALL
SELECT
    'DATA',
    TO_CHAR(change_date,'DD-MON-YYYY'),
    TO_CHAR(change_date,'HH24:MI:SS'),
    changed_by,
    table_name,
    operation,
    'COMMITTED',
    'old=' || NVL(old_value,'NULL') || ' new=' || NVL(new_value,'NULL')
FROM audit_log
WHERE TRUNC(change_date) = TRUNC(SYSDATE)
ORDER BY log_date, log_time;

-- ============================================================
-- QUERY 6: Check HOLIDAYS table — upcoming month's holidays
-- ============================================================
SELECT
    holiday_date,
    TO_CHAR(holiday_date,'DY','NLS_DATE_LANGUAGE=AMERICAN') AS day_of_week,
    holiday_name,
    country
FROM holidays
WHERE TRUNC(holiday_date,'MM') IN (
    TRUNC(SYSDATE,'MM'),
    ADD_MONTHS(TRUNC(SYSDATE,'MM'),1)
)
ORDER BY holiday_date;
