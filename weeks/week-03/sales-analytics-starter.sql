-- Week 3 Project: Sales Analytics Dashboard
-- Build a comprehensive sales analytics system

-- Task 1: Create the database structure
CREATE DATABASE sales_analytics;

-- Customers table
CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    phone VARCHAR(20),
    address TEXT,
    city VARCHAR(50),
    state VARCHAR(50),
    zip_code VARCHAR(10),
    country VARCHAR(50) DEFAULT 'USA',
    date_of_birth DATE,
    registration_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT TRUE,
    customer_type VARCHAR(20) DEFAULT 'Regular' CHECK (customer_type IN ('Regular', 'Premium', 'VIP'))
);

-- Sales representatives table
CREATE TABLE sales_reps (
    rep_id SERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    hire_date DATE NOT NULL,
    territory VARCHAR(50),
    commission_rate DECIMAL(4,3) DEFAULT 0.05,
    is_active BOOLEAN DEFAULT TRUE
);

-- Orders table
CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    customer_id INTEGER REFERENCES customers(customer_id),
    rep_id INTEGER REFERENCES sales_reps(rep_id),
    order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ship_date TIMESTAMP,
    delivery_date TIMESTAMP,
    order_status VARCHAR(20) DEFAULT 'Pending' CHECK (order_status IN ('Pending', 'Processing', 'Shipped', 'Delivered', 'Cancelled')),
    payment_method VARCHAR(20) DEFAULT 'Credit Card' CHECK (payment_method IN ('Credit Card', 'PayPal', 'Bank Transfer', 'Cash')),
    shipping_cost DECIMAL(8,2) DEFAULT 0,
    tax_amount DECIMAL(8,2) DEFAULT 0,
    total_amount DECIMAL(10,2) NOT NULL,
    discount_amount DECIMAL(8,2) DEFAULT 0,
    notes TEXT
);

-- Order items table
CREATE TABLE order_items (
    order_item_id SERIAL PRIMARY KEY,
    order_id INTEGER REFERENCES orders(order_id),
    product_id INTEGER NOT NULL, -- Reference to products from week 2
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10,2) NOT NULL,
    discount_percent DECIMAL(5,2) DEFAULT 0,
    line_total DECIMAL(10,2) NOT NULL
);

-- Task 2: Insert sample data
-- Insert customers
INSERT INTO customers (first_name, last_name, email, phone, address, city, state, zip_code, date_of_birth, registration_date, customer_type) VALUES
('John', 'Smith', 'john.smith@email.com', '+1-555-0101', '123 Main St', 'New York', 'NY', '10001', '1985-03-15', '2023-01-15', 'Premium'),
('Emily', 'Johnson', 'emily.johnson@email.com', '+1-555-0102', '456 Oak Ave', 'Los Angeles', 'CA', '90001', '1990-07-22', '2023-02-20', 'Regular'),
('Michael', 'Brown', 'michael.brown@email.com', '+1-555-0103', '789 Pine St', 'Chicago', 'IL', '60601', '1988-11-08', '2023-03-10', 'VIP'),
('Sarah', 'Davis', 'sarah.davis@email.com', '+1-555-0104', '321 Elm St', 'Houston', 'TX', '77001', '1992-05-30', '2023-04-05', 'Regular'),
('David', 'Wilson', 'david.wilson@email.com', '+1-555-0105', '654 Maple Ave', 'Phoenix', 'AZ', '85001', '1987-09-12', '2023-05-18', 'Premium'),
('Lisa', 'Taylor', 'lisa.taylor@email.com', '+1-555-0106', '987 Cedar St', 'Philadelphia', 'PA', '19101', '1991-12-03', '2023-06-22', 'Regular'),
('James', 'Anderson', 'james.anderson@email.com', '+1-555-0107', '147 Birch St', 'San Antonio', 'TX', '78201', '1989-04-17', '2023-07-14', 'VIP'),
('Jessica', 'Thomas', 'jessica.thomas@email.com', '+1-555-0108', '258 Spruce Ave', 'San Diego', 'CA', '92101', '1993-08-25', '2023-08-09', 'Regular'),
('Robert', 'Jackson', 'robert.jackson@email.com', '+1-555-0109', '369 Fir St', 'Dallas', 'TX', '75201', '1986-01-19', '2023-09-12', 'Premium'),
('Amanda', 'White', 'amanda.white@email.com', '+1-555-0110', '741 Ash Ave', 'San Jose', 'CA', '95101', '1994-06-07', '2023-10-25', 'Regular');

