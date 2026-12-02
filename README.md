# INSY 8311 Capstone Project – Superstore Retail Sales Analytics

## Student Information
- **Student:** Fabrice
- **Student ID:** 29264
- **Group:** Tuesday – Group B (tue_grpB)
- **Course:** INSY 8311 – Database Development with PL/SQL
- **Pluggable Database (PDB):** `tue_29264_fabrice_sstore_db`
- **Admin User:** `fabrice_admin`
- **Tablespaces:** `sstore_data` (Data), `sstore_idx` (Indexes)

## Project Overview

This project implements a normalized Third Normal Form (3NF) relational database and analytical pipeline in Oracle Database using the Superstore Retail Sales dataset (`superstore.csv`).

It tracks customers, geographic regions, shipping tiers, product categories, catalog items, purchase orders, and individual order line items to analyze revenue, profit margins, discount impact, and regional performance.

## Repository Structure

- `data/` – Raw dataset and dataset quality card (Phase II).
- `database/setup/` – Oracle PDB, user, tablespaces, archive log, and verification scripts (Phase III).
- `database/ddl/` – Table creation, constraints, indexes, and views (Phase IV).
- `database/dml/` – Staging, cleaning, loading, and validation scripts (Phase IV).
- `docs/design/` – ERD, normalization walkthrough, and data dictionary (Phase II and IV).
- `screenshots/` – Oracle SQL Developer connection, DBA panel, and verification outputs.
- `README.md` – Project documentation.

## Phase IV Summary – Physical Implementation and Data Load

### 1. Schema Architecture (3NF – 7 Tables)

**Parent Tables:** CUSTOMER, LOCATION, SHIP_MODE, CATEGORY.

**Child and Bridge Tables:** PRODUCT, ORDER_HEADER, ORDER_ITEM.

**Referential Integrity Rules:**
- ON DELETE CASCADE on `fk_order_item_order` (ORDER_ITEM → ORDER_HEADER).
- ON DELETE SET NULL on `fk_order_header_ship_mode` (ORDER_HEADER → SHIP_MODE).
- NO ACTION on master parent references (CUSTOMER, LOCATION, PRODUCT, CATEGORY).

**Performance and Analytics:**
- 8 custom indexes in `sstore_idx` (6 FK indexes, 1 composite date/customer index, and 1 function-based uppercase name index).
- 3 analytical views: `vw_order_line_details`, `vw_category_region_kpi`, and `vw_customer_summary`.

### 2. Loaded Record Counts

| Table | Role | Loaded Rows |
|---|---|---:|
| CUSTOMER | Parent entity | 793 |
| LOCATION | Parent entity | 631 |
| SHIP_MODE | Lookup entity | 4 |
| CATEGORY | Lookup entity | 17 |
| PRODUCT | Child of CATEGORY | 1,862 |
| ORDER_HEADER | Child of CUSTOMER, LOCATION, SHIP_MODE | 5,009 |
| ORDER_ITEM | Bridge / Line Items | 9,986 |

### 3. Validation Status

According to `08_validate.sql`:
- Orphan foreign keys: 0 across all 6 relationships.
- Business rule and date violations: 0.
- Shipping date is greater than or equal to order date.
- Sales are greater than or equal to zero.
- Quantity is greater than zero.
- Discount is between 0 and 1.
- All 5 negative/positive constraint and cascade test cases passed.

## Project Phases

- **Phase II:** Logical database design, normalization, and ERD.
- **Phase III:** PDB creation and setup.
- **Phase IV:** Physical implementation, data loading, and validation.

