-- ============================================================================
-- Student Clubs & Activities (DBMS Major Case Study 65)
-- File: sql/tests/03_integrity_checks.sql
-- Purpose: Referential integrity (orphan row), record count, and data
--          inspection queries preserved verbatim from ~/.psql_history
--          (Dec 12, 2026).
-- ============================================================================

-- ============================================================================
-- SECTION A: EXECUTED REFERENTIAL INTEGRITY (ORPHAN CHECK) QUERIES
-- Expected Outcome for all 5 queries: 0 rows returned (zero orphaned records).
-- [Verbatim from ~/.psql_history]
-- ============================================================================

-- 1. Check membership rows for missing student references
SELECT m.*
FROM membership m
LEFT JOIN student s ON m.student_id = s.student_id
WHERE s.student_id IS NULL;

-- 2. Check activity rows for missing club references
SELECT a.*
FROM activity a
LEFT JOIN club c ON a.club_id = c.club_id
WHERE c.club_id IS NULL;

-- 3. Check attendance rows for missing student or activity references
SELECT att.*
FROM attendance att
LEFT JOIN student s ON att.student_id = s.student_id
LEFT JOIN activity a ON att.activity_id = a.activity_id
WHERE s.student_id IS NULL
   OR a.activity_id IS NULL;

-- 4. Check expense rows for missing activity references
SELECT e.*
FROM expense e
LEFT JOIN activity a ON e.activity_id = a.activity_id
WHERE a.activity_id IS NULL;

-- 5. Check club_budget rows for missing club references
SELECT cb.*
FROM club_budget cb
LEFT JOIN club c ON cb.club_id = c.club_id
WHERE c.club_id IS NULL;

-- ============================================================================
-- SECTION B: EXECUTED RECORD COUNT VERIFICATION QUERIES
-- Expected Outcome (single row):
--   faculty: 4, club: 4, student: 6, membership: 11,
--   club_budget: 4, activity: 12, attendance: 19, expense: 12.
-- [Verbatim from ~/.psql_history]
-- ============================================================================

-- Executed on student_clubs after membership history & rejoining tests
SELECT
    (SELECT COUNT(*) FROM faculty) AS faculty_count,
    (SELECT COUNT(*) FROM club) AS club_count,
    (SELECT COUNT(*) FROM student) AS student_count,
    (SELECT COUNT(*) FROM membership) AS membership_count,
    (SELECT COUNT(*) FROM club_budget) AS budget_count,
    (SELECT COUNT(*) FROM activity) AS activity_count,
    (SELECT COUNT(*) FROM attendance) AS attendance_count,
    (SELECT COUNT(*) FROM expense) AS expense_count;

-- Executed on student_clubs_restore_test after pg_restore verification
SELECT
    (SELECT COUNT(*) FROM faculty) AS faculty,
    (SELECT COUNT(*) FROM club) AS clubs,
    (SELECT COUNT(*) FROM student) AS students,
    (SELECT COUNT(*) FROM membership) AS memberships,
    (SELECT COUNT(*) FROM club_budget) AS budgets,
    (SELECT COUNT(*) FROM activity) AS activities,
    (SELECT COUNT(*) FROM attendance) AS attendance,
    (SELECT COUNT(*) FROM expense) AS expenses;

-- ============================================================================
-- SECTION C: EXECUTED DATA INSPECTION QUERIES
-- Queries run immediately after inserting sample records into each table.
-- [Verbatim from ~/.psql_history]
-- ============================================================================

-- Inspect membership rows joined with student and club names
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

-- Inspect club_budget rows joined with club names
SELECT
    cb.budget_id,
    c.club_name,
    cb.budget_year,
    cb.allocated_amount
FROM club_budget cb
JOIN club c ON cb.club_id = c.club_id
ORDER BY cb.club_id, cb.budget_year;

-- Inspect activity rows joined with club names
SELECT
    a.activity_id,
    c.club_name,
    a.activity_name,
    a.activity_date,
    a.venue
FROM activity a
JOIN club c ON a.club_id = c.club_id
ORDER BY a.activity_id;

-- Inspect attendance rows with human-readable Present/Absent status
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

-- Inspect expense rows joined with activity and club names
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

-- ============================================================================
-- SECTION D: DOCUMENTATION-ONLY INTEGRITY CHECKS (NOT IN ORIGINAL LOG)
-- Additional FK edges for completeness.
-- ============================================================================

-- [DOCUMENTATION ONLY] Check club rows for missing faculty coordinator references
-- Expected Outcome: 0 rows
-- SELECT c.*
-- FROM club c
-- LEFT JOIN faculty f ON c.faculty_id = f.faculty_id
-- WHERE f.faculty_id IS NULL;

-- [DOCUMENTATION ONLY] Check membership rows for missing club references
-- Expected Outcome: 0 rows
-- SELECT m.*
-- FROM membership m
-- LEFT JOIN club c ON m.club_id = c.club_id
-- WHERE c.club_id IS NULL;
