-- ============================================================================
-- Student Name : Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : database/dml/05_staging.sql
-- Purpose      : Task 7 - Create raw staging table matching superstore.csv (21 cols)
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;
SHOW CON_NAME;

BEGIN
  EXECUTE IMMEDIATE 'DROP TABLE stg_superstore_raw PURGE';
EXCEPTION
  WHEN OTHERS THEN NULL;
END;
/

CREATE TABLE stg_superstore_raw (
  row_id        VARCHAR2(20),
  order_id      VARCHAR2(30),
  order_date    VARCHAR2(30),
  ship_date     VARCHAR2(30),
  ship_mode     VARCHAR2(50),
  customer_id   VARCHAR2(30),
  customer_name VARCHAR2(150),
  segment       VARCHAR2(50),
  country       VARCHAR2(60),
  city          VARCHAR2(80),
  state         VARCHAR2(60),
  postal_code   VARCHAR2(20),
  region        VARCHAR2(30),
  product_id    VARCHAR2(30),
  category      VARCHAR2(50),
  sub_category  VARCHAR2(50),
  product_name  VARCHAR2(300),
  sales         VARCHAR2(30),
  quantity      VARCHAR2(20),
  discount      VARCHAR2(20),
  profit        VARCHAR2(30)
) TABLESPACE sstore_data;

SELECT column_id, column_name
FROM user_tab_columns
WHERE table_name = 'STG_SUPERSTORE_RAW'
ORDER BY column_id;

SELECT COUNT(*) AS raw_row_count FROM stg_superstore_raw