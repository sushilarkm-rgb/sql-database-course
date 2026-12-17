# Lesson 08 — Advanced SQL

You now know how to design, query, and optimize. This lesson covers the advanced tools professionals use: window functions, transactions, stored procedures, triggers, security, and backups.

> **Goal:** By the end, you can rank data, protect multi-step changes, automate logic in the database, and keep data safe.

---

## 1. Window Functions

`GROUP BY` collapses rows into summaries. **Window functions** calculate across rows while keeping every row.

Syntax pattern:

```sql
FUNCTION(...) OVER (
    PARTITION BY grouping_column
    ORDER BY sorting_column
)
```

- `PARTITION BY` — restart the calculation for each group (optional)
- `ORDER BY` — order inside the window

### ROW_NUMBER, RANK, DENSE_RANK

```sql
SELECT
    name,
    price,
    ROW_NUMBER() OVER (ORDER BY price DESC) AS row_num,
    RANK() OVER (ORDER BY price DESC) AS price_rank,
    DENSE_RANK() OVER (ORDER BY price DESC) AS dense_rank
FROM products;
```

Difference with ties (prices 100, 100, 90):

| Function | Results |
|---|---|
| `ROW_NUMBER` | 1, 2, 3 (always unique) |
| `RANK` | 1, 1, 3 (skips after ties) |
| `DENSE_RANK` | 1, 1, 2 (no skips) |

### Top N Per Group (Classic Interview Question)

Top 3 most expensive products in each category:

```sql
WITH ranked AS (
    SELECT
        name, category, price,
        ROW_NUMBER() OVER (
            PARTITION BY category
            ORDER BY price DESC
        ) AS rn
    FROM products
)
SELECT name, category, price
FROM ranked
WHERE rn <= 3
ORDER BY category, price DESC;
```

### Running Totals

```sql
WITH daily_sales AS (
    SELECT DATE(created_at) AS day,
           SUM(oi.quantity * oi.unit_price) AS revenue
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.id
    WHERE o.status = 'paid'
    GROUP BY DATE(created_at)
)
SELECT
    day,
    revenue,
    SUM(revenue) OVER (ORDER BY day) AS running_total
FROM daily_sales
ORDER BY day;
```

### LAG and LEAD — Compare With Previous/Next Row

```sql
WITH monthly AS (
    SELECT YEAR(created_at) AS y, MONTH(created_at) AS m,
           COUNT(*) AS order_count
    FROM orders
    GROUP BY YEAR(created_at), MONTH(created_at)
)
SELECT
    y, m, order_count,
    LAG(order_count) OVER (ORDER BY y, m) AS prev_month,
    order_count - LAG(order_count) OVER (ORDER BY y, m) AS change_vs_prev
FROM monthly;
```

> **MySQL note:** Window functions need MySQL 8.0+. PostgreSQL has supported them for many years.

---

## 2. Transactions and ACID

A **transaction** groups statements into one unit: **all succeed or all fail**.

Classic example — transferring money:

```sql
START TRANSACTION;

UPDATE accounts SET balance = balance - 1000 WHERE id = 1;
UPDATE accounts SET balance = balance + 1000 WHERE id = 2;

COMMIT;
```

If anything fails before `COMMIT`, undo everything:

```sql
ROLLBACK;
```

### ACID Properties

| Property | Meaning |
|---|---|
| **A**tomicity | All or nothing |
| **C**onsistency | Rules/constraints stay valid |
| **I**solation | Concurrent transactions don't corrupt each other |
| **D**urability | Committed data survives crashes |

### Real Example: Placing an Order

Creating an order, adding items, and reducing stock must happen together:

```sql
START TRANSACTION;

INSERT INTO orders (user_id, status) VALUES (1, 'paid');
SET @order_id = LAST_INSERT_ID();

INSERT INTO order_items (order_id, product_id, quantity, unit_price)
VALUES (@order_id, 5, 2, 85000.00);

UPDATE products SET stock = stock - 2
WHERE id = 5 AND stock >= 2;

COMMIT;
```

If stock update affects 0 rows (not enough stock), your app should `ROLLBACK`.

### Transaction Tips

- ✅ Use transactions for payments, stock, balances — anything multi-step
- ✅ Keep them **short**. Long transactions hold locks and block others
- ⚠️ Deadlocks happen when two transactions wait for each other's locks. Databases detect and kill one; apps should retry
- **Isolation levels** (from weakest to strongest): `READ UNCOMMITTED`, `READ COMMITTED`, `REPEATABLE READ` (MySQL default), `SERIALIZABLE` (PostgreSQL default is `READ COMMITTED`)

> **PostgreSQL note:** `LAST_INSERT_ID()` becomes `INSERT ... RETURNING id`. `START TRANSACTION` can be written as `BEGIN`.

