
-- ============================================================================
-- Student Name : Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : database/tests/09_cascade_tests.sql
-- Purpose      : Test CASCADE, SET NULL, and NO ACTION delete rules
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;
SET SERVEROUTPUT ON;

DECLARE
    v_customer_id customer.customer_id%TYPE;
    v_postal_code location.postal_code%TYPE;
    v_product_id product.product_id%TYPE;
    v_ship_mode_id ship_mode.ship_mode_id%TYPE;
    v_item_id NUMBER;
    v_count NUMBER;

    e_parent_delete_blocked EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_parent_delete_blocked, -2292);

BEGIN
    -- Find existing records needed for temporary test records
    SELECT MIN(customer_id) INTO v_customer_id FROM customer;
    SELECT MIN(postal_code) INTO v_postal_code FROM location;
    SELECT MIN(product_id) INTO v_product_id FROM product;
    SELECT MIN(ship_mode_id) INTO v_ship_mode_id FROM ship_mode;
    SELECT NVL(MAX(order_item_id), 0) + 1
    INTO v_item_id FROM order_item;

    IF v_customer_id IS NULL OR v_postal_code IS NULL
       OR v_product_id IS NULL OR v_ship_mode_id IS NULL THEN
        RAISE_APPLICATION_ERROR(-20001,
            'Required existing records are missing.');
    END IF;

    DBMS_OUTPUT.PUT_LINE('STARTING DELETE RULE TESTS');

    -- TEST 1: ON DELETE CASCADE
    INSERT INTO order_header VALUES
    ('TST29264_CAS', DATE '2025-01-10', DATE '2025-01-12',
     v_customer_id, v_postal_code, NULL);

    INSERT INTO order_item VALUES
    (v_item_id, 'TST29264_CAS', v_product_id,
     100, 1, 0.10, 20);

    DELETE FROM order_header
    WHERE order_id = 'TST29264_CAS';

    SELECT COUNT(*) INTO v_count
    FROM order_item
    WHERE order_id = 'TST29264_CAS';

    IF v_count = 0 THEN
        DBMS_OUTPUT.PUT_LINE(
            'PASS: ON DELETE CASCADE removed the child order item.');
    ELSE
        RAISE_APPLICATION_ERROR(-20002,
            'FAIL: Child order item was not removed.');
    END IF;

    -- TEST 2: ON DELETE SET NULL
    INSERT INTO order_header VALUES
    ('TST29264_SET', DATE '2025-01-10', DATE '2025-01-12',
     v_customer_id, v_postal_code, v_ship_mode_id);

    DELETE FROM ship_mode
    WHERE ship_mode_id = v_ship_mode_id;

    SELECT COUNT(*) INTO v_count
    FROM order_header
    WHERE order_id = 'TST29264_SET'
      AND ship_mode_id IS NULL;

    IF v_count = 1 THEN
        DBMS_OUTPUT.PUT_LINE(
            'PASS: ON DELETE SET NULL cleared the shipping mode.');
    ELSE
        RAISE_APPLICATION_ERROR(-20003,
            'FAIL: Shipping mode was not set to NULL.');
    END IF;

    -- TEST 3: NO ACTION
    INSERT INTO customer
    VALUES ('TST29264N', 'Test Customer', 'Consumer');

    INSERT INTO order_header VALUES
    ('TST29264_NA', DATE '2025-01-10', DATE '2025-01-12',
     'TST29264N', v_postal_code, NULL);

    BEGIN
        DELETE FROM customer
        WHERE customer_id = 'TST29264N';

        RAISE_APPLICATION_ERROR(-20004,
            'FAIL: Customer with an order was deleted.');
    EXCEPTION
        WHEN e_parent_delete_blocked THEN
            DBMS_OUTPUT.PUT_LINE(
                'PASS: NO ACTION blocked customer deletion (ORA-02292).');
    END;

    -- Roll back all temporary records and changes
    ROLLBACK;

    DBMS_OUTPUT.PUT_LINE('ALL THREE DELETE RULE TESTS PASSED.');
    DBMS_OUTPUT.PUT_LINE('All temporary changes rolled back.');

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('TEST FAILED: ' || SQLERRM);
        RAISE;
END;
/
