-- ============================================================================
-- Student Name : NTWAZANGABO Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : plsql/functions/04_fn_get_order_total.sql
-- Purpose      : Lookup function - Return total sales revenue for an order
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;

CREATE OR REPLACE FUNCTION fn_get_order_total (
    p_order_id IN order_header.order_id%TYPE
) RETURN NUMBER
IS
    v_order_total  NUMBER(12,2) := 0;
    v_order_exists NUMBER := 0;
    e_order_not_found EXCEPTION;
BEGIN
    SELECT COUNT(*)
      INTO v_order_exists
      FROM order_header
     WHERE order_id = p_order_id;

    IF v_order_exists = 0 THEN
        RAISE e_order_not_found;
    END IF;

    SELECT NVL(SUM(sales), 0)
      INTO v_order_total
      FROM order_item
     WHERE order_id = p_order_id;

    RETURN ROUND(v_order_total, 2);

EXCEPTION
    WHEN e_order_not_found THEN
        RAISE_APPLICATION_ERROR(-20001, 'Order ID "' || p_order_id || '" does not exist.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Error calculating order total: ' || SQLERRM);
END fn_get_order_total;
/

SHOW ERRORS FUNCTION fn_get_order_total;
