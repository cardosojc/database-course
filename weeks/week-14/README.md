# Week 14: Replication and Sharding

## Learning Objectives
By the end of this week, you will:
- Understand database replication strategies (master-slave, master-master, multi-master)
- Master horizontal and vertical sharding techniques
- Learn about data partitioning strategies (range, hash, list, composite)
- Implement replication lag monitoring and handling
- Understand shard key selection and optimization
- Handle cross-shard queries and distributed transactions
- Configure automatic failover and high availability

## Learning Materials

### 📖 Reading Materials
1. **Replication Fundamentals**
   - [PostgreSQL Replication](https://www.postgresql.org/docs/current/replication.html)
   - [Database Replication Strategies](https://www.mongodb.com/basics/replication)

2. **Sharding Concepts**
   - [Sharding Patterns](https://www.mongodb.com/features/database-sharding-explained)
   - [Horizontal Partitioning](https://www.postgresql.org/docs/current/ddl-partitioning.html)

3. **High Availability**
   - [Failover and Recovery](https://www.postgresql.org/docs/current/high-availability.html)
   - [Load Balancing Strategies](https://www.citusdata.com/blog/2017/08/28/replication-load-balancing/)

### 🎥 Video Resources
- [Database Replication Explained](https://www.youtube.com/watch?v=bI8Ry6GhMSE)
- [Sharding in Databases](https://www.youtube.com/watch?v=5faMjKuB9bc)

## Core Concepts

### Replication Types

#### 1. Master-Slave (Primary-Replica) Replication
- **Write Operations**: Only on master
- **Read Operations**: Distributed across replicas
- **Use Case**: Read-heavy workloads
- **Failover**: Manual or automatic promotion

#### 2. Master-Master (Multi-Master) Replication
- **Write Operations**: On any master
- **Conflict Resolution**: Required for concurrent writes
- **Use Case**: High availability, distributed writes
- **Complexity**: Higher than master-slave

#### 3. Synchronous vs Asynchronous Replication
- **Synchronous**: Guarantees replica consistency, higher latency
- **Asynchronous**: Lower latency, potential data loss
- **Semi-synchronous**: Hybrid approach

### Sharding Strategies

#### 1. Range-Based Sharding
- **Partition by**: Continuous ranges (e.g., 1-1000, 1001-2000)
- **Pros**: Easy range queries
- **Cons**: Uneven distribution possible

#### 2. Hash-Based Sharding
- **Partition by**: Hash of shard key
- **Pros**: Even distribution
- **Cons**: Range queries across shards

#### 3. Directory-Based Sharding
- **Partition by**: Lookup table
- **Pros**: Flexible, dynamic
- **Cons**: Additional lookup overhead

#### 4. Geo-Based Sharding
- **Partition by**: Geographic location
- **Pros**: Low latency for regional data
- **Cons**: Uneven distribution by region

## Hands-on Exercises

### Exercise 1: Setting Up Master-Slave Replication
```sql
-- ON PRIMARY SERVER
-- Create replication user
CREATE ROLE replication_user WITH REPLICATION PASSWORD 'secure_password' LOGIN;

-- Configure postgresql.conf (add these settings)
-- wal_level = replica
-- max_wal_senders = 3
-- wal_keep_size = 64

-- Create replication slot
SELECT * FROM pg_create_physical_replication_slot('replica_1_slot');

-- Check replication slots
SELECT slot_name, slot_type, active, restart_lsn
FROM pg_replication_slots;

-- ON REPLICA SERVER
-- pg_basebackup to initialize replica
-- pg_basebackup -h primary_host -D /var/lib/postgresql/data -U replication_user -P -v -R

-- Create standby.signal file (automatic with -R flag)
-- Configure postgresql.auto.conf with primary connection info

-- Check replication status (on primary)
SELECT
    client_addr,
    state,
    sent_lsn,
    write_lsn,
    flush_lsn,
    replay_lsn,
    sync_state,
    pg_wal_lsn_diff(sent_lsn, replay_lsn) AS lag_bytes
FROM pg_stat_replication;

-- Create test table to verify replication
CREATE TABLE replication_test (
    id SERIAL PRIMARY KEY,
    data TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Insert data on primary
INSERT INTO replication_test (data)
SELECT 'Test data ' || generate_series(1, 1000);

-- Verify on replica (read-only)
SELECT COUNT(*) FROM replication_test;
```

### Exercise 2: Implementing Range-Based Sharding
```sql
-- Create parent table for partitioning
CREATE TABLE orders (
    order_id BIGSERIAL,
    customer_id INTEGER,
    order_date DATE,
    total_amount DECIMAL(10, 2),
    status VARCHAR(20),
    PRIMARY KEY (order_id, order_date)
) PARTITION BY RANGE (order_date);

-- Create partitions for each year
CREATE TABLE orders_2022 PARTITION OF orders
    FOR VALUES FROM ('2022-01-01') TO ('2023-01-01');

CREATE TABLE orders_2023 PARTITION OF orders
    FOR VALUES FROM ('2023-01-01') TO ('2024-01-01');

CREATE TABLE orders_2024 PARTITION OF orders
    FOR VALUES FROM ('2024-01-01') TO ('2025-01-01');

CREATE TABLE orders_2025 PARTITION OF orders
    FOR VALUES FROM ('2025-01-01') TO ('2026-01-01');

-- Create indexes on partitions
CREATE INDEX idx_orders_2022_customer ON orders_2022(customer_id);
CREATE INDEX idx_orders_2023_customer ON orders_2023(customer_id);
CREATE INDEX idx_orders_2024_customer ON orders_2024(customer_id);
CREATE INDEX idx_orders_2025_customer ON orders_2025(customer_id);

-- Insert test data
INSERT INTO orders (customer_id, order_date, total_amount, status)
SELECT
    (random() * 1000)::INTEGER + 1,
    DATE '2022-01-01' + (random() * 1460)::INTEGER,
    (random() * 1000)::DECIMAL(10, 2),
    CASE (random() * 3)::INTEGER
        WHEN 0 THEN 'pending'
        WHEN 1 THEN 'completed'
        ELSE 'cancelled'
    END
FROM generate_series(1, 100000);

-- Query specific partition
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM orders
WHERE order_date BETWEEN '2024-01-01' AND '2024-12-31';

-- View partition information
SELECT
    schemaname,
    tablename,
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) AS size
FROM pg_tables
WHERE tablename LIKE 'orders%'
ORDER BY tablename;

-- Check partition pruning
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*), DATE_TRUNC('month', order_date) AS month
FROM orders
WHERE order_date >= '2024-01-01'
GROUP BY month;
```

### Exercise 3: Hash-Based Sharding with Modulo
```sql
-- Create hash-partitioned table
CREATE TABLE user_events (
    event_id BIGSERIAL,
    user_id INTEGER,
    event_type VARCHAR(50),
    event_data JSONB,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (event_id, user_id)
) PARTITION BY HASH (user_id);

-- Create hash partitions (8 shards)
CREATE TABLE user_events_0 PARTITION OF user_events
    FOR VALUES WITH (MODULUS 8, REMAINDER 0);

CREATE TABLE user_events_1 PARTITION OF user_events
    FOR VALUES WITH (MODULUS 8, REMAINDER 1);

CREATE TABLE user_events_2 PARTITION OF user_events
    FOR VALUES WITH (MODULUS 8, REMAINDER 2);

CREATE TABLE user_events_3 PARTITION OF user_events
    FOR VALUES WITH (MODULUS 8, REMAINDER 3);

CREATE TABLE user_events_4 PARTITION OF user_events
    FOR VALUES WITH (MODULUS 8, REMAINDER 4);

CREATE TABLE user_events_5 PARTITION OF user_events
    FOR VALUES WITH (MODULUS 8, REMAINDER 5);

CREATE TABLE user_events_6 PARTITION OF user_events
    FOR VALUES WITH (MODULUS 8, REMAINDER 6);

CREATE TABLE user_events_7 PARTITION OF user_events
    FOR VALUES WITH (MODULUS 8, REMAINDER 7);

-- Insert distributed data
INSERT INTO user_events (user_id, event_type, event_data)
SELECT
    generate_series(1, 100000),
    CASE (random() * 4)::INTEGER
        WHEN 0 THEN 'login'
        WHEN 1 THEN 'purchase'
        WHEN 2 THEN 'view'
        ELSE 'logout'
    END,
    jsonb_build_object(
        'timestamp', NOW(),
        'ip', '192.168.' || (random() * 255)::INTEGER || '.' || (random() * 255)::INTEGER
    );

-- Check data distribution across shards
SELECT
    tableoid::regclass AS partition,
    COUNT(*) AS row_count,
    pg_size_pretty(pg_relation_size(tableoid)) AS size
FROM user_events
GROUP BY tableoid
ORDER BY partition;

-- Query optimization with partition key
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM user_events WHERE user_id = 12345;
```

### Exercise 4: Monitoring Replication Lag
```sql
-- Create monitoring function for replication lag
CREATE OR REPLACE FUNCTION check_replication_lag()
RETURNS TABLE(
    application_name TEXT,
    client_addr INET,
    state TEXT,
    lag_bytes BIGINT,
    lag_seconds NUMERIC
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        r.application_name::TEXT,
        r.client_addr,
        r.state::TEXT,
        pg_wal_lsn_diff(pg_current_wal_lsn(), r.replay_lsn) AS lag_bytes,
        EXTRACT(EPOCH FROM (NOW() - r.replay_lag))::NUMERIC AS lag_seconds
    FROM pg_stat_replication r
    ORDER BY lag_bytes DESC;
END;
$$ LANGUAGE plpgsql;

-- Monitor replication status
SELECT * FROM check_replication_lag();

-- Create alert for high lag
CREATE OR REPLACE FUNCTION alert_high_replication_lag()
RETURNS VOID AS $$
DECLARE
    max_lag_bytes BIGINT;
    max_lag_seconds NUMERIC;
BEGIN
    SELECT
        MAX(pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn)),
        MAX(EXTRACT(EPOCH FROM (NOW() - replay_lag)))
    INTO max_lag_bytes, max_lag_seconds
    FROM pg_stat_replication;

    -- Alert if lag exceeds thresholds
    IF max_lag_bytes > 1073741824 THEN -- 1GB
        RAISE WARNING 'Replication lag exceeds 1GB: % bytes', max_lag_bytes;
    END IF;

    IF max_lag_seconds > 300 THEN -- 5 minutes
        RAISE WARNING 'Replication lag exceeds 5 minutes: % seconds', max_lag_seconds;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Schedule periodic checks (would use pg_cron in production)
SELECT alert_high_replication_lag();

-- View WAL sender status
SELECT
    pid,
    usename,
    application_name,
    client_addr,
    state,
    sync_state,
    pg_size_pretty(pg_wal_lsn_diff(sent_lsn, write_lsn)) AS write_lag,
    pg_size_pretty(pg_wal_lsn_diff(write_lsn, flush_lsn)) AS flush_lag,
    pg_size_pretty(pg_wal_lsn_diff(flush_lsn, replay_lsn)) AS replay_lag
FROM pg_stat_replication;
```

### Exercise 5: Cross-Shard Queries and Aggregation
```sql
-- Create function for cross-shard aggregation
CREATE OR REPLACE FUNCTION aggregate_user_stats(
    start_date DATE,
    end_date DATE
)
RETURNS TABLE(
    event_type VARCHAR,
    total_events BIGINT,
    unique_users BIGINT,
    avg_per_user NUMERIC
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        ue.event_type::VARCHAR,
        COUNT(*)::BIGINT AS total_events,
        COUNT(DISTINCT ue.user_id)::BIGINT AS unique_users,
        (COUNT(*)::NUMERIC / COUNT(DISTINCT ue.user_id)) AS avg_per_user
    FROM user_events ue
    WHERE ue.created_at::DATE BETWEEN start_date AND end_date
    GROUP BY ue.event_type
    ORDER BY total_events DESC;
END;
$$ LANGUAGE plpgsql;

-- Test cross-shard aggregation
SELECT * FROM aggregate_user_stats('2024-01-01', '2024-12-31');

-- Cross-shard join optimization
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    o.customer_id,
    COUNT(o.order_id) AS order_count,
    SUM(o.total_amount) AS total_spent,
    COUNT(DISTINCT ue.event_type) AS event_types
FROM orders o
LEFT JOIN user_events ue ON o.customer_id = ue.user_id
WHERE o.order_date >= '2024-01-01'
GROUP BY o.customer_id
HAVING COUNT(o.order_id) > 5
ORDER BY total_spent DESC
LIMIT 100;

-- Create materialized view for cross-shard aggregates
CREATE MATERIALIZED VIEW customer_summary AS
SELECT
    customer_id,
    COUNT(*) AS order_count,
    SUM(total_amount) AS total_amount,
    MAX(order_date) AS last_order_date,
    MIN(order_date) AS first_order_date
FROM orders
GROUP BY customer_id;

-- Create index on materialized view
CREATE INDEX idx_customer_summary_customer ON customer_summary(customer_id);

-- Refresh materialized view
REFRESH MATERIALIZED VIEW CONCURRENTLY customer_summary;
```

## Weekly Project: High-Availability Database Cluster

Build a production-ready HA cluster:

1. **Replication Setup**: Configure master-slave replication with automatic failover
2. **Sharding Strategy**: Implement efficient data partitioning
3. **Monitoring Dashboard**: Track replication lag and shard health
4. **Failover Automation**: Automatic promotion of replicas

### Project Requirements
```sql
-- Create monitoring schema
CREATE SCHEMA IF NOT EXISTS monitoring;

-- Replication health tracking
CREATE TABLE monitoring.replication_health (
    check_id SERIAL PRIMARY KEY,
    check_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    replica_name TEXT,
    lag_bytes BIGINT,
    lag_seconds NUMERIC,
    is_healthy BOOLEAN,
    details JSONB
);

-- Shard distribution tracking
CREATE TABLE monitoring.shard_distribution (
    shard_id SERIAL PRIMARY KEY,
    partition_name TEXT,
    row_count BIGINT,
    size_bytes BIGINT,
    last_analyzed TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Automated health check function
CREATE OR REPLACE FUNCTION monitoring.perform_health_check()
RETURNS VOID AS $$
DECLARE
    replica RECORD;
BEGIN
    -- Check each replica
    FOR replica IN
        SELECT * FROM check_replication_lag()
    LOOP
        INSERT INTO monitoring.replication_health (
            replica_name,
            lag_bytes,
            lag_seconds,
            is_healthy,
            details
        ) VALUES (
            replica.application_name,
            replica.lag_bytes,
            replica.lag_seconds,
            replica.lag_bytes < 104857600 AND replica.lag_seconds < 60, -- 100MB, 60s
            jsonb_build_object(
                'state', replica.state,
                'client_addr', replica.client_addr
            )
        );
    END LOOP;

    -- Analyze shard distribution
    INSERT INTO monitoring.shard_distribution (partition_name, row_count, size_bytes)
    SELECT
        schemaname || '.' || tablename,
        n_live_tup,
        pg_relation_size(schemaname || '.' || tablename)
    FROM pg_stat_user_tables
    WHERE tablename LIKE '%_0' OR tablename LIKE '%_1'
       OR tablename LIKE '%_2' OR tablename LIKE '%_3'
       OR tablename LIKE '%_4' OR tablename LIKE '%_5'
       OR tablename LIKE '%_6' OR tablename LIKE '%_7';
END;
$$ LANGUAGE plpgsql;

-- Generate health report
CREATE OR REPLACE FUNCTION monitoring.generate_health_report()
RETURNS TABLE(
    metric TEXT,
    value TEXT,
    status TEXT
) AS $$
BEGIN
    RETURN QUERY
    -- Replication health
    SELECT
        'Replication Lag'::TEXT,
        COALESCE(MAX(lag_seconds)::TEXT || ' seconds', 'No replicas')::TEXT,
        CASE
            WHEN MAX(lag_seconds) < 10 THEN 'GOOD'
            WHEN MAX(lag_seconds) < 60 THEN 'WARNING'
            ELSE 'CRITICAL'
        END::TEXT
    FROM monitoring.replication_health
    WHERE check_time > NOW() - INTERVAL '5 minutes'

    UNION ALL

    -- Shard balance
    SELECT
        'Shard Balance'::TEXT,
        ROUND((MAX(row_count)::NUMERIC / NULLIF(MIN(row_count), 0) - 1) * 100, 2)::TEXT || '% imbalance',
        CASE
            WHEN (MAX(row_count)::NUMERIC / NULLIF(MIN(row_count), 0)) < 1.2 THEN 'GOOD'
            WHEN (MAX(row_count)::NUMERIC / NULLIF(MIN(row_count), 0)) < 2.0 THEN 'WARNING'
            ELSE 'CRITICAL'
        END::TEXT
    FROM monitoring.shard_distribution
    WHERE last_analyzed > NOW() - INTERVAL '1 hour';
END;
$$ LANGUAGE plpgsql;
```

## Advanced Topics

### Logical Replication
```sql
-- Create publication on source database
CREATE PUBLICATION my_publication FOR ALL TABLES;

-- Or selective tables
CREATE PUBLICATION selective_pub FOR TABLE orders, user_events;

-- Create subscription on target database
CREATE SUBSCRIPTION my_subscription
    CONNECTION 'host=source_host port=5432 dbname=mydb user=replication_user password=pass'
    PUBLICATION my_publication;

-- Monitor logical replication
SELECT * FROM pg_stat_subscription;
SELECT * FROM pg_publication_tables;

-- Alter publication
ALTER PUBLICATION my_publication ADD TABLE new_table;
ALTER PUBLICATION my_publication DROP TABLE old_table;
```

### Cascading Replication
```sql
-- On intermediate replica (receives from master, sends to other replicas)
-- Configure postgresql.conf
-- hot_standby = on
-- wal_level = replica
-- max_wal_senders = 3

-- Downstream replicas connect to intermediate replica instead of master
-- This reduces load on master for large replica farms
```

### Shard Rebalancing
```sql
-- Function to detect imbalanced shards
CREATE OR REPLACE FUNCTION detect_shard_imbalance(
    threshold_percent NUMERIC DEFAULT 20
)
RETURNS TABLE(
    partition_name TEXT,
    row_count BIGINT,
    avg_count BIGINT,
    variance_percent NUMERIC
) AS $$
DECLARE
    avg_rows BIGINT;
BEGIN
    SELECT AVG(n_live_tup) INTO avg_rows
    FROM pg_stat_user_tables
    WHERE tablename LIKE 'user_events_%';

    RETURN QUERY
    SELECT
        schemaname || '.' || tablename,
        n_live_tup,
        avg_rows,
        ROUND((n_live_tup - avg_rows)::NUMERIC / NULLIF(avg_rows, 0) * 100, 2)
    FROM pg_stat_user_tables
    WHERE tablename LIKE 'user_events_%'
      AND ABS((n_live_tup - avg_rows)::NUMERIC / NULLIF(avg_rows, 0) * 100) > threshold_percent
    ORDER BY variance_percent DESC;
END;
$$ LANGUAGE plpgsql;
```

## Best Practices

### 1. Choose Shard Key Carefully
- High cardinality for even distribution
- Frequently used in queries to avoid cross-shard operations
- Immutable to prevent resharding
- Consider query patterns and data growth

### 2. Monitor Replication Continuously
- Track replication lag in real-time
- Set up alerts for lag thresholds
- Monitor WAL disk space on master
- Test failover procedures regularly

### 3. Plan for Shard Growth
- Reserve capacity for data growth
- Design resharding strategy
- Monitor shard size and performance
- Consider time-based partition rotation

### 4. Optimize Cross-Shard Queries
- Use materialized views for aggregates
- Implement application-level caching
- Denormalize when appropriate
- Consider data locality in shard design

### 5. Test Failure Scenarios
- Regular failover drills
- Simulate network partitions
- Test replica promotion
- Verify data consistency after failover

## Self-Assessment

### Quiz Questions
1. What's the difference between synchronous and asynchronous replication?
2. When should you use range-based vs hash-based sharding?
3. How do you monitor replication lag in PostgreSQL?
4. What factors should you consider when selecting a shard key?
5. What is cascading replication and when is it useful?

### Practical Exercises
1. Set up a master-slave replication cluster with 3 nodes
2. Implement hash-based sharding with 8 partitions
3. Create a monitoring system for replication health
4. Design a resharding strategy for growing data
5. Build an automatic failover mechanism

### Reflection Questions
- How do you balance consistency with performance in replication?
- What are the trade-offs between more shards vs fewer shards?
- When would you choose logical replication over physical replication?

## Next Week Preview
Week 15 will cover NoSQL database types and their internals, exploring document stores, key-value stores, and their use cases.

## Additional Resources
- [PostgreSQL Replication Tutorial](https://www.postgresql.org/docs/current/warm-standby.html)
- [Sharding Patterns and Best Practices](https://www.citusdata.com/blog/2017/08/28/sharding-best-practices/)
- [High Availability PostgreSQL](https://www.2ndquadrant.com/en/blog/postgresql-high-availability/)

## FAQ
**Q: How many replicas should I have?**
A: At least one for redundancy, more for read scaling. Consider cost, complexity, and requirements.

**Q: Can I change the shard key after initial setup?**
A: It's difficult and expensive. Choose carefully upfront or design for resharding from the start.

**Q: What's the maximum safe replication lag?**
A: Depends on your requirements, but generally keep it under 1 minute for production systems.

**Q: Should I use synchronous or asynchronous replication?**
A: Synchronous for critical data where you can't afford data loss, asynchronous for better performance and most other cases.
