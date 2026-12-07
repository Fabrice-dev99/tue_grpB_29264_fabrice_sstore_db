-- ============================================================================
-- Student Name : NTWAZANGABO Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : plsql/procedures/02_prc_add_order_item.sql
-- Purpose      : Procedure - Add line item & update running total (IN, IN OUT)
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;

CREATE OR REPLACE PROCEDURE prc_add_order_item (
    p_order_item_id IN     order_item.order_item_id%TYPE,
    p_order_id      IN     order_item.order_id%TYPE,
    p_product_id    IN     order_item.product_id%TYPE,
    p_sales         IN     order_item.sales%TYPE,
    p_quantity      IN     order_item.quantity%TYPE,
    p_discount      IN     order_item.discount%TYPE,
    p_profit        IN     order_item.profit%TYPE,
    p_running_total IN OUT NUMBER
)
IS
    v_customer_id      order_header.customer_id%TYPE;
    v_is_valid_disc    VARCHAR2(1);
    e_invalid_discount EXCEPTION;
    e_invalid_qty_sale EXCEPTION;
    e_fk_violation     EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_fk_violation, -2291);
BEGIN
    -- Validate positive quantity and non-negative sales
    IF p_quantity <= 0 OR p_sales < 0 THEN
        RAISE e_invalid_qty_sale;
    END IF;

    -- Fetch customer_id from parent order_header (raises NO_DATA_FOUND if missing)
    SELECT customer_id
      INTO v_customer_id
      FROM order_header
     WHERE order_id = p_order_id;

    -- Call validation function to check segment discount ceiling
    v_is_valid_disc := fn_is_valid_discount(v_customer_id, p_discount);
    IF v_is_valid_disc = 'N' THEN
        RAISE e_invalid_discount;
    END IF;

    INSERT INTO order_item (
        order_item_id, order_id, product_id,
        sales, quantity, discount, profit
    ) VALUES (
        p_order_item_id, p_order_id, p_product_id,
        p_sales, p_quantity, p_discount, p_profit
    );

    -- Update IN OUT running total
    p_running_total := NVL(p_running_total, 0) + p_sales;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20001, 'Parent Order ID "' || p_order_id || '" not found.');
    WHEN e_invalid_qty_sale THEN
        RAISE_APPLICATION_ERROR(-20004, 'Quantity must be > 0 and sales must be >= 0.');
    WHEN e_invalid_discount THEN
        RAISE_APPLICATION_ERROR(-20005, 'Discount ' || p_discount || ' exceeds limit for customer segment.');
    WHEN DUP_VAL_ON_INDEX THEN
        RAISE_APPLICATION_ERROR(-20002, 'Duplicate order_item_id or duplicate product on this order.');
    WHEN e_fk_violation THEN
        RAISE_APPLICATION_ERROR(-20003, 'Product ID "' || p_product_id || '" does not exist.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Unexpected error adding order item: ' || SQLERRM);
END prc_add_order_item;
/

SHOW ERRORS PROCEDURE prc_add_order_item;
