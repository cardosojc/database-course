# Week 2: Data Types, Tables, and Basic Queries

## Learning Objectives
By the end of this week, you will:
- Understand different SQL data types and when to use them
- Master table creation and modification
- Write efficient SELECT queries with WHERE clauses
- Use aggregate functions and basic math operations
- Understand NULL values and how to handle them

## Learning Materials

### 📖 Reading Materials
1. **Data Types**
   - [PostgreSQL Data Types](https://www.postgresql.org/docs/current/datatype.html)
   - [Choosing the Right Data Type](https://use-the-index-luke.com/sql/where-clause/obfuscation/numeric-strings)

2. **Table Design**
   - [CREATE TABLE Documentation](https://www.postgresql.org/docs/current/sql-createtable.html)
   - [Constraints and Indexes](https://www.postgresql.org/docs/current/ddl-constraints.html)

### 🎥 Video Resources
- [SQL Data Types Explained](https://www.youtube.com/watch?v=WbEWCfIcTv0)
- [Advanced SELECT Queries](https://www.youtube.com/watch?v=kCOTa5-_DlY)

## Hands-on Exercises

### Exercise 1: Data Types Practice
```sql
-- Create a table with various data types
CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    description TEXT,
    in_stock BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    category_id INTEGER,
    weight FLOAT,
    dimensions JSON
);

-- Insert sample data
INSERT INTO products (product_name, price, description, in_stock, category_id, weight, dimensions) VALUES
('Laptop', 999.99, 'High-performance laptop', TRUE, 1, 2.5, '{"width": 35, "height": 25, "depth": 2}'),
('Mouse', 29.99, 'Wireless optical mouse', TRUE, 1, 0.1, '{"width": 12, "height": 8, "depth": 4}'),
('Keyboard', 79.99, 'Mechanical keyboard', FALSE, 1, 1.2, '{"width": 45, "height": 15, "depth": 3}');
```

### Exercise 2: Advanced WHERE Clauses
```sql
-- Numeric comparisons
SELECT * FROM products WHERE price > 50;
SELECT * FROM products WHERE price BETWEEN 20 AND 100;

-- String operations
SELECT * FROM products WHERE product_name LIKE 'L%';
SELECT * FROM products WHERE product_name ILIKE '%mouse%';

-- Boolean and NULL handling
SELECT * FROM products WHERE in_stock = TRUE;
SELECT * FROM products WHERE description IS NOT NULL;
SELECT * FROM products WHERE category_id IS NULL;
```

### Exercise 3: Aggregate Functions
```sql
-- Basic aggregates
SELECT COUNT(*) FROM products;
SELECT AVG(price) FROM products;
SELECT MIN(price), MAX(price) FROM products;
SELECT SUM(price) FROM products WHERE in_stock = TRUE;

-- String functions
SELECT UPPER(product_name), LENGTH(product_name) FROM products;
SELECT CONCAT(product_name, ' - $', price) AS product_info FROM products;
```

## Weekly Project: E-commerce Product Catalog

Build a comprehensive product catalog system:

1. **Design**: Create tables for products, categories, suppliers, and inventory
2. **Data Types**: Use appropriate data types for each field
3. **Constraints**: Add proper constraints and validations
4. **Queries**: Write complex queries to analyze the catalog

**Starter Code**: See `ecommerce-starter.sql`

## Advanced Topics

### Working with Dates and Times
```sql
-- Date functions
SELECT CURRENT_DATE, CURRENT_TIME, CURRENT_TIMESTAMP;
SELECT EXTRACT(YEAR FROM created_at) FROM products;
SELECT * FROM products WHERE created_at > NOW() - INTERVAL '7 days';
```

### JSON Data (PostgreSQL specific)
```sql
-- Query JSON data
SELECT product_name, dimensions->>'width' AS width FROM products;
SELECT * FROM products WHERE (dimensions->>'width')::int > 30;
```

### Performance Considerations
- Use appropriate data types (don't use TEXT for short strings)
- Consider using CHAR for fixed-length strings
- Use indexes on frequently queried columns
- Avoid unnecessary NULL checks

## Self-Assessment

### Quiz Questions
1. What's the difference between VARCHAR and TEXT?
2. When should you use DECIMAL vs FLOAT?
3. What does the LIKE operator do?
4. How do you handle NULL values in WHERE clauses?
5. What's the purpose of the SERIAL data type?

### Practical Exercises
1. Create a table for storing customer information with appropriate data types
2. Write a query to find products with names containing 'pro' (case-insensitive)
3. Calculate the average price of products in stock
4. Find all products created in the last month

### Reflection Questions
- Which data types do you find most confusing?
- How do you decide between using different numeric types?
- What are some real-world scenarios where JSON data would be useful?

## Next Week Preview
Week 3 will cover filtering, sorting, and grouping data. We'll learn about ORDER BY, GROUP BY, and HAVING clauses.

## Additional Resources
- [SQL Style Guide](https://www.sqlstyle.guide/)
- [PostgreSQL Exercises](https://pgexercises.com/)
- [SQL Zoo](https://sqlzoo.net/)

## FAQ
**Q: Should I always use NOT NULL constraints?**
A: Use NOT NULL when the field is truly required. Think about business logic.

**Q: What's the difference between CHAR and VARCHAR?**
A: CHAR is fixed-length, VARCHAR is variable. Use CHAR for codes like state abbreviations.

**Q: How do I choose between INTEGER and BIGINT?**
A: INTEGER handles values up to ~2 billion. Use BIGINT for larger ranges.

**Q: When should I use JSON vs separate tables?**
A: Use JSON for flexible, document-like data. Use tables for structured, relational data.