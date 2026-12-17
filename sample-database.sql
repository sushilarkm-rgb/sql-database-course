-- ============================================================
-- Full SQL Database Course — Sample Database (MySQL)
-- By Sushil Khadka (Mount Ark), Founder of Varkonex, Nepal
--
-- How to import:
--   mysql -u root -p < sample-database.sql
-- Or inside MySQL:
--   SOURCE sample-database.sql;
--
-- This creates the database "sql_course" with an online shop:
--   users, products, orders, order_items + sample data.
-- Safe to re-run: it drops and recreates the sample tables.
-- ============================================================

CREATE DATABASE IF NOT EXISTS sql_course;
USE sql_course;

-- Drop in reverse dependency order so re-running works
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS users;

-- ------------------------------------------------------------
-- users: customers of the shop
-- ------------------------------------------------------------
CREATE TABLE users (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    phone VARCHAR(20),
    country VARCHAR(60) NOT NULL DEFAULT 'Nepal',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ------------------------------------------------------------
-- products: items for sale (prices in NPR)
-- ------------------------------------------------------------
CREATE TABLE products (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(150) NOT NULL,
    description TEXT,
    category VARCHAR(60) NOT NULL DEFAULT 'General',
    price DECIMAL(10, 2) NOT NULL CHECK (price >= 0),
    stock INT NOT NULL DEFAULT 0 CHECK (stock >= 0),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ------------------------------------------------------------
-- orders: one row per order, belongs to a user
-- ------------------------------------------------------------
CREATE TABLE orders (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    user_id BIGINT NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending', 'paid', 'shipped', 'delivered', 'cancelled')),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id)
);

-- ------------------------------------------------------------
-- order_items: products inside each order (junction table)
-- unit_price = price charged at order time (history)
-- ------------------------------------------------------------
CREATE TABLE order_items (
    order_id BIGINT NOT NULL,
    product_id BIGINT NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10, 2) NOT NULL CHECK (unit_price >= 0),
    PRIMARY KEY (order_id, product_id),
    FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(id)
);

-- Helpful indexes for practice queries
CREATE INDEX idx_orders_user_id ON orders(user_id);
CREATE INDEX idx_orders_status ON orders(status);
CREATE INDEX idx_products_category ON products(category);

-- ============================================================
-- Sample data
-- ============================================================

INSERT INTO users (id, name, email, phone, country, created_at) VALUES
    (1,  'Sushil Khadka', 'sushil@example.com',  '9800000001', 'Nepal', '2026-01-05 10:00:00'),
    (2,  'Aisha Sharma',  'aisha@example.com',   '9800000002', 'Nepal', '2026-01-12 11:30:00'),
    (3,  'John Smith',    'john@example.com',    NULL,         'USA',   '2026-02-03 09:15:00'),
    (4,  'Priya Patel',   'priya@example.com',   '9800000004', 'India', '2026-02-20 14:45:00'),
    (5,  'Mount Ark',     'mountark@example.com','9800000005', 'Nepal', '2026-03-01 08:00:00'),
    (6,  'Sara Khan',     'sara@example.com',    NULL,         'Nepal', '2026-03-15 16:20:00'),
    (7,  'David Lee',     'david@example.com',   '9800000007', 'USA',   '2026-04-02 12:00:00'),
    (8,  'Anita Gurung',  'anita@example.com',   '9800000008', 'Nepal', '2026-04-18 10:40:00'),
    (9,  'Rahul Verma',   'rahul@example.com',   NULL,         'India', '2026-05-06 13:25:00'),
    (10, 'Emma Wilson',   'emma@example.com',    '9800000010', 'UK',    '2026-05-21 15:50:00');
-- Note: users 6, 9, 10 have no orders (useful for LEFT JOIN practice)

INSERT INTO products (id, name, description, category, price, stock) VALUES
    (1,  'Laptop Pro 14',      '14-inch laptop, 16GB RAM, 512GB SSD', 'Electronics', 125000.00, 12),
    (2,  'Wireless Mouse',     'Ergonomic wireless mouse',            'Accessories',   1800.00, 60),
    (3,  'Mechanical Keyboard','RGB mechanical keyboard',             'Accessories',   6500.00, 35),
    (4,  'Smartphone X',       '6.5-inch display, 128GB storage',     'Electronics',  45000.00, 25),
    (5,  'USB-C Cable',        'Fast-charging USB-C cable, 1m',       'Accessories',    600.00, 200),
    (6,  'Noise-Cancel Headphones', 'Over-ear Bluetooth headphones',  'Electronics',  15000.00, 18),
    (7,  'Office Chair',       'Adjustable ergonomic chair',          'Furniture',    22000.00, 8),
    (8,  'Standing Desk',      'Electric height-adjustable desk',     'Furniture',    55000.00, 4),
    (9,  'SQL Course Book',    'Learn SQL step by step',              'Books',         1200.00, 80),
    (10, 'Python Guide Book',  'Python for beginners to advanced',    'Books',         1500.00, 0),
    (11, 'Monitor 27 inch',    '27-inch 4K IPS monitor',              'Electronics',  42000.00, 10),
    (12, 'Webcam HD',          '1080p webcam with microphone',        'Electronics',   5500.00, 3);
-- Note: product 10 is out of stock; product 12 has low stock

INSERT INTO orders (id, user_id, status, created_at) VALUES
    (1,  1, 'delivered', '2026-06-01 10:00:00'),
    (2,  1, 'paid',      '2026-07-10 12:30:00'),
    (3,  2, 'delivered', '2026-07-15 09:00:00'),
    (4,  3, 'shipped',   '2026-08-02 14:00:00'),
    (5,  4, 'paid',      '2026-08-20 11:15:00'),
    (6,  5, 'delivered', '2026-09-05 16:45:00'),
    (7,  2, 'pending',   '2026-09-18 10:20:00'),
    (8,  7, 'cancelled', '2026-10-01 13:00:00'),
    (9,  8, 'paid',      '2026-10-12 15:30:00'),
    (10, 1, 'shipped',   '2026-11-03 09:40:00'),
    (11, 4, 'delivered', '2026-11-20 17:10:00'),
    (12, 5, 'paid',      '2026-12-01 10:05:00'),
    (13, 8, 'pending',   '2026-12-10 12:00:00'),
    (14, 3, 'paid',      '2026-12-15 14:25:00');

INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES
    (1,  1, 1, 125000.00),
    (1,  2, 1,   1800.00),
    (2,  9, 2,   1200.00),
    (2,  5, 3,    600.00),
    (3,  4, 1,  45000.00),
    (3,  6, 1,  15000.00),
    (4,  11, 2, 42000.00),
    (5,  3, 1,   6500.00),
    (5,  2, 2,   1800.00),
    (6,  8, 1,  55000.00),
    (6,  7, 1,  22000.00),
    (7,  9, 1,   1200.00),
    (8,  12, 1,  5500.00),
    (9,  4, 1,  45000.00),
    (9,  5, 2,    600.00),
    (10, 6, 1,  15000.00),
    (10, 3, 1,   6500.00),
    (11, 1, 1, 120000.00),  -- bought on discount (history price differs)
    (12, 2, 4,   1800.00),
    (12, 9, 1,   1200.00),
    (13, 7, 2,  22000.00),
    (14, 12, 2,  5500.00),
    (14, 5, 5,    600.00);
-- Note: product 10 (Python Guide Book) was never ordered
--       (useful for "never sold" LEFT JOIN practice)

-- ============================================================
-- Quick check queries (uncomment to run)
-- ============================================================
-- SHOW TABLES;
-- SELECT COUNT(*) AS users_count FROM users;
-- SELECT COUNT(*) AS products_count FROM products;
-- SELECT COUNT(*) AS orders_count FROM orders;
-- SELECT * FROM users;
-- SELECT * FROM products ORDER BY price DESC;
