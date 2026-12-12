# Student Clubs & Activities — DBMS Major Case Study 65

A relational database system built in **PostgreSQL 18.6** to manage college student clubs, faculty coordinators, student memberships (with full join/leave history), yearly club budgets, club activities, student attendance, and activity expenses.

---

## Technology Stack

- **DBMS:** PostgreSQL 18.6 (Homebrew, macOS)
- **CLI & Administration:** `psql`, `createdb`, `dropdb`, `pg_dump`, `pg_restore`
- **Procedural Language:** PL/pgSQL (`join_club` stored procedure)

---

## Project Structure

```text
student-clubs-activities/
│
├── docs/
│   ├── er-diagram/                  # Reserved for ER diagram artifacts
│   ├── normalization.md             # Reserved for normalization documentation
│   └── requirements.md              # Case study functional requirements
│
├── sql/
│   ├── 01_create_tables.sql         # All 8 tables, constraints, and partial unique indexes
│   ├── 02_insert_data.sql           # Complete sample dataset + preserved membership history
│   ├── 03_queries.sql               # Required analytical report queries (Q1, Q2, Q3)
│   ├── 04_procedures.sql            # Stored procedure: join_club(p_student_id, p_club_id)
│   └── tests/
│       ├── 01_constraint_tests.sql          # Duplicate membership, President & DDL failure tests
│       ├── 02_membership_history_tests.sql  # Leave & rejoin workflow tests
│       ├── 03_integrity_checks.sql          # Orphan checks, record counts, and inspections
│       └── 04_procedure_tests.sql           # All 4 join_club() test scenarios
│
├── execution-history/
│   ├── sql-execution-log.md         # Chronological SQL log (verbatim + reconstructed audit)
│   └── terminal-commands.md         # Shell, psql, pg_dump, and pg_restore commands
│
├── README.md
└── student_clubs_backup.dump        # PostgreSQL custom-format backup archive (gzip)
```

---

## Database Structure

The database (`student_clubs`) consists of **8 normalized tables**, **2 partial unique indexes**, and **1 stored procedure**:

| # | Table | Purpose | Key Constraints & Design Highlights | Verified Rows |
|---|-------|---------|-------------------------------------|--------------:|
| 1 | `faculty` | Faculty coordinators | `pk_faculty`, `UNIQUE (email)` | 4 |
| 2 | `club` | Student clubs | `pk_club`, `UNIQUE (club_name)`, `fk_club_faculty -> faculty` | 4 |
| 3 | `student` | Enrolled students | `pk_student`, `UNIQUE (email)`, `NOT NULL` on `phone` | 6 |
| 4 | `membership` | Club memberships & history | `pk_membership`, FKs to `student` & `club`, role & date `CHECK`s, partial unique indexes `uq_active_student_club` & `uq_active_club_president` | 11 |
| 5 | `club_budget` | Yearly budget allocations | `pk_club_budget`, `UNIQUE (club_id, budget_year)`, `budget_year >= 2020`, `allocated_amount >= 0` | 4 |
| 6 | `activity` | Events conducted by clubs | `pk_activity`, `fk_activity_club -> club` | 12 |
| 7 | `attendance` | Student activity attendance | `pk_attendance`, FKs to `student` & `activity`, `UNIQUE (student_id, activity_id)` | 19 |
| 8 | `expense` | Activity expense records | `pk_expense`, `fk_expense_activity -> activity`, `amount > 0` | 12 |

### Key Design Highlights

1. **Historical Memberships + Active Uniqueness (`membership`)**:
   - `uq_active_student_club` (`UNIQUE (student_id, club_id) WHERE left_date IS NULL`) prevents duplicate active memberships while allowing students to leave (`left_date` populated) and rejoin later.
   - `uq_active_club_president` (`UNIQUE (club_id) WHERE role = 'President' AND left_date IS NULL`) enforces one active President per club at any point in time while retaining past Presidents.
2. **Yearly Budget Retention (`club_budget`)**:
   - Stores one budget record per `(club_id, budget_year)` so prior years' allocations are preserved alongside current budgets.

---

## Execution Order (Fresh Database Rebuild)

To recreate the complete database cleanly in a **new** database (without modifying the original `student_clubs` or `student_clubs_restore_test`):

