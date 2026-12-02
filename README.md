#### Superstore Retail Sales Analytics (sstore) — INSY 8311 Capstone

* **Student Name:** Fabrice
* **Student ID:** 29264
* **Group:** Tuesday — Group B (tue_grpB)
* **Course:** INSY 8311 — Database Development with PL/SQL
* **Pluggable Database (PDB):** tue_29264_fabrice_sstore_db
* **Admin User:** fabrice_admin
* **Tablespaces:** sstore_data (Data), sstore_idx (Indexes)

#### Project Overview

This project implements a normalized 3NF relational database and analytical pipeline in Oracle Database for the **Superstore Retail Sales** dataset (superstore.csv). It tracks customers, geographic regions, shipping tiers, product categories, catalog items, purchase orders, and individual order line items to analyze revenue, profit margins, discount impact, and regional performance. 

#### Repository Structure

Show Code

Hide Code

Download diagram SVG

ASCII

├── data/
│   └── superstore.csv                  # Raw dataset (10,800 staging rows)
├── database/
│   ├── setup/                          # Phase III: PDB, tablespaces, user & archive log setup
│   │   ├── 01_create_pdb.sql
│   │   ├── 02_create_user.sql
│   │   ├── 03_tablespaces.sql
│   │   ├── 04_archive_log.sql
│   │   └── 05_verify.sql
│   ├── ddl/                            # Phase IV (Part B): 3NF tables, constraints, indexes & views
│   │   ├── 01_create_tables.sql
│   │   ├── 02_constraints.sql
│   │   ├── 03_indexes.sql
│   │   └── 04_views.sql
│   └── dml/                            # Phase IV (Part C): Staging, cleaning, loading & validation
│       ├── 05_staging.sql
│       ├── 06_clean.sql
│       ├── 07_load.sql
│       └── 08_validate.sql
├── docs/
│   └── design/                         # Phase II & IV (Part A): ERD, normalization & data dictionary
│       ├── erd.png
│       ├── erd.dbml
│       ├── data_dictionary.md
│       └── normalization.md
├── screenshots/                        # Verification screenshots for Phases III & IV
└── README.md

Use code with caution.

Copy code text to clipboard.

#### Phase IV Summary — Physical Implementation & Data Load

#### 1. Schema Architecture (3NF — 7 Tables)

* **Parent Tables:** CUSTOMER, LOCATION, SHIP_MODE, CATEGORY
* **Child & Bridge Tables:** PRODUCT, ORDER_HEADER, ORDER_ITEM
* **Referential Integrity Rules:** 

  * ON DELETE CASCADE on fk_order_item_order (ORDER_ITEM -> ORDER_HEADER)
  * ON DELETE SET NULL on fk_order_header_ship_mode (ORDER_HEADER -> SHIP_MODE)
  * NO ACTION on master parent references (CUSTOMER, LOCATION, PRODUCT, CATEGORY)
* **Performance & Analytics:** 8 custom indexes in sstore_idx (6 FK indexes, 1 composite date/customer index, 1 function-based uppercase name index) and 3 analytical views (vw_order_line_details, vw_category_region_kpi, vw_customer_summary).

#### 2. Loaded Record Counts (07_load.sql & 08_validate.sql)

Table NameRoleLoaded Rows
**CUSTOMER**
Parent entity793
**LOCATION**
Parent entity631
**SHIP_MODE**
Lookup entity4
**CATEGORY**
Lookup entity17
**PRODUCT**
Child of CATEGORY1,862
**ORDER_HEADER**
Child of CUSTOMER, LOCATION, SHIP_MODE5,009
**ORDER_ITEM**
Bridge / Line Items (ORDER_HEADER & PRODUCT)9,986

#### 3. Validation Status (08_validate.sql)

* **Orphan Foreign Keys:** 0 across all 6 relationships.
* **Business Rule & Date Violations:** 0 (ship_date >= order_date, sales >= 0, quantity > 0, 0 <= discount <= 1).
* **Constraint & Cascade Tests:** All 5 negative/positive test cases passed (04_views.sql).