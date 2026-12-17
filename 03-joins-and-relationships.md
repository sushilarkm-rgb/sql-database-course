# Lesson 03 — Joins and Relationships

Real data is split across many tables. Users in one table, orders in another, products in another. **Joins** combine them back together to answer real questions like:

> "Show each order with the customer's name."

> **Goal:** By the end, you understand keys and relationships, and you can use all major join types confidently.

---

## 1. Why Split Data Into Tables?

Imagine storing everything in one giant table:

| order_id | customer_name | customer_email | product_name | product_price |
|---|---|---|---|---|
| 1 | Sushil | sushil@example.com | Laptop | 85000 |
| 2 | Sushil | sushil@example.com | Mouse | 1500 |
| 3 | Sushil | sushil@example.com | Keyboard | 3500 |

Problems:

- Sushil's email is repeated. If it changes, update many rows — and maybe miss one.
- Wasted space.
- If Sushil has no orders yet, where do we store him?

Solution: separate tables, connected by IDs.

- `users` — each customer once
- `products` — each product once
- `orders` — each order, with `user_id` pointing to the customer
- `order_items` — products inside each order

---

## 2. Primary Keys and Foreign Keys

### Primary Key (PK)

The unique ID of each row in a table. No duplicates, never NULL.

```sql
CREATE TABLE users (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE
);
```

### Foreign Key (FK)

A column that points to a primary key in another table. It creates the relationship and protects it.

```sql
CREATE TABLE orders (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    user_id BIGINT NOT NULL,
    status VARCHAR(30) DEFAULT 'pending',
    FOREIGN KEY (user_id) REFERENCES users(id)
);
```

This means: every `orders.user_id` **must** match a real `users.id`. You cannot create an order for user 9999 if that user does not exist. The database protects you.

### Foreign Key Actions

What happens when the parent row is deleted?

```sql
FOREIGN KEY (user_id) REFERENCES users(id)
    ON DELETE CASCADE
```

| Action | Meaning |
|---|---|
| `CASCADE` | Delete child rows automatically |
| `RESTRICT` / `NO ACTION` | Block deleting parent if children exist |
| `SET NULL` | Keep children, set their FK to NULL |

> **Tip:** For orders, `RESTRICT` is often safest — you should not delete a customer who has order history. For order_items belonging to an order, `CASCADE` makes sense.

---

## 3. Types of Relationships

### One-to-One (1:1)

One user has one profile.

```sql
CREATE TABLE profiles (
    user_id BIGINT PRIMARY KEY,
    bio TEXT,
    avatar_url VARCHAR(255),
    FOREIGN KEY (user_id) REFERENCES users(id)
);
```

### One-to-Many (1:N) — Most Common

One user has many orders. Each order belongs to one user.

```
users (1) ───< (many) orders
```

The foreign key goes on the **many** side (`orders.user_id`).

### Many-to-Many (M:N)

One order has many products. One product appears in many orders.

You cannot store this directly. You need a **junction table** (also called bridge/link table):

```
orders (1) ───< order_items >─── (1) products
```

```sql
CREATE TABLE order_items (
    order_id BIGINT NOT NULL,
    product_id BIGINT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (order_id, product_id),
    FOREIGN KEY (order_id) REFERENCES orders(id),
    FOREIGN KEY (product_id) REFERENCES products(id)
);
```

Notice the junction table also stores extra info: `quantity` and `unit_price` (the price at the time of ordering — important, because product prices change later!).

Other many-to-many examples: students ↔ courses (via enrollments), posts ↔ tags, users ↔ roles.

---

## 4. INNER JOIN — Only Matching Rows

Show orders with customer names:

```sql
SELECT
    orders.id AS order_id,
    users.name AS customer,
    orders.status
FROM orders
INNER JOIN users ON users.id = orders.user_id;
```

Read it as: "Start with orders. For each order, find the user whose id matches the order's user_id."

With short aliases (professional style):

```sql
SELECT o.id AS order_id, u.name AS customer, o.status
FROM orders o
JOIN users u ON u.id = o.user_id;
```

`JOIN` alone means `INNER JOIN`. Rows without a match on either side are **excluded**.

---

## 5. LEFT JOIN — Keep All Left Rows

Show **all** users, even those who never ordered:

```sql
SELECT u.name, o.id AS order_id, o.status
FROM users u
LEFT JOIN orders o ON o.user_id = u.id;
```

Users with no orders appear with `NULL` in the order columns.

### Famous Pattern: Find Rows With No Match

Users who have **never** ordered:

```sql
SELECT u.name, u.email
FROM users u
LEFT JOIN orders o ON o.user_id = u.id
WHERE o.id IS NULL;
```

Products that have **never** been sold:

```sql
SELECT p.name
FROM products p
LEFT JOIN order_items oi ON oi.product_id = p.id
WHERE oi.product_id IS NULL;
```

This "LEFT JOIN + IS NULL" pattern is used in real jobs every day. Learn it well.

---

## 6. RIGHT JOIN — Keep All Right Rows

`RIGHT JOIN` keeps all rows from the right table:

```sql
SELECT u.name, o.id AS order_id
FROM users u
RIGHT JOIN orders o ON o.user_id = u.id;
```

> **Tip:** Most developers avoid `RIGHT JOIN` and just swap the table order with `LEFT JOIN`. It reads more naturally. But you should recognize it in interviews and old code.

---

## 7. FULL OUTER JOIN — Keep Everything

Keeps all rows from both sides, matching where possible.

