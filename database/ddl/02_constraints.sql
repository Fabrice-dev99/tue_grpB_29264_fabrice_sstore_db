-- ============================================================================
-- Student Name : Fabrice
-- Student ID   : 29264
-- Group        : Tue (Group B)
-- Project Name : Superstore Retail Sales Analytics (sstore)
-- File         : database/ddl/02_constraints.sql
-- Purpose      : Tasks 3 & 4 - Add named PK, UQ, CK, and FK constraints
-- ============================================================================

ALTER SESSION SET CONTAINER = tue_29264_fabrice_sstore_db;

-- ============================================================================
-- 1. PRIMARY KEY CONSTRAINTS (Parent tables first)
-- ============================================================================

ALTER TABLE customer
  ADD CONSTRAINT pk_customer PRIMARY KEY (customer_id)
  USING INDEX TABLESPACE sstore_idx;

ALTER TABLE location
  ADD CONSTRAINT pk_location PRIMARY KEY (postal_code)
  USING INDEX TABLESPACE sstore_idx;

ALTER TABLE ship_mode
  ADD CONSTRAINT pk_ship_mode PRIMARY KEY (ship_mode_id)
  USING INDEX TABLESPACE sstore_idx;

ALTER TABLE category
  ADD CONSTRAINT pk_category PRIMARY KEY (sub_category_id)
  USING INDEX TABLESPACE sstore_idx;

ALTER TABLE product
  ADD CONSTRAINT pk_product PRIMARY KEY (product_id)
  USING INDEX TABLESPACE sstore_idx;

ALTER TABLE order_header
  ADD CONSTRAINT pk_order_header PRIMARY KEY (order_id)
  USING INDEX TABLESPACE sstore_idx;

ALTER TABLE order_item
  ADD CONSTRAINT pk_order_item PRIMARY KEY (order_item_id)
  USING INDEX TABLESPACE sstore_idx;

-- ============================================================================
-- 2. UNIQUE CONSTRAINTS
-- ============================================================================

ALTER TABLE ship_mode
  ADD CONSTRAINT uq_ship_mode_name UNIQUE (ship_mode_name)
  USING INDEX TABLESPACE sstore_idx;

ALTER TABLE category
  ADD CONSTRAINT uq_category_sub_name UNIQUE (sub_category_name)
  USING INDEX TABLESPACE sstore_idx;

-- Composite unique constraint: prevents duplicate product lines within one order
ALTER TABLE order_item
  ADD CONSTRAINT uq_order_item_order_prod UNIQUE (order_id, product_id)
  USING INDEX TABLESPACE sstore_idx;

-- ============================================================================
-- 3. CHECK CONSTRAINTS (Domain & Business Rule Validation)
-- ============================================================================

ALTER TABLE customer
  ADD CONSTRAINT ck_customer_segment
  CHECK (segment IN ('Consumer', 'Corporate', 'Home Office'));

ALTER TABLE location
  ADD CONSTRAINT ck_location_region
  CHECK (region IN ('West', 'East', 'Central', 'South'));

ALTER TABLE ship_mode
  ADD CONSTRAINT ck_ship_mode_name
  CHECK (ship_mode_name IN ('Standard Class', 'Second Class', 'First Class', 'Same Day'));

ALTER TABLE category
  ADD CONSTRAINT ck_category_name
  CHECK (category_name IN ('Furniture', 'Office Supplies', 'Technology'));

-- Ship date cannot occur before order date
ALTER TABLE order_header
  ADD CONSTRAINT ck_order_header_dates
  CHECK (ship_date >= order_date);

ALTER TABLE order_item
  ADD CONSTRAINT ck_order_item_sales
  CHECK (sales >= 0);

ALTER TABLE order_item
  ADD CONSTRAINT ck_order_item_quantity
  CHECK (quantity > 0);

ALTER TABLE order_item
  ADD CONSTRAINT ck_order_item_discount
  CHECK (discount >= 0 AND discount <= 1);

-- ============================================================================
-- 4. FOREIGN KEY CONSTRAINTS & REFERENTIAL ACTIONS (Task 4)
-- ============================================================================

-- PRODUCT -> CATEGORY (NO ACTION - default in Oracle)
ALTER TABLE product
  ADD CONSTRAINT fk_product_category
  FOREIGN KEY (sub_category_id) REFERENCES category (sub_category_id);

-- ORDER_HEADER -> CUSTOMER (NO ACTION - preserves customer sales history)
ALTER TABLE order_header
  ADD CONSTRAINT fk_order_header_customer
  FOREIGN KEY (customer_id) REFERENCES customer (customer_id);

-- ORDER_HEADER -> LOCATION (NO ACTION - preserves shipping destination history)
ALTER TABLE order_header
  ADD CONSTRAINT fk_order_header_location
  FOREIGN KEY (postal_code) REFERENCES location (postal_code);

-- ORDER_HEADER -> SHIP_MODE (ON DELETE SET NULL - keeps order if tier retired)
ALTER TABLE order_header
  ADD CONSTRAINT fk_order_header_ship_mode
  FOREIGN KEY (ship_mode_id) REFERENCES ship_mode (ship_mode_id)
  ON DELETE SET NULL;

-- ORDER_ITEM -> ORDER_HEADER (ON DELETE CASCADE - removes lines if order deleted)
ALTER TABLE order_item
  ADD CONSTRAINT fk_order_item_order
  FOREIGN KEY (order_id) REFERENCES order_header (order_id)
  ON DELETE CASCADE;

-- ORDER_ITEM -> PRODUCT (NO ACTION - prevents deleting sold catalog items)
ALTER TABLE order_item
  ADD CONSTRAINT fk_order_item_product
  FOREIGN KEY (product_id) REFERENCES product (product_id);

-- ============================================================================
-- 5. VERIFY CONSTRAINT STATUS (Task 3 Requirement)
-- ============================================================================
SELECT constraint_name,
       constraint_type,
       table_name,
       status,
       validated,
       delete_rule
FROM user_constraints
WHERE table_name IN (
  'CUSTOMER', 'LOCATION', 'SHIP_MODE', 'CATEGORY',
  'PRODUCT', 'ORDER_HEADER', 'ORDER_ITEM'
)
ORDER BY table_name, constraint_type, constraint_name;
