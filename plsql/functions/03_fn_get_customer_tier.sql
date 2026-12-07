-- ============================================================================
-- Student Name : NTWAZANGABO Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : plsql/functions/03_fn_get_customer_tier.sql
-- Purpose      : Lookup function - Classify customer loyalty tier by total spend
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;

CREATE OR REPLACE FUNCTION fn_get_customer_tier (
    p_customer_id IN customer.customer_id%TYPE
) RETURN VARCHAR2
IS
    v_lifetime_sales  NUMBER(12,2) := 0;
    v_cust_exists     NUMBER := 0;
    c_gold_threshold  CONSTANT NUMBER := 5000;
    c_silver_threshold CONSTANT NUMBER := 1500;
    e_cust_not_found  EXCEPTION;
BEGIN
    SELECT COUNT(*)
      INTO v_cust_exists
      FROM customer
     WHERE customer_id = p_customer_id;

    IF v_cust_exists = 0 THEN
        RAISE e_cust_not_found;
    END IF;

    SELECT NVL(SUM(oi.sales), 0)
      INTO v_lifetime_sales
      FROM order_header oh
      JOIN order_item oi
        ON oh.order_id = oi.order_id
     WHERE oh.customer_id = p_customer_id;

    IF v_lifetime_sales >= c_gold_threshold THEN
        RETURN 'Gold';
    ELSIF v_lifetime_sales >= c_silver_threshold THEN
        RETURN 'Silver';
    ELSE
        RETURN 'Bronze';
    END IF;

EXCEPTION
    WHEN e_cust_not_found THEN
        RAISE_APPLICATION_ERROR(-20001, 'Customer ID "' || p_customer_id || '" does not exist.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Error retrieving customer tier: ' || SQLERRM);
END fn_get_customer_tier;
/

SHOW ERRORS FUNCTION fn_get_customer_tier;
