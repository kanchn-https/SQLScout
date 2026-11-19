// Frontend for the SQL Sandbox. No libraries, just fetch + DOM.

const datasetSelect = document.getElementById("dataset");
const schemaBox = document.getElementById("schema");
const sqlBox = document.getElementById("sql");
const runButton = document.getElementById("run");
const examplesBox = document.getElementById("examples");
const messageBox = document.getElementById("message");
const warningsBox = document.getElementById("warnings");
const resultBox = document.getElementById("result");
const planBox = document.getElementById("plan-box");
const planText = document.getElementById("plan");

// Example queries for each dataset. The last one in each list is a "bad" query on purpose.
const EXAMPLES = {
  ecommerce: [
    ["Top customers", "SELECT c.name, SUM(p.price * oi.quantity) AS total\nFROM customers c\nJOIN orders o ON o.customer_id = c.id\nJOIN order_items oi ON oi.order_id = o.id\nJOIN products p ON p.id = oi.product_id\nGROUP BY c.name\nORDER BY total DESC\nLIMIT 5;"],
    ["Orders per status", "SELECT status, COUNT(*) AS orders\nFROM orders\nGROUP BY status;"],
    ["Cartesian join", "SELECT * FROM customers, orders;"],
    ["Try a DELETE", "DELETE FROM orders;"]
  ],
  university: [
    ["Average grade per course", "SELECT c.title, ROUND(AVG(e.grade), 2) AS avg_grade\nFROM courses c\nJOIN enrollments e ON e.course_id = c.id\nGROUP BY c.title\nORDER BY avg_grade DESC;"],
    ["Students per department", "SELECT d.name, COUNT(*) AS students\nFROM departments d\nJOIN students s ON s.dept_id = d.id\nGROUP BY d.name;"],
    ["JOIN without ON", "SELECT s.name, c.title\nFROM students s\nJOIN courses c;"]
  ],
  contest: [
    ["Acceptance rate per problem", "SELECT p.title,\n       ROUND(100.0 * SUM(s.verdict = 'AC') / COUNT(*), 1) AS ac_percent\nFROM problems p\nJOIN submissions s ON s.problem_id = p.id\nGROUP BY p.title\nORDER BY ac_percent;"],
    ["Top solvers", "SELECT u.handle, COUNT(DISTINCT s.problem_id) AS solved\nFROM users u\nJOIN submissions s ON s.user_id = u.id\nWHERE s.verdict = 'AC'\nGROUP BY u.handle\nORDER BY solved DESC\nLIMIT 5;"],
    ["Full table scan", "SELECT * FROM submissions WHERE language = 'Python';"]
  ]
};

// Small helper to build an element. textContent is used so nothing typed
// into a query can ever be treated as HTML.
function make(tag, text, className) {
  const node = document.createElement(tag);
  if (text !== undefined) node.textContent = text;
  if (className) node.className = className;
  return node;
}

function clearResults() {
  messageBox.textContent = "";
  messageBox.className = "";
  warningsBox.innerHTML = "";
  resultBox.innerHTML = "";
  planBox.hidden = true;
}

// ---------- datasets and schema ----------

async function loadDatasets() {
  const res = await fetch("/api/datasets");
  const names = await res.json();
  for (const name of names) {
    const option = make("option", name);
    option.value = name;
    datasetSelect.appendChild(option);
  }
  changeDataset();
}

async function changeDataset() {
  clearResults();
  const name = datasetSelect.value;
  showExamples(name);

  const res = await fetch("/api/schema/" + name);
  const tables = await res.json();

  schemaBox.innerHTML = "";
  for (const table of tables) {
    const card = make("div", undefined, "table-card");
    card.appendChild(make("h3", table.name + " (" + table.rows + " rows)"));

    const list = make("ul");
    for (const col of table.columns) {
      const item = make("li");
      item.appendChild(make("span", col.name));
      item.appendChild(make("span", " " + col.type.toLowerCase(), "col-type"));
      if (col.pk) item.appendChild(make("span", "PK", "tag"));

      // show where a foreign key points to
      const fk = table.foreign_keys.find(f => f.from === col.name);
      if (fk) item.appendChild(make("span", "FK to " + fk.table + "." + fk.to, "tag fk"));

      list.appendChild(item);
    }
    card.appendChild(list);
    schemaBox.appendChild(card);
  }
}

function showExamples(name) {
  examplesBox.innerHTML = "";
  const list = EXAMPLES[name] || [];
  for (const [label, sql] of list) {
    const button = make("button", label);
    button.onclick = () => { sqlBox.value = sql; };
    examplesBox.appendChild(button);
  }
  // start with the first example in the box
  if (list.length > 0) sqlBox.value = list[0][1];
}

// ---------- running a query ----------

async function runQuery() {
  clearResults();
  runButton.disabled = true;

  try {
    const res = await fetch("/api/run", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ dataset: datasetSelect.value, sql: sqlBox.value })
    });
    const data = await res.json();

    if (data.error) {
      messageBox.textContent = data.error;
      messageBox.className = "error";
      return;
    }
    showResult(data);
  } catch (err) {
    messageBox.textContent = "Could not reach the server. Is app.py still running?";
    messageBox.className = "error";
  } finally {
    runButton.disabled = false;
  }
}

function showResult(data) {
  let text = data.rows.length + " rows in " + data.ms + " ms";
  if (data.truncated) text += " (only the first " + data.row_limit + " are shown)";
  messageBox.textContent = text;

  for (const warning of data.warnings) {
    warningsBox.appendChild(make("div", warning, "warning"));
  }

  // result table
  const wrap = make("div", undefined, "table-wrap");
  const table = make("table");

  const headRow = make("tr");
  for (const name of data.columns) headRow.appendChild(make("th", name));
  table.appendChild(make("thead")).appendChild(headRow);

  const body = make("tbody");
  for (const row of data.rows) {
    const tr = make("tr");
    for (const value of row) {
      tr.appendChild(value === null ? make("td", "NULL", "null") : make("td", String(value)));
    }
    body.appendChild(tr);
  }
  table.appendChild(body);
  wrap.appendChild(table);
  resultBox.appendChild(wrap);

  // query plan
  planText.textContent = data.plan.join("\n");
  planBox.hidden = false;
}

// ---------- wiring it up ----------

runButton.onclick = runQuery;
datasetSelect.onchange = changeDataset;
sqlBox.addEventListener("keydown", (e) => {
  if ((e.ctrlKey || e.metaKey) && e.key === "Enter") runQuery();
});

loadDatasets();
