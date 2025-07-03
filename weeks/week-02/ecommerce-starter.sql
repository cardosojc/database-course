-- Week 2 Project: E-commerce Product Catalog
-- Build a comprehensive product catalog system

-- Task 1: Create the database structure
CREATE DATABASE ecommerce_catalog;

-- Categories table
CREATE TABLE categories (
    category_id SERIAL PRIMARY KEY,
    category_name VARCHAR(50) NOT NULL UNIQUE,
    description TEXT,
    parent_category_id INTEGER REFERENCES categories(category_id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT TRUE
);

-- Suppliers table
CREATE TABLE suppliers (
    supplier_id SERIAL PRIMARY KEY,
    company_name VARCHAR(100) NOT NULL,
    contact_name VARCHAR(100),
    email VARCHAR(100),
    phone VARCHAR(20),
    address TEXT,
    country VARCHAR(50),
    rating DECIMAL(3,2) CHECK (rating >= 0 AND rating <= 5),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Products table
CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    sku VARCHAR(50) UNIQUE NOT NULL,
    description TEXT,
    category_id INTEGER REFERENCES categories(category_id),
    supplier_id INTEGER REFERENCES suppliers(supplier_id),
    price DECIMAL(10,2) NOT NULL CHECK (price >= 0),
    cost DECIMAL(10,2) CHECK (cost >= 0),
    weight DECIMAL(8,3),
    dimensions JSON,
    color VARCHAR(30),
    material VARCHAR(50),
    brand VARCHAR(50),
    model VARCHAR(50),
    warranty_months INTEGER DEFAULT 12,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Inventory table
CREATE TABLE inventory (
    inventory_id SERIAL PRIMARY KEY,
    product_id INTEGER REFERENCES products(product_id),
    quantity_in_stock INTEGER NOT NULL DEFAULT 0,
    quantity_reserved INTEGER NOT NULL DEFAULT 0,
    reorder_level INTEGER DEFAULT 10,
    reorder_quantity INTEGER DEFAULT 50,
    last_restocked TIMESTAMP,
    warehouse_location VARCHAR(20)
);

-- Product reviews table
CREATE TABLE product_reviews (
    review_id SERIAL PRIMARY KEY,
    product_id INTEGER REFERENCES products(product_id),
    customer_name VARCHAR(100),
    rating INTEGER CHECK (rating >= 1 AND rating <= 5),
    review_text TEXT,
    review_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_verified BOOLEAN DEFAULT FALSE
);

-- Task 2: Insert sample data
-- Insert categories
INSERT INTO categories (category_name, description, parent_category_id) VALUES
('Electronics', 'Electronic devices and accessories', NULL),
('Computers', 'Desktop and laptop computers', 1),
('Smartphones', 'Mobile phones and accessories', 1),
('Accessories', 'Computer and phone accessories', 1),
('Home & Garden', 'Home and garden products', NULL),
('Furniture', 'Indoor and outdoor furniture', 5),
('Books', 'Physical and digital books', NULL),
('Fiction', 'Fiction books', 7),
('Non-Fiction', 'Non-fiction books', 7);

-- Insert suppliers
INSERT INTO suppliers (company_name, contact_name, email, phone, address, country, rating) VALUES
('TechCorp Inc.', 'John Smith', 'john@techcorp.com', '+1-555-0101', '123 Tech Ave, Silicon Valley', 'USA', 4.5),
('Global Electronics', 'Maria Garcia', 'maria@globalelec.com', '+1-555-0102', '456 Electronics Blvd, Austin', 'USA', 4.2),
('Asian Imports Ltd.', 'Li Wei', 'li@asianimports.com', '+86-555-0103', '789 Import Street, Shanghai', 'China', 3.8),
('European Goods', 'Klaus Mueller', 'klaus@europeangoods.de', '+49-555-0104', '321 Export Lane, Berlin', 'Germany', 4.7),
('Book Publishers Co.', 'Sarah Johnson', 'sarah@bookpub.com', '+1-555-0105', '654 Reading Road, New York', 'USA', 4.0);

-- Insert products
INSERT INTO products (product_name, sku, description, category_id, supplier_id, price, cost, weight, dimensions, color, brand, model, warranty_months) VALUES
('Gaming Laptop Pro', 'GLAP-2024-001', 'High-performance gaming laptop with RTX graphics', 2, 1, 1499.99, 1200.00, 2.8, '{"width": 35.5, "height": 24.5, "depth": 2.3}', 'Black', 'TechCorp', 'GLP-2024', 24),
('Wireless Mouse Elite', 'WMOU-2024-002', 'Ergonomic wireless mouse with RGB lighting', 4, 1, 89.99, 45.00, 0.12, '{"width": 12.8, "height": 8.2, "depth": 4.1}', 'Black', 'TechCorp', 'WME-RGB', 12),
('Smartphone X Pro', 'SPHO-2024-003', 'Latest flagship smartphone with 5G', 3, 2, 999.99, 750.00, 0.19, '{"width": 7.1, "height": 15.8, "depth": 0.8}', 'Space Gray', 'GlobalTech', 'X-Pro-5G', 12),
('Mechanical Keyboard', 'MKBD-2024-004', 'RGB mechanical keyboard with blue switches', 4, 3, 129.99, 80.00, 1.1, '{"width": 44.0, "height": 13.5, "depth": 3.5}', 'White', 'KeyMaster', 'MK-Blue', 24),
('Office Chair Deluxe', 'OCHA-2024-005', 'Ergonomic office chair with lumbar support', 6, 4, 299.99, 180.00, 18.5, '{"width": 65, "height": 110, "depth": 65}', 'Gray', 'ComfortSeat', 'Deluxe-Ergo', 60);

-- Insert inventory
INSERT INTO inventory (product_id, quantity_in_stock, quantity_reserved, reorder_level, reorder_quantity, warehouse_location) VALUES
(1, 25, 5, 10, 20, 'A1-001'),
(2, 150, 10, 50, 100, 'A1-002'),
(3, 75, 15, 25, 50, 'A2-001'),
(4, 200, 20, 75, 150, 'A1-003'),
(5, 12, 2, 5, 10, 'B1-001');

-- Insert product reviews
INSERT INTO product_reviews (product_id, customer_name, rating, review_text, is_verified) VALUES
(1, 'Alex Thompson', 5, 'Amazing gaming laptop! Runs all games smoothly.', TRUE),
(1, 'Jamie Wilson', 4, 'Great performance but a bit heavy to carry around.', TRUE),
(2, 'Chris Brown', 5, 'Best wireless mouse I have ever used. RGB looks fantastic!', TRUE),
(3, 'Taylor Davis', 4, 'Excellent phone with great camera quality.', TRUE),
(4, 'Morgan Lee', 5, 'Perfect mechanical keyboard for programming.', TRUE),
(5, 'Casey Johnson', 3, 'Comfortable chair but assembly was difficult.', FALSE);

-- Task 3: Practice Queries
-- Write queries to answer these questions:

-- 1. List all products with their category names
-- YOUR CODE HERE:


-- 2. Find products with price between $100 and $500
-- YOUR CODE HERE:


-- 3. Count products by category
-- YOUR CODE HERE:


-- 4. Find the most expensive product in each category
-- YOUR CODE HERE:


-- 5. List products that are low in stock (quantity < reorder_level)
-- YOUR CODE HERE:


-- 6. Calculate the average rating for each product
-- YOUR CODE HERE:


-- 7. Find suppliers with rating above 4.0
-- YOUR CODE HERE:


-- 8. List products created in the last 30 days
-- YOUR CODE HERE:


-- Advanced Queries:
-- 9. Find the profit margin for each product (price - cost)
-- YOUR CODE HERE:


-- 10. List products with their total inventory value (price * quantity_in_stock)
-- YOUR CODE HERE:


-- 11. Find categories with no products
-- YOUR CODE HERE:


-- 12. Calculate the average price by supplier
-- YOUR CODE HERE:


-- 13. Find products with dimensions width > 30cm
-- YOUR CODE HERE:


-- 14. List the top 3 most reviewed products
-- YOUR CODE HERE:


-- 15. Find products that need restocking (quantity_in_stock <= reorder_level)
-- YOUR CODE HERE: