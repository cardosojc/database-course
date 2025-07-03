# Week 4: Joins and Relationships

## Learning Objectives
By the end of this week, you will:
- Understand different types of table relationships
- Master INNER JOIN, LEFT JOIN, RIGHT JOIN, and FULL JOIN
- Use self-joins for hierarchical data
- Implement cross joins and their use cases
- Write complex multi-table queries
- Understand join performance considerations

## Learning Materials

### 📖 Reading Materials
1. **Database Relationships**
   - [Understanding Database Relationships](https://www.lucidchart.com/pages/database-diagram/database-design/database-relationships)
   - [Foreign Key Constraints](https://www.postgresql.org/docs/current/ddl-constraints.html#DDL-CONSTRAINTS-FK)

2. **JOIN Operations**
   - [PostgreSQL JOIN Documentation](https://www.postgresql.org/docs/current/queries-table-expressions.html#QUERIES-JOIN)
   - [Visual JOIN Guide](https://blog.codinghorror.com/a-visual-explanation-of-sql-joins/)

### 🎥 Video Resources
- [SQL Joins Explained](https://www.youtube.com/watch?v=9yeOJ0ZMUYw)
- [Advanced JOIN Techniques](https://www.youtube.com/watch?v=2HVMiPPuPIM)

## Types of Relationships

### One-to-One (1:1)
- Each record in table A relates to exactly one record in table B
- Example: User ↔ Profile

### One-to-Many (1:N)
- Each record in table A can relate to multiple records in table B
- Example: Customer → Orders

### Many-to-Many (M:N)
- Records in table A can relate to multiple records in table B and vice versa
- Requires junction table
- Example: Students ↔ Courses

## Hands-on Exercises

### Exercise 1: INNER JOIN
```sql
-- Basic INNER JOIN
SELECT c.first_name, c.last_name, o.order_date, o.total_amount
FROM customers c
INNER JOIN orders o ON c.customer_id = o.customer_id;

-- Multiple table INNER JOIN
SELECT c.first_name, c.last_name, o.order_date, oi.quantity, oi.unit_price
FROM customers c
INNER JOIN orders o ON c.customer_id = o.customer_id
INNER JOIN order_items oi ON o.order_id = oi.order_id;

-- INNER JOIN with aggregation
SELECT c.first_name, c.last_name, COUNT(o.order_id) as total_orders, SUM(o.total_amount) as total_spent
FROM customers c
INNER JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name;
```

### Exercise 2: LEFT JOIN
```sql
-- LEFT JOIN to include all customers
SELECT c.first_name, c.last_name, o.order_date, o.total_amount
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id;

-- Find customers with no orders
SELECT c.first_name, c.last_name, c.email
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;

-- LEFT JOIN with aggregation
SELECT c.first_name, c.last_name, 
       COALESCE(COUNT(o.order_id), 0) as order_count,
       COALESCE(SUM(o.total_amount), 0) as total_spent
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name;
```

### Exercise 3: RIGHT JOIN and FULL JOIN
```sql
-- RIGHT JOIN (less common)
SELECT c.first_name, c.last_name, o.order_date, o.total_amount
FROM customers c
RIGHT JOIN orders o ON c.customer_id = o.customer_id;

-- FULL OUTER JOIN
SELECT c.first_name, c.last_name, o.order_date, o.total_amount
FROM customers c
FULL OUTER JOIN orders o ON c.customer_id = o.customer_id;
```

### Exercise 4: Self-Joins
```sql
-- Self-join for hierarchical data
SELECT e.first_name as employee_name, 
       m.first_name as manager_name
FROM employees e
LEFT JOIN employees m ON e.manager_id = m.employee_id;

-- Find employees with same salary
SELECT e1.first_name, e1.last_name, e1.salary,
       e2.first_name as colleague_name
FROM employees e1
INNER JOIN employees e2 ON e1.salary = e2.salary 
WHERE e1.employee_id != e2.employee_id;
```

### Exercise 5: Cross Join
```sql
-- Cross join for all combinations
SELECT p.product_name, c.category_name
FROM products p
CROSS JOIN categories c;

-- Cross join with conditions
SELECT s.store_name, p.product_name
FROM stores s
CROSS JOIN products p
WHERE p.price > 100;
```

## Weekly Project: University Management System

Build a comprehensive university system with complex relationships:

1. **Design**: Create tables for students, courses, enrollments, professors, departments
2. **Relationships**: Implement various relationship types
3. **Queries**: Write complex join queries for reporting

**Starter Code**: See `university-system-starter.sql`

## Advanced JOIN Techniques

### Using Table Aliases
```sql
SELECT c.first_name, o.order_date, sr.first_name as rep_name
FROM customers c
INNER JOIN orders o ON c.customer_id = o.customer_id
INNER JOIN sales_reps sr ON o.rep_id = sr.rep_id;
```

### Conditional Joins
```sql
SELECT c.first_name, o.order_date
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id 
    AND o.order_date > '2024-01-01';
```

### Multiple Join Conditions
```sql
SELECT c.first_name, o.order_date
FROM customers c
INNER JOIN orders o ON c.customer_id = o.customer_id 
    AND c.state = 'CA' 
    AND o.order_status = 'Delivered';
```

## Performance Considerations

### Index Usage
- Create indexes on join columns
- Use composite indexes for multiple join conditions
- Monitor query execution plans

### Query Optimization
```sql
-- Use EXPLAIN to analyze query performance
EXPLAIN (ANALYZE, BUFFERS) 
SELECT c.first_name, COUNT(o.order_id)
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.first_name;
```

## Self-Assessment

### Quiz Questions
1. What's the difference between INNER JOIN and LEFT JOIN?
2. When would you use a self-join?
3. What is a cross join and when is it useful?
4. How do you find records that don't have matches in another table?
5. What's the purpose of table aliases in joins?

### Practical Exercises
1. Write a query to find customers who have ordered every product
2. Find the top 3 customers by order value in each state
3. Create a report showing monthly sales by sales rep
4. Find products that have never been ordered
5. Calculate the running total of orders by customer

### Reflection Questions
- Which type of join do you find most useful in real scenarios?
- How do you approach designing complex multi-table queries?
- What strategies do you use to optimize join performance?

## Next Week Preview
Week 5 will cover advanced SQL functions, window functions, and subqueries. We'll learn about CTEs, recursive queries, and analytical functions.

## Additional Resources
- [SQL JOIN Visualizer](https://sql-joins.leopard.in.ua/)
- [PostgreSQL JOIN Performance](https://www.postgresql.org/docs/current/planner-optimizer.html)
- [Database Normalization](https://www.guru99.com/database-normalization.html)

## FAQ
**Q: When should I use INNER JOIN vs LEFT JOIN?**
A: Use INNER JOIN when you only want matching records. Use LEFT JOIN when you want all records from the left table.

**Q: Can I join more than two tables?**
A: Yes, you can join as many tables as needed. Order matters for readability and sometimes performance.

**Q: What's the difference between JOIN and WHERE for filtering?**
A: JOIN conditions determine which records to combine. WHERE filters the final result set.

**Q: How do I handle NULL values in joins?**
A: Use COALESCE() or CASE statements to handle NULLs, or use appropriate join types.