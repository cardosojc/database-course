# Week 20: Stream Processing and Real-time Analytics

## Learning Objectives
By the end of this week, you will:
- Understand stream processing concepts and architectures
- Master event-driven data processing patterns
- Learn windowing techniques for streaming data
- Implement real-time aggregations and analytics
- Handle late-arriving and out-of-order events
- Design exactly-once processing semantics
- Build scalable real-time data pipelines

## Learning Materials

### 📖 Reading Materials
1. **Stream Processing Fundamentals**
   - [Stream Processing Concepts](https://kafka.apache.org/documentation/streams/)
   - [Event-Driven Architecture](https://martinfowler.com/articles/201701-event-driven.html)

2. **Windowing and Time**
   - [Streaming Windows](https://www.oreilly.com/library/view/streaming-systems/9781491983867/)
   - [Event Time vs Processing Time](https://www.confluent.io/blog/event-time-vs-processing-time/)

3. **Stream Databases**
   - [Materialize Concepts](https://materialize.com/docs/overview/what-is-materialize/)
   - [Apache Flink SQL](https://nightlies.apache.org/flink/flink-docs-master/docs/dev/table/sql/queries/overview/)

### 🎥 Video Resources
- [Stream Processing Explained](https://www.youtube.com/watch?v=7N4qx-z1BRA)
- [Real-Time Analytics Patterns](https://www.youtube.com/watch?v=FaRFD6TZgPU)

## Core Concepts

### Stream Processing vs Batch Processing

#### Batch Processing
- **Processing**: Large chunks of data at intervals
- **Latency**: Minutes to hours
- **Use Case**: Historical analysis, ETL
- **Examples**: Daily reports, nightly aggregations

#### Stream Processing
- **Processing**: Events as they arrive
- **Latency**: Milliseconds to seconds
- **Use Case**: Real-time dashboards, alerting
- **Examples**: Fraud detection, monitoring

### Event Time vs Processing Time

#### Event Time
- When event actually occurred
- More accurate for analytics
- Requires timestamp in event
- Handles out-of-order events

#### Processing Time
- When system processes event
- Simpler to implement
- Can drift from reality
- Good for simple use cases

### Windowing Operations

#### Tumbling Windows
- Fixed size, non-overlapping
- Example: Every 5 minutes

#### Hopping Windows
- Fixed size, overlapping
- Example: 10-minute window, sliding every 5 minutes

#### Sliding Windows
- Continuous, event-based
- Example: Last 100 events

#### Session Windows
- Dynamic based on activity gaps
- Example: User session with 30-minute timeout

## Hands-on Exercises

### Exercise 1: Event Stream Tables
```sql
-- Create event stream table
CREATE TABLE event_stream (
    event_id BIGSERIAL PRIMARY KEY,
    event_time TIMESTAMPTZ NOT NULL,
    event_type VARCHAR(50) NOT NULL,
    user_id INTEGER,
    session_id VARCHAR(100),
    event_data JSONB,
    processed_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- Create index for time-based queries
CREATE INDEX idx_event_stream_time ON event_stream(event_time);
CREATE INDEX idx_event_stream_type ON event_stream(event_type, event_time);

-- Simulate streaming data ingestion
CREATE OR REPLACE FUNCTION ingest_event_stream(
    p_event_type VARCHAR,
    p_user_id INTEGER,
    p_session_id VARCHAR,
    p_event_data JSONB,
    p_event_time TIMESTAMPTZ DEFAULT NULL
)
RETURNS BIGINT AS $$
DECLARE
    new_event_id BIGINT;
BEGIN
    INSERT INTO event_stream (event_time, event_type, user_id, session_id, event_data)
    VALUES (
        COALESCE(p_event_time, CURRENT_TIMESTAMP),
        p_event_type,
        p_user_id,
        p_session_id,
        p_event_data
    )
    RETURNING event_id INTO new_event_id;

    RETURN new_event_id;
END;
$$ LANGUAGE plpgsql;

-- Generate sample stream data
DO $$
DECLARE
    i INTEGER;
    event_types TEXT[] := ARRAY['page_view', 'click', 'purchase', 'logout'];
    session_id VARCHAR;
BEGIN
    FOR i IN 1..10000 LOOP
        session_id := md5(random()::TEXT || clock_timestamp()::TEXT);

        PERFORM ingest_event_stream(
            event_types[1 + floor(random() * array_length(event_types, 1))::INTEGER],
            (random() * 1000)::INTEGER + 1,
            session_id,
            jsonb_build_object(
                'page', '/page/' || (random() * 100)::INTEGER,
                'referrer', 'https://example.com',
                'duration', (random() * 300)::INTEGER
            ),
            CURRENT_TIMESTAMP - (random() * INTERVAL '1 hour')
        );

        -- Simulate streaming delay
        IF i % 1000 = 0 THEN
            RAISE NOTICE 'Ingested % events', i;
        END IF;
    END LOOP;
END $$;
```

### Exercise 2: Tumbling Window Aggregations
```sql
-- Create function for tumbling window aggregation
CREATE OR REPLACE FUNCTION tumbling_window_stats(
    p_window_size INTERVAL,
    p_start_time TIMESTAMPTZ,
    p_end_time TIMESTAMPTZ
)
RETURNS TABLE(
    window_start TIMESTAMPTZ,
    window_end TIMESTAMPTZ,
    event_type VARCHAR,
    event_count BIGINT,
    unique_users BIGINT,
    unique_sessions BIGINT
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        date_trunc_interval(event_time, p_window_size) AS window_start,
        date_trunc_interval(event_time, p_window_size) + p_window_size AS window_end,
        es.event_type,
        COUNT(*) AS event_count,
        COUNT(DISTINCT es.user_id) AS unique_users,
        COUNT(DISTINCT es.session_id) AS unique_sessions
    FROM event_stream es
    WHERE es.event_time >= p_start_time
      AND es.event_time < p_end_time
    GROUP BY window_start, es.event_type
    ORDER BY window_start, es.event_type;
END;
$$ LANGUAGE plpgsql;

-- Helper function for interval truncation
CREATE OR REPLACE FUNCTION date_trunc_interval(
    timestamp TIMESTAMPTZ,
    interval_size INTERVAL
)
RETURNS TIMESTAMPTZ AS $$
BEGIN
    RETURN TO_TIMESTAMP(
        FLOOR(EXTRACT(EPOCH FROM timestamp) / EXTRACT(EPOCH FROM interval_size)) *
        EXTRACT(EPOCH FROM interval_size)
    );
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Query 5-minute tumbling windows
SELECT * FROM tumbling_window_stats(
    '5 minutes'::INTERVAL,
    NOW() - INTERVAL '1 hour',
    NOW()
);

-- Create materialized view for real-time dashboard
CREATE MATERIALIZED VIEW mv_realtime_metrics AS
SELECT
    date_trunc('minute', event_time) AS minute,
    event_type,
    COUNT(*) AS event_count,
    COUNT(DISTINCT user_id) AS unique_users,
    COUNT(DISTINCT session_id) AS active_sessions,
    ROUND(AVG(EXTRACT(EPOCH FROM (processed_at - event_time))), 2) AS avg_latency_seconds
FROM event_stream
WHERE event_time >= NOW() - INTERVAL '1 hour'
GROUP BY minute, event_type;

CREATE INDEX idx_mv_realtime_minute ON mv_realtime_metrics(minute DESC);

-- Auto-refresh function
CREATE OR REPLACE FUNCTION refresh_realtime_metrics()
RETURNS VOID AS $$
BEGIN
    REFRESH MATERIALIZED VIEW CONCURRENTLY mv_realtime_metrics;
END;
$$ LANGUAGE plpgsql;
```

### Exercise 3: Hopping Windows and Sliding Aggregations
```sql
-- Hopping window implementation (10-minute window, 5-minute hop)
CREATE OR REPLACE FUNCTION hopping_window_stats(
    p_window_size INTERVAL DEFAULT '10 minutes',
    p_hop_size INTERVAL DEFAULT '5 minutes',
    p_start_time TIMESTAMPTZ DEFAULT NOW() - INTERVAL '1 hour',
    p_end_time TIMESTAMPTZ DEFAULT NOW()
)
RETURNS TABLE(
    window_start TIMESTAMPTZ,
    window_end TIMESTAMPTZ,
    event_type VARCHAR,
    event_count BIGINT,
    events_per_minute NUMERIC
) AS $$
BEGIN
    RETURN QUERY
    WITH window_bounds AS (
        SELECT
            window_start,
            window_start + p_window_size AS window_end
        FROM generate_series(
            p_start_time,
            p_end_time,
            p_hop_size
        ) AS window_start
    )
    SELECT
        wb.window_start,
        wb.window_end,
        es.event_type,
        COUNT(*) AS event_count,
        ROUND(COUNT(*)::NUMERIC / EXTRACT(EPOCH FROM p_window_size) * 60, 2) AS events_per_minute
    FROM window_bounds wb
    JOIN event_stream es
        ON es.event_time >= wb.window_start
        AND es.event_time < wb.window_end
    GROUP BY wb.window_start, wb.window_end, es.event_type
    ORDER BY wb.window_start, es.event_type;
END;
$$ LANGUAGE plpgsql;

-- Test hopping window
SELECT * FROM hopping_window_stats('10 minutes', '5 minutes');

-- Sliding window for moving average
CREATE OR REPLACE FUNCTION sliding_window_metrics(
    p_user_id INTEGER,
    p_window_events INTEGER DEFAULT 100
)
RETURNS TABLE(
    event_time TIMESTAMPTZ,
    event_type VARCHAR,
    events_in_window BIGINT,
    avg_duration NUMERIC
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        es.event_time,
        es.event_type,
        COUNT(*) OVER (
            ORDER BY es.event_time
            ROWS BETWEEN p_window_events PRECEDING AND CURRENT ROW
        ) AS events_in_window,
        ROUND(AVG((es.event_data->>'duration')::NUMERIC) OVER (
            ORDER BY es.event_time
            ROWS BETWEEN p_window_events PRECEDING AND CURRENT ROW
        ), 2) AS avg_duration
    FROM event_stream es
    WHERE es.user_id = p_user_id
      AND es.event_data ? 'duration'
    ORDER BY es.event_time DESC
    LIMIT 1000;
END;
$$ LANGUAGE plpgsql;

-- Test sliding window
SELECT * FROM sliding_window_metrics(42, 50);
```

### Exercise 4: Session Windows and Event Correlation
```sql
-- Session detection with timeout
CREATE OR REPLACE FUNCTION detect_sessions(
    p_timeout INTERVAL DEFAULT '30 minutes'
)
RETURNS TABLE(
    session_num BIGINT,
    user_id INTEGER,
    session_start TIMESTAMPTZ,
    session_end TIMESTAMPTZ,
    event_count BIGINT,
    session_duration INTERVAL
) AS $$
BEGIN
    RETURN QUERY
    WITH ordered_events AS (
        SELECT
            event_id,
            event_time,
            user_id,
            LAG(event_time) OVER (PARTITION BY user_id ORDER BY event_time) AS prev_event_time
        FROM event_stream
    ),
    session_boundaries AS (
        SELECT
            event_id,
            event_time,
            user_id,
            CASE
                WHEN prev_event_time IS NULL OR
                     event_time - prev_event_time > p_timeout
                THEN 1
                ELSE 0
            END AS is_new_session
        FROM ordered_events
    ),
    session_groups AS (
        SELECT
            event_id,
            event_time,
            user_id,
            SUM(is_new_session) OVER (
                PARTITION BY user_id
                ORDER BY event_time
                ROWS UNBOUNDED PRECEDING
            ) AS session_group
        FROM session_boundaries
    )
    SELECT
        ROW_NUMBER() OVER (ORDER BY MIN(event_time)) AS session_num,
        user_id,
        MIN(event_time) AS session_start,
        MAX(event_time) AS session_end,
        COUNT(*) AS event_count,
        MAX(event_time) - MIN(event_time) AS session_duration
    FROM session_groups
    GROUP BY user_id, session_group
    HAVING COUNT(*) > 1  -- At least 2 events in session
    ORDER BY session_start DESC;
END;
$$ LANGUAGE plpgsql;

-- Find active sessions
SELECT * FROM detect_sessions('30 minutes')
WHERE session_end >= NOW() - INTERVAL '1 hour'
LIMIT 50;

-- Event sequence patterns (funnel analysis)
CREATE OR REPLACE FUNCTION funnel_analysis(
    p_event_sequence TEXT[],
    p_time_window INTERVAL DEFAULT '1 hour'
)
RETURNS TABLE(
    user_id INTEGER,
    step_1_time TIMESTAMPTZ,
    step_2_time TIMESTAMPTZ,
    step_3_time TIMESTAMPTZ,
    total_duration INTERVAL,
    completed BOOLEAN
) AS $$
BEGIN
    RETURN QUERY
    WITH step_1 AS (
        SELECT DISTINCT ON (user_id)
            user_id,
            event_time AS step_1_time
        FROM event_stream
        WHERE event_type = p_event_sequence[1]
        ORDER BY user_id, event_time DESC
    ),
    step_2 AS (
        SELECT DISTINCT ON (user_id)
            user_id,
            event_time AS step_2_time
        FROM event_stream
        WHERE event_type = p_event_sequence[2]
        ORDER BY user_id, event_time DESC
    ),
    step_3 AS (
        SELECT DISTINCT ON (user_id)
            user_id,
            event_time AS step_3_time
        FROM event_stream
        WHERE event_type = p_event_sequence[3]
        ORDER BY user_id, event_time DESC
    )
    SELECT
        s1.user_id,
        s1.step_1_time,
        s2.step_2_time,
        s3.step_3_time,
        COALESCE(s3.step_3_time, s2.step_2_time, s1.step_1_time) - s1.step_1_time AS total_duration,
        s3.step_3_time IS NOT NULL AS completed
    FROM step_1 s1
    LEFT JOIN step_2 s2 ON s1.user_id = s2.user_id
        AND s2.step_2_time > s1.step_1_time
        AND s2.step_2_time <= s1.step_1_time + p_time_window
    LEFT JOIN step_3 s3 ON s2.user_id = s3.user_id
        AND s3.step_3_time > s2.step_2_time
        AND s3.step_3_time <= s2.step_2_time + p_time_window;
END;
$$ LANGUAGE plpgsql;

-- Analyze conversion funnel
SELECT
    COUNT(*) AS total_users,
    COUNT(*) FILTER (WHERE step_2_time IS NOT NULL) AS completed_step_2,
    COUNT(*) FILTER (WHERE step_3_time IS NOT NULL) AS completed_step_3,
    ROUND(COUNT(*) FILTER (WHERE step_2_time IS NOT NULL)::NUMERIC / COUNT(*) * 100, 2) AS step_2_conversion,
    ROUND(COUNT(*) FILTER (WHERE step_3_time IS NOT NULL)::NUMERIC / COUNT(*) FILTER (WHERE step_2_time IS NOT NULL) * 100, 2) AS step_3_conversion
FROM funnel_analysis(ARRAY['page_view', 'click', 'purchase']);
```

### Exercise 5: Real-Time Alerting and Anomaly Detection
```sql
-- Create alerts table
CREATE TABLE realtime_alerts (
    alert_id SERIAL PRIMARY KEY,
    alert_time TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    alert_type VARCHAR(50),
    severity VARCHAR(20),
    message TEXT,
    event_data JSONB,
    acknowledged BOOLEAN DEFAULT FALSE
);

-- Real-time anomaly detection function
CREATE OR REPLACE FUNCTION detect_anomalies()
RETURNS TABLE(
    alert_type VARCHAR,
    severity VARCHAR,
    message TEXT,
    supporting_data JSONB
) AS $$
BEGIN
    -- High event rate alert
    RETURN QUERY
    WITH recent_rates AS (
        SELECT
            event_type,
            COUNT(*) AS event_count,
            COUNT(*) / 5.0 AS events_per_minute
        FROM event_stream
        WHERE event_time >= NOW() - INTERVAL '5 minutes'
        GROUP BY event_type
    ),
    baseline_rates AS (
        SELECT
            event_type,
            AVG(event_count) AS avg_event_count,
            STDDEV(event_count) AS stddev_event_count
        FROM (
            SELECT
                event_type,
                date_trunc('minute', event_time) AS minute,
                COUNT(*) AS event_count
            FROM event_stream
            WHERE event_time >= NOW() - INTERVAL '1 hour'
              AND event_time < NOW() - INTERVAL '5 minutes'
            GROUP BY event_type, minute
        ) historical
        GROUP BY event_type
    )
    SELECT
        'HIGH_EVENT_RATE'::VARCHAR AS alert_type,
        CASE
            WHEN rr.event_count > br.avg_event_count + (3 * br.stddev_event_count) THEN 'CRITICAL'
            WHEN rr.event_count > br.avg_event_count + (2 * br.stddev_event_count) THEN 'WARNING'
            ELSE 'INFO'
        END::VARCHAR AS severity,
        format('High %s event rate: %.1f events/min (baseline: %.1f)',
               rr.event_type, rr.events_per_minute, br.avg_event_count / 60.0) AS message,
        jsonb_build_object(
            'event_type', rr.event_type,
            'current_rate', rr.events_per_minute,
            'baseline_rate', br.avg_event_count / 60.0,
            'threshold_exceeded', rr.event_count > br.avg_event_count + (2 * br.stddev_event_count)
        ) AS supporting_data
    FROM recent_rates rr
    JOIN baseline_rates br ON rr.event_type = br.event_type
    WHERE rr.event_count > br.avg_event_count + (2 * br.stddev_event_count);
END;
$$ LANGUAGE plpgsql;

-- Check for anomalies and create alerts
INSERT INTO realtime_alerts (alert_type, severity, message, event_data)
SELECT alert_type, severity, message, supporting_data
FROM detect_anomalies()
WHERE severity IN ('WARNING', 'CRITICAL');

-- Real-time metrics aggregation
CREATE OR REPLACE FUNCTION realtime_dashboard_metrics()
RETURNS TABLE(
    metric_name VARCHAR,
    metric_value NUMERIC,
    timestamp TIMESTAMPTZ
) AS $$
BEGIN
    RETURN QUERY
    SELECT 'total_events_1min'::VARCHAR, COUNT(*)::NUMERIC, NOW()
    FROM event_stream WHERE event_time >= NOW() - INTERVAL '1 minute'

    UNION ALL

    SELECT 'active_users_5min'::VARCHAR, COUNT(DISTINCT user_id)::NUMERIC, NOW()
    FROM event_stream WHERE event_time >= NOW() - INTERVAL '5 minutes'

    UNION ALL

    SELECT 'active_sessions_5min'::VARCHAR, COUNT(DISTINCT session_id)::NUMERIC, NOW()
    FROM event_stream WHERE event_time >= NOW() - INTERVAL '5 minutes'

    UNION ALL

    SELECT 'avg_latency_1min'::VARCHAR,
           ROUND(AVG(EXTRACT(EPOCH FROM (processed_at - event_time)))::NUMERIC, 2),
           NOW()
    FROM event_stream WHERE event_time >= NOW() - INTERVAL '1 minute'

    UNION ALL

    SELECT 'purchase_conversion_rate_1hr'::VARCHAR,
           ROUND((COUNT(*) FILTER (WHERE event_type = 'purchase')::NUMERIC /
                  NULLIF(COUNT(*) FILTER (WHERE event_type = 'page_view'), 0) * 100), 2),
           NOW()
    FROM event_stream WHERE event_time >= NOW() - INTERVAL '1 hour';
END;
$$ LANGUAGE plpgsql;

-- Get current dashboard metrics
SELECT * FROM realtime_dashboard_metrics();

-- Late event handling
CREATE TABLE late_events (
    late_event_id SERIAL PRIMARY KEY,
    original_event_id BIGINT,
    event_time TIMESTAMPTZ,
    processed_at TIMESTAMPTZ,
    lateness INTERVAL,
    event_data JSONB
);

CREATE OR REPLACE FUNCTION handle_late_event(
    p_event_id BIGINT,
    p_max_lateness INTERVAL DEFAULT '1 hour'
)
RETURNS BOOLEAN AS $$
DECLARE
    event_lateness INTERVAL;
BEGIN
    SELECT processed_at - event_time
    INTO event_lateness
    FROM event_stream
    WHERE event_id = p_event_id;

    IF event_lateness > p_max_lateness THEN
        -- Too late, log and skip
        INSERT INTO late_events (original_event_id, event_time, processed_at, lateness, event_data)
        SELECT event_id, event_time, processed_at, event_lateness, event_data
        FROM event_stream
        WHERE event_id = p_event_id;

        RETURN FALSE;
    END IF;

    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;
```

## Weekly Project: Real-Time Analytics Platform

Build a comprehensive real-time analytics system:

1. **Event Ingestion**: High-throughput event collection
2. **Stream Processing**: Real-time aggregations and windowing
3. **Anomaly Detection**: Automatic alerting
4. **Dashboard**: Live metrics and visualizations
5. **Session Tracking**: User behavior analysis

### Project Features
- Tumbling and hopping window aggregations
- Session detection and analysis
- Funnel analysis and conversion tracking
- Real-time alerting
- Performance monitoring

## Advanced Topics

### Exactly-Once Semantics
- Idempotent operations
- Transactional processing
- Deduplication strategies
- Checkpointing

### State Management
- Windowed state
- Keyed state
- Checkpointing and recovery
- State backends

### Watermarks
- Track event time progress
- Handle late data
- Trigger window computation
- Balance latency vs completeness

## Best Practices

### 1. Choose Right Window Type
- Tumbling for non-overlapping periods
- Hopping for trend analysis
- Session for user behavior
- Consider late data handling

### 2. Handle Late Events
- Set reasonable watermarks
- Allow late data within bounds
- Log excessively late events
- Decide on update vs ignore strategy

### 3. Optimize Performance
- Minimize state size
- Use appropriate indexes
- Batch small events
- Parallelize where possible

### 4. Monitor Stream Health
- Track processing lag
- Monitor backpressure
- Alert on anomalies
- Measure end-to-end latency

### 5. Design for Failure
- Implement checkpointing
- Use exactly-once semantics when needed
- Handle poison messages
- Plan recovery strategy

## Self-Assessment

### Quiz Questions
1. What's the difference between event time and processing time?
2. How do tumbling windows differ from hopping windows?
3. What are watermarks and why are they important?
4. How do you handle late-arriving events?
5. What is exactly-once processing semantics?

### Practical Exercises
1. Implement tumbling window aggregations
2. Build a session detection system
3. Create a real-time funnel analysis
4. Design an anomaly detection system
5. Handle late and out-of-order events

### Reflection Questions
- When should you use stream processing vs batch?
- How do you balance latency with accuracy?
- What are the trade-offs of different window types?

## Next Week Preview
Week 21 will cover database security and encryption, exploring authentication, authorization, data protection, and compliance.

## Additional Resources
- [Stream Processing with Apache Kafka](https://kafka.apache.org/documentation/streams/)
- [Materialize Documentation](https://materialize.com/docs/)
- [The Dataflow Model Paper](https://research.google/pubs/pub43864/)

## FAQ
**Q: When should I use stream processing instead of batch?**
A: When you need sub-second to minute latency, continuous processing, or real-time alerting.

**Q: How do I handle events arriving out of order?**
A: Use event time with watermarks, allow late data within bounds, and decide on late data policy.

**Q: What's the best window size for my use case?**
A: Balance between latency (smaller windows) and statistical significance (larger windows). Test with your data.

**Q: How do I ensure exactly-once processing?**
A: Use idempotent operations, transactional writes, and maintain processing state with checkpoints.
