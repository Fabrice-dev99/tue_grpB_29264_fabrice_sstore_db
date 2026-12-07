

# Physical Data Dictionary & Design Justifications — Superstore Retail Sales Analytics (Phase IV)

- **Student:** NTWAZANGABO Fabrice
- **Student ID:** 29264
- **Group:** Tuesday (Group B)
- **Course:** INSY 8311 — Database Development with PL/SQL
- **PDB Name:** `tue_29264_fabrice_sstore_db`
- **Tablespaces:** `sstore_data` (Tables), `sstore_idx` (Indexes)

---

# Part 1: Table Definitions, Normalization and Physical Column Specifications (Task 2)

## 1. CUSTOMER

**Purpose:** Stores unique retail buyers who place orders at the Superstore, along with their market segment classification.

**Normalization (3NF):** In 3NF because every non-key attribute (`customer_name`, `segment`) depends strictly and non-transitively on the primary key (`customer_id`). Moving customer details out of `ORDER_HEADER` eliminated the transitive dependency:

`order_id → customer_id → {customer_name, segment}`

**Keys:** Uses the natural primary key `customer_id` (e.g., `CG-12520`) because the source enterprise system already assigns a unique alphanumeric code to every customer.

| Column | Data Type | Null? | Constraint | Description / Justification |
|---|---|---|---|---|
| `customer_id` | VARCHAR2(15) | No | `pk_customer` (PK) | Natural unique business code identifying each customer (e.g., CG-12520). |
| `customer_name` | VARCHAR2(100) | No | NOT NULL | Full name of the buyer; required for invoicing, receipts and account lookup. |
| `segment` | VARCHAR2(20) | No | NOT NULL, `ck_customer_segment` | Restricts market classification to Consumer, Corporate or Home Office. |

## 2. LOCATION

**Purpose:** Stores standardized US geographic delivery destinations keyed by postal/ZIP code.

**Normalization (3NF):** In 3NF because `city`, `state`, `region` and `country` depend directly on `postal_code`, with no repeating groups or partial dependencies. Separating location details from `ORDER_HEADER` removed the transitive dependency:

`order_id → postal_code → {city, state, region, country}`

**Keys:** Uses the natural primary key `postal_code` (`VARCHAR2(10)` rather than NUMBER) to preserve leading zeros, such as `05401`.

| Column | Data Type | Null? | Constraint | Description / Justification |
|---|---|---|---|---|
| `postal_code` | VARCHAR2(10) | No | `pk_location` (PK) | Standardized US ZIP code stored as text to retain leading zeros. |
| `city` | VARCHAR2(60) | No | NOT NULL | Delivery city name; required for regional sales reporting and shipping routing. |
| `state` | VARCHAR2(50) | No | NOT NULL | US state name; required for state-level territory performance analysis. |
| `region` | VARCHAR2(20) | No | NOT NULL, `ck_location_region` | Enforces valid sales territories: West, East, Central or South. |
| `country` | VARCHAR2(50) | No | NOT NULL, DEFAULT 'United States' | Delivery country; defaults to United States because the dataset contains domestic Superstore orders. |

## 3. SHIP_MODE

**Purpose:** Lookup table defining the available delivery service tiers offered for customer shipments.

**Normalization (3NF):** In 3NF because `ship_mode_name` depends solely on `ship_mode_id`. Extracting shipping modes into a lookup entity prevents text anomalies and removes repeating shipping descriptions from `ORDER_HEADER`.

**Keys:** Uses a surrogate identity primary key `ship_mode_id` (`NUMBER(5)`) for compact integer joins, paired with a UNIQUE constraint (`uq_ship_mode_name`) on `ship_mode_name` to prevent duplicate tier names.

| Column | Data Type | Null? | Constraint | Description / Justification |
|---|---|---|---|---|
| `ship_mode_id` | NUMBER(5) | No | `pk_ship_mode` (PK, IDENTITY) | Compact, automatically generated surrogate key for joins with ORDER_HEADER. |
| `ship_mode_name` | VARCHAR2(30) | No | NOT NULL, `uq_ship_mode_name` (UQ), `ck_ship_mode_name` | Ensures unique and valid delivery tiers: Standard Class, Second Class, First Class and Same Day. |

## 4. CATEGORY

**Purpose:** Lookup entity organizing specific product sub-categories under broad retail departments.

**Normalization (3NF):** In 3NF because `sub_category_name` and `category_name` depend directly on `sub_category_id`. Extracting this hierarchy out of `PRODUCT` eliminated the transitive dependency:

