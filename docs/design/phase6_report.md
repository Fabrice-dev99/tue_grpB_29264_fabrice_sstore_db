<!--

============================================================================

Student Name : NTWAZANGABO Fabrice

Student ID   : 29264

Group        : Tue (Group B)

Project Name : Superstore Retail Sales Analytics (sstore)

File         : docs/phase6\_report.md (Export to docs/phase6\_report.pdf)

Purpose      : Phase VI Report — Triggers, Auditing, TKPROF Tracing \& Security

============================================================================

\-->



\# Phase VI Report — Advanced Programming, Auditing \& Security (`sstore`)



\* \*\*Student Name:\*\* NTWAZANGABO Fabrice  

\* \*\*Student ID:\*\* 29264  

\* \*\*Group:\*\* Tue (Group B)  

\* \*\*Project Name:\*\* Superstore Retail Sales Analytics (`sstore`)  

\* \*\*PDB Name:\*\* `tue\_29264\_fabrice\_sstore\_db`  



\---



\## 1. Holidays: Determining "The Upcoming Month" \& Handling Month/Year Rollovers



In `plsql/triggers/02\_fn\_check\_restriction.sql`, the function `fn\_check\_dml\_restriction` determines whether the target date falls on a weekday (`MON`–`FRI`) or on a registered public holiday in `HOLIDAYS` for the upcoming month:



```sql

v\_next\_month\_start := ADD\_MONTHS(TRUNC(v\_target\_date, 'MM'), 1);

v\_next\_month\_end   := LAST\_DAY(v\_next\_month\_start);

```



\* \*\*How It Decides Which Holidays Belong to the Upcoming Month:\*\*  

&#x20; `TRUNC(v\_target\_date, 'MM')` normalizes the current date to the first day of the current month, and `ADD\_MONTHS(..., 1)` shifts it forward by exactly one calendar month to obtain the first day of the upcoming month (`v\_next\_month\_start`). Wrapping that result in `LAST\_DAY(...)` yields the exact final day (`28`, `29`, `30`, or `31`) of the upcoming month (`v\_next\_month\_end`). Any active row in `HOLIDAYS` (`is\_active = 'Y'`) whose `holiday\_date` falls within `BETWEEN v\_next\_month\_start AND v\_next\_month\_end` is matched.

\* \*\*What Happens at the End of a Month or a Year:\*\*  

&#x20; Because Oracle's `ADD\_MONTHS` and `LAST\_DAY` perform true calendar arithmetic rather than integer addition (`month + 1`), month-end transitions (such as `January 31` -> `February 28/29` in leap vs. non-leap years) and year-end transitions (such as `December 31, 2026` -> `January 1–31, 2027`) roll over automatically without manual year-increment logic or out-of-range month bugs.



\---



\## 2. Triggers: Why a Compound Trigger Was Needed \& Problems with Simple Triggers Alone



\* \*\*Role of Simple Triggers (`trg\_customer\_restrict\_dml`, `trg\_product\_restrict\_dml`):\*\*  

&#x20; Simple statement-level `BEFORE INSERT OR UPDATE OR DELETE` triggers work cleanly on `CUSTOMER` and `PRODUCT` because those tables only require checking the date/holiday rule before allowing or blocking the statement.

\* \*\*Why a Compound Trigger Was Needed (`trg\_order\_item\_compound` on `ORDER\_ITEM`):\*\*  

&#x20; On `ORDER\_ITEM`, in addition to enforcing the weekday/holiday restriction, the system must verify an order-level business invariant across multi-row statements: \*an order cannot exceed 25 line items\*.

\* \*\*Problem If Using Only Simple Triggers:\*\*  

&#x20; 1. \*\*Mutating-Table Error (`ORA-04091`):\*\* A simple row-level trigger (`FOR EACH ROW`) on `ORDER\_ITEM` cannot execute `SELECT COUNT(\*) FROM order\_item WHERE order\_id = :NEW.order\_id` while `ORDER\_ITEM` is actively being modified—Oracle raises `ORA-04091: table ORDER\_ITEM is mutating, trigger/function may not see it`.

