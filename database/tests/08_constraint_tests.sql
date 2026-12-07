
-- ============================================================================
-- Student Name : Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : database/tests/08_constraint_tests.sql
-- Purpose      : Test CHECK, UNIQUE, and FOREIGN KEY constraints
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;
SET SERVEROUTPUT ON;

DECLARE
    v_customer_id customer.customer_id%TYPE;
    v_postal_code location.postal_code%TYPE;
    v_product_id  product.product_id%TYPE;
    v_item_id     NUMBER;

    e_check_violation EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_check_violation, -2290);

    e_unique_violation EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_unique_violation, -1);

    e_fk_violation EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_fk_violation, -2291);

BEGIN
    -- Get existing parent records for safe testing
    SELECT MIN(customer_id) INTO v_customer_id FROM customer;
    SELECT MIN(postal_code) INTO v_postal_code FROM location;
    SELECT MIN(product_id) INTO v_product_id FROM product;
    SELECT NVL(MAX(order_item_id), 0) + 1
    INTO v_item_id
    FROM order_item;

    IF v_customer_id IS NULL OR v_postal_code IS NULL
       OR v_product_id IS NULL THEN
        RAISE_APPLICATION_ERROR(-20001,
            'Required existing parent records were not found.');
    END IF;

    -- Create temporary test orders
    INSERT INTO order_header VALUES
    ('29264_TST_BASE', DATE '2025-01-10', DATE '2025-01-12',
     v_customer_id, v_postal_code, NULL);

    INSERT INTO order_header VALUES
    ('29264_TST_QTY', DATE '2025-01-10', DATE '2025-01-12',
     v_customer_id, v_postal_code, NULL);

    INSERT INTO order_header VALUES
    ('29264_TST_DISC', DATE '2025-01-10', DATE '2025-01-12',
     v_customer_id, v_postal_code, NULL);

    DBMS_OUTPUT.PUT_LINE('STARTING CONSTRAINT TESTS');

    -- TEST 1: Valid order item
    INSERT INTO order_item VALUES
    (v_item_id, '29264_TST_BASE', v_product_id,
     100, 1, 0.10, 20);

    DBMS_OUTPUT.PUT_LINE('PASS: Valid order item accepted.');

    -- TEST 2: Negative quantity must be rejected
    BEGIN
        INSERT INTO order_item VALUES
        (v_item_id + 1, '29264_TST_QTY', v_product_id,
         100, -1, 0.10, 20);

        RAISE_APPLICATION_ERROR(-20002,
            'FAIL: Negative quantity was accepted.');
    EXCEPTION
        WHEN e_check_violation THEN
            DBMS_OUTPUT.PUT_LINE(
                'PASS: Negative quantity rejected (ORA-02290).');
    END;

    -- TEST 3: Discount greater than 1 must be rejected
    BEGIN
        INSERT INTO order_item VALUES
        (v_item_id + 2, '29264_TST_DISC', v_product_id,
         100, 1, 1.50, 20);

        RAISE_APPLICATION_ERROR(-20003,
            'FAIL: Invalid discount was accepted.');
    EXCEPTION
        WHEN e_check_violation THEN
            DBMS_OUTPUT.PUT_LINE(
                'PASS: Invalid discount rejected (ORA-02290).');
    END;

    -- TEST 4: Duplicate order and product combination must be rejected
    BEGIN
        INSERT INTO order_item VALUES
        (v_item_id + 3, '29264_TST_BASE', v_product_id,
         200, 2, 0.10, 30);

        RAISE_APPLICATION_ERROR(-20004,
            'FAIL: Duplicate order/product was accepted.');
    EXCEPTION
        WHEN e_unique_violation THEN
            DBMS_OUTPUT.PUT_LINE(
                'PASS: Duplicate order/product rejected (ORA-00001).');
    END;

    -- TEST 5: Non-existing customer must be rejected
    BEGIN
        INSERT INTO order_header VALUES
        ('29264_TST_FK', DATE '2025-01-10', DATE '2025-01-12',
         'BAD-CUST-29264', v_postal_code, NULL);

        RAISE_APPLICATION_ERROR(-20005,
            'FAIL: Invalid customer foreign key was accepted.');
    EXCEPTION
        WHEN e_fk_violation THEN
            DBMS_OUTPUT.PUT_LINE(
                'PASS: Invalid customer rejected (ORA-02291).');
    END;

    -- Remove all temporary test records
    ROLLBACK;

    DBMS_OUTPUT.PUT_LINE('ALL FIVE CONSTRAINT TESTS PASSED.');
    DBMS_OUTPUT.PUT_LINE('Temporary test records rolled back.');

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('TEST FAILED: ' || SQLERRM);
        RAISE;
END;
/
