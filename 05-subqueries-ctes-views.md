# Lesson 05 — Subqueries, CTEs, and Views

Some questions need two steps: "Products more expensive than the **average** price" — first find the average, then compare. Subqueries and CTEs let you build queries in steps.

> **Goal:** By the end, you can write subqueries, `EXISTS`, CTEs, recursive CTEs, views, and set operations (`UNION`, `INTERSECT`, `EXCEPT`).

---

## 1. What Is a Subquery?

A **subquery** is a query inside another query, written in parentheses.

Products more expensive than the average price:

```sql
SELECT name, price
FROM products
WHERE price > (SELECT AVG(price) FROM products);
```

The inner query runs first, returns one number (the average), and the outer query compares each price to it.

### Types of Subqueries

| Type | Returns | Used With |
|---|---|---|
| Scalar | One value | `=`, `>`, `<` comparisons |
| Row/list | Many values, one column | `IN`, `NOT IN` |
| Table | Many rows and columns | `FROM` clause |

---

## 2. Subqueries With IN

Users who have placed at least one order:

```sql
SELECT name, email
FROM users
WHERE id IN (SELECT user_id FROM orders);
```

Users who have **never** ordered:

```sql
SELECT name, email
FROM users
WHERE id NOT IN (SELECT user_id FROM orders);
```

> ⚠️ **NULL trap:** If the subquery list contains even one NULL, `NOT IN` returns **no rows at all**. This is a famous SQL bug source. Safer alternatives: `NOT EXISTS` (below) or add `WHERE user_id IS NOT NULL` inside the subquery.

Products that have been ordered at least once:

```sql
SELECT name FROM products
WHERE id IN (SELECT product_id FROM order_items);
```

---

## 3. Correlated Subqueries

A **correlated** subquery references the outer query and runs once per outer row.

Each user with their order count:

```sql
SELECT
    u.name,
    (SELECT COUNT(*) FROM orders o WHERE o.user_id = u.id) AS order_count
FROM users u;
```

Each product compared to its category average:

```sql
SELECT p.name, p.price, p.category
FROM products p
WHERE p.price > (
    SELECT AVG(price) FROM products
    WHERE category = p.category
);
```

> **Tip:** Correlated subqueries are clear but can be slow on big tables. Joins or CTEs are often faster. Lesson 07 covers performance.

---

## 4. EXISTS and NOT EXISTS

`EXISTS` checks whether a subquery returns **any** row. It stops at the first match, so it is fast.

Users who have ordered (EXISTS version):

```sql
SELECT u.name
FROM users u
WHERE EXISTS (
    SELECT 1 FROM orders o WHERE o.user_id = u.id
);
```

Users who never ordered (safe NOT EXISTS version):

```sql
SELECT u.name
FROM users u
WHERE NOT EXISTS (
    SELECT 1 FROM orders o WHERE o.user_id = u.id
);
```

> **Why `SELECT 1`?** EXISTS only cares whether rows exist, not their values. `SELECT 1` is the convention.

### EXISTS vs IN vs JOIN

| Approach | Best For |
|---|---|
| `EXISTS` | Checking presence; safe with NULLs; fast |
| `IN` | Small fixed lists or simple subqueries |
| `JOIN` | When you also need columns from the other table |

---

## 5. Subqueries in FROM (Derived Tables)

Treat a subquery result like a temporary table:

```sql
SELECT customer, total_spent
FROM (
    SELECT
        u.name AS customer,
        SUM(oi.quantity * oi.unit_price) AS total_spent
    FROM users u
    JOIN orders o ON o.user_id = u.id
    JOIN order_items oi ON oi.order_id = o.id
    GROUP BY u.id, u.name
) AS customer_totals
WHERE total_spent > 50000
ORDER BY total_spent DESC;
```

This works, but nested subqueries get hard to read. That is why CTEs exist.

---

## 6. CTEs — Common Table Expressions

A **CTE** names a subquery at the top with `WITH`, so the main query reads like a story.

Same query as above, cleaner:

