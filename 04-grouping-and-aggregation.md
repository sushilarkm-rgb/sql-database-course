# Lesson 04 — Grouping and Aggregation

Joins combine rows. **Aggregation** summarizes them: total sales, average price, orders per customer. This is how dashboards, reports, and business decisions are made.

> **Goal:** By the end, you can use aggregate functions, `GROUP BY`, `HAVING`, `CASE WHEN`, and common string/date/number functions.

---

## 1. Aggregate Functions

Aggregate functions take many rows and return **one** value.

| Function | Meaning |
|---|---|
| `COUNT(*)` | Number of rows |
| `COUNT(column)` | Number of non-NULL values |
| `SUM(column)` | Total |
| `AVG(column)` | Average |
| `MIN(column)` | Smallest value |
| `MAX(column)` | Largest value |

```sql
SELECT COUNT(*) AS total_users FROM users;
SELECT COUNT(*) AS total_products FROM products;
SELECT AVG(price) AS average_price FROM products;
SELECT MIN(price) AS cheapest, MAX(price) AS most_expensive FROM products;
```

Total revenue from all order items:

```sql
SELECT SUM(quantity * unit_price) AS total_revenue
FROM order_items;
```

### COUNT(*) vs COUNT(column)

```sql
SELECT
    COUNT(*) AS all_users,
    COUNT(phone) AS users_with_phone
FROM users;
```

`COUNT(*)` counts every row. `COUNT(phone)` skips rows where phone is NULL.

### COUNT DISTINCT

How many different customers have ordered?

```sql
SELECT COUNT(DISTINCT user_id) AS ordering_customers
FROM orders;
```

> **Important join warning:** After a one-to-many join, rows multiply. Counting orders after joining order_items counts items, not orders. Fix with `COUNT(DISTINCT o.id)`.

---

## 2. GROUP BY — Summarize Per Group

`GROUP BY` splits rows into groups and aggregates each group.

Orders per status:

```sql
SELECT status, COUNT(*) AS order_count
FROM orders
GROUP BY status;
```

Products per category with average price:

```sql
SELECT
    category,
    COUNT(*) AS product_count,
    AVG(price) AS avg_price,
    SUM(stock) AS total_stock
FROM products
GROUP BY category;
```

Users per country:

```sql
SELECT country, COUNT(*) AS user_count
FROM users
GROUP BY country
ORDER BY user_count DESC;
```

### The GROUP BY Rule

Every column in `SELECT` must either be:

1. In the `GROUP BY` list, **or**
2. Inside an aggregate function (`COUNT`, `SUM`, ...)

```sql
-- ❌ Wrong: name is not grouped or aggregated
SELECT country, name, COUNT(*) FROM users GROUP BY country;

-- ✅ Correct
SELECT country, COUNT(*) AS user_count FROM users GROUP BY country;
```

> **MySQL note:** Older MySQL allowed the wrong version and returned random names. Modern MySQL with `ONLY_FULL_GROUP_BY` (default) rejects it, like PostgreSQL. Always follow the rule.

### Grouping With Joins — The Real Power

Total spent by each customer:

```sql
SELECT
    u.name AS customer,
    COUNT(DISTINCT o.id) AS total_orders,
    SUM(oi.quantity * oi.unit_price) AS total_spent
FROM users u
JOIN orders o ON o.user_id = u.id
JOIN order_items oi ON oi.order_id = o.id
GROUP BY u.id, u.name
ORDER BY total_spent DESC;
```

Best-selling products by quantity:

```sql
SELECT
    p.name AS product,
    SUM(oi.quantity) AS units_sold,
    SUM(oi.quantity * oi.unit_price) AS revenue
FROM products p
JOIN order_items oi ON oi.product_id = p.id
GROUP BY p.id, p.name
ORDER BY units_sold DESC
LIMIT 5;
```

---

## 3. HAVING vs WHERE

- `WHERE` filters **rows before** grouping
- `HAVING` filters **groups after** grouping

Customers who spent more than Rs. 50,000:

```sql
SELECT
    u.name AS customer,
    SUM(oi.quantity * oi.unit_price) AS total_spent
FROM users u
JOIN orders o ON o.user_id = u.id
JOIN order_items oi ON oi.order_id = o.id
GROUP BY u.id, u.name
HAVING total_spent > 50000
ORDER BY total_spent DESC;
```

Both together — paid orders only, then big customers only:

```sql
SELECT
    u.name AS customer,
    SUM(oi.quantity * oi.unit_price) AS total_spent
FROM users u
JOIN orders o ON o.user_id = u.id
JOIN order_items oi ON oi.order_id = o.id
WHERE o.status = 'paid'              -- filter rows first
GROUP BY u.id, u.name
HAVING total_spent > 50000           -- filter groups after
ORDER BY total_spent DESC;
```

> **Memory trick:** `WHERE` = "which rows enter?" `HAVING` = "which groups stay?"
>
> **PostgreSQL note:** PostgreSQL does not allow using the alias `total_spent` in `HAVING`. Repeat the expression: `HAVING SUM(oi.quantity * oi.unit_price) > 50000`.

### Execution Order (Updated)

1. `FROM` + `JOIN`
2. `WHERE`
3. `GROUP BY`
4. `HAVING`
5. `SELECT`
6. `ORDER BY`
7. `LIMIT`

---

## 4. CASE WHEN — If/Else in SQL

`CASE` creates conditional values.

Label products by price level:

```sql
SELECT
    name,
    price,
    CASE
        WHEN price >= 50000 THEN 'Premium'
        WHEN price >= 10000 THEN 'Mid-range'
        ELSE 'Budget'
    END AS price_level
FROM products;
```

Stock status:

```sql
SELECT
    name,
    stock,
    CASE
        WHEN stock = 0 THEN 'Out of stock'
        WHEN stock < 10 THEN 'Low stock'
        ELSE 'In stock'
    END AS stock_status
FROM products;
```

### Conditional Aggregation (Very Useful!)

Count orders by status in **one row**:

```sql
SELECT
    COUNT(*) AS total_orders,
    SUM(CASE WHEN status = 'paid' THEN 1 ELSE 0 END) AS paid_orders,
    SUM(CASE WHEN status = 'pending' THEN 1 ELSE 0 END) AS pending_orders,
    SUM(CASE WHEN status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled_orders
FROM orders;
```

This pattern builds dashboards. Master it.

---

## 5. String Functions

```sql
SELECT UPPER(name) FROM users;                 -- SUSHIL KHADKA
SELECT LOWER(email) FROM users;                -- lowercase
SELECT LENGTH(name) FROM users;                -- character count
SELECT CONCAT(name, ' (', country, ')') FROM users;  -- Sushil Khadka (Nepal)
SELECT TRIM('  hello  ');                      -- 'hello'
SELECT SUBSTRING(name, 1, 3) FROM users;       -- first 3 letters
SELECT REPLACE(name, ' ', '_') FROM users;     -- Sushil_Khadka
```

> **PostgreSQL note:** `CONCAT` exists in PostgreSQL too. String joining with `||` also works there: `name || ' (' || country || ')'`.

---

## 6. Number Functions

```sql
SELECT ROUND(AVG(price), 2) AS avg_price FROM products;  -- 2 decimals
SELECT CEILING(4.1);   -- 5 (round up)
SELECT FLOOR(4.9);     -- 4 (round down)
SELECT ABS(-50);       -- 50
SELECT MOD(10, 3);     -- 1 (remainder)
```

Round money for display:

```sql
SELECT name, ROUND(price * 1.13, 2) AS price_with_vat
FROM products;
```

---

## 7. Date and Time Functions

```sql
SELECT NOW();              -- current date + time
SELECT CURDATE();          -- current date (MySQL)
SELECT YEAR(created_at), MONTH(created_at), DAY(created_at) FROM orders;
```

Orders this month:

```sql
SELECT * FROM orders
WHERE YEAR(created_at) = YEAR(NOW())
  AND MONTH(created_at) = MONTH(NOW());
```

> **Performance warning:** Functions on columns in `WHERE` (like `YEAR(created_at)`) prevent index use. For big tables, prefer range conditions (Lesson 07).

Date math:

```sql
-- Orders in the last 30 days
SELECT * FROM orders
WHERE created_at >= NOW() - INTERVAL 30 DAY;

-- Add 7 days to a date
SELECT created_at, created_at + INTERVAL 7 DAY AS delivery_estimate
FROM orders;
```

