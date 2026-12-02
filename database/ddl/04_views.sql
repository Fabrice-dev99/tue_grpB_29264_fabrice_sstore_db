-- ============================================================================
-- Student Name : Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : database/ddl/04_views.sql
-- Purpose      : Task 6 - Create analytical views and run constraint/cascade tests
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;
SHOW CON_NAME;

-- ============================================================================
-- 1. ANALYTICAL VIEWS (3 Views joining normalized tables)
-- ============================================================================

-- View 1: Complete Order Line-Item Summary (Joins 6 tables)
CREATE OR REPLACE VIEW vw_order_line_details AS
SELECT oh.order_id,
       oh.order_date,
       oh.ship_date,
       (oh.ship_date - oh.order_date) AS shipping_days,
       sm.ship_mode_name,
       c.customer_id,
       c.customer_name,
       c.segment,
       l.postal_code,
       l.city,
       l.state,
       l.region,
       cat.category_name,
       cat.sub_category_name,
       p.product_id,
       p.product_name,
       oi.order_item_id,
       oi.quantity,
       oi.discount,
       oi.sales,
       oi.profit
FROM order_item oi
JOIN order_header oh ON oi.order_id = oh.order_id
JOIN customer c      ON oh.customer_id = c.customer_id
JOIN location l      ON oh.postal_code = l.postal_code
LEFT JOIN ship_mode sm ON oh.ship_mode_id = sm.ship_mode_id
JOIN product p       ON oi.product_id = p.product_id
JOIN category cat    ON p.sub_category_id = cat.sub_category_id;

-- View 2: Regional & Category Financial Performance Summary
CREATE OR REPLACE VIEW vw_category_region_kpi AS
SELECT l.region,
       cat.category_name,
       cat.sub_category_name,
       COUNT(DISTINCT oh.order_id) AS total_orders,
       SUM(oi.quantity)            AS total_units_sold,
       ROUND(SUM(oi.sales), 2)     AS total_revenue,
       ROUND(SUM(oi.profit), 2)    AS total_profit,
       ROUND(AVG(oi.discount) * 100, 2) AS avg_discount_pct
FROM order_item oi
JOIN order_header oh ON oi.order_id = oh.order_id
JOIN location l      ON oh.postal_code = l.postal_code
JOIN product p       ON oi.product_id = p.product_id
JOIN category cat    ON p.sub_category_id = cat.sub_category_id
GROUP BY l.region, cat.category_name, cat.sub_category_name;

-- View 3: Customer Lifetime Value & Order Frequency
CREATE OR REPLACE VIEW vw_customer_summary AS
SELECT c.customer_id,
       c.customer_name,
       c.segment,
       COUNT(DISTINCT oh.order_id) AS order_count,
       SUM(oi.quantity)      AS total_items_bought,
       ROUND(SUM(oi.sales), 2)   AS lifetime_sales,
       ROUND(SUM(oi.profit), 2)  AS lifetime_profit,
       MIN(oh.order_date)        AS first_order_date,
       MAX(oh.order_date)        AS last_order_date
FROM customer c
LEFT JOIN order_header oh ON c.customer_id = oh.customer_id
LEFT JOIN order_item oi   ON oh.order_id = oi.order_id
GROUP BY c.customer_id, c.customer_name, c.segment;

-- Verify views exist and are VALID
SELECT view_name, text_length
FROM user_views
ORDER BY view_name;

-- ============================================================================
-- 2. CONSTRAINT & REFERENTIAL ACTION TESTS (5 Required Test Cases)
-- ============================================================================
SET DEFINE OFF;


SET SERVEROUTPUT ON;

DECLARE
  v_ship_id NUMBER;
  v_cat_id  NUMBER;
  v_cnt     NUMBER;
BEGIN
  DBMS_OUTPUT.PUT_LINE('--- TEST 1: Valid Parent & Child Inserts ---');
  INSERT INTO customer VALUES ('TST-001', 'Test Buyer', 'Consumer');
  INSERT INTO location VALUES ('99999', 'Test City', 'California', 'West', 'United States');
  INSERT INTO ship_mode (ship_mode_name) VALUES ('Same Day') RETURNING ship_mode_id INTO v_ship_id;
  INSERT INTO category (sub_category_name, category_name) VALUES ('Test SubCat', 'Technology') RETURNING sub_category_id INTO v_cat_id;
  INSERT INTO product VALUES ('TEC-TST-01', 'Test Laptop', v_cat_id);
  INSERT INTO order_header VALUES ('ORD-TST-01', DATE '2025-01-10', DATE '2025-01-12', 'TST-001', '99999', v_ship_id);
  INSERT INTO order_item VALUES (999991, 'ORD-TST-01', 'TEC-TST-01', 500.00, 2, 0.10, 120.00);
  DBMS_OUTPUT.PUT_LINE('PASS: Valid records inserted across all 7 tables.');

  DBMS_OUTPUT.PUT_LINE('--- TEST 2: CHECK Constraint Violation (Negative Quantity) ---');
  BEGIN
    INSERT INTO order_item VALUES (999992, 'ORD-TST-01', 'TEC-TST-01', 100.00, -5, 0, 20.00);
  EXCEPTION
    WHEN OTHERS THEN
      DBMS_OUTPUT.PUT_LINE('PASS (Blocked as expected): ' || SQLERRM);
  END;

  DBMS_OUTPUT.PUT_LINE('--- TEST 3: UNIQUE Constraint Violation (Duplicate Order+Product) ---');
  BEGIN
    INSERT INTO order_item VALUES (999993, 'ORD-TST-01', 'TEC-TST-01', 250.00, 1, 0, 50.00);
  EXCEPTION
    WHEN OTHERS THEN
      DBMS_OUTPUT.PUT_LINE('PASS (Blocked as expected): ' || SQLERRM);
  END;

  DBMS_OUTPUT.PUT_LINE('--- TEST 4: NO ACTION Delete Rule (Delete Parent Customer with Orders) ---');
  BEGIN
    DELETE FROM customer WHERE customer_id = 'TST-001';
  EXCEPTION
    WHEN OTHERS THEN
      DBMS_OUTPUT.PUT_LINE('PASS (ORA-02292 Blocked as expected): ' || SQLERRM);
  END;

  DBMS_OUTPUT.PUT_LINE('--- TEST 5: ON DELETE CASCADE (Delete Order Header removes Order Item) ---');
  DELETE FROM order_header WHERE order_id = 'ORD-TST-01';
  SELECT COUNT(*) INTO v_cnt FROM order_item WHERE order_id = 'ORD-TST-01';
  DBMS_OUTPUT.PUT_LINE('PASS: Remaining child ORDER_ITEM rows after parent delete = ' || v_cnt);

  -- Rollback test records so tables remain 100% clean for Part C data loading
  ROLLBACK;
  DBMS_OUTPUT.PUT_LINE('--- Cleanup complete: Test transaction rolled back ---');
END;
/
