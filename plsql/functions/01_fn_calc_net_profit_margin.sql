-- ============================================================================
-- Student Name : NTWAZANGABO Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : plsql/functions/01_fn_calc_net_profit_margin.sql
-- Purpose      : Calculation function - Compute net profit margin (%) for an order
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;

CREATE OR REPLACE FUNCTION fn_calc_net_profit_margin (
    p_order_id IN order_header.order_id%TYPE
) RETURN NUMBER
IS
    v_total_sales  order_item.sales%TYPE := 0;
    v_total_profit order_item.profit%TYPE := 0;
    v_order_exists NUMBER := 0;
    e_order_not_found EXCEPTION;
BEGIN
    -- Verify order exists
    SELECT COUNT(*)
      INTO v_order_exists
      FROM order_header
     WHERE order_id = p_order_id;

    IF v_order_exists = 0 THEN
        RAISE e_order_not_found;
    END IF;

    -- Aggregate sales and profit for the order
    SELECT NVL(SUM(sales), 0),
           NVL(SUM(profit), 0)
      INTO v_total_sales,
           v_total_profit
      FROM order_item
     WHERE order_id = p_order_id;

    -- Prevent division by zero
    IF v_total_sales = 0 THEN
        RETURN 0;
    END IF;

    RETURN ROUND((v_total_profit / v_total_sales) * 100, 2);

EXCEPTION
    WHEN e_order_not_found THEN
        RAISE_APPLICATION_ERROR(-20001, 'Order ID "' || p_order_id || '" does not exist.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Error calculating profit margin: ' || SQLERRM);
END fn_calc_net_profit_margin;
/

SHOW ERRORS FUNCTION fn_calc_net_profit_margin;
