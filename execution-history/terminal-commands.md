# Terminal Commands Log — Student Clubs & Activities (DBMS Major Case Study 65)

This document preserves the terminal, PostgreSQL CLI (`psql`), backup (`pg_dump`), archive inspection (`pg_restore -l`), and restore commands used for the `student_clubs` database.

> **Provenance Note:**
> - Commands marked `[VERBATIM — .zsh_history]` or `[VERBATIM — .psql_history]` were recovered directly from `~/.zsh_history` and `~/.psql_history`.
> - Commands marked `[RECONSTRUCTED FROM VERIFIED ARCHIVE & DB]` were run in a terminal session whose shell history had not yet flushed on disk; their exact behavior and timestamps are verified from `student_clubs_backup.dump` archive headers (`pg_restore -l`), `pg_database`, and the subsequent `psql` verification session in `student_clubs_restore_test`.

---

## 1. Project Setup & PostgreSQL Service Checks (Dec 9, 2026) `[VERBATIM — .zsh_history]`

```bash
mkdir -p student-clubs-activities/{docs/er-diagram,sql}
cd student-clubs-activities
touch docs/requirements.md
touch docs/normalization.md
touch README.md
touch sql/01_create_tables.sql
touch sql/02_insert_data.sql
touch sql/03_queries.sql
touch sql/04_procedures.sql
code .
psql --version
pg_isready
psql postgres
```

*Observed tool output:*
- `psql --version`: `psql (PostgreSQL) 18.6 (Homebrew)`
- Note: Running `psql` without specifying a database failed at `2026-12-09 20:35:59 IST` with `FATAL: database "vinit" does not exist` (`postgresql@18.log`), after which `psql postgres` was used to connect and create `student_clubs`.

---

## 2. Interactive `psql` Connection & Inspection Commands (Dec 12, 2026) `[VERBATIM — .psql_history]`

Used inside interactive `psql` sessions to inspect connection state, switch databases, inspect table definitions, and verify stored procedures:

```sql
-- Check active database and connection details
\conninfo

-- List tables in current schema
\dt

-- Switch to the student_clubs database
\c student_clubs

-- Inspect individual table schemas, constraints, and indexes
\d membership
\d club_budget
\d activity
\d attendance
\d expense

-- Inspect stored procedure signature and source definition
\df join_club
\sf join_club

-- Exit psql
\q
```

---

## 3. Custom-Format Backup (`pg_dump`), Inspection & Restore Testing (Dec 12, 2026)

### 3.1 Create Custom-Format Backup Archive `[RECONSTRUCTED FROM VERIFIED ARCHIVE]`

Verified archive metadata from `pg_restore -l student_clubs_backup.dump`:
- **Archive created:** `2026-12-12 19:44:21 IST`
- **Source database (`dbname`):** `student_clubs`
- **Format:** `CUSTOM` (PostgreSQL custom archive, NOT plain-text SQL)
- **Compression:** `gzip` (`60` TOC entries covering 8 tables, 8 identity sequences + `SEQUENCE SET`, constraints, 2 partial unique indexes, and procedure `join_club`)
- **Dumped by:** `pg_dump version 18.6 (Homebrew)`

Standard `pg_dump` command matching these verified archive properties:
```bash
pg_dump -Fc -d student_clubs -f student_clubs_backup.dump
```

### 3.2 Inspect Backup Archive Contents `[RECONSTRUCTED FROM VERIFIED ARCHIVE]`

To inspect the Table of Contents (TOC) of the custom-format dump without restoring or converting it:
```bash
pg_restore -l student_clubs_backup.dump
```

### 3.3 Create Separate Restore-Test Database & Restore `[RECONSTRUCTED FROM VERIFIED DB]`

Catalog metadata confirms `student_clubs_restore_test` (`oid = 19046`, `txid = 1078`, owner `vinit`, `UTF8`) was created immediately after `student_clubs_backup.dump` (`19:44:21 IST`) and populated with all 8 tables, sequences, indexes, constraints, data, and `join_club()` matching `student_clubs`:

```bash
createdb student_clubs_restore_test
pg_restore -d student_clubs_restore_test student_clubs_backup.dump
psql -d student_clubs_restore_test
```

### 3.4 Post-Restore Verification in `student_clubs_restore_test` `[VERBATIM — .psql_history]`

Executed inside `psql -d student_clubs_restore_test` before exiting at `Dec 12 19:46`:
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

---

## 4. Non-Destructive Schema & Data Comparison Commands (Verification) `[VERBATIM — Session Verification]`

Read-only comparison commands used to verify `student_clubs` and `student_clubs_restore_test` match:

```bash
# List databases on local PostgreSQL instance
psql -l

# Inspect custom-format backup archive TOC
pg_restore -l student_clubs_backup.dump

# Compare schema definitions (only formatting of chk_membership_role differs after pg_restore re-parsing)
diff -u <(pg_dump -s -d student_clubs) <(pg_dump -s -d student_clubs_restore_test)

# Compare table data across original and restored databases (identical)
diff -u <(pg_dump -a -d student_clubs) <(pg_dump -a -d student_clubs_restore_test)
```
