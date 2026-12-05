-- PesaPap growth analysis: SQL (SQLite dialect).
-- Each query starts with a "-- [id]" header line followed by the business
-- question it answers. The notebook splits this file on those headers.

-- [validation] Business question: Is the data trustworthy enough to analyse?
-- Row counts, duplicate keys, orphan foreign keys, nulls, invalid amounts,
-- date ranges, and transactions that happen before the user signed up.
SELECT 'users rows' AS check_name, COUNT(*) AS result FROM users
UNION ALL SELECT 'transactions rows', COUNT(*) FROM transactions
UNION ALL SELECT 'experiment rows', COUNT(*) FROM experiment
UNION ALL SELECT 'duplicate user_id in users', COUNT(*) - COUNT(DISTINCT user_id) FROM users
UNION ALL SELECT 'duplicate txn_id in transactions', COUNT(*) - COUNT(DISTINCT txn_id) FROM transactions
UNION ALL SELECT 'duplicate user_id in experiment', COUNT(*) - COUNT(DISTINCT user_id) FROM experiment
UNION ALL SELECT 'orphan transactions (no user)', COUNT(*) FROM transactions t
          LEFT JOIN users u ON u.user_id = t.user_id WHERE u.user_id IS NULL
UNION ALL SELECT 'orphan experiment rows (no user)', COUNT(*) FROM experiment e
          LEFT JOIN users u ON u.user_id = e.user_id WHERE u.user_id IS NULL
UNION ALL SELECT 'null values (all tables)',
          (SELECT COUNT(*) FROM users WHERE signup_date IS NULL OR county IS NULL OR acquisition_channel IS NULL)
        + (SELECT COUNT(*) FROM transactions WHERE user_id IS NULL OR txn_date IS NULL OR product IS NULL OR amount IS NULL)
        + (SELECT COUNT(*) FROM experiment WHERE "group" IS NULL OR converted IS NULL)
UNION ALL SELECT 'non-positive amounts', COUNT(*) FROM transactions WHERE amount <= 0
UNION ALL SELECT 'transactions before signup date', COUNT(*) FROM transactions t
          JOIN users u ON u.user_id = t.user_id WHERE t.txn_date < u.signup_date
UNION ALL SELECT 'first signup (yyyymmdd)', CAST(REPLACE(MIN(signup_date), '-', '') AS INTEGER) FROM users
UNION ALL SELECT 'last signup (yyyymmdd)', CAST(REPLACE(MAX(signup_date), '-', '') AS INTEGER) FROM users
UNION ALL SELECT 'first transaction (yyyymmdd)', CAST(REPLACE(MIN(txn_date), '-', '') AS INTEGER) FROM transactions
UNION ALL SELECT 'last transaction (yyyymmdd)', CAST(REPLACE(MAX(txn_date), '-', '') AS INTEGER) FROM transactions;

-- [a] Business question: What are the headline KPIs: how many users, how many
-- are active, how many transactions, and what is total and average payment value?
SELECT
    (SELECT COUNT(*) FROM users)                                   AS registered_users,
    COUNT(DISTINCT user_id)                                        AS active_users,
    ROUND(100.0 * COUNT(DISTINCT user_id) / (SELECT COUNT(*) FROM users), 1) AS activation_pct,
    COUNT(*)                                                       AS transactions,
    ROUND(SUM(amount))                                             AS gpv_kes,
    ROUND(AVG(amount), 1)                                          AS avg_txn_kes,
    ROUND(1.0 * COUNT(*) / COUNT(DISTINCT user_id), 2)             AS txns_per_active_user,
    ROUND(SUM(amount) / (SELECT COUNT(*) FROM users))              AS gpv_per_registered_user
FROM transactions;

-- [b] Business question: How are monthly active users, transactions and gross
-- payment value trending month by month? (Jan and Jun are partial months.)
SELECT
    substr(txn_date, 1, 7)      AS month,
    COUNT(DISTINCT user_id)     AS monthly_active_users,
    COUNT(*)                    AS transactions,
    ROUND(SUM(amount))          AS gpv_kes,
    ROUND(AVG(amount))          AS avg_txn_kes
