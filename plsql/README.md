<!--

============================================================================

Student Name : NTWAZANGABO Fabrice

Student ID   : 29264

Group        : Tue (Group B)

Project Name : Superstore Retail Sales Analytics (sstore)

File         : plsql/README.md

Purpose      : Phase V Design Questions \& PL/SQL Architecture Documentation

============================================================================

\-->



\# Phase V — PL/SQL Development Design Documentation (`sstore`)



This document answers the eight architectural design questions for the \*\*Superstore Retail Sales Analytics (`sstore`)\*\* database (`tue\_29264\_fabrice\_sstore\_db`) prior to implementing the PL/SQL subprograms, packages, cursors, and analytical queries.



\---



\## 1. Business Problems Solved \& Why Logic Lives in the Database



\### Business Problems Solved by Subprograms

\* \*\*Functions (`plsql/functions/`):\*\*

&#x20; 1. `fn\_calc\_net\_profit\_margin`: Computes net profit margin percentage (`profit / sales \* 100`) for an order or product while safely handling zero-revenue records.

&#x20; 2. `fn\_is\_valid\_discount`: Enforces segment-specific discount ceilings (e.g., capping `Consumer` discounts at `0.50` while permitting up to `0.80` for `Corporate` accounts) before line items are committed.

&#x20; 3. `fn\_get\_customer\_tier`: Aggregates a customer's lifetime `sales` across `ORDER\_HEADER` and `ORDER\_ITEM` to classify them into `'Gold'`, `'Silver'`, or `'Bronze'` loyalty tiers.

&#x20; 4. `fn\_get\_order\_total`: Calculates total order revenue across all line items for a given `order\_id`.

\* \*\*Procedures (`plsql/procedures/`):\*\*

&#x20; 1. `prc\_create\_order`: Validates customer, postal location, ship mode, and chronological dates before inserting a new `ORDER\_HEADER` record.

&#x20; 2. `prc\_add\_order\_item`: Validates line-item quantities and segment discount limits, inserts into `ORDER\_ITEM`, and updates a running order total via an `IN OUT` parameter.

&#x20; 3. `prc\_update\_ship\_mode`: Updates an order's `ship\_mode\_id` and automatically recalculates `ship\_date` based on the selected shipping tier's transit window.

&#x20; 4. `prc\_apply\_bulk\_promo`: Uses an explicit cursor with `BULK COLLECT` and `FORALL` to apply promotional discounts across all items in a target sub-category, recalculating `profit` atomically.

\* \*\*Package (`pkg\_sstore\_orders`):\*\*

&#x20; \* Groups order creation, line-item insertion, shipping updates, and order totals into one cohesive API, while keeping internal shipping-day calculation logic (`fn\_calc\_shipping\_days`) private in the package body.



\### Why Logic Lives in the Database Rather Than the Application

1\. \*\*Data Integrity \& Single Source of Truth:\*\* Whether data enters through a web app, SQL\*Loader batch job, or analyst script, rules like discount caps and `ship\_date >= order\_date` are enforced uniformly at the table boundary.

2\. \*\*Reduced Network Round-Trips:\*\* Multi-step operations (such as `prc\_apply\_bulk\_promo` updating hundreds of `ORDER\_ITEM` rows) execute inside Oracle's SQL/PL/SQL engine without transferring rows back and forth over the network.

3\. \*\*Security \& Encapsulation:\*\* External users and applications can be granted `EXECUTE` on `pkg\_sstore\_orders` without needing direct `INSERT`/`UPDATE`/`DELETE` privileges on `ORDER\_HEADER` or `ORDER\_ITEM`.



\---



\## 2. Surviving Future Column Data Type or Size Changes



To prevent compilation errors or `VALUE\_ERROR` exceptions if column definitions change later (for example, expanding `customer.customer\_id` from `VARCHAR2(15)` to `VARCHAR2(30)` or changing `order\_item.sales` from `NUMBER(10,2)` to `NUMBER(12,2)`):

1\. \*\*Anchored Scalar Types (`%TYPE`):\*\* Every parameter, local variable, and function return type references its underlying table column using `table\_name.column\_name%TYPE` (e.g., `p\_order\_id IN order\_header.order\_id%TYPE`, `v\_sales order\_item.sales%TYPE`).

2\. \*\*Anchored Record Types (`%ROWTYPE`):\*\* Multi-column fetches and cursor records use `table\_name%ROWTYPE` or `cursor\_name%ROWTYPE` rather than hardcoded scalar lists.

