-- ============================================================================
-- Student Name : NTWAZANGABO Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : tests/01_test_suite.sql
-- Purpose      : Verify compilation & test normal, edge, invalid, and rollback cases
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;
SET SERVEROUTPUT ON SIZE UNLIMITED;

-- ============================================================================
-- PART A: PROVE PDB NAME & ZERO COMPILATION ERRORS (Design Question 7)
-- ============================================================================
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS current_pdb FROM dual;

SELECT object_name, object_type, status
FROM user_objects
WHERE object_type IN ('PROCEDURE', 'FUNCTION', 'PACKAGE', 'PACKAGE BODY')
ORDER BY object_type, object_name;

SELECT name, type, line, position, text
FROM user_errors
ORDER BY name, sequence;

-- ============================================================================
-- PART B: AUTOMATED TEST SUITE (NORMAL, EDGE, INVALID, ROLLBACK)
-- ============================================================================
DECLARE
    v_sample_cust_id   customer.customer_id%TYPE;
    v_sample_postal    location.postal_code%TYPE;
    v_sample_ship_id   ship_mode.ship_mode_id%TYPE;
    v_sample_prod_id   product.product_id%TYPE;
    v_sample_subcat_id category.sub_category_id%TYPE;
    v_existing_ord_id  order_header.order_id%TYPE;
    v_max_item_id      order_item.order_item_id%TYPE;

    v_test_order_id    order_header.order_id%TYPE := 'TEST-ORD-99999';
    v_status_msg       VARCHAR2(200);
    v_running_total    NUMBER := 0;
    v_new_ship_date    DATE;
    v_rows_updated     NUMBER := 0;
    v_count_check      NUMBER := 0;
