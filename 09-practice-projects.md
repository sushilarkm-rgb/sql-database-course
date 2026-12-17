# Lesson 09 — Practice Projects

Knowledge becomes skill when you build. This lesson gives you **5 real projects**, each with schema tasks and challenge queries, plus a **30-day study plan** for the whole course.

> **How to use:** For each project, design the schema yourself first. Then create tables, insert sample data, and solve the challenge queries. Struggle a little — that is where learning happens.

---

## Project 1: 📚 Library Management System

A library lends books to members. Track books, members, and borrowing.

### Schema Tasks

Design tables for:

- `authors` — id, name, country
- `books` — id, title, author_id (FK), isbn (unique), published_year, total_copies
- `members` — id, name, email (unique), joined_at
- `loans` — id, book_id (FK), member_id (FK), borrowed_at, due_date, returned_at (NULL if not returned)

Think about:

- Can a book have multiple authors? (Many-to-many → junction table `book_authors`)
- How do you know how many copies are available right now?
- What constraints protect the data? (ISBN unique, due_date after borrowed_at)

### Challenge Queries

1. List all books with their author names.
2. Show books currently borrowed (not yet returned) with member names and due dates.
3. Find overdue loans (due_date before today, not returned).
4. Which member has borrowed the most books?
5. Which books have never been borrowed?
6. How many available copies does each book have? (total_copies − active loans)
7. Most popular author by number of loans.

<details>
<summary>💡 Hints</summary>

- Q2/Q3: `WHERE returned_at IS NULL`; overdue adds `AND due_date < CURDATE()`
- Q5: `LEFT JOIN loans ... WHERE loans.id IS NULL`
- Q6: `LEFT JOIN` active loans, `GROUP BY` book, subtract `COUNT(loans.id)`

</details>

---

## Project 2: 🛒 Online Shop (Full Version)

Extend the course sample database into a fuller shop.

### Schema Tasks

Start from `users`, `products`, `orders`, `order_items`, then add:

- `categories` — and change products to use `category_id` (FK) instead of text
- `payments` — id, order_id (FK), method, amount, paid_at, status
- `reviews` — id, product_id (FK), user_id (FK), rating (CHECK 1–5), comment, created_at
  - Rule: one review per user per product → `UNIQUE(product_id, user_id)`
- `addresses` — id, user_id (FK), city, district, street, is_default

Think about:

- Should deleting a user delete their orders? Their reviews? Their addresses?
- How do you prevent ordering more than available stock? (Transaction + check)

### Challenge Queries

1. Top 5 customers by total paid amount.
2. Revenue per category this month.
3. Average rating per product, only products with at least 3 reviews.
4. Products with no reviews yet.
5. Customers who ordered but never paid (order exists, no successful payment).
6. Daily revenue for the last 30 days, with running total (window function).
7. Best-selling product in each category (window function, top 1 per group).
8. Write a transaction: place an order, add 2 items, decrease stock, insert payment.

<details>
<summary>💡 Hints</summary>

- Q3: `GROUP BY` product + `HAVING COUNT(*) >= 3`
- Q5: `LEFT JOIN payments ON ... AND payments.status = 'success'` + `IS NULL`
- Q7: `ROW_NUMBER() OVER (PARTITION BY category ORDER BY units_sold DESC)`

</details>

---

## Project 3: 🎓 School Management System

Manage students, teachers, classes, and marks.

### Schema Tasks

Design tables for:

- `students` — id, name, email (unique), date_of_birth, enrolled_at
- `teachers` — id, name, email (unique), subject
- `classes` — id, name, teacher_id (FK), room, schedule
- `enrollments` — student_id (FK), class_id (FK), enrolled_at, PRIMARY KEY (student_id, class_id)
- `marks` — id, enrollment or (student_id, class_id), exam_name, score (CHECK 0–100), exam_date

Think about:

- A student in many classes, a class with many students → junction table
- Should marks reference enrollments? What if a student leaves a class?
- Grade calculation: A ≥ 90, B ≥ 80, C ≥ 70, D ≥ 60, F below (CASE WHEN)

### Challenge Queries

1. List students in a given class with the teacher's name.
2. Average score per class.
3. Top 3 students by overall average score.
4. Students enrolled in no classes.
5. Classes with more than 30 students.
6. Each student's average with letter grade (CASE WHEN).
7. Teacher workload: number of classes and total students per teacher.
8. Rank students within each class by average score (window function).

<details>
<summary>💡 Hints</summary>

- Q4: `LEFT JOIN enrollments ... WHERE enrollments.student_id IS NULL`
- Q6: `CASE WHEN AVG(score) >= 90 THEN 'A' ... END`
- Q8: `RANK() OVER (PARTITION BY class_id ORDER BY AVG(score) DESC)` — needs a CTE first

</details>

---

## Project 4: ✍️ Blog Platform

Users write posts, comment, like, and tag content.

### Schema Tasks

Design tables for:

- `users` — id, username (unique), email (unique), password_hash, created_at
- `posts` — id, user_id (FK), title, body, status (draft/published), published_at, created_at
- `comments` — id, post_id (FK), user_id (FK), body, created_at
- `likes` — user_id (FK), post_id (FK), PRIMARY KEY (user_id, post_id)
  - The composite PK prevents liking twice!
- `tags` — id, name (unique)
- `post_tags` — post_id (FK), tag_id (FK), PRIMARY KEY (post_id, tag_id)
- Optional: `follows` — follower_id, following_id (self-referencing many-to-many)

