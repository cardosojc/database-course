# Week 15: NoSQL Database Types and Internals

## Learning Objectives
By the end of this week, you will:
- Understand different NoSQL database types and their use cases
- Master document store operations (MongoDB patterns)
- Learn key-value store internals and optimization
- Understand wide-column stores and their architecture
- Implement data modeling for NoSQL databases
- Handle eventual consistency in distributed NoSQL systems
- Choose the right NoSQL database for specific requirements

## Learning Materials

### 📖 Reading Materials
1. **NoSQL Fundamentals**
   - [NoSQL Database Types](https://www.mongodb.com/nosql-explained)
   - [CAP Theorem and NoSQL](https://www.ibm.com/topics/nosql-databases)

2. **Document Stores**
   - [MongoDB Architecture](https://www.mongodb.com/docs/manual/core/data-modeling-introduction/)
   - [Document Database Patterns](https://www.mongodb.com/developer/products/mongodb/schema-design-anti-pattern-summary/)

3. **Key-Value and Wide-Column Stores**
   - [Redis Internals](https://redis.io/docs/manual/patterns/)
   - [Cassandra Architecture](https://cassandra.apache.org/doc/latest/cassandra/architecture/)

### 🎥 Video Resources
- [NoSQL Database Types Explained](https://www.youtube.com/watch?v=xQnIN9bW0og)
- [MongoDB vs Cassandra vs Redis](https://www.youtube.com/watch?v=ruz-vK8IesE)

## Core Concepts

### NoSQL Database Categories

#### 1. Document Stores
- **Examples**: MongoDB, CouchDB, Firestore
- **Data Model**: JSON-like documents
- **Strengths**: Flexible schema, nested data, rich queries
- **Use Cases**: Content management, catalogs, user profiles

#### 2. Key-Value Stores
- **Examples**: Redis, DynamoDB, Riak
- **Data Model**: Simple key-value pairs
- **Strengths**: High performance, simple API, scalability
- **Use Cases**: Caching, session storage, real-time analytics

#### 3. Wide-Column Stores
- **Examples**: Cassandra, HBase, ScyllaDB
- **Data Model**: Column families, flexible columns
- **Strengths**: High write throughput, time-series data
- **Use Cases**: Time-series, event logging, IoT data

#### 4. Graph Databases (covered next week)
- **Examples**: Neo4j, ArangoDB, Amazon Neptune
- **Data Model**: Nodes and relationships
- **Strengths**: Relationship queries, graph traversal

### Document Store Internals

#### BSON Storage Format
- Binary JSON representation
- Efficient encoding/decoding
- Supports additional types (Date, Binary, ObjectId)

#### Indexing Strategies
- Single field indexes
- Compound indexes
- Multikey indexes (arrays)
- Text indexes for full-text search
- Geospatial indexes

#### Query Optimization
- Covered queries (index-only)
- Query planning and explain
- Aggregation pipeline optimization

### Key-Value Store Internals

#### LSM Trees (Log-Structured Merge Trees)
- Write-optimized structure
- Sequential writes, background compaction
- Used in: RocksDB, LevelDB, Cassandra

#### In-Memory Data Structures
- Hash tables for O(1) access
- Skip lists for sorted sets
- Radix trees for prefix matching

## Hands-on Exercises

### Exercise 1: Document Store Operations (MongoDB-style with PostgreSQL JSONB)
```sql
-- PostgreSQL JSONB as document store
CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    document JSONB NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for document queries
CREATE INDEX idx_products_category ON products USING GIN ((document->'category'));
CREATE INDEX idx_products_price ON products ((document->>'price')::NUMERIC);
CREATE INDEX idx_products_tags ON products USING GIN ((document->'tags'));

-- Insert document-style data
INSERT INTO products (document) VALUES
('{
    "name": "Laptop Pro 15",
    "category": "Electronics",
    "price": 1299.99,
    "specs": {
        "cpu": "Intel i7",
        "ram": "16GB",
        "storage": "512GB SSD"
    },
    "tags": ["laptop", "professional", "high-end"],
    "inStock": true,
    "ratings": {
        "average": 4.5,
        "count": 128
    }
}'),
('{
    "name": "Wireless Mouse",
    "category": "Accessories",
    "price": 29.99,
    "specs": {
        "dpi": "1600",
        "connectivity": "Bluetooth"
    },
    "tags": ["mouse", "wireless", "ergonomic"],
    "inStock": true,
    "ratings": {
        "average": 4.2,
        "count": 342
    }
}'),
('{
    "name": "USB-C Hub",
    "category": "Accessories",
    "price": 49.99,
    "specs": {
        "ports": 7,
        "powerDelivery": "100W"
    },
    "tags": ["hub", "usb-c", "multi-port"],
    "inStock": false,
    "ratings": {
        "average": 4.7,
        "count": 89
    }
}');

-- Query documents by nested field
SELECT document->>'name' AS name, document->>'price' AS price
FROM products
WHERE document->>'category' = 'Electronics';

-- Query array contains
SELECT document->>'name' AS name, document->'tags' AS tags
FROM products
WHERE document->'tags' ? 'wireless';

-- Update nested document
UPDATE products
SET
    document = jsonb_set(document, '{specs,ram}', '"32GB"'),
    updated_at = CURRENT_TIMESTAMP
WHERE document->>'name' = 'Laptop Pro 15';

-- Aggregation pipeline style query
SELECT
    document->>'category' AS category,
    COUNT(*) AS product_count,
    ROUND(AVG((document->>'price')::NUMERIC), 2) AS avg_price,
    ROUND(AVG((document->'ratings'->>'average')::NUMERIC), 2) AS avg_rating
FROM products
GROUP BY document->>'category'
ORDER BY avg_price DESC;

-- Full-text search on document
CREATE INDEX idx_products_fulltext ON products USING GIN (to_tsvector('english', document));

SELECT document->>'name' AS name, document->>'category' AS category
FROM products
WHERE to_tsvector('english', document) @@ to_tsquery('english', 'laptop | mouse');
```

### Exercise 2: Key-Value Store Implementation
```sql
-- Simple key-value store table
CREATE TABLE kv_store (
    key VARCHAR(255) PRIMARY KEY,
    value BYTEA,
    value_type VARCHAR(20),
    expires_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    accessed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    access_count INTEGER DEFAULT 0
);

-- Create index for TTL cleanup
CREATE INDEX idx_kv_store_expires ON kv_store(expires_at) WHERE expires_at IS NOT NULL;

-- SET operation
CREATE OR REPLACE FUNCTION kv_set(
    p_key VARCHAR,
    p_value TEXT,
    p_ttl_seconds INTEGER DEFAULT NULL
)
RETURNS VOID AS $$
BEGIN
    INSERT INTO kv_store (key, value, value_type, expires_at)
    VALUES (
        p_key,
        p_value::BYTEA,
        'string',
        CASE WHEN p_ttl_seconds IS NOT NULL
             THEN CURRENT_TIMESTAMP + (p_ttl_seconds || ' seconds')::INTERVAL
             ELSE NULL
        END
    )
    ON CONFLICT (key) DO UPDATE SET
        value = EXCLUDED.value,
        expires_at = EXCLUDED.expires_at,
        created_at = CURRENT_TIMESTAMP,
        accessed_at = CURRENT_TIMESTAMP,
        access_count = 0;
END;
$$ LANGUAGE plpgsql;

-- GET operation
CREATE OR REPLACE FUNCTION kv_get(p_key VARCHAR)
RETURNS TEXT AS $$
DECLARE
    result TEXT;
BEGIN
    -- Check expiration and get value
    SELECT convert_from(value, 'UTF8')
    INTO result
    FROM kv_store
    WHERE key = p_key
      AND (expires_at IS NULL OR expires_at > CURRENT_TIMESTAMP);

    -- Update access stats
    IF FOUND THEN
        UPDATE kv_store
        SET accessed_at = CURRENT_TIMESTAMP,
            access_count = access_count + 1
        WHERE key = p_key;
    END IF;

    RETURN result;
END;
$$ LANGUAGE plpgsql;

-- DELETE operation
CREATE OR REPLACE FUNCTION kv_delete(p_key VARCHAR)
RETURNS BOOLEAN AS $$
DECLARE
    deleted BOOLEAN;
BEGIN
    DELETE FROM kv_store WHERE key = p_key;
    GET DIAGNOSTICS deleted = FOUND;
    RETURN deleted;
END;
$$ LANGUAGE plpgsql;

-- EXISTS operation
CREATE OR REPLACE FUNCTION kv_exists(p_key VARCHAR)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM kv_store
        WHERE key = p_key
          AND (expires_at IS NULL OR expires_at > CURRENT_TIMESTAMP)
    );
END;
$$ LANGUAGE plpgsql;

-- EXPIRE operation (set TTL on existing key)
CREATE OR REPLACE FUNCTION kv_expire(
    p_key VARCHAR,
    p_ttl_seconds INTEGER
)
RETURNS BOOLEAN AS $$
BEGIN
    UPDATE kv_store
    SET expires_at = CURRENT_TIMESTAMP + (p_ttl_seconds || ' seconds')::INTERVAL
    WHERE key = p_key;
    RETURN FOUND;
END;
$$ LANGUAGE plpgsql;

-- Cleanup expired keys
CREATE OR REPLACE FUNCTION kv_cleanup_expired()
RETURNS INTEGER AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    DELETE FROM kv_store
    WHERE expires_at IS NOT NULL
      AND expires_at <= CURRENT_TIMESTAMP;

    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    RETURN deleted_count;
END;
$$ LANGUAGE plpgsql;

-- Test key-value operations
SELECT kv_set('user:1:session', 'abc123def456', 3600); -- 1 hour TTL
SELECT kv_set('config:feature_flag', 'enabled');
SELECT kv_set('cache:homepage', '<html>...</html>', 300); -- 5 minutes

SELECT kv_get('user:1:session');
SELECT kv_exists('config:feature_flag');
SELECT kv_delete('cache:homepage');
SELECT kv_cleanup_expired();

-- View all keys with stats
SELECT
    key,
    value_type,
    pg_size_pretty(length(value)) AS size,
    expires_at,
    access_count,
    accessed_at
FROM kv_store
ORDER BY access_count DESC;
```

### Exercise 3: Wide-Column Store Pattern
```sql
-- Time-series data with wide-column pattern
CREATE TABLE sensor_data (
    sensor_id INTEGER,
    timestamp TIMESTAMP,
    reading_type VARCHAR(50),
    reading_value NUMERIC,
    metadata JSONB,
    PRIMARY KEY (sensor_id, timestamp, reading_type)
) PARTITION BY RANGE (timestamp);

-- Create time-based partitions
CREATE TABLE sensor_data_2024_01 PARTITION OF sensor_data
    FOR VALUES FROM ('2024-01-01') TO ('2024-02-01');

CREATE TABLE sensor_data_2024_02 PARTITION OF sensor_data
    FOR VALUES FROM ('2024-02-01') TO ('2024-03-01');

CREATE TABLE sensor_data_2024_03 PARTITION OF sensor_data
    FOR VALUES FROM ('2024-03-01') TO ('2024-04-01');

-- Create indexes for common queries
CREATE INDEX idx_sensor_data_2024_01_sensor ON sensor_data_2024_01(sensor_id, timestamp);
CREATE INDEX idx_sensor_data_2024_02_sensor ON sensor_data_2024_02(sensor_id, timestamp);
CREATE INDEX idx_sensor_data_2024_03_sensor ON sensor_data_2024_03(sensor_id, timestamp);

-- Insert wide-column style data
INSERT INTO sensor_data (sensor_id, timestamp, reading_type, reading_value, metadata)
SELECT
    (random() * 100)::INTEGER + 1,
    '2024-01-01'::TIMESTAMP + (random() * INTERVAL '90 days'),
    reading_type,
    random() * 100,
    jsonb_build_object(
        'location', 'Building ' || ((random() * 5)::INTEGER + 1),
        'unit', CASE reading_type
            WHEN 'temperature' THEN 'celsius'
            WHEN 'humidity' THEN 'percent'
            WHEN 'pressure' THEN 'pascal'
        END
    )
FROM generate_series(1, 100000),
     LATERAL (VALUES ('temperature'), ('humidity'), ('pressure')) AS types(reading_type);

-- Wide-column style query (pivot readings)
SELECT
    sensor_id,
    timestamp,
    MAX(CASE WHEN reading_type = 'temperature' THEN reading_value END) AS temperature,
    MAX(CASE WHEN reading_type = 'humidity' THEN reading_value END) AS humidity,
    MAX(CASE WHEN reading_type = 'pressure' THEN reading_value END) AS pressure
FROM sensor_data
WHERE sensor_id = 42
  AND timestamp >= '2024-01-01'
  AND timestamp < '2024-02-01'
GROUP BY sensor_id, timestamp
ORDER BY timestamp
LIMIT 100;

-- Time-series aggregation
SELECT
    sensor_id,
    DATE_TRUNC('hour', timestamp) AS hour,
    reading_type,
    COUNT(*) AS reading_count,
    ROUND(AVG(reading_value), 2) AS avg_value,
    ROUND(MIN(reading_value), 2) AS min_value,
    ROUND(MAX(reading_value), 2) AS max_value
FROM sensor_data
WHERE timestamp >= '2024-01-01'
  AND timestamp < '2024-01-02'
GROUP BY sensor_id, hour, reading_type
ORDER BY sensor_id, hour, reading_type;
```

### Exercise 4: Document Validation and Schema
```sql
-- Create function for document validation
CREATE OR REPLACE FUNCTION validate_product_document(doc JSONB)
RETURNS BOOLEAN AS $$
BEGIN
    -- Required fields
    IF NOT (doc ? 'name' AND doc ? 'category' AND doc ? 'price') THEN
        RAISE EXCEPTION 'Missing required fields';
    END IF;

    -- Type validation
    IF jsonb_typeof(doc->'price') != 'number' THEN
        RAISE EXCEPTION 'Price must be a number';
    END IF;

    -- Value constraints
    IF (doc->>'price')::NUMERIC <= 0 THEN
        RAISE EXCEPTION 'Price must be positive';
    END IF;

    -- Nested object validation
    IF doc ? 'ratings' THEN
        IF NOT (doc->'ratings' ? 'average' AND doc->'ratings' ? 'count') THEN
            RAISE EXCEPTION 'Ratings object must have average and count';
        END IF;
    END IF;

    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

-- Add constraint to table
ALTER TABLE products ADD CONSTRAINT valid_document
    CHECK (validate_product_document(document));

-- Test validation
-- This will succeed
INSERT INTO products (document) VALUES
('{
    "name": "Test Product",
    "category": "Test",
    "price": 99.99
}');

-- This will fail (negative price)
-- INSERT INTO products (document) VALUES
-- ('{"name": "Bad Product", "category": "Test", "price": -10}');

-- Create schema evolution function
CREATE OR REPLACE FUNCTION migrate_document_schema(
    old_version INTEGER,
    new_version INTEGER
)
RETURNS INTEGER AS $$
DECLARE
    updated_count INTEGER := 0;
BEGIN
    -- Example: Add default ratings if missing
    IF old_version = 1 AND new_version = 2 THEN
        UPDATE products
        SET document = document || '{"ratings": {"average": 0, "count": 0}}'::JSONB
        WHERE NOT (document ? 'ratings');

        GET DIAGNOSTICS updated_count = ROW_COUNT;
    END IF;

    RETURN updated_count;
END;
$$ LANGUAGE plpgsql;
```

### Exercise 5: NoSQL Performance Patterns
```sql
-- Embedded vs Referenced documents
-- Embedded: All data in one document (good for small, related data)
CREATE TABLE user_profiles (
    user_id SERIAL PRIMARY KEY,
    profile JSONB
);

INSERT INTO user_profiles (profile) VALUES
('{
    "username": "john_doe",
    "email": "john@example.com",
    "preferences": {
        "theme": "dark",
        "language": "en",
        "notifications": {
            "email": true,
            "push": false
        }
    },
    "recent_activities": [
        {"type": "login", "timestamp": "2024-01-15T10:30:00Z"},
        {"type": "purchase", "timestamp": "2024-01-14T15:20:00Z"}
    ]
}');

-- Query embedded data (fast, single read)
SELECT
    profile->>'username' AS username,
    profile->'preferences'->>'theme' AS theme,
    jsonb_array_length(profile->'recent_activities') AS activity_count
FROM user_profiles
WHERE user_id = 1;

-- Referenced: Separate tables (good for large, frequently updated data)
CREATE TABLE user_activities (
    activity_id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES user_profiles(user_id),
    activity_data JSONB,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_user_activities_user ON user_activities(user_id, created_at);

-- Denormalization for read performance
CREATE MATERIALIZED VIEW popular_products AS
SELECT
    document->>'category' AS category,
    document->>'name' AS name,
    (document->>'price')::NUMERIC AS price,
    (document->'ratings'->>'average')::NUMERIC AS rating,
    (document->'ratings'->>'count')::INTEGER AS rating_count
FROM products
WHERE (document->'ratings'->>'average')::NUMERIC >= 4.0
  AND (document->'ratings'->>'count')::INTEGER >= 100
ORDER BY (document->'ratings'->>'average')::NUMERIC DESC,
         (document->'ratings'->>'count')::INTEGER DESC;

-- Bulk operations for better performance
DO $$
DECLARE
    batch_size INTEGER := 1000;
    i INTEGER;
BEGIN
    FOR i IN 1..10 LOOP
        INSERT INTO user_activities (user_id, activity_data)
        SELECT
            (random() * 100)::INTEGER + 1,
            jsonb_build_object(
                'type', CASE (random() * 3)::INTEGER
                    WHEN 0 THEN 'view'
                    WHEN 1 THEN 'click'
                    ELSE 'purchase'
                END,
                'timestamp', NOW(),
                'details', jsonb_build_object('page', 'product_' || (random() * 1000)::INTEGER)
            )
        FROM generate_series(1, batch_size);

        RAISE NOTICE 'Inserted batch %', i;
    END LOOP;
END $$;
```

## Weekly Project: Multi-Model Database System

Build a flexible multi-model database system:

1. **Document Store**: Product catalog with flexible schema
2. **Key-Value Cache**: Session management and caching layer
3. **Time-Series Store**: Activity tracking and analytics
4. **Performance Monitoring**: Query optimization and indexing

### Project Requirements
```sql
-- Create comprehensive schema
CREATE SCHEMA noSQL_demo;

-- Document store for products
CREATE TABLE nosql_demo.catalog (
    id SERIAL PRIMARY KEY,
    doc JSONB NOT NULL,
    version INTEGER DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Key-value store for cache
CREATE TABLE nosql_demo.cache (
    cache_key VARCHAR(255) PRIMARY KEY,
    cache_value BYTEA,
    expires_at TIMESTAMP,
    hits INTEGER DEFAULT 0
);

-- Time-series for events
CREATE TABLE nosql_demo.events (
    event_id BIGSERIAL,
    entity_id INTEGER,
    event_time TIMESTAMP,
    event_type VARCHAR(50),
    event_data JSONB,
    PRIMARY KEY (entity_id, event_time, event_id)
) PARTITION BY RANGE (event_time);

-- Analytics view
CREATE MATERIALIZED VIEW nosql_demo.analytics_summary AS
SELECT
    DATE_TRUNC('hour', event_time) AS hour,
    event_type,
    COUNT(*) AS event_count,
    COUNT(DISTINCT entity_id) AS unique_entities,
    jsonb_object_agg(
        jsonb_object_keys(event_data),
        COUNT(*)
    ) FILTER (WHERE jsonb_typeof(event_data) = 'object') AS data_distribution
FROM nosql_demo.events
GROUP BY hour, event_type;
```

## Advanced Topics

### Consistency Patterns
- Read-your-writes consistency
- Monotonic reads
- Bounded staleness
- Strong eventual consistency with CRDTs

### Data Modeling Best Practices
- Embed vs reference decision matrix
- One-to-few: Embed
- One-to-many: Reference
- One-to-squillions: Parent-reference
- Many-to-many: Separate collection

### Index Strategies
- Compound index order matters
- Covered queries for performance
- Sparse indexes for optional fields
- TTL indexes for auto-expiration

## Best Practices

### 1. Choose the Right NoSQL Type
- Document: Complex, nested, flexible schema
- Key-Value: Simple, high-performance access
- Wide-Column: Time-series, high write throughput
- Consider access patterns, not just data structure

### 2. Design for Query Patterns
- Model data for how you read it
- Denormalize for read performance
- Pre-aggregate when possible
- Index based on query patterns

### 3. Handle Schema Evolution
- Design flexible schemas upfront
- Version documents when needed
- Migrate data gradually
- Support multiple schema versions

### 4. Monitor and Optimize
- Track query performance
- Monitor index usage
- Analyze slow queries
- Optimize based on actual workload

## Self-Assessment

### Quiz Questions
1. What are the four main NoSQL database categories?
2. When should you embed vs reference documents?
3. How do LSM trees optimize write performance?
4. What is the trade-off between normalization and denormalization in NoSQL?
5. How do you handle schema changes in document stores?

### Practical Exercises
1. Design a product catalog using document store patterns
2. Implement a caching layer with key-value store
3. Model time-series sensor data in wide-column format
4. Create a schema migration strategy for evolving documents
5. Optimize queries using appropriate indexes

### Reflection Questions
- When would you choose NoSQL over SQL?
- How do you decide between embedding and referencing?
- What are the consistency trade-offs in NoSQL systems?

## Next Week Preview
Week 16 will cover graph databases and Neo4j, exploring relationship-based data modeling and graph traversal algorithms.

## Additional Resources
- [MongoDB Schema Design Patterns](https://www.mongodb.com/blog/post/building-with-patterns-a-summary)
- [Redis Data Structures](https://redis.io/docs/data-types/)
- [Cassandra Data Modeling](https://cassandra.apache.org/doc/latest/cassandra/data_modeling/)

## FAQ
**Q: When should I use NoSQL instead of SQL?**
A: When you need flexible schemas, horizontal scalability, high write throughput, or working with unstructured data.

**Q: Can I use ACID transactions in NoSQL databases?**
A: Some NoSQL databases support ACID transactions (MongoDB, FaunaDB), but many sacrifice ACID for performance and scalability.

**Q: How do I migrate from SQL to NoSQL?**
A: Start by understanding your access patterns, denormalize appropriately, and consider a hybrid approach for transitional phases.

**Q: What's the biggest mistake in NoSQL design?**
A: Treating it like a relational database. Design for your specific access patterns, not normalized table structures.
