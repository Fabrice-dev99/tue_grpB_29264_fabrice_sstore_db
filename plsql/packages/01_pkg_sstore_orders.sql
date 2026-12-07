-- ============================================================================
-- Student Name : NTWAZANGABO Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : plsql/packages/01_pkg_sstore_orders.sql
-- Purpose      : Package Spec & Body grouping order workflows + private helper
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;

-- ============================================================================
-- 1. PACKAGE SPECIFICATION (Public API & Shared Business Constants)
-- ============================================================================
CREATE OR REPLACE PACKAGE pkg_sstore_orders AS

    -- Public business constants (avoids hardcoded literals in code)
    c_gold_threshold    CONSTANT NUMBER := 5000;
    c_silver_threshold  CONSTANT NUMBER := 1500;
    c_max_consumer_disc CONSTANT order_item.discount%TYPE := 0.50;
    c_max_home_disc     CONSTANT order_item.discount%TYPE := 0.60;
    c_max_corp_disc     CONSTANT order_item.discount%TYPE := 0.80;

    -- Public Functions
    FUNCTION fn_get_order_total (
        p_order_id IN order_header.order_id%TYPE
    ) RETURN NUMBER;

    FUNCTION fn_get_customer_tier (
        p_customer_id IN customer.customer_id%TYPE
    ) RETURN VARCHAR2;

    FUNCTION fn_is_valid_discount (
        p_customer_id IN customer.customer_id%TYPE,
        p_discount    IN order_item.discount%TYPE
    ) RETURN VARCHAR2;

    -- Public Procedures
    PROCEDURE prc_create_order (
        p_order_id     IN  order_header.order_id%TYPE,
        p_order_date   IN  order_header.order_date%TYPE,
        p_ship_date    IN  order_header.ship_date%TYPE,
        p_customer_id  IN  order_header.customer_id%TYPE,
        p_postal_code  IN  order_header.postal_code%TYPE,
        p_ship_mode_id IN  order_header.ship_mode_id%TYPE,
        p_status_msg   OUT VARCHAR2
    );

    PROCEDURE prc_add_order_item (
        p_order_item_id IN     order_item.order_item_id%TYPE,
        p_order_id      IN     order_item.order_id%TYPE,
        p_product_id    IN     order_item.product_id%TYPE,
        p_sales         IN     order_item.sales%TYPE,
        p_quantity      IN     order_item.quantity%TYPE,
        p_discount      IN     order_item.discount%TYPE,
        p_profit        IN     order_item.profit%TYPE,
        p_running_total IN OUT NUMBER
    );

    PROCEDURE prc_update_ship_mode (
        p_order_id      IN     order_header.order_id%TYPE,
        p_ship_mode_id  IN OUT order_header.ship_mode_id%TYPE,
        p_new_ship_date OUT    order_header.ship_date%TYPE
    );

END pkg_sstore_orders;
/

SHOW ERRORS PACKAGE pkg_sstore_orders;

