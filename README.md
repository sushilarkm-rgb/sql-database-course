# 🗄️ Full SQL Database Course

Welcome to the **Full SQL Database Course** — a complete, beginner-to-advanced course to learn SQL and databases step by step.

I am **Sushil Khadka**, also known as **Mount Ark**, a learner from Nepal 🇳🇵 and the founder of **Varkonex**.

> Learn every day, stay curious, and keep moving forward.

---

## 👥 Who Is This Course For?

This course is for you if you are:

- 🌱 A complete beginner who has never used a database
- 🎓 A student learning programming or computer science
- 💻 A developer who writes code but feels weak in SQL
- 🚀 Building your first real project and need a database
- 🏢 Preparing for interviews, exams, or freelance work

You do **not** need advanced math. You only need curiosity and practice.

---

## 🎯 What Will You Learn?

By the end of this course, you will be able to:

- Create databases and tables with correct data types
- Insert, read, update, and delete data safely
- Filter, sort, and search data like a pro
- Join tables and design relationships
- Use grouping, aggregation, and reports
- Write subqueries, CTEs, and views
- Design clean, normalized database schemas
- Make slow queries fast with indexes
- Use window functions, transactions, procedures, and triggers
- Protect your database from SQL injection
- Back up and restore your data
- Build 5 real practice projects

---

## 🧭 How to Use This Course

1. **Start from Lesson 01** and go in order. Each lesson builds on the previous one.
2. **Type every example yourself.** Do not only read. Your fingers must learn.
3. **Run the sample database** (`sample-database.sql`) so examples work on real data.
4. **Do the exercises** at the end of each lesson before opening the answers.
5. **Build the projects** in Lesson 09. Projects turn knowledge into skill.
6. **Use the cheat sheet** when you forget syntax. Everyone forgets. That is normal.

### Suggested Pace

| Pace | Plan |
|---|---|
| Fast | 1 lesson per day → finish in about 10 days |
| Normal | 1 lesson every 2–3 days → finish in about 1 month |
| Slow & strong | 1 lesson per week + projects → finish in about 2 months |

There is also a full **30-day study plan** in [09-practice-projects.md](09-practice-projects.md).

---

## 🗺️ Course Roadmap

| Lesson | Topic | What You Will Learn |
|---|---|---|
| [01](01-sql-basics.md) | SQL Basics | Databases, tables, data types, INSERT, SELECT, UPDATE, DELETE |
| [02](02-filtering-and-sorting.md) | Filtering & Sorting | WHERE, operators, LIKE, BETWEEN, IN, ORDER BY, LIMIT |
| [03](03-joins-and-relationships.md) | Joins & Relationships | Keys, relationships, INNER/LEFT/RIGHT/FULL/CROSS/SELF joins |
| [04](04-grouping-and-aggregation.md) | Grouping & Aggregation | COUNT, SUM, AVG, GROUP BY, HAVING, CASE, functions |
| [05](05-subqueries-ctes-views.md) | Subqueries, CTEs & Views | Subqueries, EXISTS, CTEs, recursive CTEs, views, UNION |
| [06](06-database-design.md) | Database Design | ER thinking, normalization 1NF–3NF, constraints, schema design |
| [07](07-indexes-and-performance.md) | Indexes & Performance | Indexes, EXPLAIN, slow query fixes, pagination, N+1 |
| [08](08-advanced-sql.md) | Advanced SQL | Window functions, transactions, procedures, triggers, security |
| [09](09-practice-projects.md) | Practice Projects | 5 projects + challenge queries + 30-day study plan |
| — | [Cheat Sheet](CHEAT_SHEET.md) | One-page quick reference of all key syntax |
| — | [Sample Database](sample-database.sql) | Runnable MySQL database to practice every lesson |

---

## 🛠️ Setup: Install a Database

You need one database system. **MySQL** is used in most examples. **PostgreSQL** is also great, and differences are noted in the lessons.

### Option A: MySQL

1. Download MySQL Community Server from the official MySQL website.
2. Install it and remember the root password you set.
3. Open a terminal and connect:

```bash
mysql -u root -p
```

4. Create a practice database:

```sql
CREATE DATABASE sql_course;
USE sql_course;
```

**Easier alternative:** Install **XAMPP** or **Laragon**. They give you MySQL + phpMyAdmin (a visual tool in the browser) in one package. This is very popular with learners.

### Option B: PostgreSQL

1. Download PostgreSQL from the official PostgreSQL website.
2. Install it and remember the password for the `postgres` user.
3. Open `psql` or the pgAdmin visual tool.
4. Create a practice database:

```sql
CREATE DATABASE sql_course;
```

Then connect to it:

```bash
psql -U postgres -d sql_course
```

### Option C: No Install (Practice Online)

You can also practice in online SQL editors in your browser. This is good for quick practice, but installing MySQL or PostgreSQL is better for real learning and projects.

### Recommended Editor

Use **Visual Studio Code (VS Code)** to write and save your `.sql` files. Saving your practice queries helps you revise later.

---

## 🛒 The Sample Database

This course uses one consistent example: an **online shop**.

The file [`sample-database.sql`](sample-database.sql) creates:

| Table | Purpose |
|---|---|
| `users` | Customers of the shop |
| `products` | Items for sale |
| `orders` | Orders placed by users |
| `order_items` | Products inside each order |

It also inserts sample data, so you can practice immediately.

### Import the Sample Database (MySQL)

```bash
mysql -u root -p < sample-database.sql
```

Or inside MySQL:

```sql
SOURCE sample-database.sql;
```

Then check it worked:

```sql
USE sql_course;
SHOW TABLES;
SELECT * FROM users;
SELECT * FROM products;
```

> **PostgreSQL note:** The sample file is written for MySQL. In PostgreSQL, `AUTO_INCREMENT` becomes `GENERATED ALWAYS AS IDENTITY` or `SERIAL`, and you connect with `\c sql_course` instead of `USE sql_course;`. Lesson 01 explains these differences.

---

## 📌 Course Rules for Success

- ✅ Practice a little every day. Consistency beats motivation.
- ✅ Break things in your practice database. That is how you learn.
- ✅ Read error messages slowly. They usually tell you the problem.
- ✅ Always know which database and table you are changing.
- ⚠️ Be careful with `UPDATE` and `DELETE` without `WHERE`.
- ❌ Do not copy-paste everything. Type it, run it, change it, run it again.

---

## 👨‍💻 Author

**Sushil Khadka (Mount Ark)** 🇳🇵

- Learner and programmer from Nepal
- Founder of **Varkonex**
- GitHub: [sushilarkm-rgb](https://github.com/sushilarkm-rgb)
- Instagram: [@mountark02](https://www.instagram.com/mountark02/)
- Facebook: [Varkonex](https://www.facebook.com/varkonexofficial.page)
- Email: technicalvarkonex@gmail.com

---

## 🌟 Final Words

Every app you love — social media, banking, shopping, games — runs on a database. Learning SQL is learning how the digital world remembers.

Start with [Lesson 01: SQL Basics](01-sql-basics.md). Let's build, bro. 🔥