---

## 3. Stored Procedures

A **stored procedure** is saved SQL logic inside the database that you call by name.

```sql
DELIMITER //

CREATE PROCEDURE GetCustomerOrders(IN p_user_id BIGINT)
BEGIN
    SELECT o.id, o.status, o.created_at
    FROM orders o
    WHERE o.user_id = p_user_id
    ORDER BY o.created_at DESC;
END //

DELIMITER ;

CALL GetCustomerOrders(1);
```

With output logic:

```sql
DELIMITER //

CREATE PROCEDURE CustomerTotalSpent(
    IN p_user_id BIGINT,
    OUT p_total DECIMAL(12,2)
)
BEGIN
    SELECT COALESCE(SUM(oi.quantity * oi.unit_price), 0)
    INTO p_total
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.id
    WHERE o.user_id = p_user_id AND o.status = 'paid';
END //

DELIMITER ;

CALL CustomerTotalSpent(1, @total);
SELECT @total;
```

### When to Use Procedures

- ✅ Repeated complex database logic
- ✅ Controlled access: apps call procedures instead of touching tables
- ⚠️ Business logic hidden in the database can be hard to version/test. Many modern teams keep logic in app code instead. Know both sides.

> **PostgreSQL note:** Procedures use `CREATE PROCEDURE ... LANGUAGE plpgsql`, and functions (`CREATE FUNCTION`) are more common. Syntax differs from MySQL.

---

## 4. Triggers

A **trigger** runs automatically when data changes (`INSERT`, `UPDATE`, `DELETE`).

Example: keep a price history automatically.

```sql
CREATE TABLE price_history (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    product_id BIGINT NOT NULL,
    old_price DECIMAL(10,2),
    new_price DECIMAL(10,2),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

DELIMITER //

CREATE TRIGGER trg_product_price_change
AFTER UPDATE ON products
FOR EACH ROW
BEGIN
    IF OLD.price <> NEW.price THEN
        INSERT INTO price_history (product_id, old_price, new_price)
        VALUES (OLD.id, OLD.price, NEW.price);
    END IF;
END //

DELIMITER ;
```

Now every price update is logged automatically. `OLD` = row before, `NEW` = row after.

Other trigger uses:

- Maintaining `updated_at` (especially PostgreSQL)
- Audit logs (who changed what, when)
- Keeping denormalized counters in sync

> **Warning:** Triggers are invisible magic. Too many triggers make systems hard to debug ("why did this row change?!"). Use them sparingly and document them.

---

## 5. Security and SQL Injection

### SQL Injection — The #1 Database Attack

Never build SQL by gluing user input into a string:

```python
# ❌ DANGEROUS
email = request.form["email"]
query = "SELECT * FROM users WHERE email = '" + email + "'"
```

If an attacker enters `' OR '1'='1`, the query becomes:

```sql
SELECT * FROM users WHERE email = '' OR '1'='1'
```

That returns **every user**. Worse inputs can dump or delete entire tables.

### The Fix: Parameterized Queries

```python
# ✅ SAFE — the driver sends values separately from SQL
cursor.execute(
    "SELECT * FROM users WHERE email = %s",
    (email,)
)
```

```javascript
// ✅ SAFE (Node.js example)
db.query("SELECT * FROM users WHERE email = ?", [email]);
```

Rules:

- ✅ Always use parameters/prepared statements for values
- ❌ Never concatenate user input into SQL
- ⚠️ Table/column names cannot be parameters — whitelist them in code if dynamic

### Password Storage

- ❌ Never store plain passwords
- ❌ Never use fast hashes like MD5/SHA1 for passwords
- ✅ Use bcrypt, scrypt, or Argon2 (your framework usually provides this)
- Store the result in `password_hash`

### Least Privilege

Give each app/database user only the permissions it needs:

- A reporting tool: `SELECT` only
- The main app: `SELECT, INSERT, UPDATE, DELETE` on its own database
- Almost never: `DROP`, `GRANT`, or root access from the app

---

## 6. User Permissions

Create a limited user for your app (MySQL):

```sql
CREATE USER 'shop_app'@'localhost' IDENTIFIED BY 'a-strong-password';

GRANT SELECT, INSERT, UPDATE, DELETE
ON sql_course.*
TO 'shop_app'@'localhost';

FLUSH PRIVILEGES;
```

Read-only reporting user:

```sql
CREATE USER 'reporter'@'localhost' IDENTIFIED BY 'another-strong-password';
GRANT SELECT ON sql_course.* TO 'reporter'@'localhost';
```

Remove permissions / user:

```sql
REVOKE DELETE ON sql_course.* FROM 'shop_app'@'localhost';
DROP USER 'reporter'@'localhost';
```

> **PostgreSQL note:** Similar ideas with `CREATE USER`, `GRANT SELECT ON ALL TABLES IN SCHEMA public TO reporter;`, etc.

Also:

- 🔒 Do not expose the database port to the whole internet
- 🔒 Use TLS/SSL connections in production
- 🔒 Change default passwords; never use root in apps

---

## 7. Backup and Restore

> A backup you have never tested restoring is only a hope.

### MySQL Backup

```bash
# Full database backup
mysqldump -u root -p sql_course > sql_course_backup.sql

# Restore
mysql -u root -p sql_course < sql_course_backup.sql
```

### PostgreSQL Backup

```bash
pg_dump -U postgres sql_course > sql_course_backup.sql
psql -U postgres -d sql_course < sql_course_backup.sql
```

### Backup Strategy

- ⏰ Schedule automatic backups (daily minimum; hourly for critical data)
- 🌍 Keep copies in more than one place (server + cloud storage)
- 🧪 **Test restores** regularly into a separate database
- 📏 Know your targets:
  - **RPO** (Recovery Point Objective): how much data loss is OK? (e.g., 1 hour)
  - **RTO** (Recovery Time Objective): how fast must you recover? (e.g., 2 hours)

---

## 8. Common Mistakes

- ❌ String-built SQL with user input → injection
- ❌ Plain-text or MD5 passwords
- ❌ App connecting as root
- ❌ Long-running transactions holding locks
- ❌ Triggers/procedures everywhere with no documentation
- ❌ Backups never tested
- ❌ Forgetting `PARTITION BY` and ranking the whole table by accident

---

## ✍️ Exercises

1. Rank products by price (most expensive = rank 1) using `RANK()`.
2. Show the top 2 most expensive products per category.
3. Write a transaction that moves 5 units of stock from product 1 to product 2 (decrease one, increase the other), then commit.
4. Create a trigger that logs order status changes into an `order_status_history` table. (Create the history table first.)
5. Explain SQL injection and write the safe version of: `"SELECT * FROM users WHERE id = " + user_id` in Python.
6. Create a read-only MySQL user `analyst` who can only `SELECT` from `sql_course`.
7. Challenge: monthly revenue with running total and change vs previous month (combine CTE + window functions).

<details>
<summary>✅ Click to see answers</summary>

```sql
-- 1
SELECT name, price,
       RANK() OVER (ORDER BY price DESC) AS price_rank
FROM products;

-- 2
WITH ranked AS (
    SELECT name, category, price,
           ROW_NUMBER() OVER (
               PARTITION BY category ORDER BY price DESC
           ) AS rn
    FROM products
)
SELECT name, category, price FROM ranked WHERE rn <= 2;

-- 3
START TRANSACTION;
UPDATE products SET stock = stock - 5 WHERE id = 1 AND stock >= 5;
UPDATE products SET stock = stock + 5 WHERE id = 2;
COMMIT;

-- 4
CREATE TABLE order_status_history (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    order_id BIGINT NOT NULL,
    old_status VARCHAR(30),
    new_status VARCHAR(30),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

DELIMITER //
CREATE TRIGGER trg_order_status_change
AFTER UPDATE ON orders
FOR EACH ROW
BEGIN
    IF OLD.status <> NEW.status THEN
        INSERT INTO order_status_history (order_id, old_status, new_status)
        VALUES (OLD.id, OLD.status, NEW.status);
    END IF;
END //
DELIMITER ;
```

5. SQL injection is when attacker-controlled input changes the meaning of a query. Safe Python:

```python
cursor.execute("SELECT * FROM users WHERE id = %s", (user_id,))
```

```sql
-- 6
CREATE USER 'analyst'@'localhost' IDENTIFIED BY 'strong-password-here';
GRANT SELECT ON sql_course.* TO 'analyst'@'localhost';
FLUSH PRIVILEGES;

-- 7
WITH monthly AS (
    SELECT YEAR(o.created_at) AS y, MONTH(o.created_at) AS m,
           SUM(oi.quantity * oi.unit_price) AS revenue
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.id
    WHERE o.status = 'paid'
    GROUP BY YEAR(o.created_at), MONTH(o.created_at)
)
SELECT
    y, m, revenue,
    SUM(revenue) OVER (ORDER BY y, m) AS running_total,
    revenue - LAG(revenue) OVER (ORDER BY y, m) AS change_vs_prev
FROM monthly
ORDER BY y, m;
```

</details>

---

## 📌 Lesson Summary

- Window functions rank and compare rows without collapsing them
- Transactions + ACID keep multi-step changes correct
- Procedures and triggers put logic in the database — powerful, use carefully
- Parameterized queries prevent SQL injection; hash passwords properly
- Least-privilege users and tested backups keep data safe

➡️ Next: [Lesson 09 — Practice Projects](09-practice-projects.md)
