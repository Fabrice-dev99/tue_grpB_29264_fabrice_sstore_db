\# Dataset Card — Sample Superstore Retail Sales



\## 1. Dataset Metadata (Task 1)

\- \*\*File Path:\*\* `data/raw/Sample\_Superstore.csv`

\- \*\*Source Link:\*\* https://github.com

\- \*\*Licence:\*\* Public Domain / CC0 (Tableau Public Sample Dataset for Educational \& Analytical Use)

\- \*\*Format:\*\* Comma-Separated Values (`.csv`, UTF-8 encoded)

\- \*\*Size:\*\* \~2.2 MB (9,994 records × 21 columns)

\- \*\*Date Collected:\*\* 2026-11-27

\- \*\*Unit of Observation (What one record represents):\*\* Each row represents a single product line item within a customer retail order (one product purchased in a specific order transaction).

\- \*\*Privacy \& Anonymization Note:\*\* The dataset contains no phone numbers, email addresses, or government ID numbers. Customer names in the Tableau sample dataset are fictionalized/synthetic personas; no real-world personal identifiable information (PII) is exposed.



\## 2. Raw Schema Overview (21 Columns)

`Row ID`, `Order ID`, `Order Date`, `Ship Date`, `Ship Mode`, `Customer ID`, `Customer Name`, `Segment`, `Country`, `City`, `State`, `Postal Code`, `Region`, `Product ID`, `Category`, `Sub-Category`, `Product Name`, `Sales`, `Quantity`, `Discount`, `Profit`



\## 3. Data Quality Audit (Task 2 — Uncleaned Baseline)

\*Note: Per Phase II guidelines, no values have been modified in `data/raw/Sample\_Superstore.csv`. All issues below will be resolved during Phase IV ETL.\*



1\. \*\*Missing / Null Values:\*\*

&#x20;  - `Postal Code`: \*\*11 missing values\*\* (all occurring for Burlington, Vermont records).

&#x20;  - All other 20 columns: \*\*0 missing values\*\*.

2\. \*\*Duplicate / Non-Unique Key Anomalies:\*\*

&#x20;  - \*\*0 exact full-row duplicates\*\* (due to unique `Row ID` 1–9,994).

&#x20;  - \*\*8 duplicate `(Order ID, Product ID)` composite pairs\*\* where the same product appears twice on the same order with different quantities/discounts (resolved by using `Row ID` as `order\_item\_id` PK in `ORDER\_ITEM`).

&#x20;  - \*\*32 `Product ID` values mapped to more than one `Product Name`\*\* (1,862 unique `Product ID`s vs. 1,850 unique `Product Name`s — slight naming variations for the same product code).

3\. \*\*Data Type \& Formatting Issues (Stored as Text in CSV):\*\*

&#x20;  - `Order Date` and `Ship Date`: \*\*9,994 rows stored as text strings\*\* (`MM/DD/YYYY`) rather than SQL `DATE`.

&#x20;  - `Postal Code`: \*\*9,983 non-null rows stored as numeric/float\*\* (e.g., `42420.0`), which strips leading zeros for East Coast ZIP codes (e.g., `05401` stored as `5401`). Must be converted to padded 5-character `VARCHAR2` in Phase IV.

&#x20;  - `Sales`, `Discount`, `Profit`, `Quantity`: \*\*9,994 rows parsed as raw text\*\* in CSV import; require explicit conversion to `NUMBER` in Oracle.

4\. \*\*Domain / Business Rule Anomalies:\*\*

&#x20;  - \*\*1,871 rows have negative `Profit`\*\* (losses up to `-$6,599.98`, valid business losses caused by high discounts, not errors, but must be allowed in `NUMBER` without positive-only constraints).

&#x20;  - \*\*0 rows\*\* have `Ship Date < Order Date` (all ship dates are on or after order dates).



