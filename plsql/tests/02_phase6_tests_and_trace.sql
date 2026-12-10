-- ============================================================================
-- Student Name : NTWAZANGABO Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : tests/02_phase6_tests_and_trace.sql
-- Purpose      : Task 5 & Tests - Weekday/Weekend/Holiday triggers, SQLi, & SQL Trace
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;
SET SERVEROUTPUT ON SIZE UNLIMITED;

-- Show current PDB name for screenshot evidence
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb FROM dual;

-- ============================================================================
-- PART A: TRIGGER & AUDIT LOG TESTS (Weekday, Weekend, Holiday)
-- ============================================================================
DECLARE
    v_test_cust_id   customer.customer_id%TYPE := 'TST-CUST-901';
    v_upcoming_hol   DATE;
    v_sqli_count     NUMBER;
BEGIN
    DBMS_OUTPUT.PUT_LINE('==========================================================');
    DBMS_OUTPUT.PUT_LINE('TEST 1: WEEKDAY DML (INSERT, UPDATE, DELETE) -> MUST DENY');
    DBMS_OUTPUT.PUT_LINE('==========================================================');
    -- Simulate Wednesday 2026-12-09
    pkg_audit_ctx.g_test_date := DATE '2026-12-09';

    BEGIN
        INSERT INTO customer VALUES (v_test_cust_id, 'Weekday Test User', 'Consumer');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - INSERT DENIED] ' || SQLERRM);
    END;

    BEGIN
        UPDATE customer SET segment = 'Corporate' WHERE ROWNUM = 1;
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - UPDATE DENIED] ' || SQLERRM);
    END;

    BEGIN
        DELETE FROM customer WHERE customer_id = 'NON-EXISTENT-ID';
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - DELETE DENIED] ' || SQLERRM);
    END;

    DBMS_OUTPUT.PUT_LINE('==========================================================');
    DBMS_OUTPUT.PUT_LINE('TEST 2: WEEKEND DML (SATURDAY) -> MUST ALLOW');
    DBMS_OUTPUT.PUT_LINE('==========================================================');
    -- Simulate Saturday 2026-12-12 (not a holiday)
    pkg_audit_ctx.g_test_date := DATE '2026-12-12';

    INSERT INTO customer VALUES (v_test_cust_id, 'Weekend Allowed User', 'Consumer');
    DBMS_OUTPUT.PUT_LINE('[PASS - WEEKEND INSERT ALLOWED] Inserted ' || v_test_cust_id);

    -- Clean up test row while still on simulated weekend
    DELETE FROM customer WHERE customer_id = v_test_cust_id;
    DBMS_OUTPUT.PUT_LINE('[PASS - WEEKEND CLEANUP ALLOWED] Removed ' || v_test_cust_id);

    DBMS_OUTPUT.PUT_LINE('==========================================================');
    DBMS_OUTPUT.PUT_LINE('TEST 3: UPCOMING-MONTH HOLIDAY DML -> MUST DENY');
    DBMS_OUTPUT.PUT_LINE('==========================================================');
    SELECT MIN(holiday_date) INTO v_upcoming_hol FROM holidays WHERE is_active = 'Y';
    pkg_audit_ctx.g_test_date := v_upcoming_hol;

    BEGIN
        INSERT INTO customer VALUES (v_test_cust_id, 'Holiday Test User', 'Consumer');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - HOLIDAY INSERT DENIED] ' || SQLERRM);
    END;

    DBMS_OUTPUT.PUT_LINE('==========================================================');
    DBMS_OUTPUT.PUT_LINE('TEST 4: SQL INJECTION PREVENTION TEST');
    DBMS_OUTPUT.PUT_LINE('==========================================================');
    -- Malicious SQL injection payload passed to bind-variable procedure
    prc_safe_customer_search(''' OR ''1''=''1', v_sqli_count);
    IF v_sqli_count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('[PASS - SQLi BLOCKED] Malicious payload returned 0 rows.');
    END IF;

    -- Reset simulated date back to NULL (production SYSDATE mode)
    pkg_audit_ctx.g_test_date := NULL;
    COMMIT;
END;
/

-- Verify AUDIT_LOG recorded both ALLOWED and DENIED attempts with user name
SELECT audit_id,
       db_user,
       TO_CHAR(attempt_time, 'YYYY-MM-DD HH24:MI:SS') AS attempt_time,
       table_name,
       operation_type,
       result_status,
       SUBSTR(reason_msg, 1, 60) AS reason_summary
FROM audit_log
ORDER BY audit_id DESC
FETCH FIRST 10 ROWS ONLY;

-- ============================================================================
-- PART B: SQL TRACE FOR TWO CONTRASTING TRANSACTIONS (Task 5)
-- ============================================================================
-- Transaction 1: Row-by-row PL/SQL loop queries (Higher Parse/Execute overhead)
ALTER SESSION SET tracefile_identifier = 'SSTORE_TXN1_ROWBYROW';
ALTER SESSION SET sql_trace = TRUE;

DECLARE
    v_total NUMBER := 0;
    v_val   NUMBER;
BEGIN
    FOR r IN (SELECT order_id FROM order_header WHERE ROWNUM <= 50) LOOP
        SELECT NVL(SUM(sales), 0) INTO v_val FROM order_item WHERE order_id = r.order_id;
        v_total := v_total + v_val;
    END LOOP;
END;
/

ALTER SESSION SET sql_trace = FALSE;

-- Transaction 2: Single Set-Based / Bulk Aggregation Query (Lower Execute overhead)
ALTER SESSION SET tracefile_identifier = 'SSTORE_TXN2_SETBASED';
ALTER SESSION SET sql_trace = TRUE;

DECLARE
    v_total NUMBER := 0;
BEGIN
    SELECT NVL(SUM(oi.sales), 0)
      INTO v_total
      FROM order_item oi
     WHERE oi.order_id IN (SELECT order_id FROM order_header WHERE ROWNUM <= 50);
END;
/

ALTER SESSION SET sql_trace = FALSE;

-- Display the exact folder path on your machine where Oracle saved the .trc files!
SELECT value AS trace_directory
FROM v$diag_info
WHERE name = 'Diag Trace';