```sql
-- PostgreSQL
SELECT u.name, o.id AS order_id
FROM users u
FULL OUTER JOIN orders o ON o.user_id = u.id;
```

> **MySQL difference:** MySQL does not support `FULL OUTER JOIN` directly. Simulate it with `LEFT JOIN ... UNION ... RIGHT JOIN` (Lesson 05 teaches UNION).

```sql
SELECT u.name, o.id AS order_id
FROM users u LEFT JOIN orders o ON o.user_id = u.id
UNION
SELECT u.name, o.id AS order_id
FROM users u RIGHT JOIN orders o ON o.user_id = u.id;
```

---

## 8. CROSS JOIN — Every Combination

Pairs every row of one table with every row of another:

```sql
SELECT s.size, c.color
FROM sizes s
CROSS JOIN colors c;
```

If there are 4 sizes and 5 colors, you get 20 combinations. Useful for generating options, calendars, and test data.

> **Warning:** Accidental cross joins (forgetting the `ON` condition) create huge results. 10,000 users × 10,000 orders = 100 million rows. Always write your join condition!

---

## 9. SELF JOIN — Join a Table to Itself

Example: employees and their managers, stored in one table.

```sql
CREATE TABLE employees (
    id BIGINT PRIMARY KEY,
    name VARCHAR(100),
    manager_id BIGINT
);
```

```sql
SELECT
    e.name AS employee,
    m.name AS manager
FROM employees e
LEFT JOIN employees m ON m.id = e.manager_id;
```

The same table appears twice with two aliases: `e` for employee, `m` for manager. Aliases are **required** here.

---

## 10. Joining Many Tables

Full order details — customer, product, quantity, line total:

```sql
SELECT
    o.id AS order_id,
    u.name AS customer,
    p.name AS product,
    oi.quantity,
    oi.unit_price,
    oi.quantity * oi.unit_price AS line_total
FROM orders o
JOIN users u ON u.id = o.user_id
JOIN order_items oi ON oi.order_id = o.id
JOIN products p ON p.id = oi.product_id
ORDER BY o.id;
```

### How to Think About Multi-Joins

1. Start with the main table (`orders`)
2. Add one table at a time
3. Each join needs its `ON` condition connecting the keys
4. Run and check after each join while learning

---

## 11. Join Tips and Common Mistakes

- ✅ Always use aliases in join queries
- ✅ Qualify column names (`u.name`, `o.id`) — both tables may have `id` and `name`
- ❌ Forgetting `ON` → accidental cross join, giant result
- ⚠️ Joining one-to-many multiplies rows. One user with 5 orders becomes 5 rows. This breaks naive `COUNT`/`SUM` — Lesson 04 shows how to handle it (`COUNT(DISTINCT ...)`)
- ⚠️ `WHERE` on a LEFT JOIN's right table can silently turn it into an INNER JOIN:

```sql
-- This excludes users without paid orders (NULL status fails the filter)
SELECT u.name, o.id
FROM users u
LEFT JOIN orders o ON o.user_id = u.id
WHERE o.status = 'paid';

-- To keep all users, move the condition into ON
SELECT u.name, o.id
FROM users u
LEFT JOIN orders o ON o.user_id = u.id AND o.status = 'paid';
```

---

## ✍️ Exercises

Use the sample shop database.

1. Show each order id with the customer's name and order status.
2. Show all users and their orders, including users with no orders.
3. Find users who have never placed an order.
4. Show order items with product names and line totals (`quantity * unit_price`).
5. Show products that have never been sold.
6. Show orders from customers in Nepal only (order id, customer, status).
7. Challenge: show each order with customer name and the total value of the order. (Hint: join 4 tables, group by order — grouping is Lesson 04, try it anyway!)

<details>
<summary>✅ Click to see answers</summary>

```sql
-- 1
SELECT o.id AS order_id, u.name AS customer, o.status
FROM orders o
JOIN users u ON u.id = o.user_id;

-- 2
SELECT u.name, o.id AS order_id, o.status
FROM users u
LEFT JOIN orders o ON o.user_id = u.id;

-- 3
SELECT u.name, u.email
FROM users u
LEFT JOIN orders o ON o.user_id = u.id
WHERE o.id IS NULL;

-- 4
SELECT oi.order_id, p.name AS product, oi.quantity,
       oi.quantity * oi.unit_price AS line_total
FROM order_items oi
JOIN products p ON p.id = oi.product_id;

-- 5
SELECT p.name
FROM products p
LEFT JOIN order_items oi ON oi.product_id = p.id
WHERE oi.product_id IS NULL;

-- 6
SELECT o.id AS order_id, u.name AS customer, o.status
FROM orders o
JOIN users u ON u.id = o.user_id
WHERE u.country = 'Nepal';

-- 7
SELECT o.id AS order_id, u.name AS customer,
       SUM(oi.quantity * oi.unit_price) AS order_total
FROM orders o
JOIN users u ON u.id = o.user_id
JOIN order_items oi ON oi.order_id = o.id
GROUP BY o.id, u.name
ORDER BY o.id;
```

</details>

---

## 📌 Lesson Summary

- Split data into tables; connect them with primary and foreign keys
- Relationships: one-to-one, one-to-many, many-to-many (junction table)
- `INNER JOIN` = matches only; `LEFT JOIN` = keep all left rows
- "LEFT JOIN + IS NULL" finds rows with no match
- `CROSS JOIN` = all combinations; `SELF JOIN` = table to itself
- Always write `ON` conditions and use aliases

➡️ Next: [Lesson 04 — Grouping and Aggregation](04-grouping-and-aggregation.md)
