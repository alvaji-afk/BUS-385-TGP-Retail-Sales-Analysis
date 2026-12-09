/* ============================================================
   BUS 385 FINAL RETAIL DATA WAREHOUSE
   ============================================================ */

BEGIN;

SET datestyle = 'ISO, MDY';

/* ------------------------------------------------------------
   Remove existing project tables if this script is rerun.
   ------------------------------------------------------------ */

DROP TABLE IF EXISTS FactSales CASCADE;
DROP TABLE IF EXISTS DimPromotion CASCADE;
DROP TABLE IF EXISTS DimStore CASCADE;
DROP TABLE IF EXISTS DimProduct CASCADE;
DROP TABLE IF EXISTS DimDate CASCADE;
DROP TABLE IF EXISTS stg_online_sales CASCADE;
DROP TABLE IF EXISTS stg_physical_sales CASCADE;
DROP TABLE IF EXISTS stg_retail_raw CASCADE;


/* ============================================================
   RAWR DATA INPUT - The Kaggle CSV is imported here before the ETL process
   ============================================================ */

CREATE TABLE stg_retail_raw (
    transaction_id          BIGINT,
    transaction_date        DATE,
    source_year             INTEGER,
    source_month            INTEGER,
    source_week             INTEGER,
    source_day              INTEGER,
    day_of_week             VARCHAR(15),
    source_quarter          INTEGER,
    store_id                VARCHAR(20),
    store_type              VARCHAR(50),
    region                  VARCHAR(50),
    city                    VARCHAR(100),
    product_id              VARCHAR(20),
    product_category        VARCHAR(100),
    product_subcategory     VARCHAR(100),
    brand                   VARCHAR(100),
    units_sold              INTEGER,
    unit_price              NUMERIC(12,2),
    discount_percent        NUMERIC(5,2),
    promotion               VARCHAR(10),
    holiday                 VARCHAR(10),
    season                  VARCHAR(20),
    inventory_level         INTEGER,
    competitor_price        NUMERIC(12,2),
    customer_footfall       INTEGER,
    marketing_spend         NUMERIC(14,2),
    weather_condition       VARCHAR(50),
    economic_index          NUMERIC(10,2),
    online_orders           INTEGER,
    returns                 INTEGER,
    customer_satisfaction   NUMERIC(4,2),
    shipping_time           INTEGER,
    supplier_rating         NUMERIC(4,2),
    sales_amount            NUMERIC(14,2),
    demand_level            VARCHAR(20)
);


/* ============================================================
   DIMDATE 
   
   Stores date information. Holiday data is stored with each sales transaction.
   ============================================================ */

CREATE TABLE DimDate (
    date_key        INTEGER PRIMARY KEY,
    full_date       DATE NOT NULL UNIQUE,
    day_number      INTEGER NOT NULL
                    CHECK (day_number BETWEEN 1 AND 31),
    week_number     INTEGER NOT NULL
                    CHECK (week_number BETWEEN 1 AND 53),
    month_number    INTEGER NOT NULL
                    CHECK (month_number BETWEEN 1 AND 12),
    quarter_number  INTEGER NOT NULL
                    CHECK (quarter_number BETWEEN 1 AND 4),
    year_number     INTEGER NOT NULL,
    day_of_week     VARCHAR(15) NOT NULL,
    season          VARCHAR(20) NOT NULL
);


/* ============================================================
   DIMPRODUCT

   Source Product_ID is not unique by itself in the source.
   A dimension member is defined by:

   Product_ID + Category + Subcategory + Brand
   ============================================================ */

CREATE TABLE DimProduct (
    product_key         INTEGER GENERATED ALWAYS AS IDENTITY
                        PRIMARY KEY,
    source_product_id   VARCHAR(20) NOT NULL,
    product_category    VARCHAR(100) NOT NULL,
    product_subcategory VARCHAR(100) NOT NULL,
    brand               VARCHAR(100) NOT NULL,

    CONSTRAINT uq_dimproduct_description
        UNIQUE (
            source_product_id,
            product_category,
            product_subcategory,
            brand
        )
);


/* ============================================================
   DIMSTORE

   Source Store_ID is not unique by itself in the source.
   A dimension member is defined by:

   Store_ID + Store_Type + Region + City
   ============================================================ */

CREATE TABLE DimStore (
    store_key       INTEGER GENERATED ALWAYS AS IDENTITY
                    PRIMARY KEY,
    source_store_id VARCHAR(20) NOT NULL,
    store_type      VARCHAR(50) NOT NULL,
    region          VARCHAR(50) NOT NULL,
    city            VARCHAR(100) NOT NULL,

    CONSTRAINT uq_dimstore_description
        UNIQUE (
            source_store_id,
            store_type,
            region,
            city
        )
);


/* ============================================================
   DIMPROMOTION 
 
   Stores each unique promotion and discount combination.
   ============================================================ */

CREATE TABLE DimPromotion (
    promotion_key     INTEGER GENERATED ALWAYS AS IDENTITY
                      PRIMARY KEY,
    promotional_flag  BOOLEAN NOT NULL,
    discount_percent  NUMERIC(5,2) NOT NULL
                      CHECK (
                          discount_percent >= 0
                          AND discount_percent <= 100
                      ),

    CONSTRAINT uq_dimpromotion_description
        UNIQUE (
            promotional_flag,
            discount_percent
        )
);


/* ============================================================
   FACTSALES

   Each row represents one sales transaction. Holiday information is stored with each transaction.
   ============================================================ */

