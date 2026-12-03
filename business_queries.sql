--Q1. Who are our 5 best depositors?
--Answer: John Petit (#1007) leads all depositors with $99,810.63 across 7 deposits, 
--followed by Nora Martin ($66,214.26), Sophie Brown ($36,586.50), Sophie Martin ($27,128.48), and David Johnson ($25,217.50).
WITH clean_transactions AS (
    SELECT DISTINCT *
    FROM transactions)
SELECT
    c.id AS customer_id,
    c.name AS customer_name,
    COUNT(t.id) AS deposit_count,
    ROUND(SUM(t.amount), 2) AS total_deposits
FROM customers AS c
JOIN accounts AS a
    ON a.customer_id = c.id
JOIN clean_transactions AS t
    ON t.account_id = a.id
WHERE LOWER(TRIM(t.type)) = 'deposit'
GROUP BY c.id, c.name
ORDER BY total_deposits DESC, deposit_count DESC, c.id
LIMIT 5;
--Q2. How did deposits move month by month in 2024?
--Answer: Monthly deposits in 2024 peaked in January at $362,279.17 (165 deposits) and September at $341,059.40 (173 deposits), 
--while dipping to a low of $243,168.03 (124 deposits) in October.
WITH clean_transactions AS (
    SELECT DISTINCT *
    FROM transactions
),
monthly_deposits AS (
    SELECT
        strftime('%Y-%m', txn_date) AS month,
        COUNT(id) AS deposit_count,
        ROUND(SUM(amount), 2) AS total_deposits,
        ROUND(AVG(amount), 2) AS avg_deposit
    FROM clean_transactions
    WHERE LOWER(TRIM(type)) = 'deposit'
      AND strftime('%Y', txn_date) = '2024'
    GROUP BY month
)
SELECT
    month,
    deposit_count,
    total_deposits,
    avg_deposit
FROM monthly_deposits
ORDER BY month;
--Q3. Which cities bring the deposits?
--ANSWER: Lyon and Paris generate the largest shares of deposit volume at $1,144,183.98 (16.12%) and $1,050,438.46 (14.80%), respectively, 
--while customers with an Unknown city account for $251,597.66 (3.54%).
WITH clean_transactions AS (
    SELECT DISTINCT *
    FROM transactions
),
city_deposits AS (
    SELECT
        COALESCE(NULLIF(TRIM(c.city), ''), 'Unknown') AS city,
        SUM(t.amount) AS raw_deposits
    FROM customers AS c
    JOIN accounts AS a
        ON a.customer_id = c.id
    JOIN clean_transactions AS t
        ON t.account_id = a.id
    WHERE LOWER(TRIM(t.type)) = 'deposit'
    GROUP BY COALESCE(NULLIF(TRIM(c.city), ''), 'Unknown')
)
SELECT
    city,
    ROUND(raw_deposits, 2) AS total_deposits,
    ROUND(100.0 * raw_deposits / SUM(raw_deposits) OVER (), 2) AS pct_of_total
FROM city_deposits
ORDER BY total_deposits DESC, city;
--Q4. Are loan defaults getting worse?
--ANSWER: Monthly loan default rates fluctuated between 0% and 16.67% throughout 2023–2024 without a steady upward trend, spiking to 33.33% in October 2024 solely due to a small sample of 3 new loans (1 default) before returning to 0% in November 2024.
WITH normalized_loans AS (
    SELECT
        strftime('%Y-%m', start_date) AS month,
        LOWER(TRIM(status)) AS norm_status
    FROM loans
    WHERE start_date >= '2023-01-01'
)
SELECT
    month,
    COUNT(*) AS loans,
    SUM(CASE WHEN norm_status = 'defaulted' THEN 1 ELSE 0 END) AS defaulted,
    ROUND(
        100.0 * SUM(CASE WHEN norm_status = 'defaulted' THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS default_rate
FROM normalized_loans
WHERE month IS NOT NULL
GROUP BY month
ORDER BY month;
--Q5. Do premium customers deposit differently?
--ANSWER: Premium customers (196 depositors, 696 deposits) averaged $2,083.30 per deposit totaling $1,399,978.25, 
--only slightly higher (~3.5%) than the $2,013.40 average across the 890 depositors in other segments ($5,699,947.32 total).
WITH clean_transactions AS (
    SELECT DISTINCT *
    FROM transactions
),
customer_deposits AS (
    SELECT
        CASE
            WHEN LOWER(TRIM(c.segment)) = 'premium' THEN 'premium'
            ELSE 'other'
        END AS customer_group,
        c.id AS customer_id,
        t.id AS txn_id,
        t.amount
    FROM customers AS c
    JOIN accounts AS a
        ON a.customer_id = c.id
    JOIN clean_transactions AS t
        ON t.account_id = a.id
    WHERE LOWER(TRIM(t.type)) = 'deposit'
)
SELECT
    customer_group,
    COUNT(DISTINCT customer_id) AS customer_count,
    COUNT(txn_id) AS deposit_count,
    ROUND(SUM(amount), 2) AS total_deposits,
    ROUND(AVG(amount), 2) AS avg_deposit
FROM customer_deposits
GROUP BY customer_group
ORDER BY total_deposits DESC;
--Q6. Which customers have gone quiet?
--ANSWER: 173 previously active customers have recorded no deposits, withdrawals, or transfers since 1 July 2024, 
--led by Emma Johnson (#443) who has been inactive for 712 days (since 19 January 2023) as of 31 December 2024.
WITH clean_transactions AS (
    SELECT DISTINCT *
    FROM transactions
),
customer_activity AS (
    SELECT
        c.id AS customer_id,
        c.name AS customer_name,
        MAX(t.txn_date) AS last_txn_date
    FROM customers AS c
    JOIN accounts AS a
        ON a.customer_id = c.id
    JOIN clean_transactions AS t
        ON t.account_id = a.id
    WHERE LOWER(TRIM(t.type)) IN ('deposit', 'withdrawal', 'transfer')
    GROUP BY c.id, c.name
    HAVING MAX(t.txn_date) < '2024-07-01'
)
SELECT
    customer_id,
    customer_name,
    last_txn_date,
    CAST(JULIANDAY('2024-12-31') - JULIANDAY(last_txn_date) AS INTEGER) AS days_inactive
FROM customer_activity
ORDER BY days_inactive DESC, customer_id;
