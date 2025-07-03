# Week 5: Advanced SQL Functions and Subqueries

## Learning Objectives
By the end of this week, you will:
- Master window functions and analytical queries
- Understand and use Common Table Expressions (CTEs)
- Write complex subqueries (correlated and non-correlated)
- Use advanced string, date, and mathematical functions
- Implement conditional logic with CASE statements
- Create recursive queries for hierarchical data

## Learning Materials

### 📖 Reading Materials
1. **Window Functions**
   - [PostgreSQL Window Functions](https://www.postgresql.org/docs/current/functions-window.html)
   - [Window Functions Tutorial](https://www.postgresql.org/docs/current/tutorial-window.html)

2. **Subqueries and CTEs**
   - [Subqueries Documentation](https://www.postgresql.org/docs/current/queries-subqueries.html)
   - [Common Table Expressions](https://www.postgresql.org/docs/current/queries-with.html)

### 🎥 Video Resources
- [SQL Window Functions](https://www.youtube.com/watch?v=H6OTMoXjNiM)
- [Advanced SQL Subqueries](https://www.youtube.com/watch?v=m1KcNV-Zhmc)

## Hands-on Exercises

### Exercise 1: Window Functions
```sql
-- Basic window functions
SELECT 
    product_name,
    price,
    category_id,
    ROW_NUMBER() OVER (ORDER BY price DESC) as price_rank,
    RANK() OVER (ORDER BY price DESC) as price_rank_ties,
    DENSE_RANK() OVER (ORDER BY price DESC) as dense_price_rank
FROM products;

-- Partitioned window functions
SELECT 
    product_name,
    price,
    category_id,
    ROW_NUMBER() OVER (PARTITION BY category_id ORDER BY price DESC) as rank_in_category,
    FIRST_VALUE(product_name) OVER (PARTITION BY category_id ORDER BY price DESC) as most_expensive_in_category,
    LAST_VALUE(product_name) OVER (PARTITION BY category_id ORDER BY price DESC ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) as least_expensive_in_category
FROM products;

-- Running totals and moving averages
SELECT 
    order_date,
    total_amount,
    SUM(total_amount) OVER (ORDER BY order_date) as running_total,
    AVG(total_amount) OVER (ORDER BY order_date ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) as moving_avg_3_orders
FROM orders
ORDER BY order_date;

-- Lag and Lead functions
SELECT 
    order_date,
    total_amount,
    LAG(total_amount, 1) OVER (ORDER BY order_date) as previous_order_amount,
    LEAD(total_amount, 1) OVER (ORDER BY order_date) as next_order_amount,
    total_amount - LAG(total_amount, 1) OVER (ORDER BY order_date) as amount_difference
FROM orders
ORDER BY order_date;
```

### Exercise 2: Common Table Expressions (CTEs)
```sql
-- Basic CTE
WITH high_value_orders AS (
    SELECT customer_id, order_date, total_amount
    FROM orders
    WHERE total_amount > 1000
)
SELECT c.first_name, c.last_name, hvo.order_date, hvo.total_amount
FROM customers c
JOIN high_value_orders hvo ON c.customer_id = hvo.customer_id;

-- Multiple CTEs
WITH monthly_sales AS (
    SELECT 
        EXTRACT(YEAR FROM order_date) as year,
        EXTRACT(MONTH FROM order_date) as month,
        SUM(total_amount) as total_sales,
        COUNT(*) as order_count
    FROM orders
    GROUP BY EXTRACT(YEAR FROM order_date), EXTRACT(MONTH FROM order_date)
),
sales_with_growth AS (
    SELECT 
        year,
        month,
        total_sales,
        order_count,
        LAG(total_sales, 1) OVER (ORDER BY year, month) as previous_month_sales,
        (total_sales - LAG(total_sales, 1) OVER (ORDER BY year, month)) / LAG(total_sales, 1) OVER (ORDER BY year, month) * 100 as growth_rate
    FROM monthly_sales
)
SELECT * FROM sales_with_growth
WHERE growth_rate IS NOT NULL
ORDER BY year, month;

-- Recursive CTE for hierarchical data
WITH RECURSIVE employee_hierarchy AS (
    -- Base case: top-level managers
    SELECT employee_id, first_name, last_name, manager_id, 0 as level
    FROM employees
    WHERE manager_id IS NULL
    
    UNION ALL
    
    -- Recursive case: employees with managers
    SELECT e.employee_id, e.first_name, e.last_name, e.manager_id, eh.level + 1
    FROM employees e
    JOIN employee_hierarchy eh ON e.manager_id = eh.employee_id
)
SELECT * FROM employee_hierarchy
ORDER BY level, last_name;
```

### Exercise 3: Subqueries
```sql
-- Scalar subquery
SELECT 
    product_name,
    price,
    (SELECT AVG(price) FROM products) as avg_price,
    price - (SELECT AVG(price) FROM products) as price_diff_from_avg
FROM products;

-- Correlated subquery
SELECT 
    c.first_name,
    c.last_name,
    (SELECT COUNT(*) FROM orders o WHERE o.customer_id = c.customer_id) as order_count,
    (SELECT MAX(total_amount) FROM orders o WHERE o.customer_id = c.customer_id) as max_order_amount
FROM customers c;

-- EXISTS subquery
SELECT c.first_name, c.last_name
FROM customers c
WHERE EXISTS (
    SELECT 1 FROM orders o 
    WHERE o.customer_id = c.customer_id 
    AND o.total_amount > 1000
);

-- NOT EXISTS subquery
SELECT c.first_name, c.last_name
FROM customers c
WHERE NOT EXISTS (
    SELECT 1 FROM orders o 
    WHERE o.customer_id = c.customer_id
);

-- IN subquery
SELECT product_name, price
FROM products
WHERE category_id IN (
    SELECT category_id 
    FROM categories 
    WHERE category_name IN ('Electronics', 'Computers')
);

-- ANY/ALL subqueries
SELECT product_name, price
FROM products
WHERE price > ALL (
    SELECT price 
    FROM products 
    WHERE category_id = 1
);
```

### Exercise 4: Advanced Functions
```sql
-- String functions
SELECT 
    first_name,
    last_name,
    CONCAT(first_name, ' ', last_name) as full_name,
    UPPER(first_name) as first_name_upper,
    LENGTH(first_name) as name_length,
    SUBSTRING(first_name, 1, 1) as first_initial,
    REPLACE(email, '@', ' AT ') as masked_email
FROM customers;

-- Date functions
SELECT 
    order_date,
    EXTRACT(YEAR FROM order_date) as order_year,
    EXTRACT(MONTH FROM order_date) as order_month,
    EXTRACT(DOW FROM order_date) as day_of_week,
    DATE_TRUNC('month', order_date) as month_start,
    order_date + INTERVAL '30 days' as due_date,
    AGE(CURRENT_DATE, order_date) as order_age
FROM orders;

-- Mathematical functions
SELECT 
    price,
    ROUND(price, 0) as rounded_price,
    CEIL(price) as ceiling_price,
    FLOOR(price) as floor_price,
    POWER(price, 2) as price_squared,
    SQRT(price) as price_sqrt,
    ABS(price - 100) as abs_diff_from_100
FROM products;

-- Conditional logic with CASE
SELECT 
    product_name,
    price,
    CASE 
        WHEN price < 50 THEN 'Budget'
        WHEN price BETWEEN 50 AND 200 THEN 'Mid-range'
        WHEN price > 200 THEN 'Premium'
        ELSE 'Unknown'
    END as price_category,
    CASE 
        WHEN price > (SELECT AVG(price) FROM products) THEN 'Above Average'
        ELSE 'Below Average'
    END as price_comparison
FROM products;
```

## Weekly Project: Advanced Analytics Platform

Build a comprehensive analytics platform with advanced SQL features:

1. **Customer Analytics**: Customer segmentation, lifetime value, churn analysis
2. **Sales Analytics**: Trend analysis, forecasting, performance metrics
3. **Product Analytics**: Performance ranking, category analysis

**Starter Code**: See `analytics-platform-starter.sql`

## Advanced Techniques

### Performance Optimization
```sql
-- Using CTEs vs subqueries
-- CTE (better for readability)
WITH customer_orders AS (
    SELECT customer_id, COUNT(*) as order_count
    FROM orders
    GROUP BY customer_id
)
SELECT c.first_name, co.order_count
FROM customers c
JOIN customer_orders co ON c.customer_id = co.customer_id;

-- Subquery (sometimes more efficient)
SELECT c.first_name, 
       (SELECT COUNT(*) FROM orders o WHERE o.customer_id = c.customer_id) as order_count
FROM customers c;
```

### Complex Analytical Queries
```sql
-- Customer cohort analysis
WITH customer_cohorts AS (
    SELECT 
        customer_id,
        DATE_TRUNC('month', MIN(order_date)) as cohort_month,
        DATE_TRUNC('month', order_date) as order_month
    FROM orders
    GROUP BY customer_id, DATE_TRUNC('month', order_date)
),
cohort_data AS (
    SELECT 
        cohort_month,
        order_month,
        COUNT(DISTINCT customer_id) as customers
    FROM customer_cohorts
    GROUP BY cohort_month, order_month
)
SELECT 
    cohort_month,
    order_month,
    customers,
    EXTRACT(EPOCH FROM (order_month - cohort_month)) / 2629746 as period_number
FROM cohort_data
ORDER BY cohort_month, order_month;
```

## Self-Assessment

### Quiz Questions
1. What's the difference between ROW_NUMBER() and RANK()?
2. When would you use a CTE instead of a subquery?
3. What's the difference between correlated and non-correlated subqueries?
4. How do you create a recursive query?
5. What are the benefits of window functions over GROUP BY?

### Practical Exercises
1. Calculate the running total of sales by month
2. Find the top 3 products in each category by sales
3. Identify customers who haven't ordered in the last 90 days
4. Calculate the percentage of total sales for each product
5. Create a product recommendation system using customer purchase history

### Reflection Questions
- Which advanced SQL features do you find most powerful?
- How do you decide between using window functions vs aggregation?
- What are the performance implications of complex subqueries?

## Next Week Preview
Week 6 will cover views, stored procedures, triggers, and database programming concepts. We'll learn how to create reusable database logic and automated processes.

## Additional Resources
- [PostgreSQL Window Functions Tutorial](https://www.postgresqltutorial.com/postgresql-window-function/)
- [SQL for Data Analysis](https://mode.com/sql-tutorial/)
- [Advanced SQL Techniques](https://www.sisense.com/blog/8-advanced-sql-techniques/)

## FAQ
**Q: When should I use window functions vs GROUP BY?**
A: Use window functions when you need row-level detail with aggregates. Use GROUP BY when you only need summary data.

**Q: Are CTEs better than subqueries?**
A: CTEs are more readable and can be recursive, but subqueries might be more efficient in some cases.

**Q: How do I optimize complex queries?**
A: Use EXPLAIN ANALYZE, create appropriate indexes, and consider breaking complex queries into steps.

**Q: What's the difference between LAG and LEAD?**
A: LAG looks at previous rows, LEAD looks at following rows in the ordered result set.