CREATE TABLE FactSales (
    sales_key             BIGINT GENERATED ALWAYS AS IDENTITY
                          PRIMARY KEY,

    source_transaction_id BIGINT NOT NULL UNIQUE,

    source_system         VARCHAR(30) NOT NULL
                          CHECK (
                              source_system IN (
                                  'KAGGLE_ONLINE',
                                  'KAGGLE_PHYSICAL'
                              )
                          ),

    date_key              INTEGER NOT NULL
                          REFERENCES DimDate(date_key),

    product_key           INTEGER NOT NULL
                          REFERENCES DimProduct(product_key),

    store_key             INTEGER NOT NULL
                          REFERENCES DimStore(store_key),

    promotion_key         INTEGER NOT NULL
                          REFERENCES DimPromotion(promotion_key),

    units_sold            INTEGER NOT NULL
                          CHECK (units_sold >= 0),

    unit_price            NUMERIC(12,2) NOT NULL
                          CHECK (unit_price >= 0),

    sales_amount          NUMERIC(14,2) NOT NULL
                          CHECK (sales_amount >= 0),

    inventory_level       INTEGER NOT NULL
                          CHECK (inventory_level >= 0),

    returns               INTEGER NOT NULL
                          CHECK (returns >= 0),

    online_orders         INTEGER NOT NULL
                          CHECK (online_orders >= 0),

    holiday_flag          BOOLEAN NOT NULL
);


/* ------------------------------------------------------------
   Indexes supporting dimension joins and analytical queries
   ------------------------------------------------------------ */

CREATE INDEX idx_dimproduct_source_id
    ON DimProduct(source_product_id);

CREATE INDEX idx_dimstore_source_id
    ON DimStore(source_store_id);

CREATE INDEX idx_factsales_date_key
    ON FactSales(date_key);

CREATE INDEX idx_factsales_product_key
    ON FactSales(product_key);

CREATE INDEX idx_factsales_store_key
    ON FactSales(store_key);

CREATE INDEX idx_factsales_promotion_key
    ON FactSales(promotion_key);

CREATE INDEX idx_factsales_source_system
    ON FactSales(source_system);

COMMIT;

/* ------------------------------------------------------------
   Verification that data was imported correctly 
   ------------------------------------------------------------ */

SELECT COUNT(*) AS imported_rows
FROM stg_retail_raw;

BEGIN;

/* ============================================================
   1. PRE-ETL SOURCE VALIDATION
   ============================================================ */

DO $$
DECLARE
    total_rows       BIGINT;
    unique_ids       BIGINT;
    invalid_rows     BIGINT;
BEGIN
    SELECT
        COUNT(*),
        COUNT(DISTINCT transaction_id)
    INTO
        total_rows,
        unique_ids
    FROM stg_retail_raw;

    IF total_rows = 0 THEN
        RAISE EXCEPTION
            'stg_retail_raw is empty. Import the CSV before ETL.';
    END IF;

    IF total_rows <> unique_ids THEN
        RAISE EXCEPTION
            'Transaction_ID is not unique. Rows: %, unique IDs: %',
            total_rows,
            unique_ids;
    END IF;

    SELECT COUNT(*)
    INTO invalid_rows
    FROM stg_retail_raw
    WHERE transaction_id IS NULL
       OR transaction_date IS NULL
       OR product_id IS NULL
       OR store_id IS NULL
       OR promotion IS NULL
       OR discount_percent IS NULL;

    IF invalid_rows > 0 THEN
        RAISE EXCEPTION
            'Required source values are missing in % rows.',
            invalid_rows;
    END IF;
END $$;


/* ============================================================
   2. CREATE ONLINE AND PHYSICAL SOURCE FEEDS
   ============================================================ */

DROP TABLE IF EXISTS stg_online_sales;
DROP TABLE IF EXISTS stg_physical_sales;

CREATE TABLE stg_online_sales
(LIKE stg_retail_raw INCLUDING ALL);

CREATE TABLE stg_physical_sales
(LIKE stg_retail_raw INCLUDING ALL);


/* Online transactions */

INSERT INTO stg_online_sales
SELECT *
FROM stg_retail_raw
WHERE store_type = 'Online Store';


/* Physical-store transactions */

INSERT INTO stg_physical_sales
SELECT *
FROM stg_retail_raw
WHERE store_type <> 'Online Store';


/* Prevent duplicate transaction IDs within either source feed */

ALTER TABLE stg_online_sales
    ADD CONSTRAINT uq_stg_online_transaction
    UNIQUE (transaction_id);

ALTER TABLE stg_physical_sales
    ADD CONSTRAINT uq_stg_physical_transaction
    UNIQUE (transaction_id);


/* ============================================================
   3. LOAD DIMDATE
   ============================================================ */

INSERT INTO DimDate (
    date_key,
    full_date,
    day_number,
    week_number,
    month_number,
    quarter_number,
    year_number,
    day_of_week,
    season
)
SELECT DISTINCT
    TO_CHAR(transaction_date, 'YYYYMMDD')::INTEGER,
    transaction_date,
    source_day,
    source_week,
    source_month,
    source_quarter,
    source_year,
    day_of_week,
    season
FROM stg_retail_raw;


/* ============================================================
   4. LOAD DIMPRODUCT
   Product_ID + Category + Subcategory + Brand = a dimension member.
   ============================================================ */

INSERT INTO DimProduct (
    source_product_id,
    product_category,
    product_subcategory,
    brand
)
SELECT DISTINCT
    product_id,
    product_category,
    product_subcategory,
    brand
FROM stg_retail_raw;


/* ============================================================
   LOAD DIMSTORE
   Store_ID + Type + Region + City = dimension member.
   ============================================================ */

INSERT INTO DimStore (
    source_store_id,
    store_type,
    region,
    city
)
SELECT DISTINCT
    store_id,
    store_type,
    region,
    city