&#x20; 2. \*\*Fragmented Audit Logging \& Global State Leaks:\*\* Using separate package variables across multiple simple triggers (`BEFORE STATEMENT`, `AFTER EACH ROW`, `AFTER STATEMENT`) risks state contamination if an unhandled exception aborts mid-statement. A compound trigger encapsulates shared collection state (`g\_affected\_orders`) safely within a single trigger block, collecting affected `order\_id`s in `AFTER EACH ROW` and querying `ORDER\_ITEM` cleanly in `AFTER STATEMENT`.



\---



\## 3. Auditing: Persisting Denied Attempts After Transaction Rollback



When a trigger detects a forbidden weekday or holiday DML attempt and raises `RAISE\_APPLICATION\_ERROR(-20101 .. -20103, ...)`, Oracle aborts the triggering DML statement and rolls back all changes made within that transaction.



\* \*\*Solution (`PRAGMA AUTONOMOUS\_TRANSACTION`):\*\*  

&#x20; The audit logging procedure `prc\_log\_audit` (in `plsql/triggers/01\_setup\_audit\_holidays.sql`) is declared with `PRAGMA AUTONOMOUS\_TRANSACTION;` and executes its own independent `COMMIT;`.

\* \*\*How It Works:\*\*  

&#x20; Because an autonomous transaction runs in a completely separate transaction context suspended from the caller's main transaction, its `INSERT INTO audit\_log` and `COMMIT` are permanently written to disk before `RAISE\_APPLICATION\_ERROR` rolls back the main DML statement. Every `DENIED` attempt—including the user (`USER`), timestamp (`SYSTIMESTAMP`), table name, operation (`INSERT`/`UPDATE`/`DELETE`), and denial reason—is preserved in `AUDIT\_LOG`.



\---



\## 4. Performance: SQL Trace \& TKPROF Comparison



Two contrasting PL/SQL transactions aggregating sales across 50 orders (`ROWNUM <= 50`) were traced using `ALTER SESSION SET sql\_trace = TRUE` and formatted with `tkprof` (`trace/txn1\_rowbyrow\_tkprof.txt` and `trace/txn2\_setbased\_tkprof.txt`):



1\. \*\*Transaction 1 (`SSTORE\_TXN1\_ROWBYROW`, SQL ID `31k38s40d1xt3`):\*\* Uses a PL/SQL cursor loop executing a separate parameterized query (`SELECT NVL(SUM(SALES), 0) FROM ORDER\_ITEM WHERE ORDER\_ID = :B1`) once per order across 50 iterations, using `INDEX RANGE SCAN` on `IDX\_ORDER\_ITEM\_ORDER`.

2\. \*\*Transaction 2 (`SSTORE\_TXN2\_SETBASED`, SQL ID `4cu1rwjkkxjt7`):\*\* Uses a single set-based query (`SELECT NVL(SUM(OI.SALES), 0) FROM ORDER\_ITEM OI WHERE OI.ORDER\_ID IN (SELECT ORDER\_ID FROM ORDER\_HEADER WHERE ROWNUM <= 50)`), resolved via `HASH JOIN RIGHT SEMI`.



| Metric (from `tkprof` output) | Transaction 1: Row-by-Row Loop (`SQL ID: 31k38s40d1xt3`) | Transaction 2: Set-Based Query (`SQL ID: 4cu1rwjkkxjt7`) | Comparison \& Analysis |

| :--- | :--- | :--- | :--- |

| \*\*Parse Count\*\* | `1` (`0.00s` CPU / `0.00s` elapsed) | `1` (`0.00s` CPU / `0.00s` elapsed) | Both soft-parsed once (bind variable `:B1` prevented hard-parsing 50 times in Txn 1). |

| \*\*Execute Count\*\* | `50` (`0.01s` CPU / `0.00s` elapsed) | `1` (`0.00s` CPU / `0.00s` elapsed) | Txn 1 required \*\*50x more\*\* SQL execution calls due to PL/SQL-to-SQL context switching. |

| \*\*Fetch Count\*\* | `50` (`0.00s` CPU / `0.00s` elapsed) | `1` (`0.00s` CPU / `0.02s` elapsed) | Txn 2 returned the final aggregate in \*\*1 fetch\*\* vs. \*\*50 fetches\*\* in Txn 1. |