-- Insert sales representatives
INSERT INTO sales_reps (first_name, last_name, email, hire_date, territory, commission_rate) VALUES
('Mark', 'Johnson', 'mark.johnson@company.com', '2022-01-15', 'Northeast', 0.06),
('Jennifer', 'Davis', 'jennifer.davis@company.com', '2022-03-20', 'West Coast', 0.055),
('Chris', 'Wilson', 'chris.wilson@company.com', '2022-06-10', 'Southeast', 0.05),
('Michelle', 'Brown', 'michelle.brown@company.com', '2022-09-05', 'Midwest', 0.058),
('Kevin', 'Taylor', 'kevin.taylor@company.com', '2023-01-20', 'Southwest', 0.052);

-- Insert orders
INSERT INTO orders (customer_id, rep_id, order_date, ship_date, delivery_date, order_status, payment_method, shipping_cost, tax_amount, total_amount, discount_amount) VALUES
(1, 1, '2024-01-15 10:30:00', '2024-01-16 14:00:00', '2024-01-18 16:30:00', 'Delivered', 'Credit Card', 15.99, 89.75, 1144.73, 50.00),
(2, 2, '2024-01-20 14:15:00', '2024-01-21 09:30:00', '2024-01-23 11:45:00', 'Delivered', 'PayPal', 12.50, 67.20, 881.70, 0.00),
(3, 1, '2024-02-05 09:45:00', '2024-02-06 13:20:00', '2024-02-08 15:00:00', 'Delivered', 'Credit Card', 25.00, 156.80, 1993.80, 100.00),
(4, 3, '2024-02-12 16:20:00', '2024-02-13 10:15:00', '2024-02-15 12:30:00', 'Delivered', 'Bank Transfer', 8.75, 34.60, 451.35, 0.00),
(5, 2, '2024-02-28 11:00:00', '2024-03-01 14:45:00', '2024-03-03 16:20:00', 'Delivered', 'Credit Card', 18.50, 98.40, 1279.90, 75.00),
(6, 4, '2024-03-10 13:30:00', '2024-03-11 09:00:00', '2024-03-13 14:15:00', 'Delivered', 'PayPal', 10.00, 45.60, 595.60, 0.00),
(7, 1, '2024-03-25 15:45:00', '2024-03-26 11:30:00', '2024-03-28 13:45:00', 'Delivered', 'Credit Card', 30.00, 189.75, 2406.75, 150.00),
(8, 5, '2024-04-08 10:15:00', '2024-04-09 16:00:00', '2024-04-11 17:30:00', 'Delivered', 'Credit Card', 14.25, 78.90, 1026.15, 25.00),
(9, 2, '2024-04-22 12:00:00', '2024-04-23 08:30:00', '2024-04-25 10:45:00', 'Delivered', 'PayPal', 20.00, 134.80, 1752.80, 0.00),
(10, 3, '2024-05-15 14:30:00', '2024-05-16 12:15:00', '2024-05-18 14:00:00', 'Delivered', 'Credit Card', 16.75, 89.25, 1163.00, 50.00),
(1, 4, '2024-05-28 09:20:00', '2024-05-29 15:45:00', '2024-05-31 11:30:00', 'Delivered', 'Bank Transfer', 22.50, 167.40, 2177.90, 0.00),
(3, 1, '2024-06-12 16:45:00', '2024-06-13 10:00:00', '2024-06-15 12:15:00', 'Delivered', 'Credit Card', 28.00, 178.60, 2322.60, 120.00);

