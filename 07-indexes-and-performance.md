# Lesson 07 — Indexes and Performance

A query that is instant with 100 rows can take minutes with 10 million rows. This lesson teaches you why, and how to fix it.

> **Goal:** By the end, you understand indexes, can read `EXPLAIN` output, and know the classic slow-query fixes.

---

## 1. The Problem: Full Table Scans

```sql
SELECT * FROM users WHERE email = 'sushil@example.com';
```

Without an index, the database reads **every row** to find matches. This is a **full table scan**.

- 100 rows → instant
- 100,000 rows → noticeable
- 10,000,000 rows → painful 🐌

---

## 2. What Is an Index?

An index is a separate, sorted structure (usually a B-tree) that maps column values to row locations — like the index at the back of a book.

Instead of reading the whole book to find "transactions", you check the index and jump to the page.

```sql
CREATE INDEX idx_users_email ON users(email);
```

Now the email lookup jumps directly to the matching row. Milliseconds, even with millions of users.

### Index Trade-offs

| Benefit | Cost |
|---|---|
| Much faster `WHERE`, `JOIN`, `ORDER BY` | Extra disk space |
| Faster `MIN`/`MAX` on indexed column | Slower `INSERT`/`UPDATE`/`DELETE` (index must update too) |

> **Rule:** Index columns you search/join/sort by often. Do not index everything.

### Automatic Indexes

Databases automatically create indexes for:

- `PRIMARY KEY`
- `UNIQUE` columns

In MySQL (InnoDB), foreign key columns also get indexes automatically. In PostgreSQL they do **not** — create them yourself:

```sql
CREATE INDEX idx_orders_user_id ON orders(user_id);
```

---

## 3. Which Columns to Index

Good candidates:

- Columns in frequent `WHERE` clauses
- Foreign key columns used in joins
- Columns in frequent `ORDER BY`
- Columns in `GROUP BY`

```sql
CREATE INDEX idx_orders_user_id ON orders(user_id);
CREATE INDEX idx_orders_status ON orders(status);
CREATE INDEX idx_orders_created_at ON orders(created_at);
CREATE INDEX idx_products_category ON products(category);
```

Poor candidates:

- Columns with very few distinct values on small tables (e.g., `is_active` true/false alone)
- Columns you never filter by
- Tiny tables (scanning 50 rows is already instant)

See existing indexes:

```sql
SHOW INDEX FROM orders;          -- MySQL
-- PostgreSQL: \d orders
```

Remove an index:

```sql
DROP INDEX idx_orders_status ON orders;   -- MySQL
DROP INDEX idx_orders_status;             -- PostgreSQL
```

---

## 4. Composite Indexes

An index on multiple columns, for multi-column queries:

```sql
CREATE INDEX idx_orders_user_status ON orders(user_id, status);
```

This speeds up:

```sql
SELECT * FROM orders WHERE user_id = 10 AND status = 'paid';
SELECT * FROM orders WHERE user_id = 10;           -- leftmost column works
```

But **not** this (leftmost column missing):

```sql
SELECT * FROM orders WHERE status = 'paid';        -- cannot use it well
```

### Leftmost Prefix Rule

A composite index on `(a, b, c)` can be used for:

- `a`
- `a, b`
- `a, b, c`

But not for `b` alone or `c` alone. Think of a phone book sorted by (last name, first name): finding "all Smiths" is easy; finding "all Johns" is not.

### Column Order Tips

- Put equality columns first (`user_id = 10`)
- Put range/sort columns last (`created_at > ...`, `ORDER BY created_at`)

```sql
CREATE INDEX idx_orders_user_created ON orders(user_id, created_at);
-- Great for: WHERE user_id = ? ORDER BY created_at DESC LIMIT 10
```

### Covering Indexes

If an index contains every column a query needs, the database may answer from the index alone, without touching the table. Very fast.

