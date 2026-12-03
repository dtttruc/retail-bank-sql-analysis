-- A1. Where do customers spend through each channel?
-- Answer: Travel leads spending volume on both online ($252,996.82) and ATM ($88,277.12) channels, 
--while mobile spending is led by restaurants ($240,587.24) and branch spending is led by groceries ($42,175.19).
WITH clean_transactions AS (
    SELECT DISTINCT *
    FROM transactions
),
spending_by_channel_category AS (
    SELECT
        LOWER(TRIM(channel)) AS channel,
        TRIM(merchant_category) AS merchant_category,
        SUM(amount) AS raw_volume
    FROM clean_transactions
    WHERE LOWER(TRIM(type)) IN ('withdrawal', 'transfer')
      AND amount IS NOT NULL
      AND merchant_category IS NOT NULL
      AND TRIM(merchant_category) <> ''
    GROUP BY
        LOWER(TRIM(channel)),
        TRIM(merchant_category)
),
ranked_categories AS (
    SELECT
        channel,
        merchant_category,
        ROUND(raw_volume, 2) AS volume,
        ROW_NUMBER() OVER (
            PARTITION BY channel
            ORDER BY raw_volume DESC, merchant_category ASC
        ) AS rank_in_channel
    FROM spending_by_channel_category
)
SELECT
    channel,
    merchant_category,
    volume,
    rank_in_channel
FROM ranked_categories
WHERE rank_in_channel <= 3
ORDER BY channel, rank_in_channel;
-- A2. How do deposits change from one month to the next?
-- Answer: Across 2023–2024, monthly deposit volume swung sharply from a +32.90% surge in April 2023 ($373,724.75 vs. $281,217.06) 
--to a -35.43% drop in June 2023 ($243,010.15 vs. $376,377.60), peaking overall in May 2023 at $376,377.60 
--and dipping lowest in February 2023 at $221,349.95.
WITH clean_transactions AS (
    SELECT DISTINCT *
    FROM transactions
),
monthly_deposits AS (
    SELECT
        strftime('%Y-%m', txn_date) AS month,
        SUM(amount) AS raw_deposits
    FROM clean_transactions
    WHERE LOWER(TRIM(type)) = 'deposit'
    GROUP BY strftime('%Y-%m', txn_date)
),
lagged_deposits AS (
    SELECT
        month,
        raw_deposits,
        LAG(raw_deposits, 1) OVER (ORDER BY month) AS prev_raw_deposits
    FROM monthly_deposits
)
SELECT
    month,
    ROUND(raw_deposits, 2) AS total_deposits,
    ROUND(prev_raw_deposits, 2) AS prev_month_deposits,
    ROUND(100.0 * (raw_deposits - prev_raw_deposits) / prev_raw_deposits, 2) AS mom_growth_pct
FROM lagged_deposits
ORDER BY month;
