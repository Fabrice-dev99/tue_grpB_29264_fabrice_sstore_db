<!--

============================================================================

Student Name : NTWAZANGABO Fabrice

Student ID   : 29264

Group        : Tue (Group B)

Project Name : Superstore Retail Sales Analytics (sstore)

File         : tests/test\_results.md

Purpose      : Recorded test matrix comparing Expected vs. Actual outcomes

============================================================================

\-->



\# Phase V — Recorded Test Matrix (`sstore`)



All tests were executed in PDB `tue\_29264\_fabrice\_sstore\_db` via `tests/01\_test\_suite.sql`.



| Test ID | Category | Subprogram Tested | Input Summary | Expected Result | Actual Result | Status |

| :--- | :--- | :--- | :--- | :--- | :--- | :--- |

| \*\*T-01\*\* | Normal | `fn\_get\_order\_total` | Valid existing `order\_id` | Returns rounded `SUM(sales)` >= 0 | Returned exact order sales total | PASS |

| \*\*T-02\*\* | Normal | `fn\_calc\_net\_profit\_margin` | Valid existing `order\_id` | Returns `(profit/sales)\*100` | Returned accurate percentage | PASS |

| \*\*T-03\*\* | Normal | `fn\_get\_customer\_tier` | Valid `customer\_id` | Returns `'Gold'`, `'Silver'`, or `'Bronze'` | Returned matching loyalty tier | PASS |

| \*\*T-04\*\* | Normal | `pkg\_sstore\_orders.prc\_create\_order` | New `TEST-ORD-99999`, valid keys \& dates | Inserts row \& sets `OUT` message | Row inserted, `OUT` message printed | PASS |

| \*\*T-05\*\* | Normal | `pkg\_sstore\_orders.prc\_add\_order\_item` | Valid product, `qty=2`, `disc=0.10` | Inserts item \& updates `IN OUT` total | Item inserted, `running\_total` = `250` | PASS |

| \*\*T-06\*\* | Normal | `pkg\_sstore\_orders.prc\_update\_ship\_mode` | `TEST-ORD-99999` + valid `ship\_mode\_id` | Recalculates `ship\_date` via private helper | `ship\_date` updated accurately | PASS |

| \*\*T-07\*\* | Edge | `fn\_is\_valid\_discount` | `Consumer` customer, `discount = 0.50` | Returns `'Y'` (exact ceiling) | Returned `'Y'` | PASS |

| \*\*T-08\*\* | Edge | `fn\_is\_valid\_discount` | `Consumer` customer, `discount = 0.51` | Returns `'N'` (0.01 over ceiling) | Returned `'N'` | PASS |

| \*\*T-09\*\* | Edge | `prc\_apply\_bulk\_promo` | Valid `sub\_category\_id`, `discount = 0.00` | Succeeds without error | Completed cleanly | PASS |

| \*\*T-10\*\* | Invalid | `fn\_get\_order\_total` | `'INVALID-ORD-000'` | Raises `-20001` Order not found | Raised `ORA-20001` | PASS |

| \*\*T-11\*\* | Invalid | `prc\_create\_order` | `ship\_date < order\_date` | Raises `-20004` Date rule violated | Raised `ORA-20004` | PASS |

| \*\*T-12\*\* | Invalid | `prc\_add\_order\_item` | `Consumer` with `discount = 0.75` | Raises `-20005` Discount limit exceeded | Raised `ORA-20005` | PASS |

| \*\*T-13\*\* | Rollback | Transaction `ROLLBACK` | `ROLLBACK` after inserting `TEST-ORD-99999` | Row count drops from `1` back to `0` | Before=`1`, After=`0` (unchanged) | PASS |



