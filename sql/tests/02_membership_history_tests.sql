-- ============================================================================
-- Student Clubs & Activities (DBMS Major Case Study 65)
-- File: sql/tests/02_membership_history_tests.sql
-- Purpose: Membership history and rejoining tests preserved verbatim from
--          ~/.psql_history (Dec 12, 2026).
--
-- Execution Context & Prerequisite Note:
--   In the original Dec 12 session, student 5 (Neha Patil) first joined
--   club 1 (Coding Club) via CALL join_club(5, 1), producing membership_id = 12.
--   The statements below then marked that membership as ended (left_date =
--   CURRENT_DATE), allowed student 5 to rejoin club 1 via CALL join_club(5, 1)
--   (creating membership_id = 13), and verified both Historical and Active rows
--   coexist without violating uq_active_student_club.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Step 1 [EXECUTED]: Inspect student 5's memberships before leaving club 1
-- Expected Outcome:
--   Shows Neha Patil's active Secretary role in Music Club (join_date
--   2026-07-04, left_date NULL) and her active Member role in Coding Club
--   (join_date 2026-12-12, left_date NULL).
-- [Verbatim from ~/.psql_history]
-- ----------------------------------------------------------------------------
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

-- ----------------------------------------------------------------------------
-- Step 2 [EXECUTED]: Mark student 5's active membership in club 1 as left
-- Expected Outcome:
--   UPDATE 1 (sets left_date = CURRENT_DATE on the active Coding Club row).
-- [Verbatim from ~/.psql_history; txid 1076]
-- ----------------------------------------------------------------------------
UPDATE membership
SET left_date = CURRENT_DATE
WHERE student_id = 5
  AND club_id = 1
  AND left_date IS NULL;

-- ----------------------------------------------------------------------------
-- Step 3 [EXECUTED]: Rejoin student 5 to club 1 using join_club()
-- Expected Outcome:
--   CALL succeeds with NOTICE: Student 5 successfully joined club 1
--   Succeeds because uq_active_student_club applies only WHERE left_date IS NULL;
--   the prior row now has a non-null left_date and is retained as history.
-- [Verbatim from ~/.psql_history; txid 1077]
-- ----------------------------------------------------------------------------
CALL join_club(5, 1);

-- ----------------------------------------------------------------------------
-- Step 4 [EXECUTED]: Verify preserved membership history and new active row
-- Expected Outcome:
--   Returns 2 rows for (student_id = 5, club_id = 1):
--     - Earlier row: left_date = CURRENT_DATE, membership_status = 'Historical'
--     - Newer row:   left_date IS NULL,       membership_status = 'Active'
-- [Verbatim from ~/.psql_history]
-- ----------------------------------------------------------------------------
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