`product_id → sub_category_id → {sub_category_name, category_name}`

**Keys:** Uses a surrogate identity primary key `sub_category_id` (`NUMBER(5)`) and enforces uniqueness on `sub_category_name` (`uq_category_sub_name`) so each sub-category is identified uniquely.

| Column | Data Type | Null? | Constraint | Description / Justification |
|---|---|---|---|---|
| `sub_category_id` | NUMBER(5) | No | `pk_category` (PK, IDENTITY) | Surrogate primary key uniquely identifying each product sub-category. |
| `sub_category_name` | VARCHAR2(40) | No | NOT NULL, `uq_category_sub_name` (UQ) | Unique sub-category title, such as Bookcases, Chairs or Phones. |
| `category_name` | VARCHAR2(30) | No | NOT NULL, `ck_category_name` | Enforces valid top-level departments: Furniture, Office Supplies or Technology. |

## 5. PRODUCT

**Purpose:** Stores unique catalog items available for sale at the Superstore.

**Normalization (3NF):** In 3NF because `product_name` and `sub_category_id` depend exclusively on the primary key `product_id`, with category-level attributes normalized into `CATEGORY`.

**Keys:** Uses the natural catalog SKU `product_id` (e.g., `FUR-BO-10001798`) as primary key because every catalog item carries a unique standardized identifier in the source dataset.

| Column | Data Type | Null? | Constraint | Description / Justification |
|---|---|---|---|---|
| `product_id` | VARCHAR2(20) | No | `pk_product` (PK) | Unique natural product catalog SKU (e.g., FUR-BO-10001798). |
| `product_name` | VARCHAR2(200) | No | NOT NULL | Full descriptive title of the product; sized at 200 characters to prevent truncation of long item names. |
| `sub_category_id` | NUMBER(5) | No | NOT NULL, `fk_product_category` (FK → CATEGORY) | Links every product to its parent sub-category classification. |

## 6. ORDER_HEADER

**Purpose:** Stores header-level transaction metadata for each customer purchase order, including dates, buyer, destination and shipping method.

**Normalization (3NF):** In 3NF because `order_date`, `ship_date`, `customer_id`, `postal_code` and `ship_mode_id` depend strictly on `order_id`, while descriptive customer, location and shipping attributes reside in their respective parent tables.

**Keys:** Uses the natural transaction identifier `order_id` (e.g., `CA-2016-152156`) as primary key to prevent duplicate order headers when loading multi-line orders.

| Column | Data Type | Null? | Constraint | Description / Justification |
|---|---|---|---|---|
| `order_id` | VARCHAR2(20) | No | `pk_order_header` (PK) | Unique transaction code identifying each customer order. |
| `order_date` | DATE | No | NOT NULL | Calendar date the customer placed the order; required for time-series analytics. |
| `ship_date` | DATE | No | NOT NULL, `ck_order_header_dates` | Dispatch date; check constraint guarantees `ship_date >= order_date`. |
| `customer_id` | VARCHAR2(15) | No | NOT NULL, `fk_order_header_customer` (FK → CUSTOMER) | Links the order to the customer who placed it. |
| `postal_code` | VARCHAR2(10) | No | NOT NULL, `fk_order_header_location` (FK → LOCATION) | Links the order to its delivery ZIP code. |
| `ship_mode_id` | NUMBER(5) | Yes | `fk_order_header_ship_mode` (FK → SHIP_MODE) | Links the order to its delivery tier; nullable to support ON DELETE SET NULL if a shipping tier is retired. |

## 7. ORDER_ITEM

**Purpose:** Junction/bridge entity storing individual product line items purchased within each order, resolving the many-to-many relationship between `ORDER_HEADER` and `PRODUCT`.

**Normalization (3NF):** In 3NF because `order_id`, `product_id`, `sales`, `quantity`, `discount` and `profit` depend solely on `order_item_id`, with no partial or transitive dependencies.

**Keys:** Uses `order_item_id` (`NUMBER(10)`), mapped from the source Row ID, as the primary key. It also has a composite UNIQUE constraint (`uq_order_item_order_prod`) on (`order_id`, `product_id`) so the same product cannot be duplicated within the same order.

