USE connectsphere;

-- One row per registered user; payment and activity facts are aggregated separately.
CREATE OR REPLACE VIEW vw_customer_segments AS
SELECT u.user_id, u.signup_date, u.age,
       CASE WHEN u.age < 25 THEN '18-24'
            WHEN u.age < 35 THEN '25-34'
            WHEN u.age < 45 THEN '35-44'
            WHEN u.age < 55 THEN '45-54'
            ELSE '55+' END AS age_group,
       u.gender, u.city, u.acquisition_channel, u.platform, u.device_segment,
       u.email_verified, u.profile_completion_pct,
       CASE WHEN u.profile_completion_pct = 100 THEN 'Complete'
            WHEN u.profile_completion_pct >= 75 THEN '75-99%'
            WHEN u.profile_completion_pct >= 50 THEN '50-74%'
            ELSE 'Below 50%' END AS profile_segment,
       c.engagement_churn_30d, c.paid_subscription_churn,
       c.latest_subscription_status, c.days_since_last_activity,
       CASE WHEN c.latest_subscription_status = 'Never Paid' THEN 0 ELSE 1 END AS ever_subscribed
FROM users u
JOIN user_churn_labels c ON u.user_id = c.user_id
WHERE u.signup_date < '2026-01-01' AND c.observation_end_date = '2025-12-31';

-- Customer health and distinct churn populations
SELECT COUNT(*) AS registered_users,
       SUM(engagement_churn_30d) AS engagement_churned_users,
       ROUND(100.0 * AVG(engagement_churn_30d), 2) AS engagement_churn_pct,
       ROUND(100.0 * (1 - AVG(engagement_churn_30d)), 2) AS engagement_retention_proxy_pct,
       SUM(ever_subscribed) AS ever_subscribed_users,
       SUM(paid_subscription_churn) AS subscription_churned_users,
       ROUND(100.0 * SUM(paid_subscription_churn) / NULLIF(SUM(ever_subscribed), 0), 2) AS subscription_churn_pct
FROM vw_customer_segments;

-- Customer health by age group
SELECT age_group, COUNT(*) AS users,
       SUM(engagement_churn_30d) AS engagement_churned_users,
       ROUND(100.0 * AVG(engagement_churn_30d), 2) AS engagement_churn_pct,
       SUM(ever_subscribed) AS ever_subscribed_users,
       ROUND(100.0 * SUM(paid_subscription_churn) / NULLIF(SUM(ever_subscribed), 0), 2) AS subscription_churn_pct
FROM vw_customer_segments
GROUP BY age_group
ORDER BY engagement_churn_pct DESC;

-- Customer health by gender
SELECT gender, COUNT(*) AS users,
       SUM(engagement_churn_30d) AS engagement_churned_users,
       ROUND(100.0 * AVG(engagement_churn_30d), 2) AS engagement_churn_pct,
       SUM(ever_subscribed) AS ever_subscribed_users,
       ROUND(100.0 * SUM(paid_subscription_churn) / NULLIF(SUM(ever_subscribed), 0), 2) AS subscription_churn_pct
FROM vw_customer_segments
GROUP BY gender
ORDER BY engagement_churn_pct DESC;

-- Customer health by city
SELECT city, COUNT(*) AS users,
       SUM(engagement_churn_30d) AS engagement_churned_users,
       ROUND(100.0 * AVG(engagement_churn_30d), 2) AS engagement_churn_pct,
       SUM(ever_subscribed) AS ever_subscribed_users,
       ROUND(100.0 * SUM(paid_subscription_churn) / NULLIF(SUM(ever_subscribed), 0), 2) AS subscription_churn_pct
FROM vw_customer_segments
GROUP BY city
ORDER BY engagement_churn_pct DESC;

-- Customer health by acquisition channel
SELECT acquisition_channel, COUNT(*) AS users,
       SUM(engagement_churn_30d) AS engagement_churned_users,
       ROUND(100.0 * AVG(engagement_churn_30d), 2) AS engagement_churn_pct,
       SUM(ever_subscribed) AS ever_subscribed_users,
       ROUND(100.0 * SUM(paid_subscription_churn) / NULLIF(SUM(ever_subscribed), 0), 2) AS subscription_churn_pct
