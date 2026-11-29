USE connectsphere;

CREATE OR REPLACE VIEW vw_notification_outcomes AS
SELECT notification_id, user_id, notification_type, channel, sent_at, delivered,
       CASE WHEN opened_at >= '2026-01-01' THEN 0
            WHEN opened_at < '2026-01-01' THEN 1
            WHEN opened = 0 THEN 0 ELSE NULL END AS opened_by_cutoff
FROM notifications WHERE sent_at < '2026-01-01';

SELECT notification_type, channel, COUNT(*) AS sent,
       SUM(delivered) AS delivered_count,
       ROUND(100 * AVG(delivered), 2) AS delivery_pct,
       SUM(CASE WHEN delivered = 1 AND opened_by_cutoff IS NULL THEN 1 ELSE 0 END) AS unknown_open_outcomes,
       ROUND(100 * AVG(CASE WHEN delivered = 1 THEN opened_by_cutoff END), 2) AS known_open_pct
FROM vw_notification_outcomes GROUP BY notification_type, channel ORDER BY sent DESC;

CREATE OR REPLACE VIEW vw_customer_notification_summary AS
SELECT u.user_id, COUNT(n.notification_id) AS sent_count,
       SUM(CASE WHEN n.delivered = 1 THEN 1 ELSE 0 END) AS delivered_count,
       SUM(CASE WHEN n.delivered = 1 AND n.opened_by_cutoff = 1 THEN 1 ELSE 0 END) AS known_opens
FROM users u LEFT JOIN vw_notification_outcomes n ON u.user_id = n.user_id
WHERE u.signup_date < '2026-01-01' GROUP BY u.user_id;

SELECT CASE WHEN n.delivered_count = 0 THEN '0' WHEN n.delivered_count <= 3 THEN '1-3'
            WHEN n.delivered_count <= 6 THEN '4-6' ELSE '7+' END AS delivery_frequency,
       COUNT(*) AS customers, ROUND(100 * AVG(c.engagement_churn_30d), 2) AS engagement_churn_pct
FROM vw_customer_notification_summary n JOIN user_churn_labels c ON n.user_id = c.user_id
GROUP BY delivery_frequency;

-- Seven-day inactivity before delivery and seven-day activity after delivery; association only.
SELECT n.notification_type, COUNT(*) AS eligible_deliveries,
       ROUND(100 * AVG(CASE WHEN EXISTS (
           SELECT 1 FROM app_events e WHERE e.user_id = n.user_id
           AND e.event_timestamp > n.sent_at AND e.event_timestamp <= DATE_ADD(n.sent_at, INTERVAL 7 DAY)
       ) THEN 1 ELSE 0 END), 2) AS subsequent_activity_pct
FROM vw_notification_outcomes n
JOIN users u ON u.user_id = n.user_id
WHERE n.delivered = 1 AND n.sent_at < '2025-12-25'
AND u.signup_date <= DATE_SUB(n.sent_at, INTERVAL 7 DAY)
AND NOT EXISTS (SELECT 1 FROM app_events e WHERE e.user_id = n.user_id
                AND e.event_timestamp >= DATE_SUB(n.sent_at, INTERVAL 7 DAY) AND e.event_timestamp <= n.sent_at)
GROUP BY n.notification_type ORDER BY eligible_deliveries DESC;
