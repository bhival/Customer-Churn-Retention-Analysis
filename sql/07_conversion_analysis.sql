USE connectsphere;

-- December 2–31: active users without a successful payment before the window.
CREATE OR REPLACE VIEW vw_recent_conversion AS
SELECT u.user_id, u.platform, u.acquisition_channel,
       CASE WHEN a.paywall_views > 0 THEN 1 ELSE 0 END AS viewed_paywall,
       COALESCE(p.failed_attempts, 0) AS failed_attempts,
       CASE WHEN p.first_success >= '2025-12-02' THEN 1 ELSE 0 END AS converted
FROM users u
JOIN (
    SELECT user_id, SUM(CASE WHEN event_name = 'subscription_paywall_view' THEN 1 ELSE 0 END) AS paywall_views
    FROM app_events
    WHERE event_timestamp >= '2025-12-02' AND event_timestamp < '2026-01-01'
    GROUP BY user_id
) a ON u.user_id = a.user_id
LEFT JOIN (
    SELECT user_id, MIN(CASE WHEN payment_status = 'Success' THEN transaction_date END) AS first_success,
           SUM(CASE WHEN payment_status = 'Failed' AND transaction_date >= '2025-12-02' THEN 1 ELSE 0 END) AS failed_attempts
    FROM transactions WHERE transaction_date < '2026-01-01'
    GROUP BY user_id
) p ON u.user_id = p.user_id
WHERE p.first_success IS NULL OR p.first_success >= '2025-12-02';

SELECT COUNT(*) AS eligible_users, SUM(converted) AS converted_users,
       SUM(1 - converted) AS nonconverting_users,
       ROUND(100.0 * AVG(converted), 2) AS conversion_pct
FROM vw_recent_conversion;

-- Paywall exposure and conversion are same-window associations, not causal effects.
SELECT viewed_paywall, COUNT(*) AS eligible_users, SUM(converted) AS converted_users,
       ROUND(100.0 * AVG(converted), 2) AS conversion_pct
FROM vw_recent_conversion GROUP BY viewed_paywall;

SELECT platform, acquisition_channel, COUNT(*) AS eligible_users,
       SUM(converted) AS converted_users, ROUND(100.0 * AVG(converted), 2) AS conversion_pct
FROM vw_recent_conversion GROUP BY platform, acquisition_channel
ORDER BY eligible_users DESC;

-- Nonconverting user segments for investigation; categories are not proven reasons.
SELECT CASE WHEN failed_attempts > 0 THEN 'Recorded payment failure'
            WHEN viewed_paywall = 1 THEN 'Paywall viewed, no recorded failure'
            ELSE 'No recorded paywall or payment failure' END AS observed_pattern,
       COUNT(*) AS users
FROM vw_recent_conversion WHERE converted = 0
GROUP BY observed_pattern ORDER BY users DESC;
