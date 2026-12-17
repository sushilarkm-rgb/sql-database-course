# Lesson 01 — SQL Basics

Welcome to Lesson 01! In this lesson you will learn what a database is, what SQL is, and how to create tables and work with data.

> **Goal:** By the end, you can create a database, create a table, insert data, read it, update it, and delete it.

---

## 1. What Is a Database?

A **database** is an organized place to store data so you can find it, change it, and protect it easily.

Examples from real life:

- 📱 Instagram stores users, posts, comments, and likes in databases
- 🛒 An online shop stores products, customers, and orders
- 🏦 A bank stores accounts and transactions
- 🎓 A school stores students, teachers, and marks

Without a database, apps would forget everything when they close.

### Database vs Spreadsheet

| Spreadsheet (Excel) | Database |
|---|---|
| Good for small, personal data | Good for large, shared data |
| One person usually edits | Many users/apps at the same time |
| Weak rules and security | Strong rules, security, and speed |
| Manual searching | Powerful queries with SQL |

---

## 2. What Is SQL?

**SQL** means **Structured Query Language**. It is the language you use to talk to a database.

With SQL you can:

- Create databases and tables
- Insert, read, update, and delete data
- Search and filter data
- Combine data from many tables
- Control who can access data

SQL is used by MySQL, PostgreSQL, SQLite, SQL Server, Oracle, and many others. The core language is almost the same everywhere, with small differences.

> **Tip:** SQL keywords are usually written in UPPERCASE (`SELECT`, `FROM`, `WHERE`) to make queries easy to read. The database does not require it, but humans love it.

---

## 3. Tables, Rows, and Columns

A relational database stores data in **tables**, like spreadsheets.

Example `users` table:

| id | name | email | country |
|---|---|---|---|
| 1 | Sushil Khadka | sushil@example.com | Nepal |
| 2 | Aisha Sharma | aisha@example.com | Nepal |
| 3 | John Smith | john@example.com | USA |

- **Table** — the whole structure (`users`)
- **Column** — one type of information (`name`, `email`)
- **Row** — one complete record (one user)
- **Cell** — one value (for example, `Nepal`)

### Important Words

- **Schema** — the design/structure of your database
- **Query** — a question or command you send to the database
- **Record** — another word for a row
- **Field** — another word for a column

---

## 4. Creating a Database

```sql
CREATE DATABASE sql_course;
```

Use (select) the database so your next commands work inside it:

```sql
USE sql_course;
```

See all databases:

```sql
SHOW DATABASES;
```

Delete a database (**danger — this deletes everything inside it**):

```sql
DROP DATABASE sql_course;
```

> **PostgreSQL difference:** PostgreSQL has no `USE` command. You connect to a database when you start `psql`, or switch with `\c sql_course`. To list databases, use `\l`.

> **Common mistake:** Creating tables before selecting a database. Always `USE sql_course;` first in MySQL.

---

## 5. Creating a Table

```sql
CREATE TABLE users (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    country VARCHAR(60) DEFAULT 'Nepal',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

Let’s break it down:

- `CREATE TABLE users` — create a table named `users`
- `id BIGINT` — a big whole number
- `PRIMARY KEY` — the unique ID of each row
- `AUTO_INCREMENT` — MySQL generates 1, 2, 3, ... automatically
- `VARCHAR(100)` — text up to 100 characters
- `NOT NULL` — this value is required
- `UNIQUE` — no two rows can have the same value
- `DEFAULT 'Nepal'` — if no value is given, use `'Nepal'`
- `TIMESTAMP DEFAULT CURRENT_TIMESTAMP` — automatically save the creation time

See your tables:

```sql
SHOW TABLES;
```

See a table’s structure:

```sql
DESCRIBE users;
```

> **PostgreSQL difference:** Use `id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY` instead of `AUTO_INCREMENT`. `SHOW TABLES;` becomes `\dt`, and `DESCRIBE users;` becomes `\d users`.

---

## 6. Data Types

Choosing the correct type protects your data and saves space.

| Type | Use For | Example |
|---|---|---|
| `INT` | Whole numbers | age, quantity |
| `BIGINT` | Very large whole numbers / IDs | user id |
| `DECIMAL(10,2)` | Exact money values | price `199.99` |
| `FLOAT` / `DOUBLE` | Approximate decimals | measurements |
| `VARCHAR(n)` | Short text with a limit | name, email |
| `TEXT` | Long text | blog post, description |
| `DATE` | Date only | `2026-12-17` |
| `TIMESTAMP` / `DATETIME` | Date + time | `2026-12-17 23:30:00` |
| `BOOLEAN` | True/false | is_active |
| `JSON` | Flexible JSON data | settings, metadata |

### Golden Rules

- 💰 Money → `DECIMAL`, never `FLOAT` (floats create rounding errors like `0.1 + 0.2 ≠ 0.3`)
- 📅 Dates → `DATE`/`TIMESTAMP`, never text
- 📧 Email → `VARCHAR(255)` with `UNIQUE`
- 🆔 IDs → `BIGINT` so you never run out

---

## 7. INSERT — Adding Data

Insert one row:

```sql
INSERT INTO users (name, email, country)
VALUES ('Sushil Khadka', 'sushil@example.com', 'Nepal');
```

Notice: we do not insert `id` or `created_at`. The database fills them automatically.

Insert many rows at once (faster and cleaner):

```sql
INSERT INTO users (name, email, country) VALUES
    ('Aisha Sharma', 'aisha@example.com', 'Nepal'),
    ('John Smith', 'john@example.com', 'USA'),
    ('Priya Patel', 'priya@example.com', 'India');
