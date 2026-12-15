-- SQL model | SQLite | D. Chen, UCI Online Retail, CC BY 4.0
-- Run after loading raw_retail. Only the project's derived objects are rebuilt.
BEGIN;
DROP VIEW IF EXISTS customer_metrics;
DROP VIEW IF EXISTS purchase_sequence;
DROP TABLE IF EXISTS sales_orders;
DROP VIEW IF EXISTS items;
DROP VIEW IF EXISTS classified;

-- 1. Preserve source rows for audit. A five-digit prefix is our transparent
-- merchandise proxy. It allows suffixes such as 85123A and excludes POST,
-- DOT, manual charges and some unusual product codes. Keep SKU case intact.
CREATE VIEW classified AS
SELECT rowid AS source_line, TRIM(invoice_no) AS invoice_no,
       TRIM(stock_code) AS sku, NULLIF(TRIM(description),'') AS product,
       quantity, invoice_date, SUBSTR(invoice_date,1,7) AS month,
       NULLIF(TRIM(customer_id),'') AS customer_id, TRIM(country) AS country,
       CAST(ROUND(quantity * unit_price * 100) AS INTEGER) AS signed_pence,
       CASE
         WHEN NULLIF(TRIM(invoice_no),'') IS NULL OR invoice_date IS NULL
           OR quantity IS NULL OR unit_price IS NULL OR stock_code IS NULL THEN 'incomplete'
         WHEN unit_price <= 0 OR quantity = 0 THEN 'nonpositive price or zero qty'
         WHEN TRIM(stock_code) NOT GLOB '[0-9][0-9][0-9][0-9][0-9]*' THEN 'other code'
         WHEN quantity < 0 THEN 'credit'
         WHEN UPPER(TRIM(invoice_no)) LIKE 'C%' THEN 'other cancellation'
         ELSE 'sale'
       END AS kind
FROM raw_retail;

-- 2. Use the twelve complete calendar months. Credits are dated as posted.
-- Repeated lines remain because UCI provides no unique line identifier.
CREATE VIEW items AS
SELECT * FROM classified
WHERE invoice_date >= '2010-12-01' AND invoice_date < '2011-12-01'
  AND kind IN ('sale','credit');

-- 3. One row per qualifying invoice. Some invoices span several minutes.
-- First timestamp determines ordering. QA checks one day, country and ID.
CREATE TABLE sales_orders (
    invoice_no TEXT PRIMARY KEY, ordered_at TEXT NOT NULL, month TEXT NOT NULL,
    customer_id TEXT, country TEXT, units INTEGER NOT NULL,
    gross_pence INTEGER NOT NULL CHECK(gross_pence > 0)
) WITHOUT ROWID;
INSERT INTO sales_orders
SELECT invoice_no, MIN(invoice_date), MIN(month), MIN(customer_id), MIN(country),
       SUM(quantity), SUM(signed_pence)
FROM items WHERE kind='sale' GROUP BY invoice_no;
CREATE INDEX orders_by_customer ON sales_orders(customer_id,ordered_at,invoice_no);
CREATE INDEX orders_by_month ON sales_orders(month);

-- 4. Each customer's first observed purchase is #1. The invoice is a stable
-- tie-breaker. Unidentified orders stay in sales but cannot be linked over time.
CREATE VIEW purchase_sequence AS
SELECT *, ROW_NUMBER() OVER w AS purchase_no, LAG(ordered_at) OVER w AS previous_at,
       FIRST_VALUE(month) OVER w AS cohort
FROM sales_orders WHERE customer_id IS NOT NULL
WINDOW w AS (PARTITION BY customer_id ORDER BY ordered_at,invoice_no);

-- 5. Customer-level facts. Monetary value is gross merchandise spend.
CREATE VIEW customer_metrics AS
SELECT customer_id, cohort, MIN(DATE(ordered_at)) AS first_day,
       MAX(CASE WHEN purchase_no=2 THEN DATE(ordered_at) END) AS second_day,
       MAX(DATE(ordered_at)) AS last_day,
       CAST(JULIANDAY('2011-12-01') - JULIANDAY(MAX(DATE(ordered_at))) AS INTEGER) AS recency_days,
       COUNT(*) AS frequency, SUM(gross_pence) AS monetary_pence
FROM purchase_sequence GROUP BY customer_id,cohort;
COMMIT;
