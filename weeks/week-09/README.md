# Week 9: Query Processing and Optimization

## Learning Objectives
By the end of this week, you will:
- Understand the query processing pipeline
- Master query parsing, optimization, and execution stages
- Learn about query plans and execution strategies
- Analyze and interpret EXPLAIN output
- Optimize queries using various techniques
- Understand cost-based vs rule-based optimization

## Learning Materials

### 📖 Reading Materials
1. **Query Processing Fundamentals**
   - [PostgreSQL Query Processing](https://www.postgresql.org/docs/current/query-path.html)
   - [Query Optimization Overview](https://www.databricks.com/glossary/query-optimization)

2. **Query Execution Plans**
   - [Understanding EXPLAIN](https://www.postgresql.org/docs/current/using-explain.html)
   - [Reading Execution Plans](https://www.depesz.com/2013/04/16/explaining-the-unexplainable/)

3. **Optimization Techniques**
   - [Query Optimization Techniques](https://www.postgresql.org/docs/current/planner-optimizer.html)
   - [Cost-Based Optimization](https://www.postgresql.org/docs/current/runtime-config-query.html)

### 🎥 Video Resources
- [Query Processing Pipeline](https://www.youtube.com/watch?v=BHwzDmr6d7s)
- [Query Optimization Explained](https://www.youtube.com/watch?v=XQX5P1vvhcY)

## Core Concepts

### Query Processing Pipeline

#### 1. Parsing
- **Lexical Analysis**: Break query into tokens
- **Syntax Analysis**: Validate SQL syntax
- **Semantic Analysis**: Verify table/column existence
- **Parse Tree**: Create internal representation

#### 2. Rewriting
- **View Expansion**: Replace views with underlying queries
- **Rule Application**: Apply database rules
- **Simplification**: Optimize query structure

#### 3. Optimization
- **Plan Generation**: Create possible execution plans
- **Cost Estimation**: Estimate cost for each plan
- **Plan Selection**: Choose lowest-cost plan

#### 4. Execution
- **Executor**: Execute the selected plan
- **Data Retrieval**: Fetch data from storage
- **Result Formation**: Format and return results

### Query Optimization Strategies

#### Join Algorithms
1. **Nested Loop Join**: Simple but can be slow
2. **Hash Join**: Efficient for equality joins
3. **Merge Join**: Efficient for sorted data

#### Access Methods
1. **Sequential Scan**: Read entire table
2. **Index Scan**: Use index to find rows
3. **Index-Only Scan**: Get all data from index
4. **Bitmap Scan**: Combine multiple indexes

## Hands-on Exercises

### Exercise 1: Query Parsing and Analysis
```sql
-- Enable query logging
SET log_statement = 'all';
SET log_min_duration_statement = 0;

-- Create test tables
CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    email VARCHAR(100),
    country VARCHAR(50),
    registration_date DATE
);

CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    customer_id INTEGER REFERENCES customers(customer_id),
    order_date DATE,
    total_amount DECIMAL(10, 2),
    status VARCHAR(20)
);

CREATE TABLE order_items (
    item_id SERIAL PRIMARY KEY,
    order_id INTEGER REFERENCES orders(order_id),
    product_id INTEGER,
    quantity INTEGER,
    price DECIMAL(10, 2)
);

-- Insert sample data
INSERT INTO customers (first_name, last_name, email, country, registration_date)
SELECT
    'First' || generate_series,
    'Last' || generate_series,
    'user' || generate_series || '@example.com',
    CASE (random() * 5)::INTEGER
        WHEN 0 THEN 'USA'
        WHEN 1 THEN 'UK'
        WHEN 2 THEN 'Canada'
        WHEN 3 THEN 'Australia'
        ELSE 'Germany'
    END,
    CURRENT_DATE - (random() * 1000)::INTEGER
FROM generate_series(1, 10000);

INSERT INTO orders (customer_id, order_date, total_amount, status)
SELECT
    (random() * 9999)::INTEGER + 1,
    CURRENT_DATE - (random() * 365)::INTEGER,
    (random() * 1000)::DECIMAL(10, 2),
    CASE (random() * 3)::INTEGER
        WHEN 0 THEN 'completed'
        WHEN 1 THEN 'pending'
        ELSE 'cancelled'
    END
FROM generate_series(1, 50000);

INSERT INTO order_items (order_id, product_id, quantity, price)
SELECT
    (random() * 49999)::INTEGER + 1,
    (random() * 1000)::INTEGER + 1,
    (random() * 10)::INTEGER + 1,
    (random() * 100)::DECIMAL(10, 2)
FROM generate_series(1, 100000);

-- Analyze tables
ANALYZE customers;
ANALYZE orders;
ANALYZE order_items;
```

### Exercise 2: Understanding EXPLAIN Output
```sql
-- Basic EXPLAIN
EXPLAIN
SELECT * FROM customers WHERE country = 'USA';

-- EXPLAIN ANALYZE (actually executes query)
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT * FROM customers WHERE country = 'USA';

-- Complex query analysis
EXPLAIN (ANALYZE, BUFFERS, COSTS, TIMING)
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    COUNT(o.order_id) as order_count,
    SUM(o.total_amount) as total_spent
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE c.country = 'USA'
  AND c.registration_date >= '2023-01-01'
GROUP BY c.customer_id, c.first_name, c.last_name
HAVING COUNT(o.order_id) > 5
ORDER BY total_spent DESC
LIMIT 100;

-- Compare with and without index
CREATE INDEX idx_customers_country ON customers(country);
CREATE INDEX idx_customers_reg_date ON customers(registration_date);
CREATE INDEX idx_orders_customer_id ON orders(customer_id);

-- Re-run EXPLAIN to see difference
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM customers WHERE country = 'USA';
```

### Exercise 3: Join Optimization
```sql
-- Nested Loop Join (force it)
SET enable_hashjoin = off;
SET enable_mergejoin = off;

EXPLAIN (ANALYZE, BUFFERS)
SELECT c.first_name, c.last_name, o.order_id, o.total_amount
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
WHERE c.country = 'USA'
LIMIT 1000;

-- Hash Join
SET enable_hashjoin = on;
SET enable_mergejoin = off;
SET enable_nestloop = off;

EXPLAIN (ANALYZE, BUFFERS)
SELECT c.first_name, c.last_name, o.order_id, o.total_amount
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
WHERE c.country = 'USA'
LIMIT 1000;

-- Merge Join
SET enable_hashjoin = off;
SET enable_mergejoin = on;
SET enable_nestloop = off;

-- Create sorted data for merge join
CREATE INDEX idx_customers_id_sorted ON customers(customer_id);
CREATE INDEX idx_orders_customer_id_sorted ON orders(customer_id);

EXPLAIN (ANALYZE, BUFFERS)
SELECT c.first_name, c.last_name, o.order_id, o.total_amount
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
WHERE c.country = 'USA'
LIMIT 1000;

-- Reset settings
RESET enable_hashjoin;
RESET enable_mergejoin;
RESET enable_nestloop;
```

### Exercise 4: Subquery Optimization
```sql
-- Correlated subquery (slow)
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    (SELECT COUNT(*) FROM orders o WHERE o.customer_id = c.customer_id) as order_count
FROM customers c
WHERE c.country = 'USA';

-- Optimized with JOIN
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    COUNT(o.order_id) as order_count
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE c.country = 'USA'
GROUP BY c.customer_id, c.first_name, c.last_name;

-- Subquery with EXISTS
EXPLAIN (ANALYZE, BUFFERS)
SELECT c.*
FROM customers c
WHERE EXISTS (
    SELECT 1
    FROM orders o
    WHERE o.customer_id = c.customer_id
      AND o.status = 'completed'
);

-- Optimized with JOIN
EXPLAIN (ANALYZE, BUFFERS)
SELECT DISTINCT c.*
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
WHERE o.status = 'completed';
```

### Exercise 5: CTE vs Subquery Optimization
```sql
-- CTE (Common Table Expression)
EXPLAIN (ANALYZE, BUFFERS)
WITH high_value_customers AS (
    SELECT customer_id, SUM(total_amount) as total_spent
    FROM orders
    WHERE status = 'completed'
    GROUP BY customer_id
    HAVING SUM(total_amount) > 1000
)
SELECT c.*, hvc.total_spent
FROM customers c
JOIN high_value_customers hvc ON c.customer_id = hvc.customer_id
WHERE c.country = 'USA';

-- Materialized CTE (force materialization)
EXPLAIN (ANALYZE, BUFFERS)
WITH high_value_customers AS MATERIALIZED (
    SELECT customer_id, SUM(total_amount) as total_spent
    FROM orders
    WHERE status = 'completed'
    GROUP BY customer_id
    HAVING SUM(total_amount) > 1000
)
SELECT c.*, hvc.total_spent
FROM customers c
JOIN high_value_customers hvc ON c.customer_id = hvc.customer_id
WHERE c.country = 'USA';

-- Inline subquery
EXPLAIN (ANALYZE, BUFFERS)
SELECT c.*, subq.total_spent
FROM customers c
JOIN (
    SELECT customer_id, SUM(total_amount) as total_spent
    FROM orders
    WHERE status = 'completed'
    GROUP BY customer_id
    HAVING SUM(total_amount) > 1000
) subq ON c.customer_id = subq.customer_id
WHERE c.country = 'USA';
```

## Weekly Project: Query Optimizer Analyzer

Build a comprehensive query analysis tool:

1. **Query Parser**: Parse and analyze SQL queries
2. **Plan Analyzer**: Extract and visualize execution plans
3. **Optimization Suggestions**: Recommend query improvements
4. **Performance Comparison**: Compare before/after optimization

### Project Requirements
```sql
-- Create a view to track slow queries
CREATE VIEW slow_queries AS
SELECT
    query,
    calls,
    total_time,
    mean_time,
    max_time,
    stddev_time
FROM pg_stat_statements
WHERE mean_time > 100
ORDER BY mean_time DESC;

-- Function to analyze query performance
CREATE OR REPLACE FUNCTION analyze_query_performance(query_text TEXT)
RETURNS TABLE (
    plan_type TEXT,
    execution_time DOUBLE PRECISION,
    total_cost DOUBLE PRECISION
) AS $$
BEGIN
    RETURN QUERY EXECUTE
        'EXPLAIN (ANALYZE, FORMAT JSON) ' || query_text;
END;
$$ LANGUAGE plpgsql;
```

## Advanced Query Optimization Techniques

### Partition Pruning
```sql
-- Create partitioned table
CREATE TABLE sales (
    sale_id SERIAL,
    sale_date DATE,
    amount DECIMAL(10, 2),
    customer_id INTEGER
) PARTITION BY RANGE (sale_date);

-- Create partitions
CREATE TABLE sales_2023_q1 PARTITION OF sales
    FOR VALUES FROM ('2023-01-01') TO ('2023-04-01');
CREATE TABLE sales_2023_q2 PARTITION OF sales
    FOR VALUES FROM ('2023-04-01') TO ('2023-07-01');
CREATE TABLE sales_2023_q3 PARTITION OF sales
    FOR VALUES FROM ('2023-07-01') TO ('2023-10-01');
CREATE TABLE sales_2023_q4 PARTITION OF sales
    FOR VALUES FROM ('2023-10-01') TO ('2024-01-01');

-- Query with partition pruning
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM sales
WHERE sale_date BETWEEN '2023-04-01' AND '2023-06-30';
```

### Parallel Query Execution
```sql
-- Enable parallel queries
SET max_parallel_workers_per_gather = 4;
SET parallel_setup_cost = 1000;
SET parallel_tuple_cost = 0.1;

-- Query that uses parallel execution
EXPLAIN (ANALYZE, BUFFERS)
SELECT country, COUNT(*), AVG(total_amount)
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
GROUP BY country;

-- Force parallel execution
SET parallel_setup_cost = 0;
SET min_parallel_table_scan_size = 0;

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM orders WHERE total_amount > 500;
```

### Window Function Optimization
```sql
-- Window functions
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    customer_id,
    order_date,
    total_amount,
    ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY order_date) as order_num,
    SUM(total_amount) OVER (PARTITION BY customer_id ORDER BY order_date) as running_total,
    AVG(total_amount) OVER (PARTITION BY customer_id) as avg_order_value
FROM orders
WHERE status = 'completed';
```

## Query Optimization Best Practices

### 1. Use Appropriate Indexes
- Create indexes on frequently queried columns
- Use composite indexes for multi-column filters
- Consider partial indexes for filtered queries

### 2. Optimize JOIN Operations
- Join on indexed columns
- Filter early to reduce join size
- Use appropriate join types

### 3. Avoid Common Pitfalls
- Don't use functions on indexed columns
- Avoid SELECT *
- Use LIMIT when possible
- Be careful with OR conditions

### 4. Monitor and Tune
- Use pg_stat_statements
- Analyze slow queries regularly
- Update statistics frequently

## Self-Assessment

### Quiz Questions
1. What are the main stages of query processing?
2. What's the difference between cost-based and rule-based optimization?
3. How do you interpret an EXPLAIN ANALYZE output?
4. When should you use a hash join vs merge join?
5. What is partition pruning and when is it beneficial?

### Practical Exercises
1. Analyze a slow query and optimize it
2. Compare different join strategies for the same query
3. Optimize a complex query with multiple subqueries
4. Use EXPLAIN to understand query execution
5. Implement parallel query execution

### Reflection Questions
- How does the query optimizer make decisions?
- What factors affect query performance most?
- How do you balance optimization time vs execution time?

## Next Week Preview
Week 10 will cover transaction management and ACID properties, exploring how databases ensure data consistency and reliability.

## Additional Resources
- [PostgreSQL Query Optimization](https://www.postgresql.org/docs/current/planner-optimizer.html)
- [Understanding EXPLAIN](https://www.depesz.com/2013/04/16/explaining-the-unexplainable/)
- [Query Performance Insights](https://www.postgresql.org/docs/current/runtime-config-query.html)

## FAQ
**Q: Why does the optimizer sometimes choose a slower plan?**
A: Outdated statistics or incorrect cost parameters can lead to suboptimal plans. Run ANALYZE regularly.

**Q: Should I always add indexes to optimize queries?**
A: No. Indexes have overhead for writes. Balance read vs write performance.

**Q: How do I force the optimizer to use a specific plan?**
A: You can disable certain operations (enable_seqscan, etc.) but it's better to fix the root cause.

**Q: What's the difference between EXPLAIN and EXPLAIN ANALYZE?**
A: EXPLAIN shows the planned execution. EXPLAIN ANALYZE actually runs the query and shows actual performance.
