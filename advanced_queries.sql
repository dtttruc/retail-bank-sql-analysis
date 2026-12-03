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