FROM transactions
GROUP BY substr(txn_date, 1, 7)
ORDER BY month;

-- [c] Business question: Which products drive volume and value?
-- Share of transactions and of GPV by product.
SELECT
    product,
    COUNT(*)                                                                 AS transactions,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM transactions), 1)         AS pct_of_txns,
    ROUND(SUM(amount))                                                       AS gpv_kes,
    ROUND(100.0 * SUM(amount) / (SELECT SUM(amount) FROM transactions), 1)   AS pct_of_gpv,
    ROUND(AVG(amount))                                                       AS avg_txn_kes
FROM transactions
GROUP BY product
ORDER BY gpv_kes DESC;

-- [d] Business question: Which counties perform best on activation and value
-- per registered user?
SELECT
    u.county,
    COUNT(DISTINCT u.user_id)                                                 AS registered_users,
    COUNT(DISTINCT t.user_id)                                                 AS active_users,
    ROUND(100.0 * COUNT(DISTINCT t.user_id) / COUNT(DISTINCT u.user_id), 1)   AS activation_pct,
    ROUND(COALESCE(SUM(t.amount), 0))                                         AS gpv_kes,
    ROUND(COALESCE(SUM(t.amount), 0) / COUNT(DISTINCT u.user_id))             AS gpv_per_registered_user
FROM users u
LEFT JOIN transactions t ON t.user_id = u.user_id
GROUP BY u.county
ORDER BY gpv_per_registered_user DESC;

-- [e] Business question: Which acquisition channels bring the most valuable
-- users (activation, transactions per user, GPV per registered user)?
SELECT
    u.acquisition_channel,
    COUNT(DISTINCT u.user_id)                                                 AS registered_users,
    COUNT(DISTINCT t.user_id)                                                 AS active_users,
    ROUND(100.0 * COUNT(DISTINCT t.user_id) / COUNT(DISTINCT u.user_id), 1)   AS activation_pct,
    COUNT(t.txn_id)                                                           AS transactions,
    ROUND(1.0 * COUNT(t.txn_id) / COUNT(DISTINCT u.user_id), 2)               AS txns_per_registered_user,
    ROUND(COALESCE(SUM(t.amount), 0) / COUNT(DISTINCT u.user_id))             AS gpv_per_registered_user
FROM users u
LEFT JOIN transactions t ON t.user_id = u.user_id
GROUP BY u.acquisition_channel
ORDER BY gpv_per_registered_user DESC;

-- [f] Business question: Of the users who signed up in each month (cohort),
-- what share transacted in month 0, 1, 2 ... after signup month (cohort retention)?
-- Only transactions on or after the signup date are counted, because some
-- transactions are dated before signup (see validation).
WITH cohort AS (
    SELECT user_id,
           signup_date,
           substr(signup_date, 1, 7) AS cohort_month,
           CAST(substr(signup_date, 1, 4) AS INTEGER) * 12
             + CAST(substr(signup_date, 6, 2) AS INTEGER) AS cohort_idx
    FROM users
),
cohort_size AS (
    SELECT cohort_month, COUNT(*) AS cohort_users
    FROM cohort
    GROUP BY cohort_month
),
activity AS (
    SELECT DISTINCT
        c.cohort_month,
        c.user_id,
        (CAST(substr(t.txn_date, 1, 4) AS INTEGER) * 12
           + CAST(substr(t.txn_date, 6, 2) AS INTEGER)) - c.cohort_idx AS months_since_signup
    FROM cohort c
    JOIN transactions t ON t.user_id = c.user_id
    WHERE t.txn_date >= c.signup_date
)
SELECT
    a.cohort_month,
    s.cohort_users,
    a.months_since_signup,
    COUNT(DISTINCT a.user_id)                                         AS active_users,
    ROUND(100.0 * COUNT(DISTINCT a.user_id) / s.cohort_users, 1)      AS retention_pct
FROM activity a
JOIN cohort_size s ON s.cohort_month = a.cohort_month
GROUP BY a.cohort_month, s.cohort_users, a.months_since_signup
ORDER BY a.cohort_month, a.months_since_signup;

