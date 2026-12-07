-- ============================================================================
-- Student Name : NTWAZANGABO Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : plsql/functions/02_fn_is_valid_discount.sql
-- Purpose      : Validation function - Check discount policy by customer segment
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;

CREATE OR REPLACE FUNCTION fn_is_valid_discount (
    p_customer_id IN customer.customer_id%TYPE,
    p_discount    IN order_item.discount%TYPE
) RETURN VARCHAR2
IS
    v_segment           customer.segment%TYPE;
    c_max_consumer_disc CONSTANT order_item.discount%TYPE := 0.50;
    c_max_home_disc     CONSTANT order_item.discount%TYPE := 0.60;
    c_max_corp_disc     CONSTANT order_item.discount%TYPE := 0.80;
BEGIN
    -- Basic range check
    IF p_discount IS NULL OR p_discount < 0 OR p_discount > 1 THEN
        RETURN 'N';
    END IF;

    -- Look up customer segment
    SELECT segment
      INTO v_segment
      FROM customer
     WHERE customer_id = p_customer_id;

    -- Apply segment-specific ceiling
    IF v_segment = 'Consumer' AND p_discount <= c_max_consumer_disc THEN
        RETURN 'Y';
    ELSIF v_segment = 'Home Office' AND p_discount <= c_max_home_disc THEN
        RETURN 'Y';
    ELSIF v_segment = 'Corporate' AND p_discount <= c_max_corp_disc THEN
        RETURN 'Y';
    ELSE
        RETURN 'N';
    END IF;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20001, 'Customer ID "' || p_customer_id || '" not found.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Error validating discount: ' || SQLERRM);
END fn_is_valid_discount;
/

SHOW ERRORS FUNCTION fn_is_valid_discount;