```sql
CREATE INDEX idx_products_cat_price ON products(category, price);

-- Can be answered from the index:
SELECT category, price FROM products WHERE category = 'Electronics';
```

---

## 5. EXPLAIN — See the Query Plan

Never guess why a query is slow. Ask the database:

```sql
EXPLAIN SELECT * FROM orders WHERE user_id = 10;
```

MySQL output columns to watch:

| Column | What to Look For |
|---|---|
| `type` | `ALL` = full scan (bad on big tables); `ref`/`range`/`const` = index used (good) |
| `key` | Which index was chosen (`NULL` = none) |
| `rows` | Estimated rows examined — smaller is better |
| `Extra` | `Using filesort` / `Using temporary` can be expensive |

PostgreSQL:

```sql
EXPLAIN ANALYZE SELECT * FROM orders WHERE user_id = 10;
```

`EXPLAIN ANALYZE` actually runs the query and shows real times. Look for `Seq Scan` (full scan) vs `Index Scan`.

### Workflow for a Slow Query

1. Run `EXPLAIN`
2. Find full scans on big tables
3. Check `WHERE`/`JOIN` columns — is there an index?
4. Add the right index
5. Run `EXPLAIN` again and compare

---

## 6. Classic Slow-Query Fixes

### Fix 1: Function on Indexed Column

```sql
-- ❌ Slow: YEAR() on the column blocks index use
SELECT * FROM orders WHERE YEAR(created_at) = 2026;

-- ✅ Fast: range condition uses the index
SELECT * FROM orders
WHERE created_at >= '2026-01-01' AND created_at < '2027-01-01';
```

Same idea:

```sql
-- ❌
WHERE LOWER(email) = 'sushil@example.com'
-- ✅ store/compare consistently, or index the expression (PostgreSQL)
```

### Fix 2: Leading Wildcard LIKE

```sql
-- ❌ Slow: cannot use normal index
WHERE name LIKE '%shil%'

-- ✅ Fast: prefix search can use index
WHERE name LIKE 'Sush%'
```

For real text search, use full-text indexes (MySQL `FULLTEXT`, PostgreSQL `tsvector`).

### Fix 3: SELECT * Everywhere

```sql
-- ❌ Transfers unused data, blocks covering indexes
SELECT * FROM products;

-- ✅ Only what you need
SELECT id, name, price FROM products;
```

### Fix 4: Missing Index on Join Column

```sql
-- If orders.user_id has no index, this join scans repeatedly
SELECT u.name, o.id
FROM users u
JOIN orders o ON o.user_id = u.id;
```

Fix: `CREATE INDEX idx_orders_user_id ON orders(user_id);`

### Fix 5: OR Across Different Columns

```sql
-- Often slow
SELECT * FROM users WHERE email = 'a@x.com' OR phone = '9800000000';

-- Sometimes faster as UNION of two indexed lookups
SELECT * FROM users WHERE email = 'a@x.com'
UNION
SELECT * FROM users WHERE phone = '9800000000';
```

### Fix 6: Counting Everything

```sql
-- Exact count of a huge table is work. For dashboards,
-- consider cached counters or approximate counts.
SELECT COUNT(*) FROM orders;
```

---

## 7. Pagination Performance

Basic pagination:

```sql
SELECT * FROM orders ORDER BY id LIMIT 20 OFFSET 0;      -- page 1, fast
SELECT * FROM orders ORDER BY id LIMIT 20 OFFSET 100000; -- deep page, slow!
```

Why slow? The database must find and discard 100,000 rows to show 20.

### Keyset (Cursor) Pagination — The Fast Way

Remember the last id you saw, then ask for rows after it:

```sql
-- First page
SELECT * FROM orders ORDER BY id LIMIT 20;
-- Suppose last id seen = 20

-- Next page
SELECT * FROM orders
WHERE id > 20
ORDER BY id
LIMIT 20;
```

With an index on `id`, this is instant at any depth. This is how big apps do "infinite scroll".

