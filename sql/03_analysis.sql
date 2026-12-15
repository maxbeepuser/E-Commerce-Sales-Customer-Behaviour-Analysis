-- E-Commerce Sales & Customer Behaviour Analysis | SQLite
-- Open retail.sqlite. Highlight and run one numbered query at a time.
-- D. Chen (2015), Online Retail, UCI. https://doi.org/10.24432/C5BW33
-- Q01-02 profile all source rows. Q03 onward use Dec 2010 through Nov 2011.
-- Currency is GBP. Store integer pence and divide by 100.0 for display.

-- Q01 | source_profile
-- What is the difference between an invoice line, an invoice and a customer?
SELECT COUNT(*) AS source_lines, COUNT(DISTINCT invoice_no) AS invoice_numbers,
       COUNT(DISTINCT customer_id) AS known_ids, COUNT(*)-COUNT(customer_id) AS missing_id_lines,
       MIN(invoice_date) AS first_record, MAX(invoice_date) AS last_record
FROM raw_retail;

-- Q02 | line_audit
-- How many lines survive each decision? A partial month is labelled separately.
SELECT CASE WHEN month='2011-12' THEN 'Partial December' ELSE '12 full months' END AS period,
       kind, COUNT(*) AS line_count, SUM(signed_pence)/100.0 AS signed_gbp
FROM classified GROUP BY 1,2 ORDER BY 1,3 DESC;

-- Q03 | overview
-- Aggregate each level separately before combining it. Joining invoices to
-- their items before summing order totals would count some sales twice.
WITH sales AS (
    SELECT COUNT(*) AS orders, SUM(units) AS units, SUM(gross_pence) AS gross,
           SUM(CASE WHEN customer_id IS NULL THEN gross_pence ELSE 0 END) AS anonymous
    FROM sales_orders
), credits AS (
    SELECT -SUM(signed_pence) AS credited FROM items WHERE kind='credit'
), buyers AS (
    SELECT COUNT(*) AS buyers, SUM(CASE WHEN frequency>=2 THEN 1 ELSE 0 END) AS repeaters
    FROM customer_metrics
)
SELECT orders, units, gross/100.0 AS gross_gbp, credited/100.0 AS credits_gbp,
       (gross-credited)/100.0 AS net_gbp, ROUND(gross/100.0/orders,2) AS gross_aov_gbp,
       ROUND(100.0*credited/gross,2) AS credit_value_pct,
       ROUND(100.0*anonymous/gross,2) AS anonymous_gross_pct,
       buyers, repeaters, ROUND(100.0*repeaters/buyers,2) AS repeat_buyer_pct
FROM sales CROSS JOIN credits CROSS JOIN buyers;

-- Q04 | monthly
-- How fast did net sales grow? LAG finds the prior month. The first month
-- has no comparison, so it should display NULL instead of zero growth.
WITH monthly AS (
    SELECT month, COUNT(DISTINCT CASE WHEN kind='sale' THEN invoice_no END) AS orders,
           SUM(CASE WHEN kind='sale' THEN signed_pence ELSE 0 END) AS gross,
           SUM(signed_pence) AS net
    FROM items GROUP BY month
), history AS (
    SELECT *, LAG(net) OVER (ORDER BY month) AS prior_net FROM monthly
)
SELECT month, orders, gross/100.0 AS gross_gbp, (gross-net)/100.0 AS credits_gbp,
       net/100.0 AS net_gbp, ROUND(100.0*(net-prior_net)/NULLIF(prior_net,0),2) AS mom_pct,
       ROUND(gross/100.0/orders,2) AS gross_aov_gbp
FROM history ORDER BY month;

-- Q05 | countries
-- What share of gross merchandise sales comes from each country?
-- SUM over the grouped rows gives one common denominator.
SELECT country, COUNT(*) AS orders, COUNT(DISTINCT customer_id) AS known_buyers,
       SUM(gross_pence)/100.0 AS gross_gbp,
       ROUND(100.0*SUM(gross_pence)/SUM(SUM(gross_pence)) OVER (),2) AS gross_share_pct,
       ROUND(AVG(gross_pence)/100.0,2) AS gross_aov_gbp
FROM sales_orders GROUP BY country ORDER BY gross_gbp DESC;

