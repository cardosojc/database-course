# Week 17: Time-Series Databases

## Learning Objectives
By the end of this week, you will:
- Understand time-series data characteristics and use cases
- Master TimescaleDB and time-series SQL extensions
- Learn downsampling and data retention strategies
- Implement continuous aggregates for real-time analytics
- Optimize time-series queries and compression
- Handle high-velocity data ingestion
- Design effective partitioning strategies for time-series data

## Learning Materials

### 📖 Reading Materials
1. **Time-Series Fundamentals**
   - [Time-Series Database Concepts](https://www.timescale.com/blog/what-the-heck-is-time-series-data-and-why-do-i-need-a-time-series-database/)
   - [TimescaleDB Documentation](https://docs.timescale.com/)

2. **Time-Series Patterns**
   - [Time-Series Best Practices](https://docs.timescale.com/timescaledb/latest/how-to-guides/schema-management/best-practices/)
   - [Compression Techniques](https://docs.timescale.com/timescaledb/latest/how-to-guides/compression/)

3. **IoT and Monitoring**
   - [IoT Data Management](https://www.influxdata.com/time-series-database/)
   - [Metrics and Monitoring](https://prometheus.io/docs/concepts/data_model/)

### 🎥 Video Resources
- [Introduction to Time-Series Databases](https://www.youtube.com/watch?v=nMRLFGkwM-8)
- [TimescaleDB Tutorial](https://www.youtube.com/watch?v=Hl4uqXAXV8E)

## Core Concepts

### Time-Series Data Characteristics

#### Key Properties
- **Timestamped**: Every record has a time dimension
- **Append-Heavy**: Mostly inserts, few updates/deletes
- **Time-Ordered**: Natural ordering by timestamp
- **High Volume**: Often millions of records per day
- **Temporal Queries**: Range scans, aggregations over time

#### Common Use Cases
- **Monitoring**: System metrics, application performance
- **IoT**: Sensor data, device telemetry
- **Financial**: Stock prices, trading data
- **Analytics**: User events, clickstreams
- **DevOps**: Logs, traces, metrics

### TimescaleDB Features

#### Hypertables
- Automatic partitioning by time
- Transparent to applications
- Optimized for time-based queries
- Efficient chunk management

#### Continuous Aggregates
- Materialized views that automatically update
- Background aggregation of time-series data
- Query time optimization
- Configurable refresh policies

#### Compression
- Column-oriented compression
- Optimized for time-series workloads
- Significant storage savings (90%+)
- Transparent decompression on query

## Hands-on Exercises

### Exercise 1: Setting Up Time-Series Tables
```sql
-- Install TimescaleDB extension
CREATE EXTENSION IF NOT EXISTS timescaledb;

-- Create regular table for sensor data
CREATE TABLE sensor_readings (
    time TIMESTAMPTZ NOT NULL,
    sensor_id INTEGER NOT NULL,
    location VARCHAR(100),
    temperature NUMERIC(5, 2),
    humidity NUMERIC(5, 2),
    pressure NUMERIC(7, 2),
    battery_level NUMERIC(5, 2),
    metadata JSONB
);

-- Convert to hypertable (time-series optimized)
SELECT create_hypertable('sensor_readings', 'time');

-- Create composite index for common queries
CREATE INDEX idx_sensor_readings_sensor_time ON sensor_readings (sensor_id, time DESC);
CREATE INDEX idx_sensor_readings_location ON sensor_readings (location, time DESC);

-- Insert sample time-series data
INSERT INTO sensor_readings (time, sensor_id, location, temperature, humidity, pressure, battery_level)
SELECT
    time,
    (random() * 100)::INTEGER + 1 AS sensor_id,
    'Building-' || ((random() * 5)::INTEGER + 1) AS location,
    (random() * 30 + 10)::NUMERIC(5, 2) AS temperature,
    (random() * 50 + 30)::NUMERIC(5, 2) AS humidity,
    (random() * 200 + 900)::NUMERIC(7, 2) AS pressure,
    (random() * 30 + 70)::NUMERIC(5, 2) AS battery_level
FROM generate_series(
    NOW() - INTERVAL '30 days',
    NOW(),
    INTERVAL '5 minutes'
) AS time;

-- Check hypertable stats
SELECT
    hypertable_name,
    num_chunks,
    num_dimensions,
    compression_enabled
FROM timescaledb_information.hypertables;

-- View chunks (automatic partitions)
SELECT
    chunk_name,
    range_start,
    range_end,
    pg_size_pretty(total_bytes) AS chunk_size
FROM timescaledb_information.chunks
WHERE hypertable_name = 'sensor_readings'
ORDER BY range_start DESC
LIMIT 10;
```

### Exercise 2: Time-Series Queries and Aggregations
```sql
-- Latest reading per sensor
SELECT DISTINCT ON (sensor_id)
    sensor_id,
    time,
    location,
    temperature,
    humidity
FROM sensor_readings
ORDER BY sensor_id, time DESC;

-- Time-bucketed aggregations (hourly averages)
SELECT
    time_bucket('1 hour', time) AS hour,
    sensor_id,
    COUNT(*) AS reading_count,
    ROUND(AVG(temperature), 2) AS avg_temperature,
    ROUND(AVG(humidity), 2) AS avg_humidity,
    ROUND(AVG(pressure), 2) AS avg_pressure,
    MIN(temperature) AS min_temp,
    MAX(temperature) AS max_temp
FROM sensor_readings
WHERE time >= NOW() - INTERVAL '7 days'
GROUP BY hour, sensor_id
ORDER BY hour DESC, sensor_id
LIMIT 100;

-- Moving average
SELECT
    time,
    sensor_id,
    temperature,
    ROUND(AVG(temperature) OVER (
        PARTITION BY sensor_id
        ORDER BY time
        ROWS BETWEEN 11 PRECEDING AND CURRENT ROW
    ), 2) AS moving_avg_12_periods
FROM sensor_readings
WHERE sensor_id = 1
  AND time >= NOW() - INTERVAL '1 day'
ORDER BY time DESC
LIMIT 100;

-- Gap filling for missing data
SELECT
    time_bucket_gapfill('15 minutes', time) AS bucket,
    sensor_id,
    AVG(temperature) AS avg_temp,
    LOCF(AVG(temperature)) AS interpolated_temp  -- Last Observation Carried Forward
FROM sensor_readings
WHERE time >= NOW() - INTERVAL '1 day'
  AND sensor_id = 1
GROUP BY bucket, sensor_id
ORDER BY bucket DESC;

-- Percentile aggregations
SELECT
    time_bucket('1 hour', time) AS hour,
    location,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY temperature) AS median_temp,
    PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY temperature) AS p95_temp,
    PERCENTILE_CONT(0.99) WITHIN GROUP (ORDER BY temperature) AS p99_temp
FROM sensor_readings
WHERE time >= NOW() - INTERVAL '7 days'
GROUP BY hour, location
ORDER BY hour DESC, location;

-- Histogram for value distribution
SELECT
    location,
    WIDTH_BUCKET(temperature, 10, 40, 10) AS temp_bucket,
    MIN(temperature) AS range_start,
    MAX(temperature) AS range_end,
    COUNT(*) AS frequency
FROM sensor_readings
WHERE time >= NOW() - INTERVAL '7 days'
GROUP BY location, temp_bucket
ORDER BY location, temp_bucket;
```

### Exercise 3: Continuous Aggregates for Real-Time Analytics
```sql
-- Create continuous aggregate for hourly sensor averages
CREATE MATERIALIZED VIEW sensor_hourly
WITH (timescaledb.continuous) AS
SELECT
    time_bucket('1 hour', time) AS bucket,
    sensor_id,
    location,
    COUNT(*) AS reading_count,
    ROUND(AVG(temperature), 2) AS avg_temperature,
    ROUND(AVG(humidity), 2) AS avg_humidity,
    ROUND(AVG(pressure), 2) AS avg_pressure,
    MIN(temperature) AS min_temperature,
    MAX(temperature) AS max_temperature,
    STDDEV(temperature) AS stddev_temperature
FROM sensor_readings
GROUP BY bucket, sensor_id, location;

-- Add refresh policy (automatically update every hour)
SELECT add_continuous_aggregate_policy('sensor_hourly',
    start_offset => INTERVAL '3 hours',
    end_offset => INTERVAL '1 hour',
    schedule_interval => INTERVAL '1 hour');

-- Create daily continuous aggregate from hourly aggregate
CREATE MATERIALIZED VIEW sensor_daily
WITH (timescaledb.continuous) AS
SELECT
    time_bucket('1 day', bucket) AS day,
    sensor_id,
    location,
    SUM(reading_count) AS total_readings,
    ROUND(AVG(avg_temperature), 2) AS avg_temperature,
    ROUND(AVG(avg_humidity), 2) AS avg_humidity,
    MIN(min_temperature) AS min_temperature,
    MAX(max_temperature) AS max_temperature
FROM sensor_hourly
GROUP BY day, sensor_id, location;

-- Query continuous aggregate (much faster than raw data)
SELECT * FROM sensor_hourly
WHERE bucket >= NOW() - INTERVAL '7 days'
  AND sensor_id = 1
ORDER BY bucket DESC;

-- Compare query performance
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    time_bucket('1 hour', time) AS hour,
    AVG(temperature) AS avg_temp
FROM sensor_readings
WHERE time >= NOW() - INTERVAL '30 days'
  AND sensor_id = 1
GROUP BY hour;

EXPLAIN (ANALYZE, BUFFERS)
SELECT bucket AS hour, avg_temperature
FROM sensor_hourly
WHERE bucket >= NOW() - INTERVAL '30 days'
  AND sensor_id = 1;

-- View continuous aggregate information
SELECT
    view_name,
    materialization_hypertable_name,
    pg_size_pretty(total_bytes) AS total_size
FROM timescaledb_information.continuous_aggregates
ORDER BY view_name;
```

### Exercise 4: Data Retention and Compression
```sql
-- Enable compression on hypertable
ALTER TABLE sensor_readings SET (
    timescaledb.compress,
    timescaledb.compress_segmentby = 'sensor_id, location',
    timescaledb.compress_orderby = 'time DESC'
);

-- Add compression policy (compress chunks older than 7 days)
SELECT add_compression_policy('sensor_readings', INTERVAL '7 days');

-- Manually compress a specific chunk
SELECT compress_chunk(chunk_name)
FROM timescaledb_information.chunks
WHERE hypertable_name = 'sensor_readings'
  AND NOT is_compressed
  AND range_end < NOW() - INTERVAL '7 days'
LIMIT 1;

-- View compression stats
SELECT
    chunk_schema,
    chunk_name,
    CASE WHEN is_compressed THEN 'Compressed' ELSE 'Uncompressed' END AS status,
    pg_size_pretty(before_compression_total_bytes) AS before_size,
    pg_size_pretty(after_compression_total_bytes) AS after_size,
    ROUND(100 - (after_compression_total_bytes::NUMERIC /
          NULLIF(before_compression_total_bytes, 0) * 100), 2) AS compression_ratio
FROM timescaledb_information.compressed_chunk_stats
ORDER BY chunk_name DESC;

-- Add retention policy (drop chunks older than 90 days)
SELECT add_retention_policy('sensor_readings', INTERVAL '90 days');

-- View retention policy
SELECT
    hypertable_name,
    drop_after
FROM timescaledb_information.jobs
WHERE proc_name = 'policy_retention';

-- Manual chunk deletion
SELECT drop_chunks('sensor_readings', INTERVAL '180 days');

-- Create downsampling strategy
-- Keep raw data for 7 days, hourly aggregates for 30 days, daily for 1 year

-- Already have sensor_hourly and sensor_daily
-- Add retention on raw data
SELECT add_retention_policy('sensor_readings', INTERVAL '7 days');

-- Add retention on hourly aggregates
SELECT add_retention_policy('sensor_hourly', INTERVAL '30 days');

-- Keep daily data for 1 year
SELECT add_retention_policy('sensor_daily', INTERVAL '365 days');
```

### Exercise 5: High-Velocity Data Ingestion
```sql
-- Optimized batch insert function
CREATE OR REPLACE FUNCTION insert_sensor_batch(
    batch_data JSONB
)
RETURNS INTEGER AS $$
DECLARE
    inserted_count INTEGER;
BEGIN
    INSERT INTO sensor_readings (time, sensor_id, location, temperature, humidity, pressure, battery_level, metadata)
    SELECT
        (item->>'time')::TIMESTAMPTZ,
        (item->>'sensor_id')::INTEGER,
        item->>'location',
        (item->>'temperature')::NUMERIC,
        (item->>'humidity')::NUMERIC,
        (item->>'pressure')::NUMERIC,
        (item->>'battery_level')::NUMERIC,
        item->'metadata'
    FROM jsonb_array_elements(batch_data) AS item;

    GET DIAGNOSTICS inserted_count = ROW_COUNT;
    RETURN inserted_count;
END;
$$ LANGUAGE plpgsql;

-- Test batch insert
SELECT insert_sensor_batch('[
    {
        "time": "2024-01-15T10:00:00Z",
        "sensor_id": 1,
        "location": "Building-1",
        "temperature": 22.5,
        "humidity": 45.0,
        "pressure": 1013.25,
        "battery_level": 85.5,
        "metadata": {"firmware": "v1.2.3"}
    },
    {
        "time": "2024-01-15T10:05:00Z",
        "sensor_id": 1,
        "location": "Building-1",
        "temperature": 22.7,
        "humidity": 44.8,
        "pressure": 1013.30,
        "battery_level": 85.4,
        "metadata": {"firmware": "v1.2.3"}
    }
]'::JSONB);

-- Create table for high-frequency events
CREATE TABLE events_stream (
    time TIMESTAMPTZ NOT NULL,
    event_type VARCHAR(50),
    user_id INTEGER,
    session_id VARCHAR(100),
    event_data JSONB
);

SELECT create_hypertable('events_stream', 'time',
    chunk_time_interval => INTERVAL '1 day');

-- Optimize for write throughput
ALTER TABLE events_stream SET (
    autovacuum_vacuum_scale_factor = 0.0,
    autovacuum_vacuum_threshold = 5000,
    autovacuum_analyze_scale_factor = 0.0,
    autovacuum_analyze_threshold = 5000
);

-- Simulate high-velocity ingestion
DO $$
DECLARE
    batch_size INTEGER := 10000;
    num_batches INTEGER := 10;
    i INTEGER;
    start_time TIMESTAMP;
    end_time TIMESTAMP;
BEGIN
    start_time := clock_timestamp();

    FOR i IN 1..num_batches LOOP
        INSERT INTO events_stream (time, event_type, user_id, session_id, event_data)
        SELECT
            NOW() - (random() * INTERVAL '1 hour'),
            CASE (random() * 4)::INTEGER
                WHEN 0 THEN 'page_view'
                WHEN 1 THEN 'click'
                WHEN 2 THEN 'purchase'
                ELSE 'logout'
            END,
            (random() * 10000)::INTEGER + 1,
            md5(random()::TEXT),
            jsonb_build_object(
                'page', '/page/' || (random() * 100)::INTEGER,
                'referrer', 'https://example.com'
            )
        FROM generate_series(1, batch_size);

        IF i % 2 = 0 THEN
            RAISE NOTICE 'Inserted batch % of %', i, num_batches;
        END IF;
    END LOOP;

    end_time := clock_timestamp();
    RAISE NOTICE 'Total time: % seconds', EXTRACT(EPOCH FROM (end_time - start_time));
    RAISE NOTICE 'Rows per second: %', (batch_size * num_batches) / EXTRACT(EPOCH FROM (end_time - start_time));
END $$;

-- Monitor ingestion performance
SELECT
    hypertable_name,
    num_chunks,
    pg_size_pretty(total_size) AS total_size,
    total_size / NULLIF(num_chunks, 0) AS avg_chunk_size
FROM (
    SELECT
        h.hypertable_name,
        COUNT(c.chunk_name) AS num_chunks,
        SUM(c.total_bytes) AS total_size
    FROM timescaledb_information.hypertables h
    LEFT JOIN timescaledb_information.chunks c ON h.hypertable_name = c.hypertable_name
    GROUP BY h.hypertable_name
) AS stats;
```

## Weekly Project: IoT Monitoring Platform

Build a comprehensive IoT monitoring system:

1. **Data Ingestion**: High-velocity sensor data collection
2. **Real-Time Analytics**: Continuous aggregates for dashboards
3. **Alerting**: Threshold-based anomaly detection
4. **Data Lifecycle**: Retention and compression policies

### Project Requirements
```sql
-- Create monitoring schema
CREATE SCHEMA iot_platform;

-- Device registry
CREATE TABLE iot_platform.devices (
    device_id SERIAL PRIMARY KEY,
    device_name VARCHAR(100) NOT NULL,
    device_type VARCHAR(50),
    location JSONB,
    installed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    metadata JSONB
);

-- Device metrics (hypertable)
CREATE TABLE iot_platform.metrics (
    time TIMESTAMPTZ NOT NULL,
    device_id INTEGER NOT NULL,
    metric_name VARCHAR(50) NOT NULL,
    metric_value NUMERIC,
    unit VARCHAR(20),
    tags JSONB
);

SELECT create_hypertable('iot_platform.metrics', 'time');

-- Alerts table
CREATE TABLE iot_platform.alerts (
    alert_id SERIAL PRIMARY KEY,
    time TIMESTAMPTZ NOT NULL,
    device_id INTEGER,
    alert_type VARCHAR(50),
    severity VARCHAR(20),
    message TEXT,
    acknowledged BOOLEAN DEFAULT FALSE,
    acknowledged_at TIMESTAMP
);

SELECT create_hypertable('iot_platform.alerts', 'time');

-- Real-time aggregates
CREATE MATERIALIZED VIEW iot_platform.metrics_5min
WITH (timescaledb.continuous) AS
SELECT
    time_bucket('5 minutes', time) AS bucket,
    device_id,
    metric_name,
    COUNT(*) AS sample_count,
    AVG(metric_value) AS avg_value,
    MIN(metric_value) AS min_value,
    MAX(metric_value) AS max_value,
    STDDEV(metric_value) AS stddev_value
FROM iot_platform.metrics
GROUP BY bucket, device_id, metric_name;

-- Anomaly detection function
CREATE OR REPLACE FUNCTION iot_platform.detect_anomalies()
RETURNS TABLE(device_id INTEGER, metric_name VARCHAR, current_value NUMERIC, threshold_exceeded BOOLEAN) AS $$
BEGIN
    RETURN QUERY
    SELECT
        m.device_id,
        m.metric_name::VARCHAR,
        m.metric_value AS current_value,
        CASE
            WHEN m.metric_value > agg.avg_value + (3 * agg.stddev_value) THEN TRUE
            WHEN m.metric_value < agg.avg_value - (3 * agg.stddev_value) THEN TRUE
            ELSE FALSE
        END AS threshold_exceeded
    FROM iot_platform.metrics m
    JOIN iot_platform.metrics_5min agg
        ON m.device_id = agg.device_id
        AND m.metric_name = agg.metric_name
        AND m.time >= agg.bucket - INTERVAL '5 minutes'
        AND m.time < agg.bucket
    WHERE m.time >= NOW() - INTERVAL '1 hour'
      AND agg.stddev_value > 0;
END;
$$ LANGUAGE plpgsql;

-- Dashboard query
CREATE OR REPLACE FUNCTION iot_platform.get_dashboard_stats(
    p_time_range INTERVAL DEFAULT '24 hours'
)
RETURNS TABLE(
    metric_name VARCHAR,
    device_count BIGINT,
    total_readings BIGINT,
    avg_value NUMERIC,
    trend VARCHAR
) AS $$
BEGIN
    RETURN QUERY
    WITH current_stats AS (
        SELECT
            m.metric_name,
            COUNT(DISTINCT m.device_id) AS device_count,
            COUNT(*) AS total_readings,
            AVG(m.metric_value) AS avg_value
        FROM iot_platform.metrics m
        WHERE m.time >= NOW() - p_time_range
        GROUP BY m.metric_name
    ),
    previous_stats AS (
        SELECT
            m.metric_name,
            AVG(m.metric_value) AS prev_avg_value
        FROM iot_platform.metrics m
        WHERE m.time >= NOW() - (p_time_range * 2)
          AND m.time < NOW() - p_time_range
        GROUP BY m.metric_name
    )
    SELECT
        c.metric_name::VARCHAR,
        c.device_count,
        c.total_readings,
        ROUND(c.avg_value, 2) AS avg_value,
        CASE
            WHEN p.prev_avg_value IS NULL THEN 'NEW'
            WHEN c.avg_value > p.prev_avg_value * 1.1 THEN 'UP'
            WHEN c.avg_value < p.prev_avg_value * 0.9 THEN 'DOWN'
            ELSE 'STABLE'
        END::VARCHAR AS trend
    FROM current_stats c
    LEFT JOIN previous_stats p ON c.metric_name = p.metric_name;
END;
$$ LANGUAGE plpgsql;
```

## Advanced Topics

### Time-Series Forecasting
```sql
-- Simple linear trend calculation
CREATE OR REPLACE FUNCTION forecast_next_value(
    p_device_id INTEGER,
    p_metric_name VARCHAR,
    p_forecast_periods INTEGER DEFAULT 1
)
RETURNS NUMERIC AS $$
DECLARE
    slope NUMERIC;
    intercept NUMERIC;
    next_value NUMERIC;
BEGIN
    SELECT
        REGR_SLOPE(metric_value, EXTRACT(EPOCH FROM time)),
        REGR_INTERCEPT(metric_value, EXTRACT(EPOCH FROM time))
    INTO slope, intercept
    FROM iot_platform.metrics
    WHERE device_id = p_device_id
      AND metric_name = p_metric_name
      AND time >= NOW() - INTERVAL '7 days';

    next_value := slope * EXTRACT(EPOCH FROM NOW() + (p_forecast_periods || ' hours')::INTERVAL) + intercept;
    RETURN next_value;
END;
$$ LANGUAGE plpgsql;
```

### Seasonal Decomposition
```sql
-- Calculate seasonal patterns
WITH hourly_patterns AS (
    SELECT
        EXTRACT(HOUR FROM time) AS hour_of_day,
        EXTRACT(DOW FROM time) AS day_of_week,
        AVG(metric_value) AS avg_value
    FROM iot_platform.metrics
    WHERE metric_name = 'temperature'
      AND time >= NOW() - INTERVAL '30 days'
    GROUP BY hour_of_day, day_of_week
)
SELECT * FROM hourly_patterns ORDER BY day_of_week, hour_of_day;
```

## Best Practices

### 1. Choose Appropriate Time Intervals
- Match chunk size to query patterns
- Typically 1 day to 1 week per chunk
- Consider data volume and retention

### 2. Leverage Continuous Aggregates
- Pre-compute common aggregations
- Reduce query latency dramatically
- Balance refresh frequency with accuracy

### 3. Implement Tiered Storage
- Keep recent data in full resolution
- Downsample older data progressively
- Use retention policies to manage costs

### 4. Optimize for Write Performance
- Batch inserts when possible
- Use appropriate indexes
- Configure autovacuum for time-series workload
- Consider disabling indexes during bulk loads

### 5. Monitor and Maintain
- Track compression ratios
- Monitor chunk sizes
- Review and optimize continuous aggregates
- Regularly test restore procedures

## Self-Assessment

### Quiz Questions
1. What makes time-series data different from regular relational data?
2. How do hypertables improve time-series query performance?
3. What is the purpose of continuous aggregates?
4. How does compression work in TimescaleDB?
5. When should you use retention policies?

### Practical Exercises
1. Create a hypertable for IoT sensor data
2. Implement continuous aggregates for hourly/daily metrics
3. Set up compression and retention policies
4. Build an anomaly detection system
5. Optimize high-velocity data ingestion

### Reflection Questions
- How do you balance storage costs with query performance?
- What downsampling strategy fits your use case?
- When is a time-series database better than a regular database?

## Next Week Preview
Week 18 will cover in-memory databases and caching strategies, exploring Redis, memcached, and high-performance data access patterns.

## Additional Resources
- [TimescaleDB Documentation](https://docs.timescale.com/)
- [Time-Series Best Practices](https://docs.timescale.com/timescaledb/latest/how-to-guides/)
- [InfluxDB Concepts](https://docs.influxdata.com/influxdb/)

## FAQ
**Q: When should I use a time-series database instead of a regular database?**
A: When you have high-volume timestamped data with append-heavy workloads and need efficient time-based queries and aggregations.

**Q: How much can compression reduce storage costs?**
A: Typically 90-95% for time-series data, depending on data patterns and compression settings.

**Q: Should I always use continuous aggregates?**
A: Use them for frequently-queried aggregations over large datasets. They trade storage for query performance.

**Q: How do I handle out-of-order data?**
A: TimescaleDB handles late-arriving data automatically. Configure the chunk time interval appropriately and refresh continuous aggregates as needed.
