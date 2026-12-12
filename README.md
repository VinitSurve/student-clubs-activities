# Student Clubs & Activities — DBMS Major Case Study 65

**Course:** Master of Computer Applications (MCA 2026–2028) · Semester I — Database Management Systems (DBMS)  
**Case Study:** DBMS Major Case Study 65 — Student Clubs & Activities  
**Author:** Vinit Sandip Surve (Roll No. `150097926014`)  
**PostgreSQL Implementation:** PostgreSQL 18.6 (`student_clubs`)

---

## Overview

This repository implements, tests, and documents a normalized relational database backend in **PostgreSQL 18.6** for managing college student clubs, faculty coordinators, historical club memberships, yearly budgets, club activities, student attendance, and itemized event expenses. In addition to DDL, DML, analytical queries, and PL/pgSQL procedural logic, the repository preserves complete SQL execution provenance, negative constraint/procedure validation tests, ER modeling, 3NF normalization analysis, genuine terminal evidence screenshots, a 29-page academic project report, and a custom-format backup archive.

---

## Problem Statement & Objectives

Managing club operations in flat spreadsheets causes loss of historical records (when students leave a club or annual budgets reset), duplicate active club Presidents, broken multi-expense tracking, and accidental cross-club attendance constraints.

**Core Objectives:**
1. Analyze domain requirements and separate explicit business rules from modeling assumptions.
2. Design an Entity-Relationship (ER) model matching the PostgreSQL implementation 1-to-1.
3. Normalize the unnormalized relation `UNF_CLUB_ACTIVITY` through **1NF**, **2NF**, and **3NF (and BCNF)**.
4. Implement all 8 tables in PostgreSQL 18.6 using `GENERATED ALWAYS AS IDENTITY` primary keys, foreign keys, `CHECK` / `UNIQUE` / `NOT NULL` constraints, and partial unique indexes (`uq_active_student_club`, `uq_active_club_president`).
5. Implement analytical queries **Q1–Q3** and the **Q4** PL/pgSQL stored procedure `join_club(p_student_id, p_club_id)`.
6. Validate integrity via negative constraint tests, leave-and-rejoin history tests, referential orphan checks, and `pg_dump` / `pg_restore` verification.

---

## Technology Stack

- **Database Management System:** PostgreSQL 18.6 (Homebrew, macOS)
- **Languages:** PostgreSQL SQL (DDL, DML, CTEs) and PL/pgSQL (`join_club` stored procedure)
- **CLI Tooling:** `psql`, `createdb`, `dropdb`, `pg_dump`, `pg_restore`
- **Documentation & Diagrams:** High-resolution PNG & PDF deliverables rendered via Python + Chromium/Playwright (source files documented via academic PDFs)

---

## Project Structure

```text
student-clubs-activities/
│
├── .gitignore
├── README.md
├── student_clubs_backup.dump                      # PostgreSQL custom-format dump (-Fc, gzip, 22,099 bytes)
│
├── docs/
│   └── requirements.md                            # Case study domain specification
│
├── sql/
│   ├── 01_create_tables.sql                       # 8 tables, constraints, and 2 partial unique indexes
│   ├── 02_insert_data.sql                         # Sample records + preserved leave/rejoin history
│   ├── 03_queries.sql                             # Report queries Q1, Q2, and Q3
│   ├── 04_procedures.sql                          # PL/pgSQL stored procedure: join_club(integer, integer)
│   └── tests/
│       ├── 01_constraint_tests.sql                # Duplicate active membership, President, and DDL errors
│       ├── 02_membership_history_tests.sql        # Leave & rejoin history retention workflow
│       ├── 03_integrity_checks.sql                # 5 orphan checks, 8-table counts, and inspections
│       └── 04_procedure_tests.sql                 # All 4 join_club() scenarios (1 pass, 3 expected errors)
│
├── execution-history/
│   ├── sql-execution-log.md                       # Chronological SQL log ([VERBATIM] vs [RECONSTRUCTED])
│   └── terminal-commands.md                       # Shell, psql, pg_dump, and pg_restore commands
│
└── deliverables/
    ├── ER_Diagram.png                             # High-resolution ER diagram (PostgreSQL 18.6 schema)
    ├── ER_Diagram.pdf                             # ER diagram + 1-page model/cardinality explanation (2 pages)
    ├── Normalization.pdf                          # Complete UNF -> 1NF -> 2NF -> 3NF walkthrough (4 pages)
    ├── Student_Clubs_Activities_Project_Report.pdf # Full 22-section MCA project report (29 pages)
    └── evidence/
        ├── table_screenshots/                     # Schema catalog (\dt, \d) & live SELECT * table outputs
        ├── query_outputs/                         # Q1, Q2, and Q3 PostgreSQL terminal outputs
        ├── procedure_tests/                       # join_club() definition, 4 scenarios, rejoin & constraint tests
        └── backup_restore/                        # Referential orphan checks, pg_restore -l, & restore verification
```

---

## Database Entities & Relationships

