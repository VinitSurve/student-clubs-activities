# SQL Execution Log — Student Clubs & Activities (DBMS Major Case Study 65)

**Database:** `student_clubs` (PostgreSQL 18.6, Homebrew)  
**Restore Verification Database:** `student_clubs_restore_test`  
**Backup Archive:** `student_clubs_backup.dump` (PostgreSQL custom format, gzip-compressed)

---

## Recovery & Provenance Methodology

To preserve an honest, auditable record without fabricating missing statements or outputs, every SQL entry in this log is tagged by its recovery source:

- **`[VERBATIM — .psql_history]`**: Recovered word-for-word from `~/.psql_history` (Dec 12, 2026 sessions).
- **`[VERBATIM — postgresql@18.log]`**: Recovered word-for-word from PostgreSQL server error logs (`/opt/homebrew/var/log/postgresql@18.log`).
- **`[RECONSTRUCTED]`**: Reconstructed from the verified PostgreSQL schema (`pg_dump --schema-only`), live table rows, and system catalog metadata (`pg_database`, `pg_class`, `pg_attribute`, `pg_constraint`, `pg_stat_user_tables`, and MVCC `xmin`/`ctid` values) for the Dec 9, 2026 `psql` session that did not flush to `~/.psql_history`.

> **Why Dec 9 `psql` history was missing from `~/.psql_history`:** PostgreSQL logs show PID `49188` executing DDL on Dec 9 around `23:17 IST` and the server shutting down at `2026-12-10 00:50:30 IST`. Because that `psql` session did not exit via `\q` prior to shutdown/terminal closure, readline did not flush its commands to `~/.psql_history`. Transaction IDs (`txid 1050`–`1059`) in PostgreSQL system catalogs establish the exact execution order of those Dec 9 operations.

---

## Phase 1: Initial Database & Core Tables Setup (Dec 9, 2026 | `txid 1050`–`1060`)

### 1.1 Connection Attempt & Database Creation
- **`2026-12-09 20:35:59.381 IST`** `[VERBATIM — postgresql@18.log]` — **Failed connection attempt**  
  Running `psql` without a database argument attempted to connect to default database `vinit`:
  ```text
  FATAL:  database "vinit" does not exist
  ```
  Resolved by connecting via `psql postgres` (recorded in `~/.zsh_history`).

- **`txid 1050`** `[RECONSTRUCTED]` — **Create project database**
  ```sql
  CREATE DATABASE student_clubs;
  ```
  *Verified via `pg_database`: `oid = 18895`, `xmin = 1050`, `encoding = UTF8`, `en_US.UTF-8`.*

### 1.2 Faculty & Club Tables and Seed Data (`txid 1051`–`1054`)

- **`txid 1051`** `[RECONSTRUCTED]` — **Create `faculty` table**
  ```sql
  CREATE TABLE faculty (
      faculty_id INTEGER GENERATED ALWAYS AS IDENTITY,
      faculty_name VARCHAR(100) NOT NULL,
      email VARCHAR(150) NOT NULL UNIQUE,
      department VARCHAR(100) NOT NULL,

      CONSTRAINT pk_faculty
          PRIMARY KEY (faculty_id)
  );
  ```
  *Outcome:* Table `faculty` created with `pk_faculty` and `faculty_email_key`.

- **`txid 1052`** `[RECONSTRUCTED]` — **Create `club` table**
  ```sql
  CREATE TABLE club (
      club_id INTEGER GENERATED ALWAYS AS IDENTITY,
      club_name VARCHAR(100) NOT NULL UNIQUE,
      description TEXT,
      faculty_id INTEGER NOT NULL,

      CONSTRAINT pk_club
          PRIMARY KEY (club_id),

      CONSTRAINT fk_club_faculty
          FOREIGN KEY (faculty_id)
          REFERENCES faculty(faculty_id)
  );
  ```
  *Outcome:* Table `club` created with `pk_club`, `club_club_name_key`, and foreign key `fk_club_faculty` referencing `faculty(faculty_id)`.

- **`txid 1053`** `[RECONSTRUCTED]` — **Insert sample `faculty` records (4 rows)**
  ```sql
  INSERT INTO faculty (faculty_name, email, department)
  VALUES
      ('Amit Sharma', 'amit.sharma@college.edu', 'Computer Science'),
      ('Priya Patil', 'priya.patil@college.edu', 'Information Technology'),
      ('Rahul Mehta', 'rahul.mehta@college.edu', 'Electronics'),
      ('Sneha Desai', 'sneha.desai@college.edu', 'Computer Science');
  ```
  *Verified rows (`xmin = 1053`):* `faculty_id` 1–4.

- **`txid 1054`** `[RECONSTRUCTED]` — **Insert sample `club` records (4 rows)**
  ```sql
  INSERT INTO club (club_name, description, faculty_id)
  VALUES
      ('Coding Club', 'Programming and development activities', 1),
      ('Music Club', 'Music and cultural performances', 2),
      ('Drama Club', 'Theatre and acting activities', 1),
      ('Photography Club', 'Photography and visual arts', 3);
  ```
  *Verified rows (`xmin = 1054`):* `club_id` 1–4.

