
-- ============================================================================
-- Student Name : Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : database/tests/10_validation.sql
-- Purpose      : Final data integrity and database validation
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;

-- ============================================================================
-- CHECK 1: ROW COUNTS IN ALL SEVEN NORMALIZED TABLES
-- ============================================================================
SELECT 'CUSTOMER' AS table_name, COUNT(*) AS row_count FROM customer
UNION ALL
SELECT 'LOCATION', COUNT(*) FROM location
UNION ALL
SELECT 'SHIP_MODE', COUNT(*) FROM ship_mode
UNION ALL
SELECT 'CATEGORY', COUNT(*) FROM category
UNION ALL
SELECT 'PRODUCT', COUNT(*) FROM product
UNION ALL
SELECT 'ORDER_HEADER', COUNT(*) FROM order_header
UNION ALL
SELECT 'ORDER_ITEM', COUNT(*) FROM order_item;

-- ============================================================================
-- CHECK 2: FOREIGN KEY ORPHAN AUDIT
-- Every orphan_count should be zero.
-- ============================================================================
SELECT 'PRODUCT -> CATEGORY' AS relationship, COUNT(*) AS orphan_count
FROM product p
LEFT JOIN category c ON p.sub_category_id = c.sub_category_id
WHERE c.sub_category_id IS NULL

UNION ALL

SELECT 'ORDER_HEADER -> CUSTOMER', COUNT(*)
FROM order_header oh
LEFT JOIN customer c ON oh.customer_id = c.customer_id
WHERE c.customer_id IS NULL

UNION ALL

SELECT 'ORDER_HEADER -> LOCATION', COUNT(*)
FROM order_header oh
LEFT JOIN location l ON oh.postal_code = l.postal_code
WHERE l.postal_code IS NULL

UNION ALL

SELECT 'ORDER_HEADER -> SHIP_MODE', COUNT(*)
FROM order_header oh
LEFT JOIN ship_mode sm ON oh.ship_mode_id = sm.ship_mode_id
WHERE oh.ship_mode_id IS NOT NULL
  AND sm.ship_mode_id IS NULL

UNION ALL

SELECT 'ORDER_ITEM -> ORDER_HEADER', COUNT(*)
FROM order_item oi
LEFT JOIN order_header oh ON oi.order_id = oh.order_id
WHERE oh.order_id IS NULL

UNION ALL

SELECT 'ORDER_ITEM -> PRODUCT', COUNT(*)
FROM order_item oi
LEFT JOIN product p ON oi.product_id = p.product_id
WHERE p.product_id IS NULL;

-- ============================================================================
-- CHECK 3: BUSINESS RULE VALIDATION
-- Every violation_count should be zero.
-- ============================================================================
SELECT 'Invalid shipping dates' AS validation_rule,
       COUNT(*) AS violation_count
FROM order_header
WHERE ship_date < order_date

UNION ALL

SELECT 'Negative sales or invalid quantity',
       COUNT(*)
FROM order_item
WHERE sales < 0 OR quantity <= 0

UNION ALL

SELECT 'Discount outside allowed range',
       COUNT(*)
FROM order_item
WHERE discount < 0 OR discount > 1;

-- ============================================================================
-- CHECK 4: CONSTRAINT STATUS
-- This query should return no rows.
-- ============================================================================
SELECT constraint_name,
       table_name,
       status,
       validated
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
AND (status <> 'ENABLED' OR validated <> 'VALIDATED')
ORDER BY table_name, constraint_name;

-- ============================================================================
-- CHECK 5: VERIFY REQUIRED ANALYTICAL VIEWS
-- Three views should be listed.
-- ============================================================================
SELECT view_name
FROM user_views
WHERE view_name IN (
    'VW_ORDER_LINE_DETAILS',
    'VW_CATEGORY_REGION_KPI',
    'VW_CUSTOMER_SUMMARY'
)
ORDER BY view_name;

-- ============================================================================
-- CHECK 6: OVERALL SALES SUMMARY
-- ============================================================================
SELECT COUNT(DISTINCT order_id) AS total_orders,
       COUNT(*) AS total_order_items,
       ROUND(SUM(sales), 2) AS total_revenue,
       ROUND(SUM(profit), 2) AS total_profit,
       MIN(order_date) AS earliest_order,
       MAX(order_date) AS latest_order
FROM vw_order_line_details;

-- ============================================================================
-- END OF FINAL VALIDATION
-- ============================================================================
