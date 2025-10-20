# Week 23: Cloud Databases and Serverless

## Learning Objectives
By the end of this week, you will:
- Understand cloud-native database architectures
- Master managed database services (RDS, Aurora, Cloud SQL)
- Learn serverless database patterns and use cases
- Implement auto-scaling and high availability in cloud
- Handle database backups and disaster recovery
- Design multi-region database deployments
- Optimize cloud database costs
- Migrate from on-premise to cloud databases

## Learning Materials

### 📖 Reading Materials
1. **Cloud Database Fundamentals**
   - [AWS RDS Overview](https://aws.amazon.com/rds/)
   - [Cloud-Native Databases](https://cloud.google.com/learn/what-is-a-cloud-database)

2. **Serverless Databases**
   - [Aurora Serverless](https://aws.amazon.com/rds/aurora/serverless/)
   - [Serverless Database Patterns](https://www.serverless.com/database)

3. **Multi-Region Architecture**
   - [Global Database Patterns](https://aws.amazon.com/blogs/database/implementing-a-disaster-recovery-strategy-with-amazon-rds/)
   - [Cross-Region Replication](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/USER_ReadRepl.html)

### 🎥 Video Resources
- [Cloud Databases Explained](https://www.youtube.com/watch?v=TJxC3ShzU8Q)
- [Serverless Databases Deep Dive](https://www.youtube.com/watch?v=ezsEp7YAzXA)

## Core Concepts

### Cloud Database Types

#### Managed Databases (DBaaS)
- **Examples**: AWS RDS, Google Cloud SQL, Azure Database
- **Benefits**: Automated backups, patching, scaling
- **Trade-offs**: Less control, vendor lock-in
- **Use Case**: Standard relational workloads

#### Serverless Databases
- **Examples**: Aurora Serverless, DynamoDB, Cosmos DB
- **Benefits**: Auto-scaling, pay-per-use
- **Trade-offs**: Cold starts, connection limits
- **Use Case**: Variable workloads, infrequent access

#### Cloud-Native Databases
- **Examples**: Spanner, CockroachDB, FaunaDB
- **Benefits**: Global distribution, strong consistency
- **Trade-offs**: Higher cost, complexity
- **Use Case**: Multi-region applications

### Cloud Advantages

#### Scalability
- Vertical scaling (instance size)
- Horizontal scaling (read replicas)
- Storage auto-scaling
- Compute auto-scaling

#### High Availability
- Multi-AZ deployments
- Automatic failover
- Read replicas for DR
- Cross-region replication

#### Managed Services
- Automated backups
- Point-in-time recovery
- Automated patching
- Monitoring and alerting

### Cost Optimization

#### Right-Sizing
- Monitor resource utilization
- Choose appropriate instance types
- Use Reserved Instances
- Consider Spot/Preemptible instances

#### Storage Optimization
- Choose appropriate storage type
- Enable compression
- Archive old data
- Use tiered storage

## Hands-on Exercises

### Exercise 1: Cloud Database Configuration (Simulation)
```sql
-- Simulate cloud database setup with configuration
CREATE TABLE cloud_db_config (
    config_id SERIAL PRIMARY KEY,
    config_key VARCHAR(100) UNIQUE NOT NULL,
    config_value TEXT,
    config_category VARCHAR(50),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Insert cloud-like configurations
INSERT INTO cloud_db_config (config_key, config_value, config_category) VALUES
    ('instance_type', 'db.r5.xlarge', 'compute'),
    ('storage_type', 'gp3', 'storage'),
    ('storage_size_gb', '100', 'storage'),
    ('iops', '3000', 'storage'),
    ('multi_az', 'true', 'availability'),
    ('backup_retention_days', '7', 'backup'),
    ('backup_window', '03:00-04:00', 'backup'),
    ('maintenance_window', 'sun:04:00-sun:05:00', 'maintenance'),
    ('auto_minor_version_upgrade', 'true', 'maintenance'),
    ('publicly_accessible', 'false', 'security'),
    ('encryption_at_rest', 'true', 'security'),
    ('monitoring_interval', '60', 'monitoring'),
    ('performance_insights', 'true', 'monitoring'),
    ('auto_scaling_enabled', 'true', 'scaling'),
    ('max_capacity', '128', 'scaling'),
    ('min_capacity', '8', 'scaling');

-- Function to validate cloud configuration
CREATE OR REPLACE FUNCTION validate_cloud_config()
RETURNS TABLE(
    config_key VARCHAR,
    status VARCHAR,
    message TEXT
) AS $$
BEGIN
    RETURN QUERY
    -- Check multi-AZ for production
    SELECT
        'multi_az'::VARCHAR,
        CASE WHEN config_value = 'true' THEN 'OK' ELSE 'WARNING' END::VARCHAR,
        CASE WHEN config_value = 'true'
             THEN 'Multi-AZ enabled for high availability'
             ELSE 'Consider enabling Multi-AZ for production'
        END::TEXT
    FROM cloud_db_config WHERE config_key = 'multi_az'

    UNION ALL

    -- Check backup retention
    SELECT
        'backup_retention_days'::VARCHAR,
        CASE WHEN config_value::INTEGER >= 7 THEN 'OK' ELSE 'WARNING' END::VARCHAR,
        format('Backup retention: %s days (recommended: >= 7)', config_value)
    FROM cloud_db_config WHERE config_key = 'backup_retention_days'

    UNION ALL

    -- Check encryption
    SELECT
        'encryption_at_rest'::VARCHAR,
        CASE WHEN config_value = 'true' THEN 'OK' ELSE 'CRITICAL' END::VARCHAR,
        CASE WHEN config_value = 'true'
             THEN 'Encryption at rest enabled'
             ELSE 'SECURITY RISK: Enable encryption at rest'
        END::TEXT
    FROM cloud_db_config WHERE config_key = 'encryption_at_rest';
END;
$$ LANGUAGE plpgsql;

-- View configuration status
SELECT * FROM validate_cloud_config();

-- Cost estimation function
CREATE OR REPLACE FUNCTION estimate_monthly_cost()
RETURNS TABLE(
    component VARCHAR,
    monthly_cost_usd NUMERIC,
    details TEXT
) AS $$
DECLARE
    instance_type TEXT;
    storage_gb INTEGER;
    iops INTEGER;
    is_multi_az BOOLEAN;
    -- Simplified pricing (would use actual cloud pricing in production)
    instance_cost NUMERIC := 0.252;  -- per hour for r5.xlarge
    storage_cost_per_gb NUMERIC := 0.115;  -- per GB-month for gp3
    iops_cost NUMERIC := 0.005;  -- per IOPS-month
BEGIN
    SELECT config_value INTO instance_type FROM cloud_db_config WHERE config_key = 'instance_type';
    SELECT config_value::INTEGER INTO storage_gb FROM cloud_db_config WHERE config_key = 'storage_size_gb';
    SELECT config_value::INTEGER INTO iops FROM cloud_db_config WHERE config_key = 'iops';
    SELECT config_value::BOOLEAN INTO is_multi_az FROM cloud_db_config WHERE config_key = 'multi_az';

    RETURN QUERY
    SELECT
        'Compute'::VARCHAR,
        ROUND((instance_cost * 730 * (CASE WHEN is_multi_az THEN 2 ELSE 1 END))::NUMERIC, 2),
        format('%s instance, %s', instance_type, CASE WHEN is_multi_az THEN 'Multi-AZ' ELSE 'Single-AZ' END)

    UNION ALL

    SELECT
        'Storage'::VARCHAR,
        ROUND((storage_gb * storage_cost_per_gb)::NUMERIC, 2),
        format('%s GB gp3 storage', storage_gb)

    UNION ALL

    SELECT
        'IOPS'::VARCHAR,
        ROUND(((iops - 3000) * iops_cost)::NUMERIC, 2),
        format('%s provisioned IOPS (3000 included)', iops)

    UNION ALL

    SELECT
        'Backup Storage'::VARCHAR,
        ROUND((storage_gb * 0.095)::NUMERIC, 2),
        'Estimated backup storage'

    UNION ALL

    SELECT
        'Total Estimated'::VARCHAR,
        ROUND((
            (instance_cost * 730 * (CASE WHEN is_multi_az THEN 2 ELSE 1 END)) +
            (storage_gb * storage_cost_per_gb) +
            ((iops - 3000) * iops_cost) +
            (storage_gb * 0.095)
        )::NUMERIC, 2),
        'Monthly estimated cost';
END;
$$ LANGUAGE plpgsql;

-- View cost estimation
SELECT * FROM estimate_monthly_cost();
```

### Exercise 2: High Availability and Failover Simulation
```sql
-- Create tables to track HA configuration
CREATE TABLE db_instances (
    instance_id SERIAL PRIMARY KEY,
    instance_name VARCHAR(100) UNIQUE,
    instance_role VARCHAR(20),  -- primary, replica, standby
    availability_zone VARCHAR(50),
    region VARCHAR(50),
    status VARCHAR(20),  -- available, unavailable, failing-over
    endpoint VARCHAR(200),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_failover TIMESTAMP
);

CREATE TABLE replication_status (
    status_id SERIAL PRIMARY KEY,
    primary_instance_id INTEGER REFERENCES db_instances(instance_id),
    replica_instance_id INTEGER REFERENCES db_instances(instance_id),
    replication_lag_seconds INTEGER,
    replication_state VARCHAR(50),
    last_check TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Insert sample HA setup
INSERT INTO db_instances (instance_name, instance_role, availability_zone, region, status, endpoint) VALUES
    ('prod-db-primary', 'primary', 'us-east-1a', 'us-east-1', 'available', 'prod-db.us-east-1.rds.amazonaws.com'),
    ('prod-db-standby', 'standby', 'us-east-1b', 'us-east-1', 'available', 'prod-db-standby.us-east-1.rds.amazonaws.com'),
    ('prod-db-replica-1', 'replica', 'us-east-1a', 'us-east-1', 'available', 'prod-db-replica-1.us-east-1.rds.amazonaws.com'),
    ('prod-db-replica-2', 'replica', 'us-east-1c', 'us-east-1', 'available', 'prod-db-replica-2.us-east-1.rds.amazonaws.com');

-- Insert replication status
INSERT INTO replication_status (primary_instance_id, replica_instance_id, replication_lag_seconds, replication_state) VALUES
    (1, 2, 0, 'streaming'),
    (1, 3, 2, 'streaming'),
    (1, 4, 3, 'streaming');

-- Function to simulate failover
CREATE OR REPLACE FUNCTION simulate_failover(
    p_failed_instance_id INTEGER
)
RETURNS TABLE(
    action VARCHAR,
    instance_name VARCHAR,
    new_role VARCHAR,
    message TEXT
) AS $$
DECLARE
    failed_instance RECORD;
    new_primary RECORD;
BEGIN
    -- Get failed instance info
    SELECT * INTO failed_instance
    FROM db_instances
    WHERE instance_id = p_failed_instance_id;

    IF failed_instance.instance_role != 'primary' THEN
        RETURN QUERY
        SELECT
            'INFO'::VARCHAR,
            failed_instance.instance_name::VARCHAR,
            failed_instance.instance_role::VARCHAR,
            'Non-primary instance failure - no failover needed'::TEXT;
        RETURN;
    END IF;

    -- Mark failed instance as unavailable
    UPDATE db_instances
    SET status = 'unavailable'
    WHERE instance_id = p_failed_instance_id;

    RETURN QUERY
    SELECT
        'FAILOVER_INITIATED'::VARCHAR,
        failed_instance.instance_name::VARCHAR,
        'failed'::VARCHAR,
        'Primary instance failed - initiating failover'::TEXT;

    -- Promote standby to primary
    UPDATE db_instances
    SET instance_role = 'primary',
        status = 'available',
        last_failover = CURRENT_TIMESTAMP
    WHERE instance_role = 'standby'
    RETURNING instance_name, instance_role
    INTO new_primary;

    RETURN QUERY
    SELECT
        'FAILOVER_COMPLETE'::VARCHAR,
        new_primary.instance_name::VARCHAR,
        new_primary.instance_role::VARCHAR,
        format('Standby promoted to primary at %s', CURRENT_TIMESTAMP)::TEXT;

    -- Update old primary to replica (when it recovers)
    UPDATE db_instances
    SET instance_role = 'replica'
    WHERE instance_id = p_failed_instance_id;

    RETURN QUERY
    SELECT
        'FAILOVER_COMPLETE'::VARCHAR,
        failed_instance.instance_name::VARCHAR,
        'replica'::VARCHAR,
        'Old primary will rejoin as replica when available'::TEXT;
END;
$$ LANGUAGE plpgsql;

-- Test failover
SELECT * FROM simulate_failover(1);

-- View current cluster status
SELECT
    instance_name,
    instance_role,
    availability_zone,
    status,
    endpoint
FROM db_instances
ORDER BY instance_role, instance_name;

-- Monitor replication health
CREATE OR REPLACE FUNCTION check_replication_health()
RETURNS TABLE(
    replica_name VARCHAR,
    lag_seconds INTEGER,
    state VARCHAR,
    health_status VARCHAR,
    recommendation TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        r.instance_name::VARCHAR,
        rs.replication_lag_seconds,
        rs.replication_state::VARCHAR,
        CASE
            WHEN rs.replication_lag_seconds <= 5 THEN 'HEALTHY'
            WHEN rs.replication_lag_seconds <= 30 THEN 'WARNING'
            ELSE 'CRITICAL'
        END::VARCHAR,
        CASE
            WHEN rs.replication_lag_seconds > 30 THEN 'High replication lag - investigate network or load'
            WHEN rs.replication_lag_seconds > 5 THEN 'Monitor replication lag'
            ELSE 'Replication healthy'
        END::TEXT
    FROM replication_status rs
    JOIN db_instances r ON rs.replica_instance_id = r.instance_id
    ORDER BY rs.replication_lag_seconds DESC;
END;
$$ LANGUAGE plpgsql;

-- Check replication health
SELECT * FROM check_replication_health();
```

### Exercise 3: Serverless Database Pattern
```sql
-- Simulate serverless database with capacity units
CREATE TABLE serverless_capacity_log (
    log_id BIGSERIAL PRIMARY KEY,
    log_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    capacity_units NUMERIC,  -- Aurora Capacity Units (ACU)
    connections INTEGER,
    queries_per_second NUMERIC,
    cpu_utilization NUMERIC,
    auto_pause_active BOOLEAN
);

-- Function to calculate required capacity
CREATE OR REPLACE FUNCTION calculate_serverless_capacity(
    p_current_qps NUMERIC,
    p_current_connections INTEGER
)
RETURNS TABLE(
    recommended_acu NUMERIC,
    current_cost_per_hour NUMERIC,
    projected_monthly_cost NUMERIC,
    scaling_recommendation TEXT
) AS $$
DECLARE
    base_acu NUMERIC := 2;
    acu_per_100_qps NUMERIC := 2;
    acu_per_50_connections NUMERIC := 1;
    calculated_acu NUMERIC;
    cost_per_acu_hour NUMERIC := 0.06;  -- Simplified pricing
BEGIN
    -- Calculate required capacity
    calculated_acu := GREATEST(
        base_acu,
        CEIL(p_current_qps / 100.0) * acu_per_100_qps,
        CEIL(p_current_connections / 50.0) * acu_per_50_connections
    );

    -- Cap at reasonable max
    calculated_acu := LEAST(calculated_acu, 256);

    RETURN QUERY
    SELECT
        calculated_acu,
        ROUND((calculated_acu * cost_per_acu_hour)::NUMERIC, 2),
        ROUND((calculated_acu * cost_per_acu_hour * 730)::NUMERIC, 2),
        CASE
            WHEN calculated_acu <= 2 THEN 'Consider auto-pause to save costs during idle periods'
            WHEN calculated_acu >= 128 THEN 'High capacity required - consider provisioned instance'
            WHEN calculated_acu >= 64 THEN 'Monitor costs - may be cheaper with provisioned'
            ELSE 'Serverless is cost-effective for current workload'
        END::TEXT;
END;
$$ LANGUAGE plpgsql;

-- Test capacity calculation
SELECT * FROM calculate_serverless_capacity(500, 150);

-- Simulate auto-scaling events
DO $$
DECLARE
    i INTEGER;
    qps NUMERIC;
    connections INTEGER;
    capacity NUMERIC;
BEGIN
    FOR i IN 1..24 LOOP
        -- Simulate daily load pattern
        qps := 100 + (500 * SIN((i * PI()) / 12));
        connections := 20 + (80 * SIN((i * PI()) / 12));

        capacity := (SELECT recommended_acu FROM calculate_serverless_capacity(qps, connections));

        INSERT INTO serverless_capacity_log (
            capacity_units,
            connections,
            queries_per_second,
            cpu_utilization,
            auto_pause_active,
            log_time
        ) VALUES (
            capacity,
            connections::INTEGER,
            ROUND(qps, 2),
            ROUND((random() * 50 + 25)::NUMERIC, 2),
            capacity <= 2 AND qps < 10,
            CURRENT_TIMESTAMP - ((24 - i) || ' hours')::INTERVAL
        );
    END LOOP;
END $$;

-- Analyze serverless usage patterns
SELECT
    DATE_TRUNC('hour', log_time) AS hour,
    ROUND(AVG(capacity_units), 2) AS avg_acu,
    ROUND(MAX(capacity_units), 2) AS max_acu,
    ROUND(MIN(capacity_units), 2) AS min_acu,
    ROUND(AVG(queries_per_second), 2) AS avg_qps,
    BOOL_OR(auto_pause_active) AS had_auto_pause
FROM serverless_capacity_log
GROUP BY hour
ORDER BY hour DESC;

-- Cost comparison: Serverless vs Provisioned
CREATE OR REPLACE FUNCTION compare_serverless_vs_provisioned(
    p_days INTEGER DEFAULT 30
)
RETURNS TABLE(
    deployment_type VARCHAR,
    monthly_cost_usd NUMERIC,
    details TEXT,
    recommendation VARCHAR
) AS $$
DECLARE
    avg_acu NUMERIC;
    max_acu NUMERIC;
    cost_per_acu_hour NUMERIC := 0.06;
    provisioned_cost_hour NUMERIC := 0.29;  -- For db.t3.medium equivalent
BEGIN
    -- Calculate averages
    SELECT
        AVG(capacity_units),
        MAX(capacity_units)
    INTO avg_acu, max_acu
    FROM serverless_capacity_log
    WHERE log_time >= CURRENT_TIMESTAMP - (p_days || ' days')::INTERVAL;

    RETURN QUERY
    SELECT
        'Serverless'::VARCHAR,
        ROUND((avg_acu * cost_per_acu_hour * 730)::NUMERIC, 2),
        format('Avg %s ACU, Max %s ACU', ROUND(avg_acu, 1), ROUND(max_acu, 1)),
        CASE
            WHEN avg_acu < 16 THEN 'RECOMMENDED'
            ELSE 'EVALUATE'
        END::VARCHAR

    UNION ALL

    SELECT
        'Provisioned (db.t3.medium)'::VARCHAR,
        ROUND((provisioned_cost_hour * 730)::NUMERIC, 2),
        'Fixed capacity, always running',
        CASE
            WHEN avg_acu >= 16 THEN 'RECOMMENDED'
            ELSE 'EXPENSIVE'
        END::VARCHAR;
END;
$$ LANGUAGE plpgsql;

-- View cost comparison
SELECT * FROM compare_serverless_vs_provisioned(7);
```

### Exercise 4: Multi-Region Deployment Simulation
```sql
-- Create global database topology
CREATE TABLE global_regions (
    region_id SERIAL PRIMARY KEY,
    region_name VARCHAR(50) UNIQUE,
    region_code VARCHAR(20),
    is_primary BOOLEAN DEFAULT FALSE,
    latency_to_primary_ms INTEGER,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE regional_endpoints (
    endpoint_id SERIAL PRIMARY KEY,
    region_id INTEGER REFERENCES global_regions(region_id),
    endpoint_url VARCHAR(200),
    endpoint_type VARCHAR(20),  -- writer, reader, global
    is_active BOOLEAN DEFAULT TRUE
);

-- Insert global regions
INSERT INTO global_regions (region_name, region_code, is_primary, latency_to_primary_ms) VALUES
    ('US East (N. Virginia)', 'us-east-1', TRUE, 0),
    ('US West (Oregon)', 'us-west-2', FALSE, 60),
    ('EU (Ireland)', 'eu-west-1', FALSE, 80),
    ('Asia Pacific (Tokyo)', 'ap-northeast-1', FALSE, 150),
    ('Asia Pacific (Sydney)', 'ap-southeast-2', FALSE, 180);

-- Insert regional endpoints
INSERT INTO regional_endpoints (region_id, endpoint_url, endpoint_type) VALUES
    (1, 'db-global.cluster-us-east-1.rds.amazonaws.com', 'writer'),
    (1, 'db-global.cluster-ro-us-east-1.rds.amazonaws.com', 'reader'),
    (2, 'db-global.cluster-ro-us-west-2.rds.amazonaws.com', 'reader'),
    (3, 'db-global.cluster-ro-eu-west-1.rds.amazonaws.com', 'reader'),
    (4, 'db-global.cluster-ro-ap-northeast-1.rds.amazonaws.com', 'reader'),
    (5, 'db-global.cluster-ro-ap-southeast-2.rds.amazonaws.com', 'reader');

-- Function to route queries based on location
CREATE OR REPLACE FUNCTION get_optimal_endpoint(
    p_user_region VARCHAR
)
RETURNS TABLE(
    endpoint_url VARCHAR,
    endpoint_type VARCHAR,
    latency_ms INTEGER,
    region_name VARCHAR
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        re.endpoint_url,
        re.endpoint_type,
        COALESCE(gr.latency_to_primary_ms, 0) AS latency_ms,
        gr.region_name
    FROM regional_endpoints re
    JOIN global_regions gr ON re.region_id = gr.region_id
    WHERE gr.region_code = p_user_region
      AND re.is_active = TRUE
    ORDER BY
        CASE re.endpoint_type
            WHEN 'reader' THEN 1
            WHEN 'writer' THEN 2
            ELSE 3
        END
    LIMIT 1;
END;
$$ LANGUAGE plpgsql;

-- Test endpoint routing
SELECT * FROM get_optimal_endpoint('eu-west-1');
SELECT * FROM get_optimal_endpoint('ap-northeast-1');

-- Simulate cross-region failover
CREATE OR REPLACE FUNCTION simulate_region_failover(
    p_failed_region_code VARCHAR
)
RETURNS TABLE(
    action VARCHAR,
    details TEXT,
    new_primary_region VARCHAR
) AS $$
DECLARE
    failed_region RECORD;
    new_primary RECORD;
BEGIN
    SELECT * INTO failed_region
    FROM global_regions
    WHERE region_code = p_failed_region_code;

    IF NOT failed_region.is_primary THEN
        RETURN QUERY
        SELECT
            'NO_ACTION'::VARCHAR,
            'Failed region is not primary - no global failover needed'::TEXT,
            (SELECT region_code FROM global_regions WHERE is_primary = TRUE)::VARCHAR;
        RETURN;
    END IF;

    RETURN QUERY
    SELECT
        'REGION_FAILURE'::VARCHAR,
        format('Primary region %s is unavailable', failed_region.region_name)::TEXT,
        p_failed_region_code::VARCHAR;

    -- Promote region with lowest latency
    UPDATE global_regions
    SET is_primary = TRUE
    WHERE region_id = (
        SELECT region_id
        FROM global_regions
        WHERE region_code != p_failed_region_code
        ORDER BY latency_to_primary_ms
        LIMIT 1
    )
    RETURNING region_code, region_name INTO new_primary;

    -- Demote failed region
    UPDATE global_regions
    SET is_primary = FALSE
    WHERE region_code = p_failed_region_code;

    RETURN QUERY
    SELECT
        'FAILOVER_COMPLETE'::VARCHAR,
        format('Promoted %s to primary region', new_primary.region_name)::TEXT,
        new_primary.region_code::VARCHAR;

    -- Update endpoints
    UPDATE regional_endpoints
    SET endpoint_type = 'writer'
    WHERE region_id = (SELECT region_id FROM global_regions WHERE region_code = new_primary.region_code)
      AND endpoint_type = 'reader';

    RETURN QUERY
    SELECT
        'ENDPOINTS_UPDATED'::VARCHAR,
        'Updated regional endpoints for new topology'::TEXT,
        new_primary.region_code::VARCHAR;
END;
$$ LANGUAGE plpgsql;

-- Test region failover
SELECT * FROM simulate_region_failover('us-east-1');
```

### Exercise 5: Backup and Disaster Recovery
```sql
-- Create backup management tables
CREATE TABLE backup_schedules (
    schedule_id SERIAL PRIMARY KEY,
    backup_type VARCHAR(20),  -- automated, manual, snapshot
    frequency VARCHAR(50),
    retention_days INTEGER,
    backup_window VARCHAR(20),
    enabled BOOLEAN DEFAULT TRUE
);

CREATE TABLE backup_inventory (
    backup_id SERIAL PRIMARY KEY,
    backup_identifier VARCHAR(200) UNIQUE,
    backup_type VARCHAR(20),
    backup_size_gb NUMERIC,
    database_name VARCHAR(100),
    backup_start_time TIMESTAMP,
    backup_end_time TIMESTAMP,
    status VARCHAR(20),
    retention_until TIMESTAMP,
    is_encrypted BOOLEAN,
    region VARCHAR(50)
);

-- Insert backup schedules
INSERT INTO backup_schedules (backup_type, frequency, retention_days, backup_window) VALUES
    ('automated', 'daily', 7, '03:00-04:00'),
    ('snapshot', 'weekly', 30, 'sunday 02:00'),
    ('manual', 'on-demand', 90, NULL);

-- Simulate backup creation
CREATE OR REPLACE FUNCTION create_backup(
    p_backup_type VARCHAR DEFAULT 'automated'
)
RETURNS TABLE(
    backup_id BIGINT,
    backup_identifier VARCHAR,
    estimated_time_minutes INTEGER,
    retention_until TIMESTAMP
) AS $$
DECLARE
    new_backup_id BIGINT;
    backup_identifier VARCHAR;
    retention_days INTEGER;
    estimated_size_gb NUMERIC;
    estimated_duration INTEGER;
BEGIN
    -- Get retention from schedule
    SELECT retention_days INTO retention_days
    FROM backup_schedules
    WHERE backup_type = p_backup_type AND enabled = TRUE
    LIMIT 1;

    -- Generate backup identifier
    backup_identifier := 'backup-' || TO_CHAR(CURRENT_TIMESTAMP, 'YYYYMMDD-HH24MISS') || '-' || md5(random()::TEXT);

    -- Estimate size and duration (simplified)
    estimated_size_gb := 100 + (random() * 50);
    estimated_duration := CEIL(estimated_size_gb / 10)::INTEGER;  -- ~10GB per minute

    -- Create backup record
    INSERT INTO backup_inventory (
        backup_identifier,
        backup_type,
        backup_size_gb,
        database_name,
        backup_start_time,
        backup_end_time,
        status,
        retention_until,
        is_encrypted,
        region
    ) VALUES (
        backup_identifier,
        p_backup_type,
        estimated_size_gb,
        'production_db',
        CURRENT_TIMESTAMP,
        CURRENT_TIMESTAMP + (estimated_duration || ' minutes')::INTERVAL,
        'in_progress',
        CURRENT_TIMESTAMP + (retention_days || ' days')::INTERVAL,
        TRUE,
        'us-east-1'
    )
    RETURNING backup_inventory.backup_id INTO new_backup_id;

    -- Return backup info
    RETURN QUERY
    SELECT
        new_backup_id,
        backup_identifier::VARCHAR,
        estimated_duration,
        CURRENT_TIMESTAMP + (retention_days || ' days')::INTERVAL;
END;
$$ LANGUAGE plpgsql;

-- Create backups
SELECT * FROM create_backup('automated');
SELECT * FROM create_backup('snapshot');

-- Update backup status
UPDATE backup_inventory
SET status = 'available'
WHERE status = 'in_progress'
  AND backup_end_time <= CURRENT_TIMESTAMP;

-- Point-in-time recovery simulation
CREATE OR REPLACE FUNCTION simulate_point_in_time_recovery(
    p_target_time TIMESTAMP
)
RETURNS TABLE(
    recovery_step VARCHAR,
    description TEXT,
    estimated_time_minutes INTEGER
) AS $$
DECLARE
    latest_backup RECORD;
    time_diff INTERVAL;
BEGIN
    -- Find latest backup before target time
    SELECT * INTO latest_backup
    FROM backup_inventory
    WHERE backup_start_time <= p_target_time
      AND status = 'available'
    ORDER BY backup_start_time DESC
    LIMIT 1;

    IF latest_backup IS NULL THEN
        RETURN QUERY
        SELECT
            'ERROR'::VARCHAR,
            'No backup available before target time'::TEXT,
            0;
        RETURN;
    END IF;

    time_diff := p_target_time - latest_backup.backup_end_time;

    RETURN QUERY
    SELECT
        'RESTORE_BACKUP'::VARCHAR,
        format('Restore from backup %s (%s)',
               latest_backup.backup_identifier,
               latest_backup.backup_start_time)::TEXT,
        CEIL(latest_backup.backup_size_gb / 20)::INTEGER  -- ~20GB per minute restore

    UNION ALL

    SELECT
        'REPLAY_LOGS'::VARCHAR,
        format('Replay transaction logs from %s to %s',
               latest_backup.backup_end_time,
               p_target_time)::TEXT,
        CEIL(EXTRACT(EPOCH FROM time_diff) / 60)::INTEGER

    UNION ALL

    SELECT
        'VALIDATION'::VARCHAR,
        'Validate database integrity and consistency'::TEXT,
        10

    UNION ALL

    SELECT
        'TOTAL_ESTIMATED'::VARCHAR,
        format('Total recovery to point-in-time %s', p_target_time)::TEXT,
        CEIL(latest_backup.backup_size_gb / 20)::INTEGER +
        CEIL(EXTRACT(EPOCH FROM time_diff) / 60)::INTEGER +
        10;
END;
$$ LANGUAGE plpgsql;

-- Test point-in-time recovery
SELECT * FROM simulate_point_in_time_recovery(CURRENT_TIMESTAMP - INTERVAL '2 hours');

-- Backup cleanup (remove expired)
DELETE FROM backup_inventory
WHERE retention_until < CURRENT_TIMESTAMP
  AND status = 'available';

-- Backup cost analysis
SELECT
    backup_type,
    COUNT(*) AS backup_count,
    ROUND(SUM(backup_size_gb), 2) AS total_size_gb,
    ROUND(SUM(backup_size_gb) * 0.095, 2) AS estimated_monthly_cost_usd
FROM backup_inventory
WHERE status = 'available'
GROUP BY backup_type
ORDER BY total_size_gb DESC;
```

## Weekly Project: Cloud-Native Database Architecture

Design and simulate a complete cloud database deployment:

1. **Multi-Region Setup**: Global database with regional read replicas
2. **High Availability**: Auto-failover and disaster recovery
3. **Auto-Scaling**: Serverless or auto-scaling configuration
4. **Cost Optimization**: Right-sizing and cost analysis
5. **Backup Strategy**: Automated backups and PITR

### Project Features
- Multi-region deployment
- Automated failover
- Cost estimation and optimization
- Backup and recovery procedures
- Performance monitoring

## Advanced Topics

### Database Migration Strategies
- Online migration with minimal downtime
- AWS Database Migration Service (DMS)
- Schema and data validation
- Cutover planning

### Global Database Patterns
- Active-active multi-region
- Global tables and consistency
- Conflict resolution
- Latency optimization

### Serverless Optimization
- Cold start mitigation
- Connection pooling
- Auto-pause configuration
- Cost optimization

## Best Practices

### 1. Design for Cloud from Start
- Use managed services when possible
- Embrace auto-scaling
- Design for failure
- Leverage cloud-native features

### 2. Implement HA and DR
- Multi-AZ for production
- Regular backup testing
- Documented failover procedures
- Cross-region replication for DR

### 3. Optimize Costs
- Right-size instances regularly
- Use Reserved Instances for steady workloads
- Enable auto-scaling
- Archive old data
- Monitor and eliminate waste

### 4. Security First
- Enable encryption everywhere
- Use IAM for access control
- Network isolation (VPC)
- Regular security audits

### 5. Monitor and Alert
- Track key metrics
- Set up automated alerts
- Use Performance Insights
- Regular cost reviews

## Self-Assessment

### Quiz Questions
1. What are the benefits of managed database services?
2. When should you use serverless vs provisioned databases?
3. How does multi-AZ deployment provide high availability?
4. What is point-in-time recovery?
5. How do you optimize cloud database costs?

### Practical Exercises
1. Design a multi-region database architecture
2. Calculate and compare serverless vs provisioned costs
3. Implement automated backup strategy
4. Simulate failover procedures
5. Create disaster recovery plan

### Reflection Questions
- When is cloud database more cost-effective than on-premise?
- How do you balance availability with cost?
- What migration strategy works best for your use case?

## Next Week Preview
Week 24 will be the final project integration, where you'll combine all concepts learned throughout the course into a comprehensive database system.

## Additional Resources
- [AWS RDS Best Practices](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/CHAP_BestPractices.html)
- [Google Cloud SQL Documentation](https://cloud.google.com/sql/docs)
- [Azure Database for PostgreSQL](https://docs.microsoft.com/en-us/azure/postgresql/)

## FAQ
**Q: Should I use RDS or self-managed database on EC2?**
A: Use RDS for most cases - automated backups, patching, and scaling outweigh the cost premium. Self-manage only for specialized requirements.

**Q: How do I choose between serverless and provisioned?**
A: Serverless for variable workloads with periods of inactivity. Provisioned for consistent, high-throughput workloads.

**Q: What's the best backup strategy?**
A: Automated daily backups with 7-30 day retention, plus manual snapshots before major changes. Test recovery procedures regularly.

**Q: How much does multi-region deployment cost?**
A: Roughly 2x the cost of single-region due to data transfer and replica compute, but essential for global applications and DR.
