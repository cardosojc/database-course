# Week 8: Indexing and B-Trees

## Learning Objectives
By the end of this week, you will:
- Understand different types of database indexes
- Master B-Tree structure and operations
- Learn about hash indexes, bitmap indexes, and other specialized indexes
- Understand index selection and optimization strategies
- Analyze query execution plans
- Implement effective indexing strategies

## Learning Materials

### 📖 Reading Materials
1. **Index Fundamentals**
   - [Database Index Basics](https://use-the-index-luke.com/)
   - [PostgreSQL Indexes](https://www.postgresql.org/docs/current/indexes.html)

2. **B-Tree Structure**
   - [B-Tree Data Structure](https://www.geeksforgeeks.org/b-tree-set-1-introduction-2/)
   - [B-Tree Operations](https://www.cs.usfca.edu/~galles/visualization/BTree.html)

3. **Index Types**
   - [PostgreSQL Index Types](https://www.postgresql.org/docs/current/indexes-types.html)
   - [Index Selection Guide](https://www.postgresql.org/docs/current/indexes-intro.html)

### 🎥 Video Resources
- [Database Indexes Explained](https://www.youtube.com/watch?v=YuRO9-rOgv4)
- [B-Trees Visualization](https://www.youtube.com/watch?v=C_q5ccN84C8)

## Core Concepts

### Index Types Overview

#### 1. B-Tree Indexes (Default)
- **Use Case**: Equality and range queries
- **Structure**: Balanced tree with sorted keys
- **Operations**: O(log n) search, insert, delete

#### 2. Hash Indexes
- **Use Case**: Equality queries only
- **Structure**: Hash table with buckets
- **Operations**: O(1) average case lookup

#### 3. GiST (Generalized Search Tree)
- **Use Case**: Geometric data, full-text search
- **Structure**: Balanced tree with custom operations
- **Operations**: Supports various data types

#### 4. GIN (Generalized Inverted Index)
- **Use Case**: Array data, full-text search
- **Structure**: Inverted index structure
- **Operations**: Optimized for multiple values per row

#### 5. BRIN (Block Range Index)
- **Use Case**: Large tables with natural ordering
- **Structure**: Summary information per block range
- **Operations**: Minimal storage overhead

## Hands-on Exercises

### Exercise 1: Basic Index Operations
```sql
-- Create test table with sample data
CREATE TABLE performance_test (
    id SERIAL PRIMARY KEY,
    user_id INTEGER,
    email VARCHAR(100),
    created_at TIMESTAMP,
    status VARCHAR(20),
    score INTEGER,
    description TEXT
);

-- Insert test data
INSERT INTO performance_test (user_id, email, created_at, status, score, description)
SELECT 
    (random() * 1000)::INTEGER + 1,
    'user' || generate_series(1, 100000) || '@example.com',
    NOW() - (random() * INTERVAL '365 days'),
    CASE (random() * 3)::INTEGER
        WHEN 0 THEN 'active'
        WHEN 1 THEN 'inactive'
        ELSE 'pending'
    END,
    (random() * 100)::INTEGER,
    'Description for record ' || generate_series(1, 100000)
FROM generate_series(1, 100000);

-- Analyze table
ANALYZE performance_test;

-- Query without index
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM performance_test WHERE user_id = 500;

-- Create B-tree index
CREATE INDEX idx_performance_test_user_id ON performance_test(user_id);

-- Query with index
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM performance_test WHERE user_id = 500;

-- Composite index
CREATE INDEX idx_performance_test_status_score ON performance_test(status, score);

-- Query using composite index
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM performance_test 
WHERE status = 'active' AND score > 80;
```

### Exercise 2: Index Types and Use Cases
```sql
-- B-tree index for range queries
CREATE INDEX idx_performance_test_created_at ON performance_test(created_at);

-- Test range query
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM performance_test 
WHERE created_at BETWEEN '2024-01-01' AND '2024-12-31';

-- Hash index for equality queries
CREATE INDEX idx_performance_test_email_hash ON performance_test USING hash(email);

-- Test equality query
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM performance_test WHERE email = 'user50000@example.com';

-- Partial index for filtered queries
CREATE INDEX idx_performance_test_active_users ON performance_test(user_id) 
WHERE status = 'active';

-- Test partial index
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM performance_test 
WHERE status = 'active' AND user_id = 500;

-- Expression index
CREATE INDEX idx_performance_test_upper_email ON performance_test(UPPER(email));

-- Test expression index
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM performance_test 
WHERE UPPER(email) = 'USER50000@EXAMPLE.COM';
```

### Exercise 3: B-Tree Structure Analysis
```sql
-- Install pageinspect extension for B-tree analysis
CREATE EXTENSION IF NOT EXISTS pageinspect;

-- Get index information
SELECT 
    schemaname,
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE tablename = 'performance_test'
ORDER BY indexname;

-- Analyze B-tree structure
SELECT 
    indexname,
    pg_size_pretty(pg_relation_size(indexname::regclass)) as size,
    pg_relation_size(indexname::regclass) as size_bytes
FROM pg_indexes
WHERE tablename = 'performance_test'
ORDER BY pg_relation_size(indexname::regclass) DESC;

-- B-tree statistics
SELECT 
    schemaname,
    tablename,
    attname,
    null_frac,
    avg_width,
    n_distinct,
    most_common_vals,
    most_common_freqs
FROM pg_stats
WHERE tablename = 'performance_test'
AND attname IN ('user_id', 'status', 'score')
ORDER BY attname;
```

### Exercise 4: Index Performance Analysis
```sql
-- Index usage statistics
SELECT 
    schemaname,
    tablename,
    indexname,
    idx_tup_read,
    idx_tup_fetch,
    idx_blks_read,
    idx_blks_hit,
    CASE 
        WHEN idx_blks_read + idx_blks_hit > 0 
        THEN ROUND(idx_blks_hit * 100.0 / (idx_blks_read + idx_blks_hit), 2)
        ELSE 0 
    END as cache_hit_ratio
FROM pg_stat_user_indexes
WHERE schemaname = 'public'
ORDER BY idx_tup_read DESC;

-- Unused indexes
SELECT 
    schemaname,
    tablename,
    indexname,
    idx_tup_read,
    idx_tup_fetch
FROM pg_stat_user_indexes
WHERE schemaname = 'public'
AND idx_tup_read = 0
AND idx_tup_fetch = 0;

-- Index bloat analysis
SELECT 
    schemaname,
    tablename,
    indexname,
    pg_size_pretty(pg_relation_size(indexname::regclass)) as size
FROM pg_indexes
WHERE schemaname = 'public'
ORDER BY pg_relation_size(indexname::regclass) DESC;
```

## Weekly Project: Index Optimization System

Build a comprehensive index optimization system:

1. **Index Analysis**: Analyze existing indexes and their usage
2. **Performance Testing**: Compare different indexing strategies
3. **Optimization Recommendations**: Suggest index improvements

**Starter Code**: See `index-optimization-starter.sql`

## Advanced Indexing Strategies

### Multi-Column Indexes
```sql
-- Column order matters
CREATE INDEX idx_multi_col_1 ON performance_test(status, score, created_at);
CREATE INDEX idx_multi_col_2 ON performance_test(created_at, status, score);

-- Test queries to see which index is used
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM performance_test 
WHERE status = 'active' AND score > 80;

EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM performance_test 
WHERE created_at > '2024-01-01' AND status = 'active';
```

### Covering Indexes
```sql
-- Include columns for index-only scans
CREATE INDEX idx_covering ON performance_test(user_id) 
INCLUDE (email, created_at, status);

-- Test covering index
EXPLAIN (ANALYZE, BUFFERS) 
SELECT user_id, email, created_at, status 
FROM performance_test 
WHERE user_id = 500;
```

### Functional Indexes
```sql
-- Index on function result
CREATE INDEX idx_year_created ON performance_test(EXTRACT(YEAR FROM created_at));

-- Query using functional index
EXPLAIN (ANALYZE, BUFFERS) 
SELECT * FROM performance_test 
WHERE EXTRACT(YEAR FROM created_at) = 2024;
```

## Index Maintenance

### Monitoring Index Health
```sql
-- Check index bloat
SELECT 
    schemaname,
    tablename,
    indexname,
    pg_size_pretty(pg_relation_size(indexname::regclass)) as index_size,
    pg_size_pretty(pg_table_size(tablename::regclass)) as table_size
FROM pg_indexes
WHERE schemaname = 'public'
ORDER BY pg_relation_size(indexname::regclass) DESC;

-- Rebuild bloated indexes
REINDEX INDEX idx_performance_test_user_id;
```

### Index Optimization
```sql
-- Analyze index selectivity
SELECT 
    attname,
    n_distinct,
    CASE 
        WHEN n_distinct > 0 THEN n_distinct / reltuples
        ELSE 0
    END as selectivity
FROM pg_stats
JOIN pg_class ON pg_stats.tablename = pg_class.relname
WHERE tablename = 'performance_test'
AND attname IN ('user_id', 'status', 'score');
```

## Self-Assessment

### Quiz Questions
1. What is the time complexity of B-tree operations?
2. When should you use a hash index vs B-tree index?
3. How do you determine if an index is being used?
4. What's the difference between clustered and non-clustered indexes?
5. How does index selectivity affect performance?

### Practical Exercises
1. Design an indexing strategy for a specific query workload
2. Analyze and optimize slow queries using indexes
3. Compare performance of different index types
4. Implement a monitoring system for index usage
5. Create a maintenance plan for index health

### Reflection Questions
- How do you balance index benefits vs overhead?
- What factors influence index design decisions?
- How do you monitor and maintain index performance?

## Next Week Preview
Week 9 will cover query processing and optimization, exploring how databases parse, optimize, and execute queries.

## Additional Resources
- [Use The Index, Luke!](https://use-the-index-luke.com/)
- [PostgreSQL Index Tuning](https://www.postgresql.org/docs/current/indexes.html)
- [B-Tree Visualization](https://www.cs.usfca.edu/~galles/visualization/BTree.html)

## FAQ
**Q: How many indexes should I create on a table?**
A: Balance query performance with write performance. Too many indexes slow down writes.

**Q: Should I always use composite indexes?**
A: Use composite indexes when you frequently query multiple columns together. Order matters.

**Q: How do I know if an index is worth keeping?**
A: Monitor index usage statistics and remove unused indexes.

**Q: What's the difference between REINDEX and VACUUM?**
A: REINDEX rebuilds the index structure. VACUUM removes dead tuples from indexes.