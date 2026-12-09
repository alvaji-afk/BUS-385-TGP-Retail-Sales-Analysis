# BUS-385-TGP-Retail-Sales-Analysis
Retail sales data warehouse design and PostgreSQL analysis using the TEVEC Systems Kaggle dataset

## Project Overview

This project was completed for BUS 385: Business Data Management. The project combines the design of a PostgreSQL retail data warehouse with an empirical analysis of the TEVEC Systems Retail Sales Forecasting dataset from Kaggle.

The project has two related components:

1. **Data warehouse design:** A retail star-schema architecture was created using `FactSales`, `DimDate`, `DimProduct`, `DimStore`, and `DimPromotion`, along with staging tables for POS and online sales data.
2. **Retail sales analysis:** The Kaggle dataset was imported into a separate PostgreSQL table named `kaggle_sales` and analyzed using SQL.

The Kaggle data were not loaded into `FactSales` or the dimensional tables. The star schema represents the designed warehouse architecture, while `kaggle_sales` contains the dataset used for the executed analytical portion of the project.

## Dataset

The analysis uses the TEVEC Systems Retail Sales Forecasting dataset available through Kaggle.

The analytical dataset contains **937 daily observations** covering **January 1, 2014 through July 31, 2016**.

The four variables used are:

- `data` - Date
- `venda` - Units sold
- `estoque` - Reported inventory
- `preco` - Recorded price

### Excel and CSV Note

The dataset included in this repository is provided as an Excel workbook for viewing and accessibility.

For the PostgreSQL analysis, the worksheet was saved/exported from Excel as a **CSV (Comma Separated Values) file** before being imported into the `kaggle_sales` table through pgAdmin.

Therefore, anyone attempting to reproduce the PostgreSQL import should first save/export the worksheet as a `.csv` file and use that CSV as the import source.

## PostgreSQL Implementation

The project creates the following warehouse tables:

- `DimDate`
- `DimProduct`
- `DimStore`
- `DimPromotion`
- `FactSales`
- `Stg_POS_Sales`
- `Stg_Online_Sales`

The project also creates:

- `kaggle_sales`

The current implemented database state used for the project analysis was:

- `kaggle_sales`: 937 rows
- `FactSales`: 0 rows
- `DimDate`: 0 rows
- `DimProduct`: 0 rows
- `DimStore`: 0 rows
- `DimPromotion`: 1 row

The single `DimPromotion` record is the default `NO_PROMO` member created by the SQL setup script.

## SQL Analysis

Fourteen analytical queries were used to examine the Kaggle dataset:

1. Descriptive Statistics
2. Top 10 Highest-Sales Days
3. Sales Performance by Price
4. Sales Performance by Price Range
5. Monthly Sales Trend
6. Sales Performance by Inventory Range
7. Zero-Inventory Record Analysis
8. Correlation Analysis: Sales, Price, and Inventory
9. Sales Performance by Day of Week
10. Weekend vs. Weekday Sales Performance
11. Annual Sales Performance
12. Estimated Revenue by Year
13. Top 10 Months by Estimated Revenue
14. Data Quality Summary

The complete SQL used for the database setup and analysis is included in `BUS 385 TGP SQL Analysis.sql`.

## Key Findings

The PostgreSQL analysis identified several important patterns:

- The dataset contained **84,830 total units sold** across 937 daily observations.
- Average daily sales were **90.53 units**.
- Saturday had the highest average daily sales at **141.51 units**.
- Weekend sales averaged **119.11 units per day**, compared with **79.03 units per day on weekdays**.
- Weekend average daily sales were approximately **50.7% higher** than weekday average daily sales.
- Average daily sales increased from **70.35 units in 2014** to **88.31 units in 2015** and **128.35 units during the available portion of 2016**.
- The correlation between sales and price was **0.062**, while the correlation between sales and inventory was **0.147**, indicating weak linear relationships.
- Estimated revenue was **$31,409.72 in 2014**, **$48,602.46 in 2015**, and **$58,875.66 during the available portion of 2016**.
- June 2016 was the highest estimated-revenue month at **$13,331.61**.

Estimated revenue was calculated as units sold multiplied by the recorded price and should not be interpreted as audited or reported company revenue.

## Data Quality

The data-quality analysis identified:

- 937 total records
- 937 distinct dates
- 0 records containing null values
- 10 zero-price records
- 112 zero-sales records
- 16 zero-inventory records

Zero-price observations were excluded from analyses that required a valid recorded price.

Sales occurred on most dates with zero reported inventory. Because the dataset does not specify when inventory was measured relative to daily sales, zero inventory should not automatically be interpreted as a beginning-of-day stockout.

## Business Implications

The analysis suggests several practical considerations:

- Weekend operations deserve greater planning attention, particularly Saturdays.
- Weekly and monthly demand patterns can support inventory and staffing decisions.
- Pricing decisions should not be based on price alone because the observed linear relationship between price and sales was weak.
- The timing and meaning of the inventory measure should be clarified before using it for detailed stockout analysis.
- The growth observed in the available 2016 data may warrant additional operational capacity if the pattern continues.

## Limitations

Several limitations should be considered when interpreting the results:

- The 2016 data end on July 31, so 2016 represents only a partial year.
- The dataset contains daily aggregated observations rather than individual sales transactions.
- Product, store, customer, promotion, supplier, and sales-channel identifiers are not available in the analytical dataset.
- The timing of the inventory measurement is not defined.
- Estimated revenue does not account for costs, returns, taxes, or discounts.
- Correlation represents statistical association and does not establish causation.
- The Kaggle dataset was analyzed through `kaggle_sales` and was not transformed through the complete dimensional warehouse ETL process.
- No forecasting model or PostgreSQL performance benchmark was conducted as part of the executed Kaggle analysis.

## Repository Contents

- `README.md` - Project overview, methodology, findings, and reproducibility information
- `BUS 385 TGP SQL Analysis.sql` - PostgreSQL schema creation, verification, and analytical SQL
- `mock_kaggle.csv.xlsx` - Retail sales dataset workbook used as the source for the analysis

Additional final report and presentation files may also be included as project deliverables.

## Reproducing the Analysis

To reproduce the analytical portion of the project:

1. Create the PostgreSQL tables using the supplied SQL script.
2. Open the supplied Excel dataset.
3. Save/export the worksheet as a CSV file.
4. Import the CSV into the `kaggle_sales` table using the four columns `data`, `venda`, `estoque`, and `preco`.
5. Verify that 937 rows were imported.
6. Execute Queries 1–14 contained in the SQL analysis file.

The PostgreSQL star-schema tables and the `kaggle_sales` analytical table should be interpreted separately when reproducing the project.

## Technologies Used

- PostgreSQL
- pgAdmin
- SQL
- Microsoft Excel
- GitHub

## Data Source

TEVEC Systems. *Retail Sales Forecasting*. Kaggle.

https://www.kaggle.com/datasets/tevecsystems/retail-sales-forecasting