FROM stg_retail_raw;


/* ============================================================
   LOAD DIMPROMOTION
   ============================================================ */

INSERT INTO DimPromotion (
    promotional_flag,
    discount_percent
)
SELECT DISTINCT
    CASE
        WHEN UPPER(TRIM(promotion)) = 'YES' THEN TRUE
        WHEN UPPER(TRIM(promotion)) = 'NO'  THEN FALSE
    END,
    discount_percent
FROM stg_retail_raw;


/* ============================================================
   LOAD FACTSALES
   One FactSales row = one original transaction.
   ============================================================ */

WITH combined_sources AS (

    SELECT
        online.*,
        'KAGGLE_ONLINE'::VARCHAR(30) AS source_system
    FROM stg_online_sales AS online

    UNION ALL

    SELECT
        physical.*,
        'KAGGLE_PHYSICAL'::VARCHAR(30) AS source_system
    FROM stg_physical_sales AS physical
)

INSERT INTO FactSales (
    source_transaction_id,
    source_system,
    date_key,
    product_key,
    store_key,
    promotion_key,
    units_sold,
    unit_price,
    sales_amount,
    inventory_level,
    returns,
    online_orders,
    holiday_flag
)
SELECT
    source.transaction_id,
    source.source_system,

    date_dimension.date_key,
    product_dimension.product_key,
    store_dimension.store_key,
    promotion_dimension.promotion_key,

    source.units_sold,
    source.unit_price,
    source.sales_amount,
    source.inventory_level,
    source.returns,
    source.online_orders,

    CASE
        WHEN UPPER(TRIM(source.holiday)) = 'YES' THEN TRUE
        WHEN UPPER(TRIM(source.holiday)) = 'NO'  THEN FALSE
    END

FROM combined_sources AS source

INNER JOIN DimDate AS date_dimension
    ON date_dimension.full_date = source.transaction_date

INNER JOIN DimProduct AS product_dimension
    ON product_dimension.source_product_id =
           source.product_id
   AND product_dimension.product_category =
           source.product_category
   AND product_dimension.product_subcategory =
           source.product_subcategory
   AND product_dimension.brand =
           source.brand

INNER JOIN DimStore AS store_dimension
    ON store_dimension.source_store_id =
           source.store_id
   AND store_dimension.store_type =
           source.store_type
   AND store_dimension.region =
           source.region
   AND store_dimension.city =
           source.city

INNER JOIN DimPromotion AS promotion_dimension
    ON promotion_dimension.promotional_flag =
       CASE
           WHEN UPPER(TRIM(source.promotion)) = 'YES' THEN TRUE
           WHEN UPPER(TRIM(source.promotion)) = 'NO'  THEN FALSE
       END
   AND promotion_dimension.discount_percent =
           source.discount_percent;

COMMIT;


/* ============================================================
   8. VERIFICATION
   ============================================================ */


/* A. Raw vs. source split vs. FactSales */

SELECT
    (SELECT COUNT(*) FROM stg_retail_raw)
        AS raw_rows,
    (SELECT COUNT(*) FROM stg_online_sales)
        AS online_rows,
    (SELECT COUNT(*) FROM stg_physical_sales)
        AS physical_rows,
    (SELECT COUNT(*) FROM FactSales)
        AS fact_rows;


/* Row counts for all five warehouse tables */

SELECT 'DimDate' AS table_name, COUNT(*) AS row_count
FROM DimDate

UNION ALL

SELECT 'DimProduct', COUNT(*)
FROM DimProduct

UNION ALL

SELECT 'DimStore', COUNT(*)
FROM DimStore

UNION ALL

SELECT 'DimPromotion', COUNT(*)
FROM DimPromotion

UNION ALL

SELECT 'FactSales', COUNT(*)
FROM FactSales

ORDER BY table_name;


/* Looking for source transactions missing from FactSales */

SELECT
    raw.transaction_id AS missing_transaction_id
FROM stg_retail_raw AS raw

LEFT JOIN FactSales AS fact
    ON fact.source_transaction_id = raw.transaction_id

WHERE fact.source_transaction_id IS NULL;


/* Check that FactSales records match the dimension tables */

SELECT COUNT(*) AS orphaned_fact_rows
FROM FactSales AS fact

LEFT JOIN DimDate AS date_dimension
    ON date_dimension.date_key = fact.date_key

LEFT JOIN DimProduct AS product_dimension
    ON product_dimension.product_key = fact.product_key

LEFT JOIN DimStore AS store_dimension
    ON store_dimension.store_key = fact.store_key

LEFT JOIN DimPromotion AS promotion_dimension
    ON promotion_dimension.promotion_key =
       fact.promotion_key

WHERE date_dimension.date_key IS NULL
   OR product_dimension.product_key IS NULL
   OR store_dimension.store_key IS NULL
   OR promotion_dimension.promotion_key IS NULL;


/* Checking transaction uniqueness */

SELECT
    COUNT(*) AS fact_rows,
    COUNT(DISTINCT source_transaction_id)
        AS unique_source_transactions
FROM FactSales;


/* Verify online vs. physical source split */

SELECT
    source_system,
    COUNT(*) AS transaction_count,
    SUM(units_sold) AS total_units_sold,
    ROUND(SUM(sales_amount), 2) AS total_sales
FROM FactSales
GROUP BY source_system
ORDER BY source_system;


/* G. Preview the finished star schema */

