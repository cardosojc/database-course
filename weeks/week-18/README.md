# Week 18: In-Memory Databases and Caching

## Learning Objectives
By the end of this week, you will:
- Understand in-memory database architectures and use cases
- Master Redis data structures and operations
- Learn caching strategies (write-through, write-back, cache-aside)
- Implement cache invalidation patterns
- Optimize cache hit rates and performance
- Handle distributed caching and cache coherence
- Design effective caching layers for applications

## Learning Materials

### 📖 Reading Materials
1. **In-Memory Database Fundamentals**
   - [Redis Architecture](https://redis.io/docs/about/)
   - [In-Memory Computing](https://www.gridgain.com/resources/blog/in-memory-computing-101)

2. **Caching Strategies**
   - [Caching Best Practices](https://aws.amazon.com/caching/best-practices/)
   - [Cache Invalidation Patterns](https://docs.aws.amazon.com/AmazonElastiCache/latest/red-ug/Strategies.html)

3. **Redis Patterns**
   - [Redis Use Cases](https://redis.io/docs/manual/patterns/)
   - [Redis Performance](https://redis.io/docs/manual/optimization/)

### 🎥 Video Resources
- [Redis Crash Course](https://www.youtube.com/watch?v=jgpVdJB2sKQ)
- [Caching Strategies Explained](https://www.youtube.com/watch?v=U3RkDLtS7uY)

## Core Concepts

### In-Memory Database Characteristics

#### Key Features
- **Speed**: Data in RAM, microsecond latency
- **Volatility**: Data lost on restart (unless persisted)
- **Simplicity**: Simple data structures, key-value model
- **Scalability**: Horizontal scaling with sharding
- **Persistence**: Optional disk snapshots or logs

#### Use Cases
- **Session Storage**: User sessions, shopping carts
- **Caching**: Database query results, computed values
- **Real-Time Analytics**: Counters, leaderboards, statistics
- **Message Queues**: Pub/sub, task queues
- **Rate Limiting**: API throttling, quota management

### Caching Strategies

#### 1. Cache-Aside (Lazy Loading)
- Application manages cache
- Read: Check cache, then database
- Write: Update database, invalidate cache
- **Pros**: Only cache requested data
- **Cons**: Cache misses add latency

#### 2. Write-Through
- Write to cache and database together
- Read: Always from cache
- **Pros**: Cache always fresh
- **Cons**: Write latency, unused data cached

#### 3. Write-Back (Write-Behind)
- Write to cache immediately
- Async write to database
- **Pros**: Fast writes
- **Cons**: Risk of data loss

#### 4. Refresh-Ahead
- Proactively refresh before expiration
- **Pros**: No cache miss latency
- **Cons**: Complex to implement

### Redis Data Structures

#### 1. Strings
- Simple key-value pairs
- Binary safe, up to 512MB
- Operations: GET, SET, INCR, APPEND

#### 2. Lists
- Ordered collections
- Fast head/tail operations
- Operations: LPUSH, RPUSH, LPOP, RPOP

#### 3. Sets
- Unordered unique elements
- Set operations (union, intersection)
- Operations: SADD, SMEMBERS, SINTER

#### 4. Sorted Sets
- Sets with scores
- Automatic ordering
- Operations: ZADD, ZRANGE, ZRANK

#### 5. Hashes
- Field-value pairs
- Efficient for objects
- Operations: HSET, HGET, HGETALL

## Hands-on Exercises

### Exercise 1: Implementing Cache with PostgreSQL
```sql
-- Create cache table
CREATE TABLE application_cache (
    cache_key VARCHAR(255) PRIMARY KEY,
    cache_value TEXT,
    data_type VARCHAR(50),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP,
    hit_count INTEGER DEFAULT 0,
    last_accessed TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create index for TTL cleanup
CREATE INDEX idx_cache_expires ON application_cache(expires_at)
WHERE expires_at IS NOT NULL;

-- Cache SET with TTL
CREATE OR REPLACE FUNCTION cache_set(
    p_key VARCHAR,
    p_value TEXT,
    p_ttl_seconds INTEGER DEFAULT NULL,
    p_data_type VARCHAR DEFAULT 'string'
)
RETURNS VOID AS $$
BEGIN
    INSERT INTO application_cache (cache_key, cache_value, data_type, expires_at)
    VALUES (
        p_key,
        p_value,
        p_data_type,
        CASE WHEN p_ttl_seconds IS NOT NULL
             THEN CURRENT_TIMESTAMP + (p_ttl_seconds || ' seconds')::INTERVAL
             ELSE NULL
        END
    )
    ON CONFLICT (cache_key) DO UPDATE SET
        cache_value = EXCLUDED.cache_value,
        data_type = EXCLUDED.data_type,
        expires_at = EXCLUDED.expires_at,
        created_at = CURRENT_TIMESTAMP,
        hit_count = 0;
END;
$$ LANGUAGE plpgsql;

-- Cache GET with hit tracking
CREATE OR REPLACE FUNCTION cache_get(p_key VARCHAR)
RETURNS TEXT AS $$
DECLARE
    result TEXT;
BEGIN
    SELECT cache_value
    INTO result
    FROM application_cache
    WHERE cache_key = p_key
      AND (expires_at IS NULL OR expires_at > CURRENT_TIMESTAMP);

    IF FOUND THEN
        UPDATE application_cache
        SET hit_count = hit_count + 1,
            last_accessed = CURRENT_TIMESTAMP
        WHERE cache_key = p_key;
    END IF;

    RETURN result;
END;
$$ LANGUAGE plpgsql;

-- Cache DELETE
CREATE OR REPLACE FUNCTION cache_delete(p_key VARCHAR)
RETURNS BOOLEAN AS $$
BEGIN
    DELETE FROM application_cache WHERE cache_key = p_key;
    RETURN FOUND;
END;
$$ LANGUAGE plpgsql;

-- Cache EXPIRE (set/update TTL)
CREATE OR REPLACE FUNCTION cache_expire(
    p_key VARCHAR,
    p_ttl_seconds INTEGER
)
RETURNS BOOLEAN AS $$
BEGIN
    UPDATE application_cache
    SET expires_at = CURRENT_TIMESTAMP + (p_ttl_seconds || ' seconds')::INTERVAL
    WHERE cache_key = p_key;
    RETURN FOUND;
END;
$$ LANGUAGE plpgsql;

-- Cleanup expired entries
CREATE OR REPLACE FUNCTION cache_cleanup_expired()
RETURNS INTEGER AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    DELETE FROM application_cache
    WHERE expires_at IS NOT NULL
      AND expires_at <= CURRENT_TIMESTAMP;

    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    RETURN deleted_count;
END;
$$ LANGUAGE plpgsql;

-- Cache statistics
CREATE OR REPLACE FUNCTION cache_stats()
RETURNS TABLE(
    total_keys BIGINT,
    expired_keys BIGINT,
    total_hits BIGINT,
    avg_hits_per_key NUMERIC,
    most_accessed_keys TEXT[]
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        COUNT(*)::BIGINT AS total_keys,
        COUNT(*) FILTER (WHERE expires_at <= CURRENT_TIMESTAMP)::BIGINT AS expired_keys,
        SUM(hit_count)::BIGINT AS total_hits,
        ROUND(AVG(hit_count), 2) AS avg_hits_per_key,
        ARRAY(
            SELECT cache_key
            FROM application_cache
            ORDER BY hit_count DESC
            LIMIT 10
        ) AS most_accessed_keys
    FROM application_cache;
END;
$$ LANGUAGE plpgsql;

-- Test cache operations
SELECT cache_set('user:1:profile', '{"name":"Alice","email":"alice@example.com"}', 3600, 'json');
SELECT cache_set('config:feature_flags', '{"new_ui":true,"beta_features":false}', 300);
SELECT cache_set('session:abc123', 'user_id=1;authenticated=true', 1800);

SELECT cache_get('user:1:profile');
SELECT cache_get('config:feature_flags');

SELECT * FROM cache_stats();
```

### Exercise 2: Cache-Aside Pattern Implementation
```sql
-- Source table (database)
CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(200),
    category VARCHAR(100),
    price NUMERIC(10, 2),
    description TEXT,
    stock_quantity INTEGER,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Insert sample products
INSERT INTO products (product_name, category, price, description, stock_quantity) VALUES
    ('Laptop Pro 15', 'Electronics', 1299.99, 'High-performance laptop', 50),
    ('Wireless Mouse', 'Accessories', 29.99, 'Ergonomic wireless mouse', 200),
    ('USB-C Hub', 'Accessories', 49.99, '7-port USB-C hub', 100),
    ('Monitor 27"', 'Electronics', 399.99, '4K monitor', 30);

-- Cache-aside read function
CREATE OR REPLACE FUNCTION get_product_cached(p_product_id INTEGER)
RETURNS JSONB AS $$
DECLARE
    cache_key VARCHAR;
    cached_value TEXT;
    product_data JSONB;
BEGIN
    cache_key := 'product:' || p_product_id;

    -- Try cache first
    cached_value := cache_get(cache_key);

    IF cached_value IS NOT NULL THEN
        RAISE NOTICE 'Cache HIT for product %', p_product_id;
        RETURN cached_value::JSONB;
    END IF;

    -- Cache miss - query database
    RAISE NOTICE 'Cache MISS for product %', p_product_id;

    SELECT jsonb_build_object(
        'product_id', product_id,
        'product_name', product_name,
        'category', category,
        'price', price,
        'stock_quantity', stock_quantity
    )
    INTO product_data
    FROM products
    WHERE product_id = p_product_id;

    IF product_data IS NOT NULL THEN
        -- Store in cache with 1 hour TTL
        PERFORM cache_set(cache_key, product_data::TEXT, 3600, 'json');
    END IF;

    RETURN product_data;
END;
$$ LANGUAGE plpgsql;

-- Cache-aside write function
CREATE OR REPLACE FUNCTION update_product_cached(
    p_product_id INTEGER,
    p_price NUMERIC DEFAULT NULL,
    p_stock_quantity INTEGER DEFAULT NULL
)
RETURNS BOOLEAN AS $$
DECLARE
    cache_key VARCHAR;
BEGIN
    cache_key := 'product:' || p_product_id;

    -- Update database
    UPDATE products
    SET
        price = COALESCE(p_price, price),
        stock_quantity = COALESCE(p_stock_quantity, stock_quantity),
        updated_at = CURRENT_TIMESTAMP
    WHERE product_id = p_product_id;

    IF FOUND THEN
        -- Invalidate cache
        PERFORM cache_delete(cache_key);
        RAISE NOTICE 'Invalidated cache for product %', p_product_id;
        RETURN TRUE;
    END IF;

    RETURN FALSE;
END;
$$ LANGUAGE plpgsql;

-- Test cache-aside pattern
SELECT get_product_cached(1);  -- Cache MISS
SELECT get_product_cached(1);  -- Cache HIT
SELECT update_product_cached(1, 1199.99, NULL);  -- Invalidate cache
SELECT get_product_cached(1);  -- Cache MISS again
```

### Exercise 3: Advanced Caching Patterns
```sql
-- Query result caching with automatic invalidation
CREATE TABLE cached_queries (
    query_hash VARCHAR(64) PRIMARY KEY,
    query_sql TEXT NOT NULL,
    result_data JSONB,
    dependencies TEXT[],  -- Tables involved
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP,
    hit_count INTEGER DEFAULT 0
);

-- Function to cache query results
CREATE OR REPLACE FUNCTION cache_query_result(
    p_query TEXT,
    p_ttl_seconds INTEGER DEFAULT 300
)
RETURNS JSONB AS $$
DECLARE
    query_hash VARCHAR;
    cached_result JSONB;
    fresh_result JSONB;
BEGIN
    query_hash := md5(p_query);

    -- Check cache
    SELECT result_data
    INTO cached_result
    FROM cached_queries
    WHERE query_hash = query_hash
      AND (expires_at IS NULL OR expires_at > CURRENT_TIMESTAMP);

    IF FOUND THEN
        UPDATE cached_queries
        SET hit_count = hit_count + 1
        WHERE query_hash = query_hash;

        RAISE NOTICE 'Query cache HIT';
        RETURN cached_result;
    END IF;

    RAISE NOTICE 'Query cache MISS - executing query';

    -- Execute query and cache result
    EXECUTE format('SELECT jsonb_agg(row_to_json(t)) FROM (%s) t', p_query)
    INTO fresh_result;

    INSERT INTO cached_queries (query_hash, query_sql, result_data, expires_at)
    VALUES (
        query_hash,
        p_query,
        fresh_result,
        CURRENT_TIMESTAMP + (p_ttl_seconds || ' seconds')::INTERVAL
    )
    ON CONFLICT (query_hash) DO UPDATE SET
        result_data = EXCLUDED.result_data,
        created_at = CURRENT_TIMESTAMP,
        expires_at = EXCLUDED.expires_at,
        hit_count = 0;

    RETURN fresh_result;
END;
$$ LANGUAGE plpgsql;

-- Multi-level cache (L1: local, L2: shared)
CREATE TABLE cache_l1 (
    cache_key VARCHAR(255) PRIMARY KEY,
    cache_value TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP
);

CREATE TABLE cache_l2 (
    cache_key VARCHAR(255) PRIMARY KEY,
    cache_value TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP
);

CREATE OR REPLACE FUNCTION multilevel_cache_get(p_key VARCHAR)
RETURNS TEXT AS $$
DECLARE
    result TEXT;
BEGIN
    -- Try L1 cache
    SELECT cache_value INTO result
    FROM cache_l1
    WHERE cache_key = p_key
      AND (expires_at IS NULL OR expires_at > CURRENT_TIMESTAMP);

    IF FOUND THEN
        RAISE NOTICE 'L1 cache HIT';
        RETURN result;
    END IF;

    -- Try L2 cache
    SELECT cache_value INTO result
    FROM cache_l2
    WHERE cache_key = p_key
      AND (expires_at IS NULL OR expires_at > CURRENT_TIMESTAMP);

    IF FOUND THEN
        RAISE NOTICE 'L2 cache HIT - promoting to L1';

        -- Promote to L1
        INSERT INTO cache_l1 (cache_key, cache_value, expires_at)
        SELECT cache_key, cache_value, expires_at
        FROM cache_l2
        WHERE cache_key = p_key
        ON CONFLICT (cache_key) DO UPDATE SET
            cache_value = EXCLUDED.cache_value,
            expires_at = EXCLUDED.expires_at;

        RETURN result;
    END IF;

    RAISE NOTICE 'Cache MISS at all levels';
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;
```

### Exercise 4: Rate Limiting with Caching
```sql
-- Rate limiting table
CREATE TABLE rate_limits (
    limit_key VARCHAR(255) PRIMARY KEY,
    request_count INTEGER DEFAULT 1,
    window_start TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    window_duration INTERVAL DEFAULT '1 minute',
    max_requests INTEGER DEFAULT 100
);

-- Sliding window rate limiter
CREATE OR REPLACE FUNCTION check_rate_limit(
    p_identifier VARCHAR,  -- user_id, IP address, API key, etc.
    p_max_requests INTEGER DEFAULT 100,
    p_window_duration INTERVAL DEFAULT '1 minute'
)
RETURNS BOOLEAN AS $$
DECLARE
    current_count INTEGER;
    window_start TIMESTAMP;
    is_allowed BOOLEAN;
BEGIN
    -- Get or create rate limit entry
    INSERT INTO rate_limits (limit_key, max_requests, window_duration)
    VALUES (p_identifier, p_max_requests, p_window_duration)
    ON CONFLICT (limit_key) DO NOTHING;

    SELECT request_count, rate_limits.window_start
    INTO current_count, window_start
    FROM rate_limits
    WHERE limit_key = p_identifier;

    -- Check if window has expired
    IF window_start + p_window_duration < CURRENT_TIMESTAMP THEN
        -- Reset window
        UPDATE rate_limits
        SET request_count = 1,
            window_start = CURRENT_TIMESTAMP
        WHERE limit_key = p_identifier;

        RETURN TRUE;
    END IF;

    -- Check if under limit
    IF current_count < p_max_requests THEN
        UPDATE rate_limits
        SET request_count = request_count + 1
        WHERE limit_key = p_identifier;

        RETURN TRUE;
    END IF;

    -- Rate limited
    RETURN FALSE;
END;
$$ LANGUAGE plpgsql;

-- Token bucket rate limiter
CREATE TABLE token_buckets (
    bucket_key VARCHAR(255) PRIMARY KEY,
    tokens NUMERIC DEFAULT 0,
    capacity NUMERIC,
    refill_rate NUMERIC,  -- tokens per second
    last_refill TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE OR REPLACE FUNCTION token_bucket_consume(
    p_identifier VARCHAR,
    p_tokens_needed NUMERIC DEFAULT 1,
    p_capacity NUMERIC DEFAULT 100,
    p_refill_rate NUMERIC DEFAULT 10  -- tokens per second
)
RETURNS BOOLEAN AS $$
DECLARE
    current_tokens NUMERIC;
    time_passed NUMERIC;
    new_tokens NUMERIC;
BEGIN
    -- Initialize or get bucket
    INSERT INTO token_buckets (bucket_key, tokens, capacity, refill_rate)
    VALUES (p_identifier, p_capacity, p_capacity, p_refill_rate)
    ON CONFLICT (bucket_key) DO NOTHING;

    -- Calculate token refill
    SELECT
        tokens,
        EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - last_refill))
    INTO current_tokens, time_passed
    FROM token_buckets
    WHERE bucket_key = p_identifier;

    new_tokens := current_tokens + (time_passed * p_refill_rate);
    new_tokens := LEAST(new_tokens, p_capacity);  -- Cap at capacity

    -- Try to consume tokens
    IF new_tokens >= p_tokens_needed THEN
        UPDATE token_buckets
        SET tokens = new_tokens - p_tokens_needed,
            last_refill = CURRENT_TIMESTAMP
        WHERE bucket_key = p_identifier;

        RETURN TRUE;
    ELSE
        -- Update tokens but don't consume
        UPDATE token_buckets
        SET tokens = new_tokens,
            last_refill = CURRENT_TIMESTAMP
        WHERE bucket_key = p_identifier;

        RETURN FALSE;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Test rate limiting
DO $$
DECLARE
    i INTEGER;
    allowed BOOLEAN;
BEGIN
    -- Test sliding window (10 requests per minute)
    FOR i IN 1..15 LOOP
        allowed := check_rate_limit('user:123', 10, '1 minute');
        RAISE NOTICE 'Request % - Allowed: %', i, allowed;
    END LOOP;
END $$;
```

### Exercise 5: Cache Warming and Preloading
```sql
-- Popular items cache
CREATE TABLE popular_items_cache (
    cache_key VARCHAR(255) PRIMARY KEY,
    item_data JSONB,
    popularity_score NUMERIC,
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Function to warm cache with popular products
CREATE OR REPLACE FUNCTION warm_product_cache(
    p_limit INTEGER DEFAULT 100
)
RETURNS INTEGER AS $$
DECLARE
    warmed_count INTEGER := 0;
BEGIN
    -- Clear old popular items
    DELETE FROM popular_items_cache;

    -- Cache most frequently accessed products
    INSERT INTO popular_items_cache (cache_key, item_data, popularity_score)
    SELECT
        'product:' || ac.cache_key,
        p.product_name::JSONB,
        ac.hit_count::NUMERIC
    FROM application_cache ac
    JOIN products p ON ac.cache_key = 'product:' || p.product_id::TEXT
    WHERE ac.data_type = 'json'
    ORDER BY ac.hit_count DESC
    LIMIT p_limit;

    GET DIAGNOSTICS warmed_count = ROW_COUNT;

    RAISE NOTICE 'Warmed % popular items into cache', warmed_count;
    RETURN warmed_count;
END;
$$ LANGUAGE plpgsql;

-- Predictive cache warming based on access patterns
CREATE OR REPLACE FUNCTION predictive_cache_warm()
RETURNS INTEGER AS $$
DECLARE
    warmed_count INTEGER := 0;
BEGIN
    -- Analyze access patterns and pre-load likely-to-be-accessed data
    WITH access_patterns AS (
        SELECT
            cache_key,
            hit_count,
            EXTRACT(HOUR FROM last_accessed) AS access_hour,
            EXTRACT(DOW FROM last_accessed) AS access_dow
        FROM application_cache
        WHERE last_accessed > CURRENT_TIMESTAMP - INTERVAL '7 days'
    ),
    predicted_keys AS (
        SELECT cache_key
        FROM access_patterns
        WHERE access_hour = EXTRACT(HOUR FROM CURRENT_TIMESTAMP)
          AND access_dow = EXTRACT(DOW FROM CURRENT_TIMESTAMP)
        ORDER BY hit_count DESC
        LIMIT 50
    )
    SELECT COUNT(*) INTO warmed_count
    FROM predicted_keys;

    RAISE NOTICE 'Predicted and warmed % cache entries', warmed_count;
    RETURN warmed_count;
END;
$$ LANGUAGE plpgsql;

-- Schedule cache warming (would use pg_cron in production)
-- SELECT cron.schedule('warm-cache', '0 * * * *', 'SELECT warm_product_cache(100)');
```

## Weekly Project: High-Performance Caching Layer

Build a production-ready caching system:

1. **Multi-Tier Cache**: L1 (local) and L2 (shared) caching
2. **Smart Invalidation**: Automatic cache invalidation on updates
3. **Rate Limiting**: Protect backend from overload
4. **Analytics**: Cache hit rates, popular keys, performance metrics

### Project Requirements
- Implement cache-aside pattern
- Add write-through caching for critical data
- Create rate limiting for API endpoints
- Build cache analytics dashboard
- Implement automatic cache warming

## Advanced Topics

### Cache Coherence in Distributed Systems
- Publish/subscribe for invalidation
- Cache versioning
- Consistent hashing for distribution
- Read replicas and eventual consistency

### Cache Eviction Policies
- LRU (Least Recently Used)
- LFU (Least Frequently Used)
- TTL (Time To Live)
- Size-based eviction

### Performance Optimization
- Connection pooling
- Pipeline commands
- Batch operations
- Compression for large values

## Best Practices

### 1. Choose Right TTL Values
- Short TTL for frequently changing data
- Long TTL for static/reference data
- No TTL for session data (manual invalidation)
- Monitor and adjust based on patterns

### 2. Handle Cache Failures Gracefully
- Fallback to database on cache miss
- Circuit breaker pattern
- Implement retry logic
- Log and monitor cache failures

### 3. Optimize Cache Keys
- Use consistent naming conventions
- Include version in key for schema changes
- Keep keys short but meaningful
- Use namespaces to organize keys

### 4. Monitor Cache Performance
- Track hit/miss ratios
- Monitor memory usage
- Analyze eviction rates
- Identify hot keys

### 5. Implement Proper Invalidation
- Invalidate on writes
- Use pub/sub for distributed invalidation
- Tag-based invalidation for related data
- Time-based expiration as backup

## Self-Assessment

### Quiz Questions
1. What are the differences between cache-aside and write-through caching?
2. When should you use in-memory databases vs traditional caching?
3. How do you handle cache stampede?
4. What are the trade-offs of different eviction policies?
5. How do you maintain cache coherence in distributed systems?

### Practical Exercises
1. Implement cache-aside pattern for product catalog
2. Build a rate limiting system with token bucket
3. Create multi-level cache hierarchy
4. Design cache invalidation strategy
5. Build cache analytics and monitoring

### Reflection Questions
- How do you balance cache size with hit rate?
- When is caching not appropriate?
- How do you prevent cache-related data consistency issues?

## Next Week Preview
Week 19 will cover column-store databases, exploring columnar storage formats and analytical query optimization.

## Additional Resources
- [Redis Documentation](https://redis.io/documentation)
- [Caching Strategies AWS](https://aws.amazon.com/caching/)
- [Memcached Documentation](https://memcached.org/)

## FAQ
**Q: How much data should I cache?**
A: Cache frequently accessed data that fits in memory. Start with 20% of data that handles 80% of requests.

**Q: Should I cache database query results or individual objects?**
A: Both. Cache individual objects for reusability, query results for complex aggregations.

**Q: How do I prevent cache stampede?**
A: Use locking, set random TTL jitter, implement refresh-ahead, or use probabilistic early expiration.

**Q: When should I use Redis vs Memcached?**
A: Redis for rich data structures, persistence, pub/sub. Memcached for simple key-value caching with multi-threading.
