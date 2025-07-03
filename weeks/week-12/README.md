# Week 12: Recovery and Backup Systems

## Learning Objectives
By the end of this week, you will:
- Understand database recovery concepts and mechanisms
- Learn about different backup strategies and types
- Implement disaster recovery planning
- Master point-in-time recovery techniques
- Understand log-based recovery systems
- Design comprehensive backup and recovery procedures

## Learning Materials

### 📖 Reading Materials
1. **Recovery Concepts**
   - [Database Recovery Fundamentals](https://www.postgresql.org/docs/current/continuous-archiving.html)
   - [ARIES Recovery Algorithm](https://cs.stanford.edu/people/chrismre/cs345/rl/aries.pdf)

2. **Backup Strategies**
   - [PostgreSQL Backup and Restore](https://www.postgresql.org/docs/current/backup.html)
   - [Backup Best Practices](https://www.postgresql.org/docs/current/backup-dump.html)

3. **High Availability**
   - [Replication and Failover](https://www.postgresql.org/docs/current/high-availability.html)
   - [Disaster Recovery Planning](https://www.postgresql.org/docs/current/warm-standby.html)

### 🎥 Video Resources
- [Database Recovery Explained](https://www.youtube.com/watch?v=P7FlCXmWgbk)
- [Backup and Recovery Strategies](https://www.youtube.com/watch?v=J1xUFrDRnGg)

## Core Concepts

### Recovery Fundamentals

#### ACID Properties and Recovery
- **Atomicity**: All-or-nothing transaction execution
- **Consistency**: Database integrity maintenance
- **Isolation**: Concurrent transaction independence
- **Durability**: Committed changes survive failures

#### Failure Types
1. **Transaction Failures**: Logical errors, constraint violations
2. **System Failures**: Power outages, OS crashes
3. **Media Failures**: Disk crashes, hardware failures
4. **Network Failures**: Communication breakdowns

#### Recovery Mechanisms
- **Write-Ahead Logging (WAL)**: Log before data changes
- **Checkpointing**: Periodic consistency points
- **Recovery Phases**: Analysis, Redo, Undo

## Hands-on Exercises

### Exercise 1: Understanding WAL and Recovery
```sql
-- Check WAL configuration
SELECT name, setting, context 
FROM pg_settings 
WHERE name IN ('wal_level', 'max_wal_size', 'checkpoint_timeout', 'archive_mode');

-- Current WAL location
SELECT pg_current_wal_lsn();

-- WAL statistics
SELECT 
    pg_walfile_name(pg_current_wal_lsn()) as current_wal_file,
    pg_size_pretty(pg_wal_lsn_diff(pg_current_wal_lsn(), '0/0')) as wal_size;

-- Show WAL activity
SELECT 
    checkpoints_timed,
    checkpoints_req,
    checkpoint_write_time,
    checkpoint_sync_time,
    buffers_checkpoint,
    buffers_clean,
    buffers_backend
FROM pg_stat_bgwriter;
```

### Exercise 2: Backup Operations
```sql
-- Create test database with sample data
CREATE DATABASE backup_test;

-- Connect to backup_test database
\c backup_test

-- Create sample tables
CREATE TABLE customers (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE orders (
    id SERIAL PRIMARY KEY,
    customer_id INTEGER REFERENCES customers(id),
    amount DECIMAL(10,2),
    order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Insert sample data
INSERT INTO customers (name, email) VALUES
('John Doe', 'john@example.com'),
('Jane Smith', 'jane@example.com'),
('Bob Johnson', 'bob@example.com');

INSERT INTO orders (customer_id, amount) VALUES
(1, 100.00),
(2, 250.00),
(1, 75.50),
(3, 300.00);

-- Logical backup using pg_dump
-- Run in terminal: pg_dump backup_test > backup_test.sql

-- Custom format backup
-- Run in terminal: pg_dump -Fc backup_test > backup_test.dump

-- Directory format backup
-- Run in terminal: pg_dump -Fd backup_test -f backup_test_dir

-- Compressed backup
-- Run in terminal: pg_dump backup_test | gzip > backup_test.sql.gz
```

### Exercise 3: Point-in-Time Recovery Setup
```sql
-- Check archive settings
SELECT name, setting, context
FROM pg_settings
WHERE name IN ('archive_mode', 'archive_command', 'archive_timeout');

-- Show current LSN for point-in-time reference
SELECT 
    pg_current_wal_lsn() as current_lsn,
    NOW() as current_time;

-- Create a restore point
SELECT pg_create_restore_point('before_major_changes');

-- Simulate some operations
UPDATE customers SET name = 'John Updated' WHERE id = 1;
INSERT INTO orders (customer_id, amount) VALUES (2, 500.00);

-- Another restore point
SELECT pg_create_restore_point('after_updates');

-- Show WAL segments
SELECT 
    name,
    size,
    modification
FROM pg_ls_waldir()
ORDER BY modification DESC
LIMIT 10;
```

### Exercise 4: Recovery Testing
```sql
-- Test database state before crash simulation
SELECT 
    (SELECT COUNT(*) FROM customers) as customer_count,
    (SELECT COUNT(*) FROM orders) as order_count,
    (SELECT SUM(amount) FROM orders) as total_orders;

-- Create a checkpoint
CHECKPOINT;

-- Show current transaction log position
SELECT pg_current_wal_lsn();

-- Simulate transaction in progress
BEGIN;
INSERT INTO customers (name, email) VALUES ('Test Customer', 'test@example.com');
UPDATE orders SET amount = amount * 1.1 WHERE customer_id = 1;
-- Don't commit - simulate crash during transaction

-- In another session, check uncommitted changes
SELECT 
    application_name,
    state,
    query,
    xact_start,
    query_start
FROM pg_stat_activity
WHERE state = 'active' OR state = 'idle in transaction';
```

## Weekly Project: Complete Backup and Recovery System

Build a comprehensive backup and recovery system:

1. **Backup Strategy**: Implement multiple backup types
2. **Recovery Procedures**: Create recovery scripts and procedures
3. **Monitoring**: Set up backup monitoring and alerting
4. **Documentation**: Document recovery procedures

**Starter Code**: See `backup-recovery-system-starter.sql`

## Advanced Recovery Concepts

### Continuous Archiving
```sql
-- Configure continuous archiving
-- In postgresql.conf:
-- wal_level = replica
-- archive_mode = on
-- archive_command = 'cp %p /backup/archive/%f'
-- max_wal_senders = 3

-- Create base backup
-- Run in terminal: pg_basebackup -D /backup/base -Ft -z -P

-- Monitor archiving
SELECT 
    archived_count,
    last_archived_wal,
    last_archived_time,
    failed_count,
    last_failed_wal,
    last_failed_time
FROM pg_stat_archiver;
```

### Streaming Replication
```sql
-- Check replication status
SELECT 
    application_name,
    client_addr,
    state,
    sent_lsn,
    write_lsn,
    flush_lsn,
    replay_lsn,
    write_lag,
    flush_lag,
    replay_lag
FROM pg_stat_replication;

-- Replication slots
SELECT 
    slot_name,
    slot_type,
    database,
    active,
    restart_lsn,
    confirmed_flush_lsn
FROM pg_replication_slots;
```

### Advanced Recovery Scenarios
```sql
-- Tablespace recovery
CREATE TABLESPACE test_ts LOCATION '/var/lib/postgresql/test_ts';

-- Create table in specific tablespace
CREATE TABLE test_table (
    id SERIAL PRIMARY KEY,
    data TEXT
) TABLESPACE test_ts;

-- Recovery with tablespace mapping
-- pg_basebackup -D /recovery -T /var/lib/postgresql/test_ts=/new/location/test_ts

-- Check tablespace locations
SELECT 
    spcname,
    pg_tablespace_location(oid) as location
FROM pg_tablespace
WHERE spcname NOT IN ('pg_default', 'pg_global');
```

## Backup Strategies

### Full Backups
```bash
# Physical backup
pg_basebackup -D /backup/full -Ft -z -P

# Logical backup
pg_dump -Fc database_name > database_name.dump

# All databases
pg_dumpall > all_databases.sql
```

### Incremental Backups
```bash
# WAL-based incremental
pg_receivewal -D /backup/wal -v

# Delta backups using pg_probackup
pg_probackup backup --instance=main --backup-mode=delta
```

### Differential Backups
```bash
# Using pg_probackup
pg_probackup backup --instance=main --backup-mode=page
```

## Recovery Planning

### Recovery Time Objective (RTO)
- Maximum acceptable downtime
- Influences backup frequency and method
- Affects infrastructure requirements

### Recovery Point Objective (RPO)
- Maximum acceptable data loss
- Determines backup frequency
- Influences archiving strategy

### Disaster Recovery Procedures
1. **Assessment**: Evaluate failure scope
2. **Decision**: Choose recovery strategy
3. **Execution**: Implement recovery procedures
4. **Validation**: Verify data integrity
5. **Documentation**: Record lessons learned

## Self-Assessment

### Quiz Questions
1. What is the difference between logical and physical backups?
2. How does Write-Ahead Logging ensure durability?
3. What is point-in-time recovery?
4. How do you determine appropriate backup frequency?
5. What are the phases of crash recovery?

### Practical Exercises
1. Design a backup strategy for a high-availability system
2. Implement point-in-time recovery procedures
3. Set up continuous archiving and replication
4. Create a disaster recovery plan
5. Test recovery procedures under various failure scenarios

### Reflection Questions
- How do you balance backup frequency with system performance?
- What factors influence recovery strategy selection?
- How do you ensure backup integrity and validity?

## Next Week Preview
Week 13 will begin advanced topics with distributed databases and the CAP theorem, exploring how databases scale across multiple nodes.

## Additional Resources
- [PostgreSQL Backup and Recovery](https://www.postgresql.org/docs/current/backup.html)
- [Database Recovery Techniques](https://www.geeksforgeeks.org/database-recovery-techniques-in-dbms/)
- [Disaster Recovery Planning](https://www.postgresql.org/docs/current/different-replication-solutions.html)

## FAQ
**Q: How often should I perform backups?**
A: Depends on your RPO. Critical systems may need continuous archiving, others may need daily backups.

**Q: What's the difference between hot and cold backups?**
A: Hot backups are taken while the database is running, cold backups require database shutdown.

**Q: How do I test my backup procedures?**
A: Regularly restore backups to test environments and verify data integrity.

**Q: What backup method should I use for large databases?**
A: Consider incremental or differential backups, and parallel backup tools for large databases.