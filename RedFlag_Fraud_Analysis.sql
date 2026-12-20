SHOW DATABASES;
USE redflag;
SHOW TABLES;
SELECT * 
FROM transactions
LIMIT 10;
SELECT COUNT(*) AS total_transactions
FROM transactions;
SELECT COUNT(DISTINCT user_id) AS total_users
FROM transactions;
SELECT 
    status,
    COUNT(*) AS total_transactions
FROM transactions
GROUP BY status;SELECT
    MIN(amount) AS minimum_amount,
    MAX(amount) AS maximum_amount,
    ROUND(AVG(amount), 2) AS average_amount,
    ROUND(SUM(amount), 2) AS total_amount
FROM transactions;
SELECT
    payment_mode,
    COUNT(*) AS total_transactions,
    ROUND(SUM(amount), 2) AS total_amount
FROM transactions
GROUP BY payment_mode
ORDER BY total_transactions DESC;
SELECT
    city,
    COUNT(*) AS total_transactions,
    ROUND(SUM(amount), 2) AS total_amount
FROM transactions
GROUP BY city
ORDER BY total_transactions DESC;
SELECT
    txn_type,
    COUNT(*) AS total_transactions,
    ROUND(SUM(amount), 2) AS total_amount
FROM transactions
GROUP BY txn_type
ORDER BY total_transactions DESC;
SELECT
    txn_id,
    user_id,
    amount,
    city,
    payment_mode,
    status
FROM transactions
WHERE amount >= 50000
ORDER BY amount DESC
LIMIT 20;
SELECT
    user_id,
    DATE(txn_time) AS transaction_date,
    COUNT(DISTINCT txn_id) AS total_transactions
FROM transactions
GROUP BY user_id, DATE(txn_time)
HAVING COUNT(DISTINCT txn_id) >= 30
ORDER BY total_transactions DESC;
SELECT
    txn_id,
    user_id,
    amount,
    city,
    payment_mode,
    txn_time
FROM transactions
WHERE amount > 75000
ORDER BY amount DESC;
SELECT
    user_id,
    COUNT(*) AS failed_attempts
FROM transactions
WHERE status = 'FAILED'
GROUP BY user_id
HAVING COUNT(*) >= 5
ORDER BY failed_attempts DESC;
SELECT
    a.user_id,
    a.txn_id AS transaction_1,
    b.txn_id AS transaction_2,
    a.txn_time AS time_1,
    b.txn_time AS time_2
FROM transactions a
JOIN transactions b
    ON a.user_id = b.user_id
    AND a.txn_id < b.txn_id
    AND TIMESTAMPDIFF(SECOND, a.txn_time, b.txn_time) BETWEEN 0 AND 300
ORDER BY a.user_id
LIMIT 100;
SELECT
    txn_id,
    user_id,
    amount,
    city,
    txn_time
FROM transactions
WHERE amount > (
    SELECT AVG(amount) + 3 * STDDEV(amount)
    FROM transactions
)
ORDER BY amount DESC;
SELECT
    city,
    COUNT(*) AS failed_transactions,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM transactions WHERE status = 'FAILED'),
        2
    ) AS failure_percentage
FROM transactions
WHERE status = 'FAILED'
GROUP BY city
ORDER BY failed_transactions DESC;
SELECT
    user_id,
    COUNT(*) AS credit_transactions,
    ROUND(SUM(amount), 2) AS total_credit_amount
FROM transactions
WHERE txn_type = 'CREDIT'
GROUP BY user_id
HAVING COUNT(*) >= 8
ORDER BY credit_transactions DESC;
SELECT
    user_id,
    COUNT(*) AS round_transactions,
    SUM(amount) AS total_amount
FROM transactions
WHERE amount IN (100, 200, 500, 1000, 2000, 5000, 10000)
GROUP BY user_id
HAVING COUNT(*) >= 15
ORDER BY round_transactions DESC;
SELECT
    user_id,
    DATE(txn_time) AS transaction_date,
    COUNT(*) AS small_transactions
FROM transactions
WHERE amount < 10
GROUP BY user_id, DATE(txn_time)
HAVING COUNT(*) >= 30
ORDER BY small_transactions DESC;
SELECT
    user_id,
    COUNT(*) AS failed_transactions
FROM transactions
WHERE status = 'FAILED'
GROUP BY user_id
HAVING COUNT(*) >= 20
ORDER BY failed_transactions DESC;
SELECT
    user_id,
    COUNT(*) AS total_transactions,
    SUM(
        CASE
            WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1
            ELSE 0
        END
    ) AS odd_hour_transactions,
    ROUND(
        SUM(
            CASE
                WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1
                ELSE 0
            END
        ) * 100.0 / COUNT(*),
        2
    ) AS odd_hour_percentage
