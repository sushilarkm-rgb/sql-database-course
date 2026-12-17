# Lesson 02 — Filtering and Sorting

In Lesson 01 you learned to read all data. Real apps almost never need *all* data. They need *the right* data: today's orders, products under Rs. 5,000, users from Nepal.

> **Goal:** By the end, you can filter with `WHERE`, combine conditions, search text, sort results, and paginate with `LIMIT`.

We will use the online shop sample database. Make sure you imported `sample-database.sql` and selected the database:

```sql
USE sql_course;
```

---

## 1. WHERE — Filtering Rows

`WHERE` keeps only rows that match a condition.

```sql
SELECT * FROM products
WHERE price > 5000;
```

```sql
SELECT name, email FROM users
WHERE country = 'Nepal';
```

Think of `WHERE` as a gatekeeper: each row is checked, and only matching rows pass.

---

## 2. Comparison Operators

| Operator | Meaning | Example |
|---|---|---|
| `=` | Equal to | `country = 'Nepal'` |
| `<>` or `!=` | Not equal to | `status <> 'cancelled'` |
| `>` | Greater than | `price > 1000` |
| `<` | Less than | `stock < 10` |
| `>=` | Greater than or equal | `age >= 18` |
| `<=` | Less than or equal | `price <= 5000` |

Examples:

```sql
-- Products with low stock (time to reorder!)
SELECT name, stock FROM products
WHERE stock < 10;

-- Orders that are not cancelled
SELECT * FROM orders
WHERE status <> 'cancelled';
```

> **Common mistake:** Using `==` like in Python/Java. SQL uses single `=` for comparison.

---

## 3. AND, OR, NOT — Combining Conditions

### AND — Both Must Be True

```sql
SELECT * FROM products
WHERE price > 1000 AND stock > 0;
```

### OR — At Least One Must Be True

```sql
SELECT * FROM users
WHERE country = 'Nepal' OR country = 'India';
```

### NOT — Reverse the Condition

```sql
SELECT * FROM orders
WHERE NOT status = 'pending';
```

### Use Parentheses for Clarity

```sql
SELECT * FROM products
WHERE (category = 'Electronics' OR category = 'Accessories')
  AND price < 10000;
```

> **Tip:** `AND` is checked before `OR`. Parentheses remove all doubt. Future you will thank present you.

---

## 4. BETWEEN — Range Filtering

```sql
SELECT * FROM products
WHERE price BETWEEN 1000 AND 10000;
```

This is the same as:

```sql
SELECT * FROM products
WHERE price >= 1000 AND price <= 10000;
```

`BETWEEN` includes both ends.

Works with dates too:

```sql
SELECT * FROM orders
WHERE created_at BETWEEN '2026-12-01' AND '2026-12-31';
```

> **Careful with dates + time:** If `created_at` includes time, `'2026-12-31'` means midnight at the *start* of Dec 31, so orders later that day are missed. Safer pattern:
>
> ```sql
> SELECT * FROM orders
> WHERE created_at >= '2026-12-01'
>   AND created_at < '2027-01-01';
> ```

---

## 5. IN — Match Any Value in a List

```sql
SELECT * FROM users
WHERE country IN ('Nepal', 'India', 'Bangladesh');
```

This is cleaner than many `OR`s.

`NOT IN` — exclude a list:

```sql
SELECT * FROM orders
WHERE status NOT IN ('cancelled', 'refunded');
```

---

## 6. LIKE — Searching Text Patterns

`LIKE` searches text using wildcards:

- `%` = any number of characters (including zero)
- `_` = exactly one character

```sql
-- Names starting with 'S'
SELECT * FROM users WHERE name LIKE 'S%';

-- Names ending with 'a'
SELECT * FROM users WHERE name LIKE '%a';

-- Names containing 'sh' anywhere
SELECT * FROM users WHERE name LIKE '%sh%';

-- Emails from gmail
SELECT * FROM users WHERE email LIKE '%@gmail.com';

-- Exactly 5-letter names
SELECT * FROM users WHERE name LIKE '_____';
```

> **Performance tip:** `LIKE 'S%'` (starts with) can use an index and is fast. `LIKE '%sh%'` (contains) usually cannot, and is slow on big tables. Lesson 07 explains why.

> **PostgreSQL difference:** `LIKE` is case-sensitive in PostgreSQL. Use `ILIKE` for case-insensitive search. In MySQL, `LIKE` is usually case-insensitive depending on collation.

---

## 7. IS NULL — Checking for Missing Values

`NULL` means "no value / unknown". It is **not** zero and **not** empty text.

```sql
-- Users with no phone number saved
SELECT * FROM users
WHERE phone IS NULL;

-- Users who have a phone number
SELECT * FROM users
WHERE phone IS NOT NULL;
```

> **Common mistake:** Writing `WHERE phone = NULL`. This never works, because `NULL` means unknown — you cannot compare equality with unknown. Always use `IS NULL` / `IS NOT NULL`.

---

## 8. ORDER BY — Sorting Results

```sql
-- Cheapest first
SELECT name, price FROM products
ORDER BY price ASC;

-- Most expensive first
SELECT name, price FROM products
ORDER BY price DESC;
```