| Column | Data Type | Null? | Constraint | Description / Justification |
|---|---|---|---|---|
| `order_item_id` | NUMBER(10) | No | `pk_order_item` (PK) | Unique identifier for each line item, mapped from the cleaned source Row ID. |
| `order_id` | VARCHAR2(20) | No | NOT NULL, `uq_order_item_order_prod` (UQ), `fk_order_item_order` (FK → ORDER_HEADER) | Identifies the parent order; child line items are deleted when the parent order is deleted. |
| `product_id` | VARCHAR2(20) | No | NOT NULL, `uq_order_item_order_prod` (UQ), `fk_order_item_product` (FK → PRODUCT) | Identifies the purchased product; paired with order_id in a composite unique key. |
| `sales` | NUMBER(10,2) | No | NOT NULL, `ck_order_item_sales` | Net revenue for the line item; check constraint ensures sales are greater than or equal to zero. |
| `quantity` | NUMBER(5) | No | NOT NULL, `ck_order_item_quantity` | Number of units purchased; check constraint enforces quantity greater than zero. |
| `discount` | NUMBER(4,2) | No | NOT NULL, DEFAULT 0, `ck_order_item_discount` | Fractional discount applied; defaults to 0 and allows values from 0 to 1 inclusive. |
| `profit` | NUMBER(10,2) | No | NOT NULL | Net profit or loss generated by the line item; allows negative values for loss-making discounted items. |

---

# Part 2: Referential Actions — Delete and Update Rules (Task 4)

## 2.1 Referential Action Rules

| Rule | Oracle Support | What Happens When the Parent Changes | When and Why to Apply It |
|---|---|---|---|
| ON DELETE CASCADE | Supported | When a parent row is deleted, Oracle automatically deletes all matching child rows referencing that parent key. | Apply when child records are strictly dependent components of the parent and have no standalone meaning, such as line items belonging to a cancelled order. |
| ON DELETE SET NULL | Supported; FK column must be nullable | When a parent row is deleted, Oracle keeps the child rows intact and sets their foreign key column value to NULL. | Apply when historical child transactions must be preserved even if an optional lookup/reference record, such as a discontinued shipping tier, is removed. |
| NO ACTION / RESTRICT | Oracle uses NO ACTION behavior by default when no delete clause is specified. The RESTRICT keyword is not supported in Oracle. | Oracle blocks deletion of a parent row while child rows reference it and raises ORA-02292. | Apply to protect master entities such as customers, products and locations from accidental deletion while historical transactions still depend on them. |
| ON UPDATE CASCADE | Not supported in Oracle | Oracle does not provide an automatic ON UPDATE CASCADE clause. Updating a referenced primary key is blocked while child rows reference it, unless the related constraints and data are handled through a controlled process. | Primary keys should be designed as stable identifiers. If a key must change, use a controlled PL/SQL or transaction-based procedure that safely updates dependent records. |

## 2.2 Project Foreign-Key Decision Table

| Foreign Key Name | Child Table | Parent Table | Rule Chosen | Why This Rule |
|---|---|---|---|---|
| `fk_order_item_order` | ORDER_ITEM | ORDER_HEADER | ON DELETE CASCADE | Order line items are dependent records that cannot exist independently without their parent order header. |
| `fk_order_header_ship_mode` | ORDER_HEADER | SHIP_MODE | ON DELETE SET NULL | Historical customer orders must remain preserved even if a shipping tier is retired from the lookup table. |
| `fk_order_header_customer` | ORDER_HEADER | CUSTOMER | NO ACTION | Prevents deleting a customer account while historical orders exist for auditing and financial reporting. |
| `fk_order_header_location` | ORDER_HEADER | LOCATION | NO ACTION | Prevents removing a postal destination that is referenced by existing shipping records. |
| `fk_order_item_product` | ORDER_ITEM | PRODUCT | NO ACTION | Protects product catalog integrity so sold items cannot be deleted while referenced in past order lines. |
| `fk_product_category` | PRODUCT | CATEGORY | NO ACTION | Prevents deleting a product sub-category while catalog products are still classified under it. |

---

# Part 3: Normalization Summary

The Superstore Retail Sales Analytics database is designed to satisfy Third Normal Form (3NF).

- **First Normal Form (1NF):** Each table contains atomic values, each record is uniquely identified by a primary key, and there are no repeating groups.
- **Second Normal Form (2NF):** Non-key attributes depend on the whole primary key. The design separates order headers from order items and avoids partial dependencies.
- **Third Normal Form (3NF):** Non-key attributes depend directly on the primary key, not on other non-key attributes. Customer, location, shipping mode and product category details are stored in separate tables to reduce transitive dependencies.

This normalized design reduces duplicate data, prevents update and deletion anomalies, and improves data consistency. The use of primary keys, foreign keys, unique constraints and check constraints helps enforce data integrity.

