-- ============================================================================
-- Student Name : NTWAZANGABO Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : plsql/procedures/04_prc_apply_bulk_promo.sql
-- Purpose      : Explicit Cursor + BULK COLLECT + FORALL + SAVEPOINT demo
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;

CREATE OR REPLACE PROCEDURE prc_apply_bulk_promo (
    p_sub_category_id IN  category.sub_category_id%TYPE,
    p_promo_discount  IN  order_item.discount%TYPE,
    p_rows_updated    OUT NUMBER
)
IS
    -- Explicit cursor selecting all order items belonging to target sub-category
    CURSOR cur_subcat_items IS
        SELECT oi.order_item_id,
               oi.sales,
               oi.discount,
               oi.profit
          FROM order_item oi
          JOIN product p
            ON oi.product_id = p.product_id
         WHERE p.sub_category_id = p_sub_category_id;

    TYPE t_item_tab IS TABLE OF cur_subcat_items%ROWTYPE;
    v_items           t_item_tab;
    v_subcat_exists   NUMBER := 0;
    e_invalid_promo   EXCEPTION;
    e_subcat_missing  EXCEPTION;
BEGIN
    p_rows_updated := 0;

    -- Validate promotional discount range (max 0.50 for bulk promos)
    IF p_promo_discount IS NULL OR p_promo_discount < 0 OR p_promo_discount > 0.50 THEN
        RAISE e_invalid_promo;
    END IF;

    -- Verify sub-category exists
    SELECT COUNT(*)
      INTO v_subcat_exists
      FROM category
     WHERE sub_category_id = p_sub_category_id;

    IF v_subcat_exists = 0 THEN
        RAISE e_subcat_missing;
    END IF;

    -- Establish savepoint before bulk modification
    SAVEPOINT sp_before_bulk_promo;

    OPEN cur_subcat_items;
    FETCH cur_subcat_items BULK COLLECT INTO v_items;
    CLOSE cur_subcat_items;

    IF v_items.COUNT > 0 THEN
        -- Bulk update all fetched items in a single context switch
        FORALL i IN 1 .. v_items.COUNT
            UPDATE order_item
               SET discount = GREATEST(v_items(i).discount, p_promo_discount),
                   profit   = ROUND(v_items(i).profit - (v_items(i).sales * (GREATEST(v_items(i).discount, p_promo_discount) - v_items(i).discount)), 2)
             WHERE order_item_id = v_items(i).order_item_id;

        p_rows_updated := SQL%ROWCOUNT;
    END IF;

EXCEPTION
    WHEN e_invalid_promo THEN
        RAISE_APPLICATION_ERROR(-20005, 'Bulk promotional discount must be between 0.00 and 0.50.');
    WHEN e_subcat_missing THEN
        RAISE_APPLICATION_ERROR(-20001, 'Sub-category ID ' || p_sub_category_id || ' does not exist.');
    WHEN OTHERS THEN
        IF cur_subcat_items%ISOPEN THEN
            CLOSE cur_subcat_items;
        END IF;
        ROLLBACK TO sp_before_bulk_promo;
        RAISE_APPLICATION_ERROR(-20099, 'Bulk promo failed and rolled back to savepoint: ' || SQLERRM);
END prc_apply_bulk_promo;
/

SHOW ERRORS PROCEDURE prc_apply_bulk_promo;
