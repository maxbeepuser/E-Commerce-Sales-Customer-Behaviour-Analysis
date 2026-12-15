-- Every test should return zero exceptions. Coverage counts refer to the
-- published workbook. Independent source arithmetic checks order totals.
WITH conflicts AS (
    SELECT invoice_no FROM items WHERE kind='sale' GROUP BY invoice_no
    HAVING COUNT(DISTINCT COALESCE(customer_id,'?'))>1
        OR COUNT(DISTINCT DATE(invoice_date))>1 OR COUNT(DISTINCT country)>1
), direct AS (
    SELECT COUNT(DISTINCT invoice_no) AS orders,
           SUM(CAST(ROUND(quantity*unit_price*100) AS INTEGER)) AS gross
    FROM raw_retail
    WHERE invoice_date>='2010-12-01' AND invoice_date<'2011-12-01'
      AND stock_code GLOB '[0-9][0-9][0-9][0-9][0-9]*'
      AND quantity>0 AND unit_price>0 AND invoice_no NOT LIKE 'C%'
), tests AS (
    SELECT 'UCI row count' AS test, ABS(COUNT(*)-541909) AS exceptions FROM raw_retail
    UNION ALL SELECT 'Invoice ID, country or day conflicts', COUNT(*) FROM conflicts
    UNION ALL SELECT 'Order count difference', ABS(COUNT(*)-(SELECT orders FROM direct)) FROM sales_orders
    UNION ALL SELECT 'Sales difference in pence', ABS(SUM(gross_pence)-(SELECT gross FROM direct)) FROM sales_orders
    UNION ALL SELECT 'Complete months', ABS(12-COUNT(DISTINCT month)) FROM sales_orders
    UNION ALL SELECT 'Out-of-window orders', COUNT(*) FROM sales_orders WHERE month NOT BETWEEN '2010-12' AND '2011-11'
    UNION ALL SELECT 'Misclassified signs',COUNT(*) FROM items
        WHERE (kind='sale' AND signed_pence<=0) OR (kind='credit' AND signed_pence>=0)
    UNION ALL SELECT 'Known spending difference in pence', ABS(SUM(monetary_pence)-
        (SELECT SUM(gross_pence) FROM sales_orders WHERE customer_id IS NOT NULL)) FROM customer_metrics
    UNION ALL SELECT 'Repeat definition mismatch',COUNT(*) FROM customer_metrics
        WHERE (frequency>=2)<>(second_day IS NOT NULL) OR second_day<first_day
    UNION ALL SELECT 'Buyer count difference', ABS(COUNT(*)-
        (SELECT COUNT(DISTINCT customer_id) FROM sales_orders)) FROM customer_metrics
)
SELECT test,exceptions,CASE WHEN exceptions=0 THEN 'PASS' ELSE 'CHECK' END AS result FROM tests;
