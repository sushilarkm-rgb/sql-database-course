# ⚡ SQL Cheat Sheet

One-page quick reference for the Full SQL Database Course by **Sushil Khadka (Mount Ark)** — Varkonex 🇳🇵

---

## Databases & Tables

```sql
CREATE DATABASE sql_course;
USE sql_course;                 -- MySQL (PostgreSQL: connect with \c)
SHOW DATABASES;                 -- MySQL
SHOW TABLES;                    -- MySQL (PostgreSQL: \dt)
DESCRIBE users;                 -- MySQL (PostgreSQL: \d users)
DROP DATABASE sql_course;       -- ⚠️ deletes everything
DROP TABLE users;               -- ⚠️ deletes table + data
TRUNCATE TABLE users;           -- deletes all rows, keeps table
```

```sql
CREATE TABLE users (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,   -- PostgreSQL: GENERATED ALWAYS AS IDENTITY
    name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    country VARCHAR(60) DEFAULT 'Nepal',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

ALTER TABLE users ADD COLUMN phone VARCHAR(20);
ALTER TABLE users DROP COLUMN phone;
RENAME TABLE users TO customers;
```

## Data Types

| Type | Use |
|---|---|
| `INT` / `BIGINT` | Whole numbers / IDs |
| `DECIMAL(10,2)` | Money (exact) |
| `VARCHAR(n)` / `TEXT` | Short / long text |
| `DATE` / `TIMESTAMP` | Date / date+time |
| `BOOLEAN` | True/false |
| `JSON` | Flexible data |

## INSERT / UPDATE / DELETE

```sql
INSERT INTO users (name, email) VALUES ('Sushil', 'sushil@example.com');

INSERT INTO users (name, email) VALUES
    ('Aisha', 'aisha@example.com'),
    ('John', 'john@example.com');

UPDATE users SET country = 'Canada' WHERE id = 3;   -- ⚠️ always WHERE
DELETE FROM users WHERE id = 4;                     -- ⚠️ always WHERE
```

## SELECT & Filtering

```sql
SELECT id, name, email FROM users;
SELECT DISTINCT country FROM users;
SELECT name AS customer, price * 0.9 AS sale_price FROM products;

SELECT * FROM products WHERE price > 1000;
SELECT * FROM products WHERE price BETWEEN 500 AND 5000;
SELECT * FROM users WHERE country IN ('Nepal', 'India');
SELECT * FROM orders WHERE status NOT IN ('cancelled');
SELECT * FROM users WHERE name LIKE 'S%';        -- starts with S
SELECT * FROM users WHERE email LIKE '%@gmail.com';
SELECT * FROM users WHERE phone IS NULL;
SELECT * FROM users WHERE phone IS NOT NULL;
SELECT * FROM products WHERE category = 'Electronics' AND stock > 0;
SELECT * FROM users WHERE country = 'Nepal' OR country = 'India';
```

Operators: `=` `<>` `!=` `>` `<` `>=` `<=` `AND` `OR` `NOT`

## Sorting & Pagination

```sql
SELECT * FROM products ORDER BY price DESC;
SELECT * FROM users ORDER BY country ASC, name ASC;
SELECT * FROM products ORDER BY price DESC LIMIT 5;
SELECT * FROM products ORDER BY id LIMIT 10 OFFSET 20;  -- page 3, size 10
-- Keyset pagination (fast):
SELECT * FROM orders WHERE id > 500 ORDER BY id LIMIT 20;
```

## Joins

```sql
-- INNER: matches only
SELECT o.id, u.name
FROM orders o
JOIN users u ON u.id = o.user_id;

-- LEFT: keep all left rows
SELECT u.name, o.id
FROM users u
LEFT JOIN orders o ON o.user_id = u.id;

-- No match pattern
SELECT u.name FROM users u
LEFT JOIN orders o ON o.user_id = u.id
WHERE o.id IS NULL;

-- Multi-table
SELECT o.id, u.name, p.name, oi.quantity
FROM orders o
JOIN users u ON u.id = o.user_id
JOIN order_items oi ON oi.order_id = o.id
JOIN products p ON p.id = oi.product_id;

-- SELF join
SELECT e.name AS employee, m.name AS manager
FROM employees e
LEFT JOIN employees m ON m.id = e.manager_id;
```

## Aggregation

```sql
SELECT COUNT(*), COUNT(phone), COUNT(DISTINCT user_id) FROM users;
SELECT SUM(price), AVG(price), MIN(price), MAX(price) FROM products;

SELECT status, COUNT(*) AS n
FROM orders
GROUP BY status;

SELECT country, COUNT(*) AS n
FROM users
GROUP BY country
HAVING n > 10
ORDER BY n DESC;
```

`WHERE` filters rows before grouping. `HAVING` filters groups after.

## CASE & Functions

```sql
SELECT name,
    CASE WHEN stock = 0 THEN 'Out'
         WHEN stock < 10 THEN 'Low'
         ELSE 'In stock' END AS status
FROM products;

-- Conditional aggregation
SELECT SUM(CASE WHEN status = 'paid' THEN 1 ELSE 0 END) AS paid
FROM orders;

SELECT UPPER(name), LOWER(email), LENGTH(name) FROM users;
SELECT CONCAT(name, ' (', country, ')') FROM users;
SELECT ROUND(AVG(price), 2) FROM products;
SELECT COALESCE(phone, 'No phone') FROM users;
SELECT NOW(), CURDATE();                       -- MySQL
SELECT YEAR(created_at), MONTH(created_at) FROM orders;
SELECT * FROM orders WHERE created_at >= NOW() - INTERVAL 30 DAY;
```