### 1.3 Student Table, Phone Correction (`UPDATE`), and `ALTER TABLE` (`txid 1055`–`1058`)

Catalog evidence (`pg_constraint.xmin` and `student` MVCC tuples) shows that `student` was originally created with `phone` nullable, populated with 6 students, corrected on `student_id = 5` (Neha Patil), and then altered to enforce `NOT NULL` on `phone`:

- **`txid 1055`** `[RECONSTRUCTED]` — **Initial `CREATE TABLE student` (without `NOT NULL` on `phone`)**
  ```sql
  CREATE TABLE student (
      student_id INTEGER GENERATED ALWAYS AS IDENTITY,
      student_name VARCHAR(100) NOT NULL,
      email VARCHAR(150) NOT NULL UNIQUE,
      phone VARCHAR(15),
      department VARCHAR(100) NOT NULL,

      CONSTRAINT pk_student
          PRIMARY KEY (student_id)
  );
  ```
  *Catalog evidence:* `student_student_id_not_null`, `student_student_name_not_null`, `student_email_not_null`, `student_department_not_null`, `pk_student`, and `student_email_key` all have `xmin = 1055`, whereas `student_phone_not_null` has `xmin = 1058`.

- **`txid 1056`** `[RECONSTRUCTED]` — **Insert initial `student` records (6 rows)**
  Six student rows (`student_id` 1–6) were inserted at heap locations `(0,1)` through `(0,6)` with `xmin = 1056`. Row 5 (`Neha Patil`, `neha@college.edu`, `BCA`) originally had an earlier/missing phone value that is not preserved in server logs.

- **`txid 1057`** `[RECONSTRUCTED]` — **`UPDATE` correction to Student phone number**
  ```sql
  UPDATE student
  SET phone = '9876543214'
  WHERE student_id = 5;
  ```
  *Catalog/MVCC evidence:* `pg_stat_user_tables` records `n_tup_upd = 1` and `n_dead_tup = 1` on `student`; row `student_id = 5` (`Neha Patil`) moved from `(0,5)` to `(0,7)` with `xmin = 1057`, while rows 1–4 and 6 remain at `xmin = 1056`. *(Exact `WHERE` filter — e.g. `student_id = 5` vs `student_name` — and pre-update phone value could not be recovered verbatim.)*

- **`txid 1058`** `[RECONSTRUCTED]` — **`ALTER TABLE` to enforce `NOT NULL` on `student.phone`**
  ```sql
  ALTER TABLE student
  ALTER COLUMN phone SET NOT NULL;
  ```
  *Catalog evidence:* `pg_constraint` entry `student_phone_not_null` (`NOT NULL phone`) has `xmin = 1058`.

### 1.4 Membership Table Creation (`txid 1059` & Duplicate Attempt)

- **`txid 1059`** `[VERBATIM — postgresql@18.log]` — **Create `membership` table**
  ```sql
  CREATE TABLE membership (
      membership_id INTEGER GENERATED ALWAYS AS IDENTITY,
      student_id INTEGER NOT NULL,
      club_id INTEGER NOT NULL,
      role VARCHAR(20) NOT NULL DEFAULT 'Member',
      join_date DATE NOT NULL DEFAULT CURRENT_DATE,
      left_date DATE,

      CONSTRAINT pk_membership PRIMARY KEY (membership_id),

      CONSTRAINT fk_membership_student
          FOREIGN KEY (student_id)
          REFERENCES student(student_id),

      CONSTRAINT fk_membership_club
          FOREIGN KEY (club_id)
          REFERENCES club(club_id),

      CONSTRAINT chk_membership_role
          CHECK (role IN ('Member', 'Secretary', 'President')),

      CONSTRAINT chk_membership_dates
          CHECK (left_date IS NULL OR left_date >= join_date)
  );
  ```
  *Outcome:* Created `membership` (`pk_membership`, foreign keys to `student` and `club`, and `CHECK` constraints `chk_membership_role`, `chk_membership_dates`).

- **`2026-12-09 23:17:17.937 IST`** `[VERBATIM — postgresql@18.log]` — **Expected Failure: Duplicate `CREATE TABLE membership`**  
  Re-running the exact `CREATE TABLE membership (...)` statement above produced:
  ```text
  ERROR:  relation "membership" already exists
  ```

---

## Phase 2: Database Reconnection, Partial Indexes, Initial Memberships & Constraint Tests (Dec 12, 2026 | `txid 1061`–`1065`)

All statements from Phase 2 through Phase 7 are recovered **verbatim** from `~/.psql_history` (with exact failure errors/timestamps cross-verified against `/opt/homebrew/var/log/postgresql@18.log`).

### 2.1 Connection Check & Schema Inspection (`[VERBATIM — .psql_history]`)