| # | Table | Type | Key Relationships & Integrity Constraints | Verified Rows |
|---|---|---|---|---:|
| 1 | `faculty` | Strong | `pk_faculty`, `UNIQUE (email)`; coordinates `0..N` clubs | 4 |
| 2 | `club` | Strong | `pk_club`, `UNIQUE (club_name)`, `fk_club_faculty -> faculty` (`NOT NULL`) | 4 |
| 3 | `student` | Strong | `pk_student`, `UNIQUE (email)`, `NOT NULL` on `phone` | 6 |
| 4 | `membership` | Associative (`M:N`) | `pk_membership`, FKs to `student` & `club`, `role` & `date` `CHECK`s, `uq_active_student_club`, `uq_active_club_president` | 11 |
| 5 | `club_budget` | Strong | `pk_club_budget`, `fk_club_budget_club -> club`, `UNIQUE (club_id, budget_year)`, `budget_year >= 2020`, `allocated_amount >= 0` | 4 |
| 6 | `activity` | Strong | `pk_activity`, `fk_activity_club -> club` | 12 |
| 7 | `attendance` | Associative (`M:N`) | `pk_attendance`, FKs to `student` & `activity`, `UNIQUE (student_id, activity_id)`, `is_present` (`DEFAULT TRUE`) | 19 |
| 8 | `expense` | Strong | `pk_expense`, `fk_expense_activity -> activity`, `amount > 0` | 12 |

### Relationship Highlights
- **Faculty ↔ Club (`1:N`):** Each club has one mandatory faculty coordinator; a faculty member may coordinate multiple clubs (e.g., *Amit Sharma* coordinates *Coding Club* and *Drama Club*; *Sneha Desai* coordinates zero).
- **Student ↔ Club via `membership` (`M:N` + Temporal History):** Active memberships have `left_date IS NULL`; ended memberships preserve `left_date`. Two partial unique indexes prevent concurrent duplicate active memberships and enforce **at most one active President per club** (`1:1` active rule) while retaining past Presidents and allowing leave-and-rejoin cycles.
- **Club ↔ Budget (`1:N`):** Yearly allocations retain full cross-year history via `UNIQUE (club_id, budget_year)`.
- **Student ↔ Activity via `attendance` (`M:N` Open Attendance):** Directly connects registered students to activities without forcing club membership on attendees.
- **Activity ↔ Expense (`1:N`):** Allows multiple itemized positive expenditures per activity without duplicating `club_id` (preventing 3NF transitive dependency).

---

## Setup Prerequisites

- **PostgreSQL 18+** (tested on **PostgreSQL 18.6 (Homebrew)**)
- Standard CLI utilities in `$PATH`: `psql`, `createdb`, `dropdb`, `pg_dump`, `pg_restore`
- A local PostgreSQL superuser or createdb-capable role

---

## Fresh Database Setup & Execution Order

Run all scripts against a **fresh** database so existing databases (`student_clubs` and `student_clubs_restore_test`) remain unmodified:

```bash
# 1. Create a fresh target database
createdb student_clubs_fresh

# 2. Create all 8 tables, constraints, and partial unique indexes
psql -v ON_ERROR_STOP=1 -d student_clubs_fresh -f sql/01_create_tables.sql

# 3. Populate verified sample data and historical membership rows
psql -v ON_ERROR_STOP=1 -d student_clubs_fresh -f sql/02_insert_data.sql

# 4. Create the join_club(p_student_id, p_club_id) stored procedure
psql -v ON_ERROR_STOP=1 -d student_clubs_fresh -f sql/04_procedures.sql

# 5. Run analytical queries (Q1–Q3)
psql -v ON_ERROR_STOP=1 -d student_clubs_fresh -f sql/03_queries.sql
```

---

## Running Report Queries (Q1–Q3) and `join_club()` (Q4)

### Analytical Queries ([`sql/03_queries.sql`](sql/03_queries.sql))
- **Q1 — Active member count per club:** `LEFT JOIN` filtered by `m.left_date IS NULL` inside `ON` (Coding Club: `4`, Music Club: `2`, Drama Club: `2`, Photography Club: `2`).
- **Q2 — Presidents and Secretaries:** Lists all 6 active office bearers ordered by club and role priority (`President` before `Secretary`).
- **Q3 — Club-wise yearly budget vs. expenses:** Uses CTE `expense_totals` joining `expense` to `activity` and compares against `club_budget` for `budget_year = 2026` (remaining balances: `39000.00`, `31000.00`, `25000.00`, `22000.00`).

```bash
psql -v ON_ERROR_STOP=1 -d student_clubs_fresh -f sql/03_queries.sql
```

### Stored Procedure ([`sql/04_procedures.sql`](sql/04_procedures.sql))
`CALL join_club(p_student_id, p_club_id)` checks that (1) `p_student_id` exists in `student`, (2) `p_club_id` exists in `club`, and (3) no active row (`left_date IS NULL`) exists in `membership` before inserting role `'Member'` and raising `NOTICE`:

```sql
-- Example valid enrollment inside a disposable test database:
CALL join_club(6, 1);
```

---

## Running Verification Tests

Run integrity and negative tests against a **disposable test database** (e.g., `student_clubs_fresh`):