-- Q06 | products
-- Which SKUs lead after credits? Rank by code. The alphabetical label is
-- for display only because the same product can have several descriptions.
WITH totals AS (
    SELECT sku, MIN(product) AS example_name,
           SUM(CASE WHEN kind='sale' THEN quantity ELSE 0 END) AS sold_units,
           SUM(CASE WHEN kind='sale' THEN signed_pence ELSE 0 END) AS gross,
           SUM(signed_pence) AS net
    FROM items GROUP BY sku
)
SELECT DENSE_RANK() OVER (ORDER BY net DESC) AS sales_rank, sku, example_name,
       sold_units, gross/100.0 AS gross_gbp, net/100.0 AS net_gbp,
       ROUND(100.0*SUM(net) OVER (ORDER BY net DESC,sku ROWS UNBOUNDED PRECEDING)
             /SUM(net) OVER (),2) AS cumulative_net_pct
FROM totals ORDER BY net DESC,sku LIMIT 20;

-- Q07 | credits
-- Which high-volume items deserve an audit? Require at least 100 distinct
-- sale invoices. Credit value / sales value is not a physical return rate.
SELECT sku, MIN(product) AS example_name,
       COUNT(DISTINCT CASE WHEN kind='sale' THEN invoice_no END) AS orders,
       -SUM(CASE WHEN kind='credit' THEN signed_pence ELSE 0 END)/100.0 AS credits_gbp,
       ROUND(-100.0*SUM(CASE WHEN kind='credit' THEN signed_pence ELSE 0 END)
             /SUM(CASE WHEN kind='sale' THEN signed_pence ELSE 0 END),2) AS credit_value_pct
FROM items GROUP BY sku
HAVING COUNT(DISTINCT CASE WHEN kind='sale' THEN invoice_no END)>=100
ORDER BY credits_gbp DESC,sku LIMIT 15;

-- Q08 | frequency
-- How much gross spend comes from people who bought more than once?
-- This retrospective split includes their first order. Q09 counts only later orders.
SELECT CASE WHEN frequency=1 THEN 'One order' ELSE 'Multiple orders' END AS buyer_type,
       COUNT(*) AS buyers, SUM(frequency) AS orders, SUM(monetary_pence)/100.0 AS gross_gbp,
       ROUND(100.0*SUM(monetary_pence)/SUM(SUM(monetary_pence)) OVER (),2) AS known_gross_pct,
       ROUND(AVG(monetary_pence)/100.0,2) AS gross_per_buyer_gbp
FROM customer_metrics GROUP BY 1 ORDER BY buyers DESC;

-- Q09 | order_mix
-- Is growth coming from first observed orders or subsequent ones?
-- A buyer can place both types in the same month.
SELECT month, SUM(CASE WHEN purchase_no=1 THEN 1 ELSE 0 END) AS first_orders,
       SUM(CASE WHEN purchase_no>1 THEN 1 ELSE 0 END) AS later_orders,
       SUM(CASE WHEN purchase_no=1 THEN gross_pence ELSE 0 END)/100.0 AS first_gbp,
       SUM(CASE WHEN purchase_no>1 THEN gross_pence ELSE 0 END)/100.0 AS later_gbp,
       ROUND(100.0*SUM(CASE WHEN purchase_no>1 THEN gross_pence ELSE 0 END)
             /SUM(gross_pence),2) AS later_gross_pct
FROM purchase_sequence GROUP BY month ORDER BY month;

-- Q10 | repeat_windows
-- Who placed another order within 30, 60 or 90 days? Each window uses
-- only buyers observed for that many calendar days. Day zero is eligible.
WITH windows(days) AS (VALUES (30),(60),(90))
SELECT days, COUNT(*) AS eligible_buyers, COUNT(second_day) FILTER (
           WHERE JULIANDAY(second_day)-JULIANDAY(first_day)<=days) AS repeated,
       ROUND(100.0*SUM(CASE WHEN JULIANDAY(second_day)-JULIANDAY(first_day)<=days
                            THEN 1 ELSE 0 END)/COUNT(*),2) AS repeat_pct
FROM windows CROSS JOIN customer_metrics
WHERE JULIANDAY('2011-11-30')-JULIANDAY(first_day)>=days
GROUP BY days ORDER BY days;

