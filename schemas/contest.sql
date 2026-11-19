-- Coding contest: users submit solutions to problems

CREATE TABLE users (
  id INTEGER PRIMARY KEY,
  handle TEXT NOT NULL,
  country TEXT,
  rating INTEGER
);

CREATE TABLE problems (
  id INTEGER PRIMARY KEY,
  title TEXT NOT NULL,
  difficulty INTEGER NOT NULL,   -- 800 (easy) to 2000 (hard)
  tag TEXT
);

CREATE TABLE submissions (
  id INTEGER PRIMARY KEY,
  user_id INTEGER NOT NULL REFERENCES users(id),
  problem_id INTEGER NOT NULL REFERENCES problems(id),
  verdict TEXT NOT NULL,         -- AC, WA, TLE or RE
  language TEXT NOT NULL,
  submitted_at TEXT NOT NULL
);

INSERT INTO users (handle, country, rating) VALUES
  ('bit_wizard',   'India',   1850),
  ('segtree_fan',  'India',   1620),
  ('dp_dreamer',   'Japan',   1710),
  ('graph_guru',   'Germany', 1940),
  ('lazy_coder',   'Brazil',  1210),
  ('mod_1e9_7',    'India',   1480),
  ('two_pointers', 'Poland',  1590),
  ('newbie_nina',  'USA',     980),
  ('binary_bob',   'Canada',  1330),
  ('greedy_gita',  'India',   1550);

INSERT INTO problems (title, difficulty, tag) VALUES
  ('Two Sum Again',          800,  'arrays'),
  ('Balanced Brackets',      900,  'stacks'),
  ('Shortest Route',         1300, 'graphs'),
  ('Coin Combos',            1200, 'dp'),
  ('Range Minimum',          1500, 'segment tree'),
  ('Prime Pairs',            1100, 'math'),
  ('Longest Increasing Run', 1000, 'dp'),
  ('Tree Diameter',          1400, 'graphs'),
  ('Binary Search the Answer', 1600, 'binary search'),
  ('Substring Count',        1700, 'strings'),
  ('Modular Power',          1250, 'math'),
  ('Scheduling Jobs',        1800, 'greedy');

-- 1500 random submissions
WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 1500)
INSERT INTO submissions (user_id, problem_id, verdict, language, submitted_at)
SELECT 1 + abs(random()) % 10,
       1 + abs(random()) % 12,
       CASE abs(random()) % 5 WHEN 0 THEN 'AC' WHEN 1 THEN 'AC' WHEN 2 THEN 'WA' WHEN 3 THEN 'TLE' ELSE 'RE' END,
       CASE abs(random()) % 3 WHEN 0 THEN 'C++' WHEN 1 THEN 'Python' ELSE 'Java' END,
       datetime('2026-06-01', '+' || (abs(random()) % 100000) || ' minutes')
FROM n;