> **PostgreSQL differences:** Use `CURRENT_DATE` instead of `CURDATE()`, `EXTRACT(YEAR FROM created_at)` instead of `YEAR(...)`, and `NOW() - INTERVAL '30 days'`.

### Sales Per Month Report

```sql
SELECT
    YEAR(created_at) AS year,
    MONTH(created_at) AS month,
    COUNT(*) AS orders_count
FROM orders
GROUP BY YEAR(created_at), MONTH(created_at)
ORDER BY year, month;
```

---

## 8. NULL Handling Functions

`COALESCE` returns the first non-NULL value:

```sql
SELECT name, COALESCE(phone, 'No phone') AS phone
FROM users;
```

Very useful in sums, because `SUM` over no rows returns NULL:

```sql
SELECT COALESCE(SUM(quantity * unit_price), 0) AS revenue
FROM order_items
WHERE order_id = 99999;
```

---

## 9. Common Mistakes

- ❌ Using `WHERE` to filter an aggregate → ✅ use `HAVING`
- ❌ Selecting non-grouped columns with `GROUP BY`
- ❌ `COUNT(o.id)` after joining items (counts items) → ✅ `COUNT(DISTINCT o.id)`
- ❌ Forgetting `AVG` ignores NULLs (it does not count them as zero)
- ❌ Integer division surprises: in some databases `5 / 2 = 2`. Use `5.0 / 2` for decimals.

---

## ✍️ Exercises

1. Count total users, total products, and total orders.
2. Show average, minimum, and maximum product price.
3. Show number of users per country, biggest first.
4. Show number of orders per status.
5. Show each customer's total spent, only customers above Rs. 20,000.
6. Label each product 'Out of stock', 'Low stock' (< 10), or 'In stock' using CASE.
7. Show total revenue per product category.
8. Challenge: one-row dashboard — total orders, paid orders, pending orders, cancelled orders.

<details>
<summary>✅ Click to see answers</summary>

```sql
-- 1
SELECT COUNT(*) AS total_users FROM users;
SELECT COUNT(*) AS total_products FROM products;
SELECT COUNT(*) AS total_orders FROM orders;

-- 2
SELECT AVG(price) AS avg_price,
       MIN(price) AS min_price,
       MAX(price) AS max_price
FROM products;

-- 3
SELECT country, COUNT(*) AS user_count
FROM users
GROUP BY country
ORDER BY user_count DESC;

-- 4
SELECT status, COUNT(*) AS order_count
FROM orders
GROUP BY status;

-- 5
SELECT u.name AS customer,
       SUM(oi.quantity * oi.unit_price) AS total_spent
FROM users u
JOIN orders o ON o.user_id = u.id
JOIN order_items oi ON oi.order_id = o.id
GROUP BY u.id, u.name
HAVING total_spent > 20000
ORDER BY total_spent DESC;

-- 6
SELECT name, stock,
    CASE
        WHEN stock = 0 THEN 'Out of stock'
        WHEN stock < 10 THEN 'Low stock'
        ELSE 'In stock'
    END AS stock_status
FROM products;

-- 7
SELECT p.category,
       SUM(oi.quantity * oi.unit_price) AS revenue
FROM products p
JOIN order_items oi ON oi.product_id = p.id
GROUP BY p.category
ORDER BY revenue DESC;

-- 8
SELECT
    COUNT(*) AS total_orders,
    SUM(CASE WHEN status = 'paid' THEN 1 ELSE 0 END) AS paid_orders,
    SUM(CASE WHEN status = 'pending' THEN 1 ELSE 0 END) AS pending_orders,
    SUM(CASE WHEN status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled_orders
FROM orders;
```

</details>

---

## 📌 Lesson Summary

- Aggregates: `COUNT`, `SUM`, `AVG`, `MIN`, `MAX`
- `GROUP BY` summarizes per group; follow the grouping rule
- `WHERE` filters rows before grouping; `HAVING` filters groups after
- `CASE WHEN` adds if/else logic and powers conditional aggregation
- String, number, date functions transform values
- `COALESCE` handles NULL safely

➡️ Next: [Lesson 05 — Subqueries, CTEs, and Views](05-subqueries-ctes-views.md)
