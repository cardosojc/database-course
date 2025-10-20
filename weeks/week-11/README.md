# Week 11: Concurrency Control and Locking

## Learning Objectives
By the end of this week, you will:
- Understand concurrency control mechanisms
- Master different types of locks and locking protocols
- Learn about deadlock detection and prevention
- Understand Multi-Version Concurrency Control (MVCC)
- Implement optimistic and pessimistic locking strategies
- Handle concurrent access patterns effectively

## Learning Materials

### 📖 Reading Materials
1. **Concurrency Control Fundamentals**
   - [PostgreSQL Concurrency](https://www.postgresql.org/docs/current/mvcc.html)
   - [Locking Mechanisms](https://www.postgresql.org/docs/current/explicit-locking.html)

2. **MVCC (Multi-Version Concurrency Control)**
   - [MVCC in PostgreSQL](https://www.postgresql.org/docs/current/mvcc-intro.html)
   - [Transaction Visibility](https://momjian.us/main/writings/pgsql/mvcc.pdf)

3. **Deadlocks**
   - [Deadlock Detection](https://www.postgresql.org/docs/current/runtime-config-locks.html)
   - [Preventing Deadlocks](https://wiki.postgresql.org/wiki/Lock_Monitoring)

### 🎥 Video Resources
- [Database Locking Explained](https://www.youtube.com/watch?v=nuBi2XbHH18)
- [MVCC Deep Dive](https://www.youtube.com/watch?v=vLw5s8V8bGw)

## Core Concepts

### Lock Types

#### 1. Table-Level Locks
- **ACCESS SHARE**: SELECT queries
- **ROW SHARE**: SELECT FOR UPDATE
- **ROW EXCLUSIVE**: INSERT, UPDATE, DELETE
- **SHARE**: CREATE INDEX
- **EXCLUSIVE**: DDL operations
- **ACCESS EXCLUSIVE**: ALTER TABLE, DROP TABLE

#### 2. Row-Level Locks
- **FOR UPDATE**: Exclusive row lock
- **FOR NO KEY UPDATE**: Allows foreign key checks
- **FOR SHARE**: Shared row lock
- **FOR KEY SHARE**: Weakest lock, allows most operations

#### 3. Advisory Locks
- Application-level locks
- Not tied to transactions
- Useful for custom synchronization

### Concurrency Control Methods

#### Pessimistic Locking
- Lock data before reading/writing
- Prevents conflicts upfront
- Higher overhead, safer

#### Optimistic Locking
- Read without locking
- Check for conflicts before commit
- Lower overhead, may need retries

#### MVCC (Multi-Version Concurrency Control)
- Multiple versions of data
- Readers don't block writers
- Writers don't block readers
- PostgreSQL's primary mechanism

## Hands-on Exercises

### Exercise 1: Understanding Lock Types
```sql
-- Create test table
CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    price DECIMAL(10, 2),
    stock INTEGER,
    version INTEGER DEFAULT 0
);

INSERT INTO products (name, price, stock) VALUES
    ('Laptop', 999.99, 10),
    ('Mouse', 29.99, 50),
    ('Keyboard', 79.99, 30),
    ('Monitor', 299.99, 15);

-- SESSION 1: FOR UPDATE (Exclusive lock)
BEGIN;
    SELECT * FROM products WHERE product_id = 1 FOR UPDATE;
    -- This row is now locked for updates
    -- Wait before commit
    SELECT pg_sleep(10);
COMMIT;

-- SESSION 2: Try to update same row (will wait)
BEGIN;
    UPDATE products SET stock = stock - 1 WHERE product_id = 1;
    -- This will wait until Session 1 commits
COMMIT;

-- SESSION 1: FOR SHARE (Shared lock)
BEGIN;
    SELECT * FROM products WHERE product_id = 2 FOR SHARE;
    SELECT pg_sleep(10);
COMMIT;

-- SESSION 2: Can also read with FOR SHARE
BEGIN;
    SELECT * FROM products WHERE product_id = 2 FOR SHARE;
    -- This succeeds immediately
COMMIT;

-- SESSION 3: Cannot update (will wait)
BEGIN;
    UPDATE products SET stock = stock - 1 WHERE product_id = 2;
    -- This waits for Sessions 1 and 2
COMMIT;
```

### Exercise 2: Deadlock Detection
```sql
-- Create accounts table for deadlock demo
CREATE TABLE bank_accounts (
    account_id SERIAL PRIMARY KEY,
    account_name VARCHAR(100),
    balance DECIMAL(10, 2)
);

INSERT INTO bank_accounts (account_name, balance) VALUES
    ('Account A', 1000.00),
    ('Account B', 1500.00);

-- SESSION 1: Lock Account A, then try Account B
BEGIN;
    UPDATE bank_accounts SET balance = balance - 100 WHERE account_id = 1;
    SELECT pg_sleep(2);
    -- Now try to lock Account B (will cause deadlock)
    UPDATE bank_accounts SET balance = balance + 100 WHERE account_id = 2;
COMMIT;

-- SESSION 2: Lock Account B, then try Account A (run simultaneously)
BEGIN;
    UPDATE bank_accounts SET balance = balance - 100 WHERE account_id = 2;
    SELECT pg_sleep(2);
    -- Now try to lock Account A (deadlock!)
    UPDATE bank_accounts SET balance = balance + 100 WHERE account_id = 1;
COMMIT;

-- One session will be aborted with deadlock error
-- Check deadlock info
SELECT * FROM pg_stat_activity WHERE wait_event_type = 'Lock';
```

### Exercise 3: MVCC Behavior
```sql
-- Demonstrate MVCC read consistency
CREATE TABLE mvcc_test (
    id SERIAL PRIMARY KEY,
    value INTEGER,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO mvcc_test (value) VALUES (100);

-- SESSION 1: Long-running read transaction
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
    -- Read initial value
    SELECT * FROM mvcc_test WHERE id = 1;

    -- Wait for Session 2 to make changes
    SELECT pg_sleep(5);

    -- Read again - will see same value (MVCC)
    SELECT * FROM mvcc_test WHERE id = 1;
COMMIT;

-- SESSION 2: Update during Session 1 (run after 2 seconds)
BEGIN;
    UPDATE mvcc_test SET value = 200 WHERE id = 1;
COMMIT;

-- Check transaction IDs and visibility
SELECT
    xmin,  -- Transaction ID that inserted/updated this row
    xmax,  -- Transaction ID that deleted this row (0 if not deleted)
    *
FROM mvcc_test;

-- Check dead tuples (old versions)
SELECT
    schemaname,
    relname,
    n_live_tup,
    n_dead_tup,
    last_vacuum,
    last_autovacuum
FROM pg_stat_user_tables
WHERE relname = 'mvcc_test';
```

### Exercise 4: Optimistic Locking Pattern
```sql
-- Optimistic locking using version column
CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    customer_id INTEGER,
    total_amount DECIMAL(10, 2),
    status VARCHAR(20),
    version INTEGER DEFAULT 0
);

INSERT INTO orders (customer_id, total_amount, status) VALUES
    (101, 250.00, 'pending'),
    (102, 500.00, 'pending');

-- Application logic for optimistic locking
DO $$
DECLARE
    current_version INTEGER;
    rows_updated INTEGER;
BEGIN
    -- Read current version
    SELECT version INTO current_version
    FROM orders
    WHERE order_id = 1;

    -- Simulate some processing time
    PERFORM pg_sleep(1);

    -- Update with version check
    UPDATE orders
    SET
        status = 'processing',
        total_amount = 275.00,
        version = version + 1
    WHERE order_id = 1
      AND version = current_version;

    GET DIAGNOSTICS rows_updated = ROW_COUNT;

    IF rows_updated = 0 THEN
        RAISE EXCEPTION 'Concurrent modification detected! Please retry.';
    ELSE
        RAISE NOTICE 'Update successful';
    END IF;
END $$;

-- Function for optimistic update
CREATE OR REPLACE FUNCTION optimistic_update_order(
    p_order_id INTEGER,
    p_status VARCHAR,
    p_amount DECIMAL,
    p_version INTEGER
)
RETURNS BOOLEAN AS $$
DECLARE
    rows_updated INTEGER;
BEGIN
    UPDATE orders
    SET
        status = p_status,
        total_amount = p_amount,
        version = version + 1
    WHERE order_id = p_order_id
      AND version = p_version;

    GET DIAGNOSTICS rows_updated = ROW_COUNT;

    RETURN rows_updated > 0;
END;
$$ LANGUAGE plpgsql;

-- Usage
SELECT optimistic_update_order(1, 'completed', 275.00, 1);
```

### Exercise 5: Lock Monitoring
```sql
-- View current locks
SELECT
    locktype,
    database,
    relation::regclass,
    page,
    tuple,
    transactionid,
    mode,
    granted,
    pid
FROM pg_locks
WHERE NOT granted
ORDER BY pid;

-- View blocking queries
SELECT
    blocked_locks.pid AS blocked_pid,
    blocked_activity.usename AS blocked_user,
    blocking_locks.pid AS blocking_pid,
    blocking_activity.usename AS blocking_user,
    blocked_activity.query AS blocked_statement,
    blocking_activity.query AS blocking_statement
FROM pg_catalog.pg_locks blocked_locks
JOIN pg_catalog.pg_stat_activity blocked_activity ON blocked_activity.pid = blocked_locks.pid
JOIN pg_catalog.pg_locks blocking_locks
    ON blocking_locks.locktype = blocked_locks.locktype
    AND blocking_locks.database IS NOT DISTINCT FROM blocked_locks.database
    AND blocking_locks.relation IS NOT DISTINCT FROM blocked_locks.relation
    AND blocking_locks.page IS NOT DISTINCT FROM blocked_locks.page
    AND blocking_locks.tuple IS NOT DISTINCT FROM blocked_locks.tuple
    AND blocking_locks.transactionid IS NOT DISTINCT FROM blocked_locks.transactionid
    AND blocking_locks.pid != blocked_locks.pid
JOIN pg_catalog.pg_stat_activity blocking_activity ON blocking_activity.pid = blocking_locks.pid
WHERE NOT blocked_locks.granted;

-- Create monitoring view
CREATE VIEW lock_monitor AS
SELECT
    pg_stat_activity.pid,
    pg_stat_activity.usename,
    pg_stat_activity.query,
    pg_stat_activity.state,
    pg_locks.locktype,
    pg_locks.mode,
    pg_locks.granted
FROM pg_stat_activity
JOIN pg_locks ON pg_stat_activity.pid = pg_locks.pid
WHERE pg_stat_activity.pid != pg_backend_pid()
ORDER BY pg_stat_activity.pid;

-- Query lock monitor
SELECT * FROM lock_monitor;
```

## Weekly Project: Concurrency Control System

Build a comprehensive concurrency control system:

1. **Lock Manager**: Monitor and manage locks
2. **Deadlock Detector**: Detect and resolve deadlocks
3. **Performance Analyzer**: Analyze lock contention
4. **Automatic Retry**: Implement retry logic for conflicts

### Project Requirements
```sql
-- Create table for lock statistics
CREATE TABLE lock_stats (
    stat_id SERIAL PRIMARY KEY,
    table_name VARCHAR(100),
    lock_type VARCHAR(50),
    lock_mode VARCHAR(50),
    wait_time INTERVAL,
    granted BOOLEAN,
    recorded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Function to log lock events
CREATE OR REPLACE FUNCTION log_lock_event()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO lock_stats (table_name, lock_type, lock_mode, granted)
    SELECT
        TG_TABLE_NAME,
        locktype,
        mode,
        granted
    FROM pg_locks
    WHERE pid = pg_backend_pid()
      AND relation = TG_RELID;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Deadlock prevention: ordered locking
CREATE OR REPLACE FUNCTION transfer_with_ordered_locks(
    from_account INTEGER,
    to_account INTEGER,
    amount DECIMAL
)
RETURNS BOOLEAN AS $$
DECLARE
    first_account INTEGER;
    second_account INTEGER;
BEGIN
    -- Always lock accounts in order of ID to prevent deadlocks
    IF from_account < to_account THEN
        first_account := from_account;
        second_account := to_account;
    ELSE
        first_account := to_account;
        second_account := from_account;
    END IF;

    -- Lock first account
    PERFORM * FROM bank_accounts
    WHERE account_id = first_account
    FOR UPDATE;

    -- Lock second account
    PERFORM * FROM bank_accounts
    WHERE account_id = second_account
    FOR UPDATE;

    -- Perform transfer
    UPDATE bank_accounts
    SET balance = balance - amount
    WHERE account_id = from_account;

    UPDATE bank_accounts
    SET balance = balance + amount
    WHERE account_id = to_account;

    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

-- Retry logic for serialization failures
CREATE OR REPLACE FUNCTION execute_with_retry(
    operation_sql TEXT,
    max_retries INTEGER DEFAULT 3
)
RETURNS BOOLEAN AS $$
DECLARE
    retry_count INTEGER := 0;
    success BOOLEAN := FALSE;
BEGIN
    WHILE retry_count < max_retries AND NOT success LOOP
        BEGIN
            EXECUTE operation_sql;
            success := TRUE;
        EXCEPTION
            WHEN serialization_failure OR deadlock_detected THEN
                retry_count := retry_count + 1;
                IF retry_count >= max_retries THEN
                    RAISE;
                END IF;
                -- Exponential backoff
                PERFORM pg_sleep(0.1 * (2 ^ retry_count));
        END;
    END LOOP;

    RETURN success;
END;
$$ LANGUAGE plpgsql;
```

## Advanced Concurrency Patterns

### Skip Locked Pattern
```sql
-- Queue processing with skip locked
CREATE TABLE job_queue (
    job_id SERIAL PRIMARY KEY,
    job_type VARCHAR(50),
    payload JSONB,
    status VARCHAR(20) DEFAULT 'pending',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    processed_at TIMESTAMP
);

-- Worker function
CREATE OR REPLACE FUNCTION process_next_job()
RETURNS INTEGER AS $$
DECLARE
    job_record RECORD;
BEGIN
    -- Get next job, skip locked ones
    SELECT * INTO job_record
    FROM job_queue
    WHERE status = 'pending'
    ORDER BY created_at
    FOR UPDATE SKIP LOCKED
    LIMIT 1;

    IF job_record IS NULL THEN
        RETURN NULL;
    END IF;

    -- Process job
    UPDATE job_queue
    SET status = 'processing'
    WHERE job_id = job_record.job_id;

    -- Simulate processing
    PERFORM pg_sleep(1);

    -- Mark complete
    UPDATE job_queue
    SET
        status = 'completed',
        processed_at = CURRENT_TIMESTAMP
    WHERE job_id = job_record.job_id;

    RETURN job_record.job_id;
END;
$$ LANGUAGE plpgsql;
```

### Lock Timeout
```sql
-- Set lock timeout
SET lock_timeout = '5s';

-- Try to acquire lock with timeout
BEGIN;
    SELECT * FROM products WHERE product_id = 1 FOR UPDATE;
    -- Will fail after 5 seconds if lock not acquired
COMMIT;

-- Reset timeout
RESET lock_timeout;
```

## Best Practices

### 1. Minimize Lock Duration
- Keep transactions short
- Acquire locks late, release early
- Avoid long operations in transactions

### 2. Use Appropriate Lock Levels
- Use FOR SHARE when only reading
- Use FOR UPDATE only when necessary
- Consider FOR NO KEY UPDATE when possible

### 3. Prevent Deadlocks
- Always lock resources in same order
- Use lock timeouts
- Implement retry logic

### 4. Monitor Lock Contention
- Track blocking queries
- Analyze lock statistics
- Identify hotspots

## Self-Assessment

### Quiz Questions
1. What's the difference between pessimistic and optimistic locking?
2. How does MVCC work in PostgreSQL?
3. What causes deadlocks and how can they be prevented?
4. When should you use FOR UPDATE vs FOR SHARE?
5. What is the SKIP LOCKED clause used for?

### Practical Exercises
1. Implement optimistic locking for a multi-user application
2. Create a deadlock scenario and resolve it
3. Build a lock monitoring dashboard
4. Implement a job queue with concurrent workers
5. Optimize a high-contention workload

### Reflection Questions
- How do you balance concurrency with consistency?
- What are the trade-offs of different locking strategies?
- When is lock contention acceptable vs problematic?

## Next Week Preview
Week 12 already covers Recovery and Backup Systems. Week 13 will explore distributed databases and the CAP theorem.

## Additional Resources
- [PostgreSQL MVCC Documentation](https://www.postgresql.org/docs/current/mvcc.html)
- [Locking Best Practices](https://wiki.postgresql.org/wiki/Lock_Monitoring)
- [Understanding Deadlocks](https://www.postgresql.org/docs/current/runtime-config-locks.html)

## FAQ
**Q: How do I know if I have lock contention?**
A: Monitor pg_locks and pg_stat_activity for blocking queries and long wait times.

**Q: Should I always use optimistic locking?**
A: It depends. Optimistic locking works well for low-contention scenarios. Use pessimistic locking for high-contention cases.

**Q: How can I prevent deadlocks?**
A: Always acquire locks in the same order, use lock timeouts, and keep transactions short.

**Q: What's the performance impact of MVCC?**
A: MVCC trades disk space and VACUUM overhead for better concurrency. It's generally worth it.
