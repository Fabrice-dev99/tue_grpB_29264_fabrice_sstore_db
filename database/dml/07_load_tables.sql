-- ============================================================================
-- Student Name : Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : database/dml/07_load.sql
-- Purpose      : Task 9 - Load cleaned data into 3NF parent & child tables
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;
SHOW CON_NAME;
SET DEFINE OFF;

-- Clear child tables before parent tables if re-running cleanly
DELETE FROM order_item;
DELETE FROM order_header;
DELETE FROM product;
DELETE FROM category;
DELETE FROM ship_mode;
DELETE FROM location;
DELETE FROM customer;
COMMIT;

-- ============================================================================
-- STEP 1: LOAD PARENT TABLES FIRST
-- ============================================================================

-- 1. CUSTOMER (One row per unique customer_id)
INSERT INTO customer (customer_id, customer_name, segment)
SELECT customer_id,
       MAX(customer_name),
       MAX(segment)
FROM stg_superstore_clean
GROUP BY customer_id;

-- 2. LOCATION (One row per unique postal_code)
INSERT INTO location (postal_code, city, state, region, country)
SELECT postal_code,
       MAX(city),
       MAX(state),
       MAX(region),
       MAX(country)
FROM stg_superstore_clean
GROUP BY postal_code;

-- 3. SHIP_MODE (Distinct shipping tiers)
INSERT INTO ship_mode (ship_mode_name)
SELECT DISTINCT ship_mode
FROM stg_superstore_clean
ORDER BY ship_mode;

-- 4. CATEGORY (Distinct sub-categories mapped to parent categories)
INSERT INTO category (sub_category_name, category_name)
SELECT sub_category,
       MAX(category)
FROM stg_superstore_clean
GROUP BY sub_category
ORDER BY sub_category;

-- ============================================================================
-- STEP 2: LOAD CHILD & BRIDGE TABLES
-- ============================================================================

-- 5. PRODUCT (Child of CATEGORY)
INSERT INTO product (product_id, product_name, sub_category_id)
SELECT s.product_id,
       MAX(s.product_name),
       MAX(c.sub_category_id)
FROM stg_superstore_clean s
JOIN category c ON s.sub_category = c.sub_category_name
GROUP BY s.product_id;

-- 6. ORDER_HEADER (Child of CUSTOMER, LOCATION, SHIP_MODE)
INSERT INTO order_header (order_id, order_date, ship_date, customer_id, postal_code, ship_mode_id)
SELECT s.order_id,
       MIN(s.order_date),
       MAX(s.ship_date),
       MAX(s.customer_id),
       MAX(s.postal_code),
       MAX(sm.ship_mode_id)
FROM stg_superstore_clean s
JOIN ship_mode sm ON s.ship_mode = sm.ship_mode_name
GROUP BY s.order_id;

-- 7. ORDER_ITEM (Child of ORDER_HEADER and PRODUCT)
INSERT INTO order_item (order_item_id, order_id, product_id, sales, quantity, discount, profit)
SELECT row_id,
       order_id,
       product_id,
       sales,
       quantity,
       discount,
       profit
FROM stg_superstore_clean;

COMMIT;

-- ============================================================================
-- STEP 3: VERIFY ROW COUNTS ACROSS ALL 7 NORMALIZED TABLES (Task 9)
-- ============================================================================
SELECT 'CUSTOMER'     AS table_name, COUNT(*) AS row_count FROM customer     UNION ALL
SELECT 'LOCATION'     AS table_name, COUNT(*) AS row_count FROM location     UNION ALL
SELECT 'SHIP_MODE'    AS table_name, COUNT(*) AS row_count FROM ship_mode    UNION ALL
SELECT 'CATEGORY'     AS table_name, COUNT(*) AS row_count FROM category     UNION ALL
SELECT 'PRODUCT'      AS table_name, COUNT(*) AS row_count FROM product      UNION ALL
SELECT 'ORDER_HEADER' AS table_name, COUNT(*) AS row_count FROM order_header UNION ALL
SELECT 'ORDER_ITEM'   AS table_name, COUNT(*) AS row_count FROM order_item;
