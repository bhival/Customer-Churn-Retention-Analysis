USE connectsphere;

SELECT ticket_category, COUNT(*) AS tickets, COUNT(DISTINCT user_id) AS customers,
       ROUND(100 * AVG(CASE WHEN ticket_status = 'Resolved' THEN 1 ELSE 0 END), 2) AS resolution_pct,
       ROUND(AVG(CASE WHEN ticket_status = 'Resolved' THEN resolution_time_hours END), 2) AS avg_resolution_hours,
       ROUND(AVG(support_rating), 2) AS avg_support_rating
FROM support_tickets
WHERE ticket_created_at < '2026-01-01'
GROUP BY ticket_category ORDER BY tickets DESC;

SELECT priority, ticket_status, COUNT(*) AS tickets
FROM support_tickets WHERE ticket_created_at < '2026-01-01'
GROUP BY priority, ticket_status ORDER BY priority, tickets DESC;

CREATE OR REPLACE VIEW vw_customer_support_summary AS
SELECT u.user_id, COUNT(t.ticket_id) AS ticket_count,
       SUM(CASE WHEN t.ticket_status IN ('Pending', 'Escalated') THEN 1 ELSE 0 END) AS unresolved_count,
       AVG(CASE WHEN t.ticket_status = 'Resolved' THEN t.resolution_time_hours END) AS avg_resolution_hours
FROM users u LEFT JOIN support_tickets t ON u.user_id = t.user_id
AND t.ticket_created_at < '2026-01-01'
WHERE u.signup_date < '2026-01-01'
GROUP BY u.user_id;

SELECT CASE WHEN s.ticket_count = 0 THEN 'No tickets'
            WHEN s.ticket_count = 1 THEN 'One ticket' ELSE 'Multiple tickets' END AS support_segment,
       COUNT(*) AS customers,
       ROUND(100 * AVG(c.engagement_churn_30d), 2) AS engagement_churn_pct,
       ROUND(100 * AVG(CASE WHEN c.latest_subscription_status <> 'Never Paid' THEN c.paid_subscription_churn END), 2) AS paid_churn_pct
FROM vw_customer_support_summary s JOIN user_churn_labels c ON s.user_id = c.user_id
GROUP BY support_segment;

SELECT CASE WHEN s.unresolved_count > 0 THEN 'Unresolved tickets' ELSE 'No unresolved tickets' END AS support_segment,
       COUNT(*) AS customers, ROUND(100 * AVG(c.engagement_churn_30d), 2) AS engagement_churn_pct
FROM vw_customer_support_summary s JOIN user_churn_labels c ON s.user_id = c.user_id
WHERE s.ticket_count > 0 GROUP BY support_segment;
