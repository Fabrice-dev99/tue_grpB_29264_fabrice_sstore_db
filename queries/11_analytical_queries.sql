
-- ============================================================================
-- Student Name : NTWAZANGABO Fabrice
-- Student ID   : 29264
-- Group        : Tuesday (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : queries/11_analytical_queries.sql
-- Purpose      : Demonstrate JOIN, GROUP BY, subqueries and analytical views
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;

-- 1. JOIN: Show orders with customer names
SELECT
    oh.order_id,
    oh.order_date,
    c.customer_name,
    c.segment
FROM order_header oh
JOIN customer c
    ON oh.customer_id = c.customer_id
FETCH FIRST 10 ROWS ONLY;

-- 2. GROUP BY: Total sales by region
SELECT
    l.region,
    ROUND(SUM(oi.sales), 2) AS total_sales
FROM order_header oh
JOIN location l
    ON oh.postal_code = l.postal_code
JOIN order_item oi
    ON oh.order_id = oi.order_id
GROUP BY l.region
ORDER BY total_sales DESC;

-- 3. SUBQUERY: Customers whose sales exceed average customer sales
SELECT
    c.customer_id,
    c.customer_name
FROM customer c
WHERE (
    SELECT NVL(SUM(oi.sales), 0)
    FROM order_header oh
    JOIN order_item oi
        ON oh.order_id = oi.order_id
    WHERE oh.customer_id = c.customer_id
) > (
    SELECT AVG(customer_sales)
    FROM (
        SELECT SUM(oi.sales) AS customer_sales
        FROM order_header oh
        JOIN order_item oi
            ON oh.order_id = oi.order_id
        GROUP BY oh.customer_id
    )
);

-- 4. VIEW: Display customer lifetime sales summary
SELECT
    customer_id,
    customer_name,
    order_count,
    lifetime_sales,
    lifetime_profit
FROM vw_customer_summary
ORDER BY lifetime_sales DESC
FETCH FIRST 10 ROWS ONLY;

-- 5. VIEW: Display regional and category performance
SELECT *
FROM vw_category_region_kpi
ORDER BY total_revenue DESC
FETCH FIRST 10 ROWS ONLY;

-- 6. VIEW: Display order line details
SELECT *
FROM vw_order_line_details
FETCH FIRST 10 ROWS ONLY;
