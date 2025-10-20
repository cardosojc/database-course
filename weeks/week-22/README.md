# Week 22: Performance Tuning and Monitoring

## Learning Objectives
By the end of this week, you will:
- Master query performance analysis and optimization
- Learn database monitoring and observability
- Understand query execution plans and optimization
- Implement effective indexing strategies
- Tune database configuration parameters
- Handle slow queries and bottlenecks
- Design performance testing and benchmarking
- Monitor and optimize resource utilization

## Learning Objectives
By the end of this week, you will:
- Master query performance analysis with EXPLAIN
- Implement comprehensive database monitoring
- Optimize slow queries and identify bottlenecks
- Tune PostgreSQL configuration parameters
- Monitor resource utilization (CPU, memory, I/O)
- Design effective performance testing strategies
- Implement alerting and incident response
- Use profiling tools and metrics collection

## Learning Materials

### 📖 Reading Materials
1. **Performance Tuning Fundamentals**
   - [PostgreSQL Performance Tuning](https://wiki.postgresql.org/wiki/Performance_Optimization)
   - [Query Optimization Techniques](https://www.postgresql.org/docs/current/performance-tips.html)

2. **Monitoring and Observability**
   - [PostgreSQL Statistics Collector](https://www.postgresql.org/docs/current/monitoring-stats.html)
   - [pg_stat_statements](https://www.postgresql.org/docs/current/pgstatstatements.html)

3. **Index Optimization**
   - [Index Types and Usage](https://www.postgresql.org/docs/current/indexes-types.html)
   - [Index Maintenance](https://www.postgresql.org/docs/current/routine-vacuuming.html)

### 🎥 Video Resources
- [PostgreSQL Query Optimization](https://www.youtube.com/watch?v=clrtT_4WBAw)
- [Database Performance Tuning](https://www.youtube.com/watch?v=HubezKbFL7E)

## Core Concepts

### Query Execution Analysis

#### EXPLAIN Command
- Shows query execution plan
- Estimates costs and rows
- No actual execution

#### EXPLAIN ANALYZE
- Executes query and shows actual stats
- Compares estimates vs reality
- Shows timing information

#### Key Metrics
- **Cost**: Estimated resource usage
- **Rows**: Expected/actual row count
- **Width**: Average row size in bytes
- **Time**: Execution time

### Performance Bottlenecks

#### Common Issues
- Missing indexes
- Inefficient queries
- Table bloat
- Lock contention
- Poor configuration
- Resource constraints

#### Symptoms
- Slow query response
- High CPU usage
- Excessive I/O
- Connection saturation
- Lock timeouts

### Monitoring Categories

#### Database Metrics
- Connections (active, idle)
- Transactions per second
- Query throughput
- Cache hit ratio

#### Query Metrics
- Execution time
- Rows scanned
- Lock wait time
- I/O operations

#### System Metrics
- CPU utilization
- Memory usage
- Disk I/O
- Network traffic

## Hands-on Exercises

### Exercise 1: Query Performance Analysis
```sql
-- Enable pg_stat_statements extension
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

-- Create test tables
CREATE TABLE orders_large (
    order_id BIGSERIAL PRIMARY KEY,
    customer_id INTEGER NOT NULL,
    order_date TIMESTAMP NOT NULL,
    total_amount NUMERIC(12, 2),
    status VARCHAR(20),
    shipping_address TEXT,
    notes TEXT
);

CREATE TABLE order_items_large (
    item_id BIGSERIAL PRIMARY KEY,
    order_id BIGINT NOT NULL,
    product_id INTEGER NOT NULL,
    quantity INTEGER,
    unit_price NUMERIC(10, 2)
);

-- Generate large dataset
INSERT INTO orders_large (customer_id, order_date, total_amount, status, shipping_address)
SELECT
    (random() * 10000)::INTEGER + 1,
    '2020-01-01'::TIMESTAMP + (random() * INTERVAL '4 years'),
    (random() * 1000)::NUMERIC(12, 2),
    CASE (random() * 3)::INTEGER
        WHEN 0 THEN 'pending'
        WHEN 1 THEN 'shipped'
        ELSE 'delivered'
    END,
    'Address ' || generate_series
FROM generate_series(1, 1000000);

INSERT INTO order_items_large (order_id, product_id, quantity, unit_price)
SELECT
    (random() * 1000000)::BIGINT + 1,
    (random() * 5000)::INTEGER + 1,
    (random() * 10)::INTEGER + 1,
    (random() * 200)::NUMERIC(10, 2)
FROM generate_series(1, 5000000);

-- Analyze tables
ANALYZE orders_large;
ANALYZE order_items_large;

-- Query WITHOUT index
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT o.order_id, o.customer_id, o.total_amount, o.order_date
FROM orders_large o
WHERE o.customer_id = 5000
  AND o.order_date >= '2024-01-01'
ORDER BY o.order_date DESC
LIMIT 100;

-- Create appropriate indexes
CREATE INDEX idx_orders_customer_date ON orders_large(customer_id, order_date DESC);
CREATE INDEX idx_order_items_order ON order_items_large(order_id);
CREATE INDEX idx_order_items_product ON order_items_large(product_id);

-- Query WITH index
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT o.order_id, o.customer_id, o.total_amount, o.order_date
FROM orders_large o
WHERE o.customer_id = 5000
  AND o.order_date >= '2024-01-01'
ORDER BY o.order_date DESC
LIMIT 100;

-- Analyze join performance
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    o.order_id,
    o.customer_id,
    COUNT(oi.item_id) AS item_count,
    SUM(oi.quantity * oi.unit_price) AS calculated_total
FROM orders_large o
JOIN order_items_large oi ON o.order_id = oi.order_id
WHERE o.order_date >= '2024-01-01'
GROUP BY o.order_id, o.customer_id
HAVING SUM(oi.quantity * oi.unit_price) > 500
LIMIT 1000;

-- Function to analyze query performance
CREATE OR REPLACE FUNCTION analyze_query_performance(
    p_query TEXT
)
RETURNS TABLE(
    operation TEXT,
    cost NUMERIC,
    actual_time NUMERIC,
    rows_estimate BIGINT,
    rows_actual BIGINT,
    accuracy_percent NUMERIC
) AS $$
BEGIN
    RETURN QUERY
    WITH explain_output AS (
        SELECT jsonb_array_elements(
            (SELECT to_jsonb(explain_result)
             FROM (SELECT * FROM json_to_recordset(
                 ('[' || regexp_replace(
                     (SELECT string_agg(line, E'\n')
                      FROM (SELECT regexp_replace(line, '^\s+', '', 'g') AS line
                            FROM regexp_split_to_table(p_query, E'\n') AS line
                            WHERE line != '') subq),
                     E'\n', ',', 'g'
                 ) || ']')::JSON
             ) AS x(plan TEXT)) explain_result
            )
        ) AS plan
    )
    SELECT
        plan->>'Node Type' AS operation,
        (plan->>'Total Cost')::NUMERIC AS cost,
        (plan->>'Actual Total Time')::NUMERIC AS actual_time,
        (plan->>'Plan Rows')::BIGINT AS rows_estimate,
        (plan->>'Actual Rows')::BIGINT AS rows_actual,
        ROUND(
            CASE
                WHEN (plan->>'Plan Rows')::BIGINT > 0
                THEN ((plan->>'Actual Rows')::NUMERIC / (plan->>'Plan Rows')::NUMERIC * 100)
                ELSE 0
            END,
            2
        ) AS accuracy_percent
    FROM explain_output;
END;
$$ LANGUAGE plpgsql;
```

### Exercise 2: Monitoring Query Performance
```sql
-- View top slow queries
SELECT
    query,
    calls,
    ROUND(total_exec_time::NUMERIC, 2) AS total_time_ms,
    ROUND(mean_exec_time::NUMERIC, 2) AS avg_time_ms,
    ROUND(max_exec_time::NUMERIC, 2) AS max_time_ms,
    ROUND((100 * total_exec_time / SUM(total_exec_time) OVER ())::NUMERIC, 2) AS percent_total_time,
    rows,
    ROUND((100 * shared_blks_hit / NULLIF(shared_blks_hit + shared_blks_read, 0))::NUMERIC, 2) AS cache_hit_ratio
FROM pg_stat_statements
WHERE query NOT LIKE '%pg_stat_statements%'
ORDER BY total_exec_time DESC
LIMIT 20;

-- View current active queries
SELECT
    pid,
    usename,
    application_name,
    client_addr,
    state,
    NOW() - query_start AS duration,
    query,
    wait_event_type,
    wait_event
FROM pg_stat_activity
WHERE state != 'idle'
  AND query NOT LIKE '%pg_stat_activity%'
ORDER BY duration DESC;

-- Find queries causing blocking
SELECT
    blocked_locks.pid AS blocked_pid,
    blocked_activity.usename AS blocked_user,
    blocking_locks.pid AS blocking_pid,
    blocking_activity.usename AS blocking_user,
    blocked_activity.query AS blocked_statement,
    blocking_activity.query AS blocking_statement,
    blocked_activity.application_name AS blocked_application
FROM pg_catalog.pg_locks blocked_locks
JOIN pg_catalog.pg_stat_activity blocked_activity ON blocked_activity.pid = blocked_locks.pid
JOIN pg_catalog.pg_locks blocking_locks
    ON blocking_locks.locktype = blocked_locks.locktype
    AND blocking_locks.database IS NOT DISTINCT FROM blocked_locks.database
    AND blocking_locks.relation IS NOT DISTINCT FROM blocked_locks.relation
    AND blocking_locks.page IS NOT DISTINCT FROM blocked_locks.page
    AND blocking_locks.tuple IS NOT DISTINCT FROM blocked_locks.tuple
    AND blocking_locks.virtualxid IS NOT DISTINCT FROM blocked_locks.virtualxid
    AND blocking_locks.transactionid IS NOT DISTINCT FROM blocked_locks.transactionid
    AND blocking_locks.classid IS NOT DISTINCT FROM blocked_locks.classid
    AND blocking_locks.objid IS NOT DISTINCT FROM blocked_locks.objid
    AND blocking_locks.objsubid IS NOT DISTINCT FROM blocked_locks.objsubid
    AND blocking_locks.pid != blocked_locks.pid
JOIN pg_catalog.pg_stat_activity blocking_activity ON blocking_activity.pid = blocking_locks.pid
WHERE NOT blocked_locks.granted;

-- Cache hit ratio monitoring
SELECT
    'index hit rate' AS name,
    ROUND((SUM(idx_blks_hit) / NULLIF(SUM(idx_blks_hit + idx_blks_read), 0) * 100)::NUMERIC, 2) AS ratio
FROM pg_statio_user_indexes

UNION ALL

SELECT
    'table hit rate' AS name,
    ROUND((SUM(heap_blks_hit) / NULLIF(SUM(heap_blks_hit + heap_blks_read), 0) * 100)::NUMERIC, 2) AS ratio
FROM pg_statio_user_tables

UNION ALL

SELECT
    'overall cache hit rate' AS name,
    ROUND((SUM(blks_hit) / NULLIF(SUM(blks_hit + blks_read), 0) * 100)::NUMERIC, 2) AS ratio
FROM pg_stat_database;

-- Table bloat analysis
SELECT
    schemaname,
    tablename,
    pg_size_pretty(pg_total_relation_size(schemaname || '.' || tablename)) AS total_size,
    pg_size_pretty(pg_relation_size(schemaname || '.' || tablename)) AS table_size,
    pg_size_pretty(pg_total_relation_size(schemaname || '.' || tablename) -
                   pg_relation_size(schemaname || '.' || tablename)) AS indexes_size,
    n_live_tup,
    n_dead_tup,
    ROUND((n_dead_tup::NUMERIC / NULLIF(n_live_tup + n_dead_tup, 0) * 100), 2) AS dead_tuple_percent,
    last_vacuum,
    last_autovacuum,
    last_analyze,
    last_autoanalyze
FROM pg_stat_user_tables
ORDER BY n_dead_tup DESC;

-- Index usage statistics
SELECT
    schemaname,
    tablename,
    indexname,
    idx_scan,
    idx_tup_read,
    idx_tup_fetch,
    pg_size_pretty(pg_relation_size(indexrelid)) AS index_size,
    CASE
        WHEN idx_scan = 0 THEN 'Unused'
        WHEN idx_scan < 100 THEN 'Rarely used'
        ELSE 'Frequently used'
    END AS usage_category
FROM pg_stat_user_indexes
ORDER BY idx_scan ASC, pg_relation_size(indexrelid) DESC;
```

### Exercise 3: Performance Monitoring Views
```sql
-- Create performance monitoring schema
CREATE SCHEMA IF NOT EXISTS monitoring;

-- Performance snapshot table
CREATE TABLE monitoring.performance_snapshots (
    snapshot_id BIGSERIAL PRIMARY KEY,
    snapshot_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    total_connections INTEGER,
    active_connections INTEGER,
    idle_connections INTEGER,
    tps NUMERIC,
    cache_hit_ratio NUMERIC,
    avg_query_time_ms NUMERIC,
    slow_query_count INTEGER,
    deadlock_count INTEGER
);

-- Function to capture performance snapshot
CREATE OR REPLACE FUNCTION monitoring.capture_snapshot()
RETURNS BIGINT AS $$
DECLARE
    snapshot_id BIGINT;
    v_total_conn INTEGER;
    v_active_conn INTEGER;
    v_idle_conn INTEGER;
    v_cache_hit NUMERIC;
    v_avg_query_time NUMERIC;
    v_slow_queries INTEGER;
BEGIN
    -- Gather metrics
    SELECT
        COUNT(*),
        COUNT(*) FILTER (WHERE state = 'active'),
        COUNT(*) FILTER (WHERE state = 'idle')
    INTO v_total_conn, v_active_conn, v_idle_conn
    FROM pg_stat_activity;

    SELECT ROUND((SUM(blks_hit) / NULLIF(SUM(blks_hit + blks_read), 0) * 100)::NUMERIC, 2)
    INTO v_cache_hit
    FROM pg_stat_database;

    SELECT ROUND(AVG(mean_exec_time)::NUMERIC, 2)
    INTO v_avg_query_time
    FROM pg_stat_statements
    WHERE calls > 10;

    SELECT COUNT(*)
    INTO v_slow_queries
    FROM pg_stat_statements
    WHERE mean_exec_time > 1000  -- Queries slower than 1 second
      AND calls > 5;

    -- Insert snapshot
    INSERT INTO monitoring.performance_snapshots (
        total_connections,
        active_connections,
        idle_connections,
        cache_hit_ratio,
        avg_query_time_ms,
        slow_query_count
    ) VALUES (
        v_total_conn,
        v_active_conn,
        v_idle_conn,
        v_cache_hit,
        v_avg_query_time,
        v_slow_queries
    ) RETURNING monitoring.performance_snapshots.snapshot_id INTO snapshot_id;

    RETURN snapshot_id;
END;
$$ LANGUAGE plpgsql;

-- Performance trend view
CREATE OR REPLACE VIEW monitoring.performance_trends AS
SELECT
    DATE_TRUNC('hour', snapshot_time) AS hour,
    ROUND(AVG(total_connections), 0) AS avg_connections,
    ROUND(AVG(active_connections), 0) AS avg_active,
    ROUND(AVG(cache_hit_ratio), 2) AS avg_cache_hit_ratio,
    ROUND(AVG(avg_query_time_ms), 2) AS avg_query_time,
    MAX(slow_query_count) AS max_slow_queries
FROM monitoring.performance_snapshots
WHERE snapshot_time >= NOW() - INTERVAL '24 hours'
GROUP BY hour
ORDER BY hour DESC;

-- Alert conditions view
CREATE OR REPLACE VIEW monitoring.alert_conditions AS
WITH latest_snapshot AS (
    SELECT * FROM monitoring.performance_snapshots
    ORDER BY snapshot_time DESC
    LIMIT 1
)
SELECT
    'High Active Connections' AS alert_type,
    'WARNING' AS severity,
    format('%s active connections (threshold: 80)', active_connections) AS message
FROM latest_snapshot
WHERE active_connections > 80

UNION ALL

SELECT
    'Low Cache Hit Ratio' AS alert_type,
    'CRITICAL' AS severity,
    format('Cache hit ratio: %s%% (threshold: 90%%)', cache_hit_ratio) AS message
FROM latest_snapshot
WHERE cache_hit_ratio < 90

UNION ALL

SELECT
    'Slow Average Query Time' AS alert_type,
    'WARNING' AS severity,
    format('Average query time: %sms (threshold: 100ms)', avg_query_time_ms) AS message
FROM latest_snapshot
WHERE avg_query_time_ms > 100

UNION ALL

SELECT
    'Many Slow Queries' AS alert_type,
    'WARNING' AS severity,
    format('%s slow queries detected', slow_query_count) AS message
FROM latest_snapshot
WHERE slow_query_count > 10;

-- Query performance history
CREATE TABLE monitoring.query_performance_history (
    history_id BIGSERIAL PRIMARY KEY,
    captured_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    query_hash TEXT,
    query_text TEXT,
    calls BIGINT,
    total_time_ms NUMERIC,
    mean_time_ms NUMERIC,
    max_time_ms NUMERIC,
    rows_returned BIGINT
);

-- Capture query performance
CREATE OR REPLACE FUNCTION monitoring.capture_query_performance()
RETURNS INTEGER AS $$
DECLARE
    captured_count INTEGER;
BEGIN
    INSERT INTO monitoring.query_performance_history (
        query_hash,
        query_text,
        calls,
        total_time_ms,
        mean_time_ms,
        max_time_ms,
        rows_returned
    )
    SELECT
        queryid::TEXT,
        query,
        calls,
        ROUND(total_exec_time::NUMERIC, 2),
        ROUND(mean_exec_time::NUMERIC, 2),
        ROUND(max_exec_time::NUMERIC, 2),
        rows
    FROM pg_stat_statements
    WHERE calls > 10
      AND mean_exec_time > 10  -- Only queries with significant time
    ORDER BY total_exec_time DESC
    LIMIT 100;

    GET DIAGNOSTICS captured_count = ROW_COUNT;
    RETURN captured_count;
END;
$$ LANGUAGE plpgsql;
```

### Exercise 4: Configuration Tuning
```sql
-- View current configuration
SELECT
    name,
    setting,
    unit,
    context,
    source,
    short_desc
FROM pg_settings
WHERE name IN (
    'shared_buffers',
    'effective_cache_size',
    'work_mem',
    'maintenance_work_mem',
    'max_connections',
    'random_page_cost',
    'effective_io_concurrency',
    'wal_buffers',
    'checkpoint_completion_target',
    'default_statistics_target'
)
ORDER BY name;

-- Calculate recommended settings based on system resources
CREATE OR REPLACE FUNCTION recommend_configuration_settings()
RETURNS TABLE(
    parameter_name TEXT,
    current_value TEXT,
    recommended_value TEXT,
    reasoning TEXT
) AS $$
DECLARE
    total_memory_gb NUMERIC;
BEGIN
    -- Simplified example - would need actual system memory
    total_memory_gb := 16;  -- Example: 16GB system

    RETURN QUERY
    SELECT
        'shared_buffers'::TEXT,
        current_setting('shared_buffers'),
        (total_memory_gb * 0.25)::TEXT || 'GB',
        '25% of total RAM'::TEXT

    UNION ALL

    SELECT
        'effective_cache_size'::TEXT,
        current_setting('effective_cache_size'),
        (total_memory_gb * 0.75)::TEXT || 'GB',
        '75% of total RAM'::TEXT

    UNION ALL

    SELECT
        'work_mem'::TEXT,
        current_setting('work_mem'),
        ((total_memory_gb * 1024 * 0.25) / GREATEST(current_setting('max_connections')::INTEGER, 100))::TEXT || 'MB',
        '25% of RAM divided by max_connections'::TEXT

    UNION ALL

    SELECT
        'maintenance_work_mem'::TEXT,
        current_setting('maintenance_work_mem'),
        (total_memory_gb * 0.05 * 1024)::TEXT || 'MB',
        '5% of total RAM'::TEXT;
END;
$$ LANGUAGE plpgsql;

-- View recommended settings
SELECT * FROM recommend_configuration_settings();

-- Connection pool analysis
CREATE OR REPLACE FUNCTION analyze_connection_pool()
RETURNS TABLE(
    state TEXT,
    count BIGINT,
    avg_duration INTERVAL,
    max_duration INTERVAL
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        sa.state::TEXT,
        COUNT(*)::BIGINT,
        AVG(NOW() - sa.state_change) AS avg_duration,
        MAX(NOW() - sa.state_change) AS max_duration
    FROM pg_stat_activity sa
    WHERE sa.pid != pg_backend_pid()
    GROUP BY sa.state
    ORDER BY count DESC;
END;
$$ LANGUAGE plpgsql;

-- Vacuum and analyze recommendations
CREATE OR REPLACE FUNCTION recommend_vacuum_analyze()
RETURNS TABLE(
    table_name TEXT,
    dead_tuple_percent NUMERIC,
    last_vacuum TIMESTAMP,
    last_analyze TIMESTAMP,
    recommendation TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        schemaname || '.' || tablename,
        ROUND((n_dead_tup::NUMERIC / NULLIF(n_live_tup + n_dead_tup, 0) * 100), 2),
        last_vacuum,
        last_analyze,
        CASE
            WHEN n_dead_tup::NUMERIC / NULLIF(n_live_tup + n_dead_tup, 0) > 0.2
            THEN 'VACUUM NEEDED - High dead tuple ratio'
            WHEN last_analyze IS NULL OR last_analyze < NOW() - INTERVAL '7 days'
            THEN 'ANALYZE NEEDED - Statistics outdated'
            WHEN last_vacuum IS NULL OR last_vacuum < NOW() - INTERVAL '7 days'
            THEN 'VACUUM RECOMMENDED - Not vacuumed recently'
            ELSE 'OK - No action needed'
        END
    FROM pg_stat_user_tables
    ORDER BY n_dead_tup DESC;
END;
$$ LANGUAGE plpgsql;

-- Execute recommended maintenance
SELECT * FROM recommend_vacuum_analyze()
WHERE recommendation != 'OK - No action needed';
```

### Exercise 5: Performance Testing and Benchmarking
```sql
-- Create benchmark function
CREATE OR REPLACE FUNCTION run_benchmark(
    p_test_name TEXT,
    p_iterations INTEGER DEFAULT 1000
)
RETURNS TABLE(
    test_name TEXT,
    iterations INTEGER,
    total_time_ms NUMERIC,
    avg_time_ms NUMERIC,
    min_time_ms NUMERIC,
    max_time_ms NUMERIC,
    stddev_ms NUMERIC
) AS $$
DECLARE
    start_time TIMESTAMP;
    end_time TIMESTAMP;
    iteration INTEGER;
    times NUMERIC[];
    exec_time NUMERIC;
BEGIN
    times := ARRAY[]::NUMERIC[];

    FOR iteration IN 1..p_iterations LOOP
        start_time := clock_timestamp();

        -- Example query to benchmark
        PERFORM COUNT(*)
        FROM orders_large
        WHERE order_date >= '2024-01-01'
          AND status = 'delivered';

        end_time := clock_timestamp();
        exec_time := EXTRACT(MILLISECOND FROM (end_time - start_time));
        times := array_append(times, exec_time);
    END LOOP;

    RETURN QUERY
    SELECT
        p_test_name,
        p_iterations,
        ROUND(SUM(t)::NUMERIC, 2),
        ROUND(AVG(t)::NUMERIC, 2),
        ROUND(MIN(t)::NUMERIC, 2),
        ROUND(MAX(t)::NUMERIC, 2),
        ROUND(STDDEV(t)::NUMERIC, 2)
    FROM unnest(times) AS t;
END;
$$ LANGUAGE plpgsql;

-- Run benchmark
SELECT * FROM run_benchmark('order_count_query', 100);

-- Load testing simulation
CREATE OR REPLACE FUNCTION simulate_concurrent_load(
    p_concurrent_users INTEGER DEFAULT 10,
    p_duration_seconds INTEGER DEFAULT 60
)
RETURNS TABLE(
    total_queries BIGINT,
    successful_queries BIGINT,
    failed_queries BIGINT,
    avg_response_time_ms NUMERIC,
    queries_per_second NUMERIC
) AS $$
DECLARE
    query_count BIGINT := 0;
    success_count BIGINT := 0;
    fail_count BIGINT := 0;
    start_time TIMESTAMP;
    end_time TIMESTAMP;
    response_times NUMERIC[] := ARRAY[]::NUMERIC[];
BEGIN
    start_time := clock_timestamp();
    end_time := start_time + (p_duration_seconds || ' seconds')::INTERVAL;

    WHILE clock_timestamp() < end_time LOOP
        BEGIN
            -- Simulate query
            PERFORM * FROM orders_large
            WHERE customer_id = (random() * 10000)::INTEGER + 1
            LIMIT 10;

            success_count := success_count + 1;
        EXCEPTION WHEN OTHERS THEN
            fail_count := fail_count + 1;
        END;

        query_count := query_count + 1;
    END LOOP;

    RETURN QUERY
    SELECT
        query_count,
        success_count,
        fail_count,
        0::NUMERIC,  -- Simplified - would track actual times
        ROUND((query_count / p_duration_seconds)::NUMERIC, 2);
END;
$$ LANGUAGE plpgsql;

-- Stress test specific query
CREATE OR REPLACE FUNCTION stress_test_query(
    p_query TEXT,
    p_duration_seconds INTEGER DEFAULT 30
)
RETURNS TABLE(
    total_executions BIGINT,
    successful BIGINT,
    failed BIGINT,
    avg_time_ms NUMERIC,
    max_time_ms NUMERIC,
    executions_per_second NUMERIC
) AS $$
DECLARE
    exec_count BIGINT := 0;
    success_count BIGINT := 0;
    fail_count BIGINT := 0;
    start_ts TIMESTAMP;
    end_ts TIMESTAMP;
    exec_start TIMESTAMP;
    exec_end TIMESTAMP;
    times NUMERIC[] := ARRAY[]::NUMERIC[];
    exec_time NUMERIC;
BEGIN
    start_ts := clock_timestamp();
    end_ts := start_ts + (p_duration_seconds || ' seconds')::INTERVAL;

    WHILE clock_timestamp() < end_ts LOOP
        BEGIN
            exec_start := clock_timestamp();
            EXECUTE p_query;
            exec_end := clock_timestamp();

            exec_time := EXTRACT(MILLISECOND FROM (exec_end - exec_start));
            times := array_append(times, exec_time);

            success_count := success_count + 1;
        EXCEPTION WHEN OTHERS THEN
            fail_count := fail_count + 1;
        END;

        exec_count := exec_count + 1;
    END LOOP;

    RETURN QUERY
    SELECT
        exec_count,
        success_count,
        fail_count,
        ROUND(AVG(t)::NUMERIC, 2),
        ROUND(MAX(t)::NUMERIC, 2),
        ROUND((exec_count / p_duration_seconds)::NUMERIC, 2)
    FROM unnest(times) AS t;
END;
$$ LANGUAGE plpgsql;
```

## Weekly Project: Database Performance Dashboard

Build a comprehensive performance monitoring system:

1. **Real-Time Monitoring**: Current database metrics
2. **Query Analysis**: Identify and optimize slow queries
3. **Trending**: Historical performance data
4. **Alerting**: Automatic problem detection
5. **Recommendations**: Automated tuning suggestions

### Project Features
- Query performance tracking
- Resource utilization monitoring
- Index usage analysis
- Configuration recommendations
- Automated benchmarking

## Advanced Topics

### Query Plan Caching
- Prepared statements
- Plan stability
- Generic vs custom plans

### Parallel Query Execution
- Parallel sequential scan
- Parallel aggregate
- Parallel join
- Worker configuration

### Partitioning for Performance
- Range partitioning
- List partitioning
- Hash partitioning
- Partition pruning

## Best Practices

### 1. Monitor Continuously
- Track key metrics
- Set up alerts
- Review slow query log
- Analyze trends

### 2. Index Strategically
- Index based on queries
- Avoid over-indexing
- Monitor index usage
- Remove unused indexes

### 3. Optimize Queries
- Use EXPLAIN ANALYZE
- Minimize data scanned
- Avoid SELECT *
- Use appropriate joins

### 4. Tune Configuration
- Match hardware capabilities
- Adjust for workload type
- Test changes in staging
- Document changes

### 5. Regular Maintenance
- VACUUM regularly
- Update statistics
- Reindex when needed
- Monitor table bloat

## Self-Assessment

### Quiz Questions
1. What's the difference between EXPLAIN and EXPLAIN ANALYZE?
2. What metrics indicate good database performance?
3. How do you identify slow queries?
4. What causes table bloat and how do you fix it?
5. When should you add an index?

### Practical Exercises
1. Analyze and optimize a slow query
2. Set up performance monitoring
3. Tune database configuration
4. Identify and remove unused indexes
5. Create performance benchmarks

### Reflection Questions
- How do you balance query performance with write overhead?
- What monitoring metrics are most important for your workload?
- When is it better to optimize the query vs add an index?

## Next Week Preview
Week 23 will cover cloud databases and serverless architectures, exploring managed database services and cloud-native patterns.

## Additional Resources
- [PostgreSQL Performance Tuning Guide](https://wiki.postgresql.org/wiki/Performance_Optimization)
- [pg_stat_statements Documentation](https://www.postgresql.org/docs/current/pgstatstatements.html)
- [EXPLAIN Plan Visualization](https://explain.dalibo.com/)

## FAQ
**Q: What's a good cache hit ratio?**
A: Above 95% for most workloads. Below 90% indicates insufficient shared_buffers or poor query patterns.

**Q: How many indexes is too many?**
A: No fixed number, but monitor write performance. Each index adds overhead to INSERT/UPDATE/DELETE operations.

**Q: When should I use EXPLAIN vs EXPLAIN ANALYZE?**
A: Use EXPLAIN for planning without execution. Use EXPLAIN ANALYZE to see actual performance, but be careful with data-modifying queries.

**Q: How often should I run VACUUM?**
A: Autovacuum should handle most cases. Manual VACUUM for high-churn tables or after bulk operations.
