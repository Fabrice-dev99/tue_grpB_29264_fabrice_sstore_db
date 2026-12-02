\# Phase II — Entity Identification, Step-by-Step Normalization \& Field Mapping



\## 1. Entity Identification (Task 3)

From the raw 21-column flat CSV (`Sample\_Superstore.csv`), we identify \*\*7 normalized relational entities\*\* (exceeding the minimum of 5 related tables):



1\. \*\*`CUSTOMER`\*\* — Stores unique retail buyers and their market segment (`Consumer`, `Corporate`, `Home Office`).

2\. \*\*`LOCATION`\*\* — Stores geographic delivery destinations (`Postal Code` → `City`, `State`, `Region`, `Country`).

3\. \*\*`SHIP\_MODE`\*\* — Lookup table for delivery service tiers (`Standard Class`, `Second Class`, `First Class`, `Same Day`).

4\. \*\*`CATEGORY`\*\* — Lookup table for product sub-categories and their parent categories (`Furniture`, `Office Supplies`, `Technology`).

5\. \*\*`PRODUCT`\*\* — Stores unique catalog items linked to their sub-category.

6\. \*\*`ORDER\_HEADER`\*\* — Stores order-level transaction metadata (`Order ID`, dates, customer, shipping destination, and ship mode).

7\. \*\*`ORDER\_ITEM`\*\* — Child table storing each individual product line item within an order (`Row ID` / `Order Item ID`, `Order ID`, `Product ID`, `Sales`, `Quantity`, `Discount`, `Profit`).



\---



\## 2. Step-by-Step Normalization: UNF → 1NF → 2NF → 3NF (Task 4)



\### Sample Real Records Used (Rows 1–5 of `Sample\_Superstore.csv`)

\- \*\*Row 1:\*\* `Row ID=1`, `Order ID=CA-2016-152156`, `Order Date=11/8/2016`, `Ship Date=11/11/2016`, `Ship Mode=Second Class`, `Customer ID=CG-12520`, `Customer Name=Claire Gute`, `Segment=Consumer`, `Country=United States`, `City=Henderson`, `State=Kentucky`, `Postal Code=42420`, `Region=South`, `Product ID=FUR-BO-10001798`, `Category=Furniture`, `Sub-Category=Bookcases`, `Product Name=Bush Somerset Collection Bookcase`, `Sales=261.96`, `Quantity=2`, `Discount=0`, `Profit=41.9136`

\- \*\*Row 2:\*\* `Row ID=2`, `Order ID=CA-2016-152156`, `Order Date=11/8/2016`, `Ship Date=11/11/2016`, `Ship Mode=Second Class`, `Customer ID=CG-12520`, `Customer Name=Claire Gute`, `Segment=Consumer`, `Country=United States`, `City=Henderson`, `State=Kentucky`, `Postal Code=42420`, `Region=South`, `Product ID=FUR-CH-10000454`, `Category=Furniture`, `Sub-Category=Chairs`, `Product Name=Hon Deluxe Fabric Upholstered Stacking Chairs`, `Sales=731.94`, `Quantity=3`, `Discount=0`, `Profit=219.582`

\- \*\*Row 3:\*\* `Row ID=3`, `Order ID=CA-2016-138688`, `Order Date=6/12/2016`, `Ship Date=6/16/2016`, `Ship Mode=Second Class`, `Customer ID=DV-13045`, `Customer Name=Darrin Van Huff`, `Segment=Corporate`, `Country=United States`, `City=Los Angeles`, `State=California`, `Postal Code=90036`, `Region=West`, `Product ID=OFF-LA-10000240`, `Category=Office Supplies`, `Sub-Category=Labels`, `Product Name=Self-Adhesive Address Labels for Typewriters by Universal`, `Sales=14.62`, `Quantity=2`, `Discount=0`, `Profit=6.8714`

\- \*\*Row 4:\*\* `Row ID=4`, `Order ID=US-2015-108966`, `Order Date=10/11/2015`, `Ship Date=10/18/2015`, `Ship Mode=Standard Class`, `Customer ID=SO-20335`, `Customer Name=Sean O'Donnell`, `Segment=Consumer`, `Country=United States`, `City=Fort Lauderdale`, `State=Florida`, `Postal Code=33311`, `Region=South`, `Product ID=FUR-TA-10000577`, `Category=Furniture`, `Sub-Category=Tables`, `Product Name=Bretford CR4500 Series Slim Rectangular Table`, `Sales=957.5775`, `Quantity=5`, `Discount=0.45`, `Profit=-383.031`