-- [g] Business question: How is GPV changing month over month, overall and
-- is each month growing, flat or declining versus the previous month?
-- Uses a CTE, LAG for the previous month, and CASE WHEN to label the trend
-- (+/-2% is treated as flat). Jan and Jun are partial months, so their
-- growth figures are flagged rather than trusted.
WITH monthly AS (
    SELECT
        substr(txn_date, 1, 7) AS month,
        COUNT(*)               AS transactions,
        SUM(amount)            AS gpv
    FROM transactions
    GROUP BY substr(txn_date, 1, 7)
),
with_prev AS (
    SELECT
        month,
        transactions,
        gpv,
        LAG(gpv) OVER (ORDER BY month) AS prev_gpv
    FROM monthly
)
SELECT
    month,
    transactions,
    ROUND(gpv)      AS gpv_kes,
    ROUND(prev_gpv) AS prev_month_gpv_kes,
    ROUND(100.0 * (gpv - prev_gpv) / prev_gpv, 1) AS mom_growth_pct,
    CASE
        WHEN prev_gpv IS NULL                       THEN 'first month (partial)'
        WHEN month = '2026-06'                      THEN 'partial month, not comparable'
        WHEN (gpv - prev_gpv) / prev_gpv >  0.02    THEN 'growing'
        WHEN (gpv - prev_gpv) / prev_gpv < -0.02    THEN 'declining'
        ELSE 'flat'
    END AS trend
FROM with_prev
ORDER BY month;

-- [h] Business question: Who are our best and most at-risk customers?
-- RFM segmentation of active users: recency (days since last transaction),
-- frequency (transaction count), monetary (total KES), scored 1-5 with NTILE,
-- plus the average gap between a user's transactions using LAG.
-- Uses a CTE chain, LAG, and CASE WHEN to assign the segment.
WITH txn_gaps AS (
    SELECT
        user_id,
        txn_date,
        amount,
        julianday(txn_date)
          - julianday(LAG(txn_date) OVER (PARTITION BY user_id ORDER BY txn_date, txn_id)) AS gap_days
    FROM transactions
),
rfm_base AS (
    SELECT
        user_id,
        CAST(julianday((SELECT MAX(txn_date) FROM transactions)) - julianday(MAX(txn_date)) AS INTEGER) AS recency_days,
        COUNT(*)                 AS frequency,
        ROUND(SUM(amount))       AS monetary_kes,
        ROUND(AVG(gap_days), 1)  AS avg_gap_days
    FROM txn_gaps
    GROUP BY user_id
),
rfm_scored AS (
    SELECT
        *,
        NTILE(5) OVER (ORDER BY recency_days DESC)  AS r_score,
        NTILE(5) OVER (ORDER BY frequency ASC, monetary_kes ASC) AS f_score,
        NTILE(5) OVER (ORDER BY monetary_kes ASC)   AS m_score
    FROM rfm_base
)
SELECT
    user_id, recency_days, frequency, monetary_kes, avg_gap_days,
    r_score, f_score, m_score,
    CASE
        WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 3                  THEN 'Loyal'
        WHEN m_score >= 4                                   THEN 'Big spenders'
        WHEN r_score <= 2 AND f_score >= 3                  THEN 'At risk'
        WHEN r_score <= 2 AND f_score <= 2                  THEN 'Lost / dormant'
        ELSE 'Regular'
    END AS segment
FROM rfm_scored
ORDER BY monetary_kes DESC;

-- [exp_summary] Supporting query for the experiment. Business question: Did the
-- simplified onboarding screen (group B) convert more users than control (group A)?
SELECT
    "group",
    COUNT(*)                          AS users,
    SUM(converted)                    AS conversions,
    ROUND(100.0 * AVG(converted), 2)  AS conversion_rate_pct
FROM experiment
GROUP BY "group"
ORDER BY "group";

-- [exp_balance] Supporting query for the experiment. Business question: Are the
-- two groups balanced on county, channel and signup month (randomisation check)?
SELECT
    e."group",
    u.county,
    u.acquisition_channel,
    substr(u.signup_date, 1, 7) AS signup_month
FROM experiment e
JOIN users u ON u.user_id = e.user_id;
