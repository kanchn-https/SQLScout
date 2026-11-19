# SQL Sandbox

A small local web app to practice SQL. Pick a sample database, write a query,
and see the result, the query plan, and warnings about common mistakes.

## Run it

    pip install -r requirements.txt
    python app.py

Then open http://127.0.0.1:5000

The sample databases are built from the files in `schemas/` the first time you
start the app. Delete the `databases/` folder if you want to reset them.

## What it does

- Three sample datasets: ecommerce, university, contest
- Shows the tables, columns, primary keys and foreign keys
- Runs queries in read-only mode
- Shows the SQLite query plan (EXPLAIN QUERY PLAN)
- Warns about: SELECT *, JOIN without ON, comma joins without WHERE,
  no WHERE/LIMIT, full table scans, temporary indexes, extra sorting, slow queries

## How queries are kept safe

1. Only a single SELECT (or WITH ... SELECT) is accepted
2. Words like DROP, DELETE, INSERT, UPDATE, ALTER are rejected with a message
3. The database is opened with `mode=ro` and `PRAGMA query_only = ON`,
   so even if something slipped past step 2, nothing can change
4. At most 100 rows are returned
5. A query is stopped after 2 seconds

## Files

    app.py              backend (Flask + sqlite3)
    schemas/*.sql       sample databases
    templates/index.html
    static/style.css
    static/app.js

## Add your own dataset

Put a new `something.sql` file in `schemas/` (CREATE TABLE + INSERT statements),
restart the app, and it shows up in the dropdown. Add a few example queries to
`EXAMPLES` in `static/app.js` if you want buttons for it.
