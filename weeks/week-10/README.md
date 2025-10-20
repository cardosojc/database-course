# Week 10: Transaction Management and ACID Properties

## Learning Objectives
By the end of this week, you will:
- Understand transaction fundamentals and ACID properties
- Master transaction control statements (BEGIN, COMMIT, ROLLBACK)
- Learn about isolation levels and their implications
- Understand transaction logs and recovery mechanisms
- Implement savepoints and nested transactions
- Handle transaction conflicts and errors

## Learning Materials

### 📖 Reading Materials
1. **Transaction Fundamentals**
   - [PostgreSQL Transactions](https://www.postgresql.org/docs/current/tutorial-transactions.html)
   - [ACID Properties Explained](https://www.databricks.com/glossary/acid-transactions)

2. **Isolation Levels**
   - [Transaction Isolation](https://www.postgresql.org/docs/current/transaction-iso.html)
   - [Isolation Level Anomalies](https://www.microsoft.com/en-us/research/wp-content/uploads/2016/02/tr-95-51.pdf)

3. **Transaction Logs**
   - [Write-Ahead Logging](https://www.postgresql.org/docs/current/wal-intro.html)
   - [Transaction Log Management](https://www.postgresql.org/docs/current/runtime-config-wal.html)

### 🎥 Video Resources
- [Database Transactions Explained](https://www.youtube.com/watch?v=P80Js_qClUE)
- [ACID Properties Deep Dive](https://www.youtube.com/watch?v=pomxJOFVcQs)

## Core Concepts

### ACID Properties

#### Atomicity
- **All-or-Nothing**: Transaction completes fully or not at all
- **Rollback**: Undo all changes if any part fails
- **Example**: Bank transfer must debit and credit, or neither

#### Consistency
- **Valid State**: Database moves from one valid state to another
- **Constraints**: All integrity constraints maintained
- **Example**: Foreign keys remain valid after transaction

#### Isolation
- **Concurrent Transactions**: Multiple transactions run independently
- **No Interference**: Transactions don't see partial results
- **Example**: Two users updating same account see consistent data

#### Durability
- **Permanent Changes**: Committed data survives system crashes
- **Write-Ahead Log**: Changes logged before commit
- **Example**: Completed payment persists even if system crashes

### Transaction States

1. **Active**: Transaction is executing
2. **Partially Committed**: After final statement, before commit
3. **Committed**: Successfully completed
4. **Failed**: Cannot proceed, must rollback
5. **Aborted**: Rolled back, database restored

### Isolation Levels

#### Read Uncommitted
- **Dirty Reads**: Can read uncommitted changes
- **Use Case**: Rarely used, very loose consistency

#### Read Committed (Default)
- **No Dirty Reads**: Only see committed changes
- **Non-Repeatable Reads**: Data can change between reads
- **Use Case**: Most common for web applications

#### Repeatable Read
- **Consistent Reads**: Same data on repeated reads
- **Phantom Reads**: New rows can appear
- **Use Case**: Financial reporting

#### Serializable
- **Full Isolation**: Transactions appear sequential
- **No Anomalies**: Complete consistency
- **Use Case**: Critical financial transactions

## Hands-on Exercises

### Exercise 1: Basic Transaction Control
```sql
-- Create test table
CREATE TABLE accounts (
    account_id SERIAL PRIMARY KEY,
    account_holder VARCHAR(100),
    balance DECIMAL(10, 2),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Insert test data
INSERT INTO accounts (account_holder, balance) VALUES
    ('Alice Johnson', 1000.00),
    ('Bob Smith', 1500.00),
    ('Carol Williams', 2000.00),
    ('David Brown', 500.00);

-- Basic transaction
BEGIN;
    UPDATE accounts SET balance = balance - 100 WHERE account_holder = 'Alice Johnson';
    UPDATE accounts SET balance = balance + 100 WHERE account_holder = 'Bob Smith';
    SELECT * FROM accounts WHERE account_holder IN ('Alice Johnson', 'Bob Smith');
COMMIT;

-- Transaction with rollback
BEGIN;
    UPDATE accounts SET balance = balance - 500 WHERE account_holder = 'Carol Williams';
    UPDATE accounts SET balance = balance + 500 WHERE account_holder = 'David Brown';
    -- Oops, wrong amount!
ROLLBACK;

-- Verify no changes
SELECT * FROM accounts WHERE account_holder IN ('Carol Williams', 'David Brown');
```

### Exercise 2: Savepoints
```sql
-- Transaction with savepoints
BEGIN;
    -- First operation
    UPDATE accounts SET balance = balance - 50 WHERE account_holder = 'Alice Johnson';
    SAVEPOINT after_alice;

    -- Second operation
    UPDATE accounts SET balance = balance + 50 WHERE account_holder = 'Bob Smith';
    SAVEPOINT after_bob;

    -- Third operation (mistake)
    UPDATE accounts SET balance = balance - 1000 WHERE account_holder = 'Carol Williams';

    -- Check Carol's balance - negative!
    SELECT balance FROM accounts WHERE account_holder = 'Carol Williams';

    -- Rollback just the last operation
    ROLLBACK TO SAVEPOINT after_bob;

    -- Fix the operation
    UPDATE accounts SET balance = balance + 50 WHERE account_holder = 'Carol Williams';
COMMIT;

-- Verify all changes
SELECT * FROM accounts;
```

### Exercise 3: Isolation Levels
```sql
-- Setup for isolation level testing
CREATE TABLE inventory (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(100),
    quantity INTEGER,
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO inventory (product_name, quantity) VALUES
    ('Widget A', 100),
    ('Widget B', 50),
    ('Widget C', 75);

-- SESSION 1: Read Committed (Default)
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;
    SELECT * FROM inventory WHERE product_id = 1;
    -- Wait for Session 2 to update
    -- Then read again
    SELECT * FROM inventory WHERE product_id = 1;
COMMIT;

-- SESSION 2: Update while Session 1 is active
BEGIN;
    UPDATE inventory SET quantity = quantity - 10 WHERE product_id = 1;
    -- Don't commit yet
COMMIT;

-- SESSION 1: Repeatable Read
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
    SELECT * FROM inventory WHERE product_id = 1;
    -- Session 2 updates and commits
    -- Read again - will see same value
    SELECT * FROM inventory WHERE product_id = 1;
COMMIT;

-- SESSION 1: Serializable
BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    SELECT SUM(quantity) FROM inventory;
    -- Session 2 inserts new row
    -- Read again - will not see new row
    SELECT SUM(quantity) FROM inventory;
COMMIT;
```

### Exercise 4: Demonstrating Isolation Anomalies
```sql
-- Dirty Read Example (if supported)
-- SESSION 1
BEGIN TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SELECT * FROM accounts WHERE account_holder = 'Alice Johnson';
COMMIT;

-- SESSION 2
BEGIN;
    UPDATE accounts SET balance = balance + 1000 WHERE account_holder = 'Alice Johnson';
    -- Don't commit - Session 1 might see this!
ROLLBACK;

-- Non-Repeatable Read Example
-- SESSION 1
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;
    SELECT balance FROM accounts WHERE account_holder = 'Alice Johnson';
    -- Wait 5 seconds
    SELECT pg_sleep(5);
    -- Read again - might be different!
    SELECT balance FROM accounts WHERE account_holder = 'Alice Johnson';
COMMIT;

-- SESSION 2 (run during Session 1's sleep)
BEGIN;
    UPDATE accounts SET balance = balance + 100 WHERE account_holder = 'Alice Johnson';
COMMIT;

-- Phantom Read Example
-- SESSION 1
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
    SELECT COUNT(*) FROM accounts WHERE balance > 1000;
    SELECT pg_sleep(5);
    -- Read again
    SELECT COUNT(*) FROM accounts WHERE balance > 1000;
COMMIT;

-- SESSION 2 (run during Session 1's sleep)
BEGIN;
    INSERT INTO accounts (account_holder, balance) VALUES ('Eve Davis', 1500.00);
COMMIT;
```

### Exercise 5: Transaction Log Analysis
```sql
-- Enable detailed logging
ALTER SYSTEM SET log_statement = 'all';
ALTER SYSTEM SET log_transaction_sample_rate = 1.0;
SELECT pg_reload_conf();

-- Check current transaction ID
SELECT txid_current();

-- Check transaction ID status
SELECT txid_current_if_assigned();

-- View transaction information
SELECT
    pid,
    usename,
    application_name,
    state,
    query_start,
    state_change,
    query
FROM pg_stat_activity
WHERE state != 'idle'
ORDER BY query_start;

-- Check for long-running transactions
SELECT
    pid,
    now() - pg_stat_activity.query_start AS duration,
    query,
    state
FROM pg_stat_activity
WHERE state != 'idle'
  AND now() - pg_stat_activity.query_start > interval '5 minutes'
ORDER BY duration DESC;

-- View WAL (Write-Ahead Log) information
SELECT
    pg_current_wal_lsn() as current_wal_location,
    pg_walfile_name(pg_current_wal_lsn()) as current_wal_file;
```

## Weekly Project: Transaction Management System

Build a robust transaction management system:

1. **Transaction Monitor**: Track active transactions
2. **Deadlock Detector**: Identify and resolve deadlocks
3. **Performance Analyzer**: Analyze transaction performance
4. **Recovery Simulator**: Test transaction recovery

### Project Requirements
```sql
-- Create audit table for tracking transactions
CREATE TABLE transaction_audit (
    audit_id SERIAL PRIMARY KEY,
    transaction_id BIGINT,
    operation_type VARCHAR(20),
    table_name VARCHAR(100),
    old_values JSONB,
    new_values JSONB,
    executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    executed_by VARCHAR(100)
);

-- Create trigger function for auditing
CREATE OR REPLACE FUNCTION audit_transaction()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO transaction_audit (
        transaction_id,
        operation_type,
        table_name,
        old_values,
        new_values,
        executed_by
    ) VALUES (
        txid_current(),
        TG_OP,
        TG_TABLE_NAME,
        to_jsonb(OLD),
        to_jsonb(NEW),
        current_user
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply trigger to accounts table
CREATE TRIGGER accounts_audit_trigger
AFTER INSERT OR UPDATE OR DELETE ON accounts
FOR EACH ROW EXECUTE FUNCTION audit_transaction();

-- Function to analyze transaction history
CREATE OR REPLACE FUNCTION analyze_transaction_history(
    start_date TIMESTAMP,
    end_date TIMESTAMP
)
RETURNS TABLE (
    transaction_id BIGINT,
    operation_count BIGINT,
    tables_affected TEXT[],
    duration INTERVAL
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        ta.transaction_id,
        COUNT(*) as operation_count,
        ARRAY_AGG(DISTINCT ta.table_name) as tables_affected,
        MAX(ta.executed_at) - MIN(ta.executed_at) as duration
    FROM transaction_audit ta
    WHERE ta.executed_at BETWEEN start_date AND end_date
    GROUP BY ta.transaction_id
    ORDER BY operation_count DESC;
END;
$$ LANGUAGE plpgsql;
```

## Advanced Transaction Concepts

### Two-Phase Commit (2PC)
```sql
-- Prepare transaction (first phase)
BEGIN;
    UPDATE accounts SET balance = balance - 100 WHERE account_holder = 'Alice Johnson';
    UPDATE accounts SET balance = balance + 100 WHERE account_holder = 'Bob Smith';
PREPARE TRANSACTION 'transfer_001';

-- Check prepared transactions
SELECT * FROM pg_prepared_xacts;

-- Commit prepared transaction (second phase)
COMMIT PREPARED 'transfer_001';

-- Or rollback if needed
-- ROLLBACK PREPARED 'transfer_001';
```

### Advisory Locks
```sql
-- Session-level advisory lock
SELECT pg_advisory_lock(12345);

-- Try to acquire lock (returns false if already locked)
SELECT pg_try_advisory_lock(12345);

-- Release lock
SELECT pg_advisory_unlock(12345);

-- Transaction-level advisory lock
BEGIN;
    SELECT pg_advisory_xact_lock(12345);
    -- Lock automatically released on commit/rollback
COMMIT;

-- Example: Prevent concurrent processing
CREATE OR REPLACE FUNCTION process_batch(batch_id INTEGER)
RETURNS BOOLEAN AS $$
BEGIN
    -- Try to acquire lock for this batch
    IF NOT pg_try_advisory_lock(batch_id) THEN
        RAISE NOTICE 'Batch % is already being processed', batch_id;
        RETURN FALSE;
    END IF;

    -- Process the batch
    -- ... processing logic ...

    -- Release lock
    PERFORM pg_advisory_unlock(batch_id);
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;
```

### Transaction Timeout and Cleanup
```sql
-- Set statement timeout
SET statement_timeout = '30s';

-- Set transaction timeout
SET idle_in_transaction_session_timeout = '60s';

-- Kill idle transactions
SELECT pg_terminate_backend(pid)
FROM pg_stat_activity
WHERE state = 'idle in transaction'
  AND now() - state_change > interval '10 minutes';
```

## Best Practices

### 1. Keep Transactions Short
- Minimize time between BEGIN and COMMIT
- Don't wait for user input during transaction
- Avoid long-running operations

### 2. Use Appropriate Isolation Level
- Default (Read Committed) for most cases
- Repeatable Read for consistent reports
- Serializable only when necessary

### 3. Handle Errors Properly
- Always use exception handling
- Rollback on errors
- Log transaction failures

### 4. Monitor Transaction Health
- Track long-running transactions
- Monitor deadlocks
- Analyze transaction logs

## Self-Assessment

### Quiz Questions
1. What are the four ACID properties?
2. What's the difference between ROLLBACK and ROLLBACK TO SAVEPOINT?
3. What isolation level prevents phantom reads?
4. How does Write-Ahead Logging ensure durability?
5. When should you use SERIALIZABLE isolation level?

### Practical Exercises
1. Implement a money transfer with proper transaction handling
2. Demonstrate different isolation level behaviors
3. Create a transaction monitoring system
4. Handle deadlocks gracefully
5. Implement distributed transaction with 2PC

### Reflection Questions
- How do you balance consistency with performance?
- What are the trade-offs of different isolation levels?
- When should you use savepoints vs nested transactions?

## Next Week Preview
Week 11 will cover concurrency control and locking mechanisms, exploring how databases handle simultaneous access to data.

## Additional Resources
- [PostgreSQL Transaction Documentation](https://www.postgresql.org/docs/current/tutorial-transactions.html)
- [ACID Properties Explained](https://www.databricks.com/glossary/acid-transactions)
- [Transaction Isolation Levels](https://www.postgresql.org/docs/current/transaction-iso.html)

## FAQ
**Q: Can I nest transactions in PostgreSQL?**
A: PostgreSQL doesn't support true nested transactions, but you can use savepoints for similar functionality.

**Q: What happens if my application crashes during a transaction?**
A: The transaction is automatically rolled back, ensuring atomicity.

**Q: How do I prevent long-running transactions?**
A: Use statement_timeout and idle_in_transaction_session_timeout settings.

**Q: What's the overhead of using SERIALIZABLE isolation?**
A: Higher than other levels due to additional conflict detection, but necessary for certain use cases.
