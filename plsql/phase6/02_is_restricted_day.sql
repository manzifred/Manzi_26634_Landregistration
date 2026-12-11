-- ============================================================
-- Script  : 02_is_restricted_day.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Function that returns TRUE if today is a weekday
--           (Mon–Fri) or a public holiday, FALSE otherwise.
--           Used by the compound trigger to decide whether to
--           allow or deny DML on the protected tables.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

CREATE OR REPLACE FUNCTION is_restricted_day (
    p_check_date IN DATE DEFAULT SYSDATE
) RETURN BOOLEAN
AS
    v_day_name      VARCHAR2(10);
    v_holiday_count NUMBER;
    v_check_date    DATE;
BEGIN
    -- Truncate to midnight so time-of-day does not affect the comparison
    v_check_date := TRUNC(p_check_date);

    -- TO_CHAR with 'DY' returns MON, TUE, WED, THU, FRI, SAT, SUN
    -- NLS_DATE_LANGUAGE = 'AMERICAN' makes this consistent regardless
    -- of the database locale setting on the server.
    v_day_name := TO_CHAR(v_check_date, 'DY', 'NLS_DATE_LANGUAGE=AMERICAN');

    -- Monday through Friday are restricted (land office is closed to DML
    -- during business hours to protect data integrity).
    -- Saturday and Sunday are allowed.
    IF v_day_name IN ('MON','TUE','WED','THU','FRI') THEN
        RETURN TRUE;
    END IF;

    -- Even on a weekend, public holidays are restricted.
    -- "Upcoming month" means: the holiday falls in the same calendar month
    -- as the check date, or in the next calendar month.
    -- This covers the scenario at month-end: on 30 November, a holiday on
    -- 1 December is already in scope.
    -- At year-end: on 31 December, a holiday on 1 January next year is
    -- also in scope because ADD_MONTHS(TRUNC(v_check_date,'MM'),1) crosses
    -- the year boundary correctly.
    SELECT COUNT(*) INTO v_holiday_count
    FROM holidays
    WHERE TRUNC(holiday_date) = v_check_date
    AND TRUNC(holiday_date, 'MM') IN (
        TRUNC(v_check_date, 'MM'),
        ADD_MONTHS(TRUNC(v_check_date, 'MM'), 1)
    );

    IF v_holiday_count > 0 THEN
        RETURN TRUE;
    END IF;

    RETURN FALSE;
END is_restricted_day;
/

SHOW ERRORS FUNCTION is_restricted_day;

-- ============================================================
-- Quick test: check a known weekday, weekend and holiday
-- (Cannot call a BOOLEAN-returning function directly in SQL,
--  so we wrap it in a PL/SQL block.)
-- ============================================================
SET SERVEROUTPUT ON;

DECLARE
    PROCEDURE check_day (p_date DATE, p_label VARCHAR2) IS
    BEGIN
        IF is_restricted_day(p_date) THEN
            DBMS_OUTPUT.PUT_LINE(p_label || ' (' ||
                TO_CHAR(p_date,'DY DD-MON-YYYY',
                        'NLS_DATE_LANGUAGE=AMERICAN') ||
                ') => RESTRICTED');
        ELSE
            DBMS_OUTPUT.PUT_LINE(p_label || ' (' ||
                TO_CHAR(p_date,'DY DD-MON-YYYY',
                        'NLS_DATE_LANGUAGE=AMERICAN') ||
                ') => ALLOWED');
        END IF;
    END check_day;
BEGIN
    check_day(DATE '2026-12-28', 'Monday weekday');
    check_day(DATE '2026-12-27', 'Sunday weekend');
    check_day(DATE '2026-12-25', 'Christmas Day holiday');
    check_day(DATE '2026-12-26', 'Boxing Day holiday');
    check_day(SYSDATE,           'Today');
END;
/