Think about:

- Deleting a post should delete its comments/likes/tags links (CASCADE)
- Draft vs published: which queries must filter `status = 'published'`?
- Comment counts and like counts: calculate with joins, or store counters?

### Challenge Queries

1. Published posts with author username, newest first, page 1 (10 per page).
2. Each post with its comment count and like count (careful: joining both multiplies rows — use `COUNT(DISTINCT ...)` or subqueries).
3. Most liked post of all time.
4. Users who have never written a post.
5. Posts with a given tag, e.g. 'sql'.
6. Most used tags (top 10).
7. Authors ranked by total likes received.
8. Challenge: "Trending" — posts published in the last 7 days ordered by (likes + comments).

<details>
<summary>💡 Hints</summary>

- Q2: `COUNT(DISTINCT c.id)`, `COUNT(DISTINCT l.user_id)` with two LEFT JOINs
- Q5: join posts → post_tags → tags, `WHERE tags.name = 'sql'`
- Q8: `WHERE published_at >= NOW() - INTERVAL 7 DAY`

</details>

---

## Project 5: 💰 Expense Tracker

Track personal income and expenses with monthly reports. (Great first app to build for yourself!)

### Schema Tasks

Design tables for:

- `users` — id, name, email (unique), password_hash
- `categories` — id, user_id (FK), name, type ('income' or 'expense'), UNIQUE(user_id, name, type)
- `transactions` — id, user_id (FK), category_id (FK), amount (DECIMAL, CHECK > 0), note, transaction_date, created_at

Think about:

- Amount always positive; type comes from the category — or store signed amounts? Decide and document.
- Default categories for new users (Food, Transport, Salary, ...)
- Monthly budget table? `budgets(user_id, category_id, month, limit_amount)`

### Challenge Queries

1. Total income, total expense, and balance for a user.
2. Expenses per category this month, biggest first.
3. Monthly summary for the last 12 months: income, expense, savings.
4. Biggest single expense ever, with category and date.
5. Days where spending exceeded Rs. 2,000.
6. Category spending vs budget for this month (join budgets, show over/under).
7. Running balance over time (window function).
8. Average daily expense this month.

<details>
<summary>💡 Hints</summary>

- Q1: conditional aggregation — `SUM(CASE WHEN c.type = 'income' THEN t.amount ELSE 0 END)`
- Q3: `GROUP BY YEAR(transaction_date), MONTH(transaction_date)`
- Q7: daily totals in a CTE, then `SUM(net) OVER (ORDER BY day)`

</details>

---

## 🗓️ 30-Day Study Plan

About 1–2 hours per day. Adjust to your life — consistency matters more than speed.

### Week 1 — Foundations

| Day | Focus |
|---|---|
| 1 | Install MySQL/PostgreSQL, import sample database, explore tables |
| 2 | Lesson 01: basics — create/insert/select/update/delete |
| 3 | Lesson 01 exercises + make your own small table |
| 4 | Lesson 02: filtering with WHERE, AND/OR, BETWEEN, IN |
| 5 | Lesson 02: LIKE, ORDER BY, LIMIT, DISTINCT + exercises |
| 6 | Practice: write 15 queries on the shop database from memory |
| 7 | Rest or revise Week 1 notes |

### Week 2 — Joins and Aggregation

| Day | Focus |
|---|---|
| 8 | Lesson 03: keys and relationships |
| 9 | Lesson 03: INNER and LEFT joins |
| 10 | Lesson 03: other joins + exercises |
| 11 | Lesson 04: aggregate functions |
| 12 | Lesson 04: GROUP BY and HAVING |
| 13 | Lesson 04: CASE, functions + exercises |
| 14 | Mini-project: sales report queries for the shop |

### Week 3 — Advanced Querying and Design

| Day | Focus |
|---|---|
| 15 | Lesson 05: subqueries and EXISTS |
| 16 | Lesson 05: CTEs and recursive CTEs |
| 17 | Lesson 05: views, UNION + exercises |
| 18 | Lesson 06: normalization 1NF–3NF |
| 19 | Lesson 06: constraints + design walkthrough |
| 20 | Design your own schema on paper (any idea you like) |
| 21 | Rest or revise; redo exercises you found hard |

### Week 4 — Performance, Advanced, Projects

| Day | Focus |
|---|---|
| 22 | Lesson 07: indexes and composite indexes |
| 23 | Lesson 07: EXPLAIN, slow query fixes, pagination |
| 24 | Lesson 08: window functions |
| 25 | Lesson 08: transactions, procedures, triggers |
| 26 | Lesson 08: security, permissions, backup + exercises |
| 27 | Project 1: Library system (schema + data) |
| 28 | Project 1: challenge queries |
| 29 | Project 5: Expense tracker (schema + reports) |
| 30 | Review cheat sheet, celebrate 🎉, choose your next project |

### After 30 Days

- Finish the remaining projects (shop, school, blog)
- Connect SQL to a programming language (Python, Java, PHP, JavaScript)
- Learn your database deeper: MySQL or PostgreSQL documentation
- Build something real for Varkonex or your community 🇳🇵

---

## 📌 Final Advice

- Build > watch. One finished project teaches more than ten tutorials.
- Keep a `practice.sql` file with queries you are proud of.
- When stuck, simplify: run the query piece by piece.
- Share your work on GitHub. Your future self and employers will see your growth.

➡️ Keep [CHEAT_SHEET.md](CHEAT_SHEET.md) open while you practice.
