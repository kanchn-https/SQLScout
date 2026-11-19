-- E-commerce: customers place orders, orders contain products

CREATE TABLE customers (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  email TEXT NOT NULL,
  city TEXT
);

CREATE TABLE products (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  category TEXT,
  price REAL NOT NULL
);

CREATE TABLE orders (
  id INTEGER PRIMARY KEY,
  customer_id INTEGER NOT NULL REFERENCES customers(id),
  order_date TEXT NOT NULL,
  status TEXT NOT NULL
);

CREATE TABLE order_items (
  id INTEGER PRIMARY KEY,
  order_id INTEGER NOT NULL REFERENCES orders(id),
  product_id INTEGER NOT NULL REFERENCES products(id),
  quantity INTEGER NOT NULL
);

-- no index on order_items on purpose, so you can see what a missing index looks like
CREATE INDEX idx_orders_customer ON orders(customer_id);

INSERT INTO customers (name, email, city) VALUES
  ('Aarav Sharma',  'aarav@example.com',  'Delhi'),
  ('Meera Iyer',    'meera@example.com',  'Chennai'),
  ('Rohan Gupta',   'rohan@example.com',  'Mumbai'),
  ('Sana Khan',     'sana@example.com',   'Lucknow'),
  ('Dev Patel',     'dev@example.com',    'Ahmedabad'),
  ('Isha Verma',    'isha@example.com',   'Dehradun'),
  ('Kabir Singh',   'kabir@example.com',  'Jaipur'),
  ('Tara Nair',     'tara@example.com',   'Kochi'),
  ('Nikhil Rao',    'nikhil@example.com', 'Bengaluru'),
  ('Pooja Das',     'pooja@example.com',  'Kolkata');

INSERT INTO products (name, category, price) VALUES
  ('Wireless Mouse',   'Electronics', 799),
  ('Keyboard',         'Electronics', 1499),
  ('USB-C Cable',      'Electronics', 299),
  ('Notebook',         'Stationery',  60),
  ('Gel Pens (pack)',  'Stationery',  120),
  ('Desk Lamp',        'Home',        899),
  ('Water Bottle',     'Home',        350),
  ('Backpack',         'Bags',        1299),
  ('Sketchbook',       'Stationery',  250),
  ('Headphones',       'Electronics', 1999);

-- 1000 random orders (the recursive query just counts from 1 to 1000)
WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 1000)
INSERT INTO orders (customer_id, order_date, status)
SELECT 1 + abs(random()) % 10,
       date('2026-01-01', '+' || (abs(random()) % 300) || ' days'),
       CASE abs(random()) % 4
         WHEN 0 THEN 'pending'
         WHEN 1 THEN 'shipped'
         WHEN 2 THEN 'delivered'
         ELSE 'cancelled'
       END
FROM n;

-- 3000 random order lines
WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 3000)
INSERT INTO order_items (order_id, product_id, quantity)
SELECT 1 + abs(random()) % 1000,
       1 + abs(random()) % 10,
       1 + abs(random()) % 5
FROM n;
