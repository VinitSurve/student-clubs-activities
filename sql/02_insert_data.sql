-- ============================================================================
-- Student Clubs & Activities (DBMS Major Case Study 65)
-- File: sql/02_insert_data.sql
-- Database: student_clubs (PostgreSQL 18.6)
-- Purpose: Populate all 8 tables with the complete sample and membership
--          history data matching the verified original database counts:
--            faculty (4), club (4), student (6), membership (11),
--            club_budget (4), activity (12), attendance (19), expense (12).
--
-- Provenance Note:
--   - Inserts for faculty, club, and student are reconstructed from the
--     verified live database rows (Dec 9, 2026; txid 1053, 1054, 1056+1057).
--   - Inserts for membership (initial 9 rows), club_budget, activity,
--     attendance, and expense are verbatim from ~/.psql_history (Dec 12, 2026).
--   - The final 2 membership rows preserve the historical leave-and-rejoin
--     records created for student 5 in club 1 during Dec 12 procedure testing.
-- ============================================================================

-- 1. Faculty records (4 rows)
-- [Reconstructed from verified live data; txid 1053]
INSERT INTO faculty (faculty_name, email, department)
VALUES
    ('Amit Sharma', 'amit.sharma@college.edu', 'Computer Science'),
    ('Priya Patil', 'priya.patil@college.edu', 'Information Technology'),
    ('Rahul Mehta', 'rahul.mehta@college.edu', 'Electronics'),
    ('Sneha Desai', 'sneha.desai@college.edu', 'Computer Science');

-- 2. Club records (4 rows)
-- [Reconstructed from verified live data; txid 1054]
INSERT INTO club (club_name, description, faculty_id)
VALUES
    ('Coding Club', 'Programming and development activities', 1),
    ('Music Club', 'Music and cultural performances', 2),
    ('Drama Club', 'Theatre and acting activities', 1),
    ('Photography Club', 'Photography and visual arts', 3);

-- 3. Student records (6 rows)
-- [Reconstructed from verified live data; txid 1056 + phone correction in txid 1057]
-- Historical note: Student 5 (Neha Patil) had her phone corrected/populated to
-- '9876543214' via UPDATE in txid 1057 prior to setting phone NOT NULL.
INSERT INTO student (student_name, email, phone, department)
VALUES
    ('Vinit Surve', 'vinit@college.edu', '9876543210', 'MCA'),
    ('Rahul Joshi', 'rahul@college.edu', '9876543211', 'MCA'),
    ('Sneha Kulkarni', 'sneha@college.edu', '9876543212', 'BCA'),
    ('Aditya Shah', 'aditya@college.edu', '9876543213', 'MCA'),
    ('Neha Patil', 'neha@college.edu', '9876543214', 'BCA'),
    ('Karan Deshmukh', 'karan@college.edu', '9876543215', 'BSc IT');

-- 4. Initial Membership records (9 rows)
-- [Verbatim from ~/.psql_history; txid 1063]
INSERT INTO membership (student_id, club_id, role, join_date)
VALUES
    (1, 1, 'President',  '2026-07-01'),
    (2, 1, 'Secretary',  '2026-07-02'),
    (3, 1, 'Member',     '2026-07-03'),

    (4, 2, 'President',  '2026-07-01'),
    (5, 2, 'Secretary',  '2026-07-04'),

    (6, 3, 'President',  '2026-07-05'),
    (1, 3, 'Member',     '2026-07-06'),

    (3, 4, 'President',  '2026-07-07'),
    (2, 4, 'Member',     '2026-07-08');

-- Preserved Membership History records for Student 5 in Club 1 (2 rows; total = 11)
-- [Reconstructed INSERT preserving the rows produced on Dec 12 via:
--  CALL join_club(5, 1) -> UPDATE left_date = CURRENT_DATE -> CALL join_club(5, 1).
--  In the original database these hold membership_id 12 and 13 because two prior
--  failed constraint tests consumed identity values 10 and 11.]
INSERT INTO membership (student_id, club_id, role, join_date, left_date)
VALUES
    (5, 1, 'Member', '2026-12-12', '2026-12-12'),
    (5, 1, 'Member', '2026-12-12', NULL);

