# Week 6: Views, Stored Procedures, and Triggers

## Learning Objectives
By the end of this week, you will:
- Create and manage database views
- Write stored procedures and functions
- Implement triggers for automated database actions
- Understand database programming concepts
- Use control structures in SQL
- Handle exceptions and errors
- Create user-defined functions

## Learning Materials

### 📖 Reading Materials
1. **Views**
   - [PostgreSQL Views](https://www.postgresql.org/docs/current/sql-createview.html)
   - [Materialized Views](https://www.postgresql.org/docs/current/sql-creatematerializedview.html)

2. **Stored Procedures and Functions**
   - [PL/pgSQL Functions](https://www.postgresql.org/docs/current/plpgsql.html)
   - [SQL Functions](https://www.postgresql.org/docs/current/sql-createfunction.html)

3. **Triggers**
   - [PostgreSQL Triggers](https://www.postgresql.org/docs/current/sql-createtrigger.html)
   - [Trigger Functions](https://www.postgresql.org/docs/current/plpgsql-trigger.html)

### 🎥 Video Resources
- [SQL Views Explained](https://www.youtube.com/watch?v=9R3i2R7CdVg)
- [PostgreSQL Functions and Procedures](https://www.youtube.com/watch?v=YFJQZmrMQqE)

## Hands-on Exercises

### Exercise 1: Views
```sql
-- Simple view
CREATE VIEW customer_orders AS
SELECT 
    c.customer_id,
    c.first_name,
    c.last_name,
    c.email,
    COUNT(o.order_id) as total_orders,
    SUM(o.total_amount) as total_spent,
    AVG(o.total_amount) as avg_order_value,
    MAX(o.order_date) as last_order_date
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name, c.email;

-- Using the view
SELECT * FROM customer_orders 
WHERE total_orders > 2
ORDER BY total_spent DESC;

-- Complex view with multiple tables
CREATE VIEW product_performance AS
SELECT 
    p.product_id,
    p.product_name,
    p.price,
    cat.category_name,
    COUNT(oi.order_item_id) as times_ordered,
    SUM(oi.quantity) as total_quantity_sold,
    SUM(oi.line_total) as total_revenue,
    AVG(oi.unit_price) as avg_selling_price,
    (p.price - AVG(oi.unit_price)) as avg_discount_amount
FROM products p
JOIN categories cat ON p.category_id = cat.category_id
LEFT JOIN order_items oi ON p.product_id = oi.product_id
GROUP BY p.product_id, p.product_name, p.price, cat.category_name;

-- Materialized view for performance
CREATE MATERIALIZED VIEW monthly_sales_summary AS
SELECT 
    DATE_TRUNC('month', order_date) as month,
    COUNT(*) as order_count,
    SUM(total_amount) as total_sales,
    AVG(total_amount) as avg_order_value,
    COUNT(DISTINCT customer_id) as unique_customers
FROM orders
GROUP BY DATE_TRUNC('month', order_date)
ORDER BY month;

-- Refresh materialized view
REFRESH MATERIALIZED VIEW monthly_sales_summary;

-- Updatable view
CREATE VIEW active_customers AS
SELECT customer_id, first_name, last_name, email, phone
FROM customers
WHERE is_active = true;

-- Update through view
UPDATE active_customers 
SET phone = '+1-555-9999' 
WHERE customer_id = 1;
```

### Exercise 2: Stored Functions
```sql
-- Simple function
CREATE OR REPLACE FUNCTION get_customer_order_count(customer_id_param INTEGER)
RETURNS INTEGER AS $$
BEGIN
    RETURN (
        SELECT COUNT(*)
        FROM orders
        WHERE customer_id = customer_id_param
    );
END;
$$ LANGUAGE plpgsql;

-- Usage
SELECT first_name, last_name, get_customer_order_count(customer_id) as order_count
FROM customers;

-- Function with control structures
CREATE OR REPLACE FUNCTION categorize_customer(customer_id_param INTEGER)
RETURNS VARCHAR(20) AS $$
DECLARE
    total_spent DECIMAL(10,2);
    order_count INTEGER;
BEGIN
    SELECT COALESCE(SUM(total_amount), 0), COUNT(*)
    INTO total_spent, order_count
    FROM orders
    WHERE customer_id = customer_id_param;
    
    IF total_spent >= 5000 THEN
        RETURN 'VIP';
    ELSIF total_spent >= 2000 THEN
        RETURN 'Premium';
    ELSIF order_count >= 3 THEN
        RETURN 'Regular';
    ELSE
        RETURN 'New';
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Function returning table
CREATE OR REPLACE FUNCTION get_top_customers(limit_param INTEGER DEFAULT 10)
RETURNS TABLE(
    customer_id INTEGER,
    full_name VARCHAR(100),
    total_spent DECIMAL(10,2),
    order_count BIGINT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) as full_name,
        COALESCE(SUM(o.total_amount), 0) as total_spent,
        COUNT(o.order_id) as order_count
    FROM customers c
    LEFT JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_id, c.first_name, c.last_name
    ORDER BY total_spent DESC
    LIMIT limit_param;
END;
$$ LANGUAGE plpgsql;

-- Usage
SELECT * FROM get_top_customers(5);
```

### Exercise 3: Stored Procedures
```sql
-- Stored procedure for order processing
CREATE OR REPLACE PROCEDURE process_order(
    customer_id_param INTEGER,
    product_items JSON
) AS $$
DECLARE
    new_order_id INTEGER;
    item JSON;
    total_amount DECIMAL(10,2) := 0;
BEGIN
    -- Create new order
    INSERT INTO orders (customer_id, order_date, order_status, total_amount)
    VALUES (customer_id_param, CURRENT_TIMESTAMP, 'Processing', 0)
    RETURNING order_id INTO new_order_id;
    
    -- Process each item
    FOR item IN SELECT * FROM json_array_elements(product_items)
    LOOP
        INSERT INTO order_items (order_id, product_id, quantity, unit_price, line_total)
        VALUES (
            new_order_id,
            (item->>'product_id')::INTEGER,
            (item->>'quantity')::INTEGER,
            (item->>'unit_price')::DECIMAL(10,2),
            (item->>'quantity')::INTEGER * (item->>'unit_price')::DECIMAL(10,2)
        );
        
        total_amount := total_amount + ((item->>'quantity')::INTEGER * (item->>'unit_price')::DECIMAL(10,2));
    END LOOP;
    
    -- Update order total
    UPDATE orders 
    SET total_amount = total_amount 
    WHERE order_id = new_order_id;
    
    RAISE NOTICE 'Order % created with total amount %', new_order_id, total_amount;
END;
$$ LANGUAGE plpgsql;

-- Usage
CALL process_order(1, '[{"product_id": 1, "quantity": 2, "unit_price": 999.99}, {"product_id": 2, "quantity": 1, "unit_price": 89.99}]');
```

### Exercise 4: Triggers
```sql
-- Audit trigger function
CREATE OR REPLACE FUNCTION audit_customer_changes()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO customer_audit (customer_id, action, changed_at, changed_by)
        VALUES (NEW.customer_id, 'INSERT', NOW(), USER);
        RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO customer_audit (customer_id, action, changed_at, changed_by, old_values, new_values)
        VALUES (NEW.customer_id, 'UPDATE', NOW(), USER, row_to_json(OLD), row_to_json(NEW));
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO customer_audit (customer_id, action, changed_at, changed_by, old_values)
        VALUES (OLD.customer_id, 'DELETE', NOW(), USER, row_to_json(OLD));
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Create audit table
CREATE TABLE customer_audit (
    audit_id SERIAL PRIMARY KEY,
    customer_id INTEGER,
    action VARCHAR(10),
    changed_at TIMESTAMP,
    changed_by VARCHAR(50),
    old_values JSON,
    new_values JSON
);

-- Create trigger
CREATE TRIGGER customer_audit_trigger
    AFTER INSERT OR UPDATE OR DELETE ON customers
    FOR EACH ROW
    EXECUTE FUNCTION audit_customer_changes();

-- Automatic timestamp trigger
CREATE OR REPLACE FUNCTION update_modified_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger for automatic timestamps
CREATE TRIGGER update_products_modtime
    BEFORE UPDATE ON products
    FOR EACH ROW
    EXECUTE FUNCTION update_modified_column();

-- Business logic trigger
CREATE OR REPLACE FUNCTION check_order_total()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.total_amount < 0 THEN
        RAISE EXCEPTION 'Order total cannot be negative';
    END IF;
    
    IF NEW.total_amount > 10000 THEN
        -- Flag for manual review
        NEW.order_status = 'Pending Review';
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER validate_order_total
    BEFORE INSERT OR UPDATE ON orders
    FOR EACH ROW
    EXECUTE FUNCTION check_order_total();
```

## Weekly Project: Database Management System

Build a comprehensive database management system with:

1. **Views**: Create reporting views for different business needs
2. **Functions**: Implement business logic functions
3. **Procedures**: Create data processing procedures
4. **Triggers**: Implement automated business rules

**Starter Code**: See `db-management-system-starter.sql`

## Advanced Concepts

### Exception Handling
```sql
CREATE OR REPLACE FUNCTION safe_divide(numerator DECIMAL, denominator DECIMAL)
RETURNS DECIMAL AS $$
BEGIN
    IF denominator = 0 THEN
        RAISE EXCEPTION 'Division by zero is not allowed';
    END IF;
    
    RETURN numerator / denominator;
EXCEPTION
    WHEN division_by_zero THEN
        RAISE NOTICE 'Division by zero attempted, returning NULL';
        RETURN NULL;
    WHEN others THEN
        RAISE NOTICE 'An unexpected error occurred: %', SQLERRM;
        RETURN NULL;
END;
$$ LANGUAGE plpgsql;
```

### Dynamic SQL
```sql
CREATE OR REPLACE FUNCTION get_table_stats(table_name TEXT)
RETURNS TABLE(row_count BIGINT, table_size TEXT) AS $$
DECLARE
    query TEXT;
BEGIN
    query := format('SELECT COUNT(*) FROM %I', table_name);
    EXECUTE query INTO row_count;
    
    query := format('SELECT pg_size_pretty(pg_total_relation_size(%L))', table_name);
    EXECUTE query INTO table_size;
    
    RETURN NEXT;
END;
$$ LANGUAGE plpgsql;
```

## Self-Assessment

### Quiz Questions
1. What's the difference between a view and a materialized view?
2. When would you use a stored procedure vs a function?
3. What are the different types of triggers?
4. How do you handle exceptions in PL/pgSQL?
5. What's the difference between BEFORE and AFTER triggers?

### Practical Exercises
1. Create a view that shows customer lifetime value
2. Write a function to calculate shipping costs based on weight and distance
3. Create a trigger to automatically update inventory levels
4. Build a procedure to generate monthly sales reports
5. Implement a function to validate credit card numbers

### Reflection Questions
- How do views improve database security and usability?
- What are the performance implications of triggers?
- When should you use stored procedures vs application logic?

## Next Week Preview
Week 7 will begin our journey into database internals, starting with database architecture and storage engines. We'll learn how databases store and manage data at a low level.

## Additional Resources
- [PostgreSQL PL/pgSQL Guide](https://www.postgresql.org/docs/current/plpgsql.html)
- [Database Views Best Practices](https://www.sqlshack.com/database-views-in-sql-server/)
- [Trigger Design Patterns](https://www.postgresql.org/docs/current/plpgsql-trigger.html)

## FAQ
**Q: Should I use views or CTEs?**
A: Use views for reusable queries accessed by multiple applications. Use CTEs for complex queries within a single statement.

**Q: How do triggers affect performance?**
A: Triggers add overhead to DML operations. Use them judiciously and keep them simple.

**Q: Can I update data through views?**
A: Simple views based on single tables are usually updatable. Complex views may require INSTEAD OF triggers.

**Q: What's the difference between functions and procedures?**
A: Functions return values and can be used in expressions. Procedures perform actions and are called with CALL.