```sql
\conninfo
\dt
\d membership
\c student_clubs
\d membership
\dt
\d membership
```
*What this accomplished:* Initially connected to the default `postgres` database, noticed `membership` did not exist there, switched to `student_clubs` via `\c student_clubs`, and verified existing tables (`faculty`, `club`, `student`, `membership`) before adding partial unique indexes.

### 2.2 Partial Unique Indexes on `membership` (`txid 1061`–`1062`)

```sql
CREATE UNIQUE INDEX uq_active_student_club
ON membership (student_id, club_id)
WHERE left_date IS NULL;

CREATE UNIQUE INDEX uq_active_club_president
ON membership (club_id)
WHERE role = 'President'
  AND left_date IS NULL;

\d membership
```
*Outcome:* Both partial unique indexes created (`txid 1061`, `1062`) and verified via `\d membership`:
- `uq_active_student_club`: prevents a student from holding more than one active (`left_date IS NULL`) membership in the same club, while still allowing historical rows (`left_date IS NOT NULL`) and future rejoining.
- `uq_active_club_president`: enforces at most one active `President` per club.

### 2.3 Initial Membership Inserts & Verification (`txid 1063`)

```sql
INSERT INTO membership (student_id, club_id, role, join_date)
VALUES
    (1, 1, 'President',  '2026-07-01'),
    (2, 1, 'Secretary',  '2026-07-02'),
    (3, 1, 'Member',     '2026-07-03'),

    (4, 2, 'President',  '2026-07-01'),
    (5, 2, 'Secretary',  '2026-07-04'),

    (6, 3, 'President',  '2026-07-05'),
    (1, 3, 'Member',     '2026-07-06'),

    (3, 4, 'President',  '2026-07-07'),
    (2, 4, 'Member',     '2026-07-08');
```
*Outcome:* `INSERT 0 9` (`membership_id` 1–9).

Followed by inspection query:
```sql
SELECT
    m.membership_id,
    s.student_name,
    c.club_name,
    m.role,
    m.join_date,
    m.left_date
FROM membership m
JOIN student s ON m.student_id = s.student_id
JOIN club c ON m.club_id = c.club_id
ORDER BY c.club_id, m.membership_id;
```

### 2.4 Constraint Failure Tests (`txid 1064`–`1065`)

- **`2026-12-12 19:32:32.534 IST` (`txid 1064`)** — **Expected Failure: Duplicate Active Membership**
  ```sql
  INSERT INTO membership (student_id, club_id, role, join_date)
  VALUES (1, 1, 'Member', '2026-08-01');
  ```
  *Logged PostgreSQL output (`postgresql@18.log`):*
  ```text
  ERROR:  duplicate key value violates unique constraint "uq_active_student_club"
  DETAIL:  Key (student_id, club_id)=(1, 1) already exists.
  ```
  *Note:* The attempted insert consumed `membership_id = 10` from `membership_membership_id_seq` prior to rolling back.

- **`2026-12-12 19:32:44.290 IST` (`txid 1065`)** — **Expected Failure: Duplicate Active President**
  ```sql
  INSERT INTO membership (student_id, club_id, role, join_date)
  VALUES (2, 2, 'President', '2026-08-01');
  ```
  *Logged PostgreSQL output (`postgresql@18.log`):*
  ```text
  ERROR:  duplicate key value violates unique constraint "uq_active_club_president"
  DETAIL:  Key (club_id)=(2) already exists.
  ```
  *Note:* The attempted insert consumed `membership_id = 11` from `membership_membership_id_seq` prior to rolling back.

---

## Phase 3: Remaining Four Tables & Sample Data (Dec 12, 2026 | `txid 1066`–`1073`)

### 3.1 `club_budget` Table, Data & Inspection (`txid 1066`–`1067`)

```sql
CREATE TABLE club_budget (
    budget_id INTEGER GENERATED ALWAYS AS IDENTITY,
    club_id INTEGER NOT NULL,
    budget_year INTEGER NOT NULL,
    allocated_amount NUMERIC(12,2) NOT NULL,

    CONSTRAINT pk_club_budget
        PRIMARY KEY (budget_id),

    CONSTRAINT fk_club_budget_club
        FOREIGN KEY (club_id)
        REFERENCES club(club_id),

    CONSTRAINT uq_club_budget_year
        UNIQUE (club_id, budget_year),

    CONSTRAINT chk_budget_year
        CHECK (budget_year >= 2020),

    CONSTRAINT chk_allocated_amount
        CHECK (allocated_amount >= 0)
);

\d club_budget

INSERT INTO club_budget (club_id, budget_year, allocated_amount)
VALUES
    (1, 2026, 50000.00),
    (2, 2026, 40000.00),
    (3, 2026, 35000.00),
    (4, 2026, 30000.00);

SELECT
    cb.budget_id,
    c.club_name,
    cb.budget_year,
    cb.allocated_amount
FROM club_budget cb
JOIN club c ON cb.club_id = c.club_id
ORDER BY cb.club_id, cb.budget_year;
```
*Verified Output:*
```text
 budget_id |    club_name     | budget_year | allocated_amount 
-----------+------------------+-------------+------------------
         1 | Coding Club      |        2026 |         50000.00
         2 | Music Club       |        2026 |         40000.00
         3 | Drama Club       |        2026 |         35000.00
         4 | Photography Club |        2026 |         30000.00
(4 rows)
```

### 3.2 `activity` Table, Data & Inspection (`txid 1068`–`1069`)

```sql
CREATE TABLE activity (
    activity_id INTEGER GENERATED ALWAYS AS IDENTITY,
    club_id INTEGER NOT NULL,
    activity_name VARCHAR(150) NOT NULL,
    description TEXT,
    activity_date DATE NOT NULL,
    venue VARCHAR(150) NOT NULL,

    CONSTRAINT pk_activity
        PRIMARY KEY (activity_id),

    CONSTRAINT fk_activity_club
        FOREIGN KEY (club_id)
        REFERENCES club(club_id)
);

\d activity

INSERT INTO activity
    (club_id, activity_name, description, activity_date, venue)
VALUES
    (1, 'CodeFest Hackathon', 'Inter-college coding competition', '2026-08-10', 'Auditorium'),
    (1, 'Web Development Workshop', 'Hands-on HTML, CSS and JavaScript workshop', '2026-08-15', 'Computer Lab 1'),
    (1, 'DSA Challenge', 'Competitive programming contest', '2026-09-05', 'Computer Lab 2'),

    (2, 'Singing Competition', 'Solo and group singing competition', '2026-08-12', 'Music Hall'),
    (2, 'Instrumental Evening', 'Live instrumental music performances', '2026-08-20', 'Auditorium'),
    (2, 'Music Workshop', 'Introduction to music composition', '2026-09-10', 'Music Room'),

    (3, 'Annual Theatre Play', 'Annual student theatre performance', '2026-08-18', 'Main Stage'),
    (3, 'Acting Workshop', 'Practical acting and expression workshop', '2026-08-25', 'Drama Room'),
    (3, 'Street Play', 'Social awareness street theatre', '2026-09-12', 'College Ground'),

    (4, 'Photography Exhibition', 'Student photography exhibition', '2026-08-22', 'Art Gallery'),
    (4, 'Photo Walk', 'Outdoor photography activity', '2026-08-28', 'College Campus'),
    (4, 'Editing Workshop', 'Introduction to photo editing', '2026-09-15', 'Media Lab');

SELECT
    a.activity_id,
    c.club_name,
    a.activity_name,
    a.activity_date,
    a.venue
FROM activity a
JOIN club c ON a.club_id = c.club_id
ORDER BY a.activity_id;
```
*Verified Output:*
```text
 activity_id |    club_name     |      activity_name       | activity_date |     venue      
-------------+------------------+--------------------------+---------------+----------------
           1 | Coding Club      | CodeFest Hackathon       | 2026-08-10    | Auditorium
           2 | Coding Club      | Web Development Workshop | 2026-08-15    | Computer Lab 1
           3 | Coding Club      | DSA Challenge            | 2026-09-05    | Computer Lab 2
           4 | Music Club       | Singing Competition      | 2026-08-12    | Music Hall
           5 | Music Club       | Instrumental Evening     | 2026-08-20    | Auditorium
           6 | Music Club       | Music Workshop           | 2026-09-10    | Music Room
           7 | Drama Club       | Annual Theatre Play      | 2026-08-18    | Main Stage
           8 | Drama Club       | Acting Workshop          | 2026-08-25    | Drama Room
           9 | Drama Club       | Street Play              | 2026-09-12    | College Ground
          10 | Photography Club | Photography Exhibition   | 2026-08-22    | Art Gallery
          11 | Photography Club | Photo Walk               | 2026-08-28    | College Campus
          12 | Photography Club | Editing Workshop         | 2026-09-15    | Media Lab
(12 rows)
```

### 3.3 `attendance` Table, Data & Inspection (`txid 1070`–`1071`)

