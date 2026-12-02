-- ============================================================================
-- Student Name : Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : database/ddl/03_indexes.sql
-- Purpose      : Task 5 - Create FK, composite, and function-based indexes
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;
SHOW CON_NAME;

-- ============================================================================
-- 1. FOREIGN KEY INDEXES (Speeds up joins and prevents child table locking)
-- ============================================================================

CREATE INDEX idx_product_sub_cat
  ON product (sub_category_id)
  TABLESPACE sstore_idx;

CREATE INDEX idx_order_hdr_customer
  ON order_header (customer_id)
  TABLESPACE sstore_idx;

CREATE INDEX idx_order_hdr_postal
  ON order_header (postal_code)
  TABLESPACE sstore_idx;

CREATE INDEX idx_order_hdr_ship_mode
  ON order_header (ship_mode_id)
  TABLESPACE sstore_idx;

CREATE INDEX idx_order_item_order
  ON order_item (order_id)
  TABLESPACE sstore_idx;

CREATE INDEX idx_order_item_product
  ON order_item (product_id)
  TABLESPACE sstore_idx;

-- ============================================================================
-- 2. COMPOSITE & FUNCTION-BASED INDEXES (Query & search optimization)
-- ============================================================================

-- Composite index for chronological customer order filtering and sorting
CREATE INDEX idx_order_hdr_date_cust
  ON order_header (order_date, customer_id)
  TABLESPACE sstore_idx;

-- Function-based index for case-insensitive customer name lookup
CREATE INDEX idx_customer_upper_name
  ON customer (UPPER(customer_name))
  TABLESPACE sstore_idx;

-- ============================================================================
-- 3. VERIFY ALL INDEXES IN SSTORE_IDX
-- ============================================================================
SELECT index_name,
       table_name,
       index_type,
       uniqueness,
       tablespace_name,
       status
FROM user_indexes
WHERE table_name IN (
  'CUSTOMER', 'LOCATION', 'SHIP_MODE', 'CATEGORY',
  'PRODUCT', 'ORDER_HEADER', 'ORDER_ITEM'
)
ORDER BY table_name, index_name;
