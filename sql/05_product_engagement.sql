USE connectsphere;

-- Activity summaries retain users without recorded events.
CREATE OR REPLACE VIEW vw_user_engagement AS
SELECT u.user_id, u.engagement_churn_30d,
       COALESCE(a.event_count, 0) AS event_count,
       COALESCE(a.active_days, 0) AS active_days,
       COALESCE(a.session_count, 0) AS session_count,
       a.recorded_duration_seconds, a.last_activity,
       COALESCE(a.active_days_final_30d, 0) AS active_days_final_30d
FROM vw_customer_segments u
LEFT JOIN (
    SELECT user_id, COUNT(*) AS event_count,
           COUNT(DISTINCT DATE(event_timestamp)) AS active_days,
           COUNT(DISTINCT session_id) AS session_count,
           SUM(duration_seconds) AS recorded_duration_seconds,
           MAX(event_timestamp) AS last_activity,
           COUNT(DISTINCT CASE WHEN event_timestamp >= '2025-12-02' THEN DATE(event_timestamp) END) AS active_days_final_30d
    FROM app_events
    WHERE event_timestamp < '2026-01-01'
    GROUP BY user_id
) a ON u.user_id = a.user_id;

-- Daily active users (dates with recorded activity)
SELECT DATE(event_timestamp) AS activity_date,
       COUNT(DISTINCT user_id) AS dau
FROM app_events
WHERE event_timestamp < '2026-01-01'
GROUP BY DATE(event_timestamp)
ORDER BY activity_date;

-- Calendar-month active users and month-over-month change
SELECT activity_month, mau,
       LAG(mau) OVER (ORDER BY activity_month) AS previous_mau,
       ROUND(100.0 * (mau - LAG(mau) OVER (ORDER BY activity_month)) /
             NULLIF(LAG(mau) OVER (ORDER BY activity_month), 0), 2) AS mom_change_pct
FROM (
    SELECT DATE_FORMAT(event_timestamp, '%Y-%m') AS activity_month,
           COUNT(DISTINCT user_id) AS mau
    FROM app_events
    WHERE event_timestamp < '2026-01-01'
    GROUP BY DATE_FORMAT(event_timestamp, '%Y-%m')
) monthly
ORDER BY activity_month;

-- Trailing activity and stickiness at the observation cut-off
SELECT COUNT(DISTINCT CASE WHEN event_timestamp >= '2025-12-31' THEN user_id END) AS dau,
       COUNT(DISTINCT CASE WHEN event_timestamp >= '2025-12-25' THEN user_id END) AS wau,
       COUNT(DISTINCT user_id) AS mau,
       ROUND(100.0 * COUNT(DISTINCT CASE WHEN event_timestamp >= '2025-12-31' THEN user_id END) /
             NULLIF(COUNT(DISTINCT user_id), 0), 2) AS stickiness_pct
FROM app_events
WHERE event_timestamp >= '2025-12-02' AND event_timestamp < '2026-01-01';

-- Feature reach and recorded duration coverage
SELECT event_name, COUNT(*) AS events, COUNT(DISTINCT user_id) AS feature_users,
       ROUND(100.0 * COUNT(DISTINCT user_id) / NULLIF((SELECT COUNT(*) FROM vw_customer_segments), 0), 2) AS reach_pct,
       ROUND(SUM(duration_seconds) / 3600, 2) AS recorded_hours,
       ROUND(AVG(duration_seconds), 2) AS avg_known_event_seconds,
       ROUND(100.0 * COUNT(duration_seconds) / COUNT(*), 2) AS duration_coverage_pct
FROM app_events
WHERE event_timestamp < '2026-01-01'
GROUP BY event_name
ORDER BY feature_users DESC;

-- Screen duration is a recorded event total, not exclusive screen time.
SELECT screen_name, COUNT(DISTINCT user_id) AS users, COUNT(*) AS events,
       ROUND(SUM(duration_seconds) / 3600, 2) AS recorded_hours,
       ROUND(100.0 * COUNT(duration_seconds) / COUNT(*), 2) AS duration_coverage_pct
FROM app_events
WHERE event_timestamp < '2026-01-01'
GROUP BY screen_name
ORDER BY recorded_hours DESC;

-- Feature adoption by churn outcome; descriptive association, not causation.
SELECT e.event_name, u.engagement_churn_30d,
       COUNT(DISTINCT e.user_id) AS feature_users,
       ROUND(100.0 * COUNT(DISTINCT e.user_id) / NULLIF(g.segment_users, 0), 2) AS adoption_pct
FROM app_events e
JOIN vw_customer_segments u ON e.user_id = u.user_id
JOIN (
    SELECT engagement_churn_30d, COUNT(*) AS segment_users
    FROM vw_customer_segments GROUP BY engagement_churn_30d
) g ON u.engagement_churn_30d = g.engagement_churn_30d
WHERE e.event_timestamp < '2026-01-01'
GROUP BY e.event_name, u.engagement_churn_30d, g.segment_users
ORDER BY e.event_name, u.engagement_churn_30d;

-- Lifetime engagement by churn outcome; tenure and observation length may differ.
SELECT engagement_churn_30d, COUNT(*) AS users,
       ROUND(AVG(event_count), 2) AS avg_events_per_user,
       ROUND(AVG(active_days), 2) AS avg_active_days,
       ROUND(AVG(session_count), 2) AS avg_sessions,
       ROUND(AVG(recorded_duration_seconds) / 60, 2) AS avg_recorded_minutes_known,
       COUNT(recorded_duration_seconds) AS users_with_known_duration
FROM vw_user_engagement
GROUP BY engagement_churn_30d;

-- Session span is elapsed time between first and last recorded events, not active time.
SELECT COUNT(*) AS sessions,
       SUM(CASE WHEN event_count = 1 THEN 1 ELSE 0 END) AS single_event_sessions,
       ROUND(AVG(span_seconds) / 60, 2) AS avg_session_span_minutes
FROM (
    SELECT user_id, session_id, COUNT(*) AS event_count,
           TIMESTAMPDIFF(SECOND, MIN(event_timestamp), MAX(event_timestamp)) AS span_seconds
    FROM app_events WHERE event_timestamp < '2026-01-01'
    GROUP BY user_id, session_id
) sessions;

-- Final 30-day first-payment conversion among active users with no earlier success.
SELECT COUNT(*) AS eligible_users,
       SUM(CASE WHEN p.first_payment >= '2025-12-02' THEN 1 ELSE 0 END) AS converted_users,
       SUM(CASE WHEN p.first_payment IS NULL THEN 1 ELSE 0 END) AS nonconverting_users,
       ROUND(100.0 * SUM(CASE WHEN p.first_payment >= '2025-12-02' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2) AS conversion_pct
FROM vw_user_engagement a
LEFT JOIN (
    SELECT user_id, MIN(transaction_date) AS first_payment
    FROM transactions WHERE payment_status = 'Success' AND transaction_date < '2026-01-01'
    GROUP BY user_id
) p ON a.user_id = p.user_id
WHERE a.active_days_final_30d > 0
  AND (p.first_payment IS NULL OR p.first_payment >= '2025-12-02');
