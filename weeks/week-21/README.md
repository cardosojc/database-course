# Week 21: Database Security and Encryption

## Learning Objectives
By the end of this week, you will:
- Understand database security threats and attack vectors
- Master authentication and authorization mechanisms
- Learn encryption techniques (at-rest, in-transit, column-level)
- Implement role-based access control (RBAC)
- Handle sensitive data securely (PII, PCI, HIPAA)
- Audit and monitor database access
- Design secure database architectures
- Implement SQL injection prevention

## Learning Materials

### 📖 Reading Materials
1. **Database Security Fundamentals**
   - [OWASP Database Security](https://owasp.org/www-community/vulnerabilities/SQL_Injection)
   - [PostgreSQL Security Best Practices](https://www.postgresql.org/docs/current/security.html)

2. **Encryption and Key Management**
   - [Transparent Data Encryption](https://www.postgresql.org/docs/current/encryption-options.html)
   - [AWS KMS Best Practices](https://docs.aws.amazon.com/kms/latest/developerguide/best-practices.html)

3. **Compliance and Regulations**
   - [GDPR Compliance](https://gdpr.eu/checklist/)
   - [PCI DSS Requirements](https://www.pcisecuritystandards.org/)
   - [HIPAA Security Rule](https://www.hhs.gov/hipaa/for-professionals/security/)

### 🎥 Video Resources
- [Database Security Fundamentals](https://www.youtube.com/watch?v=vMN8Wg5Q66I)
- [SQL Injection Explained](https://www.youtube.com/watch?v=ciNHn38EyRc)

## Core Concepts

### Security Layers

#### 1. Network Security
- Firewall rules
- VPC/subnet isolation
- SSL/TLS encryption
- IP whitelisting

#### 2. Authentication
- Password policies
- Multi-factor authentication (MFA)
- Certificate-based auth
- OAuth/OIDC integration

#### 3. Authorization
- Role-based access control (RBAC)
- Row-level security (RLS)
- Column-level permissions
- Principle of least privilege

#### 4. Encryption
- At-rest encryption
- In-transit encryption (SSL/TLS)
- Column-level encryption
- Key management

#### 5. Auditing
- Access logs
- Query logs
- Change tracking
- Compliance reporting

### Common Threats

#### SQL Injection
- User input in queries
- Dynamic SQL construction
- Prevention: Parameterized queries

#### Privilege Escalation
- Excessive permissions
- Misconfigured roles
- Prevention: Least privilege

#### Data Exfiltration
- Unauthorized data access
- Bulk exports
- Prevention: Monitoring, rate limiting

#### Credential Theft
- Weak passwords
- Stored credentials
- Prevention: Strong auth, rotation

## Hands-on Exercises

### Exercise 1: User Authentication and Authorization
```sql
-- Create roles with different privilege levels
CREATE ROLE db_admin;
CREATE ROLE db_developer;
CREATE ROLE db_readonly;
CREATE ROLE db_analyst;

-- Grant privileges to roles
-- Admin: Full access
GRANT ALL PRIVILEGES ON DATABASE your_database TO db_admin;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO db_admin;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO db_admin;

-- Developer: Read/write on tables, no schema changes
GRANT CONNECT ON DATABASE your_database TO db_developer;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO db_developer;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO db_developer;

-- Read-only: Only SELECT
GRANT CONNECT ON DATABASE your_database TO db_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO db_readonly;

-- Analyst: SELECT + limited aggregations
GRANT CONNECT ON DATABASE your_database TO db_analyst;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO db_analyst;

-- Create users and assign roles
CREATE USER admin_user WITH PASSWORD 'StrongPassword123!';
CREATE USER dev_user WITH PASSWORD 'DevPass456!';
CREATE USER readonly_user WITH PASSWORD 'ReadOnly789!';
CREATE USER analyst_user WITH PASSWORD 'Analyst012!';

GRANT db_admin TO admin_user;
GRANT db_developer TO dev_user;
GRANT db_readonly TO readonly_user;
GRANT db_analyst TO analyst_user;

-- Set default privileges for future objects
ALTER DEFAULT PRIVILEGES IN SCHEMA public
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO db_developer;

ALTER DEFAULT PRIVILEGES IN SCHEMA public
GRANT SELECT ON TABLES TO db_readonly;

ALTER DEFAULT PRIVILEGES IN SCHEMA public
GRANT SELECT ON TABLES TO db_analyst;

-- Password policy enforcement function
CREATE OR REPLACE FUNCTION enforce_password_policy()
RETURNS event_trigger AS $$
DECLARE
    password TEXT;
BEGIN
    -- This is a simplified example
    -- In production, use pg_password_check extension or external auth
    RAISE NOTICE 'Password policy check triggered';
END;
$$ LANGUAGE plpgsql;

-- View current roles and permissions
SELECT
    r.rolname,
    r.rolsuper,
    r.rolcreaterole,
    r.rolcreatedb,
    r.rolcanlogin,
    r.rolconnlimit
FROM pg_roles r
WHERE r.rolname NOT LIKE 'pg_%'
ORDER BY r.rolname;

-- View table permissions
SELECT
    grantee,
    table_schema,
    table_name,
    privilege_type
FROM information_schema.role_table_grants
WHERE table_schema = 'public'
ORDER BY grantee, table_name;
```

### Exercise 2: Row-Level Security (RLS)
```sql
-- Create table with sensitive data
CREATE TABLE customer_data (
    customer_id SERIAL PRIMARY KEY,
    customer_name VARCHAR(200),
    email VARCHAR(200),
    phone VARCHAR(50),
    region VARCHAR(50),
    account_manager VARCHAR(100),
    credit_limit NUMERIC(12, 2),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Insert sample data
INSERT INTO customer_data (customer_name, email, phone, region, account_manager, credit_limit) VALUES
    ('Alice Johnson', 'alice@example.com', '555-0101', 'North', 'john_doe', 50000),
    ('Bob Smith', 'bob@example.com', '555-0102', 'South', 'jane_smith', 75000),
    ('Carol White', 'carol@example.com', '555-0103', 'East', 'john_doe', 60000),
    ('David Brown', 'david@example.com', '555-0104', 'West', 'bob_jones', 80000),
    ('Eve Davis', 'eve@example.com', '555-0105', 'North', 'jane_smith', 55000);

-- Enable row-level security
ALTER TABLE customer_data ENABLE ROW LEVEL SECURITY;

-- Create policy: users can only see their own managed customers
CREATE POLICY customer_isolation ON customer_data
    FOR SELECT
    USING (account_manager = current_user);

-- Create policy: managers can update their customers
CREATE POLICY customer_update_policy ON customer_data
    FOR UPDATE
    USING (account_manager = current_user)
    WITH CHECK (account_manager = current_user);

-- Create policy: managers can insert customers assigned to themselves
CREATE POLICY customer_insert_policy ON customer_data
    FOR INSERT
    WITH CHECK (account_manager = current_user);

-- Admins can see everything (bypass RLS)
CREATE POLICY admin_all_access ON customer_data
    FOR ALL
    TO db_admin
    USING (true)
    WITH CHECK (true);

-- Create regional access policy
CREATE POLICY regional_access ON customer_data
    FOR SELECT
    USING (
        region = current_setting('app.user_region', true)
        OR current_setting('app.user_region', true) = 'ALL'
    );

-- Test RLS
SET ROLE john_doe;
SELECT * FROM customer_data; -- Only sees customers assigned to john_doe

SET ROLE admin_user;
SELECT * FROM customer_data; -- Sees all customers

-- Set application variables
SET app.user_region = 'North';
SELECT * FROM customer_data WHERE region = current_setting('app.user_region', true);

-- Disable RLS for a session (requires appropriate privileges)
SET ROLE admin_user;
SET row_security = off;
SELECT * FROM customer_data; -- Sees all without RLS
SET row_security = on;

-- View active policies
SELECT
    schemaname,
    tablename,
    policyname,
    permissive,
    roles,
    cmd,
    qual,
    with_check
FROM pg_policies
WHERE tablename = 'customer_data';
```

### Exercise 3: Column-Level Encryption
```sql
-- Install pgcrypto extension for encryption functions
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Create table with encrypted columns
CREATE TABLE sensitive_data (
    record_id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL,
    ssn_encrypted BYTEA,  -- Encrypted SSN
    credit_card_encrypted BYTEA,  -- Encrypted credit card
    email VARCHAR(200),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    encryption_key_id VARCHAR(50)  -- Reference to key version
);

-- Encryption key management table
CREATE TABLE encryption_keys (
    key_id VARCHAR(50) PRIMARY KEY,
    key_value BYTEA NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP,
    is_active BOOLEAN DEFAULT TRUE,
    key_purpose VARCHAR(50)
);

-- Generate and store encryption key (in production, use KMS)
DO $$
DECLARE
    master_key BYTEA;
BEGIN
    master_key := gen_random_bytes(32);  -- 256-bit key

    INSERT INTO encryption_keys (key_id, key_value, key_purpose)
    VALUES ('key-2024-01', master_key, 'pii_encryption');
END $$;

-- Function to encrypt data
CREATE OR REPLACE FUNCTION encrypt_data(
    p_plaintext TEXT,
    p_key_id VARCHAR DEFAULT 'key-2024-01'
)
RETURNS BYTEA AS $$
DECLARE
    encryption_key BYTEA;
BEGIN
    SELECT key_value INTO encryption_key
    FROM encryption_keys
    WHERE key_id = p_key_id AND is_active = TRUE;

    IF encryption_key IS NULL THEN
        RAISE EXCEPTION 'Encryption key not found or inactive';
    END IF;

    RETURN pgp_sym_encrypt(p_plaintext, encode(encryption_key, 'hex'));
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to decrypt data
CREATE OR REPLACE FUNCTION decrypt_data(
    p_ciphertext BYTEA,
    p_key_id VARCHAR DEFAULT 'key-2024-01'
)
RETURNS TEXT AS $$
DECLARE
    encryption_key BYTEA;
BEGIN
    SELECT key_value INTO encryption_key
    FROM encryption_keys
    WHERE key_id = p_key_id;

    IF encryption_key IS NULL THEN
        RAISE EXCEPTION 'Encryption key not found';
    END IF;

    RETURN pgp_sym_decrypt(p_ciphertext, encode(encryption_key, 'hex'));
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Insert encrypted data
INSERT INTO sensitive_data (user_id, ssn_encrypted, credit_card_encrypted, email, encryption_key_id)
VALUES (
    1,
    encrypt_data('123-45-6789'),
    encrypt_data('4532-1234-5678-9010'),
    'user1@example.com',
    'key-2024-01'
);

-- Query encrypted data
SELECT
    record_id,
    user_id,
    decrypt_data(ssn_encrypted, encryption_key_id) AS ssn,
    decrypt_data(credit_card_encrypted, encryption_key_id) AS credit_card,
    email
FROM sensitive_data
WHERE user_id = 1;

-- Masked view for non-privileged users
CREATE VIEW sensitive_data_masked AS
SELECT
    record_id,
    user_id,
    'XXX-XX-' || RIGHT(decrypt_data(ssn_encrypted, encryption_key_id), 4) AS ssn_masked,
    '****-****-****-' || RIGHT(decrypt_data(credit_card_encrypted, encryption_key_id), 4) AS card_masked,
    email
FROM sensitive_data;

-- Grant access to masked view only
GRANT SELECT ON sensitive_data_masked TO db_readonly;
REVOKE ALL ON sensitive_data FROM db_readonly;

-- Key rotation procedure
CREATE OR REPLACE FUNCTION rotate_encryption_key(
    p_old_key_id VARCHAR,
    p_new_key_id VARCHAR
)
RETURNS INTEGER AS $$
DECLARE
    new_key BYTEA;
    rotated_count INTEGER := 0;
BEGIN
    -- Generate new key
    new_key := gen_random_bytes(32);

    -- Store new key
    INSERT INTO encryption_keys (key_id, key_value, key_purpose)
    VALUES (p_new_key_id, new_key, 'pii_encryption');

    -- Re-encrypt data with new key
    UPDATE sensitive_data
    SET
        ssn_encrypted = encrypt_data(decrypt_data(ssn_encrypted, p_old_key_id), p_new_key_id),
        credit_card_encrypted = encrypt_data(decrypt_data(credit_card_encrypted, p_old_key_id), p_new_key_id),
        encryption_key_id = p_new_key_id
    WHERE encryption_key_id = p_old_key_id;

    GET DIAGNOSTICS rotated_count = ROW_COUNT;

    -- Deactivate old key
    UPDATE encryption_keys
    SET is_active = FALSE, expires_at = CURRENT_TIMESTAMP
    WHERE key_id = p_old_key_id;

    RETURN rotated_count;
END;
$$ LANGUAGE plpgsql;
```

### Exercise 4: Audit Logging and Monitoring
```sql
-- Create audit log table
CREATE TABLE audit_log (
    audit_id BIGSERIAL PRIMARY KEY,
    audit_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    user_name VARCHAR(100),
    client_ip INET,
    operation VARCHAR(50),
    table_name VARCHAR(100),
    record_id BIGINT,
    old_values JSONB,
    new_values JSONB,
    query_text TEXT,
    success BOOLEAN DEFAULT TRUE
);

-- Create index for queries
CREATE INDEX idx_audit_log_timestamp ON audit_log(audit_timestamp DESC);
CREATE INDEX idx_audit_log_user ON audit_log(user_name, audit_timestamp DESC);
CREATE INDEX idx_audit_log_table ON audit_log(table_name, audit_timestamp DESC);

-- Generic audit trigger function
CREATE OR REPLACE FUNCTION audit_trigger_function()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        INSERT INTO audit_log (user_name, client_ip, operation, table_name, record_id, old_values)
        VALUES (
            current_user,
            inet_client_addr(),
            TG_OP,
            TG_TABLE_NAME,
            (OLD.*)::TEXT::BIGINT,  -- Assumes first column is ID
            row_to_json(OLD)::JSONB
        );
        RETURN OLD;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO audit_log (user_name, client_ip, operation, table_name, record_id, old_values, new_values)
        VALUES (
            current_user,
            inet_client_addr(),
            TG_OP,
            TG_TABLE_NAME,
            (NEW.*)::TEXT::BIGINT,
            row_to_json(OLD)::JSONB,
            row_to_json(NEW)::JSONB
        );
        RETURN NEW;
    ELSIF TG_OP = 'INSERT' THEN
        INSERT INTO audit_log (user_name, client_ip, operation, table_name, record_id, new_values)
        VALUES (
            current_user,
            inet_client_addr(),
            TG_OP,
            TG_TABLE_NAME,
            (NEW.*)::TEXT::BIGINT,
            row_to_json(NEW)::JSONB
        );
        RETURN NEW;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Apply audit trigger to sensitive tables
CREATE TRIGGER customer_data_audit
AFTER INSERT OR UPDATE OR DELETE ON customer_data
FOR EACH ROW EXECUTE FUNCTION audit_trigger_function();

CREATE TRIGGER sensitive_data_audit
AFTER INSERT OR UPDATE OR DELETE ON sensitive_data
FOR EACH ROW EXECUTE FUNCTION audit_trigger_function();

-- Login/logout tracking
CREATE TABLE login_history (
    login_id BIGSERIAL PRIMARY KEY,
    user_name VARCHAR(100),
    login_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    logout_time TIMESTAMP,
    client_ip INET,
    success BOOLEAN,
    failure_reason TEXT
);

-- Failed login attempts tracking
CREATE TABLE failed_login_attempts (
    attempt_id BIGSERIAL PRIMARY KEY,
    user_name VARCHAR(100),
    attempt_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    client_ip INET,
    failure_reason TEXT
);

CREATE INDEX idx_failed_logins_user ON failed_login_attempts(user_name, attempt_time DESC);

-- Function to detect suspicious activity
CREATE OR REPLACE FUNCTION detect_suspicious_activity()
RETURNS TABLE(
    alert_type VARCHAR,
    user_name VARCHAR,
    details TEXT,
    severity VARCHAR
) AS $$
BEGIN
    -- Multiple failed login attempts
    RETURN QUERY
    SELECT
        'MULTIPLE_FAILED_LOGINS'::VARCHAR,
        fla.user_name::VARCHAR,
        format('%s failed login attempts in last 15 minutes', COUNT(*))::TEXT,
        'HIGH'::VARCHAR
    FROM failed_login_attempts fla
    WHERE fla.attempt_time >= NOW() - INTERVAL '15 minutes'
    GROUP BY fla.user_name
    HAVING COUNT(*) >= 5;

    -- Unusual data access patterns
    RETURN QUERY
    SELECT
        'UNUSUAL_DATA_ACCESS'::VARCHAR,
        al.user_name::VARCHAR,
        format('Accessed %s records in last hour (unusual volume)', COUNT(*))::TEXT,
        'MEDIUM'::VARCHAR
    FROM audit_log al
    WHERE al.audit_timestamp >= NOW() - INTERVAL '1 hour'
      AND al.operation = 'SELECT'
    GROUP BY al.user_name
    HAVING COUNT(*) > 1000;

    -- After-hours access
    RETURN QUERY
    SELECT
        'AFTER_HOURS_ACCESS'::VARCHAR,
        al.user_name::VARCHAR,
        format('Database access at %s (outside business hours)', al.audit_timestamp)::TEXT,
        'MEDIUM'::VARCHAR
    FROM audit_log al
    WHERE al.audit_timestamp >= NOW() - INTERVAL '1 hour'
      AND (EXTRACT(HOUR FROM al.audit_timestamp) < 6
           OR EXTRACT(HOUR FROM al.audit_timestamp) > 20)
    GROUP BY al.user_name, al.audit_timestamp;
END;
$$ LANGUAGE plpgsql;

-- Generate security report
CREATE OR REPLACE FUNCTION security_report(
    p_start_date TIMESTAMP DEFAULT NOW() - INTERVAL '7 days',
    p_end_date TIMESTAMP DEFAULT NOW()
)
RETURNS TABLE(
    metric_name VARCHAR,
    metric_value BIGINT,
    details TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        'Total Logins'::VARCHAR,
        COUNT(*)::BIGINT,
        format('%s unique users', COUNT(DISTINCT user_name))::TEXT
    FROM login_history
    WHERE login_time BETWEEN p_start_date AND p_end_date
      AND success = TRUE

    UNION ALL

    SELECT
        'Failed Login Attempts'::VARCHAR,
        COUNT(*)::BIGINT,
        format('%s unique users', COUNT(DISTINCT user_name))::TEXT
    FROM failed_login_attempts
    WHERE attempt_time BETWEEN p_start_date AND p_end_date

    UNION ALL

    SELECT
        'Data Modifications'::VARCHAR,
        COUNT(*)::BIGINT,
        format('%s tables affected', COUNT(DISTINCT table_name))::TEXT
    FROM audit_log
    WHERE audit_timestamp BETWEEN p_start_date AND p_end_date
      AND operation IN ('INSERT', 'UPDATE', 'DELETE')

    UNION ALL

    SELECT
        'Sensitive Data Access'::VARCHAR,
        COUNT(*)::BIGINT,
        format('%s unique users', COUNT(DISTINCT user_name))::TEXT
    FROM audit_log
    WHERE audit_timestamp BETWEEN p_start_date AND p_end_date
      AND table_name = 'sensitive_data';
END;
$$ LANGUAGE plpgsql;

-- View security report
SELECT * FROM security_report();
```

### Exercise 5: SQL Injection Prevention
```sql
-- Vulnerable function (DO NOT USE IN PRODUCTION)
CREATE OR REPLACE FUNCTION search_customers_vulnerable(
    p_search_term TEXT
)
RETURNS TABLE(customer_id INTEGER, customer_name VARCHAR) AS $$
DECLARE
    query TEXT;
BEGIN
    -- VULNERABLE: Direct string concatenation
    query := 'SELECT customer_id, customer_name FROM customer_data WHERE customer_name LIKE ''%' || p_search_term || '%''';
    RAISE NOTICE 'Executing: %', query;
    RETURN QUERY EXECUTE query;
END;
$$ LANGUAGE plpgsql;

-- Safe function with parameterization
CREATE OR REPLACE FUNCTION search_customers_safe(
    p_search_term TEXT
)
RETURNS TABLE(customer_id INTEGER, customer_name VARCHAR) AS $$
BEGIN
    -- SAFE: Parameterized query
    RETURN QUERY
    SELECT cd.customer_id, cd.customer_name
    FROM customer_data cd
    WHERE cd.customer_name LIKE '%' || p_search_term || '%';
END;
$$ LANGUAGE plpgsql;

-- Input validation function
CREATE OR REPLACE FUNCTION validate_input(
    p_input TEXT,
    p_max_length INTEGER DEFAULT 100,
    p_allowed_pattern TEXT DEFAULT '^[a-zA-Z0-9\s\-\.]+$'
)
RETURNS BOOLEAN AS $$
BEGIN
    -- Check length
    IF length(p_input) > p_max_length THEN
        RAISE EXCEPTION 'Input exceeds maximum length of %', p_max_length;
    END IF;

    -- Check pattern
    IF p_input !~ p_allowed_pattern THEN
        RAISE EXCEPTION 'Input contains invalid characters';
    END IF;

    -- Check for common SQL injection patterns
    IF p_input ~* '(\bOR\b|\bAND\b|\bUNION\b|\bSELECT\b|\bDROP\b|\bDELETE\b|--|;|\/\*|\*\/)' THEN
        RAISE EXCEPTION 'Potential SQL injection detected';
    END IF;

    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

-- Safe search function with validation
CREATE OR REPLACE FUNCTION search_customers_validated(
    p_search_term TEXT
)
RETURNS TABLE(customer_id INTEGER, customer_name VARCHAR) AS $$
BEGIN
    -- Validate input first
    IF NOT validate_input(p_search_term, 100, '^[a-zA-Z\s]+$') THEN
        RETURN;
    END IF;

    -- Execute safe query
    RETURN QUERY
    SELECT cd.customer_id, cd.customer_name
    FROM customer_data cd
    WHERE cd.customer_name ILIKE '%' || p_search_term || '%';
END;
$$ LANGUAGE plpgsql;

-- Test SQL injection prevention
-- Safe query
SELECT * FROM search_customers_safe('Alice');

-- Attempt SQL injection (will be escaped)
SELECT * FROM search_customers_safe('Alice'' OR ''1''=''1');

-- With validation (will raise exception)
-- SELECT * FROM search_customers_validated('Alice'' OR ''1''=''1');

-- Prepared statement example (in application code)
-- PREPARE search_stmt (TEXT) AS
-- SELECT customer_id, customer_name FROM customer_data WHERE customer_name LIKE $1;
-- EXECUTE search_stmt('%Alice%');
```

## Weekly Project: Secure Database Architecture

Build a comprehensive secure database system:

1. **Multi-Layer Security**: Network, authentication, authorization
2. **Data Protection**: Encryption at-rest and in-transit
3. **Access Control**: RBAC with row-level security
4. **Audit System**: Comprehensive logging and monitoring
5. **Compliance**: GDPR, PCI DSS, HIPAA requirements

### Project Features
- Role-based access control
- Row-level and column-level security
- Encrypted sensitive data
- Complete audit trail
- Security monitoring and alerting

## Advanced Topics

### Transparent Data Encryption (TDE)
- Full database encryption
- Automatic encryption/decryption
- Minimal application changes

### Hardware Security Modules (HSM)
- Dedicated encryption hardware
- FIPS 140-2 compliance
- Key generation and storage

### Certificate-Based Authentication
- Mutual TLS authentication
- Client certificates
- Enhanced security

## Best Practices

### 1. Defense in Depth
- Multiple security layers
- Network isolation
- Encryption everywhere
- Regular security audits

### 2. Principle of Least Privilege
- Minimal necessary permissions
- Regular access reviews
- Time-limited elevated access
- Separate admin accounts

### 3. Encrypt Sensitive Data
- At-rest encryption for all PII
- In-transit encryption (SSL/TLS)
- Column-level encryption for high-value data
- Proper key management

### 4. Comprehensive Auditing
- Log all data access
- Track privilege changes
- Monitor unusual patterns
- Retain logs per compliance requirements

### 5. Regular Security Updates
- Apply security patches promptly
- Update libraries and dependencies
- Review security advisories
- Conduct penetration testing

## Self-Assessment

### Quiz Questions
1. What is the principle of least privilege?
2. How does row-level security work?
3. What's the difference between encryption at-rest and in-transit?
4. How do you prevent SQL injection attacks?
5. What should be included in audit logs?

### Practical Exercises
1. Implement RBAC with multiple roles
2. Set up row-level security policies
3. Encrypt sensitive columns
4. Create comprehensive audit logging
5. Design SQL injection prevention

### Reflection Questions
- How do you balance security with usability?
- What compliance requirements apply to your data?
- When should you use encryption vs access control?

## Next Week Preview
Week 22 will cover performance tuning and monitoring, exploring query optimization, index strategies, and database monitoring.

## Additional Resources
- [OWASP Top 10 for Databases](https://owasp.org/www-project-top-ten/)
- [PostgreSQL Security Checklist](https://www.postgresql.org/support/security/)
- [Database Encryption Best Practices](https://cheatsheetseries.owasp.org/cheatsheets/Cryptographic_Storage_Cheat_Sheet.html)

## FAQ
**Q: Should I encrypt all data or just sensitive fields?**
A: Encrypt sensitive PII, financial data, and credentials. Consider performance impact and compliance requirements.

**Q: How do I choose between row-level and column-level security?**
A: Use row-level security for access isolation, column-level for hiding specific sensitive fields. Combine both when needed.

**Q: What's the best way to manage encryption keys?**
A: Use a dedicated Key Management Service (KMS), rotate keys regularly, and never store keys with encrypted data.

**Q: How long should I retain audit logs?**
A: Follow compliance requirements (typically 1-7 years). Balance storage costs with regulatory and security needs.
