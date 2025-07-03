# Week 2 Mentor Guide: Data Types, Tables, and Basic Queries

## Learning Objectives Review
Your mentee should understand:
- Different SQL data types and when to use them
- Table creation and modification
- Writing efficient SELECT queries with WHERE clauses
- Using aggregate functions and basic math operations
- Handling NULL values properly

## Pre-Meeting Preparation

### Check Student Progress
- [ ] Completed Week 1 library project
- [ ] Read Week 2 materials on data types
- [ ] Attempted e-commerce starter exercises
- [ ] Practiced basic aggregate functions
- [ ] Tried creating their own tables

### Prepare Discussion Points
- Real-world examples of data type choices
- Common mistakes with data types (VARCHAR vs CHAR, DECIMAL vs FLOAT)
- Performance implications of data type choices
- Examples of NULL handling challenges

## Meeting Structure (60 minutes)

### Check-in (10 minutes)
**Questions to Ask:**
- "How did the library project completion go?"
- "What surprised you about data types?"
- "Which aggregate functions make the most sense?"
- "Any challenges with NULL values?"

**Red Flags to Watch:**
- Struggling with basic SELECT syntax from Week 1
- Confusion about data type purposes
- Not attempting the e-commerce exercises

### Concept Deep Dive (20 minutes)

#### 1. Data Types Strategy (10 minutes)
**Key Points to Cover:**
- **Choosing appropriate types**: Storage efficiency vs. flexibility
- **Common mistakes**: TEXT for everything, wrong numeric types
- **Performance impact**: Index efficiency, storage space

**Interactive Discussion:**
```sql
-- Show examples of good vs poor choices
-- Bad
CREATE TABLE products (
    id TEXT,
    name TEXT,
    price TEXT,
    in_stock TEXT
);

-- Good
CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    price DECIMAL(10,2),
    in_stock BOOLEAN
);
```

**Teaching Approach:**
- Use real business scenarios
- "If you're storing phone numbers, what type should you use and why?"
- "What happens if we use FLOAT for money?"

#### 2. Query Optimization Basics (10 minutes)
**Key Points to Cover:**
- **WHERE clause efficiency**: Proper use of indexes
- **Aggregate functions**: When and how to use them
- **NULL handling**: IS NULL vs = NULL

**Live Demo:**
```sql
-- Show the difference
SELECT COUNT(*) FROM products; -- counts all rows
SELECT COUNT(description) FROM products; -- excludes NULLs
SELECT * FROM products WHERE description IS NULL;
SELECT * FROM products WHERE description = NULL; -- Wrong!
```

### Hands-on Practice (20 minutes)

#### Exercise 1: E-commerce Database Design (12 minutes)
Work through the e-commerce project together:

**Guided Table Creation:**
```sql
-- Let them suggest data types, guide corrections
CREATE TABLE categories (
    category_id SERIAL PRIMARY KEY,
    category_name VARCHAR(50) NOT NULL UNIQUE,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

**Mentoring Focus:**
- Why SERIAL vs INTEGER for IDs?
- When to use VARCHAR vs TEXT?
- Why DEFAULT values matter
- Constraint importance (NOT NULL, UNIQUE)

#### Exercise 2: Complex Queries (8 minutes)
Practice progressively complex queries:

```sql
-- Start simple, build complexity
SELECT * FROM products WHERE price > 100;
SELECT COUNT(*) FROM products WHERE in_stock = true;
SELECT AVG(price) FROM products WHERE category_id = 1;
SELECT category_id, COUNT(*), AVG(price) 
FROM products 
GROUP BY category_id;
```

**Teaching Strategy:**
- Let them try first, then guide
- Explain each clause purpose
- Show how to read error messages
- Celebrate successful queries

### Planning (10 minutes)

#### Goals for Next Week
- [ ] Complete e-commerce database design
- [ ] Practice 20 different SELECT queries with various WHERE conditions
- [ ] Experiment with all aggregate functions (COUNT, SUM, AVG, MIN, MAX)
- [ ] Create a personal project table (hobby, interest-based)
- [ ] Read Week 3 materials on GROUP BY

#### Skills to Practice
- Data type selection for different scenarios
- Writing clean, readable SQL
- Using aggregate functions correctly
- Handling NULL values appropriately

## Common Challenges & Solutions

### Challenge 1: Data Type Confusion
**Symptoms:** Using TEXT for everything, wrong numeric types
**Solution:**
```sql
-- Show practical examples
-- Storing zip codes: VARCHAR(10) not INTEGER (leading zeros)
-- Storing prices: DECIMAL(10,2) not FLOAT (precision)
-- Storing dates: DATE/TIMESTAMP not VARCHAR
```

### Challenge 2: NULL Value Misunderstanding
**Symptoms:** Using = NULL, not understanding COUNT behavior
**Solution:**
- Demonstrate NULL behavior with examples
- Show aggregate function differences
- Practice IS NULL vs IS NOT NULL

### Challenge 3: Constraint Confusion
**Symptoms:** Not understanding when to use constraints
**Solution:**
- Explain business rules enforcement
- Show what happens without constraints
- Demonstrate referential integrity

## Teaching Strategies by Concept

### Data Type Selection
**Visual Approach:**
- Create a data type decision tree
- Show storage size comparisons
- Use real business examples

**Practical Approach:**
```sql
-- Let them design tables for familiar scenarios
CREATE TABLE movies (...);
CREATE TABLE recipes (...);
CREATE TABLE employees (...);
```

### Aggregate Functions
**Progressive Teaching:**
```sql
-- Start with simple counts
SELECT COUNT(*) FROM products;