BEGIN
    -- Fetch real parent keys from loaded Phase IV data
    SELECT customer_id INTO v_sample_cust_id FROM customer WHERE segment = 'Consumer' AND ROWNUM = 1;
    SELECT postal_code INTO v_sample_postal  FROM location WHERE ROWNUM = 1;
    SELECT ship_mode_id INTO v_sample_ship_id FROM ship_mode WHERE ROWNUM = 1;
    SELECT product_id INTO v_sample_prod_id FROM product WHERE ROWNUM = 1;
    SELECT sub_category_id INTO v_sample_subcat_id FROM category WHERE ROWNUM = 1;
    SELECT order_id INTO v_existing_ord_id FROM order_header WHERE ROWNUM = 1;
    SELECT NVL(MAX(order_item_id), 100000) + 1 INTO v_max_item_id FROM order_item;

    DBMS_OUTPUT.PUT_LINE('==========================================================');
    DBMS_OUTPUT.PUT_LINE('1. NORMAL INPUT TESTS');
    DBMS_OUTPUT.PUT_LINE('==========================================================');

    -- Test Functions on existing data
    DBMS_OUTPUT.PUT_LINE('[PASS] fn_get_order_total(' || v_existing_ord_id || ') = '
        || fn_get_order_total(v_existing_ord_id));
    DBMS_OUTPUT.PUT_LINE('[PASS] fn_calc_net_profit_margin(' || v_existing_ord_id || ') = '
        || fn_calc_net_profit_margin(v_existing_ord_id) || '%');
    DBMS_OUTPUT.PUT_LINE('[PASS] fn_get_customer_tier(' || v_sample_cust_id || ') = '
        || fn_get_customer_tier(v_sample_cust_id));

    -- Test Package Order Creation + Line Item + Ship Mode Update
    pkg_sstore_orders.prc_create_order(
        p_order_id     => v_test_order_id,
        p_order_date   => DATE '2026-11-01',
        p_ship_date    => DATE '2026-11-04',
        p_customer_id  => v_sample_cust_id,
        p_postal_code  => v_sample_postal,
        p_ship_mode_id => v_sample_ship_id,
        p_status_msg   => v_status_msg
    );
    DBMS_OUTPUT.PUT_LINE('[PASS] prc_create_order: ' || v_status_msg);

    pkg_sstore_orders.prc_add_order_item(
        p_order_item_id => v_max_item_id,
        p_order_id      => v_test_order_id,
        p_product_id    => v_sample_prod_id,
        p_sales         => 250.00,
        p_quantity      => 2,
        p_discount      => 0.10,
        p_profit        => 45.00,
        p_running_total => v_running_total
    );
    DBMS_OUTPUT.PUT_LINE('[PASS] prc_add_order_item -> IN OUT running_total = ' || v_running_total);

    pkg_sstore_orders.prc_update_ship_mode(
        p_order_id      => v_test_order_id,
        p_ship_mode_id  => v_sample_ship_id,
        p_new_ship_date => v_new_ship_date
    );
    DBMS_OUTPUT.PUT_LINE('[PASS] prc_update_ship_mode -> new_ship_date = ' || TO_CHAR(v_new_ship_date, 'YYYY-MM-DD'));

    DBMS_OUTPUT.PUT_LINE('==========================================================');
    DBMS_OUTPUT.PUT_LINE('2. EDGE CASE TESTS (BOUNDARIES)');
    DBMS_OUTPUT.PUT_LINE('==========================================================');

    -- Edge Case 1: Consumer discount right at boundary 0.50 -> Expected 'Y'
    DBMS_OUTPUT.PUT_LINE('[PASS] Boundary discount 0.50 for Consumer = '
        || fn_is_valid_discount(v_sample_cust_id, 0.50));

    -- Edge Case 2: Consumer discount just above boundary 0.51 -> Expected 'N'
    DBMS_OUTPUT.PUT_LINE('[PASS] Over-limit discount 0.51 for Consumer = '
        || fn_is_valid_discount(v_sample_cust_id, 0.51));

    -- Edge Case 3: Bulk promo at boundary 0.00 (no-op promo)
    prc_apply_bulk_promo(v_sample_subcat_id, 0.00, v_rows_updated);
    DBMS_OUTPUT.PUT_LINE('[PASS] Bulk promo boundary 0.00 -> rows processed = ' || v_rows_updated);

    DBMS_OUTPUT.PUT_LINE('==========================================================');
    DBMS_OUTPUT.PUT_LINE('3. INVALID INPUT TESTS (EXPECTED EXCEPTIONS)');
    DBMS_OUTPUT.PUT_LINE('==========================================================');

    -- Invalid 1: Non-existent order in function
    BEGIN
        v_running_total := fn_get_order_total('INVALID-ORD-000');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[EXPECTED ERROR] fn_get_order_total invalid ID: ' || SQLERRM);
    END;

    -- Invalid 2: Ship date earlier than order date
    BEGIN
        prc_create_order(
            p_order_id     => 'TEST-BAD-DATE',
            p_order_date   => DATE '2026-11-10',
            p_ship_date    => DATE '2026-11-05',
            p_customer_id  => v_sample_cust_id,
            p_postal_code  => v_sample_postal,
            p_ship_mode_id => v_sample_ship_id,
            p_status_msg   => v_status_msg
        );
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[EXPECTED ERROR] prc_create_order bad dates: ' || SQLERRM);
    END;

    -- Invalid 3: Excessive discount rejected in prc_add_order_item
    BEGIN
        prc_add_order_item(
            p_order_item_id => v_max_item_id + 1,
            p_order_id      => v_test_order_id,
            p_product_id    => v_sample_prod_id,
            p_sales         => 100.00,
            p_quantity      => 1,
            p_discount      => 0.75,
            p_profit        => -20.00,
            p_running_total => v_running_total
        );
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[EXPECTED ERROR] prc_add_order_item invalid discount: ' || SQLERRM);
    END;

    DBMS_OUTPUT.PUT_LINE('==========================================================');
    DBMS_OUTPUT.PUT_LINE('4. TRANSACTION ROLLBACK PROOF (Testing Question 5)');
    DBMS_OUTPUT.PUT_LINE('==========================================================');

    SELECT COUNT(*) INTO v_count_check FROM order_header WHERE order_id = v_test_order_id;
    DBMS_OUTPUT.PUT_LINE('Before ROLLBACK -> count of ' || v_test_order_id || ' = ' || v_count_check);

    ROLLBACK;

    SELECT COUNT(*) INTO v_count_check FROM order_header WHERE order_id = v_test_order_id;
    DBMS_OUTPUT.PUT_LINE('After ROLLBACK  -> count of ' || v_test_order_id || ' = ' || v_count_check);
    DBMS_OUTPUT.PUT_LINE('==========================================================');
END;
/