3\. \*\*Automatic Recompilation:\*\* When a base table column is altered, Oracle automatically invalidates dependent PL/SQL objects and recompiles them with the updated sizes on next execution without manual code edits.



\---



\## 3. Avoiding Hardcoded Business Values



Business rules in retail change frequently—such as loyalty tier thresholds, maximum allowed discounts per customer segment, and shipping transit days per `ship\_mode\_name`.

\* \*\*What Might Change:\*\*

&#x20; \* Loyalty spend cutoffs (`Gold` >= `$5,000`, `Silver` >= `$1,500`).

&#x20; \* Maximum discount rates (`Consumer` <= `0.50`, `Corporate` <= `0.80`).

&#x20; \* Transit days (`Same Day` = `0`, `First Class` = `2`, `Second Class` = `4`, `Standard Class` = `6`).

\* \*\*How Hardcoding Is Avoided:\*\*

&#x20; 1. \*\*Package Specification Constants:\*\* Shared business thresholds are declared once as named `CONSTANT` identifiers in `pkg\_sstore\_orders` (e.g., `c\_gold\_threshold CONSTANT NUMBER := 5000;`), so updating a policy requires editing only one line in the package spec.

&#x20; 2. \*\*Lookup Tables:\*\* Dynamic entities such as `SHIP\_MODE` and `CATEGORY` are queried dynamically by ID or name rather than hardcoded in `IF/ELSIF` branches.

&#x20; 3. \*\*Parameterized Subprograms:\*\* Promotional discount percentages and target sub-categories are passed as runtime `IN` parameters rather than embedded literals.



\---



\## 4. Oracle Errors \& User-Friendly Exception Translation



Every subprogram implements an `EXCEPTION` block that catches both predefined Oracle exceptions and custom business-rule violations, converting technical codes into clear messages via `RAISE\_APPLICATION\_ERROR(-20001 .. -20099, ...)`:



| Scenario / Failure Condition | Oracle Error / Exception | Custom Code \& User-Friendly Message |

| :--- | :--- | :--- |

| Customer, Product, Order, or Ship Mode ID does not exist | `NO\_DATA\_FOUND` (`ORA-01403`) | `-20001`: `"Record not found: verify that the Customer, Product, or Order ID exists."` |

| Duplicate product added to the same order (`uq\_order\_item\_order\_prod`) | `DUP\_VAL\_ON\_INDEX` (`ORA-00001`) | `-20002`: `"This product is already listed on the specified order."` |

| Foreign key violation (`fk\_order\_header\_customer`, etc.) | `ORA-02291` (mapped via `PRAGMA EXCEPTION\_INIT`) | `-20003`: `"Invalid reference: parent Customer, Location, or Product does not exist."` |

| Check constraint violation (e.g., `ship\_date < order\_date`, `quantity <= 0`) | `ORA-02290` (mapped via `PRAGMA EXCEPTION\_INIT`) | `-20004`: `"Business rule violated: verify dates, positive quantity, and discount range (0 to 1)."` |

| Discount exceeds customer segment policy | User-defined `e\_invalid\_discount` | `-20005`: `"Discount exceeds the maximum allowed limit for this customer segment."` |

| Unexpected runtime failure | `WHEN OTHERS` | Logs `SQLCODE` and `SQLERRM` and raises `-20099`: `"Unexpected database error occurred while processing the request."` |



\---



\## 5. Transaction Control (`COMMIT`, `ROLLBACK`, `SAVEPOINT`) Placement



\* \*\*Where `COMMIT` Happens:\*\* `COMMIT` statements are placed in the \*\*calling program / test harness\*\*, \*\*not\*\* inside individual reusable procedures (`prc\_create\_order`, `prc\_add\_order\_item`, `prc\_update\_ship\_mode`).

\* \*\*Why:\*\*

&#x20; 1. \*\*Atomic Multi-Step Workflows:\*\* Creating a customer order requires inserting one `ORDER\_HEADER` row followed by multiple `ORDER\_ITEM` rows. If `prc\_create\_order` committed immediately, a failure during `prc\_add\_order\_item` would leave behind an empty orphan order header.

&#x20; 2. \*\*Caller-Controlled Rollback:\*\* Keeping `COMMIT` in the caller allows the application to treat an entire order checkout as one atomic unit of work (`COMMIT` only after all line items succeed, or `ROLLBACK` on any failure).