FROM vw_customer_segments
GROUP BY acquisition_channel
ORDER BY engagement_churn_pct DESC;

-- Customer health by platform
SELECT platform, COUNT(*) AS users,
       SUM(engagement_churn_30d) AS engagement_churned_users,
       ROUND(100.0 * AVG(engagement_churn_30d), 2) AS engagement_churn_pct,
       SUM(ever_subscribed) AS ever_subscribed_users,
       ROUND(100.0 * SUM(paid_subscription_churn) / NULLIF(SUM(ever_subscribed), 0), 2) AS subscription_churn_pct
FROM vw_customer_segments
GROUP BY platform
ORDER BY engagement_churn_pct DESC;

-- Customer health by device segment
SELECT device_segment, COUNT(*) AS users,
       SUM(engagement_churn_30d) AS engagement_churned_users,
       ROUND(100.0 * AVG(engagement_churn_30d), 2) AS engagement_churn_pct,
       SUM(ever_subscribed) AS ever_subscribed_users,
       ROUND(100.0 * SUM(paid_subscription_churn) / NULLIF(SUM(ever_subscribed), 0), 2) AS subscription_churn_pct
FROM vw_customer_segments
GROUP BY device_segment
ORDER BY engagement_churn_pct DESC;

-- Customer health by profile segment
SELECT profile_segment, COUNT(*) AS users,
       SUM(engagement_churn_30d) AS engagement_churned_users,
       ROUND(100.0 * AVG(engagement_churn_30d), 2) AS engagement_churn_pct,
       SUM(ever_subscribed) AS ever_subscribed_users,
       ROUND(100.0 * SUM(paid_subscription_churn) / NULLIF(SUM(ever_subscribed), 0), 2) AS subscription_churn_pct
FROM vw_customer_segments
GROUP BY profile_segment
ORDER BY engagement_churn_pct DESC;

-- Customer health by email verified
SELECT email_verified, COUNT(*) AS users,
       SUM(engagement_churn_30d) AS engagement_churned_users,
       ROUND(100.0 * AVG(engagement_churn_30d), 2) AS engagement_churn_pct,
       SUM(ever_subscribed) AS ever_subscribed_users,
       ROUND(100.0 * SUM(paid_subscription_churn) / NULLIF(SUM(ever_subscribed), 0), 2) AS subscription_churn_pct
FROM vw_customer_segments
GROUP BY email_verified
ORDER BY engagement_churn_pct DESC;

-- Customer health by latest subscription status
SELECT latest_subscription_status, COUNT(*) AS users,
       SUM(engagement_churn_30d) AS engagement_churned_users,
       ROUND(100.0 * AVG(engagement_churn_30d), 2) AS engagement_churn_pct,
       SUM(ever_subscribed) AS ever_subscribed_users,
       ROUND(100.0 * SUM(paid_subscription_churn) / NULLIF(SUM(ever_subscribed), 0), 2) AS subscription_churn_pct
FROM vw_customer_segments
GROUP BY latest_subscription_status
ORDER BY engagement_churn_pct DESC;

-- Acquisition cohorts and first successful payment conversion
SELECT DATE_FORMAT(u.signup_date, '%Y-%m') AS signup_month,
       u.acquisition_channel, COUNT(*) AS registered_users,
       COUNT(p.user_id) AS successful_payers,
       ROUND(100.0 * COUNT(p.user_id) / COUNT(*), 2) AS paid_conversion_pct
FROM vw_customer_segments u
LEFT JOIN (
    SELECT user_id, MIN(transaction_date) AS first_payment
    FROM transactions
    WHERE payment_status = 'Success' AND transaction_date < '2026-01-01'
    GROUP BY user_id
) p ON u.user_id = p.user_id
GROUP BY DATE_FORMAT(u.signup_date, '%Y-%m'), u.acquisition_channel
ORDER BY signup_month, paid_conversion_pct DESC;
