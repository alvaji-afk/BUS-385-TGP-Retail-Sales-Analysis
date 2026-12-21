_# BUS 385 TGP: Retail Sales Data Warehouse and PostgreSQL Analysis

PostgreSQL retail data warehouse, ETL implementation, SQL analysis, and query-performance testing using the Retail Sales Forecast Dataset 2026.

## Project Overview - BUS 385: Business Data Management. 

The project implements a PostgreSQL retail data warehouse and uses SQL to analyze transaction-level retail sales data.

The final implementation contains two connected components:

1. **Data warehouse implementation:** A five-table star schema consisting of `FactSales`, `DimDate`, `DimProduct`, `DimStore`, and `DimPromotion`.
2. **Retail sales analysis:** The populated warehouse is used for SQL analysis of sales, products, stores, promotions, inventory, returns, calendar patterns, and sales channels.

Unlike the earlier prototype, this final project loads all of the source transactions through a complete staging and ETL process into the dimensional warehouse. The earlier prototype used a dataset that was incompatible with the schema proposed and lacked too much information to be efficiently entered and analyzed into the dimensional warehouse.  

## Dataset

The final project uses the **Retail Sales Forecast Dataset 2026** available through Kaggle.

The dataset contains **25,000 transaction-level retail sales records** with **35 source fields** containing dates, stores, products, pricing, promotions, inventory, returns, sales amounts, and other retail business characteristics.

The source data cover **January 1, 2023 through December 31, 2026**.

Core fields used in the warehouse include:

- `Transaction_ID`
- `Date`
- `Store_ID`
- `Store_Type`
- `Region`
- `City`
- `Product_ID`
- `Product_Category`
- `Product_Subcategory`
- `Brand`
- `Units_Sold`
- `Unit_Price`
- `Discount_Percent`
- `Promotion`
- `Holiday`
- `Season`
- `Inventory_Level`
- `Online_Orders`
- `Returns`
- `Sales_Amount`

The dataset is synthetic and is used for educational analysis and database implementation similar to the previous prototype dataset (dataset will be available to view at the end in the reference section). 

## Source Integration

The original Kaggle CSV is first loaded into the raw staging table `stg_retail_raw`.

The project then separates the source data into two online and physical sales data:

- `KAGGLE_ONLINE`: transactions where `Store_Type = 'Online Store'` (i.e. website purchases) 
- `KAGGLE_PHYSICAL`: transactions associated with supermarkets, hypermarkets, and convenience stores (in-person)

These are **two different sales groups from the original 2026 Kaggle dataset**, not two independently collected datasets.

The split produced:

- **3,682 online transactions**
- **21,318 physical-store transactions**
- **25,000 total transactions**

Both the online and physical sales are standardized and integrated into the same dimensional warehouse.

## Star Schema

### Entity-Relationship Diagram

The following diagram illustrates the five-table star schema
implemented in PostgreSQL.

![Five-table PostgreSQL star schema](BUS385_Star_Schema_ERD.png)

The final warehouse contains five primary tables:

### DimDate

Stores calendar attributes including:

- Date
- Day
- Week
- Month
- Quarter
- Year
- Day of week
- Season

### DimProduct

Stores product descriptors including:

- Source product ID
- Product category
- Product subcategory
- Brand

In the dataset, the source `Product_ID` values do not consistently identify one fixed category, subcategory, and brand combination. To avoid incorrectly merging the unlike source records, a product dimension member is needed which is defined as:

`Product_ID + Product_Category + Product_Subcategory + Brand`

### DimStore

Stores location and store descriptors including:

- Source store ID
- Store type
- Region
- City

Again, the source `Store_ID` values also do not consistently identify one fixed store description. A store dimension member is therefore defined as:

`Store_ID + Store_Type + Region + City`

### DimPromotion

Stores:

- Promotional flag
- Discount percentage

Promotion and discount combinations were kept as seen in the source dataset.

### FactSales

`FactSales` is the main fact table in the star schema.

The defined grain is:

**One FactSales row represents one original source retail transaction identified by `Transaction_ID`.**

Measures include:

- Units sold
- Unit price
- Sales amount
- Inventory level
- Returns
- Online orders
- Holiday flag

`FactSales` also identifies each transaction as either `KAGGLE_ONLINE` or `KAGGLE_PHYSICAL`.

## PostgreSQL Implementation

The implementation follows this workflow:

1. Create the raw staging table and five-table star schema.
2. Import the source CSV into `stg_retail_raw`.
3. Verify the raw import contains 25,000 transactions.
4. Separate the raw data into online and physical staging feeds.
5. Populate `DimDate`.
6. Populate `DimProduct`.
7. Populate `DimStore`.
8. Populate `DimPromotion`.
9. Load the integrated transactions into `FactSales`.
10. Verify transaction completeness, uniqueness, and referential integrity.
11. Execute analytical queries against the completed warehouse.
12. Conduct SQL query-performance comparisons using `EXPLAIN ANALYZE`.

## ETL Verification

The completed ETL process produced:

- `stg_retail_raw`: **25,000 rows**
- Online staging feed: **3,682 rows**
- Physical staging feed: **21,318 rows**
- `FactSales`: **25,000 rows**

Final star-schema row counts were:

- `DimDate`: **1,461**
- `DimProduct`: **22,076**
- `DimStore`: **13,792**
- `DimPromotion`: **10**
- `FactSales`: **25,000**

Additional validation found:

- **25,000 unique source transaction IDs**
- **0 missing source transactions**
- **0 orphaned FactSales records**

These tests confirm that every source transaction was successfully represented in the completed warehouse and that every fact row connects to a valid Date, Product, Store, and Promotion record.

## SQL Analysis

Twenty analytical queries were used to evaluate the completed warehouse:

1. Overall Sales Summary
2. Online vs. Physical Performance
3. Annual Sales Performance
4. Monthly Sales Trend
5. Top 10 Sales Months
6. Sales by Product Category
7. Top 10 Product Subcategories
8. Sales by Brand
9. Sales by Store Type
10. Sales by Region
11. Top 10 Cities
12. Promotion and Discount Performance
13. Promoted vs. Non-Promoted Transactions
14. Holiday vs. Non-Holiday Performance
15. Day-of-Week Performance
16. Weekend vs. Weekday Performance
17. Inventory and Sales Relationship
18. Returns Summary
19. Fact-Table Data Quality Summary
20. Sales-Amount Reconciliation

The complete schema, ETL, verification queries, analytical queries, and performance experiments are included in the final SQL file in this repository.

## Key Findings

The completed PostgreSQL analysis produced the following overall results:

- **25,000 retail transactions**
- **647,785 total units sold**
- **$44,470,385.53 total source sales**
- **$1,778.82 average sales per transaction**
- **22,553 total returns**
- Sales dates from **January 1, 2023 through December 31, 2026**

### Online vs. Physical Sales

Physical-store transactions accounted for:

- **21,318 transactions**
- **567,231 units sold**
- **$39,152,756.14 in sales**
- **88.04% of total sales**

Online-store transactions accounted for:

- **3,682 transactions**
- **80,554 units sold**
- **$5,317,629.39 in sales**
- **11.96% of total sales**

### Product Performance

Electronics was the largest product category by sales:

- **$21,886,482.49**
- **49.22% of total sales**

Home & Kitchen was second at **$7,332,415.84**, followed by Clothing at **$5,047,984.26**.

### Store and Geographic Performance

Supermarkets generated **$17,337,216.46** in total sales, followed by hypermarkets at **$12,416,892.18**.

The East region recorded the highest regional sales at **$9,238,682.60**.

Dallas recorded the highest city-level sales at **$4,717,988.22**.

### Promotion Performance

Promoted transactions produced:

- **15,991 transactions**
- **466,141 units sold**
- **$30,653,174.50 in sales**
- **$1,916.90 average sales per transaction**

Non-promoted transactions produced:

- **9,009 transactions**
- **181,644 units sold**
- **$13,817,211.03 in sales**
- **$1,533.71 average sales per transaction**

### Holiday Performance

Holiday transactions had an average sales value of **$2,638.51 per transaction**, compared with **$1,636.49** for non-holiday transactions.

### Inventory Relationship

The PostgreSQL correlation analysis found:

- Inventory level vs. units sold: **0.5224**
- Inventory level vs. sales amount: **0.2634**

These values indicate positive linear associations in the synthetic source data but is important to note that this **does not** establish causation.

## Data Quality

The final fact-table quality checks identified:

- **0 zero-unit transactions**
- **0 zero-price transactions**
- **5 zero-sales transactions**
- **0 zero-inventory transactions**
- **0 negative units**
- **0 negative prices**
- **0 negative sales amounts**
- **0 negative inventory levels**

The five zero-sales transactions were present in the source and were preserved rather than silently removed during ETL.

The source also contains some unusual combinations of promotional status and discount percentage. These values are preserved in `DimPromotion` as source-data characteristics rather than being automatically corrected.

## Sales-Amount Reconciliation

The source-provided sales amount totaled:

**$44,470,385.53**

A separate gross calculation of `Units_Sold × Unit_Price` produced:

**$52,353,024.12**

The difference was:

**$7,882,638.59**

The warehouse preserves the source-provided `Sales_Amount` instead of replacing it with the calculated gross amount. Discount information in the source is an important factor when interpreting the difference.

## SQL Performance Experiments

Two SQL performance comparisons were conducted using PostgreSQL `EXPLAIN ANALYZE`.

### JOIN vs. Correlated Subquery

Both approaches returned identical total-sales results for all seven product categories.

The JOIN execution plan reported:

- Planning time: **1.842 ms**
- Execution time: **23.318 ms**
- Shared buffer hits: **545**

The correlated subquery reported:

- Planning time: **0.756 ms**
- Execution time: **120.034 ms**
- Shared buffer hits: **4,002**

In this execution, the JOIN required substantially less execution time and fewer shared-buffer accesses than the correlated subquery.