SELECT
    fact.source_transaction_id,
    fact.source_system,
    date_dimension.full_date,

    product_dimension.source_product_id,
    product_dimension.product_category,
    product_dimension.product_subcategory,
    product_dimension.brand,

    store_dimension.source_store_id,
    store_dimension.store_type,
    store_dimension.region,
    store_dimension.city,

    promotion_dimension.promotional_flag,
    promotion_dimension.discount_percent,

    fact.units_sold,
    fact.unit_price,
    fact.sales_amount,
    fact.inventory_level,
    fact.returns,
    fact.holiday_flag

FROM FactSales AS fact

INNER JOIN DimDate AS date_dimension
    ON date_dimension.date_key = fact.date_key

INNER JOIN DimProduct AS product_dimension
    ON product_dimension.product_key = fact.product_key

INNER JOIN DimStore AS store_dimension
    ON store_dimension.store_key = fact.store_key

INNER JOIN DimPromotion AS promotion_dimension
    ON promotion_dimension.promotion_key =
       fact.promotion_key

ORDER BY
    date_dimension.full_date,
    fact.source_transaction_id

LIMIT 25;

/* ============================================================
   FINAL STAR SCHEMA VERIFICATION QUERIES

   These queries verify that the source data was successfully
   split, transformed, and loaded into the dimensional warehouse.
   ============================================================ */


/* ------------------------------------------------------------
   1. SOURCE AND FACT ROW COUNTS

   Confirms that all 25,000 raw source transactions were divided
   between the online and physical staging tables and ultimately
   loaded into FactSales.

   The online and physical row counts should add up to raw_rows,
   and fact_rows should equal raw_rows.
   ------------------------------------------------------------ */

SELECT
    (SELECT COUNT(*) FROM stg_retail_raw)
        AS raw_rows,
    (SELECT COUNT(*) FROM stg_online_sales)
        AS online_rows,
    (SELECT COUNT(*) FROM stg_physical_sales)
        AS physical_rows,
    (SELECT COUNT(*) FROM FactSales)
        AS fact_rows;


/* ------------------------------------------------------------
   2. STAR SCHEMA TABLE ROW COUNTS

   Shows how many records were created in each of the four
   dimensions and the central FactSales table.

   This verifies that the dimensional tables are populated
   ------------------------------------------------------------ */

SELECT
    'DimDate' AS table_name,
    COUNT(*) AS row_count
FROM DimDate

UNION ALL

SELECT
    'DimProduct',
    COUNT(*)
FROM DimProduct

UNION ALL

SELECT
    'DimStore',
    COUNT(*)
FROM DimStore

UNION ALL

SELECT
    'DimPromotion',
    COUNT(*)
FROM DimPromotion

UNION ALL

SELECT
    'FactSales',
    COUNT(*)
FROM FactSales

ORDER BY table_name;


/* ------------------------------------------------------------
   3. MISSING SOURCE TRANSACTIONS

   Compares the original staging table against FactSales to find
   any source Transaction_ID that failed to reach the warehouse.

   Expected result = Zero rows

   If zero rows are returned, every source transaction has a
   corresponding FactSales record.
   ------------------------------------------------------------ */

SELECT
    raw.transaction_id AS missing_transaction_id

FROM stg_retail_raw AS raw

LEFT JOIN FactSales AS fact
    ON fact.source_transaction_id = raw.transaction_id

WHERE fact.source_transaction_id IS NULL;


/* ------------------------------------------------------------
   4. FOREIGN-KEY CHECK

   Checks whether every FactSales record successfully connects
   to an existing Date, Product, Store, and Promotion dimension
   member.

   Expected result: orphaned_fact_rows = 0.

   A zero result demonstrates referential integrity across the
   completed star schema.
   ------------------------------------------------------------ */

SELECT
    COUNT(*) AS orphaned_fact_rows

FROM FactSales AS fact

LEFT JOIN DimDate AS date_dimension
    ON date_dimension.date_key = fact.date_key

LEFT JOIN DimProduct AS product_dimension
    ON product_dimension.product_key = fact.product_key

LEFT JOIN DimStore AS store_dimension
    ON store_dimension.store_key = fact.store_key

LEFT JOIN DimPromotion AS promotion_dimension
    ON promotion_dimension.promotion_key =
       fact.promotion_key

WHERE date_dimension.date_key IS NULL
   OR product_dimension.product_key IS NULL
   OR store_dimension.store_key IS NULL
   OR promotion_dimension.promotion_key IS NULL;


/* ------------------------------------------------------------
   5. TRANSACTION UNIQUENESS

   Confirms that the transaction-level grain was preserved during
   ETL.

   FactSales grain is defined as:
   ONE FACTSALES ROW = ONE ORIGINAL SOURCE TRANSACTION.

   Fact_rows and unique_source_transactions should be
   identical. With a complete load, both should equal 25,000.
   ------------------------------------------------------------ */

SELECT
    COUNT(*) AS fact_rows,
    COUNT(DISTINCT source_transaction_id)
        AS unique_source_transactions

FROM FactSales;


/* ------------------------------------------------------------
   6. ONLINE VS. PHYSICAL SOURCE INTEGRATION

   Confirms that both logical source feeds were integrated into
   FactSales while retaining their source-system identifiers.

   Results are grouped into:
   - KAGGLE_ONLINE
   - KAGGLE_PHYSICAL

   The query also summarizes transaction volume, units sold, and
   sales amount for each source.
   ------------------------------------------------------------ */

SELECT
    source_system,
    COUNT(*) AS transaction_count,
    SUM(units_sold) AS total_units_sold,
    ROUND(SUM(sales_amount), 2) AS total_sales

FROM FactSales

GROUP BY source_system

ORDER BY source_system;