```sql
WITH customer_totals AS (
    SELECT
        u.name AS customer,
        SUM(oi.quantity * oi.unit_price) AS total_spent
    FROM users u
    JOIN orders o ON o.user_id = u.id
    JOIN order_items oi ON oi.order_id = o.id
    GROUP BY u.id, u.name
)
SELECT customer, total_spent
FROM customer_totals
WHERE total_spent > 50000
ORDER BY total_spent DESC;
```

### Multiple CTEs

```sql
WITH paid_orders AS (
    SELECT * FROM orders WHERE status = 'paid'
),
order_values AS (
    SELECT
        po.id AS order_id,
        po.user_id,
        SUM(oi.quantity * oi.unit_price) AS order_total
    FROM paid_orders po
    JOIN order_items oi ON oi.order_id = po.id
    GROUP BY po.id, po.user_id
)
SELECT
    u.name AS customer,
    COUNT(*) AS paid_order_count,
    SUM(ov.order_total) AS total_paid
FROM order_values ov
JOIN users u ON u.id = ov.user_id
GROUP BY u.id, u.name
ORDER BY total_paid DESC;
```

### Why CTEs Are Great

- ✅ Readable, step-by-step logic
- ✅ Reusable within the query
- ✅ Easy to debug: run one CTE at a time
- ✅ Required for recursive queries

> **Rule of thumb:** If a subquery makes you squint, turn it into a CTE with a meaningful name.

---

## 7. Recursive CTEs

A recursive CTE references itself. Perfect for hierarchies (categories, org charts, folders) and generating series.

### Generate Numbers 1 to 10

```sql
WITH RECURSIVE numbers AS (
    SELECT 1 AS n              -- anchor: starting row
    UNION ALL
    SELECT n + 1 FROM numbers  -- recursive step
    WHERE n < 10               -- stop condition
)
SELECT * FROM numbers;
```

### Category Tree

```sql
CREATE TABLE categories (
    id BIGINT PRIMARY KEY,
    name VARCHAR(100),
    parent_id BIGINT
);
-- Electronics > Phones > Smartphones ...

WITH RECURSIVE category_tree AS (
    SELECT id, name, parent_id, 0 AS depth
    FROM categories
    WHERE parent_id IS NULL

    UNION ALL

    SELECT c.id, c.name, c.parent_id, ct.depth + 1
    FROM categories c
    JOIN category_tree ct ON c.parent_id = ct.id
)
SELECT * FROM category_tree ORDER BY depth, name;
```

Every recursive CTE needs:

1. **Anchor** — the starting rows
2. **`UNION ALL`** — combining step
3. **Recursive member** — referencing the CTE itself
4. **Stop condition** — or it runs forever (databases have recursion limits)

---

## 8. Views — Saved Queries

A **view** is a saved query you can use like a table.

```sql
CREATE VIEW customer_spending AS
SELECT
    u.id AS user_id,
    u.name AS customer,
    u.country,
    COUNT(DISTINCT o.id) AS total_orders,
    COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS total_spent
FROM users u
LEFT JOIN orders o ON o.user_id = u.id
LEFT JOIN order_items oi ON oi.order_id = o.id
GROUP BY u.id, u.name, u.country;
```

Now query it simply:

```sql
SELECT * FROM customer_spending
WHERE total_spent > 50000
ORDER BY total_spent DESC;
```

Update or remove a view:

```sql
CREATE OR REPLACE VIEW customer_spending AS
-- new definition here
SELECT ... ;

DROP VIEW customer_spending;
```

### When to Use Views

- ✅ Repeated complex reports
- ✅ Hiding joins from beginners/other teams
- ✅ Security: show some columns, hide sensitive ones (e.g., hide password hashes)

> **Note:** A normal view does not store data; it runs the query each time. PostgreSQL also has **materialized views** that store results for speed and must be refreshed.

---

## 9. UNION, INTERSECT, EXCEPT

Set operations combine results of two queries. Both queries must have the **same number of columns** with compatible types.

### UNION — Combine, Remove Duplicates

```sql
SELECT name, email FROM users WHERE country = 'Nepal'
UNION
SELECT name, email FROM users WHERE country = 'India';
```

### UNION ALL — Combine, Keep Duplicates (Faster)

```sql
SELECT 'user' AS type, name FROM users
UNION ALL
SELECT 'product' AS type, name FROM products;
```