\- \*\*Row 5:\*\* `Row ID=5`, `Order ID=US-2015-108966`, `Order Date=10/11/2015`, `Ship Date=10/18/2015`, `Ship Mode=Standard Class`, `Customer ID=SO-20335`, `Customer Name=Sean O'Donnell`, `Segment=Consumer`, `Country=United States`, `City=Fort Lauderdale`, `State=Florida`, `Postal Code=33311`, `Region=South`, `Product ID=OFF-ST-10000760`, `Category=Office Supplies`, `Sub-Category=Storage`, `Product Name=Eldon Fold 'N Roll Cart System`, `Sales=22.368`, `Quantity=2`, `Discount=0.2`, `Profit=2.5164`



\---



\### Step 1: Unnormalized Form (UNF)

\*\*Dependency / Issue:\*\* In UNF, a single customer order (`Order ID`) contains a repeating group of purchased products and line-item figures (`Product ID`, `Product Name`, `Sales`, `Quantity`, `Discount`, `Profit`).



| Order ID | Order Date | Customer ID | Customer Name | City | Postal Code | Items (Repeating Group: Product ID, Product Name, Sales, Qty, Discount, Profit) |

| :--- | :--- | :--- | :--- | :--- | :--- | :--- |

| CA-2016-152156 | 11/8/2016 | CG-12520 | Claire Gute | Henderson | 42420 | `{FUR-BO-10001798, Bush Somerset..., 261.96, 2, 0, 41.9136}`, `{FUR-CH-10000454, Hon Deluxe..., 731.94, 3, 0, 219.582}` |

| CA-2016-138688 | 6/12/2016 | DV-13045 | Darrin Van Huff | Los Angeles | 90036 | `{OFF-LA-10000240, Self-Adhesive..., 14.62, 2, 0, 6.8714}` |

| US-2015-108966 | 10/11/2015 | SO-20335 | Sean O'Donnell | Fort Lauderdale | 33311 | `{FUR-TA-10000577, Bretford CR4500..., 957.5775, 5, 0.45, -383.031}`, `{OFF-ST-10000760, Eldon Fold..., 22.368, 2, 0.2, 2.5164}` |



\---



\### Step 2: First Normal Form (1NF)

\*\*Dependency Removed (1 sentence):\*\* We removed the repeating group of order line items so every cell holds a single atomic value and each row is uniquely identified by `(Order ID, Row ID)`.



| Row ID (PK) | Order ID (PK) | Order Date | Ship Mode | Customer ID | Customer Name | City | Postal Code | Product ID | Product Name | Sales | Qty | Discount | Profit |

| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |

| 1 | CA-2016-152156 | 11/8/2016 | Second Class | CG-12520 | Claire Gute | Henderson | 42420 | FUR-BO-10001798 | Bush Somerset Collection Bookcase | 261.96 | 2 | 0 | 41.9136 |

| 2 | CA-2016-152156 | 11/8/2016 | Second Class | CG-12520 | Claire Gute | Henderson | 42420 | FUR-CH-10000454 | Hon Deluxe Fabric Upholstered Stacking Chairs | 731.94 | 3 | 0 | 219.582 |

| 3 | CA-2016-138688 | 6/12/2016 | Second Class | DV-13045 | Darrin Van Huff | Los Angeles | 90036 | OFF-LA-10000240 | Self-Adhesive Address Labels... | 14.62 | 2 | 0 | 6.8714 |

| 4 | US-2015-108966 | 10/11/2015 | Standard Class | SO-20335 | Sean O'Donnell | Fort Lauderdale | 33311 | FUR-TA-10000577 | Bretford CR4500 Series Slim Rectangular Table | 957.5775 | 5 | 0.45 | -383.031 |

| 5 | US-2015-108966 | 10/11/2015 | Standard Class | SO-20335 | Sean O'Donnell | Fort Lauderdale | 33311 | OFF-ST-10000760 | Eldon Fold 'N Roll Cart System | 22.368 | 2 | 0.2 | 2.5164 |



\---



\### Step 3: Second Normal Form (2NF)