-- Insert order items
INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount_percent, line_total) VALUES
-- Order 1
(1, 1, 1, 1499.99, 0.00, 1499.99),
(1, 2, 2, 89.99, 10.00, 161.98),
-- Order 2
(2, 3, 1, 999.99, 0.00, 999.99),
(2, 4, 1, 129.99, 0.00, 129.99),
-- Order 3
(3, 1, 1, 1499.99, 0.00, 1499.99),
(3, 5, 1, 299.99, 0.00, 299.99),
(3, 2, 3, 89.99, 15.00, 229.47),
-- Order 4
(4, 4, 2, 129.99, 0.00, 259.98),
(4, 2, 1, 89.99, 5.00, 85.49),
-- Order 5
(5, 3, 1, 999.99, 0.00, 999.99),
(5, 5, 1, 299.99, 0.00, 299.99),
-- Order 6
(6, 2, 4, 89.99, 8.00, 331.16),
(6, 4, 1, 129.99, 0.00, 129.99),
-- Order 7
(7, 1, 2, 1499.99, 5.00, 2849.98),
-- Order 8
(8, 3, 1, 999.99, 0.00, 999.99),
(8, 2, 1, 89.99, 0.00, 89.99),
-- Order 9
(9, 1, 1, 1499.99, 0.00, 1499.99),
(9, 4, 1, 129.99, 0.00, 129.99),
-- Order 10
(10, 5, 2, 299.99, 0.00, 599.98),
(10, 2, 3, 89.99, 10.00, 242.97),
-- Order 11
(11, 1, 1, 1499.99, 0.00, 1499.99),
(11, 3, 1, 999.99, 0.00, 999.99),
-- Order 12
(12, 1, 1, 1499.99, 0.00, 1499.99),
(12, 5, 3, 299.99, 5.00, 854.97);

-- Task 3: Practice Queries
-- Write queries to answer these questions:

-- 1. Find the total number of orders by month
-- YOUR CODE HERE:


-- 2. List customers who have placed more than 2 orders
-- YOUR CODE HERE:


-- 3. Calculate the average order value by customer type
-- YOUR CODE HERE:


-- 4. Find the top 5 best-selling products by quantity
-- YOUR CODE HERE:


-- 5. List sales reps with their total sales amount
-- YOUR CODE HERE:


-- 6. Find customers who haven't placed any orders in the last 30 days
-- YOUR CODE HERE:


-- 7. Calculate monthly revenue growth
-- YOUR CODE HERE:


-- 8. Find the most popular payment method by order count
-- YOUR CODE HERE:


-- Advanced Analytics Queries:
-- 9. Customer segmentation: Find customers by purchase frequency
-- YOUR CODE HERE:


-- 10. Calculate the lifetime value of each customer
-- YOUR CODE HERE:


-- 11. Find products with declining sales (comparing last 2 months)
-- YOUR CODE HERE:


-- 12. Identify the most profitable sales rep by commission earned
-- YOUR CODE HERE:


-- 13. Calculate the average days between order and delivery
-- YOUR CODE HERE:


-- 14. Find customers with the highest discount percentages
-- YOUR CODE HERE:


-- 15. Create a sales performance report by territory
-- YOUR CODE HERE:


-- Bonus Challenges:
-- 16. Find customers who buy premium products vs regular products
-- YOUR CODE HERE:


-- 17. Calculate the conversion rate from orders to delivered orders
-- YOUR CODE HERE:


-- 18. Find the seasonal trends in sales (by quarter)
-- YOUR CODE HERE:


-- 19. Identify customers at risk of churning (no orders in 60+ days)
-- YOUR CODE HERE:


-- 20. Create a cohort analysis of customers by registration month
-- YOUR CODE HERE: