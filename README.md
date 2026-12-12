<!--
============================================================================
Student Name : NTWAZANGABO Fabrice
Student ID   : 29264
Group        : Tue (Group B)
Project Name : Superstore Retail Sales Analytics (sstore)
File         : README.md
Purpose      : Master Capstone Repository Documentation (Phases 0 - VII)
============================================================================
-->

# Superstore Retail Sales Analytics (`sstore`)

An end-to-end Oracle Database & PL/SQL capstone solution that transforms raw retail order records into a normalized Third Normal Form (3NF) analytical database, complete with reusable PL/SQL packages, window-function analytics, autonomous trigger-based auditing, SQL injection defense, and a live Python Streamlit dashboard.

---

## 1. Project Identity

| Field | Details |
| :--- | :--- |
| **Project Title** | Superstore Retail Sales Analytics (`sstore`) |
| **Student Name** | NTWAZANGABO Fabrice |
| **Student ID** | 29264 |
| **Group** | Tue (Group B) |
| **Course** | INSY 8311 — Database Development with PL/SQL |
| **Instructor** | Eric Maniraguha |
| **Academic Year** | 2026–2027 (Semester I) |
| **Oracle PDB Name** | `tue_29264_fabrice_sstore_db` |
| **Schema Owner** | `fabrice_admin` |

> **Project Evolution Note (Phase 0 -> Phase II+):** During Phase 0/I exploration (*Digital Skill Connection*, archived in `docs/proposal/` and `docs/business_process/`), the initial design focused on a local service marketplace. Starting in Phase II, the project transitioned to **Superstore Retail Sales Analytics (`sstore`)** to leverage a richer 9,994-row retail dataset for 3NF normalization, multi-dimensional window analytics, and strict DML trigger auditing, while preserving the **Interactive Analytics Dashboard** innovation planned in Phase 0.

---

## 2. Problem Statement & Objectives

### Problem Statement
Retail managers handling thousands of multi-line orders across multiple regions, customer segments, and shipping tiers face three operational bottlenecks when relying on flat spreadsheets:
1. **Data Anomalies & Redundancy:** Repeated customer, product, and geographic attributes cause update anomalies and inconsistent profit calculations.
2. **Uncontrolled Discounting & Unaudited Edits:** Staff can apply excessive discounts that erode profit margins or modify sensitive records on restricted business days without an audit trail.
3. **Delayed Decision-Making:** Executives lack real-time visibility into regional cumulative revenue, month-over-month growth, and customer loyalty tiers.

### Main Objective
To design, implement, secure, and visualize a normalized Oracle 23ai retail database (`tue_29264_fabrice_sstore_db`) powered by modular PL/SQL business logic, automated trigger auditing, and an interactive analytics dashboard.

### Specific Objectives
1. Normalize raw retail transactions from Unnormalized Form (UNF) into **Third Normal Form (3NF)** across seven relational tables (`CUSTOMER`, `LOCATION`, `SHIP_MODE`, `CATEGORY`, `PRODUCT`, `ORDER_HEADER`, `ORDER_ITEM`).
2. Implement reusable **PL/SQL functions, procedures, cursors (`BULK COLLECT`/`FORALL`), and a cohesive package (`pkg_sstore_orders`)** to enforce segment-based discount ceilings and shipping rules.
3. Develop **window-function analytical queries** (`RANK`, `LAG`, running `SUM`, moving `AVG`) to uncover profit leaders and regional sales trends.
4. Enforce security via **simple and compound triggers**, **autonomous transaction audit logging (`AUDIT_LOG`)**, **least-privilege database roles**, and **bind-variable SQL injection defense**.
5. Build a live **Python Streamlit dashboard (`innovation/app.py`)** connected directly to the Oracle PDB for interactive KPI exploration and real-time trigger testing.

---

## 3. Data Source

* **Dataset Name:** Sample Superstore Retail Sales Dataset
* **Source Link:** [Kaggle — Superstore Dataset](https://kaggle.com)
* **License:** CC0 1.0 Universal (Public Domain Dedication)
* **Size:** 9,994 raw transaction rows across 21 attributes (~2.2 MB CSV), cleaned and loaded into 7 normalized tables (`9,986` verified `ORDER_ITEM` rows).
* **Dataset Card:** See [`data/dataset_card.md`](data/dataset_card.md) for full column profiling, missing-value checks, and data quality rules.

---

## 4. Business Process (Phase I)

* **Modeling Tool:** diagrams.net (`draw.io`)
* **Published Swimlane Diagram:** [`docs/business_process/business_process_diagram.pdf`](docs/business_process/business_process_diagram.pdf) ([Interactive draw.io Link](https://diagrams.net))
* **Swimlanes & Process Flow:** Models five actors—**Customer**, **Skilled Worker**, **Administrator**, **Digital Skill Connection Platform**, and **Payment Service**—from worker verification and service request through payment commission deduction and rating/complaint handling. These core `CREATE`, `UPDATE`, `RETRIEVE`, and `AUDIT` operations were carried forward into the 7-table **Superstore (`sstore`)** 3NF database design.


## 5. Database Design (Phase II)

The schema eliminates partial and transitive dependencies to achieve **Third Normal Form (3NF)**:
* **Lookup & Dimension Tables:** `CUSTOMER` (`customer_id`), `LOCATION` (`postal_code`), `SHIP_MODE` (`ship_mode_id`), `CATEGORY` (`sub_category_id`), `PRODUCT` (`product_id`).
* **Transaction Tables:** `ORDER_HEADER` (`order_id`) and `ORDER_ITEM` (`order_item_id`, with composite uniqueness on `(order_id, product_id)`).
* **Audit & Governance Tables:** `HOLIDAYS` (`holiday_id`) and `AUDIT_LOG` (`audit_id`).

### Entity-Relationship Diagram (ERD)
![Superstore 3NF ERD](docs/design/erd.png)

* **Data Dictionary & 3NF Proof:** [`docs/design/data_dictionary.md`](docs/design/data_dictionary.md) & [`docs/design/normalization.md`](docs/design/normalization.md)

---

## 6. How to Run (Step-by-Step Execution Order)

Execute all scripts in **Oracle SQL Developer** (or SQL*Plus) in the exact sequence below:

### Step 1 — PDB, Tablespaces & Admin Setup (Phase III)
Connect as `SYS AS SYSDBA` on `CDB$ROOT` and run:
1. `database/setup/01_create_pdb.sql` — Creates `tue_29264_fabrice_sstore_db` and opens it.
2. `database/setup/02_create_tablespaces.sql` — Creates `sstore_data` and `sstore_idx`.
3. `database/setup/03_create_user.sql` — Creates `fabrice_admin` with required quotas and privileges.
4. `database/setup/04_grants.sql` & `database/setup/05_verify.sql` — Verifies PDB and tablespace status.

### Step 2 — Schema DDL, Constraints, Indexes & Views (Phase IV)
Connect as `fabrice_admin` on `tue_29264_fabrice_sstore_db` and run:
1. `database/ddl/01_create_tables.sql` — Creates parent then child tables in `sstore_data`.
2. `database/ddl/02_constraints.sql` — Applies named `PK`, `FK`, `UQ`, and `CK` rules.
3. `database/ddl/03_indexes.sql` — Indexes all foreign keys and frequent query columns in `sstore_idx`.
4. `database/ddl/04_views.sql` — Creates reporting and read-only summary views.

### Step 3 — Data Loading & Validation (Phase IV)
1. `database/dml/05_staging_load.sql` -> `06_clean.sql` -> `07_load_tables.sql`
2. `database/tests/08_constraint_tests.sql` -> `09_cascade_tests.sql` -> `10_validation.sql`
3. `queries/11_analytical_queries.sql`

### Step 4 — PL/SQL Subprograms, Package & Window Analytics (Phase V)
1. **Functions:** `plsql/functions/01_fn_calc_net_profit_margin.sql` through `04_fn_get_order_total.sql`
2. **Procedures:** `plsql/procedures/01_prc_create_order.sql` through `04_prc_apply_bulk_promo.sql`
3. **Package:** `plsql/packages/01_pkg_sstore_orders.sql`
4. **Window Analytics:** `plsql/analytics/01_window_functions.sql`
5. **Phase V Test Suite:** `tests/01_test_suite.sql`

### Step 5 — Triggers, Auditing, Security & SQL Trace (Phase VI)
1. `plsql/triggers/01_setup_audit_holidays.sql` — Creates `HOLIDAYS`, `AUDIT_LOG`, and autonomous `prc_log_audit`.
2. `plsql/triggers/02_fn_check_restriction.sql` — Creates weekday & upcoming-month holiday validation function.
3. `plsql/triggers/03_triggers.sql` — Creates simple triggers (`CUSTOMER`, `PRODUCT`) and compound trigger (`ORDER_ITEM`).
4. `plsql/triggers/04_security_and_sqli.sql` — Creates `rol_sstore_readonly`, `sstore_analyst`, and bind-variable procedure `prc_safe_customer_search`.
5. `queries/12_audit_queries.sql` & `tests/02_phase6_tests_and_trace.sql`

---

## 7. PL/SQL, Triggers & Security Summary

* **Functions (`plsql/functions/`):** `fn_calc_net_profit_margin` (profit %), `fn_is_valid_discount` (enforces segment ceilings: `Consumer <= 0.50`, `Home Office <= 0.60`, `Corporate <= 0.80`), `fn_get_customer_tier` (`Gold` >= $5,000, `Silver` >= $1,500, `Bronze` < $1,500), and `fn_get_order_total`.
* **Procedures (`plsql/procedures/`):** `prc_create_order` (`IN`/`OUT`), `prc_add_order_item` (`IN`/`IN OUT` running total), `prc_update_ship_mode` (`IN`/`IN OUT`/`OUT`), and `prc_apply_bulk_promo` (explicit cursor + `BULK COLLECT` + `FORALL` + `SAVEPOINT`).
* **Package (`pkg_sstore_orders`):** Encapsulates order workflows with shared business constants and a private helper function (`fn_calc_transit_days`).
* **Triggers & Autonomous Auditing (`plsql/triggers/`):**
  * Simple triggers (`trg_customer_restrict_dml`, `trg_product_restrict_dml`) and a **compound trigger** (`trg_order_item_compound`, preventing `ORA-04091` mutating-table errors while capping orders at 25 line items) block `INSERT`/`UPDATE`/`DELETE` on weekdays (`MON`–`FRI`) and upcoming-month public holidays.
  * `prc_log_audit` uses `PRAGMA AUTONOMOUS_TRANSACTION` so every `DENIED` attempt persists in `AUDIT_LOG` even after `RAISE_APPLICATION_ERROR` rolls back the main DML statement.
* **Access Control & SQL Injection Defense:**
  * Restricted role `rol_sstore_readonly` (`sstore_analyst`) grants `SELECT` only—unauthorized `INSERT` attempts fail with `ORA-41900` / `ORA-01031`.
  * `prc_safe_customer_search` uses bind variables (`USING p_segment_input`) so payloads like `' OR '1'='1` return `0` rows.

---

## 8. Innovation (`innovation/`)
## 8. Innovation (`innovation/`)

* **What It Does:** An interactive **Python Streamlit** web application connected live to `tue_29264_fabrice_sstore_db` that provides real-time executive KPIs (`Total Orders`, `Total Sales`, `Total Profit`, `Net Profit Margin %`), regional filters, category sales/profit charts, window-ranked top products, live PL/SQL function calls (`pkg_sstore_orders.fn_get_customer_tier`), live weekday/holiday trigger enforcement, and real-time `AUDIT_LOG` monitoring.
* **Why This Option Was Chosen:** Matches the **Interactive Analytics Dashboard** innovation proposed in Phase 0, bridging the Oracle 23ai database backend with an intuitive decision-support interface for non-technical retail managers.
* **Tool & Version:** Python 3.12 (`streamlit`, `python-oracledb` Thin mode, `pandas`, `plotly`).
* **Folder & Setup Guide:** See [`innovation/README.md`](innovation/README.md), [`innovation/app.py`](innovation/app.py), and live captures in [`innovation/screenshots/`](innovation/screenshots/).

