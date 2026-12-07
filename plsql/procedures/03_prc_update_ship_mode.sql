-- ============================================================================
-- Student Name : NTWAZANGABO Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : plsql/procedures/03_prc_update_ship_mode.sql
-- Purpose      : Procedure - Change ship mode & recalculate ship_date
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;

CREATE OR REPLACE PROCEDURE prc_update_ship_mode (
    p_order_id      IN     order_header.order_id%TYPE,
    p_ship_mode_id  IN OUT order_header.ship_mode_id%TYPE,
    p_new_ship_date OUT    order_header.ship_date%TYPE
)
IS
    v_order_date     order_header.order_date%TYPE;
    v_ship_mode_name ship_mode.ship_mode_name%TYPE;
    v_transit_days   NUMBER(2);
    e_order_missing  EXCEPTION;
BEGIN
    -- Verify order exists and get order_date
    BEGIN
        SELECT order_date
          INTO v_order_date
          FROM order_header
         WHERE order_id = p_order_id;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE e_order_missing;
    END;

    -- Look up shipping mode name (raises NO_DATA_FOUND if ship_mode_id is invalid)
    SELECT ship_mode_name
      INTO v_ship_mode_name
      FROM ship_mode
     WHERE ship_mode_id = p_ship_mode_id;

    -- Determine transit days by tier
    CASE v_ship_mode_name
        WHEN 'Same Day'       THEN v_transit_days := 0;
        WHEN 'First Class'    THEN v_transit_days := 2;
        WHEN 'Second Class'   THEN v_transit_days := 4;
        WHEN 'Standard Class' THEN v_transit_days := 6;
        ELSE v_transit_days := 5;
    END CASE;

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
        RAISE_APPLICATION_ERROR(-20099, 'Error updating ship mode: ' || SQLERRM);
END prc_update_ship_mode;
/

SHOW ERRORS PROCEDURE prc_update_ship_mode;
