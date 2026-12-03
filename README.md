# retail-bank-sql-analysis
Retail Bank Analysis
# Retail Bank Customer, Channel & Credit Risk Analysis
An end-to-end SQL analysis of deposit behavior, digital channel spending, loan default trends, and customer inactivity for a retail bank's Product, Retention, Digital, and Credit Risk teams.

## Data
Five relational tables of a retail bank (`branches`, `customers`, `accounts`, `transactions`, and `loans`) comprising 12 branches, 1,200 customers, 2,044 accounts, 12,025 raw transaction rows (12,000 unique after removing 25 exact duplicates), and 600 loans, covering transactions from January 2023 to December 2024, analysed in SQLite (with ANSI-standard CTEs and window functions compatible with PostgreSQL).

## Results
- **Retention risk:** 173 previously active customers made zero deposits, withdrawals, or transfers between July 1 and December 31, 2024 (with inactivity reaching 712 days), creating an immediate target list for win-back outreach.
- **Segment pricing & perks:** Premium customers averaged $2,083.30 per deposit across 696 deposits ($1,399,978.25 total)—only 3.5% higher than the $2,013.40 average for other segments ($5,699,947.32 total)—showing that tier status does not drive significantly larger per-transaction deposits.
- **Channel & geographic concentration:** Lyon ($1,144,183.98; 16.12%) and Paris ($1,050,438.46; 14.80%) generate nearly one-third of all deposit volume, while digital spending concentrates in travel on online ($252,996.82) and ATM ($88,277.12) channels versus restaurants on mobile ($240,587.24).

## Decisions
- **Filtering loan and account `status`:** Normalized all status strings with `LOWER(TRIM(status))` before filtering so inconsistent casing or trailing spaces never distort counts. For loan default rates, counted only loans explicitly matching `'defaulted'` in the numerator while keeping all originated loans (`active`, `paid_off`, `defaulted`) in the denominator rather than treating paid-off loans as defaults.
- **Duplicate transaction rows:** Identified 25 exact-duplicate rows in `transactions` (12,025 raw rows vs. 12,000 distinct rows) and applied a standardized `clean_transactions` CTE (`SELECT DISTINCT * FROM transactions`) across every query to prevent double-counting volume and transaction counts.
- **Transactions without an amount and customers without a city:** Excluded rows where `amount IS NULL` (and blank `merchant_category` strings via `TRIM(...) <> ''`) when calculating category-level channel spending so incomplete records do not skew averages, while grouping `NULL` or blank `customers.city` values into `'Unknown'` via `COALESCE(NULLIF(TRIM(city), ''), 'Unknown')` so city deposit shares still reconcile to 100.00% ($251,597.66 or 3.54%).
- **Never comparing cumulative deposits with current balances:** Account `balance` represents a point-in-time snapshot at data extract, whereas historical deposits sum inflows over two years without accounting for withdrawals, transfers, fees, or opening balances—making direct ratio comparisons analytically invalid.
- **Fees and interest excluded from customer activity:** Filtered active customer behavior strictly to `LOWER(TRIM(type)) IN ('deposit', 'withdrawal', 'transfer')` because `fee` and `interest` entries are system-posted by the bank and would falsely mask dormant accounts as active.
- **What went wrong along the way:** Early aggregate checks overstated deposit volume until auditing row uniqueness exposed the 25 duplicate transaction records and inconsistent string formatting across `status` and `city`.
- **What I would do differently:** Build an automated data-profiling and reconciliation script (checking row counts, `NULL` rates, duplicate keys, and grand totals) before writing business queries, and standardize date extraction (`EXTRACT` / `DATE_TRUNC`) for seamless cross-dialect portability.

## Interview script
### 1. What problem did you work on, and for whom?
I analyzed customer deposit behavior, digital channel spending, loan default trends, and account inactivity across a retail bank’s transaction and lending portfolio. The findings were prepared for the Product, Retention, Digital, and Credit Risk teams to guide customer segmentation, re-engagement outreach, channel strategy, and portfolio risk monitoring.

### 2. What data did you use, and what are its limits?
I used five relational tables (`branches`, `customers`, `accounts`, `transactions`, and `loans`) covering banking activity through December 31, 2024. Key limitations included 25 exact-duplicate transaction rows that had to be deduplicated via `DISTINCT`, missing or blank values in `customers.city` (grouped as `Unknown`, representing 3.54% of deposits) and `transactions.merchant_category` (excluded from category-level spend), and small monthly loan origination counts—such as only 3 new loans in October 2024—that can distort monthly default rate percentages.

### 3. How did you go about it, and why that way?
First, I audited data quality and established consistent hygiene rules—deduplicating `transactions` inside a `clean_transactions` CTE, normalizing text fields with `LOWER(TRIM(...))`, and standardizing blanks with `COALESCE(NULLIF(...), 'Unknown')`. I chose SQL because joining five normalized tables and applying window functions (`SUM() OVER()`, `ROW_NUMBER()`, and `LAG()`) allowed me to compute city deposit shares, top-3 merchant categories per channel, and month-over-month growth directly at the database layer without intermediate spreadsheet errors.

### 4. What did you find? Give the key number.
173 previously active customers had made zero deposits, withdrawals, or transfers since July 1, 2024 (with inactivity reaching 712 days), and premium customers averaged $2,083.30 per deposit—only 3.5% higher than the $2,013.40 average for other segments.

### 5. How do you know it is right?
I verified every query against expected row counts and business invariants: confirming city deposit shares summed to 100.00% across all 11 groups (`Unknown` included), reconciling total deposits across segment and monthly queries ($7,099,925.57 total), and ensuring duplicate transaction rows were removed before every aggregation.

### 6. With one more day, what would you do?
I would investigate the root cause of the 3.54% `Unknown` city records in the onboarding pipeline and analyze churn predictors among the 173 quiet customers—such as whether account inactivity correlates with loan defaults, low balances, or specific acquisition channels.

### 7. What did you hand to an AI assistant, and what did you check yourself?
I used an AI assistant to draft initial SQL syntax templates, structure the `business_queries.sql` documentation, and refine interview phrasing, while I personally audited the raw schema, discovered the 25 duplicate transactions and blank city/category edge cases, verified every output table against expected row counts, and validated the business interpretation of each number.
