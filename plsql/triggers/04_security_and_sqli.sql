-- ============================================================================
-- Student Name : NTWAZANGABO Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : plsql/triggers/04_security_and_sqli.sql
-- Purpose      : Task 6 - Role-based access control & SQL injection prevention
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;
SET SERVEROUTPUT ON;

-- ============================================================================
-- 1. ACCESS CONTROL: Least-Privilege Role & Restricted User
-- Note: Run the USER/ROLE creation lines if connected as a user with CREATE USER/ROLE
-- ============================================================================
BEGIN
  EXECUTE IMMEDIATE 'DROP USER sstore_analyst CASCADE';
EXCEPTION
  WHEN OTHERS THEN NULL;
END;
/

BEGIN
  EXECUTE IMMEDIATE 'DROP ROLE rol_sstore_readonly';
EXCEPTION
  WHEN OTHERS THEN NULL;
END;
/

CREATE ROLE rol_sstore_readonly;
GRANT SELECT ON customer     TO rol_sstore_readonly;
GRANT SELECT ON product      TO rol_sstore_readonly;
GRANT SELECT ON order_header TO rol_sstore_readonly;
GRANT SELECT ON order_item   TO rol_sstore_readonly;
GRANT SELECT ON audit_log    TO rol_sstore_readonly;

CREATE USER sstore_analyst IDENTIFIED BY "Analyst#2026"
  DEFAULT TABLESPACE sstore_data
  QUOTA 0 ON sstore_data;

GRANT CREATE SESSION TO sstore_analyst;
GRANT rol_sstore_readonly TO sstore_analyst;

-- ============================================================================
-- 2. SQL INJECTION PREVENTION: Safe Bind-Variable Procedure vs. Concatenation
-- ============================================================================
CREATE OR REPLACE PROCEDURE prc_safe_customer_search (
    p_segment_input IN  VARCHAR2,
    p_match_count   OUT NUMBER
)
IS
    v_sql VARCHAR2(500);
BEGIN
    -- SAFE APPROACH: Uses bind variable (:1) so malicious input like
    -- "' OR '1'='1" is treated strictly as a literal string value, never SQL code.
    v_sql := 'SELECT COUNT(*) FROM customer WHERE segment = :1';

    EXECUTE IMMEDIATE v_sql INTO p_match_count USING p_segment_input;

    DBMS_OUTPUT.PUT_LINE('Safe search for [' || p_segment_input || '] returned ' || p_match_count || ' row(s).');
EXCEPTION
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20201, 'Search error: ' || SQLERRM);
END prc_safe_customer_search;
/

SHOW ERRORS PROCEDURE prc_safe_customer_search;
