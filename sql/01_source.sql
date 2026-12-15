-- D. Chen (2015), Online Retail, UCI. https://doi.org/10.24432/C5BW33
-- One row per source line, including credits and repeated lines.
-- Invoice and stock codes stay as text because some contain letters.
CREATE TABLE raw_retail (
    invoice_no TEXT,
    stock_code TEXT,
    description TEXT,
    quantity INTEGER,
    invoice_date TEXT,
    unit_price REAL,
    customer_id TEXT,
    country TEXT
);
