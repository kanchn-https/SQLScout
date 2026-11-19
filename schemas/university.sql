-- University: students enroll in courses, courses belong to departments

CREATE TABLE departments (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL
);

CREATE TABLE students (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  dept_id INTEGER NOT NULL REFERENCES departments(id),
  year INTEGER NOT NULL
);

CREATE TABLE courses (
  id INTEGER PRIMARY KEY,
  title TEXT NOT NULL,
  dept_id INTEGER NOT NULL REFERENCES departments(id),
  credits INTEGER NOT NULL
);

CREATE TABLE enrollments (
  id INTEGER PRIMARY KEY,
  student_id INTEGER NOT NULL REFERENCES students(id),
  course_id INTEGER NOT NULL REFERENCES courses(id),
  semester TEXT NOT NULL,
  grade REAL            -- out of 10
);

INSERT INTO departments (name) VALUES
  ('Computer Science'), ('Electronics'), ('Mathematics'), ('Design');

INSERT INTO students (name, dept_id, year) VALUES
  ('Anvi Joshi',     1, 3), ('Harsh Mehta',   1, 2), ('Riya Kapoor',   1, 3),
  ('Yash Bansal',    2, 1), ('Naina Roy',     2, 4), ('Arjun Pillai',  3, 2),
  ('Kriti Saxon',    3, 3), ('Vivek Chauhan', 4, 1), ('Simran Kaur',   4, 2),
  ('Manav Tiwari',   1, 4), ('Diya Menon',    2, 2), ('Rahul Dutta',   3, 1);

INSERT INTO courses (title, dept_id, credits) VALUES
  ('Data Structures',       1, 4),
  ('Database Systems',      1, 4),
  ('Operating Systems',     1, 3),
  ('Digital Circuits',      2, 3),
  ('Signals and Systems',   2, 4),
  ('Linear Algebra',        3, 3),
  ('Probability',           3, 4),
  ('Visual Design',         4, 2);

-- 400 random enrollments
WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 400)
INSERT INTO enrollments (student_id, course_id, semester, grade)
SELECT 1 + abs(random()) % 12,
       1 + abs(random()) % 8,
       CASE abs(random()) % 3 WHEN 0 THEN '2025-Fall' WHEN 1 THEN '2026-Spring' ELSE '2026-Fall' END,
       round(4 + (abs(random()) % 600) / 100.0, 1)
FROM n;
