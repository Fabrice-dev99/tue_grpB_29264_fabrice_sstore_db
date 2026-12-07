-- ============================================================================
-- Student Name : NTWAZANGABO Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : plsql/analytics/01_window_functions.sql
-- Purpose      : Window-function business analytics (RANK, LAG, Running Total, Moving Avg)
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;

-- ============================================================================
-- 1. RANKING: Top-Profit Products Within Each Category (RANK & DENSE_RANK)
-- Business Question:
--   Which products generate the highest total profit within each product
--   category (Furniture, Office Supplies, Technology), and how do they rank?
-- Business Decision:
--   Category managers can prioritize stock for top-ranked items and reprice
--   or discontinue bottom-ranked loss-making products.
-- ============================================================================
SELECT
    c.category_name,
    p.product_id,
    p.product_name,
    ROUND(SUM(oi.sales), 2)  AS total_sales,
    ROUND(SUM(oi.profit), 2) AS total_profit,
    RANK() OVER (
        PARTITION BY c.category_name
        ORDER BY SUM(oi.profit) DESC
    ) AS profit_rank,
    DENSE_RANK() OVER (
        PARTITION BY c.category_name
        ORDER BY SUM(oi.profit) DESC
    ) AS profit_dense_rank
FROM order_item oi
JOIN product p
    ON oi.product_id = p.product_id
JOIN category c
    ON p.sub_category_id = c.sub_category_id
GROUP BY
    c.category_name,
    p.product_id,
    p.product_name
ORDER BY
    c.category_name,
    profit_rank
FETCH FIRST 15 ROWS ONLY;


-- ============================================================================
-- 2. PREVIOUS ROW COMPARISON: Month-over-Month Sales Growth by Region (LAG)
-- Business Question:
--   How does each region's monthly sales compare to the immediately preceding
--   month, and what is the month-over-month dollar and percentage change?
-- Business Decision:
--   Regional directors can spot seasonal slowdowns early and launch targeted
--   regional promotions during underperforming months.
-- ============================================================================
WITH monthly_region_sales AS (
    SELECT
        l.region,
        TRUNC(oh.order_date, 'MM') AS sales_month,
        ROUND(SUM(oi.sales), 2)    AS monthly_sales
    FROM order_header oh
    JOIN location l
        ON oh.postal_code = l.postal_code
    JOIN order_item oi
        ON oh.order_id = oi.order_id
    GROUP BY
        l.region,
        TRUNC(oh.order_date, 'MM')
)
SELECT
    region,
    TO_CHAR(sales_month, 'YYYY-MM') AS sales_month,
    monthly_sales,
    LAG(monthly_sales, 1) OVER (
        PARTITION BY region
        ORDER BY sales_month
    ) AS prev_month_sales,
    ROUND(
        monthly_sales - LAG(monthly_sales, 1) OVER (
            PARTITION BY region
            ORDER BY sales_month
        ), 2
    ) AS mom_change_usd,
    ROUND(
        ((monthly_sales - LAG(monthly_sales, 1) OVER (
            PARTITION BY region
            ORDER BY sales_month
        )) / NULLIF(LAG(monthly_sales, 1) OVER (
            PARTITION BY region
            ORDER BY sales_month
        ), 0)) * 100, 2
    ) AS mom_growth_pct
FROM monthly_region_sales
ORDER BY
    region,
    sales_month
FETCH FIRST 20 ROWS ONLY;


-- ============================================================================
-- 3. RUNNING TOTAL: Cumulative Revenue by Region Over Time (SUM OVER)
-- Business Question:
--   How does cumulative revenue build up chronologically across each region?
-- Business Decision:
--   Finance and sales leadership can track annual target pacing per region and
--   reallocate marketing spend to lagging territories.
-- ============================================================================
WITH daily_region_sales AS (
    SELECT
        l.region,
        oh.order_date,
        ROUND(SUM(oi.sales), 2) AS daily_sales
    FROM order_header oh
    JOIN location l
        ON oh.postal_code = l.postal_code
    JOIN order_item oi
        ON oh.order_id = oi.order_id
    GROUP BY
        l.region,
        oh.order_date
)
SELECT
    region,
    order_date,
    daily_sales,
    ROUND(
        SUM(daily_sales) OVER (
            PARTITION BY region
            ORDER BY order_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ), 2
    ) AS cumulative_region_sales
FROM daily_region_sales
ORDER BY
    region,
    order_date
FETCH FIRST 20 ROWS ONLY;


-- ============================================================================
-- 4. MOVING AVERAGE: Customer 3-Order Rolling Spend Trend (AVG OVER)
-- Business Question:
--   What is each customer's moving 3-order average spend over time?
-- Business Decision:
--   Account managers can identify high-value customers whose rolling average
--   spend is declining and offer proactive loyalty incentives.
-- ============================================================================
WITH customer_orders AS (
    SELECT
        oh.customer_id,
        c.customer_name,
        oh.order_id,
        oh.order_date,
        ROUND(SUM(oi.sales), 2) AS order_total
    FROM order_header oh
    JOIN customer c
        ON oh.customer_id = c.customer_id
    JOIN order_item oi
        ON oh.order_id = oi.order_id
    GROUP BY
        oh.customer_id,
        c.customer_name,
        oh.order_id,
        oh.order_date
)
SELECT
    customer_id,
    customer_name,
    order_id,
    order_date,
    order_total,
    ROUND(
        AVG(order_total) OVER (
            PARTITION BY customer_id
            ORDER BY order_date, order_id
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ), 2
    ) AS moving_3_order_avg
FROM customer_orders
ORDER BY
    customer_id,
    order_date
FETCH FIRST 20 ROWS ONLY;
