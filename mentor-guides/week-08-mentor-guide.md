# Week 8 Mentor Guide: Indexing and B-Trees

## Learning Objectives Review
Your mentee should understand:
- Different types of database indexes and their use cases
- B-Tree structure and operations
- Index selection and optimization strategies
- How to analyze query execution plans
- Performance implications of indexing decisions

## Pre-Meeting Preparation

### Check Student Progress
- [ ] Completed Week 7 storage engine analysis
- [ ] Read materials on indexing fundamentals
- [ ] Attempted B-Tree structure exercises
- [ ] Tried creating indexes on sample data
- [ ] Used EXPLAIN to analyze query plans

### Prepare Discussion Points
- Real-world indexing scenarios from your experience
- Performance before/after index examples
- Common indexing mistakes and their consequences
- Tools for index monitoring and optimization

## Meeting Structure (60 minutes)

### Check-in (10 minutes)
**Questions to Ask:**
- "How did the storage concepts from last week connect with indexing?"
- "What surprised you about B-Tree structure?"
- "Have you noticed any performance differences with indexes?"
- "Which index types seem most relevant to your interests?"

**Red Flags to Watch:**
- Confusion about basic storage concepts from Week 7
- Not understanding why indexes improve performance
- Haven't tried EXPLAIN command
- Overwhelming complexity of B-Tree mathematics

### Concept Deep Dive (25 minutes)

#### 1. Index Fundamentals and Strategy (12 minutes)
**Key Points to Cover:**
- **Why indexes work**: Analogy to book indexes, phone books
- **Trade-offs**: Query speed vs. write performance vs. storage
- **Index selection**: Which columns to index, composite indexes

**Teaching Approach - Start with Analogies:**
```
"An index is like the index in the back of a textbook..."
"Without an index, finding data is like looking for a specific page 
 by reading every page from the beginning"
"With an index, it's like jumping directly to the right section"
```

**Interactive Exercise:**
```sql
-- Show the dramatic difference
-- Create table with substantial data
CREATE TABLE performance_test AS
SELECT 
    generate_series(1, 100000) as id,
    'User ' || generate_series(1, 100000) as name,
    (random() * 1000)::int as score;

-- Query without index
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM performance_test WHERE score = 500;

-- Create index
CREATE INDEX idx_performance_score ON performance_test(score);

-- Same query with index
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM performance_test WHERE score = 500;
```

**Key Discussion Points:**
- Execution time difference (should be dramatic)
- Scan types: Seq Scan vs Index Scan
- Cost estimates in query plan

#### 2. B-Tree Structure Deep Dive (13 minutes)
**Key Points to Cover:**
- **Tree structure**: Root, internal nodes, leaf nodes
- **Balanced property**: Why balance matters for performance
- **Operations**: Search, insert, delete complexity
- **Page structure**: How data is organized within nodes

**Visual Teaching Approach:**
```
Draw B-Tree structure on whiteboard:

        [50, 100]
       /    |    \
   [10,30] [60,80] [110,150]
   /  |  \ /  |  \ /   |   \
 [5] [20] [40][55][75][90][120][140]
```

**Hands-on Exploration:**
```sql
-- Use pageinspect extension if available
CREATE EXTENSION IF NOT EXISTS pageinspect;

-- Examine index structure (PostgreSQL specific)
SELECT * FROM bt_page_stats('idx_performance_score', 1);

-- Show index usage statistics
SELECT 
    schemaname,
    tablename,
    indexname,
    idx_tup_read,
    idx_tup_fetch
FROM pg_stat_user_indexes
ORDER BY idx_tup_read DESC;
```

### Hands-on Practice (20 minutes)

#### Exercise 1: Index Performance Analysis (12 minutes)
**Progressive Exercise:**
```sql
-- Start with a realistic scenario
CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    customer_id INTEGER,
    order_date DATE,
    status VARCHAR(20),
    total_amount DECIMAL(10,2)
);

-- Insert substantial test data
INSERT INTO orders (customer_id, order_date, status, total_amount)
SELECT 
    (random() * 1000 + 1)::INTEGER,
    CURRENT_DATE - (random() * 365)::INTEGER,
    CASE (random() * 3)::INTEGER
        WHEN 0 THEN 'pending'
        WHEN 1 THEN 'shipped'
        ELSE 'delivered'
    END,
    (random() * 1000 + 10)::DECIMAL(10,2)
FROM generate_series(1, 50000);
```

