USE connectsphere;

-- Expected counts from the cleaned dataset.
SELECT 'users' AS table_name, COUNT(*) AS actual_rows, 15000 AS expected_rows, CASE WHEN COUNT(*) = 15000 THEN 'PASS' ELSE 'FAIL' END AS result FROM users
UNION ALL
SELECT 'app_events' AS table_name, COUNT(*) AS actual_rows, 360196 AS expected_rows, CASE WHEN COUNT(*) = 360196 THEN 'PASS' ELSE 'FAIL' END AS result FROM app_events
UNION ALL
SELECT 'subscriptions' AS table_name, COUNT(*) AS actual_rows, 7878 AS expected_rows, CASE WHEN COUNT(*) = 7878 THEN 'PASS' ELSE 'FAIL' END AS result FROM subscriptions
UNION ALL
SELECT 'transactions' AS table_name, COUNT(*) AS actual_rows, 8250 AS expected_rows, CASE WHEN COUNT(*) = 8250 THEN 'PASS' ELSE 'FAIL' END AS result FROM transactions
UNION ALL
SELECT 'support_tickets' AS table_name, COUNT(*) AS actual_rows, 5200 AS expected_rows, CASE WHEN COUNT(*) = 5200 THEN 'PASS' ELSE 'FAIL' END AS result FROM support_tickets
UNION ALL
SELECT 'user_feedback' AS table_name, COUNT(*) AS actual_rows, 8500 AS expected_rows, CASE WHEN COUNT(*) = 8500 THEN 'PASS' ELSE 'FAIL' END AS result FROM user_feedback
UNION ALL
SELECT 'notifications' AS table_name, COUNT(*) AS actual_rows, 42000 AS expected_rows, CASE WHEN COUNT(*) = 42000 THEN 'PASS' ELSE 'FAIL' END AS result FROM notifications
UNION ALL
SELECT 'user_churn_labels' AS table_name, COUNT(*) AS actual_rows, 15000 AS expected_rows, CASE WHEN COUNT(*) = 15000 THEN 'PASS' ELSE 'FAIL' END AS result FROM user_churn_labels;

-- Each integrity check should return zero exceptions.
SELECT 'transaction ownership' AS validation, COUNT(*) AS exceptions
FROM transactions t JOIN subscriptions s ON t.subscription_id = s.subscription_id
WHERE t.user_id <> s.user_id
UNION ALL
SELECT 'invalid feedback ratings', COUNT(*) FROM user_feedback WHERE rating_1_to_5 NOT BETWEEN 1 AND 5 OR nps_score NOT BETWEEN 0 AND 10
UNION ALL
SELECT 'invalid profile completion', COUNT(*) FROM users WHERE profile_completion_pct NOT BETWEEN 0 AND 100
UNION ALL
SELECT 'invalid subscription dates', COUNT(*) FROM subscriptions WHERE end_date < start_date
UNION ALL
SELECT 'missing churn labels', COUNT(*) FROM users u LEFT JOIN user_churn_labels c ON u.user_id = c.user_id WHERE c.user_id IS NULL
UNION ALL
SELECT 'negative duration', COUNT(*) FROM app_events WHERE duration_seconds < 0;

-- Reconcile engagement churn at the documented cut-off.
SELECT COUNT(*) AS engagement_label_mismatches
FROM user_churn_labels c
LEFT JOIN (
    SELECT user_id, MAX(event_timestamp) AS last_event
    FROM app_events
    WHERE event_timestamp < '2026-01-01'
    GROUP BY user_id
) e ON c.user_id = e.user_id
WHERE c.engagement_churn_30d <> CASE WHEN e.last_event IS NULL OR DATEDIFF(c.observation_end_date, e.last_event) >= 30 THEN 1 ELSE 0 END;

-- Reconcile the latest recorded subscription period.
SELECT COUNT(*) AS subscription_label_mismatches
FROM user_churn_labels c
LEFT JOIN (
    SELECT user_id, subscription_status,
           ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY start_date DESC, subscription_id DESC) AS rn
    FROM subscriptions WHERE start_date < '2026-01-01'
) s ON c.user_id = s.user_id AND s.rn = 1
WHERE c.paid_subscription_churn <> CASE WHEN s.subscription_status IN ('Cancelled', 'Expired') THEN 1 ELSE 0 END;

-- A one-row-per-user view for segmentation without duplicate counting.
CREATE OR REPLACE VIEW vw_customer_health AS
SELECT u.user_id, u.signup_date, u.age, u.gender, u.city,
       u.acquisition_channel, u.platform, u.profile_completion_pct,
       c.engagement_churn_30d, c.paid_subscription_churn,
       c.latest_subscription_status, c.days_since_last_activity
FROM users u JOIN user_churn_labels c ON u.user_id = c.user_id;

SELECT COUNT(*) AS users, SUM(engagement_churn_30d) AS engagement_churned,
       ROUND(100.0 * AVG(engagement_churn_30d), 2) AS engagement_churn_pct
FROM vw_customer_health;