-- ============================================================================
-- 2. PACKAGE BODY (Implementation + Private Subprogram)
-- ============================================================================
CREATE OR REPLACE PACKAGE BODY pkg_sstore_orders AS

    -- ------------------------------------------------------------------------
    -- PRIVATE HELPER FUNCTION (Hidden from external callers)
    -- Maps a ship_mode_id to its standard transit days
    -- ------------------------------------------------------------------------
    FUNCTION fn_calc_transit_days (
        p_ship_mode_id IN ship_mode.ship_mode_id%TYPE
    ) RETURN NUMBER
    IS
        v_ship_mode_name ship_mode.ship_mode_name%TYPE;
    BEGIN
        SELECT ship_mode_name
          INTO v_ship_mode_name
          FROM ship_mode
         WHERE ship_mode_id = p_ship_mode_id;

        CASE v_ship_mode_name
            WHEN 'Same Day'       THEN RETURN 0;
            WHEN 'First Class'    THEN RETURN 2;
            WHEN 'Second Class'   THEN RETURN 4;
            WHEN 'Standard Class' THEN RETURN 6;
            ELSE RETURN 5;
        END CASE;
    END fn_calc_transit_days;

    -- ------------------------------------------------------------------------
    -- PUBLIC FUNCTION: fn_get_order_total
    -- ------------------------------------------------------------------------
    FUNCTION fn_get_order_total (
        p_order_id IN order_header.order_id%TYPE
    ) RETURN NUMBER
    IS
        v_total        NUMBER(12,2) := 0;
        v_order_exists NUMBER := 0;
        e_missing      EXCEPTION;
    BEGIN
        SELECT COUNT(*)
          INTO v_order_exists
          FROM order_header
         WHERE order_id = p_order_id;

        IF v_order_exists = 0 THEN
            RAISE e_missing;
        END IF;

        SELECT NVL(SUM(sales), 0)
          INTO v_total
          FROM order_item
         WHERE order_id = p_order_id;

        RETURN ROUND(v_total, 2);

    EXCEPTION
        WHEN e_missing THEN
            RAISE_APPLICATION_ERROR(-20001, 'Order ID "' || p_order_id || '" does not exist.');
        WHEN OTHERS THEN
            RAISE_APPLICATION_ERROR(-20099, 'Package error in fn_get_order_total: ' || SQLERRM);
    END fn_get_order_total;

    -- ------------------------------------------------------------------------
    -- PUBLIC FUNCTION: fn_get_customer_tier
    -- ------------------------------------------------------------------------
    FUNCTION fn_get_customer_tier (
        p_customer_id IN customer.customer_id%TYPE
    ) RETURN VARCHAR2
    IS
        v_spend       NUMBER(12,2) := 0;
        v_cust_exists NUMBER := 0;
        e_missing     EXCEPTION;
    BEGIN
        SELECT COUNT(*)
          INTO v_cust_exists
          FROM customer
         WHERE customer_id = p_customer_id;

        IF v_cust_exists = 0 THEN
            RAISE e_missing;
        END IF;

        SELECT NVL(SUM(oi.sales), 0)
          INTO v_spend
          FROM order_header oh
          JOIN order_item oi
            ON oh.order_id = oi.order_id
         WHERE oh.customer_id = p_customer_id;

        IF v_spend >= c_gold_threshold THEN
            RETURN 'Gold';
        ELSIF v_spend >= c_silver_threshold THEN
            RETURN 'Silver';
        ELSE
            RETURN 'Bronze';
        END IF;

    EXCEPTION
        WHEN e_missing THEN
            RAISE_APPLICATION_ERROR(-20001, 'Customer ID "' || p_customer_id || '" does not exist.');
        WHEN OTHERS THEN
            RAISE_APPLICATION_ERROR(-20099, 'Package error in fn_get_customer_tier: ' || SQLERRM);
    END fn_get_customer_tier;

    -- ------------------------------------------------------------------------
    -- PUBLIC FUNCTION: fn_is_valid_discount
    -- ------------------------------------------------------------------------
    FUNCTION fn_is_valid_discount (
        p_customer_id IN customer.customer_id%TYPE,
        p_discount    IN order_item.discount%TYPE
    ) RETURN VARCHAR2
    IS
        v_segment customer.segment%TYPE;
    BEGIN
        IF p_discount IS NULL OR p_discount < 0 OR p_discount > 1 THEN
            RETURN 'N';
        END IF;

        SELECT segment
          INTO v_segment
          FROM customer
         WHERE customer_id = p_customer_id;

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
            RAISE_APPLICATION_ERROR(-20099, 'Package error in fn_is_valid_discount: ' || SQLERRM);
    END fn_is_valid_discount;

    -- ------------------------------------------------------------------------
    -- PUBLIC PROCEDURE: prc_create_order
    -- ------------------------------------------------------------------------
    PROCEDURE prc_create_order (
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

        p_status_msg := 'Package order "' || p_order_id || '" created (pending commit).';

    EXCEPTION
        WHEN e_invalid_dates THEN
            RAISE_APPLICATION_ERROR(-20004, 'Ship date cannot precede order date.');
        WHEN DUP_VAL_ON_INDEX THEN
            RAISE_APPLICATION_ERROR(-20002, 'Order ID "' || p_order_id || '" already exists.');
        WHEN e_fk_violation THEN
            RAISE_APPLICATION_ERROR(-20003, 'Invalid foreign key reference on order header.');
        WHEN OTHERS THEN
            RAISE_APPLICATION_ERROR(-20099, 'Package error in prc_create_order: ' || SQLERRM);
    END prc_create_order;

    -- ------------------------------------------------------------------------
    -- PUBLIC PROCEDURE: prc_add_order_item
    -- ------------------------------------------------------------------------
    PROCEDURE prc_add_order_item (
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
e_invalid_discount EXCEPTION;
e_invalid_qty_sale EXCEPTION;
e_fk_violation     EXCEPTION;
PRAGMA EXCEPTION_INIT(e_fk_violation, -2291);
BEGIN
IF p_quantity <= 0 OR p_sales < 0 THEN
RAISE e_invalid_qty_sale;
END IF;
SELECT customer_id
INTO v_customer_id
FROM order_header
WHERE order_id = p_order_id;
IF fn_is_valid_discount(v_customer_id, p_discount) = 'N' THEN
RAISE e_invalid_discount;
END IF;
INSERT INTO order_item (
order_item_id, order_id, product_id,
sales, quantity, discount, profit
) VALUES (
p_order_item_id, p_order_id, p_product_id,
p_sales, p_quantity, p_discount, p_profit
);
p_running_total := NVL(p_running_total, 0) + p_sales;
EXCEPTION
WHEN NO_DATA_FOUND THEN
RAISE_APPLICATION_ERROR(-20001, 'Order ID "' || p_order_id || '" not found.');
WHEN e_invalid_qty_sale THEN
RAISE_APPLICATION_ERROR(-20004, 'Quantity must be > 0 and sales must be >= 0.');
WHEN e_invalid_discount THEN
RAISE_APPLICATION_ERROR(-20005, 'Discount exceeds segment ceiling.');
WHEN DUP_VAL_ON_INDEX THEN
RAISE_APPLICATION_ERROR(-20002, 'Duplicate order item or duplicate product in order.');
WHEN e_fk_violation THEN
RAISE_APPLICATION_ERROR(-20003, 'Invalid product_id "' || p_product_id || '".');
WHEN OTHERS THEN
RAISE_APPLICATION_ERROR(-20099, 'Package error in prc_add_order_item: ' || SQLERRM);
END prc_add_order_item;
-- ------------------------------------------------------------------------
-- PUBLIC PROCEDURE: prc_update_ship_mode
-- Calls private helper fn_calc_transit_days
-- ------------------------------------------------------------------------
PROCEDURE prc_update_ship_mode (
p_order_id      IN     order_header.order_id%TYPE,
p_ship_mode_id  IN OUT order_header.ship_mode_id%TYPE,
p_new_ship_date OUT    order_header.ship_date%TYPE
)
IS
v_order_date    order_header.order_date%TYPE;
v_transit_days  NUMBER(2);
e_order_missing EXCEPTION;
BEGIN
BEGIN
SELECT order_date
INTO v_order_date
FROM order_header
WHERE order_id = p_order_id;
EXCEPTION
WHEN NO_DATA_FOUND THEN
RAISE e_order_missing;
END;
-- Invoke private helper function (raises NO_DATA_FOUND if ship_mode_id invalid)
v_transit_days  := fn_calc_transit_days(p_ship_mode_id);
p_new_ship_date := v_order_date + v_transit_days;
UPDATE order_header
SET ship_mode_id = p_ship_mode_id,
ship_date    = p_new_ship_date
WHERE order_id     = p_order_id;
EXCEPTION
WHEN e_order_missing THEN
RAISE_APPLICATION_ERROR(-20001, 'Order ID "' || p_order_id || '" not found.');
WHEN NO_DATA_FOUND THEN
RAISE_APPLICATION_ERROR(-20003, 'Ship Mode ID ' || p_ship_mode_id || ' does not exist.');
WHEN OTHERS THEN
RAISE_APPLICATION_ERROR(-20099, 'Package error in prc_update_ship_mode: ' || SQLERRM);
END prc_update_ship_mode;
END pkg_sstore_orders;
/
SHOW ERRORS PACKAGE BODY pkg_sstore_orders;