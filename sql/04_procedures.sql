-- ============================================================================
-- Student Clubs & Activities (DBMS Major Case Study 65)
-- File: sql/04_procedures.sql
-- Database: student_clubs (PostgreSQL 18.6)
-- Purpose: Define the join_club(p_student_id, p_club_id) stored procedure
--          preserved verbatim from ~/.psql_history and pg_dump (Dec 12, 2026;
--          txid 1074).
-- ============================================================================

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
