-- ============================================================================
-- Student Clubs & Activities (DBMS Major Case Study 65)
-- File: sql/tests/04_procedure_tests.sql
-- Purpose: Stored procedure tests for join_club(p_student_id, p_club_id)
--          covering all 4 executed scenarios, preserved verbatim from
--          ~/.psql_history and postgresql@18.log (Dec 12, 2026).
--
-- Prerequisite Note for Scenario 1:
--   When originally executed against the 9-row initial membership dataset,
--   student 5 had no active membership in club 1, so CALL join_club(5, 1)
--   succeeded. If executed on a database already populated with all 11 rows
--   from sql/02_insert_data.sql (where student 5 is already active in club 1),
--   Scenario 1 will raise the active-membership exception unless student 5's
--   active Coding Club row is first ended (see 02_membership_history_tests.sql).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Scenario 1 [EXECUTED - Success]: Valid student joining a new club
-- Expected Outcome (when student 5 is not active in club 1):
--   NOTICE:  Student 5 successfully joined club 1
--   CALL
--   (Inserts a new active membership with role = 'Member', join_date = CURRENT_DATE)
-- [Verbatim from ~/.psql_history; txid 1075]
-- ----------------------------------------------------------------------------
CALL join_club(5, 1);

-- ----------------------------------------------------------------------------
-- Scenario 2 [EXECUTED - 2026-12-12 19:41:07 IST]: Duplicate active membership
-- Student 1 is already active in club 1 (President since 2026-07-01).
-- Expected Outcome:
--   ERROR:  Student 1 already has an active membership in club 1
--   CONTEXT:  PL/pgSQL function join_club(integer,integer) line 31 at RAISE
-- [Verbatim from ~/.psql_history and postgresql@18.log]
-- ----------------------------------------------------------------------------
CALL join_club(1, 1);

-- ----------------------------------------------------------------------------
-- Scenario 3 [EXECUTED - 2026-12-12 19:41:11 IST]: Non-existent student ID
-- Student 999 does not exist in student table (prevents invalid student FK).
-- Expected Outcome:
--   ERROR:  Student ID 999 does not exist
--   CONTEXT:  PL/pgSQL function join_club(integer,integer) line 9 at RAISE
-- [Verbatim from ~/.psql_history and postgresql@18.log]
-- ----------------------------------------------------------------------------
CALL join_club(999, 1);

-- ----------------------------------------------------------------------------
-- Scenario 4 [EXECUTED - 2026-12-12 19:41:19 IST]: Non-existent club ID
-- Club 999 does not exist in club table (prevents invalid club FK).
-- Expected Outcome:
--   ERROR:  Club ID 999 does not exist
--   CONTEXT:  PL/pgSQL function join_club(integer,integer) line 19 at RAISE
-- [Verbatim from ~/.psql_history and postgresql@18.log]
-- ----------------------------------------------------------------------------
CALL join_club(6, 999);

-- ----------------------------------------------------------------------------
-- Verification Query [EXECUTED]: Inspect student 5's memberships after Scenario 1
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