1. **Read-only orphan checks, 8-table counts, and joined inspections:**
   ```bash
   psql -v ON_ERROR_STOP=1 -d student_clubs_fresh -f sql/tests/03_integrity_checks.sql
   ```
2. **Negative constraint & DDL validation tests** (omit `ON_ERROR_STOP=1` so all 4 intentional errors are reported):
   ```bash
   psql -d student_clubs_fresh -f sql/tests/01_constraint_tests.sql
   ```
3. **Leave-and-rejoin membership history test:**
   ```bash
   psql -v ON_ERROR_STOP=1 -d student_clubs_fresh -f sql/tests/02_membership_history_tests.sql
   ```
4. **All 4 `join_club()` scenarios** (Note: `sql/02_insert_data.sql` already includes student `5`'s active membership in club `1`; to reproduce Scenario 1 succeeding against the pre-test 9-row membership state as originally logged, remove student `5`'s Coding Club test rows first on your disposable DB):
   ```bash
   psql -v ON_ERROR_STOP=1 -d student_clubs_fresh -c "DELETE FROM membership WHERE student_id = 5 AND club_id = 1;"
   psql -d student_clubs_fresh -f sql/tests/04_procedure_tests.sql
   ```

---

## Backup & Restore Verification

> **Archive Format & Safety Note:** [`student_clubs_backup.dump`](student_clubs_backup.dump) is a **PostgreSQL custom-format binary dump** (`pg_dump -Fc`, gzip-compressed, `22,099` bytes, `60` TOC entries created `2026-12-12 19:44:21 IST`), **not** a plain-text SQL script. Do **not** execute it with `psql -f`; inspect and restore it with `pg_restore`. All data in the dump consists purely of synthetic academic sample records (`@college.edu` emails and sequential placeholder phone numbers `9876543210`–`9876543215`) with no passwords, tokens, or personal credentials.

```bash
# 1. Inspect the 60 archive Table of Contents entries (read-only)
pg_restore -l student_clubs_backup.dump

# 2. Restore into a separate verification database (use --no-owner --no-privileges if restoring under a different DB role)
createdb student_clubs_restore_verify
pg_restore --no-owner --no-privileges -d student_clubs_restore_verify student_clubs_backup.dump

# 3. Verify counts and zero orphan records
psql -v ON_ERROR_STOP=1 -d student_clubs_restore_verify -f sql/tests/03_integrity_checks.sql
```

---

## Academic Deliverables, Documentation & Execution History

- **Case Study Requirements:** [docs/requirements.md](docs/requirements.md)
- **Entity-Relationship Diagram:** [deliverables/ER_Diagram.png](deliverables/ER_Diagram.png) · [deliverables/ER_Diagram.pdf](deliverables/ER_Diagram.pdf)
- **Normalization Report (UNF → 1NF → 2NF → 3NF):** [deliverables/Normalization.pdf](deliverables/Normalization.pdf)
- **Full 22-Section Project Report:** [deliverables/Student_Clubs_Activities_Project_Report.pdf](deliverables/Student_Clubs_Activities_Project_Report.pdf)
- **Terminal Evidence Screenshots:** [deliverables/evidence/](deliverables/evidence/)
- **Chronological SQL Execution Log:** [execution-history/sql-execution-log.md](execution-history/sql-execution-log.md)
- **CLI & Backup/Restore Log:** [execution-history/terminal-commands.md](execution-history/terminal-commands.md)

---

## Design Assumptions, Provenance & Limitations

- **Implementation Assumptions (Distinct from Domain Rules):** Surrogate `INTEGER GENERATED ALWAYS AS IDENTITY` primary keys with natural `UNIQUE` constraints (`faculty.email`, `club.club_name`, `student.email`); `membership.role IN ('Member', 'Secretary', 'President')`; open activity attendance allowing non-members (`attendance` references `student` & `activity` directly); lower bounds (`budget_year >= 2020`, `allocated_amount >= 0`, `amount > 0`, `left_date IS NULL OR left_date >= join_date`); extended profile/venue columns.
- **Identity Sequence Gaps Preserved:** In the original Dec 12 session, two rejected `INSERT` constraint tests (`txid 1064`, `1065`) consumed identity values `10` and `11` on `membership_membership_id_seq` before rolling back, so student `5`'s historical and rejoined rows hold `membership_id = 12` and `13` in `student_clubs` and `student_clubs_backup.dump`.
- **Execution Provenance Honesty:** `sql/01_create_tables.sql` (`faculty`, `club`, `student`) and Dec 9 initial inserts are marked `[RECONSTRUCTED]` from live catalogs/MVCC metadata (`txid 1050`–`1058`, because the Dec 9 `psql` session closed without flushing `~/.psql_history`), whereas `membership`, partial indexes, `club_budget`, `activity`, `attendance`, `expense`, Q1–Q3, `join_club()`, tests, and verification queries are preserved `[VERBATIM]` from `~/.psql_history` and PostgreSQL logs.
- **Scope Limitation:** This repository delivers the PostgreSQL relational database layer, procedural logic, verification scripts, and academic documentation only (no UI or web backend).
