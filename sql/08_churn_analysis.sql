USE connectsphere;

-- Reconstruct engagement churn at the observation cut-off.
CREATE OR REPLACE VIEW vw_customer_churn AS
SELECT u.user_id, u.signup_date, u.age, u.gender, u.platform,
       u.acquisition_channel, u.device_segment,
       a.last_activity, DATEDIFF('2025-12-31', a.last_activity) AS days_inactive,
       CASE WHEN a.last_activity IS NULL OR DATEDIFF('2025-12-31', a.last_activity) >= 30 THEN 1 ELSE 0 END AS engagement_churn,
       COALESCE(s.subscription_status, 'Never Paid') AS latest_subscription_status,
       s.plan_name, s.auto_renew,
       CASE WHEN s.user_id IS NOT NULL THEN 1 ELSE 0 END AS ever_paid,
       CASE WHEN s.subscription_status IN ('Cancelled', 'Expired') THEN 1 ELSE 0 END AS paid_churn
FROM users u
LEFT JOIN (
    SELECT user_id, MAX(event_timestamp) AS last_activity
    FROM app_events WHERE event_timestamp < '2026-01-01' GROUP BY user_id
) a ON u.user_id = a.user_id
LEFT JOIN (
    SELECT user_id, subscription_status, plan_name, auto_renew,
           ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY start_date DESC, subscription_id DESC) AS rn
    FROM subscriptions WHERE start_date < '2026-01-01'
) s ON u.user_id = s.user_id AND s.rn = 1
WHERE u.signup_date < '2026-01-01';

SELECT COUNT(*) AS registered_users, SUM(engagement_churn) AS inactive_users,
       ROUND(100 * AVG(engagement_churn), 2) AS engagement_churn_pct,
       ROUND(100 * (1 - AVG(engagement_churn)), 2) AS engagement_retention_proxy_pct,
       SUM(ever_paid) AS ever_paid_users, SUM(paid_churn) AS churned_paid_users,
       ROUND(100 * SUM(paid_churn) / NULLIF(SUM(ever_paid), 0), 2) AS paid_churn_pct
FROM vw_customer_churn;

SELECT SUM(CASE WHEN c.engagement_churn <> l.engagement_churn_30d THEN 1 ELSE 0 END) AS engagement_label_mismatches,
       SUM(CASE WHEN c.paid_churn <> l.paid_subscription_churn THEN 1 ELSE 0 END) AS paid_label_mismatches
FROM vw_customer_churn c JOIN user_churn_labels l ON c.user_id = l.user_id;

SELECT acquisition_channel, COUNT(*) AS users, SUM(engagement_churn) AS churned_users,
       ROUND(100 * AVG(engagement_churn), 2) AS churn_pct
FROM vw_customer_churn GROUP BY acquisition_channel ORDER BY churn_pct DESC;

SELECT platform, device_segment, COUNT(*) AS users,
       ROUND(100 * AVG(engagement_churn), 2) AS churn_pct
FROM vw_customer_churn GROUP BY platform, device_segment ORDER BY churn_pct DESC;

SELECT CASE WHEN age < 25 THEN 'Under 25' WHEN age < 35 THEN '25-34'
            WHEN age < 45 THEN '35-44' ELSE '45+' END AS age_group,
       COUNT(*) AS users, ROUND(100 * AVG(engagement_churn), 2) AS churn_pct
FROM vw_customer_churn GROUP BY age_group ORDER BY churn_pct DESC;

SELECT plan_name, auto_renew, COUNT(*) AS paid_users, SUM(paid_churn) AS churned_users,
       ROUND(100 * AVG(paid_churn), 2) AS paid_churn_pct
FROM vw_customer_churn WHERE ever_paid = 1 GROUP BY plan_name, auto_renew;

SELECT engagement_churn, latest_subscription_status, COUNT(*) AS users
FROM vw_customer_churn GROUP BY engagement_churn, latest_subscription_status;

SELECT CASE WHEN days_inactive IS NULL THEN 'No activity recorded'
            WHEN days_inactive < 7 THEN '0-6 days'
            WHEN days_inactive < 14 THEN '7-13 days'
            WHEN days_inactive < 30 THEN '14-29 days' ELSE '30+ days' END AS inactivity_band,
       COUNT(*) AS users
FROM vw_customer_churn GROUP BY inactivity_band;
