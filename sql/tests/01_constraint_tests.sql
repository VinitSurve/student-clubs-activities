-- ============================================================================
-- Student Clubs & Activities (DBMS Major Case Study 65)
-- File: sql/tests/01_constraint_tests.sql
-- Purpose: Constraint tests preserved verbatim from the actual execution
--          history (~/.psql_history and postgresql@18.log), followed by clearly
--          separated documentation-only constraint examples.
--
-- Note on Expected Failures:
--   Each statement in Section A is an INTENTIONAL negative test that fails at
--   the database constraint/DDL layer without inserting invalid rows. Note that
--   failed INSERTs against membership still advance membership_membership_id_seq
--   (which is why membership_id jumped from 9 to 12 in the original database).
-- ============================================================================

-- ============================================================================
-- SECTION A: ACTUAL EXECUTED CONSTRAINT & DDL FAILURE TESTS
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Test 1 [EXECUTED - 2026-12-12 19:32:32 IST]: Duplicate active membership
-- Attempt to insert an active membership for student 1 in club 1 when
-- student 1 is already active (left_date IS NULL) in club 1.
-- Expected Outcome:
--   ERROR:  duplicate key value violates unique constraint "uq_active_student_club"
--   DETAIL:  Key (student_id, club_id)=(1, 1) already exists.
-- [Verbatim from ~/.psql_history and postgresql@18.log]
-- ----------------------------------------------------------------------------
INSERT INTO membership (student_id, club_id, role, join_date)
VALUES (1, 1, 'Member', '2026-08-01');

-- ----------------------------------------------------------------------------
-- Test 2 [EXECUTED - 2026-12-12 19:32:44 IST]: Duplicate active club President
-- Attempt to insert student 2 as active President of club 2 when student 4 is
-- already the active President of club 2.
-- Expected Outcome:
--   ERROR:  duplicate key value violates unique constraint "uq_active_club_president"
--   DETAIL:  Key (club_id)=(2) already exists.
-- [Verbatim from ~/.psql_history and postgresql@18.log]
-- ----------------------------------------------------------------------------
INSERT INTO membership (student_id, club_id, role, join_date)
VALUES (2, 2, 'President', '2026-08-01');

-- ----------------------------------------------------------------------------
-- Test 3 [EXECUTED - 2026-12-12 19:43:10 IST]: Duplicate partial unique index
-- Re-running CREATE UNIQUE INDEX when uq_active_student_club already exists.
-- Expected Outcome:
--   ERROR:  relation "uq_active_student_club" already exists
-- [Verbatim from ~/.psql_history and postgresql@18.log]
-- ----------------------------------------------------------------------------
CREATE UNIQUE INDEX uq_active_student_club
ON membership (student_id, club_id)
WHERE left_date IS NULL;

-- ----------------------------------------------------------------------------
-- Test 4 [EXECUTED - 2026-12-09 23:17:17 IST]: Duplicate table creation
-- Re-running CREATE TABLE membership when membership already existed.
-- Expected Outcome:
--   ERROR:  relation "membership" already exists
-- [Verbatim from postgresql@18.log]
-- ----------------------------------------------------------------------------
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

-- ============================================================================
-- SECTION B: DOCUMENTATION-ONLY CONSTRAINT TESTS (NOT EXECUTED IN ORIGINAL LOG)
-- Kept commented out so executed history remains distinct from reference tests.
-- Note: Invalid student/club inputs were tested via CALL join_club(999, 1)
--       and CALL join_club(6, 999) in sql/tests/04_procedure_tests.sql.
-- ============================================================================

-- [DOCUMENTATION ONLY] Invalid foreign key: non-existent faculty_id in club
-- Expected Outcome:
--   ERROR:  insert or update on table "club" violates foreign key constraint "fk_club_faculty"
--   DETAIL:  Key (faculty_id)=(999) is not present in table "faculty".
-- INSERT INTO club (club_name, description, faculty_id)
-- VALUES ('Robotics Club', 'Robotics projects', 999);

-- [DOCUMENTATION ONLY] Invalid foreign key: non-existent student_id in membership
-- Expected Outcome:
--   ERROR:  insert or update on table "membership" violates foreign key constraint "fk_membership_student"
--   DETAIL:  Key (student_id)=(999) is not present in table "student".
-- INSERT INTO membership (student_id, club_id, role)
-- VALUES (999, 1, 'Member');

-- [DOCUMENTATION ONLY] Invalid role CHECK constraint on membership
-- Expected Outcome:
--   ERROR:  new row for relation "membership" violates check constraint "chk_membership_role"
-- INSERT INTO membership (student_id, club_id, role)
-- VALUES (6, 1, 'Treasurer');

-- [DOCUMENTATION ONLY] Invalid date order CHECK constraint on membership
-- Expected Outcome:
--   ERROR:  new row for relation "membership" violates check constraint "chk_membership_dates"
-- INSERT INTO membership (student_id, club_id, role, join_date, left_date)
-- VALUES (6, 1, 'Member', '2026-08-10', '2026-08-01');

-- [DOCUMENTATION ONLY] Invalid expense amount CHECK constraint
-- Expected Outcome:
--   ERROR:  new row for relation "expense" violates check constraint "chk_expense_amount"
-- INSERT INTO expense (activity_id, expense_description, amount)
-- VALUES (1, 'Invalid zero expense', 0.00);