- `ASC` = ascending (small → big, A → Z). This is the default.
- `DESC` = descending (big → small, Z → A).

Sort by multiple columns:

```sql
SELECT name, country FROM users
ORDER BY country ASC, name ASC;
```

This sorts by country first, then by name inside each country.

> **Important:** Without `ORDER BY`, the database can return rows in any order. Never depend on default order.

---

## 9. LIMIT and OFFSET — Pagination

Get only the first N rows:

```sql
-- Top 5 most expensive products
SELECT name, price FROM products
ORDER BY price DESC
LIMIT 5;
```

Skip rows with `OFFSET` (for pages):

```sql
-- Page 1: rows 1-10
SELECT * FROM products ORDER BY id LIMIT 10 OFFSET 0;

-- Page 2: rows 11-20
SELECT * FROM products ORDER BY id LIMIT 10 OFFSET 10;

-- Page 3: rows 21-30
SELECT * FROM products ORDER BY id LIMIT 10 OFFSET 20;
```

Formula: `OFFSET = (page - 1) * page_size`

> **PostgreSQL difference:** `LIMIT`/`OFFSET` work the same. SQL Server uses `TOP` / `OFFSET ... FETCH` instead.

> **Tip:** Always combine `LIMIT` with `ORDER BY`. Without sorting, "first 5" is meaningless.

---

## 10. DISTINCT — Unique Values Only

```sql
-- Which countries are our users from? (no repeats)
SELECT DISTINCT country FROM users;
```

```sql
-- Which order statuses exist?
SELECT DISTINCT status FROM orders;
```

`DISTINCT` removes duplicate rows from the result.

---

## 11. Aliases with AS — Renaming in Results

```sql
SELECT
    name AS product_name,
    price AS price_npr
FROM products;
```

Aliases make results readable and are very useful with calculations:

```sql
SELECT
    name,
    price,
    price * 0.9 AS discounted_price
FROM products;
```

Table aliases shorten long queries (you will use these a lot with joins):

```sql
SELECT u.name, u.email
FROM users AS u
WHERE u.country = 'Nepal';
```

---

## 12. Putting It All Together

A realistic query — "Show the 5 cheapest in-stock electronics under Rs. 50,000":

```sql
SELECT name, price, stock
FROM products
WHERE category = 'Electronics'
  AND stock > 0
  AND price < 50000
ORDER BY price ASC
LIMIT 5;
```

### SQL Order of Writing vs Order of Execution

You **write** in this order:

```sql
SELECT ... FROM ... WHERE ... ORDER BY ... LIMIT ...
```

The database **executes** roughly in this order:

1. `FROM` — get the table
2. `WHERE` — filter rows
3. `SELECT` — choose columns
4. `ORDER BY` — sort
5. `LIMIT` — take first N

Understanding this helps you debug queries later, especially with `GROUP BY` and `HAVING` in Lesson 04.

---

## 13. Common Mistakes

- ❌ `WHERE price = NULL` → ✅ `WHERE price IS NULL`
- ❌ `WHERE country = Nepal` → ✅ `WHERE country = 'Nepal'` (text needs quotes)
- ❌ `WHERE age > 18 AND < 60` → ✅ `WHERE age > 18 AND age < 60`
- ❌ Forgetting `ORDER BY` before `LIMIT`
- ❌ Mixing `AND`/`OR` without parentheses

---

## ✍️ Exercises

Use the sample shop database.

1. Show all products with price greater than 10000.
2. Show users from Nepal whose name starts with 'S'.
3. Show products priced between 500 and 5000, cheapest first.
4. Show orders with status 'paid' or 'shipped'.
5. Show the 3 most expensive products (name and price only).
6. Show distinct countries from the users table.
7. Show products that are out of stock (`stock = 0`) OR have less than 5 in stock, sorted by stock ascending.
8. Page 2 of products, 5 per page, ordered by id.

<details>
<summary>✅ Click to see answers</summary>

```sql
-- 1
SELECT * FROM products WHERE price > 10000;

-- 2
SELECT * FROM users
WHERE country = 'Nepal' AND name LIKE 'S%';

-- 3
SELECT * FROM products
WHERE price BETWEEN 500 AND 5000
ORDER BY price ASC;

-- 4
SELECT * FROM orders
WHERE status IN ('paid', 'shipped');

-- 5
SELECT name, price FROM products
ORDER BY price DESC
LIMIT 3;

-- 6
SELECT DISTINCT country FROM users;

-- 7
SELECT * FROM products
WHERE stock < 5
ORDER BY stock ASC;

-- 8
SELECT * FROM products
ORDER BY id
LIMIT 5 OFFSET 5;
```

</details>

---

## 📌 Lesson Summary

- `WHERE` filters rows; operators compare values
- `AND` / `OR` / `NOT` combine conditions — use parentheses
- `BETWEEN`, `IN`, `LIKE`, `IS NULL` handle ranges, lists, text search, and missing values
- `ORDER BY` sorts, `LIMIT`/`OFFSET` paginate, `DISTINCT` removes duplicates
- `AS` creates readable aliases

➡️ Next: [Lesson 03 — Joins and Relationships](03-joins-and-relationships.md)