**Guided Analysis:**
```sql
-- Query 1: Customer lookup
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM orders WHERE customer_id = 500;

-- Create index and compare
CREATE INDEX idx_orders_customer_id ON orders(customer_id);

EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM orders WHERE customer_id = 500;
```

**Teaching Points:**
- Buffer hit ratio differences
- Execution time improvements
- Cost estimation changes
- Index scan vs sequential scan

#### Exercise 2: Composite Index Strategy (8 minutes)
**Scenario-Based Learning:**
```sql
-- Common query pattern
SELECT * FROM orders 
WHERE status = 'pending' AND order_date > '2024-01-01';

-- Single column indexes
CREATE INDEX idx_orders_status ON orders(status);
CREATE INDEX idx_orders_date ON orders(order_date);

-- Test performance
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM orders 
WHERE status = 'pending' AND order_date > '2024-01-01';

-- Composite index
CREATE INDEX idx_orders_status_date ON orders(status, order_date);

-- Compare performance
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM orders 
WHERE status = 'pending' AND order_date > '2024-01-01';
```

**Discussion Points:**
- When does the optimizer choose composite vs single indexes?
- Column order importance in composite indexes
- Covering indexes concept

### Planning (5 minutes)

#### Goals for Next Week
- [ ] Complete index optimization project
- [ ] Practice with different index types (hash, partial, expression)
- [ ] Monitor index usage in a real application
- [ ] Learn about query optimization for Week 9
- [ ] Experiment with index maintenance operations

## Common Challenges & Solutions

### Challenge 1: Understanding B-Tree Complexity
**Symptoms:** Overwhelmed by tree algorithms, focusing too much on theory
**Solution:**
- Focus on practical implications: O(log n) vs O(n) performance
- Use simple examples with small numbers
- Emphasize "balanced = consistent performance"
- Don't get lost in split/merge algorithm details

### Challenge 2: Index Selection Confusion
**Symptoms:** Creating indexes on every column, not understanding trade-offs
**Solution:**
```sql
-- Show the cost of too many indexes
CREATE TABLE test_writes AS SELECT generate_series(1, 1000) as id;

-- Time insert with no indexes
\timing on
INSERT INTO test_writes SELECT generate_series(1001, 2000);

-- Add multiple indexes
CREATE INDEX idx1 ON test_writes(id);
CREATE INDEX idx2 ON test_writes(id);
CREATE INDEX idx3 ON test_writes(id);

-- Time insert with many indexes
INSERT INTO test_writes SELECT generate_series(2001, 3000);
\timing off
```

### Challenge 3: EXPLAIN Plan Intimidation
**Symptoms:** Avoiding EXPLAIN, not understanding output
**Solution:**
- Start with simple plans, build complexity
- Focus on key metrics: cost, rows, time
- Use EXPLAIN (ANALYZE) for actual vs estimated
- Online tools for plan visualization

## Teaching Strategies by Concept

### B-Tree Visualization
**For Visual Learners:**
- Draw trees on whiteboard/paper
- Use online B-Tree visualization tools
- Show tree operations step by step
- Physical analogy: file cabinet organization

**For Analytical Learners:**
- Explain logarithmic complexity
- Compare different tree structures
- Discuss computer science fundamentals
- Show mathematical relationships

### Index Performance
**Practical Approach:**
```sql
-- Always show dramatic before/after examples
-- Use substantial data (10k+ rows)
-- Show multiple query patterns
-- Demonstrate real execution times
```

## Real-World Context

### Industry War Stories
**Performance Disasters:**
- "A missing index once brought down our entire e-commerce site during Black Friday..."
- "I've seen queries go from 30 seconds to 30 milliseconds with the right index"
- "Over-indexing slowed our data warehouse imports from 2 hours to 8 hours"

**Success Stories:**
- "Strategic indexing reduced our report generation time by 95%"
- "Proper composite indexes let us handle 10x more concurrent users"
- "Index monitoring helped us identify unused indexes consuming 50GB"

### Architecture Decisions
- "Why database companies invest heavily in index optimization"
- "How cloud databases auto-tune indexes"
- "Index strategies for different workload patterns"

