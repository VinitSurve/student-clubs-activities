-- ============================================================================
-- Student Clubs & Activities (DBMS Major Case Study 65)
-- File: sql/03_queries.sql
-- Database: student_clubs (PostgreSQL 18.6)
-- Purpose: Analytical report queries (Q1, Q2, Q3) preserved verbatim from
--          ~/.psql_history (Dec 12, 2026).
--
-- Chronological Note:
--   In the interactive Dec 12 session, these queries were executed in the
--   sequence Q3 -> Q1 -> Q2; they are ordered Q1, Q2, Q3 here for reporting.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Q1: Active member count per club
-- Purpose: Count active memberships (left_date IS NULL) for each club using
--          LEFT JOIN so clubs with zero active members still appear.
-- [Verbatim from ~/.psql_history]
-- ----------------------------------------------------------------------------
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

-- ----------------------------------------------------------------------------
-- Q2: Presidents and Secretaries
-- Purpose: List current office bearers (active President and Secretary roles)
--          for each club, ordered by club and role hierarchy.
-- [Verbatim from ~/.psql_history]
-- ----------------------------------------------------------------------------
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

-- ----------------------------------------------------------------------------
-- Q3: Club-wise yearly budget versus expenses
-- Purpose: Aggregate activity expenses per club and year via a CTE and compare
--          against yearly allocated budgets to compute remaining budget.
-- [Verbatim from ~/.psql_history]
-- ----------------------------------------------------------------------------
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