```sql
CREATE TABLE attendance (
    attendance_id INTEGER GENERATED ALWAYS AS IDENTITY,
    student_id INTEGER NOT NULL,
    activity_id INTEGER NOT NULL,
    is_present BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT pk_attendance
        PRIMARY KEY (attendance_id),

    CONSTRAINT fk_attendance_student
        FOREIGN KEY (student_id)
        REFERENCES student(student_id),

    CONSTRAINT fk_attendance_activity
        FOREIGN KEY (activity_id)
        REFERENCES activity(activity_id),

    CONSTRAINT uq_student_activity
        UNIQUE (student_id, activity_id)
);

\d attendance

INSERT INTO attendance (student_id, activity_id, is_present)
VALUES
    (1, 1, TRUE),
    (2, 1, TRUE),
    (3, 1, FALSE),
    (4, 1, TRUE),

    (1, 2, TRUE),
    (2, 2, FALSE),
    (3, 2, TRUE),

    (4, 4, TRUE),
    (5, 4, TRUE),
    (6, 4, FALSE),

    (1, 7, TRUE),
    (6, 7, TRUE),
    (2, 7, FALSE),

    (3, 10, TRUE),
    (2, 10, TRUE),
    (5, 10, FALSE),

    (1, 11, TRUE),
    (3, 11, TRUE),
    (4, 11, FALSE);

SELECT
    s.student_name,
    c.club_name,
    a.activity_name,
    a.activity_date,
    CASE
        WHEN att.is_present THEN 'Present'
        ELSE 'Absent'
    END AS attendance_status
FROM attendance att
JOIN student s ON att.student_id = s.student_id
JOIN activity a ON att.activity_id = a.activity_id
JOIN club c ON a.club_id = c.club_id
ORDER BY a.activity_id, s.student_id;
```
*Verified Output:*
```text
  student_name  |    club_name     |      activity_name       | activity_date | attendance_status 
----------------+------------------+--------------------------+---------------+-------------------
 Vinit Surve    | Coding Club      | CodeFest Hackathon       | 2026-08-10    | Present
 Rahul Joshi    | Coding Club      | CodeFest Hackathon       | 2026-08-10    | Present
 Sneha Kulkarni | Coding Club      | CodeFest Hackathon       | 2026-08-10    | Absent
 Aditya Shah    | Coding Club      | CodeFest Hackathon       | 2026-08-10    | Present
 Vinit Surve    | Coding Club      | Web Development Workshop | 2026-08-15    | Present
 Rahul Joshi    | Coding Club      | Web Development Workshop | 2026-08-15    | Absent
 Sneha Kulkarni | Coding Club      | Web Development Workshop | 2026-08-15    | Present
 Aditya Shah    | Music Club       | Singing Competition      | 2026-08-12    | Present
 Neha Patil     | Music Club       | Singing Competition      | 2026-08-12    | Present
 Karan Deshmukh | Music Club       | Singing Competition      | 2026-08-12    | Absent
 Vinit Surve    | Drama Club       | Annual Theatre Play      | 2026-08-18    | Present
 Rahul Joshi    | Drama Club       | Annual Theatre Play      | 2026-08-18    | Absent
 Karan Deshmukh | Drama Club       | Annual Theatre Play      | 2026-08-18    | Present
 Rahul Joshi    | Photography Club | Photography Exhibition   | 2026-08-22    | Present
 Sneha Kulkarni | Photography Club | Photography Exhibition   | 2026-08-22    | Present
 Neha Patil     | Photography Club | Photography Exhibition   | 2026-08-22    | Absent
 Vinit Surve    | Photography Club | Photo Walk               | 2026-08-28    | Present
 Sneha Kulkarni | Photography Club | Photo Walk               | 2026-08-28    | Present
 Aditya Shah    | Photography Club | Photo Walk               | 2026-08-28    | Absent
(19 rows)
```

### 3.4 `expense` Table, Data & Inspection (`txid 1072`–`1073`)

```sql
CREATE TABLE expense (
    expense_id INTEGER GENERATED ALWAYS AS IDENTITY,
    activity_id INTEGER NOT NULL,
    expense_description VARCHAR(200) NOT NULL,
    amount NUMERIC(12,2) NOT NULL,
    expense_date DATE NOT NULL DEFAULT CURRENT_DATE,

    CONSTRAINT pk_expense
        PRIMARY KEY (expense_id),

    CONSTRAINT fk_expense_activity
        FOREIGN KEY (activity_id)
        REFERENCES activity(activity_id),

    CONSTRAINT chk_expense_amount
        CHECK (amount > 0)
);

\d expense

INSERT INTO expense
    (activity_id, expense_description, amount, expense_date)
VALUES
    -- Coding Club
    (1, 'Hackathon prizes', 5000.00, '2026-08-10'),
    (1, 'Food and refreshments', 3500.00, '2026-08-10'),
    (2, 'Workshop materials', 2500.00, '2026-08-15'),

    -- Music Club
    (4, 'Competition prizes', 4000.00, '2026-08-12'),
    (4, 'Sound system rental', 3000.00, '2026-08-12'),
    (5, 'Instrument rental', 2000.00, '2026-08-20'),

    -- Drama Club
    (7, 'Stage decoration', 3500.00, '2026-08-18'),
    (7, 'Costumes', 4500.00, '2026-08-18'),
    (8, 'Workshop materials', 2000.00, '2026-08-25'),

    -- Photography Club
    (10, 'Exhibition printing', 4000.00, '2026-08-22'),
    (10, 'Gallery decoration', 2500.00, '2026-08-22'),
    (11, 'Transportation', 1500.00, '2026-08-28');

SELECT
    e.expense_id,
    c.club_name,
    a.activity_name,
    e.expense_description,
    e.amount,
    e.expense_date
FROM expense e
JOIN activity a ON e.activity_id = a.activity_id
JOIN club c ON a.club_id = c.club_id
ORDER BY c.club_id, e.expense_id;
```
*Verified Output:*
```text
 expense_id |    club_name     |      activity_name       |  expense_description  | amount  | expense_date 
------------+------------------+--------------------------+-----------------------+---------+--------------
          1 | Coding Club      | CodeFest Hackathon       | Hackathon prizes      | 5000.00 | 2026-08-10
          2 | Coding Club      | CodeFest Hackathon       | Food and refreshments | 3500.00 | 2026-08-10
          3 | Coding Club      | Web Development Workshop | Workshop materials    | 2500.00 | 2026-08-15
          4 | Music Club       | Singing Competition      | Competition prizes    | 4000.00 | 2026-08-12
          5 | Music Club       | Singing Competition      | Sound system rental   | 3000.00 | 2026-08-12
          6 | Music Club       | Instrumental Evening     | Instrument rental     | 2000.00 | 2026-08-20
          7 | Drama Club       | Annual Theatre Play      | Stage decoration      | 3500.00 | 2026-08-18
          8 | Drama Club       | Annual Theatre Play      | Costumes              | 4500.00 | 2026-08-18
          9 | Drama Club       | Acting Workshop          | Workshop materials    | 2000.00 | 2026-08-25
         10 | Photography Club | Photography Exhibition   | Exhibition printing   | 4000.00 | 2026-08-22
         11 | Photography Club | Photography Exhibition   | Gallery decoration    | 2500.00 | 2026-08-22
         12 | Photography Club | Photo Walk               | Transportation        | 1500.00 | 2026-08-28
(12 rows)
```

