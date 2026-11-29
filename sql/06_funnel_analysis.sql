USE connectsphere;

-- Ordered observed journey; alternative purchase paths are not excluded from the business overall.
CREATE OR REPLACE VIEW vw_journey_open AS
SELECT u.user_id, u.signup_date, MIN(e.event_timestamp) AS first_open
FROM users u
LEFT JOIN app_events e ON e.user_id = u.user_id
    AND e.event_name = 'app_open'
    AND e.event_timestamp >= u.signup_date
    AND e.event_timestamp < '2026-01-01'
WHERE u.signup_date < '2026-01-01'
GROUP BY u.user_id, u.signup_date;

CREATE OR REPLACE VIEW vw_journey_core AS
SELECT j.user_id, j.signup_date, j.first_open,
       MIN(e.event_timestamp) AS first_core
FROM vw_journey_open j
LEFT JOIN app_events e ON e.user_id = j.user_id
    AND e.event_timestamp >= j.first_open
    AND e.event_timestamp < '2026-01-01'
    AND e.event_name IN ('message_sent', 'like_sent', 'match_created',
                         'group_joined', 'voice_call_started', 'video_call_started')
GROUP BY j.user_id, j.signup_date, j.first_open;

CREATE OR REPLACE VIEW vw_journey_paywall AS
SELECT j.user_id, j.signup_date, j.first_open, j.first_core,
       MIN(e.event_timestamp) AS first_paywall
FROM vw_journey_core j
LEFT JOIN app_events e ON e.user_id = j.user_id
    AND e.event_name = 'subscription_paywall_view'
    AND e.event_timestamp >= j.first_core
    AND e.event_timestamp < '2026-01-01'
GROUP BY j.user_id, j.signup_date, j.first_open, j.first_core;

CREATE OR REPLACE VIEW vw_customer_journey AS
SELECT j.user_id, j.signup_date, j.first_open, j.first_core, j.first_paywall,
       MIN(t.transaction_date) AS first_payment
FROM vw_journey_paywall j
LEFT JOIN transactions t ON t.user_id = j.user_id
    AND t.payment_status = 'Success'
    AND t.transaction_date >= j.first_paywall
    AND t.transaction_date < '2026-01-01'
GROUP BY j.user_id, j.signup_date, j.first_open, j.first_core, j.first_paywall;

-- Funnel stage counts and conversion rates for Tableau.
CREATE OR REPLACE VIEW vw_ordered_funnel AS
SELECT stage_order, stage, users_reached,
       previous_users - users_reached AS dropoff_users,
       ROUND(100.0 * users_reached / NULLIF(previous_users, 0), 2) AS conversion_pct,
       ROUND(100.0 * (previous_users - users_reached) / NULLIF(previous_users, 0), 2) AS dropoff_pct
FROM (
    SELECT stage_order, stage, users_reached,
           LAG(users_reached) OVER (ORDER BY stage_order) AS previous_users
    FROM (
        SELECT 1 AS stage_order, 'Registration' AS stage, COUNT(*) AS users_reached FROM vw_customer_journey
        UNION ALL SELECT 2, 'App open', COUNT(first_open) FROM vw_customer_journey
        UNION ALL SELECT 3, 'Core engagement', COUNT(first_core) FROM vw_customer_journey
        UNION ALL SELECT 4, 'Paywall view', COUNT(first_paywall) FROM vw_customer_journey
        UNION ALL SELECT 5, 'Successful payment', COUNT(first_payment) FROM vw_customer_journey
    ) stages
) counts;

SELECT * FROM vw_ordered_funnel ORDER BY stage_order;

-- Deepest observed stage by acquisition channel.
SELECT u.acquisition_channel, COUNT(*) AS registered_users,
       SUM(CASE WHEN j.first_open IS NULL THEN 1 ELSE 0 END) AS no_open,
       SUM(CASE WHEN j.first_open IS NOT NULL AND j.first_core IS NULL THEN 1 ELSE 0 END) AS open_only,
       SUM(CASE WHEN j.first_core IS NOT NULL AND j.first_paywall IS NULL THEN 1 ELSE 0 END) AS core_without_paywall,
       SUM(CASE WHEN j.first_paywall IS NOT NULL AND j.first_payment IS NULL THEN 1 ELSE 0 END) AS paywall_without_payment,
       COUNT(j.first_payment) AS completed_path,
       ROUND(100.0 * COUNT(j.first_payment) / NULLIF(COUNT(*), 0), 2) AS path_conversion_pct
FROM vw_customer_journey j
JOIN users u ON u.user_id = j.user_id
GROUP BY u.acquisition_channel
ORDER BY registered_users DESC;

-- Time between stages among users reaching the respective stage.
SELECT ROUND(AVG(TIMESTAMPDIFF(SECOND, signup_date, first_open)) / 3600, 2) AS avg_signup_to_open_hours,
       ROUND(AVG(TIMESTAMPDIFF(SECOND, first_open, first_core)) / 3600, 2) AS avg_open_to_core_hours,
       ROUND(AVG(TIMESTAMPDIFF(SECOND, first_core, first_paywall)) / 3600, 2) AS avg_core_to_paywall_hours,
       ROUND(AVG(TIMESTAMPDIFF(SECOND, first_paywall, first_payment)) / 3600, 2) AS avg_paywall_to_payment_hours
FROM vw_customer_journey;

-- Activation within seven days; only users with complete follow-up.
SELECT u.platform, COUNT(*) AS eligible_users,
       SUM(CASE WHEN j.first_core < DATE_ADD(j.signup_date, INTERVAL 7 DAY) THEN 1 ELSE 0 END) AS activated_users,
       ROUND(100.0 * SUM(CASE WHEN j.first_core < DATE_ADD(j.signup_date, INTERVAL 7 DAY) THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2) AS activation_pct
FROM vw_customer_journey j JOIN users u ON u.user_id = j.user_id
WHERE DATE_ADD(j.signup_date, INTERVAL 7 DAY) <= '2026-01-01'
GROUP BY u.platform;

-- First-payment conversion regardless of observed funnel path.
SELECT COUNT(*) AS registered_users, COUNT(p.user_id) AS paying_users,
       ROUND(100.0 * COUNT(p.user_id) / NULLIF(COUNT(*), 0), 2) AS first_payment_conversion_pct
FROM vw_customer_journey j
LEFT JOIN (
    SELECT DISTINCT user_id FROM transactions
    WHERE payment_status = 'Success' AND transaction_date < '2026-01-01'
) p ON j.user_id = p.user_id;
