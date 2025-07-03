# Week 3: Filtering, Sorting, and Grouping Data

## Learning Objectives
By the end of this week, you will:
- Master advanced WHERE clause techniques
- Use ORDER BY for complex sorting requirements
- Understand GROUP BY and aggregate functions
- Apply HAVING clause for filtering groups
- Use DISTINCT for removing duplicates
- Combine multiple filtering and sorting techniques

## Learning Materials

### 📖 Reading Materials
1. **Advanced Filtering**
   - [WHERE Clause Deep Dive](https://www.postgresql.org/docs/current/queries-table-expressions.html)
   - [Pattern Matching in SQL](https://www.postgresql.org/docs/current/functions-matching.html)

2. **Grouping and Aggregation**
   - [GROUP BY Clause](https://www.postgresql.org/docs/current/queries-group.html)
   - [Aggregate Functions](https://www.postgresql.org/docs/current/functions-aggregate.html)

### 🎥 Video Resources
- [SQL GROUP BY Tutorial](https://www.youtube.com/watch?v=QQj7THzGg8o)
- [Advanced WHERE Clauses](https://www.youtube.com/watch?v=qYJVZqKPEjE)

## Hands-on Exercises

### Exercise 1: Advanced WHERE Clauses
```sql
-- Multiple conditions
SELECT * FROM products 
WHERE price > 100 AND category_id = 1 AND in_stock = TRUE;

-- IN operator
SELECT * FROM products 
WHERE category_id IN (1, 2, 3);

-- NOT IN operator
SELECT * FROM products 
WHERE category_id NOT IN (1, 2);

-- BETWEEN operator
SELECT * FROM products 
WHERE price BETWEEN 50 AND 200;

-- Pattern matching
SELECT * FROM products 
WHERE product_name LIKE '%Pro%';

-- Regular expressions (PostgreSQL)
SELECT * FROM products 
WHERE product_name ~ '^[A-M].*';

-- NULL handling
SELECT * FROM products 
WHERE description IS NOT NULL;
```

### Exercise 2: Sorting Data
```sql
-- Basic sorting
SELECT * FROM products ORDER BY price;
SELECT * FROM products ORDER BY price DESC;

-- Multiple column sorting
SELECT * FROM products 
ORDER BY category_id ASC, price DESC;

-- Sorting with expressions
SELECT product_name, price, (price * 0.8) AS discounted_price
FROM products
ORDER BY discounted_price DESC;

-- Sorting with CASE
SELECT * FROM products
ORDER BY 
    CASE 
        WHEN in_stock = TRUE THEN 1 
        ELSE 2 
    END,
    product_name;
```

### Exercise 3: Grouping and Aggregation
```sql
-- Basic grouping
SELECT category_id, COUNT(*) 
FROM products 
GROUP BY category_id;

-- Multiple aggregates
SELECT category_id, 
       COUNT(*) as product_count,
       AVG(price) as avg_price,
       MIN(price) as min_price,
       MAX(price) as max_price
FROM products
GROUP BY category_id;

-- Grouping with HAVING
SELECT category_id, COUNT(*) as product_count
FROM products
GROUP BY category_id
HAVING COUNT(*) > 2;

-- Complex grouping
SELECT 
    EXTRACT(YEAR FROM created_at) as year,
    category_id,
    COUNT(*) as products_added
FROM products
GROUP BY EXTRACT(YEAR FROM created_at), category_id
ORDER BY year DESC, category_id;
```

### Exercise 4: DISTINCT Usage
```sql
-- Remove duplicates
SELECT DISTINCT category_id FROM products;

-- Distinct with multiple columns
SELECT DISTINCT category_id, in_stock FROM products;

-- Count distinct
SELECT COUNT(DISTINCT category_id) FROM products;
```

## Weekly Project: Sales Analytics Dashboard

Build a comprehensive sales analytics system:

1. **Setup**: Create sales, customers, and orders tables
2. **Data Analysis**: Write queries for various business metrics
3. **Reporting**: Create complex reports with grouping and filtering

**Starter Code**: See `sales-analytics-starter.sql`

## Advanced Techniques

### Window Functions Preview
```sql
-- Ranking within groups
SELECT 
    product_name,
    category_id,
    price,
    RANK() OVER (PARTITION BY category_id ORDER BY price DESC) as price_rank
FROM products;
```

### Common Table Expressions (CTE)
```sql
-- Using CTE for complex queries
WITH expensive_products AS (
    SELECT * FROM products WHERE price > 500
)
SELECT category_id, COUNT(*) 
FROM expensive_products
GROUP BY category_id;
```

### Performance Tips
- Use appropriate indexes on filtered columns
- Avoid using functions in WHERE clauses when possible
- Use LIMIT for large result sets
- Consider using EXISTS instead of IN for subqueries

## Self-Assessment

### Quiz Questions
1. What's the difference between WHERE and HAVING?
2. When would you use DISTINCT?
3. How do you sort by multiple columns?
4. What aggregate functions are available in SQL?
5. How do you filter groups in GROUP BY?

### Practical Exercises
1. Find the top 5 most expensive products in each category
2. Calculate monthly sales totals for the last year
3. Find categories with average price above $100
4. List customers who have made more than 5 orders
5. Find the most popular product in each category

### Reflection Questions
- Which grouping concepts do you find most challenging?
- How would you optimize a query with multiple GROUP BY columns?
- What real-world scenarios require complex filtering?

## Next Week Preview
Week 4 will cover joins and relationships. We'll learn how to combine data from multiple tables using INNER JOIN, LEFT JOIN, RIGHT JOIN, and FULL JOIN.

## Additional Resources
- [SQL Grouping and Aggregation](https://mode.com/sql-tutorial/sql-group-by/)
- [PostgreSQL Pattern Matching](https://www.postgresql.org/docs/current/functions-matching.html)
- [SQL Performance Tuning](https://use-the-index-luke.com/)

## FAQ
**Q: When should I use GROUP BY vs DISTINCT?**
A: Use GROUP BY when you need aggregation functions. Use DISTINCT just to remove duplicates.

**Q: Can I use aggregate functions without GROUP BY?**
A: Yes, but they'll operate on the entire result set, not groups.

**Q: What's the order of SQL clause execution?**
A: FROM → WHERE → GROUP BY → HAVING → SELECT → ORDER BY → LIMIT

**Q: How do I debug complex GROUP BY queries?**
A: Start simple and add complexity gradually. Use COUNT(*) to verify your groups.