---

## Phase 4: Analytical Report Queries (Dec 12, 2026) `[VERBATIM — .psql_history]`

Chronologically, the three report queries were executed in the order **Q3 -> Q1 -> Q2** (before creating and testing `join_club()`).

### 4.1 Q3 — Club-wise Yearly Budget vs. Expenses
```sql
WITH expense_totals AS (
    SELECT
        a.club_id,
        EXTRACT(YEAR FROM e.expense_date)::INTEGER AS budget_year,
        SUM(e.amount) AS total_expenses
    FROM expense e
    JOIN activity a
        ON e.activity_id = a.activity_id
    GROUP BY
        a.club_id,
        EXTRACT(YEAR FROM e.expense_date)
)
SELECT
    c.club_name,
    cb.budget_year,
    cb.allocated_amount AS total_budget,
    COALESCE(et.total_expenses, 0) AS total_expenses,
    cb.allocated_amount -
        COALESCE(et.total_expenses, 0) AS remaining_budget
FROM club_budget cb
JOIN club c
    ON cb.club_id = c.club_id
LEFT JOIN expense_totals et
    ON cb.club_id = et.club_id
    AND cb.budget_year = et.budget_year
ORDER BY c.club_id, cb.budget_year;
```
*Verified Output:*
```text
    club_name     | budget_year | total_budget | total_expenses | remaining_budget 
------------------+-------------+--------------+----------------+------------------
 Coding Club      |        2026 |     50000.00 |       11000.00 |         39000.00
 Music Club       |        2026 |     40000.00 |        9000.00 |         31000.00
 Drama Club       |        2026 |     35000.00 |       10000.00 |         25000.00
 Photography Club |        2026 |     30000.00 |        8000.00 |         22000.00
(4 rows)
```

### 4.2 Q1 — Active Member Count per Club
```sql
SELECT
    c.club_id,
    c.club_name,
    COUNT(m.membership_id) AS total_members
FROM club c
LEFT JOIN membership m
    ON c.club_id = m.club_id
    AND m.left_date IS NULL
GROUP BY
    c.club_id,
    c.club_name
ORDER BY c.club_id;
```
*Verified Final Output (current 11-row database state, after student 5 joined Coding Club):*
```text
 club_id |    club_name     | total_members 
---------+------------------+---------------
       1 | Coding Club      |             4
       2 | Music Club       |             2
       3 | Drama Club       |             2
       4 | Photography Club |             2
(4 rows)
```
*(Note: When Q1 was originally executed prior to `CALL join_club(5, 1)`, Coding Club had `3` active members instead of `4`.)*

### 4.3 Q2 — Active Presidents and Secretaries
```sql
SELECT
    c.club_name,
    s.student_name,
    m.role,
    m.join_date
FROM membership m
JOIN student s
    ON m.student_id = s.student_id
JOIN club c
    ON m.club_id = c.club_id
WHERE m.role IN ('President', 'Secretary')
  AND m.left_date IS NULL
ORDER BY
    c.club_id,
    CASE
        WHEN m.role = 'President' THEN 1
        WHEN m.role = 'Secretary' THEN 2
    END;
```
*Verified Output:*
```text
    club_name     |  student_name  |   role    | join_date  
------------------+----------------+-----------+------------
 Coding Club      | Vinit Surve    | President | 2026-07-01
 Coding Club      | Rahul Joshi    | Secretary | 2026-07-02
 Music Club       | Aditya Shah    | President | 2026-07-01
 Music Club      | Neha Patil     | Secretary | 2026-07-04
 Drama Club       | Karan Deshmukh | President | 2026-07-05
 Photography Club | Sneha Kulkarni | President | 2026-07-07
(6 rows)
```