## Assessment Questions

### Conceptual Understanding
1. "Why are B-Trees better than binary search trees for databases?"
2. "When might an index actually slow down a query?"
3. "How do you decide column order in a composite index?"

### Practical Application
1. "Design an indexing strategy for a social media platform"
2. "A query is slow despite having indexes - what would you check?"
3. "How would you monitor index effectiveness in production?"

### Performance Analysis
1. "Interpret this EXPLAIN plan output..."
2. "Why might the optimizer choose a sequential scan over an index scan?"
3. "What's the trade-off between index selectivity and maintenance cost?"

## Advanced Topics for Accelerated Learners

### Specialized Index Types
```sql
-- Hash indexes for equality
CREATE INDEX USING hash ON table(column);

-- Partial indexes for filtered data
CREATE INDEX ON orders(customer_id) WHERE status = 'active';

-- Expression indexes
CREATE INDEX ON customers(UPPER(email));

-- GIN indexes for arrays/JSON
CREATE INDEX USING gin ON documents(tags);
```

### Index Maintenance
```sql
-- Monitor index bloat
SELECT 
    schemaname,
    tablename,
    indexname,
    pg_size_pretty(pg_relation_size(indexname::regclass)) as size
FROM pg_indexes
ORDER BY pg_relation_size(indexname::regclass) DESC;

-- Rebuild indexes
REINDEX INDEX index_name;
REINDEX TABLE table_name;
```

## Week 8 Success Criteria

### Minimum Viable Understanding
- [ ] Understands why indexes improve query performance
- [ ] Can create basic indexes on appropriate columns
- [ ] Can read simple EXPLAIN plans
- [ ] Knows the trade-offs of indexing
- [ ] Understands B-Tree structure conceptually

### Stretch Goals
- [ ] Can design composite index strategies
- [ ] Comfortable with specialized index types
- [ ] Can optimize queries using index analysis
- [ ] Understands index maintenance requirements
- [ ] Can monitor index usage and effectiveness

## Common Anti-Patterns to Address

### Over-Indexing
```sql
-- Bad: Index on every column
CREATE INDEX ON products(id);          -- Redundant (primary key)
CREATE INDEX ON products(name);        -- Maybe needed
CREATE INDEX ON products(description); -- Probably not needed
CREATE INDEX ON products(created_at);  -- Depends on queries
CREATE INDEX ON products(updated_at);  -- Likely redundant
```

### Poor Composite Index Design
```sql
-- Bad: Wrong column order
CREATE INDEX ON orders(order_date, customer_id, status);

-- Good: Most selective first, or query pattern based
CREATE INDEX ON orders(status, customer_id, order_date);
```

## Follow-up Resources

### For Additional Practice
- [Use The Index, Luke!](https://use-the-index-luke.com/) - Comprehensive indexing guide
- [PostgreSQL Index Types](https://www.postgresql.org/docs/current/indexes-types.html)
- [B-Tree Visualization](https://www.cs.usfca.edu/~galles/visualization/BTree.html)

### For Performance Monitoring
- [pg_stat_statements setup guide](https://www.postgresql.org/docs/current/pgstatstatements.html)
- [Index usage monitoring queries](https://wiki.postgresql.org/wiki/Index_Maintenance)

## Mid-Week Check-in Template

```
Hi [Name],

How's your indexing adventure going?

Quick pulse check:
1. Are the B-Tree concepts making sense, or should we focus more on practical usage?
2. Have you been able to see dramatic performance improvements with indexes?
3. Any confusion about when to create indexes vs when not to?
4. How comfortable are you getting with EXPLAIN plans?

Pro tip: Don't worry about memorizing B-Tree algorithms. Focus on understanding that balanced trees give consistent O(log n) performance, which is why indexes are so effective!

Ready to help with any indexing puzzles,
[Your name]
```

## Notes Section

**Student's Performance Analysis Skills:**
- 

**B-Tree Understanding Level:**
- 

**Index Strategy Thinking:**
- 

**EXPLAIN Plan Comfort:**
- 

**Real-world Connections Made:**
- 

---

**Week 8 Focus**: Indexing is where database theory meets practical performance optimization. Help them see indexes as powerful tools, not magic - with clear trade-offs and strategic considerations.