/* ------------------------------------------------------------
   7. STAR SCHEMA JOIN PREVIEW

   Reconstructs readable transaction records by joining FactSales
   to all four dimensions.

   This demonstrates that surrogate foreign keys in FactSales can
   successfully retrieve the corresponding Date, Product, Store,
   and Promotion attributes.

   LIMIT 25 keeps the verification output manageable.
   ------------------------------------------------------------ */

SELECT
    fact.source_transaction_id,
    fact.source_system,

    date_dimension.full_date,

    product_dimension.source_product_id,
    product_dimension.product_category,
    product_dimension.product_subcategory,
    product_dimension.brand,

    store_dimension.source_store_id,
    store_dimension.store_type,
    store_dimension.region,
    store_dimension.city,

    promotion_dimension.promotional_flag,
    promotion_dimension.discount_percent,

    fact.units_sold,
    fact.unit_price,
    fact.sales_amount,
    fact.inventory_level,
    fact.returns,
    fact.holiday_flag

FROM FactSales AS fact

INNER JOIN DimDate AS date_dimension
    ON date_dimension.date_key = fact.date_key

INNER JOIN DimProduct AS product_dimension
    ON product_dimension.product_key = fact.product_key

INNER JOIN DimStore AS store_dimension
    ON store_dimension.store_key = fact.store_key

INNER JOIN DimPromotion AS promotion_dimension
    ON promotion_dimension.promotion_key =
       fact.promotion_key

ORDER BY
    date_dimension.full_date,
    fact.source_transaction_id

LIMIT 25;

/* ============================================================
   FINAL ANALYTICAL QUERIES

   These queries analyze the completed five-table star schema.
   FactSales grain:
   One row represents one original retail transaction.
   ============================================================ */


/* ------------------------------------------------------------
   1.  OVERALL SALES SUMMARY

   Establishes the main dataset totals, including transactions,
   units sold, sales, average transaction value, returns, and the
   actual date range represented in the warehouse.
   ------------------------------------------------------------ */

SELECT
    COUNT(*) AS total_transactions,
    SUM(fact.units_sold) AS total_units_sold,
    ROUND(SUM(fact.sales_amount), 2) AS total_sales,
    ROUND(AVG(fact.sales_amount), 2) AS average_sales_per_transaction,
    SUM(fact.returns) AS total_returns,
    MIN(date_dimension.full_date) AS minimum_sales_date,
    MAX(date_dimension.full_date) AS maximum_sales_date

FROM FactSales AS fact

INNER JOIN DimDate AS date_dimension
    ON date_dimension.date_key = fact.date_key;


/* ------------------------------------------------------------
   2. ONLINE VS. PHYSICAL PERFORMANCE

   Compares the two logical source feeds using transaction volume,
   units sold, total sales, average transaction value, and share
   of total sales.

   This query provides evidence that the online and physical
   feeds remained distinguishable after warehouse integration.
   ------------------------------------------------------------ */

SELECT
    fact.source_system,
    COUNT(*) AS transaction_count,
    SUM(fact.units_sold) AS total_units_sold,
    ROUND(SUM(fact.sales_amount), 2) AS total_sales,
    ROUND(AVG(fact.sales_amount), 2) AS average_sales_per_transaction,
    ROUND(
        100.0 * SUM(fact.sales_amount)
        / SUM(SUM(fact.sales_amount)) OVER (),
        2
    ) AS percent_of_total_sales

FROM FactSales AS fact

GROUP BY fact.source_system

ORDER BY total_sales DESC;


/* ------------------------------------------------------------
   3. ANNUAL SALES PERFORMANCE

   Summarizes sales activity by year to identify changes in
   transaction volume, units sold, and total sales over time.
   ------------------------------------------------------------ */

SELECT
    date_dimension.year_number,
    COUNT(*) AS transaction_count,
    SUM(fact.units_sold) AS total_units_sold,
    ROUND(SUM(fact.sales_amount), 2) AS total_sales,
    ROUND(AVG(fact.sales_amount), 2) AS average_sales_per_transaction

FROM FactSales AS fact

INNER JOIN DimDate AS date_dimension
    ON date_dimension.date_key = fact.date_key

GROUP BY date_dimension.year_number

ORDER BY date_dimension.year_number;

/* ------------------------------------------------------------
   4. MONTHLY SALES TREND

   Identifies monthly patterns while keeping different years
   separate. This avoids combining January 2023 with January
   from later years.
   ------------------------------------------------------------ */

SELECT
    date_dimension.year_number,
    date_dimension.month_number,
    COUNT(*) AS transaction_count,
    SUM(fact.units_sold) AS total_units_sold,
    ROUND(SUM(fact.sales_amount), 2) AS total_sales,
    ROUND(AVG(fact.sales_amount), 2) AS average_sales_per_transaction

FROM FactSales AS fact

INNER JOIN DimDate AS date_dimension
    ON date_dimension.date_key = fact.date_key

GROUP BY
    date_dimension.year_number,
    date_dimension.month_number

ORDER BY
    date_dimension.year_number,
    date_dimension.month_number;

/* ------------------------------------------------------------
   5. TOP 10 SALES MONTHS

   Finds the ten year-month combinations with the highest total
   sales in the warehouse.
   ------------------------------------------------------------ */

SELECT
    date_dimension.year_number,
    date_dimension.month_number,
    COUNT(*) AS transaction_count,
    SUM(fact.units_sold) AS total_units_sold,
    ROUND(SUM(fact.sales_amount), 2) AS total_sales

FROM FactSales AS fact

INNER JOIN DimDate AS date_dimension
    ON date_dimension.date_key = fact.date_key

GROUP BY
    date_dimension.year_number,
    date_dimension.month_number

ORDER BY total_sales DESC

LIMIT 10;