FROM transactions
GROUP BY user_id
HAVING COUNT(*) >= 30
   AND SUM(
        CASE
            WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1
            ELSE 0
        END
   ) * 100.0 / COUNT(*) >= 80
ORDER BY odd_hour_percentage DESC;
SELECT
    user_id,
    COUNT(*) AS total_transactions,
    SUM(CASE
        WHEN txn_type = 'REFUND' THEN 1
        ELSE 0
    END) AS refund_transactions,
    ROUND(
        SUM(CASE
            WHEN txn_type = 'REFUND' THEN 1
            ELSE 0
        END) * 100.0 / COUNT(*),
        2
    ) AS refund_percentage
FROM transactions
GROUP BY user_id
HAVING COUNT(*) >= 20
   AND SUM(CASE
        WHEN txn_type = 'REFUND' THEN 1
        ELSE 0
   END) * 100.0 / COUNT(*) > 40
ORDER BY refund_percentage DESC;
SELECT
    user_id,
    COUNT(DISTINCT city) AS different_cities,
    COUNT(*) AS total_transactions
FROM transactions
GROUP BY user_id
HAVING COUNT(DISTINCT city) >= 4
ORDER BY different_cities DESC;
SELECT
    user_id,
    COUNT(DISTINCT payment_mode) AS different_payment_modes,
    COUNT(*) AS total_transactions
FROM transactions
GROUP BY user_id
HAVING COUNT(DISTINCT payment_mode) >= 4
ORDER BY different_payment_modes DESC;
WITH transaction_gaps AS (
    SELECT
        user_id,
        txn_time,
        LAG(txn_time) OVER (
            PARTITION BY user_id
            ORDER BY txn_time
        ) AS previous_txn_time
    FROM transactions
),
dormant_users AS (
    SELECT
        user_id,
        previous_txn_time,
        txn_time AS reactivation_time,
        TIMESTAMPDIFF(
            DAY, previous_txn_time, txn_time
        ) AS inactive_days
    FROM transaction_gaps
    WHERE previous_txn_time IS NOT NULL
      AND TIMESTAMPDIFF(
          DAY, previous_txn_time, txn_time
      ) >= 90
)
SELECT
    d.user_id,
    d.inactive_days,
    d.reactivation_time,
    COUNT(t.txn_id) AS transactions_after_reactivation
FROM dormant_users d
JOIN transactions t
    ON t.user_id = d.user_id
   AND t.txn_time >= d.reactivation_time
GROUP BY
    d.user_id,
    d.previous_txn_time,
    d.reactivation_time,
    d.inactive_days
HAVING COUNT(t.txn_id) >= 15
ORDER BY transactions_after_reactivation DESC;
SELECT
    user_id,
    DATE(txn_time) AS transaction_date,
    COUNT(*) AS transaction_count,
    ROUND(SUM(amount), 2) AS total_amount
FROM transactions
WHERE amount BETWEEN 45000 AND 49999.99
GROUP BY user_id, DATE(txn_time)
HAVING COUNT(*) >= 3
ORDER BY transaction_count DESC;
SELECT
    user_id,
    COUNT(*) AS high_value_failed_transactions,
    ROUND(SUM(amount), 2) AS total_amount
FROM transactions
WHERE status = 'FAILED'
  AND amount >= 10000
GROUP BY user_id
HAVING COUNT(*) >= 10
ORDER BY high_value_failed_transactions DESC;
WITH user_merchant AS (
    SELECT
        merchant_id,
        user_id,
        SUM(amount) AS user_amount
    FROM transactions
    GROUP BY merchant_id, user_id
),
ranked_users AS (
    SELECT
        merchant_id,
        user_id,
        user_amount,
        ROW_NUMBER() OVER (
            PARTITION BY merchant_id
            ORDER BY user_amount DESC
        ) AS user_rank
    FROM user_merchant
),
merchant_totals AS (
    SELECT
        merchant_id,
        SUM(amount) AS merchant_total
    FROM transactions
    GROUP BY merchant_id
)
SELECT
    r.merchant_id,
    ROUND(SUM(
        CASE WHEN r.user_rank <= 5
             THEN r.user_amount ELSE 0 END
    ), 2) AS top_5_amount,
    ROUND(m.merchant_total, 2) AS merchant_total,
    ROUND(
        SUM(CASE WHEN r.user_rank <= 5
                 THEN r.user_amount ELSE 0 END)
        * 100.0 / m.merchant_total, 2
    ) AS top_5_percentage
FROM ranked_users r
JOIN merchant_totals m
    ON r.merchant_id = m.merchant_id
GROUP BY r.merchant_id, m.merchant_total
HAVING SUM(
    CASE WHEN r.user_rank <= 5
         THEN r.user_amount ELSE 0 END
) > m.merchant_total * 0.60;
