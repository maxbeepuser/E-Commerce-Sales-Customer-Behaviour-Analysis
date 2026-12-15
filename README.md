# E-Commerce Sales & Customer Behaviour Analysis

Did returning customers drive the November 2011 sales spike?

Gross merchandise sales rose by **£351,076** from October. Repeat orders added £171,345, while sales from customers making their first recorded purchase fell by £34,842. The biggest change came from [orders with no customer ID](results/18_november_growth.csv). They accounted for **61% of the increase**, leaving most of the growth unattributed.

![Monthly sales, November growth by order type and customer retention](retail_dashboard.png)

## What counts as a repeat purchase?

Two invoices on the same day could be a split order. Among the 3,321 buyers with 90 days of follow-up, [47.21%](results/10_repeat_windows.csv) placed another order within that window. Requiring a purchase on a [later date](results/17_different_day.csv) brought the rate down to **45.05%**.

## Run the SQL

Run `python restore.py` from the project folder, then open `retail.sqlite` in SQLite 3.35 or later. The [analysis file](sql/03_analysis.sql) contains 18 queries. Q18 breaks down November sales. Q10 and Q17 compare the two repeat purchase definitions.

[Data model](sql/02_model.sql) · [Query results](results/) · [Validation checks](sql/04_checks.sql)

## Data

D. Chen (2015), [Online Retail](https://doi.org/10.24432/C5BW33), UCI Machine Learning Repository, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

The SQLite version standardises dates and IDs. The analysis covers December 2010 through November 2011, the last 12 complete months in the file. It treats stock codes starting with five digits as merchandise and subtracts credits when calculating net sales.