/* ------------------------------------------------------------
   6. SALES BY PRODUCT CATEGORY

   Compares product categories by transaction count, units sold,
   total sales, and average transaction value.
   ------------------------------------------------------------ */

SELECT
    product_dimension.product_category,
    COUNT(*) AS transaction_count,
    SUM(fact.units_sold) AS total_units_sold,
    ROUND(SUM(fact.sales_amount), 2) AS total_sales,
    ROUND(AVG(fact.sales_amount), 2) AS average_sales_per_transaction,
    ROUND(
        100.0 * SUM(fact.sales_amount)
        / SUM(SUM(fact.sales_amount)) OVER (),
        2
    ) AS percent_of_total_sales

FROM FactSales AS fact

INNER JOIN DimProduct AS product_dimension
    ON product_dimension.product_key = fact.product_key

GROUP BY product_dimension.product_category

ORDER BY total_sales DESC;


/* ------------------------------------------------------------
   7. TOP 10 PRODUCT SUBCATEGORIES

   Provides a more detailed product comparison by identifying the
   ten subcategories with the highest total sales.
   ------------------------------------------------------------ */

SELECT
    product_dimension.product_category,
    product_dimension.product_subcategory,
    COUNT(*) AS transaction_count,
    SUM(fact.units_sold) AS total_units_sold,
    ROUND(SUM(fact.sales_amount), 2) AS total_sales

FROM FactSales AS fact

INNER JOIN DimProduct AS product_dimension
    ON product_dimension.product_key = fact.product_key

GROUP BY
    product_dimension.product_category,
    product_dimension.product_subcategory

ORDER BY total_sales DESC

LIMIT 10;

/* ------------------------------------------------------------
   8. SALES BY BRAND

   Compares brands according to transaction volume, units sold,
   and sales amount.
   ------------------------------------------------------------ */

SELECT
    product_dimension.brand,
    COUNT(*) AS transaction_count,
    SUM(fact.units_sold) AS total_units_sold,
    ROUND(SUM(fact.sales_amount), 2) AS total_sales,
    ROUND(AVG(fact.sales_amount), 2) AS average_sales_per_transaction

FROM FactSales AS fact

INNER JOIN DimProduct AS product_dimension
    ON product_dimension.product_key = fact.product_key

GROUP BY product_dimension.brand

ORDER BY total_sales DESC;


/* ------------------------------------------------------------
   9. SALES BY STORE TYPE

   Examines performance across supermarkets, hypermarkets,
   convenience stores, and online stores.
   ------------------------------------------------------------ */

SELECT
    store_dimension.store_type,
    COUNT(*) AS transaction_count,
    SUM(fact.units_sold) AS total_units_sold,
    ROUND(SUM(fact.sales_amount), 2) AS total_sales,
    ROUND(AVG(fact.sales_amount), 2) AS average_sales_per_transaction

FROM FactSales AS fact

INNER JOIN DimStore AS store_dimension
    ON store_dimension.store_key = fact.store_key

GROUP BY store_dimension.store_type

ORDER BY total_sales DESC;

/* ------------------------------------------------------------
   10. SALES BY REGION

   Compares geographic regions by transaction count, units sold,
   total sales, and average transaction value.
   ------------------------------------------------------------ */

SELECT
    store_dimension.region,
    COUNT(*) AS transaction_count,
    SUM(fact.units_sold) AS total_units_sold,
    ROUND(SUM(fact.sales_amount), 2) AS total_sales,
    ROUND(AVG(fact.sales_amount), 2) AS average_sales_per_transaction

FROM FactSales AS fact

INNER JOIN DimStore AS store_dimension
    ON store_dimension.store_key = fact.store_key

GROUP BY store_dimension.region

ORDER BY total_sales DESC;


/* ------------------------------------------------------------
   11. TOP 10 CITIES

   Identifies the ten cities with the highest total sales.
   ------------------------------------------------------------ */
SELECT
    store_dimension.city,
    COUNT(*) AS transaction_count,
    SUM(fact.units_sold) AS total_units_sold,
    ROUND(SUM(fact.sales_amount), 2) AS total_sales

FROM FactSales AS fact

INNER JOIN DimStore AS store_dimension
    ON store_dimension.store_key = fact.store_key

GROUP BY store_dimension.city

ORDER BY total_sales DESC

LIMIT 10;

 /* ------------------------------------------------------------
   12. PROMOTION AND DISCOUNT PERFORMANCE

   Compares each promotion/discount combination according to
   transaction volume, units sold, total sales, and average sales
   per transaction.

   The combinations are preserved exactly as supplied by the
   synthetic source dataset.
   ------------------------------------------------------------ */

SELECT
    promotion_dimension.promotional_flag,
    promotion_dimension.discount_percent,
    COUNT(*) AS transaction_count,
    SUM(fact.units_sold) AS total_units_sold,
    ROUND(SUM(fact.sales_amount), 2) AS total_sales,
    ROUND(AVG(fact.sales_amount), 2) AS average_sales_per_transaction

FROM FactSales AS fact

INNER JOIN DimPromotion AS promotion_dimension
    ON promotion_dimension.promotion_key = fact.promotion_key

GROUP BY
    promotion_dimension.promotional_flag,
    promotion_dimension.discount_percent

ORDER BY
    promotion_dimension.promotional_flag,
    promotion_dimension.discount_percent;


/* ------------------------------------------------------------
   13. PROMOTED VS. NON-PROMOTED TRANSACTIONS

   Produces a simplified promotion comparison by combining all
   discount levels into promoted and non-promoted groups.
   ------------------------------------------------------------ */

