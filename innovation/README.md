<!--

============================================================================

Student Name : NTWAZANGABO Fabrice

Student ID   : 29264

Group        : Tue (Group B)

Project Name : Superstore Retail Sales Analytics (sstore)

File         : innovation/README.md

Purpose      : Task 2 Innovation Documentation — Streamlit Live Oracle App

============================================================================

\-->



\# Innovation — Live Oracle Analytics \& PL/SQL Dashboard (`sstore`)



\## Overview

This interactive \*\*Python Streamlit\*\* application connects directly to the live Oracle Pluggable Database (`tue\_29264\_fabrice\_sstore\_db`) using the official `oracledb` driver. It provides three live capabilities:

1\. \*\*Executive Sales \& Profit Analytics:\*\* Real-time KPIs (`Total Orders`, `Total Sales`, `Total Profit`, `Net Profit Margin %`), regional filters, category bar charts, and window-function product rankings (`RANK() OVER`).

2\. \*\*Live PL/SQL Execution \& Trigger Enforcement:\*\* Invokes `pkg\_sstore\_orders.fn\_get\_customer\_tier` directly from the UI and demonstrates that database triggers (`trg\_customer\_restrict\_dml`) still enforce weekday/holiday restrictions even when data enters from an external application.

3\. \*\*Security \& Audit Log Monitor:\*\* Displays live records from `AUDIT\_LOG` (`ALLOWED` and `DENIED` attempts persisted via `PRAGMA AUTONOMOUS\_TRANSACTION`).



\## Tool \& Version

\* \*\*Python:\*\* 3.11+

\* \*\*Streamlit:\*\* 1.38+

\* \*\*Oracle Driver:\*\* `python-oracledb` (Thin mode — no Oracle Instant Client required)

\* \*\*Database:\*\* Oracle Database 23ai Free (`tue\_29264\_fabrice\_sstore\_db`)



\## How to Install \& Run

1\. Open a terminal inside the `innovation/` folder:

&#x20;  ```bash

&#x20;  pip install -r requirements.txt

&#x20;  ```

2\. Launch the Streamlit web app:

&#x20;  ```bash

&#x20;  streamlit run app.py

&#x20;  ```

3\. In the browser sidebar (`http://localhost:8501`), enter:

&#x20;  \* \*\*Host:\*\* `localhost`

&#x20;  \* \*\*Port:\*\* `1521`

&#x20;  \* \*\*Service Name:\*\* `tue\_29264\_fabrice\_sstore\_db`

&#x20;  \* \*\*Username:\*\* `fabrice\_admin`

&#x20;  \* \*\*Password:\*\* `<your\_password>` \*(never hardcoded or committed to GitHub)\*



\## Screenshots

See `innovation/screenshots/` for live captures of the dashboard, PL/SQL trigger enforcement, and audit log monitor.