## Subqueries, EXISTS, CTEs

```sql
SELECT * FROM products
WHERE price > (SELECT AVG(price) FROM products);

SELECT name FROM users
WHERE id IN (SELECT user_id FROM orders);

SELECT u.name FROM users u
WHERE EXISTS (SELECT 1 FROM orders o WHERE o.user_id = u.id);

SELECT u.name FROM users u
WHERE NOT EXISTS (SELECT 1 FROM orders o WHERE o.user_id = u.id);

WITH totals AS (
    SELECT user_id, COUNT(*) AS n FROM orders GROUP BY user_id
)
SELECT * FROM totals WHERE n > 3;

WITH RECURSIVE numbers AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1 FROM numbers WHERE n < 10
)
SELECT * FROM numbers;
```

## Views & Set Operations

```sql
CREATE VIEW customer_spending AS
SELECT u.name, SUM(oi.quantity * oi.unit_price) AS total
FROM users u
JOIN orders o ON o.user_id = u.id
JOIN order_items oi ON oi.order_id = o.id
GROUP BY u.id, u.name;

DROP VIEW customer_spending;

SELECT name FROM users
UNION ALL               -- keep duplicates (fast); UNION removes them
SELECT name FROM products;
-- INTERSECT / EXCEPT: PostgreSQL & MySQL 8.0.31+
```

## Constraints

```sql
PRIMARY KEY
FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
UNIQUE
NOT NULL
CHECK (price >= 0)
DEFAULT 'Nepal'
```

## Indexes & Performance

```sql
CREATE INDEX idx_orders_user_id ON orders(user_id);
CREATE INDEX idx_orders_user_status ON orders(user_id, status);
DROP INDEX idx_orders_status ON orders;        -- MySQL
EXPLAIN SELECT * FROM orders WHERE user_id = 10;
-- PostgreSQL: EXPLAIN ANALYZE ...
```

Tips: index WHERE/JOIN/ORDER BY columns · no functions on indexed columns · `LIKE 'abc%'` fast, `LIKE '%abc%'` slow · avoid `SELECT *` · fix N+1 with JOIN.

## Window Functions

```sql
SELECT name, price,
    ROW_NUMBER() OVER (ORDER BY price DESC) AS rn,
    RANK() OVER (ORDER BY price DESC) AS rnk
FROM products;

-- Top 3 per category
WITH ranked AS (
    SELECT *, ROW_NUMBER() OVER (
        PARTITION BY category ORDER BY price DESC
    ) AS rn FROM products
)
SELECT * FROM ranked WHERE rn <= 3;

-- Running total / previous row
SUM(revenue) OVER (ORDER BY day) AS running_total
LAG(revenue) OVER (ORDER BY day) AS prev_day
```

## Transactions

```sql
START TRANSACTION;      -- PostgreSQL: BEGIN
UPDATE accounts SET balance = balance - 1000 WHERE id = 1;
UPDATE accounts SET balance = balance + 1000 WHERE id = 2;
COMMIT;                 -- or ROLLBACK to undo
```

## Procedures & Triggers (MySQL)

```sql
DELIMITER //
CREATE PROCEDURE GetOrders(IN p_user_id BIGINT)
BEGIN
    SELECT * FROM orders WHERE user_id = p_user_id;
END //
DELIMITER ;
CALL GetOrders(1);

DELIMITER //
CREATE TRIGGER trg_price AFTER UPDATE ON products
FOR EACH ROW
BEGIN
    IF OLD.price <> NEW.price THEN
        INSERT INTO price_history (product_id, old_price, new_price)
        VALUES (OLD.id, OLD.price, NEW.price);
    END IF;
END //
DELIMITER ;
```

## Security & Users

```python
# ✅ Always parameterized — never string-build SQL
cursor.execute("SELECT * FROM users WHERE email = %s", (email,))
```

```sql
CREATE USER 'shop_app'@'localhost' IDENTIFIED BY 'strong-password';
GRANT SELECT, INSERT, UPDATE, DELETE ON sql_course.* TO 'shop_app'@'localhost';
GRANT SELECT ON sql_course.* TO 'reporter'@'localhost';  -- read-only
FLUSH PRIVILEGES;
```

## Backup & Restore

```bash
mysqldump -u root -p sql_course > backup.sql     # MySQL backup
mysql -u root -p sql_course < backup.sql         # MySQL restore
pg_dump -U postgres sql_course > backup.sql      # PostgreSQL backup
psql -U postgres -d sql_course < backup.sql      # PostgreSQL restore
```

## Golden Rules

- 💰 Money = `DECIMAL`, 📅 dates = `DATE`/`TIMESTAMP`
- ⚠️ `UPDATE`/`DELETE` always with `WHERE`
- 🔑 Every table needs a primary key; relationships need foreign keys
- 📇 Index search columns; check slow queries with `EXPLAIN`
- 🔒 Parameterized queries always; hash passwords; least privilege
- 💾 Back up — and test the restore

— **Sushil Khadka (Mount Ark)**, Founder of **Varkonex** 🇳🇵
