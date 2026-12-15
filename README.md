# E-Commerce Sales & Customer Behaviour Analysis

**Business question.** Did November's growth come from first-time or returning customers? How often did buyers come back, and which products might be worth promoting together?

November net sales reached **£1.43 million**, up **34.82%** from October. Orders without customer IDs accounted for **61.12% of gross sales growth**, so the available data cannot attribute most of the increase to new or returning customers.

[SQL analysis](sql/03_analysis.sql) · [Data model](sql/02_model.sql) · [Results](results/) · [Validation](results/checks.csv)

![Sales and buyer dashboard](retail_dashboard.png)

## Run your first query

1. Clone the repository or extract the downloaded ZIP. From the project folder run `python restore.py` to combine the nine compressed parts and verify the database checksum. This uses only the Python standard library and works offline. Open **retail.sqlite** in a SQLite editor such as DB Browser for SQLite. Use an engine with SQLite 3.35 or later.
2. In the SQL editor, open **sql/03_analysis.sql**. Select the entire Q03 statement, starting with `WITH sales` and ending at its semicolon. Run the selection. You should see 18,957 orders and £9,350,947.21 in net merchandise sales.
3. Run Q09, Q10 and Q18 individually. Match each result to its numbered CSV in **results/**. Q01 and Q02 use the full source file. The rest use the twelve complete months.
4. Run **sql/04_checks.sql** for ten reconciliation checks. All should say PASS.

After restoration, all queries run directly in SQLite. SQLite performs cleaning, exclusions, grouping, ranking, segmentation and every metric. The Python utilities handle file transfer, database restoration, CSV export and chart rendering.

## What the analysis shows

| Question | Finding | Decision to test |
|---|---|---|
| What changed in November? Q04, Q18 | Net merchandise sales reached £1.43m, up 34.82% from October. Of the £351,075.71 increase in **gross** sales, £214,572.84 came from orders without IDs. Later orders added £171,345.02 while first observed orders fell by £34,842.15. | Check why ID coverage changed before assigning the increase to customer acquisition or loyalty. |
| How often did buyers return? Q08, Q10, Q17 | 2,742 of 4,293 identified buyers placed multiple orders. Of 3,321 buyers with 90 days available, 1,568 ordered again within 90 days. Requiring a different date gives 1,496 buyers. | Track a later-date repeat measure alongside the invoice measure. Same-day invoices can represent split orders. |
| How concentrated were sales? Q13, Q14 | The highest-spending 430 buyers contributed 60.51% of identified gross spend. The lapsed repeat group has 589 buyers. | Test a reactivation offer against a randomly held-out group. Compare incremental purchases before scaling. |
| What could be sold together? Q15 | Two kneeling pad designs, 23300 and 23301, appeared together on 499 invoices. Their observed co-purchase rate was 16.05 times the rate expected under independence. | Test a related-product suggestion. Large wholesale baskets can also create strong associations. |
| Which sale deserves review? Q07, Q16 | A £77,183.60 storage-jar sale has an equal and opposite entry on the same day. | Inspect invoice 541431 and credit C541433 before interpreting January's gross sales or the product's credit rate. |

## SQL analysis guide

| Queries | Skills to practise |
|---|---|
| 01–03 | COUNT DISTINCT, missing values, CASE, CTEs and safe aggregation at different levels |
| 04–07 | LAG, percentage change, DENSE_RANK, running totals, GROUP BY and HAVING |
| 08–10 | Customer frequency, first versus subsequent orders, conditional counts and date windows |
| 11–12 | Monthly cohorts, LEFT JOIN, buyer-month deduplication and gaps between purchases |
| 13–14 | Recency, frequency and monetary value (RFM), spend bands and NTILE |
| 15–16 | Basket self-joins, conditional probability, lift and correlated EXISTS |
| 17–18 | Sensitivity checks, before-and-after comparisons and contribution to growth |

**Practice.** Modify Q10 to include 120 days. Then change Q15 to require at least 200 joint orders. Explain why the eligible population shrinks in the first exercise and why a high lift by itself says little about the number of sales in the second.

## How the tables fit together

| Object | One row represents | Important fields |
|---|---|---|
| raw_retail | One original invoice line | Invoice number, product code and description, quantity, timestamp, unit price, customer ID, country |
| classified | A labelled source line | kind, signed_pence, sku, month |
| items | A merchandise sale or credit in the 12 full months | invoice_no, sku, quantity, signed_pence |
| sales_orders | One positive merchandise invoice | invoice_no (key), ordered_at, customer_id, gross_pence |
| purchase_sequence | One identified order | customer_id, purchase_no, previous_at, cohort |
| customer_metrics | One identified buyer | first_day, second_day, last_day, recency_days, frequency, monetary_pence |

An invoice can have many items. A buyer can have many invoices. Summing an order total after joining it to its items would overcount that invoice. Q03 combines one-row summaries to avoid this error. The SQL in **sql/02_model.sql** shows how the objects were created.

## Definitions and limits

- **Coverage.** Source dates run from 1 December 2010 through 9 December 2011. Q03–Q18 use 1 December 2010 through 30 November 2011. December 2011 is incomplete. One annual cycle cannot establish a recurring seasonal pattern.
- **Merchandise.** A stock code beginning with five digits is used as a product proxy. This keeps suffixes such as 85123A and omits codes such as POST, DOT and manual adjustments. It can omit unusual merchandise or related credits. Q02 quantifies excluded rows. Identical lines remain because the file lacks a unique line ID.
- **Sales.** A sale requires positive price, positive quantity and an invoice number without a leading C. Gross is the sum of sale lines. Credits are the absolute value of negative-quantity merchandise lines with positive prices, on their posting date. Net is gross less credits. A credit can reflect a cancellation or correction. Net merchandise sales may differ from accounting revenue. Average order value uses gross sales divided by qualifying invoices. No cost data is supplied.
- **Buyers.** Orders remain in behavioural counts even if later credited because the file lacks reliable order-to-credit links. Missing IDs account for 14.58% of gross sales. Those orders are included in store totals and excluded from buyer histories. First purchase means first observed here. A returning buyer's annual spend includes the first invoice, whereas subsequent-order spend excludes it.
- **Time.** Recency is days since last purchase on 1 December 2011. A repeat window counts calendar days from the first observed order and includes day zero unless specified. Q10 uses different eligible populations for each window. Q11 divides active buyers by the size of the original cohort. Month zero is 100%. Unobserved months are omitted.
- **Segmentation.** Q13 uses illustrative thresholds in order. Active high spend means at least four orders, at least £2,000 gross and a purchase in the last 60 days. Lapsed repeat means at least two orders and over 90 days since the latest purchase.
- **Pairs.** Q15 considers the 100 most ordered SKUs and requires 100 shared invoices. Confidence is the share of A orders containing B. Lift divides that share by the fraction of all orders containing B. These are associations. The file has no browsing, marketing exposure or experimental data.

## Public data and attribution

Chen, D. (2015). *Online Retail* [Dataset]. UCI Machine Learning Repository. [DOI](https://doi.org/10.24432/C5BW33) · [Dataset page](https://archive.ics.uci.edu/dataset/352/online+retail) · [Original download](https://archive.ics.uci.edu/static/public/352/online+retail.zip) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

The original workbook is available from UCI through the download link above. The loader retrieves it automatically. The SQLite copy converts identifiers to text, timestamps to ISO format and field names to snake case. Derived views and results apply the filters and calculations above. The 541,909 rows are public historical records from a UK-based retailer with many wholesale customers. No simulated rows are used.

Workbook SHA-256
`43465a06f2ccf7c8b5bd2892bc7defb52f97487934fe93b16ae4c3936424676d`

## Optional reproducibility steps

- **SQL only.** In a copy of retail.sqlite, run sql/02_model.sql to recreate only the derived objects from raw_retail. Run the checks, then any numbered query.
- **From Excel.** With Python 3.10+ and SQLite 3.35+, run `python -m pip install openpyxl matplotlib` and `python load_excel.py` from this directory. The script reads a local copy of the workbook or retrieves it from UCI if absent. It creates a separate rebuild.sqlite using sql/01_source.sql. Open that file, execute sql/02_model.sql, then run sql/04_checks.sql.
- **Export.** Run `python export.py rebuild.sqlite` to regenerate the 18 CSVs from that database or `python export.py` for the bundled database. Run `python dashboard.py` to redraw the PNG. The checks CSV is a snapshot of the supplied database.
