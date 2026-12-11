-- ============================================================
-- Script  : 04_security_and_injection.sql
-- Student : Manzi Fred
-- ID      : 26634
-- Group   : A
-- Project : Land Registration System
-- Purpose : Role-based access control and SQL injection
--           prevention. Creates two roles: land_read_role
--           (SELECT only) and land_write_role (INSERT/UPDATE).
--           Demonstrates injection via dynamic SQL and shows
--           the safe parameterised alternative.
-- Connect : fred_admin @ man_26634_fred_landregistration_db
-- ============================================================

-- ============================================================
-- SECTION 1: Create roles
-- ============================================================

-- Read-only role: for APEX dashboard users and report consumers
CREATE ROLE land_read_role;

-- Write role: for land registration officers
CREATE ROLE land_write_role;

-- ============================================================
-- SECTION 2: Grant privileges to roles
-- ============================================================

-- Read-only role gets SELECT on all main tables and views
GRANT SELECT ON owner          TO land_read_role;
GRANT SELECT ON location       TO land_read_role;
GRANT SELECT ON parcel         TO land_read_role;
GRANT SELECT ON registration   TO land_read_role;
GRANT SELECT ON valuation      TO land_read_role;
GRANT SELECT ON transfer       TO land_read_role;
GRANT SELECT ON dispute        TO land_read_role;
GRANT SELECT ON audit_log      TO land_read_role;
GRANT SELECT ON access_audit_log TO land_read_role;
GRANT SELECT ON holidays       TO land_read_role;

-- Views
GRANT SELECT ON vw_parcel_full_details   TO land_read_role;
GRANT SELECT ON vw_registration_summary TO land_read_role;
GRANT SELECT ON vw_active_registrations  TO land_read_role;
GRANT SELECT ON vw_transfer_history      TO land_read_role;

-- Write role gets EXECUTE on the package only.
-- Officers never INSERT/UPDATE/DELETE directly — they go through
-- the package, which enforces all business rules.
GRANT EXECUTE ON land_pkg TO land_write_role;

-- Write role also inherits read privileges
GRANT land_read_role TO land_write_role;

-- ============================================================
-- SECTION 3: Create demo users
-- ============================================================

-- Read-only user: dashboard viewer
CREATE USER land_viewer IDENTIFIED BY viewer_pass_2026;
GRANT CREATE SESSION TO land_viewer;
GRANT land_read_role TO land_viewer;

-- Officer user: can run package procedures
CREATE USER land_officer IDENTIFIED BY officer_pass_2026;
GRANT CREATE SESSION TO land_officer;
GRANT land_write_role TO land_officer;

-- ============================================================
-- SECTION 4: Prove access control works
-- ============================================================

-- Test A: land_viewer cannot INSERT directly
-- Expected: ORA-01031 insufficient privileges
-- connect land_viewer/viewer_pass_2026@localhost:1521/mon_26634_fred_landregistration_db
-- INSERT INTO fred_admin.parcel (parcel_id, owner_id, location_id, land_type, size_m2)
-- VALUES ('P_SEC01','O001','L001','Residential',300);

-- Test B: land_officer cannot INSERT directly either
-- Expected: ORA-01031 insufficient privileges
-- connect land_officer/officer_pass_2026@localhost:1521/mon_26634_fred_landregistration_db
-- INSERT INTO fred_admin.parcel (parcel_id, owner_id, location_id, land_type, size_m2)
-- VALUES ('P_SEC02','O001','L001','Residential',300);

-- Test C: land_officer CAN call the package procedure
-- BEGIN fred_admin.land_pkg.register_parcel(...); END;
-- This works because EXECUTE ON land_pkg is granted.

-- ============================================================
-- SECTION 5: SQL injection — unsafe version (do not use)
-- This procedure concatenates user input directly into SQL.
-- An attacker can inject SQL by passing crafted input.
-- ============================================================
CREATE OR REPLACE PROCEDURE search_parcel_unsafe (
    p_land_type IN VARCHAR2
) AS
    v_sql   VARCHAR2(500);
    v_count NUMBER;
BEGIN
    -- UNSAFE: input concatenated directly into the SQL string.
    -- If p_land_type is passed as:
    --   'Residential'' OR ''1''=''1'
    -- the WHERE clause becomes:
    --   WHERE land_type = 'Residential' OR '1'='1'
    -- which returns every row in the table regardless of type.
    v_sql := 'SELECT COUNT(*) FROM parcel WHERE land_type = ''' ||
              p_land_type || '''';
    EXECUTE IMMEDIATE v_sql INTO v_count;
    DBMS_OUTPUT.PUT_LINE('Unsafe result count: ' || v_count);
END search_parcel_unsafe;
/

-- ============================================================
-- SECTION 6: SQL injection — safe version (parameterised)
-- Using a bind variable (:1) means Oracle parses the query
-- once and substitutes the value at execution time. The input
-- is treated purely as a data value, never as SQL syntax.
-- No matter what string the user passes, it cannot alter the
-- structure of the query.
-- ============================================================
CREATE OR REPLACE PROCEDURE search_parcel_safe (
    p_land_type IN VARCHAR2
) AS
    v_sql   VARCHAR2(500);
    v_count NUMBER;
BEGIN
    -- SAFE: bind variable :1 substituted at execution time.
    -- Even if p_land_type = 'Residential'' OR ''1''=''1',
    -- Oracle treats the entire string as a literal value to
    -- compare against land_type, not as SQL syntax.
    v_sql := 'SELECT COUNT(*) FROM parcel WHERE land_type = :1';
    EXECUTE IMMEDIATE v_sql INTO v_count USING p_land_type;
    DBMS_OUTPUT.PUT_LINE('Safe result count: ' || v_count);
END search_parcel_safe;
/

-- ============================================================
-- SECTION 7: Demonstrate the injection attempt
-- ============================================================
SET SERVEROUTPUT ON;

PROMPT === SQL Injection test ===;
DECLARE
    v_injection VARCHAR2(100) := 'Residential'' OR ''1''=''1';
BEGIN
    DBMS_OUTPUT.PUT_LINE('Injection string: ' || v_injection);

    DBMS_OUTPUT.PUT_LINE('--- Unsafe procedure:');
    search_parcel_unsafe(v_injection);
    -- Returns ALL rows — the OR 1=1 opens the entire table.

    DBMS_OUTPUT.PUT_LINE('--- Safe procedure:');
    search_parcel_safe(v_injection);
    -- Returns 0 — no land_type literally equals that string.
END;
/

-- ============================================================
-- SECTION 8: Revoke direct table access from PUBLIC
-- Confirm that no unauthenticated user can reach the tables.
-- ============================================================
REVOKE ALL ON parcel        FROM PUBLIC;
REVOKE ALL ON registration  FROM PUBLIC;
REVOKE ALL ON transfer      FROM PUBLIC;
REVOKE ALL ON valuation     FROM PUBLIC;
REVOKE ALL ON dispute       FROM PUBLIC;
REVOKE ALL ON owner         FROM PUBLIC;
REVOKE ALL ON location      FROM PUBLIC;
REVOKE ALL ON audit_log     FROM PUBLIC;