---

## Phase 5: Stored Procedure, Procedure Tests, Membership History & Rejoining (Dec 12, 2026 | `txid 1074`–`1077`)

### 5.1 Create `join_club()` Stored Procedure (`txid 1074`) `[VERBATIM — .psql_history]`
```sql
CREATE OR REPLACE PROCEDURE join_club(
    p_student_id INTEGER,
    p_club_id INTEGER
)
LANGUAGE plpgsql
AS $$
BEGIN
    -- Check whether student exists
    IF NOT EXISTS (
        SELECT 1
        FROM student
        WHERE student_id = p_student_id
    ) THEN
        RAISE EXCEPTION
            'Student ID % does not exist', p_student_id;
    END IF;

    -- Check whether club exists
    IF NOT EXISTS (
        SELECT 1
        FROM club
        WHERE club_id = p_club_id
    ) THEN
        RAISE EXCEPTION
            'Club ID % does not exist', p_club_id;
    END IF;

    -- Check for an existing active membership
    IF EXISTS (
        SELECT 1
        FROM membership
        WHERE student_id = p_student_id
          AND club_id = p_club_id
          AND left_date IS NULL
    ) THEN
        RAISE EXCEPTION
            'Student % already has an active membership in club %',
            p_student_id, p_club_id;
    END IF;

    -- Insert new membership
    INSERT INTO membership (student_id, club_id, role)
    VALUES (p_student_id, p_club_id, 'Member');

    RAISE NOTICE
        'Student % successfully joined club %',
        p_student_id, p_club_id;
END;
$$;
```
*Outcome:* `CREATE PROCEDURE` (`oid = 19045`).

### 5.2 Four Stored Procedure Test Scenarios (`txid 1075` + `19:41 IST` Failures)

1. **Success — Valid New Membership (`txid 1075`)** `[VERBATIM — .psql_history]`
   ```sql
   CALL join_club(5, 1);
   ```
   *Outcome:* Inserted `membership_id = 12` (`student_id = 5`, `club_id = 1`, `role = 'Member'`, `join_date = '2026-12-12'`, `left_date = NULL`) with notice `Student 5 successfully joined club 1`.

2. **Expected Failure — Duplicate Active Membership (`2026-12-12 19:41:07.053 IST`)** `[VERBATIM — .psql_history & postgresql@18.log]`
   ```sql
   CALL join_club(1, 1);
   ```
   *Logged PostgreSQL output:*
   ```text
   ERROR:  Student 1 already has an active membership in club 1
   CONTEXT:  PL/pgSQL function join_club(integer,integer) line 31 at RAISE
   ```

3. **Expected Failure — Non-Existent Student (`2026-12-12 19:41:11.674 IST`)** `[VERBATIM — .psql_history & postgresql@18.log]`
   ```sql
   CALL join_club(999, 1);
   ```
   *Logged PostgreSQL output:*
   ```text
   ERROR:  Student ID 999 does not exist
   CONTEXT:  PL/pgSQL function join_club(integer,integer) line 9 at RAISE
   ```

4. **Expected Failure — Non-Existent Club (`2026-12-12 19:41:19.096 IST`)** `[VERBATIM — .psql_history & postgresql@18.log]`
   ```sql
   CALL join_club(6, 999);
   ```
   *Logged PostgreSQL output:*
   ```text
   ERROR:  Club ID 999 does not exist
   CONTEXT:  PL/pgSQL function join_club(integer,integer) line 19 at RAISE
   ```

### 5.3 Inspection & Record Counts Check `[VERBATIM — .psql_history]`
```sql
SELECT
    s.student_name,
    c.club_name,
    m.role,
    m.join_date,
    m.left_date
FROM membership m
JOIN student s ON m.student_id = s.student_id
JOIN club c ON m.club_id = c.club_id
WHERE s.student_id = 5
ORDER BY m.membership_id;

SELECT
    (SELECT COUNT(*) FROM faculty) AS faculty_count,
    (SELECT COUNT(*) FROM club) AS club_count,
    (SELECT COUNT(*) FROM student) AS student_count,
    (SELECT COUNT(*) FROM membership) AS membership_count,
    (SELECT COUNT(*) FROM club_budget) AS budget_count,
    (SELECT COUNT(*) FROM activity) AS activity_count,
    (SELECT COUNT(*) FROM attendance) AS attendance_count,
    (SELECT COUNT(*) FROM expense) AS expense_count;
```
*Verified Current Outputs (reflecting final state after step 5.4 rejoining):*
```text
 student_name |  club_name  |   role    | join_date  | left_date  
--------------+-------------+-----------+------------+------------
 Neha Patil   | Music Club  | Secretary | 2026-07-04 | 
 Neha Patil   | Coding Club | Member    | 2026-12-12 | 2026-12-12
 Neha Patil   | Coding Club | Member    | 2026-12-12 | 
(3 rows)

 faculty_count | club_count | student_count | membership_count | budget_count | activity_count | attendance_count | expense_count 
---------------+------------+---------------+------------------+--------------+----------------+------------------+---------------
             4 |          4 |             6 |               11 |            4 |             12 |               19 |            12
(1 row)
```
*(Note: When first executed prior to step 5.4, student 5 had 2 rows and `membership_count` was `10`.)*