```

Insert with a default value (country becomes `'Nepal'`):

```sql
INSERT INTO users (name, email)
VALUES ('Mount Ark', 'mountark@example.com');
```

> **Common mistakes:**
> - Using double quotes for text. In SQL, text uses **single quotes**: `'Nepal'`
> - Forgetting a comma between rows
> - Inserting a duplicate `UNIQUE` value, like the same email twice — the database will reject it, and that is good!

---

## 8. SELECT — Reading Data

Read all columns and all rows:

```sql
SELECT * FROM users;
```

Read only some columns (better practice):

```sql
SELECT id, name, email FROM users;
```

> **Tip:** `SELECT *` is fine while learning and exploring. In real apps, select only the columns you need. It is faster and safer.

---

## 9. UPDATE — Changing Data

```sql
UPDATE users
SET country = 'Canada'
WHERE id = 3;
```

Update multiple columns:

```sql
UPDATE users
SET name = 'Sushil Khadka (Mount Ark)',
    country = 'Nepal'
WHERE email = 'sushil@example.com';
```

### ⚠️ The Most Dangerous Mistake

```sql
-- This changes EVERY row in the table!
UPDATE users SET country = 'Nepal';
```

Always ask yourself: **“Did I write a WHERE clause?”** Without `WHERE`, `UPDATE` changes all rows.

> **Pro tip:** Before an UPDATE or DELETE, run a `SELECT` with the same `WHERE` to see exactly which rows will be affected.

```sql
SELECT * FROM users WHERE id = 3;   -- check first
UPDATE users SET country = 'Canada' WHERE id = 3;  -- then update
```

---

## 10. DELETE — Removing Rows

```sql
DELETE FROM users
WHERE id = 4;
```

Delete with another condition:

```sql
DELETE FROM users
WHERE country = 'USA';
```

Again: **no `WHERE` = delete all rows.**

```sql
-- Deletes every row, but keeps the empty table
DELETE FROM users;
```

---

## 11. DROP vs DELETE vs TRUNCATE

These three are often confused:

| Command | What It Does | Table Still Exists? | Can Use WHERE? |
|---|---|---|---|
| `DELETE FROM users WHERE id = 1;` | Removes selected rows | ✅ Yes | ✅ Yes |
| `TRUNCATE TABLE users;` | Removes **all** rows, fast, resets auto-increment | ✅ Yes | ❌ No |
| `DROP TABLE users;` | Deletes the whole table and its data | ❌ No | ❌ No |

Think of it like a notebook:

- `DELETE` = erase some lines
- `TRUNCATE` = tear out all pages but keep the notebook cover
- `DROP` = throw the whole notebook in the fire 🔥

---

## 12. Changing a Table (ALTER TABLE)

Add a column:

```sql
ALTER TABLE users ADD COLUMN phone VARCHAR(20);
```

Remove a column:

```sql
ALTER TABLE users DROP COLUMN phone;
```

Rename a table:

```sql
RENAME TABLE users TO customers;
```

> **Tip:** In real projects, table changes are done carefully with migration files, because changing a live database can break the app.

---

## 13. Your First Mini Practice

Run this full sequence:

```sql
CREATE DATABASE sql_course;
USE sql_course;

CREATE TABLE products (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(150) NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    stock INT NOT NULL DEFAULT 0
);

INSERT INTO products (name, price, stock) VALUES
    ('Laptop', 85000.00, 10),
    ('Mouse', 1500.00, 50),
    ('Keyboard', 3500.00, 30);

SELECT * FROM products;

UPDATE products SET stock = 45 WHERE name = 'Mouse';

DELETE FROM products WHERE name = 'Keyboard';

SELECT name, price FROM products;
```

---

## ✍️ Exercises

Try these before opening the answers.

1. Create a database named `school_db` and use it.
2. Create a `students` table with: `id` (primary key, auto-increment), `name` (required text), `age` (integer), `email` (unique, required).
3. Insert 3 students.
4. Show only the `name` and `age` of all students.
5. Update the age of the student with `id = 2` to `21`.
6. Delete the student with `id = 3`.
7. What is the difference between `DELETE`, `TRUNCATE`, and `DROP`?

<details>
<summary>✅ Click to see answers</summary>

```sql
-- 1
CREATE DATABASE school_db;
USE school_db;

-- 2
CREATE TABLE students (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    age INT,
    email VARCHAR(255) NOT NULL UNIQUE
);

-- 3
INSERT INTO students (name, age, email) VALUES
    ('Sushil', 20, 'sushil@example.com'),
    ('Aisha', 19, 'aisha@example.com'),
    ('John', 22, 'john@example.com');

-- 4
SELECT name, age FROM students;

-- 5
UPDATE students SET age = 21 WHERE id = 2;

-- 6
DELETE FROM students WHERE id = 3;
```

7. `DELETE` removes selected rows (can use `WHERE`). `TRUNCATE` removes all rows fast but keeps the table. `DROP` deletes the table completely.

</details>

---

## 📌 Lesson Summary

- A database stores data in tables made of rows and columns
- SQL is the language to create, read, update, and delete data
- `CREATE DATABASE`, `USE`, `CREATE TABLE` build your structure
- Choose correct data types: `DECIMAL` for money, `TIMESTAMP` for time
- `INSERT`, `SELECT`, `UPDATE`, `DELETE` are your daily tools
- Always use `WHERE` with `UPDATE` and `DELETE` unless you truly mean all rows

➡️ Next: [Lesson 02 — Filtering and Sorting](02-filtering-and-sorting.md)