SELECT
    CASE
        WHEN promotion_dimension.promotional_flag = TRUE
            THEN 'Promoted'
        ELSE 'Not Promoted'
    END AS promotion_status,

    COUNT(*) AS transaction_count,
    SUM(fact.units_sold) AS total_units_sold,
    ROUND(SUM(fact.sales_amount), 2) AS total_sales,
    ROUND(AVG(fact.units_sold), 2) AS average_units_per_transaction,
    ROUND(AVG(fact.sales_amount), 2) AS average_sales_per_transaction

FROM FactSales AS fact

INNER JOIN DimPromotion AS promotion_dimension
    ON promotion_dimension.promotion_key = fact.promotion_key

GROUP BY promotion_dimension.promotional_flag

ORDER BY total_sales DESC;
/* ------------------------------------------------------------
   14. HOLIDAY VS. NON-HOLIDAY PERFORMANCE

   Compares holiday and non-holiday transactions. Holiday status
   remains in FactSales because the source assigns it at the
   transaction level rather than consistently by date.
   ------------------------------------------------------------ */

SELECT
    CASE
        WHEN fact.holiday_flag = TRUE
            THEN 'Holiday'
        ELSE 'Non-Holiday'
    END AS holiday_status,

    COUNT(*) AS transaction_count,
    SUM(fact.units_sold) AS total_units_sold,
    ROUND(SUM(fact.sales_amount), 2) AS total_sales,
    ROUND(AVG(fact.sales_amount), 2) AS average_sales_per_transaction

FROM FactSales AS fact

GROUP BY fact.holiday_flag

ORDER BY total_sales DESC;

/* ------------------------------------------------------------
   15. DAY-OF-WEEK PERFORMANCE

   Determines how transaction volume, units sold, and sales vary
   across the days of the week.
   ------------------------------------------------------------ */

SELECT
    date_dimension.day_of_week,
    COUNT(*) AS transaction_count,
    SUM(fact.units_sold) AS total_units_sold,
    ROUND(SUM(fact.sales_amount), 2) AS total_sales,
    ROUND(AVG(fact.sales_amount), 2) AS average_sales_per_transaction

FROM FactSales AS fact

INNER JOIN DimDate AS date_dimension
    ON date_dimension.date_key = fact.date_key

GROUP BY date_dimension.day_of_week

ORDER BY
    CASE date_dimension.day_of_week
        WHEN 'Monday' THEN 1
        WHEN 'Tuesday' THEN 2
        WHEN 'Wednesday' THEN 3
        WHEN 'Thursday' THEN 4
        WHEN 'Friday' THEN 5
        WHEN 'Saturday' THEN 6
        WHEN 'Sunday' THEN 7
    END;

/* ------------------------------------------------------------
   16. WEEKEND VS. WEEKDAY PERFORMANCE

   Compares weekend activity with weekday activity using
   transaction count, units sold, sales, and average transaction
   value.
   ------------------------------------------------------------ */

SELECT
    CASE
        WHEN date_dimension.day_of_week IN ('Saturday', 'Sunday')
            THEN 'Weekend'
        ELSE 'Weekday'
    END AS day_group,

    COUNT(*) AS transaction_count,
    SUM(fact.units_sold) AS total_units_sold,
    ROUND(SUM(fact.sales_amount), 2) AS total_sales,
    ROUND(AVG(fact.sales_amount), 2) AS average_sales_per_transaction

FROM FactSales AS fact

INNER JOIN DimDate AS date_dimension
    ON date_dimension.date_key = fact.date_key

GROUP BY
    CASE
        WHEN date_dimension.day_of_week IN ('Saturday', 'Sunday')
            THEN 'Weekend'
        ELSE 'Weekday'
    END

ORDER BY day_group;

/* ------------------------------------------------------------
   17. INVENTORY AND SALES RELATIONSHIP

   Calculates the PostgreSQL correlation coefficient between
   inventory level and units sold, and between inventory level
   and sales amount.

   Values closer to 1 or -1 indicate stronger linear
   relationships. Values closer to 0 indicate weaker linear
   relationships.
   ------------------------------------------------------------ */

SELECT
    ROUND(
        CORR(
            fact.inventory_level::NUMERIC,
            fact.units_sold::NUMERIC
        )::NUMERIC,
        4
    ) AS inventory_units_correlation,

    ROUND(
        CORR(
            fact.inventory_level::NUMERIC,
            fact.sales_amount::NUMERIC
        )::NUMERIC,
        4
    ) AS inventory_sales_correlation

FROM FactSales AS fact;

/* ------------------------------------------------------------
   18. RETURNS SUMMARY

   Measures total returns and compares returns across the online
   and physical source feeds.
   ------------------------------------------------------------ */

SELECT
    fact.source_system,
    COUNT(*) AS transaction_count,
    SUM(fact.returns) AS total_returns,
    COUNT(*) FILTER (WHERE fact.returns > 0)
        AS transactions_with_returns,

    ROUND(
        100.0
        * COUNT(*) FILTER (WHERE fact.returns > 0)
        / COUNT(*),
        2
    ) AS percent_transactions_with_returns

FROM FactSales AS fact

GROUP BY fact.source_system

ORDER BY fact.source_system;

/* ------------------------------------------------------------
   19. FACT-TABLE DATA QUALITY SUMMARY

   Checks for zero or negative values in important fact measures.
   Constraints should prevent negative values, but zero values
   may still exist in the source.
   ------------------------------------------------------------ */

