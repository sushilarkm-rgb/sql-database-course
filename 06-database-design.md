# Lesson 06 — Database Design

Writing queries is half the skill. **Designing** the database well is the other half — and it decides whether your app stays fast and correct as it grows.

> **Goal:** By the end, you can think in entities and relationships, normalize to 3NF, use constraints, and design a complete schema from scratch.

---

## 1. Think Before You Create Tables

Good design starts with questions, not code:

1. **What things exist?** (entities) — users, products, orders
2. **What do we know about each thing?** (attributes) — name, email, price
3. **How are things related?** — a user places many orders
4. **What rules must always be true?** — email is unique, price cannot be negative
5. **What questions will we ask often?** — today's sales, top customers

### Entity-Relationship (ER) Thinking

Draw it simply, even on paper:

```
users (1) ───< orders (many) >─── order_items ─── products
  id             id, user_id        order_id,          id
  name           status              product_id,        name
  email          created_at          quantity,          price
                                     unit_price         stock
```

- Boxes = tables
- Lines = relationships
- `(1) ───< (many)` = one-to-many

You do not need fancy tools. A notebook sketch prevents expensive mistakes.

---

## 2. Why Normalization?

**Normalization** = organizing data to remove repetition and prevent update mistakes.

Problems with repeated data (called **anomalies**):

- **Update anomaly:** Customer changes email; you update 3 rows, miss 1 → conflicting data
- **Insert anomaly:** You cannot add a new product until someone orders it
- **Delete anomaly:** Deleting the last order also deletes the only copy of customer info

Normalization solves all three by storing each fact **once**.

---

## 3. First Normal Form (1NF)

**Rule:** Each cell holds **one** value. No lists, no repeating groups.

❌ Bad:

| id | name | phone_numbers |
|---|---|---|
| 1 | Sushil | 9800000001, 9800000002 |

| id | name | product1 | product2 | product3 |
|---|---|---|---|---|
| 1 | Order A | Laptop | Mouse | NULL |

✅ Good: separate rows / separate table.

```sql
CREATE TABLE user_phones (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    user_id BIGINT NOT NULL,
    phone VARCHAR(20) NOT NULL,
    FOREIGN KEY (user_id) REFERENCES users(id)
);
```

Each phone is its own row. Adding a third phone needs no schema change.

---

## 4. Second Normal Form (2NF)

**Rule:** In 1NF, and every non-key column depends on the **whole** primary key (relevant when the key has multiple columns).

❌ Bad `order_items` design:

| order_id | product_id | quantity | product_name | product_price |
|---|---|---|---|---|
| 1 | 5 | 2 | Laptop | 85000 |
| 2 | 5 | 1 | Laptop | 85000 |

The primary key is `(order_id, product_id)`. But `product_name` depends only on `product_id`, not on the whole key. It is repeated in every order.

✅ Good: product facts live in `products`. `order_items` keeps only facts about the order line:

| order_id | product_id | quantity | unit_price |
|---|---|---|---|
| 1 | 5 | 2 | 85000 |
| 2 | 5 | 1 | 84000 |

> **Wait — isn't `unit_price` also product data?** No! It is the price **charged in that order**, a historical fact. If the product price changes tomorrow, old orders must keep the old price. This is correct design, not repetition.

---

## 5. Third Normal Form (3NF)

**Rule:** In 2NF, and non-key columns depend only on the key — not on other non-key columns (no transitive dependencies).

❌ Bad:

| id | name | city | country | country_code |
|---|---|---|---|---|
| 1 | Sushil | Kathmandu | Nepal | +977 |
| 2 | Aisha | Pokhara | Nepal | +977 |

`country_code` depends on `country`, not on the user `id`. If the code ever changed, many rows need fixing.

✅ Good: separate `countries` table.

```sql
CREATE TABLE countries (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(60) NOT NULL UNIQUE,
    code VARCHAR(5) NOT NULL
);

CREATE TABLE users (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    city VARCHAR(60),
    country_id BIGINT,
    FOREIGN KEY (country_id) REFERENCES countries(id)
);
```

> **Memory sentence:** "Every non-key column depends on the key, the whole key, and nothing but the key."
> - 1NF: atomic values
> - 2NF: the **whole** key
> - 3NF: **nothing but** the key

### When to Stop Normalizing?

3NF is the sweet spot for most apps. Higher forms (BCNF, 4NF, 5NF) exist for special cases.

Sometimes you **denormalize** on purpose for speed — for example, storing `total_amount` on an order, or a cached counter. Rules:

- ✅ Only after measuring a real performance problem
- ✅ Document it clearly
- ⚠️ You now must keep copies in sync (triggers/transactions)

> **Golden rule:** Normalize for correctness first. Denormalize for proven speed problems later.

---

## 6. Constraints — Rules the Database Enforces

Your app code can have bugs. Constraints are the last line of defense.

```sql
CREATE TABLE products (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    sku VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(150) NOT NULL,
    price DECIMAL(10,2) NOT NULL CHECK (price >= 0),
    stock INT NOT NULL DEFAULT 0 CHECK (stock >= 0),
    category VARCHAR(60) NOT NULL DEFAULT 'General',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP
);
```

| Constraint | Protects Against |
|---|---|
| `PRIMARY KEY` | Duplicate/missing row identity |
| `FOREIGN KEY` | References to non-existent rows |
| `UNIQUE` | Duplicate emails, SKUs, usernames |
| `NOT NULL` | Missing required data |
| `CHECK` | Invalid values (negative price, age 500) |
| `DEFAULT` | Missing optional values |

More CHECK examples:

```sql
CHECK (age >= 5 AND age <= 100)
CHECK (discount_percent BETWEEN 0 AND 100)
CHECK (end_date >= start_date)
CHECK (status IN ('pending', 'paid', 'shipped', 'delivered', 'cancelled'))
```

> **PostgreSQL note:** `ON UPDATE CURRENT_TIMESTAMP` is MySQL-only. In PostgreSQL, use a trigger to update `updated_at`, or set it from your app.

---

## 7. Design Walkthrough: Online Shop

Let's design our shop schema properly, step by step.

### Step 1: Entities

Users, products, orders, order items. Maybe later: categories, payments, reviews, addresses.

### Step 2: Attributes and Types

**users:** id, name, email (unique), password_hash, phone, country, created_at
**products:** id, name, description, category, price (DECIMAL), stock, created_at
**orders:** id, user_id (FK), status, created_at
**order_items:** order_id (FK), product_id (FK), quantity, unit_price

### Step 3: Relationships

- users 1 ──< orders (one user, many orders)
- orders 1 ──< order_items (one order, many items)
- products 1 ──< order_items (one product, in many order items)

### Step 4: Write the Schema

```sql
CREATE DATABASE sql_course;
USE sql_course;

CREATE TABLE users (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    phone VARCHAR(20),
    country VARCHAR(60) NOT NULL DEFAULT 'Nepal',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE products (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(150) NOT NULL,
    description TEXT,
    category VARCHAR(60) NOT NULL DEFAULT 'General',
    price DECIMAL(10,2) NOT NULL CHECK (price >= 0),
    stock INT NOT NULL DEFAULT 0 CHECK (stock >= 0),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE orders (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    user_id BIGINT NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending','paid','shipped','delivered','cancelled')),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id)
);

CREATE TABLE order_items (
    order_id BIGINT NOT NULL,
    product_id BIGINT NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    unit_price DECIMAL(10,2) NOT NULL CHECK (unit_price >= 0),
    PRIMARY KEY (order_id, product_id),
    FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(id)
);
```

### Step 5: Design Decisions Explained

- `password_hash`, never `password` — store hashes only (Lesson 08)
- `unit_price` copied at order time — history must not change
- `ON DELETE CASCADE` for order_items — deleting an order removes its items
- No cascade from users to orders — order history must survive
- `CHECK` on status — invalid statuses are impossible
- Money as `DECIMAL(10,2)` — exact values

---

## 8. Naming Conventions

Consistent names make schemas professional:

- Tables: plural, snake_case → `users`, `order_items`
- Columns: snake_case → `created_at`, `user_id`
- Primary key: `id`
- Foreign key: `<table_singular>_id` → `user_id`, `product_id`
- Booleans: `is_active`, `has_paid`
- Timestamps: `created_at`, `updated_at`, `deleted_at`

> Pick a convention and follow it everywhere. Consistency beats personal taste.

---

## 9. Soft Deletes

Sometimes you should not truly delete rows (orders, users with history). Instead, mark them deleted:

```sql
ALTER TABLE users ADD COLUMN deleted_at TIMESTAMP NULL;

-- "Delete" a user
UPDATE users SET deleted_at = NOW() WHERE id = 5;

-- Normal queries exclude deleted users
SELECT * FROM users WHERE deleted_at IS NULL;
```

Benefits: recoverable, audit-friendly. Cost: every query must remember the filter.

---

## 10. Common Design Mistakes

- ❌ Storing lists in one cell (`'tag1,tag2,tag3'`) → ✅ junction table
- ❌ Money as `FLOAT` → ✅ `DECIMAL`
- ❌ Dates as text → ✅ `DATE`/`TIMESTAMP`
- ❌ No foreign keys "for flexibility" → ✅ relationships need protection
- ❌ One giant table for everything → ✅ separate entities
- ❌ Columns like `product1, product2, product3` → ✅ rows in a child table
- ❌ Storing calculated totals everywhere without a sync plan

---

## ✍️ Exercises

1. A table stores: `student_id, student_name, course1, course2, course3`. Which normal form does it break, and how do you fix it?
2. Design tables for a blog: users write posts, posts have comments from users, posts have tags (many-to-many). Write the `CREATE TABLE` statements with keys and constraints.
3. Add constraints: a `books` table where `isbn` is unique and required, `price` cannot be negative, `pages` must be greater than 0.
4. Explain why `order_items.unit_price` is not a normalization violation.
5. Challenge: Design a school schema — students, teachers, classes, and enrollments with marks. Include relationships and constraints.

<details>
<summary>✅ Click to see answers</summary>

1. It breaks **1NF** (repeating groups `course1..3`). Fix: `students` table + `courses` table + `enrollments(student_id, course_id)` junction table. Each enrollment is a row.

```sql
-- 2
CREATE TABLE users (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE
);

CREATE TABLE posts (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    user_id BIGINT NOT NULL,
    title VARCHAR(200) NOT NULL,
    body TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id)
);

CREATE TABLE comments (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    post_id BIGINT NOT NULL,
    user_id BIGINT NOT NULL,
    body TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (post_id) REFERENCES posts(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id)
);

CREATE TABLE tags (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE post_tags (
    post_id BIGINT NOT NULL,
    tag_id BIGINT NOT NULL,
    PRIMARY KEY (post_id, tag_id),
    FOREIGN KEY (post_id) REFERENCES posts(id) ON DELETE CASCADE,
    FOREIGN KEY (tag_id) REFERENCES tags(id) ON DELETE CASCADE
);

-- 3
CREATE TABLE books (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    isbn VARCHAR(20) NOT NULL UNIQUE,
    title VARCHAR(200) NOT NULL,
    price DECIMAL(10,2) NOT NULL CHECK (price >= 0),
    pages INT NOT NULL CHECK (pages > 0)
);
```

4. `unit_price` is the historical price charged in that specific order. It depends on the whole `(order_id, product_id)` key and must not change when the product's current price changes. It is a fact about the order line, not a copy of current product data.

5. Example solution: `students(id, name, email UNIQUE)`, `teachers(id, name, email UNIQUE)`, `classes(id, name, teacher_id FK)`, `enrollments(student_id FK, class_id FK, marks CHECK 0-100, PRIMARY KEY(student_id, class_id))`.

</details>

---

## 📌 Lesson Summary

- Design starts with entities, attributes, relationships, and rules
- 1NF: one value per cell; 2NF: depend on the whole key; 3NF: depend on nothing but the key
- Constraints (`PK`, `FK`, `UNIQUE`, `NOT NULL`, `CHECK`, `DEFAULT`) protect data
- Store each fact once; denormalize only for proven performance needs
- Consistent naming and soft deletes are professional habits

➡️ Next: [Lesson 07 — Indexes and Performance](07-indexes-and-performance.md)
