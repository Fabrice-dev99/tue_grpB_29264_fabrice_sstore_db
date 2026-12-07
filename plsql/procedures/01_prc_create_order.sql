-- ============================================================================
-- Student Name : NTWAZANGABO Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : plsql/procedures/01_prc_create_order.sql
-- Purpose      : Procedure - Create a validated ORDER_HEADER record (IN, OUT)
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;

CREATE OR REPLACE PROCEDURE prc_create_order (
    p_order_id     IN  order_header.order_id%TYPE,
    p_order_date   IN  order_header.order_date%TYPE,
    p_ship_date    IN  order_header.ship_date%TYPE,
    p_customer_id  IN  order_header.customer_id%TYPE,
    p_postal_code  IN  order_header.postal_code%TYPE,
    p_ship_mode_id IN  order_header.ship_mode_id%TYPE,
    p_status_msg   OUT VARCHAR2
)
IS
    e_invalid_dates EXCEPTION;
    e_fk_violation  EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_fk_violation, -2291);
BEGIN
    -- Validate chronological order vs ship date
    IF p_ship_date < p_order_date THEN
        RAISE e_invalid_dates;
    END IF;

    INSERT INTO order_header (
        order_id, order_date, ship_date,
        customer_id, postal_code, ship_mode_id
    ) VALUES (
        p_order_id, p_order_date, p_ship_date,
        p_customer_id, p_postal_code, p_ship_mode_id
    );

    p_status_msg := 'Order "' || p_order_id || '" created successfully (pending commit).';

EXCEPTION
    WHEN e_invalid_dates THEN
        RAISE_APPLICATION_ERROR(-20004, 'Ship date cannot be earlier than order date.');
    WHEN DUP_VAL_ON_INDEX THEN
        RAISE_APPLICATION_ERROR(-20002, 'Order ID "' || p_order_id || '" already exists.');
    WHEN e_fk_violation THEN
        RAISE_APPLICATION_ERROR(-20003, 'Invalid customer_id, postal_code, or ship_mode_id reference.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Unexpected error creating order: ' || SQLERRM);
END prc_create_order;
/

SHOW ERRORS PROCEDURE prc_create_order;
