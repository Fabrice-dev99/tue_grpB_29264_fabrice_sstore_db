-- ============================================================================
-- Student Name : Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : database/dml/08_validate.sql
-- Purpose      : Task 10 - Post-load data integrity & analytical validation
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;
SHOW CON_NAME;
SET DEFINE OFF;

-- ============================================================================
-- CHECK 1: RECORD COUNTS PER NORMALIZED TABLE
-- ============================================================================
SELECT 'CUSTOMER'     AS table_name, COUNT(*) AS row_count FROM customer     UNION ALL
SELECT 'LOCATION'     AS table_name, COUNT(*) AS row_count FROM location     UNION ALL
SELECT 'SHIP_MODE'    AS table_name, COUNT(*) AS row_count FROM ship_mode    UNION ALL
SELECT 'CATEGORY'     AS table_name, COUNT(*) AS row_count FROM category     UNION ALL
SELECT 'PRODUCT'      AS table_name, COUNT(*) AS row_count FROM product      UNION ALL
SELECT 'ORDER_HEADER' AS table_name, COUNT(*) AS row_count FROM order_header UNION ALL
SELECT 'ORDER_ITEM'   AS table_name, COUNT(*) AS row_count FROM order_item;

-- ============================================================================
-- CHECK 2: ORPHAN FOREIGN KEY AUDIT (Must return 0 for every relationship)
-- ============================================================================
SELECT 'Orphan PRODUCT -> CATEGORY' AS check_name, COUNT(*) AS orphan_count
FROM product p LEFT JOIN category c ON p.sub_category_id = c.sub_category_id
WHERE c.sub_category_id IS NULL
UNION ALL
SELECT 'Orphan ORDER_HEADER -> CUSTOMER', COUNT(*)
FROM order_header oh LEFT JOIN customer c ON oh.customer_id = c.customer_id
WHERE c.customer_id IS NULL
UNION ALL
SELECT 'Orphan ORDER_HEADER -> LOCATION', COUNT(*)
FROM order_header oh LEFT JOIN location l ON oh.postal_code = l.postal_code
WHERE l.postal_code IS NULL
UNION ALL
SELECT 'Orphan ORDER_HEADER -> SHIP_MODE', COUNT(*)
FROM order_header oh LEFT JOIN ship_mode sm ON oh.ship_mode_id = sm.ship_mode_id
WHERE oh.ship_mode_id IS NOT NULL AND sm.ship_mode_id IS NULL
UNION ALL
SELECT 'Orphan ORDER_ITEM -> ORDER_HEADER', COUNT(*)
FROM order_item oi LEFT JOIN order_header oh ON oi.order_id = oh.order_id
WHERE oh.order_id IS NULL
UNION ALL
SELECT 'Orphan ORDER_ITEM -> PRODUCT', COUNT(*)
FROM order_item oi LEFT JOIN product p ON oi.product_id = p.product_id
WHERE p.product_id IS NULL;

-- ============================================================================
-- CHECK 3: BUSINESS RULE, DATE & NULL INTEGRITY AUDIT (Must return 0)
-- ============================================================================
SELECT 'Invalid ship_date < order_date' AS audit_rule, COUNT(*) AS violation_count
FROM order_header WHERE ship_date < order_date
UNION ALL
SELECT 'Invalid negative sales or zero qty', COUNT(*)
FROM order_item WHERE sales < 0 OR quantity <= 0
UNION ALL
SELECT 'Invalid discount outside [0, 1]', COUNT(*)
FROM order_item WHERE discount < 0 OR discount > 1
UNION ALL
SELECT 'Unexpected NULLs in ORDER_HEADER', COUNT(*)
FROM order_header WHERE order_date IS NULL OR ship_date IS NULL OR customer_id IS NULL OR postal_code IS NULL;

-- ============================================================================
-- CHECK 4: JOIN VERIFICATION QUERIES ACROSS ANALYTICAL VIEWS
-- ============================================================================
-- 4A. Revenue & Profit by Region and Category
SELECT region,
       category_name,
       SUM(total_orders)  AS orders,
       SUM(total_units_sold) AS units_sold,
       ROUND(SUM(total_revenue), 2) AS revenue,
       ROUND(SUM(total_profit), 2)  AS profit
FROM vw_category_region_kpi
GROUP BY region, category_name
ORDER BY region, revenue DESC;

-- 4B. Top 10 Customers by Lifetime Sales
SELECT customer_id,
       customer_name,
       segment,
       order_count,
       total_items_bought,
       lifetime_sales,
       lifetime_profit
FROM vw_customer_summary
ORDER BY lifetime_sales DESC
FETCH FIRST 10 ROWS ONLY;

-- ============================================================================
-- CHECK 5: OVERALL DATASET STATISTICAL SUMMARY
-- ============================================================================
SELECT COUNT(DISTINCT order_id)                  AS total_orders,
       COUNT(*)                                  AS total_line_items,
       MIN(order_date)                           AS earliest_order,
       MAX(order_date)                           AS latest_order,
       ROUND(SUM(sales), 2)                      AS total_revenue,
       ROUND(SUM(profit), 2)                     AS total_profit,
       ROUND(SUM(profit) / SUM(sales) * 100, 2)  AS profit_margin_pct,
       ROUND(AVG(sales), 2)                      AS avg_line_item_sales
FROM vw_order_line_details;

-- ============================================================================
-- CHECK 6: CONSTRAINT STATUS AUDIT
-- ============================================================================
SELECT constraint_name,
       table_name,
       constraint_type,
       status,
       validated,
       delete_rule
FROM user_constraints
WHERE table_name IN (
    'CUSTOMER',
    'LOCATION',
    'SHIP_MODE',
    'CATEGORY',
    'PRODUCT',
    'ORDER_HEADER',
    'ORDER_ITEM'
)
ORDER BY table_name, constraint_type, constraint_name;