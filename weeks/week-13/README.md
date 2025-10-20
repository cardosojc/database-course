# Week 13: Distributed Databases and CAP Theorem

## Learning Objectives
By the end of this week, you will:
- Understand distributed database architectures
- Master the CAP theorem and its implications
- Learn about consistency models (eventual, strong, causal)
- Understand partitioning and data distribution strategies
- Implement distributed consensus algorithms
- Handle network partitions and failures

## Learning Materials

### 📖 Reading Materials
1. **Distributed Systems Fundamentals**
   - [Distributed Databases Overview](https://www.mongodb.com/basics/distributed-database)
   - [CAP Theorem Explained](https://www.ibm.com/topics/cap-theorem)

2. **Consistency Models**
   - [Consistency in Distributed Systems](https://jepsen.io/consistency)
   - [Eventual Consistency](https://www.allthingsdistributed.com/2008/12/eventually_consistent.html)

3. **Consensus Algorithms**
   - [Raft Consensus](https://raft.github.io/)
   - [Paxos Algorithm](https://lamport.azurewebsites.net/pubs/paxos-simple.pdf)

### 🎥 Video Resources
- [CAP Theorem Visual Guide](https://www.youtube.com/watch?v=k-Yaq8AHlFA)
- [Distributed Systems Explained](https://www.youtube.com/watch?v=UEAMfLPZZhE)

## Core Concepts

### CAP Theorem

#### The Three Properties

**Consistency (C)**
- All nodes see the same data at the same time
- Every read receives the most recent write
- Strong consistency guarantees

**Availability (A)**
- Every request receives a response (success or failure)
- System remains operational
- No downtime

**Partition Tolerance (P)**
- System continues despite network partitions
- Can handle network failures
- Required for distributed systems

#### CAP Trade-offs

**CP Systems**: Consistency + Partition Tolerance
- Examples: MongoDB (in certain modes), HBase, Redis
- Sacrifice: Availability during partitions
- Use case: Banking, financial systems

**AP Systems**: Availability + Partition Tolerance
- Examples: Cassandra, DynamoDB, CouchDB
- Sacrifice: Consistency (eventual consistency)
- Use case: Social media, content delivery

**CA Systems**: Consistency + Availability
- Examples: Traditional RDBMS in single location
- Sacrifice: Cannot handle partitions
- Use case: Single-datacenter deployments

### Consistency Models

#### 1. Strong Consistency
- Linearizability: Operations appear instantaneous
- Sequential consistency: Operations ordered globally
- Highest guarantees, lowest performance

#### 2. Eventual Consistency
- Updates propagate eventually
- Temporary inconsistencies allowed
- High performance, complex application logic

#### 3. Causal Consistency
- Causally related operations ordered
- Middle ground between strong and eventual
- Good balance for many applications

#### 4. Read-Your-Writes Consistency
- Clients see their own updates immediately
- Others may see stale data
- Common in user-facing applications

## Hands-on Exercises

### Exercise 1: Setting Up Distributed PostgreSQL (Citus)
```sql
-- This example uses Citus extension for PostgreSQL
-- Install Citus extension
CREATE EXTENSION citus;

-- Add worker nodes (in production, these would be separate servers)
-- For demo, we'll simulate with local setup
SELECT * FROM master_get_active_worker_nodes();

-- Create distributed table
CREATE TABLE events (
    event_id BIGSERIAL,
    user_id BIGINT,
    event_type VARCHAR(50),
    event_data JSONB,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Distribute table by user_id
SELECT create_distributed_table('events', 'user_id');

-- Insert data - automatically distributed
INSERT INTO events (user_id, event_type, event_data)
SELECT
    (random() * 10000)::BIGINT,
    CASE (random() * 3)::INTEGER
        WHEN 0 THEN 'login'
        WHEN 1 THEN 'purchase'
        ELSE 'view'
    END,
    jsonb_build_object(
        'timestamp', NOW(),
        'ip', '192.168.1.' || (random() * 255)::INTEGER
    )
FROM generate_series(1, 100000);

-- Query distributed table
SELECT event_type, COUNT(*)
FROM events
GROUP BY event_type;

-- Check data distribution across shards
SELECT * FROM citus_shards WHERE table_name::text = 'events';
```

### Exercise 2: Implementing Eventual Consistency
```sql
-- Simulate eventual consistency with async replication

-- Create events table for tracking updates
CREATE TABLE distributed_updates (
    update_id SERIAL PRIMARY KEY,
    node_id INTEGER,
    operation VARCHAR(20),
    table_name VARCHAR(100),
    record_id INTEGER,
    data JSONB,
    applied BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create function to simulate async propagation
CREATE OR REPLACE FUNCTION propagate_update(
    p_node_id INTEGER,
    p_operation VARCHAR,
    p_table_name VARCHAR,
    p_record_id INTEGER,
    p_data JSONB
)
RETURNS VOID AS $$
BEGIN
    -- Log update for propagation
    INSERT INTO distributed_updates (
        node_id,
        operation,
        table_name,
        record_id,
        data
    ) VALUES (
        p_node_id,
        p_operation,
        p_table_name,
        p_record_id,
        p_data
    );

    -- Simulate async propagation delay
    PERFORM pg_sleep(random() * 2);

    -- Mark as applied
    UPDATE distributed_updates
    SET applied = TRUE
    WHERE node_id = p_node_id
      AND record_id = p_record_id
      AND NOT applied;
END;
$$ LANGUAGE plpgsql;

-- Simulate eventual consistency scenario
CREATE TABLE user_profiles (
    user_id SERIAL PRIMARY KEY,
    username VARCHAR(100),
    email VARCHAR(100),
    last_login TIMESTAMP,
    version INTEGER DEFAULT 0
);

-- Insert test data
INSERT INTO user_profiles (username, email) VALUES
    ('alice', 'alice@example.com'),
    ('bob', 'bob@example.com');

-- Simulate concurrent updates from different nodes
DO $$
BEGIN
    -- Node 1 update
    UPDATE user_profiles
    SET last_login = NOW(), version = version + 1
    WHERE user_id = 1;

    PERFORM propagate_update(1, 'UPDATE', 'user_profiles', 1,
        jsonb_build_object('last_login', NOW()));

    -- Node 2 update (might conflict)
    UPDATE user_profiles
    SET email = 'alice.new@example.com', version = version + 1
    WHERE user_id = 1;

    PERFORM propagate_update(2, 'UPDATE', 'user_profiles', 1,
        jsonb_build_object('email', 'alice.new@example.com'));
END $$;

-- Check propagation status
SELECT * FROM distributed_updates ORDER BY created_at;
```

### Exercise 3: Vector Clocks for Causal Consistency
```sql
-- Implement vector clocks for tracking causality

CREATE TABLE vector_clock_events (
    event_id SERIAL PRIMARY KEY,
    node_id INTEGER,
    data TEXT,
    vector_clock JSONB,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Function to increment vector clock
CREATE OR REPLACE FUNCTION increment_vector_clock(
    current_clock JSONB,
    node_id INTEGER
)
RETURNS JSONB AS $$
DECLARE
    new_clock JSONB;
    current_value INTEGER;
BEGIN
    current_value := COALESCE((current_clock->>node_id::TEXT)::INTEGER, 0);
    new_clock := current_clock || jsonb_build_object(node_id::TEXT, current_value + 1);
    RETURN new_clock;
END;
$$ LANGUAGE plpgsql;

-- Function to compare vector clocks
CREATE OR REPLACE FUNCTION compare_vector_clocks(
    clock1 JSONB,
    clock2 JSONB
)
RETURNS TEXT AS $$
DECLARE
    key TEXT;
    val1 INTEGER;
    val2 INTEGER;
    clock1_greater BOOLEAN := FALSE;
    clock2_greater BOOLEAN := FALSE;
BEGIN
    -- Compare all keys
    FOR key IN SELECT jsonb_object_keys(clock1 || clock2) LOOP
        val1 := COALESCE((clock1->>key)::INTEGER, 0);
        val2 := COALESCE((clock2->>key)::INTEGER, 0);

        IF val1 > val2 THEN
            clock1_greater := TRUE;
        ELSIF val2 > val1 THEN
            clock2_greater := TRUE;
        END IF;
    END LOOP;

    IF clock1_greater AND NOT clock2_greater THEN
        RETURN 'clock1_after';
    ELSIF clock2_greater AND NOT clock1_greater THEN
        RETURN 'clock2_after';
    ELSIF NOT clock1_greater AND NOT clock2_greater THEN
        RETURN 'equal';
    ELSE
        RETURN 'concurrent';
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Simulate events with vector clocks
DO $$
DECLARE
    clock1 JSONB := '{}';
    clock2 JSONB := '{}';
BEGIN
    -- Node 1 event
    clock1 := increment_vector_clock(clock1, 1);
    INSERT INTO vector_clock_events (node_id, data, vector_clock)
    VALUES (1, 'Event A', clock1);

    -- Node 2 event
    clock2 := increment_vector_clock(clock2, 2);
    INSERT INTO vector_clock_events (node_id, data, vector_clock)
    VALUES (2, 'Event B', clock2);

    -- Node 1 receives Node 2's clock and creates new event
    clock1 := increment_vector_clock(clock1 || clock2, 1);
    INSERT INTO vector_clock_events (node_id, data, vector_clock)
    VALUES (1, 'Event C', clock1);
END $$;

-- Query causality relationships
SELECT
    e1.event_id as event1,
    e2.event_id as event2,
    compare_vector_clocks(e1.vector_clock, e2.vector_clock) as relationship
FROM vector_clock_events e1
CROSS JOIN vector_clock_events e2
WHERE e1.event_id < e2.event_id;
```

### Exercise 4: Quorum Reads and Writes
```sql
-- Simulate quorum-based consistency

CREATE TABLE replicated_data (
    key VARCHAR(100) PRIMARY KEY,
    value TEXT,
    version INTEGER DEFAULT 1,
    replica_id INTEGER,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Simulate 3 replicas
INSERT INTO replicated_data (key, value, replica_id) VALUES
    ('user:1:name', 'Alice', 1),
    ('user:1:name', 'Alice', 2),
    ('user:1:name', 'Alice', 3);

-- Function for quorum write (W=2 out of 3 replicas)
CREATE OR REPLACE FUNCTION quorum_write(
    p_key VARCHAR,
    p_value TEXT,
    p_quorum INTEGER DEFAULT 2
)
RETURNS BOOLEAN AS $$
DECLARE
    replicas_updated INTEGER;
BEGIN
    UPDATE replicated_data
    SET
        value = p_value,
        version = version + 1,
        updated_at = CURRENT_TIMESTAMP
    WHERE key = p_key;

    GET DIAGNOSTICS replicas_updated = ROW_COUNT;

    RETURN replicas_updated >= p_quorum;
END;
$$ LANGUAGE plpgsql;

-- Function for quorum read (R=2 out of 3 replicas)
CREATE OR REPLACE FUNCTION quorum_read(
    p_key VARCHAR,
    p_quorum INTEGER DEFAULT 2
)
RETURNS TABLE(value TEXT, version INTEGER, agreement INTEGER) AS $$
BEGIN
    RETURN QUERY
    SELECT
        rd.value,
        rd.version,
        COUNT(*)::INTEGER as agreement
    FROM replicated_data rd
    WHERE rd.key = p_key
    GROUP BY rd.value, rd.version
    HAVING COUNT(*) >= p_quorum
    ORDER BY rd.version DESC
    LIMIT 1;
END;
$$ LANGUAGE plpgsql;

-- Test quorum operations
SELECT quorum_write('user:1:name', 'Alice Updated');
SELECT * FROM quorum_read('user:1:name');
```

### Exercise 5: Handling Network Partitions
```sql
-- Simulate partition detection and handling

CREATE TABLE node_heartbeats (
    node_id INTEGER PRIMARY KEY,
    last_heartbeat TIMESTAMP,
    is_active BOOLEAN DEFAULT TRUE,
    partition_group INTEGER
);

-- Initialize nodes
INSERT INTO node_heartbeats (node_id, last_heartbeat) VALUES
    (1, CURRENT_TIMESTAMP),
    (2, CURRENT_TIMESTAMP),
    (3, CURRENT_TIMESTAMP),
    (4, CURRENT_TIMESTAMP),
    (5, CURRENT_TIMESTAMP);

-- Function to detect partitions
CREATE OR REPLACE FUNCTION detect_partitions(
    heartbeat_timeout INTERVAL DEFAULT '30 seconds'
)
RETURNS TABLE(node_id INTEGER, status TEXT) AS $$
BEGIN
    RETURN QUERY
    UPDATE node_heartbeats
    SET is_active = CASE
        WHEN last_heartbeat > CURRENT_TIMESTAMP - heartbeat_timeout THEN TRUE
        ELSE FALSE
    END
    RETURNING node_heartbeats.node_id,
              CASE WHEN is_active THEN 'ACTIVE' ELSE 'PARTITIONED' END;
END;
$$ LANGUAGE plpgsql;

-- Simulate partition (node 3 stops sending heartbeats)
UPDATE node_heartbeats
SET last_heartbeat = CURRENT_TIMESTAMP - INTERVAL '1 hour'
WHERE node_id = 3;

-- Detect partitions
SELECT * FROM detect_partitions();

-- Split-brain prevention: majority quorum
CREATE OR REPLACE FUNCTION has_majority_quorum()
RETURNS BOOLEAN AS $$
DECLARE
    active_count INTEGER;
    total_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO active_count
    FROM node_heartbeats
    WHERE is_active = TRUE;

    SELECT COUNT(*) INTO total_count
    FROM node_heartbeats;

    RETURN active_count > (total_count / 2);
END;
$$ LANGUAGE plpgsql;

-- Check if we have quorum
SELECT has_majority_quorum() as has_quorum;
```

## Weekly Project: Distributed Database Simulator

Build a distributed database simulator:

1. **Cluster Manager**: Manage multiple nodes
2. **Partition Handler**: Handle network partitions
3. **Consistency Checker**: Verify consistency guarantees
4. **Failure Simulator**: Test fault tolerance

## Advanced Topics

### Conflict Resolution Strategies
```sql
-- Last Write Wins (LWW)
CREATE OR REPLACE FUNCTION lww_merge(
    value1 TEXT,
    timestamp1 TIMESTAMP,
    value2 TEXT,
    timestamp2 TIMESTAMP
)
RETURNS TEXT AS $$
BEGIN
    IF timestamp1 > timestamp2 THEN
        RETURN value1;
    ELSE
        RETURN value2;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Custom merge function
CREATE OR REPLACE FUNCTION custom_merge(
    values TEXT[]
)
RETURNS TEXT AS $$
BEGIN
    -- Application-specific merge logic
    -- For example: concatenate all unique values
    RETURN array_to_string(
        ARRAY(SELECT DISTINCT unnest(values)),
        ','
    );
END;
$$ LANGUAGE plpgsql;
```

## Best Practices

### 1. Choose Consistency Model Wisely
- Strong consistency for critical data
- Eventual consistency for availability
- Consider application requirements

### 2. Plan for Partitions
- Network partitions will happen
- Implement partition detection
- Have recovery strategy

### 3. Monitor Closely
- Track replication lag
- Monitor node health
- Alert on partition events

### 4. Test Failure Scenarios
- Simulate network partitions
- Test node failures
- Verify recovery procedures

## Self-Assessment

### Quiz Questions
1. What does the CAP theorem state?
2. What's the difference between CP and AP systems?
3. What is eventual consistency?
4. How do vector clocks work?
5. What is a quorum in distributed systems?

### Practical Exercises
1. Implement a distributed counter with eventual consistency
2. Build a partition detection system
3. Create a conflict resolution strategy
4. Implement vector clock tracking
5. Design a multi-datacenter deployment strategy

### Reflection Questions
- When would you choose AP over CP?
- How do you handle conflicts in eventually consistent systems?
- What are the trade-offs of strong consistency?

## Next Week Preview
Week 14 will cover replication and sharding strategies, exploring how to scale databases horizontally.

## Additional Resources
- [CAP Theorem Paper](https://www.comp.nus.edu.sg/~cs5223/papers/cap.pdf)
- [Jepsen Consistency Models](https://jepsen.io/consistency)
- [Distributed Systems Course](https://www.distributedsystemscourse.com/)

## FAQ
**Q: Can I have all three CAP properties?**
A: No, you must choose two. In distributed systems, you must have P, so you choose between C and A.

**Q: Is eventual consistency good enough for most applications?**
A: Yes, many applications work well with eventual consistency, especially with conflict resolution.

**Q: How long does "eventually" take in eventual consistency?**
A: It depends on the system, but typically seconds to minutes. Configure based on requirements.

**Q: What's the best consensus algorithm?**
A: Raft is easier to understand, Paxos is more established. Choose based on your needs.