### 5.4 Membership History & Rejoining Test (`txid 1076`–`1077`) `[VERBATIM — .psql_history]`
```sql
UPDATE membership
SET left_date = CURRENT_DATE
WHERE student_id = 5
  AND club_id = 1
  AND left_date IS NULL;

CALL join_club(5, 1);

SELECT
    membership_id,
    student_id,
    club_id,
    role,
    join_date,
    left_date,
    CASE
        WHEN left_date IS NULL THEN 'Active'
        ELSE 'Historical'
    END AS membership_status
FROM membership
WHERE student_id = 5
  AND club_id = 1
ORDER BY membership_id;
```
*Verified Output:*
```text
 membership_id | student_id | club_id |  role  | join_date  | left_date  | membership_status 
---------------+------------+---------+--------+------------+------------+-------------------
            12 |          5 |       1 | Member | 2026-12-12 | 2026-12-12 | Historical
            13 |          5 |       1 | Member | 2026-12-12 |            | Active
(2 rows)
```

### 5.5 Duplicate Index Verification Failure (`2026-12-12 19:43:10.128 IST`) `[VERBATIM — .psql_history & postgresql@18.log]`
```sql
CREATE UNIQUE INDEX uq_active_student_club
ON membership (student_id, club_id)
WHERE left_date IS NULL;
```
*Logged PostgreSQL output:*
```text
ERROR:  relation "uq_active_student_club" already exists
```

---

## Phase 6: Referential Integrity Verification Queries (Dec 12, 2026) `[VERBATIM — .psql_history]`

Executed prior to backup (`\q` at line 317 of `~/.psql_history`):
```sql
SELECT m.* FROM membership m LEFT JOIN student s ON m.student_id = s.student_id WHERE s.student_id IS NULL;
SELECT a.* FROM activity a LEFT JOIN club c ON a.club_id = c.club_id WHERE c.club_id IS NULL;
SELECT att.* FROM attendance att LEFT JOIN student s ON att.student_id = s.student_id LEFT JOIN activity a ON att.activity_id = a.activity_id WHERE s.student_id IS NULL OR a.activity_id IS NULL;
SELECT e.* FROM expense e LEFT JOIN activity a ON e.activity_id = a.activity_id WHERE a.activity_id IS NULL;
SELECT cb.* FROM club_budget cb LEFT JOIN club c ON cb.club_id = c.club_id WHERE c.club_id IS NULL;
\q
```
*Verified Output:* `0 rows` returned by every query (zero orphaned records).

---

## Phase 7: Restore Database Verification (`student_clubs_restore_test`, Dec 12, 2026 | ~19:44–19:46 IST) `[VERBATIM — .psql_history]`

After creating `student_clubs_backup.dump` (`2026-12-12 19:44:21 IST`), creating `student_clubs_restore_test` (`txid 1078`), and restoring the archive via `pg_restore`, the following verification commands were executed in `student_clubs_restore_test`:

```sql
\dt
SELECT COUNT(*) FROM membership;
\df join_club

SELECT
    (SELECT COUNT(*) FROM faculty) AS faculty,
    (SELECT COUNT(*) FROM club) AS clubs,
    (SELECT COUNT(*) FROM student) AS students,
    (SELECT COUNT(*) FROM membership) AS memberships,
    (SELECT COUNT(*) FROM club_budget) AS budgets,
    (SELECT COUNT(*) FROM activity) AS activities,
    (SELECT COUNT(*) FROM attendance) AS attendance,
    (SELECT COUNT(*) FROM expense) AS expenses;

\sf join_club
\q
```
*Verified Outputs (`student_clubs_restore_test`):*
- `\dt`: All 8 tables present (`activity`, `attendance`, `club`, `club_budget`, `expense`, `faculty`, `membership`, `student`, owner `vinit`).
- `SELECT COUNT(*) FROM membership;`: `11`.
- `\df join_club`: `public | join_club | | IN p_student_id integer, IN p_club_id integer | proc`.
- 8-table counts query: `4 | 4 | 6 | 11 | 4 | 12 | 19 | 12` (exact match to `student_clubs`).
- `\sf join_club`: Complete `CREATE OR REPLACE PROCEDURE public.join_club(...)` definition verified.
