# SQL Sandbox - a small Flask app for trying out SQL safely.
#
# Run it:   python app.py
# Open:     http://127.0.0.1:5000

import re
import sqlite3
import time
from pathlib import Path

from flask import Flask, jsonify, render_template, request

app = Flask(__name__)

BASE_DIR = Path(__file__).parent
SCHEMA_DIR = BASE_DIR / "schemas"    # one .sql file per sample dataset
DB_DIR = BASE_DIR / "databases"      # the .db files get built here on first run

# Limits for every query
ROW_LIMIT = 100    # most rows we send back to the browser
TIME_LIMIT = 2     # seconds, then the query is stopped
SLOW_MS = 100      # slower than this gets a warning

# Words we refuse to run. This gives friendly error messages, but the real
# protection is the read-only connection further down.
BLOCKED_WORDS = [
    "insert", "update", "delete", "drop", "alter", "create",
    "attach", "detach", "pragma", "vacuum", "reindex",
]


# ---------- setting up the databases ----------

def list_datasets():
    return sorted(p.stem for p in SCHEMA_DIR.glob("*.sql"))


def setup_databases():
    """Build a .db file from each schemas/*.sql file (only if it doesn't exist yet)."""
    DB_DIR.mkdir(exist_ok=True)
    for sql_file in SCHEMA_DIR.glob("*.sql"):
        db_file = DB_DIR / (sql_file.stem + ".db")
        if db_file.exists():
            continue
        conn = sqlite3.connect(db_file)
        conn.executescript(sql_file.read_text())
        conn.commit()
        conn.close()


def open_readonly(name):
    """Open a dataset in read-only mode so nothing can ever change it."""
    uri = (DB_DIR / (name + ".db")).resolve().as_uri() + "?mode=ro"
    conn = sqlite3.connect(uri, uri=True)
    conn.execute("PRAGMA query_only = ON")
    return conn


# ---------- checking the query ----------

def clean_sql(sql):
    """Strip comments and the text inside quotes, so our checks only look at real SQL."""
    sql = re.sub(r"/\*.*?\*/", " ", sql, flags=re.S)
    sql = re.sub(r"--[^\n]*", " ", sql)
    sql = re.sub(r"'[^']*'", "''", sql)
    sql = re.sub(r'"[^"]*"', '""', sql)
    return sql.strip()


def check_query(sql):
    """Return an error message if the query isn't allowed, otherwise None."""
    text = clean_sql(sql).rstrip(";").strip()
    if not text:
        return "Type a query first."
    if ";" in text:
        return "Only one statement at a time, please."
    if text.split()[0].lower() not in ("select", "with"):
        return "Only SELECT queries are allowed in this sandbox."
    for word in BLOCKED_WORDS:
        if re.search(r"\b" + word + r"\b", text, re.I):
            return word.upper() + " is not allowed, the sandbox is read-only."
    return None


def find_warnings(sql, plan, ms):
    """Look for common mistakes and slow spots. Returns a list of messages."""
    warnings = []
    text = clean_sql(sql).rstrip(";").lower()

    has_where = re.search(r"\bwhere\b", text) is not None
    has_limit = re.search(r"\blimit\b", text) is not None
    has_group = re.search(r"\bgroup\s+by\b", text) is not None
    is_aggregate = re.search(r"\b(count|sum|avg|min|max)\s*\(", text) is not None

    # SELECT * grabs every column
    if re.search(r"select\s+(distinct\s+)?\*", text):
        warnings.append("SELECT * returns every column. Pick only the ones you need.")

    # a JOIN with no ON / USING matches every row with every row
    joins = len(re.findall(r"\bjoin\b", text))
    conditions = len(re.findall(r"\b(?:on|using)\b", text))
    if joins > conditions:
        warnings.append("A JOIN has no ON condition, so this is a Cartesian join "
                        "(every row paired with every row).")

    # old style join: FROM a, b with no WHERE to connect them
    from_part = re.search(r"\bfrom\b(.*?)(?:\bwhere\b|\bgroup\b|\border\b|\blimit\b|$)", text, re.S)
    if from_part and "," in from_part.group(1) and "(" not in from_part.group(1) and not has_where:
        warnings.append("Tables are separated by commas with no WHERE, so this is a "
                        "Cartesian join.")

    # no filter at all
    if not (has_where or has_limit or has_group or is_aggregate):
        warnings.append("No WHERE or LIMIT, so this reads the whole table.")

    # things we can learn from the query plan
    for line in plan:
        line = line.strip()
        if line.startswith("SCAN") and "USING" not in line and "SUBQUERY" not in line and has_where:
            msg = "Full table scan (" + line + "). An index on the column in your WHERE could help."
            if msg not in warnings:
                warnings.append(msg)
        if "AUTOMATIC" in line:
            msg = "SQLite built a temporary index for this query. A real index on that column would be faster."
            if msg not in warnings:
                warnings.append(msg)
        if "TEMP B-TREE" in line:
            msg = "SQLite needs an extra sort/group step. This gets slow on big tables."
            if msg not in warnings:
                warnings.append(msg)

    if ms > SLOW_MS:
        warnings.append("Slow query: " + str(ms) + " ms.")

    return warnings


