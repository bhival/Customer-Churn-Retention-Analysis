USE connectsphere;

-- Calendar-month retention: active users / original signup cohort size.
CREATE OR REPLACE VIEW vw_signup_cohort_sizes AS
SELECT DATE_FORMAT(signup_date, '%Y-%m-01') AS cohort_month, COUNT(*) AS cohort_size
FROM users WHERE signup_date < '2026-01-01' GROUP BY cohort_month;

CREATE OR REPLACE VIEW vw_monthly_cohort_activity AS
SELECT DATE_FORMAT(u.signup_date, '%Y-%m-01') AS cohort_month,
       DATE_FORMAT(e.event_timestamp, '%Y-%m-01') AS activity_month,
       PERIOD_DIFF(EXTRACT(YEAR_MONTH FROM e.event_timestamp), EXTRACT(YEAR_MONTH FROM u.signup_date)) AS month_number,
       COUNT(DISTINCT u.user_id) AS active_users
FROM users u JOIN app_events e ON u.user_id = e.user_id
WHERE e.event_timestamp >= u.signup_date AND e.event_timestamp < '2026-01-01'
GROUP BY cohort_month, activity_month, month_number;

-- Include observed months with zero activity; exclude future months.
CREATE OR REPLACE VIEW vw_monthly_cohort_retention AS
SELECT c.cohort_month, c.cohort_size, m.activity_month,
       PERIOD_DIFF(EXTRACT(YEAR_MONTH FROM m.activity_month), EXTRACT(YEAR_MONTH FROM c.cohort_month)) AS month_number,
       COALESCE(a.active_users, 0) AS active_users,
       ROUND(100 * COALESCE(a.active_users, 0) / c.cohort_size, 2) AS retention_pct
FROM vw_signup_cohort_sizes c
CROSS JOIN (
    SELECT '2025-01-01' AS activity_month UNION ALL SELECT '2025-02-01'
    UNION ALL SELECT '2025-03-01' UNION ALL SELECT '2025-04-01'
    UNION ALL SELECT '2025-05-01' UNION ALL SELECT '2025-06-01'
    UNION ALL SELECT '2025-07-01' UNION ALL SELECT '2025-08-01'
    UNION ALL SELECT '2025-09-01' UNION ALL SELECT '2025-10-01'
    UNION ALL SELECT '2025-11-01' UNION ALL SELECT '2025-12-01'
) m
LEFT JOIN vw_monthly_cohort_activity a ON a.cohort_month = c.cohort_month AND a.activity_month = m.activity_month
WHERE m.activity_month >= c.cohort_month;

SELECT * FROM vw_monthly_cohort_retention ORDER BY cohort_month, month_number;

SELECT month_number, SUM(cohort_size) AS eligible_users, SUM(active_users) AS retained_users,
       ROUND(100 * SUM(active_users) / NULLIF(SUM(cohort_size), 0), 2) AS retention_pct
FROM vw_monthly_cohort_retention GROUP BY month_number ORDER BY month_number;

-- Exact calendar-day retention; only cohorts with complete follow-up.
CREATE OR REPLACE VIEW vw_daily_retention_flags AS
SELECT u.user_id, DATE(u.signup_date) AS signup_day,
       MAX(CASE WHEN DATEDIFF(e.event_timestamp, u.signup_date) = 1 THEN 1 ELSE 0 END) AS day_1,
       MAX(CASE WHEN DATEDIFF(e.event_timestamp, u.signup_date) = 7 THEN 1 ELSE 0 END) AS day_7,
       MAX(CASE WHEN DATEDIFF(e.event_timestamp, u.signup_date) = 14 THEN 1 ELSE 0 END) AS day_14,
       MAX(CASE WHEN DATEDIFF(e.event_timestamp, u.signup_date) = 30 THEN 1 ELSE 0 END) AS day_30
FROM users u LEFT JOIN app_events e ON u.user_id = e.user_id
    AND e.event_timestamp >= u.signup_date AND e.event_timestamp < '2026-01-01'
    AND DATEDIFF(e.event_timestamp, u.signup_date) <= 30
WHERE DATE(u.signup_date) <= '2025-12-01'
GROUP BY u.user_id, DATE(u.signup_date);

SELECT COUNT(*) AS eligible_users, ROUND(100 * AVG(day_1), 2) AS day_1_retention_pct,
       ROUND(100 * AVG(day_7), 2) AS day_7_retention_pct,
       ROUND(100 * AVG(day_14), 2) AS day_14_retention_pct,
       ROUND(100 * AVG(day_30), 2) AS day_30_retention_pct
FROM vw_daily_retention_flags;

SELECT DATE_FORMAT(signup_day, '%Y-%m') AS signup_month, COUNT(*) AS cohort_size,
       ROUND(100 * AVG(day_1), 2) AS day_1_retention_pct,
       ROUND(100 * AVG(day_7), 2) AS day_7_retention_pct,
       ROUND(100 * AVG(day_14), 2) AS day_14_retention_pct,
       ROUND(100 * AVG(day_30), 2) AS day_30_retention_pct
FROM vw_daily_retention_flags GROUP BY signup_month ORDER BY signup_month;