&#x20; 3. \*\*Partial Rollback with `SAVEPOINT`:\*\* In batch operations (`prc\_apply\_bulk\_promo`), a `SAVEPOINT sp\_before\_bulk\_promo` is established before modifying rows so that if any row violates profit or discount bounds mid-batch, the procedure rolls back cleanly to the savepoint without corrupting prior work.



\---



\## 6. Window Function Insights \& Business Decisions



Four analytical queries in `plsql/analytics/` answer strategic retail questions:

1\. \*\*Product Profit Ranking by Category (`RANK()` / `DENSE\_RANK()`):\*\*

&#x20;  \* \*Insight:\* Identifies top-performing and loss-making products within `Furniture`, `Office Supplies`, and `Technology` without collapsing line-item detail.

&#x20;  \* \*Decision:\* Category managers can discontinue or reprice bottom-ranked loss leaders (e.g., heavily discounted tables in `Furniture`) and prioritize inventory for top-ranked items.

2\. \*\*Month-over-Month Regional Sales Growth (`LAG()`):\*\*

&#x20;  \* \*Insight:\* Compares each month's total sales against the immediately preceding month within each region (`West`, `East`, `Central`, `South`).

&#x20;  \* \*Decision:\* Regional directors can detect seasonal dips early and launch targeted regional promotions in underperforming months.

3\. \*\*Cumulative Running Revenue per Region (`SUM() OVER (PARTITION BY region ORDER BY order\_date)`):\*\*

&#x20;  \* \*Insight:\* Tracks how quickly each region accumulates revenue toward annual targets over time.

&#x20;  \* \*Decision:\* Finance teams can reallocate quarterly marketing budgets toward regions lagging behind their cumulative pace.

4\. \*\*Customer Moving 3-Order Spend Average (`AVG() OVER (PARTITION BY customer\_id ORDER BY order\_date ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)`):\*\*

&#x20;  \* \*Insight:\* Smooths out one-off large purchases to show whether an individual customer's spending trend is rising or declining.

&#x20;  \* \*Decision:\* Account managers can proactively offer retention incentives to high-value `Corporate` clients whose 3-order moving average starts trending downward.



\---



\## 7. Proving Zero Compilation Errors



After running every DDL/PL/SQL script in `tue\_29264\_fabrice\_sstore\_db`, compilation status is verified in two ways:

1\. \*\*SQL\\\*Plus / SQL Developer Diagnostic Command:\*\* Running `SHOW ERRORS;` immediately after every `CREATE OR REPLACE` block to confirm `"No errors."`

2\. Data Dictionary Verification Query: Querying USER\_OBJECTS and USER\_ERRORS to prove that every procedure, function, and package spec/body has STATUS = 'VALID' and zero error rows:

&#x20;  ```sql

SELECT object\_name, object\_type, status

FROM user\_objects

WHERE object\_type IN ('PROCEDURE', 'FUNCTION', 'PACKAGE', 'PACKAGE BODY')

ORDER BY object\_type, object\_name;SELECT name, type, line, position, text

FROM user\_errors

ORDER BY name, sequence;

&#x20;  ```



8\. Naming Conventions \& Why They Matter



Every PL/SQL identifier in sstore follows a strict prefix convention:



Object / Identifier Type	Prefix	Example

Standalone Procedure	prc\_	prc\_create\_order, prc\_add\_order\_item

Standalone / Package Function	fn\_	fn\_calc\_net\_profit\_margin, fn\_get\_customer\_tier

Package	pkg\_	pkg\_sstore\_orders

Explicit Cursor	cur\_	cur\_subcat\_items

User-Defined Exception	e\_	e\_invalid\_discount, e\_order\_not\_found

Subprogram Parameter (IN, OUT, IN OUT)	p\_	p\_order\_id, p\_running\_total

Local Variable	v\_	v\_discount\_limit, v\_ship\_days

Constant	c\_	c\_gold\_threshold, c\_max\_consumer\_disc

Collection / Record Type	t\_ / r\_	t\_item\_tab, r\_item\_rec





Why Naming Conventions Matter



• Prevents Column-Name Collisions: Prefixing parameters (p\_) and local variables (v\_) prevents Oracle SQL statements from confusing a PL/SQL variable with a table column (e.g., WHERE order\_id = p\_order\_id instead of WHERE order\_id = order\_id, which would evaluate to true for every row).

• Immediate Readability \& Maintenance: Any developer or grader inspecting a script can immediately distinguish constants, cursors, parameters, and exceptions without scrolling back to the DECLARE section.