> Trade-off: keyset pagination cannot jump directly to "page 500". For most feeds and lists, that is fine.

---

## 8. The N+1 Query Problem

A classic app bug: 1 query for a list, then 1 extra query **per item**.

```python
# ❌ N+1: 1 + 100 queries for 100 orders
orders = query("SELECT * FROM orders LIMIT 100")
for order in orders:
    user = query("SELECT * FROM users WHERE id = ?", order.user_id)
```

Fix with one join:

```sql
-- ✅ One query total
SELECT o.id, o.status, u.name AS customer
FROM orders o
JOIN users u ON u.id = o.user_id
LIMIT 100;
```

Or one `IN` query:

```sql
SELECT * FROM users WHERE id IN (1, 2, 3, ...);
```

> **Tip:** When an app page is slow, count the queries it runs. N+1 is the usual suspect. ORMs have "eager loading" options to fix it.

---

## 9. More Performance Habits

- ✅ Keep transactions short (Lesson 08) — long transactions block others
- ✅ Batch inserts: one `INSERT` with 1000 rows beats 1000 single inserts
- ✅ Archive old data (e.g., move 5-year-old orders to an archive table)
- ✅ Monitor slow query logs (MySQL slow query log; PostgreSQL `pg_stat_statements`)
- ✅ Update table statistics so the planner chooses good plans (`ANALYZE TABLE` / `ANALYZE`)
- ⚠️ Adding an index to a huge live table can lock/slow it — schedule carefully; PostgreSQL offers `CREATE INDEX CONCURRENTLY`

---

## 10. Common Mistakes

- ❌ Indexing every column "just in case"
- ❌ Forgetting foreign key indexes (especially PostgreSQL)
- ❌ Functions on indexed columns in `WHERE`
- ❌ Deep `OFFSET` pagination
- ❌ N+1 queries from app code
- ❌ Guessing instead of using `EXPLAIN`

---

## ✍️ Exercises

1. Create an index on `orders(status)` and one on `products(category)`.
2. Create a composite index for this query: `WHERE user_id = ? AND status = 'paid' ORDER BY created_at DESC`.
3. Rewrite for index use: `SELECT * FROM orders WHERE MONTH(created_at) = 12 AND YEAR(created_at) = 2026;`
4. Run `EXPLAIN` on `SELECT * FROM users WHERE email = 'sushil@example.com';` Is an index used? Why?
5. Write keyset pagination: orders after id 500, 20 at a time, ordered by id.
6. Explain the N+1 problem in your own words and how a JOIN fixes it.

<details>
<summary>✅ Click to see answers</summary>

```sql
-- 1
CREATE INDEX idx_orders_status ON orders(status);
CREATE INDEX idx_products_category ON products(category);

-- 2
CREATE INDEX idx_orders_user_status_created
    ON orders(user_id, status, created_at);

-- 3
SELECT * FROM orders
WHERE created_at >= '2026-12-01'
  AND created_at < '2027-01-01';

-- 4
EXPLAIN SELECT * FROM users WHERE email = 'sushil@example.com';
-- Yes: email is UNIQUE, so it already has an index.
-- type should be 'const' or 'ref', key shows the email index.

-- 5
SELECT * FROM orders
WHERE id > 500
ORDER BY id
LIMIT 20;
```

6. N+1 means running 1 query for a list plus 1 extra query for each item in the list (100 items = 101 queries). A JOIN fetches everything in a single query, which is far faster and puts less load on the database.

</details>

---

## 📌 Lesson Summary

- Indexes are sorted lookup structures that avoid full table scans
- Index `WHERE`, `JOIN`, `ORDER BY`, and foreign key columns
- Composite indexes follow the leftmost prefix rule
- Use `EXPLAIN` — never guess about performance
- Avoid functions on indexed columns and leading-wildcard `LIKE`
- Use keyset pagination for deep lists; fix N+1 with joins

➡️ Next: [Lesson 08 — Advanced SQL](08-advanced-sql.md)
