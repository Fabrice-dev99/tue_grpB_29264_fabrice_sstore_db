-- ============================================================================
-- Student Name : Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : database/dml/06_clean.sql
-- Purpose      : Task 8 - Clean, standardize, and deduplicate staging data
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;
SHOW CON_NAME;
SET DEFINE OFF;

BEGIN
  EXECUTE IMMEDIATE 'DROP TABLE stg_superstore_clean PURGE';
EXCEPTION
  WHEN OTHERS THEN NULL;
END;
/

-- Build cleaned staging table with proper Oracle data types & deduplication
CREATE TABLE stg_superstore_clean TABLESPACE sstore_data AS
WITH parsed_raw AS (
  SELECT
    TO_NUMBER(TRIM(row_id) DEFAULT NULL ON CONVERSION ERROR)   AS row_id,
    UPPER(TRIM(order_id))                                      AS order_id,
    COALESCE(
      TO_DATE(TRIM(order_date) DEFAULT NULL ON CONVERSION ERROR, 'MM/DD/YYYY'),
      TO_DATE(TRIM(order_date) DEFAULT NULL ON CONVERSION ERROR, 'DD/MM/YYYY'),
      TO_DATE(TRIM(order_date) DEFAULT NULL ON CONVERSION ERROR, 'DD-MM-YYYY'),
      TO_DATE(TRIM(order_date) DEFAULT NULL ON CONVERSION ERROR, 'YYYY-MM-DD')
    )                                                          AS order_date,
    COALESCE(
      TO_DATE(TRIM(ship_date) DEFAULT NULL ON CONVERSION ERROR, 'MM/DD/YYYY'),
      TO_DATE(TRIM(ship_date) DEFAULT NULL ON CONVERSION ERROR, 'DD/MM/YYYY'),
      TO_DATE(TRIM(ship_date) DEFAULT NULL ON CONVERSION ERROR, 'DD-MM-YYYY'),
      TO_DATE(TRIM(ship_date) DEFAULT NULL ON CONVERSION ERROR, 'YYYY-MM-DD')
    )                                                          AS ship_date,
    INITCAP(TRIM(ship_mode))                                   AS ship_mode,
    UPPER(TRIM(customer_id))                                   AS customer_id,
    TRIM(customer_name)                                        AS customer_name,
    INITCAP(TRIM(segment))                                     AS segment,
    NVL(INITCAP(TRIM(country)), 'United States')               AS country,
    INITCAP(TRIM(city))                                        AS city,
    INITCAP(TRIM(state))                                       AS state,
    -- Impute known missing Burlington, VT ZIP code ('05401') and pad 5-digit US ZIPs
    CASE
      WHEN TRIM(postal_code) IS NULL AND UPPER(TRIM(city)) = 'BURLINGTON' THEN '05401'
      WHEN TRIM(postal_code) IS NULL THEN '00000'
      WHEN REGEXP_LIKE(TRIM(postal_code), '^\d{1,5}$') THEN LPAD(TRIM(postal_code), 5, '0')
      ELSE UPPER(TRIM(postal_code))
    END                                                        AS postal_code,
    INITCAP(TRIM(region))                                      AS region,
    UPPER(TRIM(product_id))                                    AS product_id,
    INITCAP(TRIM(category))                                    AS category,
    INITCAP(TRIM(sub_category))                                AS sub_category,
    TRIM(product_name)                                         AS product_name,
    ROUND(TO_NUMBER(TRIM(sales) DEFAULT NULL ON CONVERSION ERROR), 2)    AS sales,
    TRUNC(TO_NUMBER(TRIM(quantity) DEFAULT NULL ON CONVERSION ERROR))    AS quantity,
    ROUND(TO_NUMBER(TRIM(discount) DEFAULT 0 ON CONVERSION ERROR), 2)    AS discount,
    ROUND(TO_NUMBER(TRIM(profit) DEFAULT NULL ON CONVERSION ERROR), 2)   AS profit,
    ROW_NUMBER() OVER (
      PARTITION BY UPPER(TRIM(order_id)), UPPER(TRIM(product_id))
      ORDER BY TO_NUMBER(TRIM(row_id) DEFAULT 999999 ON CONVERSION ERROR)
    ) AS rn
  FROM stg_superstore_raw
  WHERE TRIM(order_id) IS NOT NULL
    AND TRIM(customer_id) IS NOT NULL
    AND TRIM(product_id) IS NOT NULL
)
SELECT
  row_id,
  order_id,
  order_date,
  CASE WHEN ship_date < order_date THEN order_date ELSE ship_date END AS ship_date,
  ship_mode,
  customer_id,
  customer_name,
  segment,
  country,
  city,
  state,
  postal_code,
  region,
  product_id,
  category,
  sub_category,
  product_name,
  sales,
  quantity,
  CASE WHEN discount < 0 THEN 0 WHEN discount > 1 THEN 1 ELSE discount END AS discount,
  profit
FROM parsed_raw
WHERE rn = 1
  AND row_id IS NOT NULL
  AND order_date IS NOT NULL
  AND ship_date IS NOT NULL
  AND sales >= 0
  AND quantity > 0
  AND profit IS NOT NULL
  AND segment IN ('Consumer', 'Corporate', 'Home Office')
  AND region IN ('West', 'East', 'Central', 'South')
  AND ship_mode IN ('Standard Class', 'Second Class', 'First Class', 'Same Day')
  AND category IN ('Furniture', 'Office Supplies', 'Technology');

-- Task 8 Required Report: Row Counts Before vs. After Cleaning
SELECT
  (SELECT COUNT(*) FROM stg_superstore_raw)   AS rows_before_cleaning,
  (SELECT COUNT(*) FROM stg_superstore_clean) AS rows_after_cleaning,
  (SELECT COUNT(*) FROM stg_superstore_raw) -
  (SELECT COUNT(*) FROM stg_superstore_clean) AS rows_removed_or_deduped
FROM dual;