| \*\*Total OCI Calls\*\* | `101` calls (`50` rows fetched) | `3` calls (`1` row fetched) | Set-based execution reduced total OCI call overhead by \*\*97%\*\* (`101` -> `3`). |

| \*\*Consistent Read Buffers (`query`)\*\* | `150` blocks (plus `4` on `ORDER\_HEADER` = `154`) | `87` blocks (`86` on fetch + `1` on parse) | Txn 2 cut logical buffer gets by \*\*43.5%\*\* (`154` -> `87` blocks) by avoiding repeated index probes. |

| \*\*Physical Disk Reads (`disk`)\*\* | `12` blocks (`19` total with `ORDER\_HEADER`) | `74` blocks (cold full scan of `9,986` `ORDER\_ITEM` rows) | Txn 2 did a full table scan (`TABLE ACCESS FULL ORDER\_ITEM`) on first read (`0.02s`), whereas Txn 1 used `IDX\_ORDER\_ITEM\_ORDER` (`12` disk reads). |



\* \*\*What We Would Change Based on These Results:\*\*

&#x20; 1. \*\*Eliminate Row-by-Row Loops:\*\* Replace row-by-row PL/SQL loops with \*\*set-based SQL\*\* (or `BULK COLLECT` / `FORALL`) to cut `Execute` and `Fetch` calls from `101` down to `3` and halve logical buffer reads (`154` -> `87`).

&#x20; 2. \*\*Optimize Index Usage for Small Batches:\*\* Because `ORDER\_ITEM` holds `9,986` rows, the optimizer chose a `HASH JOIN RIGHT SEMI` with a full table scan in Txn 2 (`74` physical reads). Adding an `/\*+ INDEX(oi idx\_order\_item\_order) \*/` hint or keeping statistics up to date (`DBMS\_STATS.GATHER\_TABLE\_STATS`) ensures Oracle uses nested-loop index probes when filtering a small subset (`<= 50` orders) while preserving set-based execution.



> \*\*SCREENSHOT 1: TKPROF output comparison showing `txn1\_rowbyrow\_tkprof.txt` and `txn2\_setbased\_tkprof.txt`]\*\*



\## 5. Access Control: Database Roles, Privileges \& Enforcement



Access control follows the \*\*Principle of Least Privilege\*\* (`plsql/triggers/04\_security\_and\_sqli.sql`):



\* \*\*Schema Owner (`FABRICE\_SSTORE` / PDB Admin):\*\* Owns all base tables (`CUSTOMER`, `PRODUCT`, `ORDER\_HEADER`, `ORDER\_ITEM`, `HOLIDAYS`, `AUDIT\_LOG`), triggers, and PL/SQL packages.

\* \*\*Read-Only Analyst Role (`rol\_sstore\_readonly`) \& User (`sstore\_analyst`):\*\*

&#x20; \* Granted \*\*only\*\* `CREATE SESSION` and `SELECT` privileges on core reporting tables (`CUSTOMER`, `PRODUCT`, `ORDER\_HEADER`, `ORDER\_ITEM`, `AUDIT\_LOG`) with `QUOTA 0 ON sstore\_data`.

&#x20; \* Has \*\*no\*\* `INSERT`, `UPDATE`, `DELETE`, or `ALTER` privileges on any table.

\* \*\*Enforcement Proof:\*\*  

&#x20; When `sstore\_analyst` connects to `tue\_29264\_fabrice\_sstore\_db` and attempts an `INSERT INTO customer`, Oracle enforces access control at the kernel level and immediately blocks the operation with \*\*`ORA-01031: insufficient privileges`\*\*.



> \*\*\[INSERT SCREENSHOT 2: `sstore\_analyst` connection blocked with `ORA-01031: insufficient privileges`]\*\*



\---



\## 6. SQL Injection: Vulnerability Analysis, Testing \& Prevention



\* \*\*Where SQL Injection Could Happen:\*\*  

&#x20; Any dynamic SQL query built via string concatenation (`||`) with unvalidated user input—for example, a search procedure constructed as:

&#x20; ```sql

&#x20; -- VULNERABLE PATTERN (Avoided):

&#x20; v\_sql := 'SELECT COUNT(\*) FROM customer WHERE segment = ''' || p\_segment\_input || '''';

&#x20; ```