-- Add conditions
SELECT COUNT(*) FROM products WHERE price > 100;

-- Introduce other functions
SELECT AVG(price), MIN(price), MAX(price) FROM products;

-- Multiple aggregates
SELECT 
    COUNT(*) as total_products,
    AVG(price) as avg_price,
    SUM(price) as total_value
FROM products;
```

## Real-World Context

### Industry Examples
- "E-commerce companies like Amazon have millions of products..."
- "Inventory systems need precise decimal calculations for pricing..."
- "Customer databases must handle international phone number formats..."

### Performance Stories
- "I once saw a query take 30 seconds because someone used the wrong data type..."
- "Proper indexing on the right data types can make queries 1000x faster..."

### Design Decision Examples
- "Why do you think credit card numbers are stored as VARCHAR, not INTEGER?"
- "What problems might arise if we store monetary amounts as FLOAT?"

## Assessment Questions

### Data Type Understanding
1. "What data type would you use for storing email addresses and why?"
2. "Why might we choose DECIMAL over FLOAT for financial calculations?"
3. "When would you use CHAR instead of VARCHAR?"

### Query Construction
1. "Write a query to find the most expensive product in each category"
2. "How would you count products that have no description?"
3. "Show me the average price of products, excluding those under $10"

### Practical Application
1. "Design a table to store customer information for an online store"
2. "What constraints would you add to ensure data quality?"
3. "How would you handle optional fields like middle names?"

## Advanced Discussion Topics

### For Quick Learners
- **Performance implications**: How data types affect query speed
- **Storage optimization**: Choosing minimal sufficient types
- **International considerations**: Unicode, timezone handling
- **JSON data types**: When and how to use structured data

### For Struggling Learners
- **Focus on basics**: Master the common types first
- **Practical examples**: Use familiar scenarios
- **Repetitive practice**: Same concepts, different contexts
- **Error interpretation**: How to read and fix error messages

## Hands-on Extensions

### Additional Exercises
If they complete the main exercises quickly:

```sql
-- Design challenge: Movie rental system
CREATE TABLE movies (...);
CREATE TABLE customers (...);
CREATE TABLE rentals (...);

-- Query challenge: Complex aggregations
SELECT 
    category_name,
    COUNT(*) as product_count,
    ROUND(AVG(price), 2) as avg_price,
    MIN(price) as cheapest,
    MAX(price) as most_expensive
FROM products p
JOIN categories c ON p.category_id = c.category_id
GROUP BY category_name
ORDER BY avg_price DESC;
```

## Week 2 Success Criteria

### Minimum Viable Understanding
- [ ] Can choose appropriate data types for common scenarios
- [ ] Understands the purpose of constraints
- [ ] Can write SELECT queries with WHERE clauses
- [ ] Knows how to use basic aggregate functions
- [ ] Understands NULL value behavior

### Stretch Goals
- [ ] Can design normalized tables with proper relationships
- [ ] Comfortable with complex WHERE conditions
- [ ] Uses multiple aggregate functions in single queries
- [ ] Understands performance implications of design choices

## Troubleshooting Guide

### Common Error Messages
**"column must appear in GROUP BY"**
- Explain aggregation rules
- Show correct GROUP BY usage

**"invalid input syntax for type"**
- Review data type expectations
- Show proper format examples

**"null value in column violates not-null constraint"**
- Explain constraint purpose
- Show how to handle missing data

## Follow-up Resources

### For Extra Practice
- [PostgreSQL Data Types Documentation](https://www.postgresql.org/docs/current/datatype.html)
- [SQL Aggregate Functions Tutorial](https://www.w3schools.com/sql/sql_count_avg_sum.asp)
- Practice problems on SQLBolt lessons 5-8

### For Advanced Students
- [Performance implications of data types](https://use-the-index-luke.com/sql/where-clause)
- [PostgreSQL constraints documentation](https://www.postgresql.org/docs/current/ddl-constraints.html)

## Mid-Week Check-in Template

```
Hi [Name],

How's Week 2 progressing?

Quick questions:
1. How's the e-commerce database design going?
2. Any confusion about when to use different data types?
3. Are aggregate functions making sense?
4. Hit any interesting challenges with NULL values?

Key reminder: Data type choice affects both storage efficiency and query performance. When in doubt, choose the most restrictive type that still meets your needs.

Let me know if you want to discuss any specific examples!

[Your name]
```

## Notes Section

**Student's Data Type Preferences:**
- 

**Common Mistakes Observed:**
- 

**Concepts That Clicked:**
- 

**Areas for Week 3 Focus:**
- 

**Real-world Examples That Resonated:**
- 

---

**Week 2 Focus**: Building practical database design skills while reinforcing SQL fundamentals. Emphasize the connection between good design choices and query performance.