# ---------- routes ----------

@app.route("/")
def home():
    return render_template("index.html")


@app.route("/api/datasets")
def datasets():
    return jsonify(list_datasets())


@app.route("/api/schema/<name>")
def schema(name):
    if name not in list_datasets():
        return jsonify(error="Unknown dataset"), 404

    conn = open_readonly(name)
    tables = []
    rows = conn.execute(
        "SELECT name FROM sqlite_master "
        "WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name"
    ).fetchall()

    for (table,) in rows:  # names come from sqlite itself, so they're safe to use here
        columns = [
            {"name": c[1], "type": c[2], "pk": bool(c[5])}
            for c in conn.execute("PRAGMA table_info(" + table + ")")
        ]
        foreign_keys = [
            {"from": f[3], "table": f[2], "to": f[4]}
            for f in conn.execute("PRAGMA foreign_key_list(" + table + ")")
        ]
        count = conn.execute("SELECT COUNT(*) FROM " + table).fetchone()[0]
        tables.append({"name": table, "columns": columns,
                       "foreign_keys": foreign_keys, "rows": count})

    conn.close()
    return jsonify(tables)


@app.route("/api/run", methods=["POST"])
def run_query():
    data = request.get_json(silent=True) or {}
    dataset = data.get("dataset", "")
    sql = str(data.get("sql", "")).strip()

    if dataset not in list_datasets():
        return jsonify(error="Unknown dataset"), 400

    problem = check_query(sql)
    if problem:
        return jsonify(error=problem), 400

    conn = open_readonly(dataset)

    # timeout: sqlite calls this every so often, and returning 1 cancels the query
    start = time.time()
    conn.set_progress_handler(lambda: 1 if time.time() - start > TIME_LIMIT else 0, 10000)

    try:
        cursor = conn.execute(sql)
        columns = [d[0] for d in cursor.description] if cursor.description else []

        # fetch one extra row so we know if there was more
        rows = cursor.fetchmany(ROW_LIMIT + 1)
        truncated = len(rows) > ROW_LIMIT
        rows = [list(r) for r in rows[:ROW_LIMIT]]
        ms = round((time.time() - start) * 1000, 1)

        # now ask sqlite how it ran the query
        conn.set_progress_handler(None, 0)
        plan = []
        depth = {0: -1}
        for row_id, parent, _, detail in conn.execute("EXPLAIN QUERY PLAN " + sql):
            depth[row_id] = depth.get(parent, -1) + 1
            plan.append("  " * depth[row_id] + detail)

        return jsonify(columns=columns, rows=rows, truncated=truncated,
                       row_limit=ROW_LIMIT, ms=ms, plan=plan,
                       warnings=find_warnings(sql, plan, ms))

    except sqlite3.Error as e:
        if "interrupted" in str(e):
            return jsonify(error="Query stopped, it ran longer than " + str(TIME_LIMIT) + " seconds."), 400
        return jsonify(error="SQL error: " + str(e)), 400
    finally:
        conn.close()


setup_databases()

if __name__ == "__main__":
    app.run()