&#x20; If an attacker supplies `' OR '1'='1`, the query transforms into `WHERE segment = '' OR '1'='1'`, bypassing filtering logic and exposing all rows.

\* \*\*How It Was Prevented (`prc\_safe\_customer\_search`):\*\*  

&#x20; In `plsql/triggers/04\_security\_and\_sqli.sql`, dynamic SQL uses a \*\*bind variable placeholder (`:1`)\*\* paired with `EXECUTE IMMEDIATE ... USING p\_segment\_input`:

&#x20; ```sql

&#x20; v\_sql := 'SELECT COUNT(\*) FROM customer WHERE segment = :1';

&#x20; EXECUTE IMMEDIATE v\_sql INTO p\_match\_count USING p\_segment\_input;

&#x20; ```

&#x20; Oracle compiles the SQL execution plan \*before\* binding the parameter, ensuring the input is treated strictly as a literal data value rather than executable SQL syntax.

\* \*\*How It Was Tested:\*\*  

&#x20; In `tests/02\_phase6\_tests\_and\_trace.sql` (Test 4), the malicious payload `''' OR ''1''=''1'` was passed into `prc\_safe\_customer\_search`. Because bind variables neutralized the injected `OR` clause, Oracle searched literally for a segment named `' OR '1'='1` and returned \*\*`0` rows\*\* (`\[PASS - SQLi BLOCKED]`).



\---



\## 7. Testing: Simulating Weekend \& Holiday Behavior on a Normal Weekday



Because `SYSDATE` is fixed to the current calendar day, testing both forbidden weekdays/holidays and permitted weekends during a single exam session requires controlled date injection without altering the operating system clock.



\* \*\*How Testing Was Enabled (`pkg\_audit\_ctx`):\*\*  

In plsql/triggers/02\_fn\_check\_restriction.sql, a lightweight session-level context package (pkg\_audit\_ctx) holds g\_test\_date DATE := NULL. fn\_check\_dml\_restriction calls pkg\_audit\_ctx.get\_effective\_date, which returns NVL(g\_test\_date, SYSDATE).

• In normal production usage, g\_test\_date is NULL, so triggers evaluate SYSDATE.

• In tests/02\_phase6\_tests\_and\_trace.sql, the test harness sets pkg\_audit\_ctx.g\_test\_date to:

&#x09;1. DATE '2026-12-09' (Wednesday) -> Verified INSERT, UPDATE, and DELETE are DENIED with clear error messages (ORA-20101).

&#x09;2. DATE '2026-12-12' (Saturday) -> Verified INSERT and DELETE are ALLOWED.

&#x09;3. MIN(holiday\_date) from HOLIDAYS -> Verified INSERT on an upcoming-month public holiday is DENIED.

&#x09;4. Reset pkg\_audit\_ctx.g\_test\_date := NULL at the end of the test block.

\[INSERT SCREENSHOT 3: 02\_phase6\_tests\_and\_trace.sql DBMS\_OUTPUT showing Weekday Denied, Weekend Allowed, Holiday Denied, and SQLi Blocked]

\[INSERT SCREENSHOT 4: AUDIT\_LOG query output showing ALLOWED and DENIED entries with DB\_USER and PDB name]



8\. Feedback on Phase VI



• What Worked Well:

Combining PRAGMA AUTONOMOUS\_TRANSACTION with a centralized prc\_log\_audit procedure made auditing clean and reliable across both simple and compound triggers, guaranteeing that denied DML attempts were never lost when transactions rolled back. Using pkg\_audit\_ctx.g\_test\_date also made testing weekday, weekend, and holiday scenarios reproducible in seconds.

• What Was Difficult:

Ensuring compound trigger timing points (BEFORE STATEMENT, AFTER EACH ROW, AFTER STATEMENT) handled multi-row statements without mutating-table errors (ORA-04091), as well as locating the exact OS trace file identifiers generated by SQL\_TRACE inside Oracle's diag/rdbms trace directory before formatting with tkprof.

• What I Would Improve With More Time:

I would add an automated scheduled job (DBMS\_SCHEDULER) to sync national public holidays annually into HOLIDAYS, capture old vs. new column values as JSON inside AUDIT\_LOG for forensic row-level auditing, and expose the audit summary as an interactive APEX or REST dashboard.