-- 5. Yearly Club Budget records (4 rows)
-- [Verbatim from ~/.psql_history; txid 1067]
INSERT INTO club_budget (club_id, budget_year, allocated_amount)
VALUES
    (1, 2026, 50000.00),
    (2, 2026, 40000.00),
    (3, 2026, 35000.00),
    (4, 2026, 30000.00);

-- 6. Activity records (12 rows)
-- [Verbatim from ~/.psql_history; txid 1069]
INSERT INTO activity
    (club_id, activity_name, description, activity_date, venue)
VALUES
    (1, 'CodeFest Hackathon', 'Inter-college coding competition', '2026-08-10', 'Auditorium'),
    (1, 'Web Development Workshop', 'Hands-on HTML, CSS and JavaScript workshop', '2026-08-15', 'Computer Lab 1'),
    (1, 'DSA Challenge', 'Competitive programming contest', '2026-09-05', 'Computer Lab 2'),

    (2, 'Singing Competition', 'Solo and group singing competition', '2026-08-12', 'Music Hall'),
    (2, 'Instrumental Evening', 'Live instrumental music performances', '2026-08-20', 'Auditorium'),
    (2, 'Music Workshop', 'Introduction to music composition', '2026-09-10', 'Music Room'),

    (3, 'Annual Theatre Play', 'Annual student theatre performance', '2026-08-18', 'Main Stage'),
    (3, 'Acting Workshop', 'Practical acting and expression workshop', '2026-08-25', 'Drama Room'),
    (3, 'Street Play', 'Social awareness street theatre', '2026-09-12', 'College Ground'),

    (4, 'Photography Exhibition', 'Student photography exhibition', '2026-08-22', 'Art Gallery'),
    (4, 'Photo Walk', 'Outdoor photography activity', '2026-08-28', 'College Campus'),
    (4, 'Editing Workshop', 'Introduction to photo editing', '2026-09-15', 'Media Lab');

-- 7. Attendance records (19 rows)
-- [Verbatim from ~/.psql_history; txid 1071]
INSERT INTO attendance (student_id, activity_id, is_present)
VALUES
    (1, 1, TRUE),
    (2, 1, TRUE),
    (3, 1, FALSE),
    (4, 1, TRUE),

    (1, 2, TRUE),
    (2, 2, FALSE),
    (3, 2, TRUE),

    (4, 4, TRUE),
    (5, 4, TRUE),
    (6, 4, FALSE),

    (1, 7, TRUE),
    (6, 7, TRUE),
    (2, 7, FALSE),

    (3, 10, TRUE),
    (2, 10, TRUE),
    (5, 10, FALSE),

    (1, 11, TRUE),
    (3, 11, TRUE),
    (4, 11, FALSE);

-- 8. Expense records (12 rows)
-- [Verbatim from ~/.psql_history; txid 1073]
INSERT INTO expense
    (activity_id, expense_description, amount, expense_date)
VALUES
    -- Coding Club
    (1, 'Hackathon prizes', 5000.00, '2026-08-10'),
    (1, 'Food and refreshments', 3500.00, '2026-08-10'),
    (2, 'Workshop materials', 2500.00, '2026-08-15'),

    -- Music Club
    (4, 'Competition prizes', 4000.00, '2026-08-12'),
    (4, 'Sound system rental', 3000.00, '2026-08-12'),
    (5, 'Instrument rental', 2000.00, '2026-08-20'),

    -- Drama Club
    (7, 'Stage decoration', 3500.00, '2026-08-18'),
    (7, 'Costumes', 4500.00, '2026-08-18'),
    (8, 'Workshop materials', 2000.00, '2026-08-25'),

    -- Photography Club
    (10, 'Exhibition printing', 4000.00, '2026-08-22'),
    (10, 'Gallery decoration', 2500.00, '2026-08-22'),
    (11, 'Transportation', 1500.00, '2026-08-28');
