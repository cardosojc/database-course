# Week 19: Column-Store Databases

## Learning Objectives
By the end of this week, you will:
- Understand columnar storage architecture and advantages
- Master analytical query optimization techniques
- Learn data compression methods for columnar data
- Implement efficient OLAP queries and aggregations
- Understand vectorized query execution
- Design star and snowflake schemas for analytics
- Optimize data layouts for analytical workloads

## Learning Materials

### 📖 Reading Materials
1. **Columnar Storage Fundamentals**
   - [Column-Oriented DBMS](https://en.wikipedia.org/wiki/Column-oriented_DBMS)
   - [Columnar Database Architecture](https://www.vertica.com/blog/what-is-a-columnar-database/)

2. **OLAP and Analytics**
   - [OLAP Operations](https://www.ibm.com/topics/olap)
   - [Star Schema Design](https://www.kimballgroup.com/data-warehouse-business-intelligence-resources/kimball-techniques/dimensional-modeling-techniques/)

3. **Compression Techniques**
   - [Column Compression](https://docs.aws.amazon.com/redshift/latest/dg/c_Compression_encodings.html)
   - [Run-Length Encoding](https://en.wikipedia.org/wiki/Run-length_encoding)

### 🎥 Video Resources
- [Column Store Databases Explained](https://www.youtube.com/watch?v=Vw1fCeD06YI)
- [OLAP vs OLTP](https://www.youtube.com/watch?v=iw-5kFzIdgY)

## Core Concepts

### Row-Store vs Column-Store

#### Row-Store (OLTP)
- **Storage**: Stores entire row together
- **Best For**: Transactional workloads, point queries
- **Read**: Fast for single row access
- **Write**: Efficient for insert/update
- **Compression**: Limited compression opportunities

#### Column-Store (OLAP)
- **Storage**: Stores column values together
- **Best For**: Analytical queries, aggregations
- **Read**: Fast for column scans
- **Write**: Slower for individual rows
- **Compression**: Excellent compression ratios

### Columnar Advantages

#### 1. I/O Efficiency
- Read only needed columns
- Skip irrelevant data
- Better cache utilization

#### 2. Compression
- Similar values stored together
- Run-length encoding
- Dictionary encoding
- Bit-packing

#### 3. Vectorized Execution
- Process multiple values at once
- SIMD operations
- Better CPU utilization

#### 4. Late Materialization
- Defer tuple reconstruction
- Process compressed data
- Reduce memory bandwidth

### OLAP Operations

#### Slice
- Filter on one dimension
- SELECT * WHERE country = 'USA'

#### Dice
- Filter on multiple dimensions
- SELECT * WHERE country = 'USA' AND year = 2024

#### Roll-Up
- Aggregate along dimension
- GROUP BY year (from daily data)

#### Drill-Down
- Opposite of roll-up
- More granular view

#### Pivot
- Rotate data dimensions
- Transform rows to columns

## Hands-on Exercises

### Exercise 1: Columnar Storage Simulation
```sql
-- Create fact table for sales data
CREATE TABLE sales_fact (
    sale_id BIGSERIAL PRIMARY KEY,
    sale_date DATE NOT NULL,
    product_id INTEGER NOT NULL,
    store_id INTEGER NOT NULL,
    customer_id INTEGER NOT NULL,
    quantity INTEGER NOT NULL,
    unit_price NUMERIC(10, 2) NOT NULL,
    discount_percent NUMERIC(5, 2) DEFAULT 0,
    total_amount NUMERIC(12, 2) NOT NULL
);

-- Create dimension tables
CREATE TABLE dim_products (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(200),
    category VARCHAR(100),
    subcategory VARCHAR(100),
    brand VARCHAR(100),
    unit_cost NUMERIC(10, 2)
);

CREATE TABLE dim_stores (
    store_id SERIAL PRIMARY KEY,
    store_name VARCHAR(100),
    city VARCHAR(100),
    state VARCHAR(50),
    region VARCHAR(50),
    country VARCHAR(50)
);

CREATE TABLE dim_customers (
    customer_id SERIAL PRIMARY KEY,
    customer_name VARCHAR(200),
    email VARCHAR(200),
    city VARCHAR(100),
    state VARCHAR(50),
    customer_segment VARCHAR(50)
);

CREATE TABLE dim_date (
    date_id SERIAL PRIMARY KEY,
    date_value DATE UNIQUE NOT NULL,
    day_of_week INTEGER,
    day_name VARCHAR(20),
    month INTEGER,
    month_name VARCHAR(20),
    quarter INTEGER,
    year INTEGER,
    is_weekend BOOLEAN,
    is_holiday BOOLEAN
);

-- Populate dimension tables
INSERT INTO dim_products (product_name, category, subcategory, brand, unit_cost)
SELECT
    'Product ' || n,
    CASE (n % 5)
        WHEN 0 THEN 'Electronics'
        WHEN 1 THEN 'Clothing'
        WHEN 2 THEN 'Home'
        WHEN 3 THEN 'Sports'
        ELSE 'Books'
    END,
    'Subcat ' || (n % 10),
    'Brand ' || (n % 20),
    (random() * 100 + 10)::NUMERIC(10, 2)
FROM generate_series(1, 1000) n;

INSERT INTO dim_stores (store_name, city, state, region, country)
SELECT
    'Store ' || n,
    'City ' || (n % 50),
    'State ' || (n % 10),
    CASE (n % 4)
        WHEN 0 THEN 'North'
        WHEN 1 THEN 'South'
        WHEN 2 THEN 'East'
        ELSE 'West'
    END,
    'USA'
FROM generate_series(1, 100) n;

INSERT INTO dim_customers (customer_name, email, city, state, customer_segment)
SELECT
    'Customer ' || n,
    'customer' || n || '@example.com',
    'City ' || (n % 100),
    'State ' || (n % 10),
    CASE (n % 3)
        WHEN 0 THEN 'Premium'
        WHEN 1 THEN 'Regular'
        ELSE 'Budget'
    END
FROM generate_series(1, 10000) n;

-- Populate date dimension
INSERT INTO dim_date (date_value, day_of_week, day_name, month, month_name, quarter, year, is_weekend, is_holiday)
SELECT
    date_value,
    EXTRACT(DOW FROM date_value)::INTEGER,
    TO_CHAR(date_value, 'Day'),
    EXTRACT(MONTH FROM date_value)::INTEGER,
    TO_CHAR(date_value, 'Month'),
    EXTRACT(QUARTER FROM date_value)::INTEGER,
    EXTRACT(YEAR FROM date_value)::INTEGER,
    EXTRACT(DOW FROM date_value) IN (0, 6),
    FALSE  -- Simplified
FROM generate_series('2022-01-01'::DATE, '2024-12-31'::DATE, '1 day'::INTERVAL) date_value;

-- Populate fact table with sample sales data
INSERT INTO sales_fact (sale_date, product_id, store_id, customer_id, quantity, unit_price, discount_percent, total_amount)
SELECT
    date_value,
    (random() * 999 + 1)::INTEGER,
    (random() * 99 + 1)::INTEGER,
    (random() * 9999 + 1)::INTEGER,
    (random() * 10 + 1)::INTEGER,
    (random() * 500 + 10)::NUMERIC(10, 2),
    (random() * 30)::NUMERIC(5, 2),
    0  -- Will calculate
FROM dim_date
CROSS JOIN generate_series(1, 10);  -- 10 sales per day

-- Update total_amount
UPDATE sales_fact
SET total_amount = quantity * unit_price * (1 - discount_percent / 100);

-- Create indexes for analytical queries
CREATE INDEX idx_sales_fact_date ON sales_fact(sale_date);
CREATE INDEX idx_sales_fact_product ON sales_fact(product_id);
CREATE INDEX idx_sales_fact_store ON sales_fact(store_id);
CREATE INDEX idx_sales_fact_customer ON sales_fact(customer_id);

-- Analyze tables
ANALYZE sales_fact;
ANALYZE dim_products;
ANALYZE dim_stores;
ANALYZE dim_customers;
ANALYZE dim_date;
```

### Exercise 2: OLAP Query Patterns
```sql
-- 1. SLICE: Filter by single dimension (year 2024)
SELECT
    d.month_name,
    COUNT(*) AS sale_count,
    SUM(sf.total_amount) AS total_revenue,
    ROUND(AVG(sf.total_amount), 2) AS avg_sale
FROM sales_fact sf
JOIN dim_date d ON sf.sale_date = d.date_value
WHERE d.year = 2024
GROUP BY d.month_name, d.month
ORDER BY d.month;

-- 2. DICE: Multi-dimensional filter
SELECT
    p.category,
    s.region,
    COUNT(*) AS sale_count,
    SUM(sf.total_amount) AS total_revenue
FROM sales_fact sf
JOIN dim_products p ON sf.product_id = p.product_id
JOIN dim_stores s ON sf.store_id = s.store_id
JOIN dim_date d ON sf.sale_date = d.date_value
WHERE d.year = 2024
  AND s.country = 'USA'
  AND p.category IN ('Electronics', 'Clothing')
GROUP BY p.category, s.region
ORDER BY total_revenue DESC;

-- 3. ROLL-UP: Aggregate to higher level (daily to monthly)
SELECT
    d.year,
    d.quarter,
    COUNT(*) AS sale_count,
    SUM(sf.total_amount) AS total_revenue,
    ROUND(AVG(sf.total_amount), 2) AS avg_sale
FROM sales_fact sf
JOIN dim_date d ON sf.sale_date = d.date_value
GROUP BY d.year, d.quarter
ORDER BY d.year, d.quarter;

-- 4. DRILL-DOWN: More granular view (yearly to monthly to daily)
SELECT
    d.year,
    d.month,
    d.date_value,
    COUNT(*) AS sale_count,
    SUM(sf.total_amount) AS total_revenue
FROM sales_fact sf
JOIN dim_date d ON sf.sale_date = d.date_value
WHERE d.year = 2024 AND d.month = 1
GROUP BY d.year, d.month, d.date_value
ORDER BY d.date_value;

-- 5. PIVOT: Category by region
SELECT
    p.category,
    SUM(CASE WHEN s.region = 'North' THEN sf.total_amount ELSE 0 END) AS north_revenue,
    SUM(CASE WHEN s.region = 'South' THEN sf.total_amount ELSE 0 END) AS south_revenue,
    SUM(CASE WHEN s.region = 'East' THEN sf.total_amount ELSE 0 END) AS east_revenue,
    SUM(CASE WHEN s.region = 'West' THEN sf.total_amount ELSE 0 END) AS west_revenue,
    SUM(sf.total_amount) AS total_revenue
FROM sales_fact sf
JOIN dim_products p ON sf.product_id = p.product_id
JOIN dim_stores s ON sf.store_id = s.store_id
GROUP BY p.category
ORDER BY total_revenue DESC;

-- 6. CUBE: Multi-dimensional aggregation
SELECT
    COALESCE(p.category, 'ALL') AS category,
    COALESCE(s.region, 'ALL') AS region,
    COALESCE(d.year::TEXT, 'ALL') AS year,
    SUM(sf.total_amount) AS total_revenue
FROM sales_fact sf
JOIN dim_products p ON sf.product_id = p.product_id
JOIN dim_stores s ON sf.store_id = s.store_id
JOIN dim_date d ON sf.sale_date = d.date_value
GROUP BY CUBE(p.category, s.region, d.year)
ORDER BY category, region, year;
```

### Exercise 3: Analytical Window Functions
```sql
-- Running totals and moving averages
SELECT
    sale_date,
    total_amount,
    SUM(total_amount) OVER (
        ORDER BY sale_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS running_total,
    ROUND(AVG(total_amount) OVER (
        ORDER BY sale_date
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ), 2) AS moving_avg_7day
FROM (
    SELECT
        sale_date,
        SUM(total_amount) AS total_amount
    FROM sales_fact
    WHERE sale_date >= '2024-01-01'
    GROUP BY sale_date
) daily_sales
ORDER BY sale_date;

-- Rank products by revenue
SELECT
    p.category,
    p.product_name,
    SUM(sf.total_amount) AS total_revenue,
    RANK() OVER (PARTITION BY p.category ORDER BY SUM(sf.total_amount) DESC) AS category_rank,
    PERCENT_RANK() OVER (ORDER BY SUM(sf.total_amount) DESC) AS overall_percentile
FROM sales_fact sf
JOIN dim_products p ON sf.product_id = p.product_id
WHERE sf.sale_date >= '2024-01-01'
GROUP BY p.category, p.product_name, p.product_id
ORDER BY total_revenue DESC
LIMIT 50;

-- Year-over-year comparison
WITH monthly_sales AS (
    SELECT
        d.year,
        d.month,
        SUM(sf.total_amount) AS monthly_revenue
    FROM sales_fact sf
    JOIN dim_date d ON sf.sale_date = d.date_value
    GROUP BY d.year, d.month
)
SELECT
    year,
    month,
    monthly_revenue,
    LAG(monthly_revenue, 12) OVER (ORDER BY year, month) AS prev_year_revenue,
    ROUND(
        (monthly_revenue - LAG(monthly_revenue, 12) OVER (ORDER BY year, month)) /
        NULLIF(LAG(monthly_revenue, 12) OVER (ORDER BY year, month), 0) * 100,
        2
    ) AS yoy_growth_percent
FROM monthly_sales
ORDER BY year, month;

-- Cohort analysis
SELECT
    first_purchase_month,
    months_since_first,
    COUNT(DISTINCT customer_id) AS customers,
    SUM(total_amount) AS revenue,
    ROUND(AVG(total_amount), 2) AS avg_revenue_per_customer
FROM (
    SELECT
        sf.customer_id,
        DATE_TRUNC('month', MIN(sf.sale_date) OVER (PARTITION BY sf.customer_id)) AS first_purchase_month,
        DATE_TRUNC('month', sf.sale_date) AS purchase_month,
        EXTRACT(YEAR FROM AGE(DATE_TRUNC('month', sf.sale_date),
                             DATE_TRUNC('month', MIN(sf.sale_date) OVER (PARTITION BY sf.customer_id)))) * 12 +
        EXTRACT(MONTH FROM AGE(DATE_TRUNC('month', sf.sale_date),
                              DATE_TRUNC('month', MIN(sf.sale_date) OVER (PARTITION BY sf.customer_id)))) AS months_since_first,
        sf.total_amount
    FROM sales_fact sf
) cohort_data
WHERE first_purchase_month >= '2024-01-01'
GROUP BY first_purchase_month, months_since_first
ORDER BY first_purchase_month, months_since_first;
```

### Exercise 4: Materialized Views for Analytics
```sql
-- Create materialized view for daily sales summary
CREATE MATERIALIZED VIEW mv_daily_sales_summary AS
SELECT
    sf.sale_date,
    p.category,
    p.subcategory,
    s.region,
    s.state,
    COUNT(*) AS sale_count,
    SUM(sf.quantity) AS total_quantity,
    SUM(sf.total_amount) AS total_revenue,
    ROUND(AVG(sf.total_amount), 2) AS avg_sale_amount,
    COUNT(DISTINCT sf.customer_id) AS unique_customers
FROM sales_fact sf
JOIN dim_products p ON sf.product_id = p.product_id
JOIN dim_stores s ON sf.store_id = s.store_id
GROUP BY sf.sale_date, p.category, p.subcategory, s.region, s.state;

-- Create indexes on materialized view
CREATE INDEX idx_mv_daily_sales_date ON mv_daily_sales_summary(sale_date);
CREATE INDEX idx_mv_daily_sales_category ON mv_daily_sales_summary(category);
CREATE INDEX idx_mv_daily_sales_region ON mv_daily_sales_summary(region);

-- Query materialized view (much faster)
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    category,
    SUM(total_revenue) AS total_revenue,
    SUM(sale_count) AS total_sales
FROM mv_daily_sales_summary
WHERE sale_date >= '2024-01-01'
GROUP BY category
ORDER BY total_revenue DESC;

-- Create product performance summary
CREATE MATERIALIZED VIEW mv_product_performance AS
SELECT
    p.product_id,
    p.product_name,
    p.category,
    p.brand,
    COUNT(DISTINCT sf.sale_date) AS days_sold,
    COUNT(*) AS total_sales,
    SUM(sf.quantity) AS total_quantity_sold,
    SUM(sf.total_amount) AS total_revenue,
    ROUND(AVG(sf.total_amount), 2) AS avg_sale_amount,
    MAX(sf.sale_date) AS last_sale_date
FROM sales_fact sf
JOIN dim_products p ON sf.product_id = p.product_id
GROUP BY p.product_id, p.product_name, p.category, p.brand;

-- Refresh materialized views
REFRESH MATERIALIZED VIEW CONCURRENTLY mv_daily_sales_summary;
REFRESH MATERIALIZED VIEW CONCURRENTLY mv_product_performance;

-- Create incremental refresh function
CREATE OR REPLACE FUNCTION refresh_daily_summary()
RETURNS VOID AS $$
BEGIN
    -- Delete today's data
    DELETE FROM mv_daily_sales_summary
    WHERE sale_date >= CURRENT_DATE;

    -- Insert updated data
    INSERT INTO mv_daily_sales_summary
    SELECT
        sf.sale_date,
        p.category,
        p.subcategory,
        s.region,
        s.state,
        COUNT(*) AS sale_count,
        SUM(sf.quantity) AS total_quantity,
        SUM(sf.total_amount) AS total_revenue,
        ROUND(AVG(sf.total_amount), 2) AS avg_sale_amount,
        COUNT(DISTINCT sf.customer_id) AS unique_customers
    FROM sales_fact sf
    JOIN dim_products p ON sf.product_id = p.product_id
    JOIN dim_stores s ON sf.store_id = s.store_id
    WHERE sf.sale_date >= CURRENT_DATE
    GROUP BY sf.sale_date, p.category, p.subcategory, s.region, s.state;
END;
$$ LANGUAGE plpgsql;
```

### Exercise 5: Columnar Compression Simulation
```sql
-- Dictionary encoding simulation
CREATE TABLE column_dictionary (
    column_name VARCHAR(100),
    dict_key INTEGER,
    dict_value TEXT,
    PRIMARY KEY (column_name, dict_key)
);

CREATE TABLE column_encoded_data (
    row_id BIGINT,
    column_name VARCHAR(100),
    encoded_value INTEGER,
    PRIMARY KEY (row_id, column_name)
);

-- Function to encode column
CREATE OR REPLACE FUNCTION encode_column(
    p_table_name TEXT,
    p_column_name TEXT
)
RETURNS TABLE(
    original_size BIGINT,
    encoded_size BIGINT,
    compression_ratio NUMERIC
) AS $$
DECLARE
    dict_count INTEGER;
    row_count BIGINT;
BEGIN
    -- Clear previous encoding
    DELETE FROM column_dictionary WHERE column_name = p_column_name;
    DELETE FROM column_encoded_data WHERE column_name = p_column_name;

    -- Build dictionary
    EXECUTE format('
        INSERT INTO column_dictionary (column_name, dict_key, dict_value)
        SELECT %L, ROW_NUMBER() OVER (), value
        FROM (SELECT DISTINCT %I::TEXT AS value FROM %I) distinct_values
    ', p_column_name, p_column_name, p_table_name);

    -- Encode data
    EXECUTE format('
        INSERT INTO column_encoded_data (row_id, column_name, encoded_value)
        SELECT
            t.sale_id,
            %L,
            d.dict_key
        FROM %I t
        JOIN column_dictionary d ON d.dict_value = t.%I::TEXT AND d.column_name = %L
    ', p_column_name, p_table_name, p_column_name, p_column_name);

    -- Calculate compression statistics
    SELECT COUNT(*) INTO dict_count FROM column_dictionary WHERE column_name = p_column_name;
    SELECT COUNT(*) INTO row_count FROM column_encoded_data WHERE column_name = p_column_name;

    RETURN QUERY
    SELECT
        row_count * 100::BIGINT AS original_size,  -- Assume 100 bytes per value
        (dict_count * 100 + row_count * 4)::BIGINT AS encoded_size,  -- dict + 4 bytes per row
        ROUND((row_count * 100.0) / NULLIF(dict_count * 100 + row_count * 4, 0), 2) AS compression_ratio;
END;
$$ LANGUAGE plpgsql;

-- Test encoding
SELECT * FROM encode_column('sales_fact', 'product_id');

-- Run-length encoding simulation
CREATE OR REPLACE FUNCTION analyze_run_length_potential(
    p_table_name TEXT,
    p_column_name TEXT,
    p_order_column TEXT
)
RETURNS TABLE(
    total_values BIGINT,
    distinct_values BIGINT,
    run_count BIGINT,
    avg_run_length NUMERIC,
    potential_compression NUMERIC
) AS $$
BEGIN
    RETURN QUERY EXECUTE format('
        WITH ordered_data AS (
            SELECT %I AS value, ROW_NUMBER() OVER (ORDER BY %I) AS rn
            FROM %I
        ),
        runs AS (
            SELECT
                value,
                COUNT(*) AS run_length
            FROM (
                SELECT
                    value,
                    rn - ROW_NUMBER() OVER (PARTITION BY value ORDER BY rn) AS grp
                FROM ordered_data
            ) grouped
            GROUP BY value, grp
        )
        SELECT
            (SELECT COUNT(*) FROM %I)::BIGINT AS total_values,
            (SELECT COUNT(DISTINCT %I) FROM %I)::BIGINT AS distinct_values,
            COUNT(*)::BIGINT AS run_count,
            ROUND(AVG(run_length), 2) AS avg_run_length,
            ROUND(100.0 - (COUNT(*)::NUMERIC / (SELECT COUNT(*) FROM %I) * 100), 2) AS potential_compression
        FROM runs
    ', p_column_name, p_order_column, p_table_name,
       p_table_name, p_column_name, p_table_name, p_table_name);
END;
$$ LANGUAGE plpgsql;

-- Analyze run-length encoding potential
SELECT * FROM analyze_run_length_potential('sales_fact', 'store_id', 'sale_date');
SELECT * FROM analyze_run_length_potential('sales_fact', 'product_id', 'sale_date');
```

## Weekly Project: Analytical Data Warehouse

Build a complete analytical data warehouse:

1. **Star Schema Design**: Fact and dimension tables
2. **ETL Pipeline**: Data loading and transformation
3. **OLAP Operations**: Slice, dice, roll-up, drill-down
4. **Performance Optimization**: Materialized views, indexes
5. **Reporting Dashboard**: Pre-aggregated metrics

### Project Features
- Multi-dimensional analysis
- Time-series trending
- Cohort analysis
- Product and customer segmentation
- Performance optimization

## Advanced Topics

### Bitmap Indexes
- Efficient for low-cardinality columns
- Fast AND/OR/NOT operations
- Excellent for data warehouses

### Partition Pruning
- Skip irrelevant partitions
- Date-based partitioning
- Significant I/O reduction

### Parallel Query Execution
- Distribute work across cores
- Partition-wise joins
- Aggregate pushdown

## Best Practices

### 1. Design Star Schema Properly
- Keep fact table narrow
- Denormalize dimensions when appropriate
- Use surrogate keys
- Separate slowly changing dimensions

### 2. Optimize for Read Performance
- Create appropriate indexes
- Use materialized views for common queries
- Partition large tables
- Collect statistics regularly

### 3. Choose Right Data Types
- Use smallest appropriate type
- Consider compression
- Avoid variable-length when fixed works
- Use INTEGER for codes/categories

### 4. Implement Efficient ETL
- Batch load data
- Use COPY for bulk loads
- Update incrementally when possible
- Schedule during low-usage periods

### 5. Monitor and Maintain
- Track query performance
- Monitor table bloat
- Vacuum and analyze regularly
- Review and update materialized views

## Self-Assessment

### Quiz Questions
1. What are the main advantages of columnar storage?
2. How does dictionary encoding work?
3. What's the difference between OLTP and OLAP?
4. What is a star schema?
5. How do materialized views improve query performance?

### Practical Exercises
1. Design a star schema for e-commerce analytics
2. Implement OLAP operations (slice, dice, roll-up)
3. Create materialized views for common queries
4. Analyze compression potential for columns
5. Build a cohort analysis query

### Reflection Questions
- When should you use columnar vs row storage?
- How do you balance normalization with query performance?
- What are the trade-offs of materialized views?

## Next Week Preview
Week 20 will cover stream processing and real-time analytics, exploring event-driven architectures and real-time data pipelines.

## Additional Resources
- [Columnar Database Internals](https://www.vertica.com/blog/understanding-columnar-databases/)
- [Kimball Dimensional Modeling](https://www.kimballgroup.com/)
- [Apache Parquet Format](https://parquet.apache.org/docs/)

## FAQ
**Q: When should I use columnar storage?**
A: For analytical workloads with complex aggregations, few writes, and queries that scan many rows but few columns.

**Q: Can I have transactions in column stores?**
A: Column stores typically sacrifice some transaction capabilities for analytical performance, though modern databases support both.

**Q: How much compression can I expect?**
A: Typically 10:1 to 100:1 depending on data characteristics, with 20:1 being common for typical analytical data.

**Q: Should I denormalize my star schema?**
A: Denormalize dimensions for query performance, but keep fact tables normalized. Balance read performance with maintenance complexity.
