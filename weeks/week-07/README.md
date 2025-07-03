# Week 7: Database Architecture and Storage Engines

## Learning Objectives
By the end of this week, you will:
- Understand database system architecture components
- Learn about different storage engines and their characteristics
- Explore how databases store data on disk
- Understand buffer management and caching strategies
- Learn about database file organization
- Analyze storage requirements and optimization

## Learning Materials

### 📖 Reading Materials
1. **Database Architecture**
   - [Database System Concepts - Architecture](https://www.db-book.com/)
   - [PostgreSQL Architecture Overview](https://www.postgresql.org/docs/current/tutorial-arch.html)

2. **Storage Engines**
   - [MySQL Storage Engines](https://dev.mysql.com/doc/refman/8.0/en/storage-engines.html)
   - [PostgreSQL Storage](https://www.postgresql.org/docs/current/storage.html)

3. **Storage Fundamentals**
   - [Database Storage Structures](https://use-the-index-luke.com/sql/anatomy)
   - [File Organization Methods](https://www.geeksforgeeks.org/file-organization-in-dbms/)

### 🎥 Video Resources
- [Database Architecture Explained](https://www.youtube.com/watch?v=1x6lQOl6-lc)
- [How Databases Store Data](https://www.youtube.com/watch?v=1qvgXKcjJ8g)

## Core Concepts

### Database System Architecture

#### Three-Tier Architecture
```
┌─────────────────────┐
│   Client Tier       │  ← Applications, Web browsers
│   (Presentation)    │
├─────────────────────┤
│   Application Tier  │  ← Business logic, Web servers
│   (Logic)           │
├─────────────────────┤
│   Data Tier         │  ← Database server
│   (Storage)         │
└─────────────────────┘
```

#### Database Engine Components
1. **Query Processor**
   - SQL Parser
   - Query Optimizer
   - Execution Engine

2. **Storage Manager**
   - Buffer Manager
   - File Manager
   - Index Manager

3. **Transaction Manager**
   - Concurrency Control
   - Recovery Manager
   - Lock Manager

## Hands-on Exercises

### Exercise 1: Exploring Database Architecture
```sql
-- PostgreSQL system information
SELECT version();

-- Check database configuration
SELECT name, setting, context, short_desc
FROM pg_settings
WHERE category = 'Resource Usage - Memory'
ORDER BY name;

-- Buffer cache statistics
SELECT 
    schemaname,
    tablename,
    attname,
    null_frac,
    avg_width,
    n_distinct
FROM pg_stats
WHERE tablename = 'orders'
ORDER BY schemaname, tablename, attname;

-- Database size and object counts
SELECT 
    pg_database.datname as database_name,
    pg_size_pretty(pg_database_size(pg_database.datname)) as size
FROM pg_database;

-- Table and index sizes
SELECT 
    schemaname,
    tablename,
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) as total_size,
    pg_size_pretty(pg_relation_size(schemaname||'.'||tablename)) as table_size,
    pg_size_pretty(pg_indexes_size(schemaname||'.'||tablename)) as index_size
FROM pg_tables
WHERE schemaname = 'public'
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;
```

### Exercise 2: Storage Engine Analysis
```sql
-- MySQL storage engines (if available)
-- SHOW ENGINES;

-- PostgreSQL table storage parameters
SELECT 
    t.tablename,
    t.hasindexes,
    t.hasrules,
    t.hastriggers,
    s.n_tup_ins,
    s.n_tup_upd,
    s.n_tup_del,
    s.n_live_tup,
    s.n_dead_tup
FROM pg_tables t
LEFT JOIN pg_stat_user_tables s ON t.tablename = s.relname
WHERE t.schemaname = 'public';

-- Check table storage options
SELECT 
    schemaname,
    tablename,
    reloptions
FROM pg_tables
WHERE schemaname = 'public'
AND reloptions IS NOT NULL;
```

### Exercise 3: File Organization Analysis
```sql
-- Create tables with different storage characteristics
CREATE TABLE heap_table (
    id SERIAL PRIMARY KEY,
    data TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE clustered_table (
    id INTEGER PRIMARY KEY,
    data TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create clustered index
CLUSTER clustered_table USING clustered_table_pkey;

-- Insert test data
INSERT INTO heap_table (data)
SELECT 'Sample data row ' || generate_series(1, 10000);

INSERT INTO clustered_table (id, data)
SELECT 
    generate_series(1, 10000),
    'Sample data row ' || generate_series(1, 10000);

-- Analyze storage patterns
ANALYZE heap_table;
ANALYZE clustered_table;

-- Compare storage statistics
SELECT 
    'heap_table' as table_type,
    pg_size_pretty(pg_total_relation_size('heap_table')) as total_size,
    pg_size_pretty(pg_relation_size('heap_table')) as table_size
UNION ALL
SELECT 
    'clustered_table' as table_type,
    pg_size_pretty(pg_total_relation_size('clustered_table')) as total_size,
    pg_size_pretty(pg_relation_size('clustered_table')) as table_size;
```

### Exercise 4: Buffer Management
```sql
-- Check buffer cache usage
SELECT 
    schemaname,
    tablename,
    heap_blks_read,
    heap_blks_hit,
    CASE 
        WHEN heap_blks_read + heap_blks_hit > 0 
        THEN ROUND(heap_blks_hit * 100.0 / (heap_blks_read + heap_blks_hit), 2)
        ELSE 0 
    END as cache_hit_ratio
FROM pg_statio_user_tables
WHERE schemaname = 'public'
ORDER BY heap_blks_read + heap_blks_hit DESC;

-- Buffer cache statistics
SELECT 
    name,
    setting,
    unit,
    short_desc
FROM pg_settings
WHERE name IN ('shared_buffers', 'effective_cache_size', 'work_mem')
ORDER BY name;
```

## Weekly Project: Storage Engine Comparison

Build a comprehensive analysis comparing different storage approaches:

1. **Storage Analysis**: Compare heap vs clustered storage
2. **Performance Testing**: Measure access patterns and performance
3. **Optimization**: Implement storage optimizations

**Starter Code**: See `storage-engine-analysis-starter.sql`

## Advanced Concepts

### Page Structure
```sql
-- Examine page-level information
SELECT 
    schemaname,
    tablename,
    n_tup_ins,
    n_tup_upd,
    n_tup_del,
    n_live_tup,
    n_dead_tup,
    ROUND(n_dead_tup * 100.0 / GREATEST(n_live_tup + n_dead_tup, 1), 2) as dead_tuple_ratio
FROM pg_stat_user_tables
WHERE schemaname = 'public'
ORDER BY dead_tuple_ratio DESC;

-- Check for bloat
SELECT 
    schemaname,
    tablename,
    n_dead_tup,
    n_live_tup,
    ROUND(n_dead_tup * 100.0 / GREATEST(n_live_tup + n_dead_tup, 1), 2) as bloat_ratio
FROM pg_stat_user_tables
WHERE schemaname = 'public'
AND n_dead_tup > 0
ORDER BY bloat_ratio DESC;
```

### Storage Optimization
```sql
-- VACUUM and ANALYZE operations
VACUUM ANALYZE orders;

-- Check last vacuum/analyze times
SELECT 
    schemaname,
    tablename,
    last_vacuum,
    last_autovacuum,
    last_analyze,
    last_autoanalyze
FROM pg_stat_user_tables
WHERE schemaname = 'public'
ORDER BY tablename;

-- Storage parameters for optimization
ALTER TABLE orders SET (
    fillfactor = 80,
    autovacuum_vacuum_scale_factor = 0.1,
    autovacuum_analyze_scale_factor = 0.05
);
```

## Performance Considerations

### Storage Layout Optimization
- **Row vs Column Storage**: When to use each approach
- **Partitioning**: Horizontal and vertical partitioning strategies
- **Clustering**: Physical ordering of data
- **Compression**: Data compression techniques

### Buffer Pool Tuning
- **Hit Ratio Optimization**: Achieving high cache hit ratios
- **Working Set Size**: Understanding memory requirements
- **Prefetching**: Anticipating data access patterns

## Self-Assessment

### Quiz Questions
1. What are the main components of a database engine?
2. How does a buffer manager work?
3. What's the difference between heap and clustered storage?
4. How do you measure storage efficiency?
5. What factors affect buffer cache performance?

### Practical Exercises
1. Analyze the storage requirements for a large table
2. Compare performance of different storage organizations
3. Optimize buffer cache settings for a workload
4. Design a storage layout for a specific use case
5. Implement a storage monitoring system

### Reflection Questions
- How do storage engines affect query performance?
- What are the trade-offs between different file organizations?
- How do you choose the right storage parameters?

## Next Week Preview
Week 8 will cover indexing and B-Trees, exploring how databases speed up data access through various indexing strategies.

## Additional Resources
- [Database Internals Book](https://www.databass.dev/)
- [PostgreSQL Internals](https://www.postgresql.org/docs/current/internals.html)
- [Storage Engine Architecture](https://dev.mysql.com/doc/internals/en/storage-engines.html)

## FAQ
**Q: How do I choose between different storage engines?**
A: Consider your workload characteristics: read-heavy vs write-heavy, transaction requirements, and consistency needs.

**Q: What's the impact of page size on performance?**
A: Larger pages reduce I/O operations but may increase memory usage and reduce cache efficiency.

**Q: How do I monitor storage performance?**
A: Use database-specific tools to monitor buffer hit ratios, I/O patterns, and storage utilization.

**Q: When should I use compression?**
A: Consider compression for read-heavy workloads with large datasets where storage space is a concern.