-- Q11 | cohorts
-- Of customers first seen in a given month, how many purchased again in
-- each later calendar month? Distinct buyer-months prevent overcounting.
-- Generate observed months only. A left join keeps observed zeroes visible.
WITH activity AS (
    SELECT DISTINCT customer_id, cohort, month FROM purchase_sequence
), sizes AS (
    SELECT cohort, COUNT(*) AS entrants FROM customer_metrics GROUP BY cohort
), months AS (
    SELECT DISTINCT month FROM sales_orders
)
SELECT s.cohort, m.month,
       12*(CAST(substr(m.month,1,4) AS INTEGER)-CAST(substr(s.cohort,1,4) AS INTEGER))
       + CAST(substr(m.month,6,2) AS INTEGER)-CAST(substr(s.cohort,6,2) AS INTEGER) AS age_months,
       s.entrants, COUNT(a.customer_id) AS active_buyers,
       ROUND(100.0*COUNT(a.customer_id)/s.entrants,2) AS active_pct
FROM sizes AS s JOIN months AS m ON m.month>=s.cohort
LEFT JOIN activity AS a ON a.cohort=s.cohort AND a.month=m.month
GROUP BY s.cohort,m.month,s.entrants ORDER BY s.cohort,m.month;

-- Q12 | reorder_gaps
-- How long do customers wait between purchases? Each gap is one observation.
-- Same-day invoices may be split orders, so show them separately.
WITH gaps AS (
    SELECT CAST(JULIANDAY(DATE(ordered_at))-JULIANDAY(DATE(previous_at)) AS INTEGER) AS days
    FROM purchase_sequence WHERE previous_at IS NOT NULL
)
SELECT CASE WHEN days=0 THEN 'Same day' WHEN days<=30 THEN '1-30 days'
            WHEN days<=60 THEN '31-60 days' WHEN days<=90 THEN '61-90 days'
            ELSE '91+ days' END AS gap, COUNT(*) AS intervals,
       ROUND(100.0*COUNT(*)/SUM(COUNT(*)) OVER (),2) AS pct
FROM gaps GROUP BY 1 ORDER BY MIN(days);

-- Q13 | rfm
-- Recency, frequency, monetary value. Rules are illustrative and applied
-- in order, so each buyer goes into exactly one segment.
WITH labelled AS (
    SELECT *, CASE
       WHEN recency_days<=60 AND frequency>=4 AND monetary_pence>=200000 THEN 'Active high spend'
       WHEN recency_days>90 AND frequency>=2 THEN 'Lapsed repeat'
       WHEN frequency>=2 THEN 'Other repeat'
       WHEN recency_days<=30 THEN 'Recent single order'
       ELSE 'Older single order' END AS segment
    FROM customer_metrics
)
SELECT segment, COUNT(*) AS buyers, ROUND(AVG(recency_days),1) AS avg_days_since,
       ROUND(AVG(frequency),2) AS avg_orders, ROUND(AVG(monetary_pence)/100.0,2) AS avg_spend_gbp,
       SUM(monetary_pence)/100.0 AS gross_gbp
FROM labelled GROUP BY segment ORDER BY gross_gbp DESC;

-- Q14 | concentration
-- What fraction of known gross sales is attributable to the top 10% by spend?
-- NTILE puts any extra buyers into the first buckets. Break ties by ID.
WITH ranked AS (
    SELECT *, NTILE(10) OVER (ORDER BY monetary_pence DESC,customer_id) AS decile
    FROM customer_metrics
)
SELECT decile, COUNT(*) AS buyers, SUM(monetary_pence)/100.0 AS gross_gbp,
       ROUND(100.0*SUM(monetary_pence)/SUM(SUM(monetary_pence)) OVER (),2) AS known_gross_pct
FROM ranked GROUP BY decile ORDER BY decile;

-- Q15 | pairs
-- Which popular products appear together unusually often? Use one record
-- per invoice and SKU. Restrict candidates to the 100 most ordered SKUs
-- before the self-join. The denominator still includes ALL sales orders.
WITH baskets AS (
    SELECT DISTINCT invoice_no,sku FROM items WHERE kind='sale'
), popular AS (
    SELECT sku, COUNT(*) AS n FROM baskets GROUP BY sku ORDER BY n DESC,sku LIMIT 100
), chosen AS (
    SELECT b.invoice_no,b.sku,p.n FROM baskets b JOIN popular p USING(sku)
), pairs AS (
    SELECT a.sku AS sku_a,b.sku AS sku_b,a.n AS n_a,b.n AS n_b,COUNT(*) AS together
    FROM chosen a JOIN chosen b ON a.invoice_no=b.invoice_no AND a.sku<b.sku
    GROUP BY a.sku,b.sku,a.n,b.n HAVING COUNT(*)>=100
), names AS (
    SELECT sku, MIN(product) AS label FROM items WHERE kind='sale' GROUP BY sku
)
SELECT sku_a, a.label AS product_a, sku_b, b.label AS product_b, together,
       ROUND(100.0*together/n_a,2) AS b_given_a_pct,
       ROUND(1.0*together*(SELECT COUNT(*) FROM sales_orders)/(n_a*n_b),2) AS lift
FROM pairs JOIN names a ON a.sku=sku_a JOIN names b ON b.sku=sku_b
ORDER BY lift DESC,together DESC,sku_a,sku_b LIMIT 15;

-- Q16 | credit_matches
-- Can one large sale distort gross sales? Find exact opposite lines from
-- the same customer and SKU that day. EXISTS avoids duplicate credit matches.
-- These are candidates for review, not confirmed links to original invoices.
WITH large AS MATERIALIZED (
    SELECT * FROM items WHERE ABS(signed_pence)>=100000
)
SELECT s.month,s.invoice_no,s.customer_id,s.sku,s.product,s.signed_pence/100.0 AS sale_gbp
FROM large s WHERE s.kind='sale' AND EXISTS (
    SELECT 1 FROM large c WHERE c.kind='credit' AND c.customer_id=s.customer_id
      AND c.sku=s.sku AND c.signed_pence=-s.signed_pence AND c.quantity=-s.quantity
      AND DATE(s.invoice_date)=DATE(c.invoice_date) AND c.invoice_date>=s.invoice_date
)
ORDER BY sale_gbp DESC,s.invoice_no;

-- Q17 | different_day
-- What if same-day invoices are parts of one order? Look for ANY purchase
-- on days 1 to 90. Ignoring buyers whose second invoice was on day 0 would
-- incorrectly remove those who also came back on a later day.
WITH buyer_flags AS (
    SELECT c.customer_id,
           MAX(CASE WHEN DATE(o.ordered_at)>c.first_day AND
               DATE(o.ordered_at)<=DATE(c.first_day,'+90 days') THEN 1 ELSE 0 END) AS came_back
    FROM customer_metrics c JOIN sales_orders o USING(customer_id)
    WHERE c.first_day<=DATE('2011-11-30','-90 days')
    GROUP BY c.customer_id
)
SELECT COUNT(*) AS eligible_buyers, SUM(came_back) AS different_day_buyers,
       ROUND(100.0*AVG(came_back),2) AS different_day_pct
FROM buyer_flags;

-- Q18 | november_growth
-- Which groups account for the change in gross sales from October to November?
-- LEFT JOIN retains guest orders. Determine purchase numbers over the whole
-- period BEFORE selecting the final two months.
WITH labelled AS (
    SELECT o.month,o.gross_pence,
           CASE WHEN o.customer_id IS NULL THEN 'Unidentified'
                WHEN p.purchase_no=1 THEN 'First observed' ELSE 'Later order' END AS order_type
    FROM sales_orders o LEFT JOIN purchase_sequence p USING(invoice_no)
    WHERE o.month IN ('2011-10','2011-11')
), totals AS (
    SELECT order_type,
           SUM(CASE WHEN month='2011-10' THEN gross_pence ELSE 0 END) AS oct,
           SUM(CASE WHEN month='2011-11' THEN gross_pence ELSE 0 END) AS nov
    FROM labelled GROUP BY order_type
)
SELECT order_type, oct/100.0 AS oct_gbp, nov/100.0 AS nov_gbp, (nov-oct)/100.0 AS change_gbp,
       ROUND(100.0*(nov-oct)/NULLIF(SUM(nov-oct) OVER (),0),2) AS share_of_change_pct
FROM totals ORDER BY change_gbp DESC;