```bash
# 1. Create a fresh database
createdb student_clubs_fresh

# 2. Create tables, constraints, and partial unique indexes
psql -v ON_ERROR_STOP=1 -d student_clubs_fresh -f sql/01_create_tables.sql

# 3. Populate sample records and preserved membership history
psql -v ON_ERROR_STOP=1 -d student_clubs_fresh -f sql/02_insert_data.sql

# 4. Create the join_club() stored procedure
psql -v ON_ERROR_STOP=1 -d student_clubs_fresh -f sql/04_procedures.sql

# 5. Run the three analytical report queries
psql -v ON_ERROR_STOP=1 -d student_clubs_fresh -f sql/03_queries.sql
```

### Running Integrity & Test Scripts

- **Read-only integrity & count checks** (safe to run anytime):
  ```bash
  psql -v ON_ERROR_STOP=1 -d student_clubs_fresh -f sql/tests/03_integrity_checks.sql
  ```
- **Negative constraint tests** (omit `ON_ERROR_STOP=1` so PostgreSQL reports each expected constraint error and continues):
  ```bash
  psql -d student_clubs_fresh -f sql/tests/01_constraint_tests.sql
  ```
- **Procedure & membership history tests** (note: mutates test rows in `membership` on the target test database; run only on a disposable test database):
  ```bash
  psql -d student_clubs_fresh -f sql/tests/04_procedure_tests.sql
  psql -d student_clubs_fresh -f sql/tests/02_membership_history_tests.sql
  ```

---

## Running Reports and the Stored Procedure

### Report Queries (`sql/03_queries.sql`)
- **Q1 — Active member count per club:** Uses `LEFT JOIN` filtered by `m.left_date IS NULL` so every club is shown with its active headcount.
- **Q2 — Presidents and Secretaries:** Lists active office bearers (`role IN ('President', 'Secretary') AND left_date IS NULL`) ordered by club and role priority.
- **Q3 — Club-wise yearly budget versus expenses:** Uses a CTE (`expense_totals`) grouping expenses by `club_id` and `EXTRACT(YEAR FROM expense_date)` and computes `remaining_budget`.

Run directly via:
```bash
psql -d student_clubs -f sql/03_queries.sql
```

### Stored Procedure (`join_club`)
Defined in [sql/04_procedures.sql](sql/04_procedures.sql) as `CALL join_club(p_student_id, p_club_id)`:
1. Validates that `p_student_id` exists in `student`.
2. Validates that `p_club_id` exists in `club`.
3. Validates that no active membership (`left_date IS NULL`) already exists for `(p_student_id, p_club_id)`.
4. Inserts a new active `'Member'` record and emits a `NOTICE`.

Example call (in a test database):
```sql
CALL join_club(6, 1);
```

---

## Inspecting and Restoring the Backup

> **Important Format Note:** `student_clubs_backup.dump` is a **PostgreSQL custom-format dump** (`-Fc`, gzip-compressed, created `2026-12-12 19:44:21 IST`), **not** a plain-text SQL script. Do **not** run it with `psql -f`; use `pg_restore` instead.

### Inspect Backup Contents (Without Modifying Any Database)

```bash
# List the Table of Contents (60 archive entries)
pg_restore -l student_clubs_backup.dump

# Optional: inspect SQL DDL/DML generated from the archive to stdout
pg_restore -f - student_clubs_backup.dump | head -n 60
```

### Restore Into a Separate Test Database

```bash
# Create a separate target database (keep original student_clubs untouched)
createdb student_clubs_restore_verify

# Restore schema, data, indexes, constraints, sequences, and join_club()
pg_restore -d student_clubs_restore_verify student_clubs_backup.dump

# Verify restored objects and counts
psql -d student_clubs_restore_verify -f sql/tests/03_integrity_checks.sql
```

*(The project already contains an existing restored database named `student_clubs_restore_test` created from `student_clubs_backup.dump` for reference.)*

---

## Execution History & Evidence

Full chronological documentation of all executed and reconstructed SQL statements, expected failures, PostgreSQL log evidence, and CLI commands is preserved in:
- [execution-history/sql-execution-log.md](execution-history/sql-execution-log.md)
- [execution-history/terminal-commands.md](execution-history/terminal-commands.md)
