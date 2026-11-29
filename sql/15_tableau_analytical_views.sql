USE connectsphere;

-- Customer snapshot: one row per registered customer, as of 31 December 2025.
CREATE OR REPLACE VIEW vw_tableau_customers AS
SELECT u.user_id, u.signup_date, u.age, u.gender, u.city,
       u.acquisition_channel, u.platform, u.device_segment,
       u.email_verified, u.profile_completion_pct,
       c.engagement_churn, c.days_inactive, c.ever_paid, c.paid_churn,
       CASE WHEN c.ever_paid = 1 THEN c.paid_churn END AS paid_churn_eligible,
       c.latest_subscription_status, c.plan_name, c.auto_renew,
       COALESCE(e.event_count, 0) AS event_count,
       COALESCE(e.sessions, 0) AS sessions,
       COALESCE(e.active_days, 0) AS active_days,
       e.recorded_duration_seconds, COALESCE(e.known_durations, 0) AS known_durations,
       COALESCE(t.successful_payment_value, 0) AS successful_payment_value,
       CASE WHEN t.first_success IS NOT NULL THEN 1 ELSE 0 END AS converted,
       COALESCE(t.payment_attempts, 0) AS payment_attempts,
       COALESCE(t.failed_attempts, 0) AS failed_attempts,
       s.ticket_count, s.unresolved_count, s.avg_resolution_hours,
       f.rating_1_to_5 AS latest_rating, n.nps_score,
       CASE WHEN n.nps_score >= 9 THEN 1 WHEN n.nps_score <= 6 THEN -1
            WHEN n.nps_score BETWEEN 7 AND 8 THEN 0 END AS nps_contribution,
       z.sent_count, z.delivered_count, z.known_opens,
       CASE WHEN r.user_id IS NOT NULL THEN 1 ELSE 0 END AS recent_conversion_eligible,
       r.converted AS recent_conversion,
       DATE('2025-12-31') AS snapshot_date
FROM users u
JOIN vw_customer_churn c ON u.user_id = c.user_id
LEFT JOIN (
    SELECT user_id, COUNT(*) AS event_count, COUNT(DISTINCT session_id) AS sessions,
           COUNT(DISTINCT DATE(event_timestamp)) AS active_days,
           SUM(duration_seconds) AS recorded_duration_seconds,
           COUNT(duration_seconds) AS known_durations
    FROM app_events WHERE event_timestamp < '2026-01-01' GROUP BY user_id
) e ON u.user_id = e.user_id
LEFT JOIN (
    SELECT user_id, COUNT(*) AS payment_attempts,
           SUM(CASE WHEN payment_status = 'Failed' THEN 1 ELSE 0 END) AS failed_attempts,
           SUM(CASE WHEN payment_status = 'Success' THEN amount_inr ELSE 0 END) AS successful_payment_value,
           MIN(CASE WHEN payment_status = 'Success' THEN transaction_date END) AS first_success
    FROM transactions WHERE transaction_date < '2026-01-01' GROUP BY user_id
) t ON u.user_id = t.user_id
LEFT JOIN vw_customer_support_summary s ON u.user_id = s.user_id
LEFT JOIN vw_latest_satisfaction f ON u.user_id = f.user_id
LEFT JOIN vw_latest_nps n ON u.user_id = n.user_id
LEFT JOIN vw_customer_notification_summary z ON u.user_id = z.user_id
LEFT JOIN vw_recent_conversion r ON u.user_id = r.user_id;

-- Event-level source for date, feature and screen filters.
CREATE OR REPLACE VIEW vw_tableau_events AS
SELECT e.*, DATE(e.event_timestamp) AS activity_date,
       u.acquisition_channel, u.city, u.device_segment, u.gender
FROM app_events e JOIN users u ON e.user_id = u.user_id
WHERE e.event_timestamp < '2026-01-01';

-- Payment-level source for revenue and payment trends.
CREATE OR REPLACE VIEW vw_tableau_payments AS
SELECT t.*, DATE(t.transaction_date) AS payment_date, s.plan_name,
       u.platform, u.acquisition_channel,
       CASE WHEN t.payment_status = 'Success' THEN t.amount_inr ELSE 0 END AS successful_payment_value
FROM transactions t JOIN subscriptions s ON t.subscription_id = s.subscription_id
JOIN users u ON t.user_id = u.user_id
WHERE t.transaction_date < '2026-01-01';

CREATE OR REPLACE VIEW vw_tableau_funnel AS
SELECT j.user_id, j.signup_date, u.platform, u.acquisition_channel,
       1 AS registered, CASE WHEN j.first_open IS NOT NULL THEN 1 ELSE 0 END AS opened_app,
       CASE WHEN j.first_core IS NOT NULL THEN 1 ELSE 0 END AS core_engaged,
       CASE WHEN j.first_paywall IS NOT NULL THEN 1 ELSE 0 END AS viewed_paywall,
       CASE WHEN j.first_payment IS NOT NULL THEN 1 ELSE 0 END AS completed_payment_path
FROM vw_customer_journey j JOIN users u ON j.user_id = u.user_id;

CREATE OR REPLACE VIEW vw_tableau_cohorts AS
SELECT CAST(cohort_month AS DATE) AS cohort_month, CAST(activity_month AS DATE) AS activity_month,
       month_number, cohort_size, active_users, retention_pct
FROM vw_monthly_cohort_retention;

CREATE OR REPLACE VIEW vw_tableau_support AS
SELECT t.*, u.platform, u.acquisition_channel, c.engagement_churn
FROM support_tickets t JOIN users u ON t.user_id = u.user_id
JOIN vw_customer_churn c ON t.user_id = c.user_id
WHERE t.ticket_created_at < '2026-01-01';

CREATE OR REPLACE VIEW vw_tableau_notifications AS
SELECT n.*, u.platform, u.acquisition_channel,
       CASE WHEN n.delivered = 1 THEN n.opened_by_cutoff END AS delivered_open_outcome
FROM vw_notification_outcomes n JOIN users u ON n.user_id = u.user_id;

CREATE OR REPLACE VIEW vw_tableau_feedback AS
SELECT f.*, u.acquisition_channel, c.engagement_churn,
       CASE WHEN f.rating_1_to_5 BETWEEN 4 AND 5 THEN 1
            WHEN f.rating_1_to_5 BETWEEN 1 AND 3 THEN 0 END AS satisfied
FROM user_feedback f JOIN users u ON f.user_id = u.user_id
JOIN vw_customer_churn c ON f.user_id = c.user_id
WHERE f.feedback_date < '2026-01-01';

-- Validate customer grain and reconcile payment totals.
SELECT COUNT(*) AS customer_rows, COUNT(DISTINCT user_id) AS unique_users,
       SUM(engagement_churn) AS engagement_churned,
       ROUND(100 * AVG(engagement_churn), 2) AS engagement_churn_pct,
       ROUND(100 * AVG(paid_churn_eligible), 2) AS paid_churn_pct,
       SUM(successful_payment_value) AS customer_payment_total
FROM vw_tableau_customers;

SELECT SUM(successful_payment_value) AS transaction_payment_total FROM vw_tableau_payments;

-- Tableau sources retain separate grains; customer snapshot measures are not historical daily measures.