SELECT
    COUNT(*) FILTER (WHERE units_sold = 0)
        AS zero_unit_transactions,

    COUNT(*) FILTER (WHERE unit_price = 0)
        AS zero_price_transactions,

    COUNT(*) FILTER (WHERE sales_amount = 0)
        AS zero_sales_transactions,

    COUNT(*) FILTER (WHERE inventory_level = 0)
        AS zero_inventory_transactions,

    COUNT(*) FILTER (WHERE units_sold < 0)
        AS negative_unit_transactions,

    COUNT(*) FILTER (WHERE unit_price < 0)
        AS negative_price_transactions,

    COUNT(*) FILTER (WHERE sales_amount < 0)
        AS negative_sales_transactions,

    COUNT(*) FILTER (WHERE inventory_level < 0)
        AS negative_inventory_transactions

FROM FactSales;

/* ------------------------------------------------------------
   20. SALES-AMOUNT RECONCILIATION

   Compares the source-provided Sales_Amount with a calculated
   gross amount based on Units_Sold multiplied by Unit_Price.

   The difference can reflect discounts or synthetic source-data
   behavior. This query does not overwrite the supplied source
   value.
   ------------------------------------------------------------ */

SELECT
    ROUND(SUM(fact.sales_amount), 2)
        AS source_sales_amount,

    ROUND(SUM(fact.units_sold * fact.unit_price), 2)
        AS calculated_gross_amount,

    ROUND(
        SUM(fact.units_sold * fact.unit_price)
        - SUM(fact.sales_amount),
        2
    ) AS gross_minus_source_sales

FROM FactSales AS fact;

/* ============================================================
   EXPERIMENT 1A: JOIN APPROACH

   Calculates total sales by product category using an
   INNER JOIN between FactSales and DimProduct.

   This result will later be compared with an equivalent
   subquery approach.
   ============================================================ */

SELECT
    product_dimension.product_category,
    ROUND(SUM(fact.sales_amount), 2) AS total_sales

FROM FactSales AS fact

INNER JOIN DimProduct AS product_dimension
    ON product_dimension.product_key = fact.product_key

GROUP BY product_dimension.product_category

ORDER BY total_sales DESC;

/* ============================================================
   EXPERIMENT 1B: SUBQUERY APPROACH

   Calculates the same total sales by product category as
   Experiment 1A, but uses a correlated subquery rather than
   performing the aggregation through an explicit JOIN.

   The output should be identical to Experiment 1A.
   ============================================================ */

SELECT
    product.product_category,

    ROUND(
        (
            SELECT SUM(fact.sales_amount)
            FROM FactSales AS fact
            WHERE fact.product_key IN (
                SELECT matching_product.product_key
                FROM DimProduct AS matching_product
                WHERE matching_product.product_category =
                      product.product_category
            )
        ),
        2
    ) AS total_sales

FROM DimProduct AS product

GROUP BY product.product_category

ORDER BY total_sales DESC;

/* ============================================================
   EXPERIMENT 1C: JOIN EXECUTION PLAN

   Uses EXPLAIN ANALYZE to measure the actual execution behavior
   of the JOIN approach.
   ============================================================ */

EXPLAIN (ANALYZE, BUFFERS)

SELECT
    product_dimension.product_category,
    ROUND(SUM(fact.sales_amount), 2) AS total_sales

FROM FactSales AS fact

INNER JOIN DimProduct AS product_dimension
    ON product_dimension.product_key = fact.product_key

GROUP BY product_dimension.product_category

ORDER BY total_sales DESC;

/* ============================================================
   EXPERIMENT 1D: SUBQUERY EXECUTION PLAN

   Uses EXPLAIN ANALYZE to measure the actual execution behavior
   of the equivalent subquery approach.
   ============================================================ */

EXPLAIN (ANALYZE, BUFFERS)

SELECT
    product.product_category,

    ROUND(
        (
            SELECT SUM(fact.sales_amount)
            FROM FactSales AS fact
            WHERE fact.product_key IN (
                SELECT matching_product.product_key
                FROM DimProduct AS matching_product
                WHERE matching_product.product_category =
                      product.product_category
            )
        ),
        2
    ) AS total_sales

FROM DimProduct AS product

GROUP BY product.product_category

ORDER BY total_sales DESC;

/* ============================================================
   EXPERIMENT 2A: CURRENT INDEXED PERFORMANCE

   Measures how PostgreSQL executes a filter on source_system
   with the existing idx_factsales_source_system index available.

   EXPLAIN ANALYZE reports the actual execution plan and timing.
   ============================================================ */

EXPLAIN (ANALYZE, BUFFERS)

SELECT
    source_system,
    COUNT(*) AS transaction_count,
    ROUND(SUM(sales_amount), 2) AS total_sales

FROM FactSales

WHERE source_system = 'KAGGLE_ONLINE'

GROUP BY source_system;

/* ============================================================
   EXPERIMENT 2B: FORCED SEQUENTIAL-SCAN COMPARISON

   Temporarily disables index and bitmap scans so PostgreSQL
   must evaluate the same query using a sequential scan.
   ============================================================ */

BEGIN;

SET LOCAL enable_indexscan = off;
SET LOCAL enable_bitmapscan = off;

EXPLAIN (ANALYZE, BUFFERS)

SELECT
    source_system,
    COUNT(*) AS transaction_count,
    ROUND(SUM(sales_amount), 2) AS total_sales

FROM FactSales

WHERE source_system = 'KAGGLE_ONLINE'

GROUP BY source_system;

/* ------------------------------------------------------------
   END OF EXPERIMENT 2B
   ------------------------------------------------------------ 
   The sequential-scan experiment temporarily disabled index
   and bitmap scans using SET LOCAL inside a transaction.

   ROLLBACK ends that test transaction and restores PostgreSQL's
   normal planner settings. It does not delete the existing
   index or undo any warehouse data because the transaction
   contained only temporary planner-setting changes and the
   read-only EXPLAIN ANALYZE test.
   ------------------------------------------------------------ */

ROLLBACK;