### Indexed vs. Sequential Scan

A filter for `KAGGLE_ONLINE` transactions was tested using the existing `idx_factsales_source_system` index and then with index and bitmap scans temporarily disabled.

Indexed execution:

- Index scan
- **3,682 rows matched**
- **57 shared buffer hits**
- Planning time: **0.196 ms**
- Execution time: **1.050 ms**

Forced sequential scan:

- Sequential scan
- **3,682 rows matched**
- **21,318 rows removed by the filter**
- **358 shared buffer hits**
- Planning time: **0.178 ms**
- Execution time: **2.197 ms**

For this execution, the indexed plan required less execution time and fewer shared-buffer accesses.

## Business Implications

The completed analysis suggests several considerations within the synthetic retail environment:

- Physical-store activity represents the majority of total sales in the dataset.
- Electronics contributes to nearly half of total sales and therefore represents a major component of the overall revenue performance.
- Promotions are associated with higher average transaction sales in the analyzed data.
- Holiday transactions have a significantly higher average sales value than non-holiday transactions.
- Inventory shows a moderate positive relationship with units sold but a weaker relationship with sales amount.
- Store type, product category, geography, promotion status, and time can all be analyzed consistently through the completed dimensional warehouse.

## Limitations

Several limitations should be considered:

- The source data are synthetic and should not be interpreted as observations from an actual retailer.
- The online and physical staging feeds are from simulated sources derived from the same original Kaggle dataset rather than independently collected operational systems.
- Source `Product_ID` and `Store_ID` values are not stable descriptors, requiring composite descriptive definitions in `DimProduct` and `DimStore`.
- Promotion and holiday fields contain source-level patterns that are preserved rather than automatically corrected.
- Query-performance measurements represent specific PostgreSQL executions and may vary across hardware, database state, caching conditions, and PostgreSQL configurations.
- Correlation represents statistical association but it does not establish causation.
- No predictive forecasting model was trained as part of the implemented project.

## Forecasting and Future Work

Although the source dataset is designed to support forecasting and demand analysis, this project focuses on the database-management and analytical foundation.

The completed dimensional warehouse provides structured transaction, date, product, store, promotion, inventory, and sales information that could support a downstream forecasting or machine-learning application in future work.

Forecasting itself was not implemented or evaluated as part of the completed PostgreSQL experiments.

## Repository Contents

The repository includes:

- `README.md` - Project overview, methodology, verified findings, limitations, and reproducibility documentation
- `BUS 385 Retail Final PostgreSQL Code.sql` - Final PostgreSQL schema creation, staging, ETL, verification, analytical queries, and performance experiments
- `BUS385_Star_Schema_ERD.png` - Contains the ERD image used in the final report
- `BUS 385 - Final Written TGP Report Submission.pdf` - Final written project report
- `retail_sales_forecast_dataset.csv` - The Kaggle 2026 dataset used in the project
- `Evidence ` - Contains the images used in the appendices of the final report. Additionally contains AI check images to verify that AI use was limited during the creation of the project

The source dataset should be obtained from the Kaggle source identified below unless a permitted copy is separately included in the repository.

Additional final-report and presentation materials may also be included as project deliverables.

## Reproducing the Database and Analysis

To reproduce the final project:

1. Create a PostgreSQL database.
2. Run the schema-creation portion of `BUS 385 Retail Final PostgreSQL Code.sql`.
3. Obtain the Retail Sales Forecast Dataset 2026 CSV from Kaggle.
4. Import the CSV into `stg_retail_raw`.
5. Verify that **25,000 rows** were imported.
6. Execute the ETL portion of the SQL script to create the online and physical staging feeds and populate the star schema.
7. Run the verification queries.
8. Confirm:
   - 25,000 `FactSales` rows
   - 25,000 unique source transaction IDs
   - 0 missing source transactions
   - 0 orphaned fact rows
9. Execute the 20 analytical queries.
10. Execute the JOIN/subquery and index/sequential-scan performance experiments.

## Technologies Used

- PostgreSQL
- pgAdmin
- SQL
- Microsoft Excel
- GitHub
- AI Assistance
    Microsoft Copilot and OpenAI ChatGPT was used as a development assistant during this project. AI assistance included helping design and revise SQL queries, troubleshoot PostgreSQL errors, develop the ETL process, verify query results,       and improve project documentation. The database was executed and tested in PostgreSQL, and the reported results are based on the outputs produced by the completed database.


## Data Source

**Final Dataset: Retail Sales Forecast Dataset 2026**  
Kaggle  
https://www.kaggle.com/datasets/mmumairkhattak/retail-sales-forecast-dataset-2026

The Kaggle data page identifies the dataset as synthetic and lists an MIT License.


**Previously Referenced Dataset: TEVEC Systems – Retail Sales Forecasting**
Kaggle
https://www.kaggle.com/datasets/tevecsystems/retail-sales-forecasting

This dataset was used during an earlier stage of the project and is retained here as a reference to the project's development. It was not used to produce the final 25,000-transaction warehouse results reported in the completed implementation.
_
