-- ============================================================================
-- Student Clubs & Activities (DBMS Major Case Study 65)
-- File: sql/01_create_tables.sql
-- Database: student_clubs (PostgreSQL 18.6)
-- Purpose: Create all 8 tables, primary/foreign keys, CHECK/UNIQUE constraints,
--          and partial unique indexes in dependency order.
--
-- Provenance Note:
--   - Tables 1-3 (faculty, club, student) are reconstructed from the verified
--     PostgreSQL schema and system catalogs (Dec 9, 2026 session; txid 1051-1058).
--     Historically, student.phone was altered to NOT NULL in txid 1058 after
--     correcting student 5's phone number in txid 1057; here NOT NULL is
--     included directly so a fresh rebuild matches the final verified schema.
--   - Table 4 (membership) is preserved verbatim from postgresql@18.log.
--   - Partial unique indexes and Tables 5-8 (club_budget, activity, attendance,
--     expense) are preserved verbatim from ~/.psql_history (Dec 12, 2026).
-- ============================================================================

-- 1. Faculty coordinators (must exist before club references faculty_id)
-- [Reconstructed from verified schema; txid 1051]
CREATE TABLE faculty (
    faculty_id INTEGER GENERATED ALWAYS AS IDENTITY,
    faculty_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    department VARCHAR(100) NOT NULL,

    CONSTRAINT pk_faculty
        PRIMARY KEY (faculty_id)
);

-- 2. Student clubs (each club is coordinated by one faculty member)
-- [Reconstructed from verified schema; txid 1052]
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

-- 3. Registered students
-- [Reconstructed from verified schema; txid 1055 + txid 1058]
-- Historical note: Originally created without NOT NULL on phone (txid 1055);
-- tightened via ALTER TABLE student ALTER COLUMN phone SET NOT NULL (txid 1058).
CREATE TABLE student (
    student_id INTEGER GENERATED ALWAYS AS IDENTITY,
    student_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    phone VARCHAR(15) NOT NULL,
    department VARCHAR(100) NOT NULL,

    CONSTRAINT pk_student
        PRIMARY KEY (student_id)
);

-- 4. Student club memberships (retains full historical join/leave timeline)
-- [Verbatim from postgresql@18.log; txid 1059]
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

-- Partial unique indexes on membership:
-- Allow a student to leave (left_date IS NOT NULL) and rejoin later while
-- preventing duplicate active memberships and multiple concurrent Presidents.
-- [Verbatim from ~/.psql_history; txid 1061-1062]
CREATE UNIQUE INDEX uq_active_student_club
ON membership (student_id, club_id)
WHERE left_date IS NULL;

CREATE UNIQUE INDEX uq_active_club_president
ON membership (club_id)
WHERE role = 'President'
  AND left_date IS NULL;

-- 5. Yearly club budgets (one budget row per club per year; history retained)
-- [Verbatim from ~/.psql_history; txid 1066]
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

-- 6. Club activities and events
-- [Verbatim from ~/.psql_history; txid 1068]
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

-- 7. Student attendance per activity (one record per student per activity)
-- [Verbatim from ~/.psql_history; txid 1070]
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

-- 8. Activity expenses (must be strictly positive amounts)
-- [Verbatim from ~/.psql_history; txid 1072]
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