\*\*Dependency Removed (1 sentence):\*\* We removed partial dependencies where `Order Date`, `Ship Date`, `Ship Mode`, `Customer`, and `Location` attributes depended only on `Order ID` (part of the composite key) rather than the full line-item key, and where `Product Name`, `Category`, and `Sub-Category` depended only on `Product ID`.



\#### `ORDER\_HEADER\_2NF` (3 distinct orders from the 5 sample rows)



| Order ID (PK) | Order Date | Ship Date | Ship Mode | Customer ID | Customer Name | Segment | Postal Code | City | State | Region | Country |

| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |

| CA-2016-152156 | 11/8/2016 | 11/11/2016 | Second Class | CG-12520 | Claire Gute | Consumer | 42420 | Henderson | Kentucky | South | United States |

| CA-2016-138688 | 6/12/2016 | 6/16/2016 | Second Class | DV-13045 | Darrin Van Huff | Corporate | 90036 | Los Angeles | California | West | United States |

| US-2015-108966 | 10/11/2015 | 10/18/2015 | Standard Class | SO-20335 | Sean O'Donnell | Consumer | 33311 | Fort Lauderdale | Florida | South | United States |



\#### `PRODUCT\_2NF` (5 distinct products)



| Product ID (PK) | Product Name | Sub-Category | Category |

| :--- | :--- | :--- | :--- |

| FUR-BO-10001798 | Bush Somerset Collection Bookcase | Bookcases | Furniture |

| FUR-CH-10000454 | Hon Deluxe Fabric Upholstered Stacking Chairs | Chairs | Furniture |

| OFF-LA-10000240 | Self-Adhesive Address Labels for Typewriters by Universal | Labels | Office Supplies |

| FUR-TA-10000577 | Bretford CR4500 Series Slim Rectangular Table | Tables | Furniture |

| OFF-ST-10000760 | Eldon Fold 'N Roll Cart System | Storage | Office Supplies |



\#### `ORDER\_ITEM\_2NF` (5 line items)



| Order Item ID (PK) | Order ID (FK) | Product ID (FK) | Sales | Quantity | Discount | Profit |

| :--- | :--- | :--- | :--- | :--- | :--- | :--- |

| 1 | CA-2016-152156 | FUR-BO-10001798 | 261.96 | 2 | 0 | 41.9136 |

| 2 | CA-2016-152156 | FUR-CH-10000454 | 731.94 | 3 | 0 | 219.582 |

| 3 | CA-2016-138688 | OFF-LA-10000240 | 14.62 | 2 | 0 | 6.8714 |

| 4 | US-2015-108966 | FUR-TA-10000577 | 957.5775 | 5 | 0.45 | -383.031 |

| 5 | US-2015-108966 | OFF-ST-10000760 | 22.368 | 2 | 0.2 | 2.5164 |



\---



\### Step 4: Third Normal Form (3NF)

\*\*Dependencies Removed (1 sentence per split):\*\*

1\. \*\*Customer split (`CUSTOMER`):\*\* We removed the transitive dependency where `Customer Name` and `Segment` depended on `Customer ID` rather than `Order ID`, moving them into `CUSTOMER`.

2\. \*\*Location split (`LOCATION`):\*\* We removed the transitive dependency where `City`, `State`, `Region`, and `Country` depended on `Postal Code` rather than `Order ID`, moving them into `LOCATION`.

3\. \*\*Ship Mode split (`SHIP\_MODE`):\*\* We removed the transitive dependency and repeated text values of `Ship Mode` by extracting delivery methods into a dedicated `SHIP\_MODE` lookup table.

4\. \*\*Category split (`CATEGORY`):\*\* We removed the transitive dependency where `Category` depended on `Sub-Category` rather than `Product ID`, moving category hierarchy attributes into `CATEGORY`.



\#### Final 3NF Tables (Sample Real Rows)



\*\*1. `CUSTOMER`\*\*



| customer\_id (PK) | customer\_name | segment |

| :--- | :--- | :--- |

| CG-12520 | Claire Gute | Consumer |

| DV-13045 | Darrin Van Huff | Corporate |

| SO-20335 | Sean O'Donnell | Consumer |



\*\*2. `LOCATION`\*\*



| postal\_code (PK) | city | state | region | country |

| :--- | :--- | :--- | :--- | :--- |

| 42420 | Henderson | Kentucky | South | United States |

| 90036 | Los Angeles | California | West | United States |

| 33311 | Fort Lauderdale | Florida | South | United States |



\*\*3. `SHIP\_MODE`\*\*