> **Tip:** Use `UNION ALL` unless you truly need duplicates removed. Deduplication costs time.

### INTERSECT — Rows in Both

```sql
-- PostgreSQL (and MySQL 8.0.31+)
SELECT user_id FROM orders WHERE status = 'paid'
INTERSECT
SELECT user_id FROM orders WHERE status = 'shipped';
```

### EXCEPT — Rows in First, Not in Second

```sql
-- PostgreSQL (and MySQL 8.0.31+)
SELECT id FROM users
EXCEPT
SELECT user_id FROM orders;
-- = users who never ordered
```

> **MySQL note:** Older MySQL versions lack `INTERSECT`/`EXCEPT`. Use `EXISTS`/`NOT EXISTS` or joins instead — which work everywhere.

### Sorting Union Results

```sql
SELECT name FROM users
UNION ALL
SELECT name FROM products
ORDER BY name;
```

The `ORDER BY` at the end applies to the whole combined result.

---

## 10. Common Mistakes

- ❌ `NOT IN` with NULLs in the subquery → ✅ use `NOT EXISTS`
- ❌ Scalar subquery returning many rows with `=` → error; use `IN`
- ❌ Forgetting a name/alias for a derived table in `FROM`
- ❌ Recursive CTE without a stop condition
- ❌ UNION with different column counts
- ⚠️ Deeply nested subqueries nobody can read → ✅ refactor into CTEs

---

## ✍️ Exercises

1. Show products cheaper than the average product price.
2. Show users who have placed at least one order, using `IN`.
3. Show users who never ordered, using `NOT EXISTS`.
4. Using a CTE, show each product category's total revenue, only categories above Rs. 100,000.
5. Create a view `order_summary` showing order id, customer name, status, and order total. Then select from it where total > 10000.
6. Generate numbers 1 to 20 with a recursive CTE.
7. Challenge: Using a CTE, find the customer(s) with the highest total spending. (Hint: CTE for totals, then compare with `MAX`.)

<details>
<summary>✅ Click to see answers</summary>

```sql
-- 1
SELECT name, price FROM products
WHERE price < (SELECT AVG(price) FROM products);

-- 2
SELECT name, email FROM users
WHERE id IN (SELECT user_id FROM orders);

-- 3
SELECT u.name, u.email FROM users u
WHERE NOT EXISTS (
    SELECT 1 FROM orders o WHERE o.user_id = u.id
);

-- 4
WITH category_revenue AS (
    SELECT p.category,
           SUM(oi.quantity * oi.unit_price) AS revenue
    FROM products p
    JOIN order_items oi ON oi.product_id = p.id
    GROUP BY p.category
)
SELECT * FROM category_revenue
WHERE revenue > 100000
ORDER BY revenue DESC;

-- 5
CREATE VIEW order_summary AS
SELECT
    o.id AS order_id,
    u.name AS customer,
    o.status,
    COALESCE(SUM(oi.quantity * oi.unit_price), 0) AS order_total
FROM orders o
JOIN users u ON u.id = o.user_id
LEFT JOIN order_items oi ON oi.order_id = o.id
GROUP BY o.id, u.name, o.status;

SELECT * FROM order_summary WHERE order_total > 10000;

-- 6
WITH RECURSIVE numbers AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1 FROM numbers WHERE n < 20
)
SELECT * FROM numbers;

-- 7
WITH customer_totals AS (
    SELECT u.name AS customer,
           SUM(oi.quantity * oi.unit_price) AS total_spent
    FROM users u
    JOIN orders o ON o.user_id = u.id
    JOIN order_items oi ON oi.order_id = o.id
    GROUP BY u.id, u.name
)
SELECT * FROM customer_totals
WHERE total_spent = (SELECT MAX(total_spent) FROM customer_totals);
```

</details>

---

## 📌 Lesson Summary

- Subqueries answer multi-step questions inside one query
- `EXISTS`/`NOT EXISTS` check presence safely and fast
- CTEs make complex logic readable, step by step
- Recursive CTEs handle trees and series
- Views save queries as reusable virtual tables
- `UNION`/`UNION ALL` combine results; `INTERSECT`/`EXCEPT` compare sets

➡️ Next: [Lesson 06 — Database Design](06-database-design.md)
