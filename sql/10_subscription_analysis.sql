USE connectsphere;

-- Latest subscription per customer at the observation cut-off.
CREATE OR REPLACE VIEW vw_latest_subscription AS
SELECT subscription_id, user_id, plan_name, start_date, end_date,
       subscription_status, auto_renew, price_inr, cancellation_date, billing_cycle
FROM (
    SELECT s.*, ROW_NUMBER() OVER (
        PARTITION BY user_id ORDER BY start_date DESC, subscription_id DESC
    ) AS rn
    FROM subscriptions s
    WHERE start_date < '2026-01-01'
) ranked
WHERE rn = 1;

SELECT plan_name, COUNT(*) AS paid_customers,
       SUM(CASE WHEN subscription_status = 'Active' THEN 1 ELSE 0 END) AS active_customers,
       SUM(CASE WHEN subscription_status IN ('Cancelled', 'Expired') THEN 1 ELSE 0 END) AS churned_customers,
       ROUND(100.0 * AVG(CASE WHEN subscription_status IN ('Cancelled', 'Expired') THEN 1 ELSE 0 END), 2) AS paid_churn_pct
FROM vw_latest_subscription
GROUP BY plan_name ORDER BY paid_customers DESC;

SELECT auto_renew, COUNT(*) AS paid_customers,
       ROUND(100.0 * AVG(CASE WHEN subscription_status IN ('Cancelled', 'Expired') THEN 1 ELSE 0 END), 2) AS paid_churn_pct
FROM vw_latest_subscription GROUP BY auto_renew;

-- Renewal proxy: next recorded period begins within seven days of scheduled expiry.
-- Cancelled periods are excluded; recent expiries without a full follow-up window are excluded.
CREATE OR REPLACE VIEW vw_subscription_renewals AS
SELECT subscription_id, user_id, plan_name, auto_renew, end_date, next_start,
       CASE WHEN next_start >= end_date AND next_start <= DATE_ADD(end_date, INTERVAL 7 DAY)
            THEN 1 ELSE 0 END AS renewed_within_7d
FROM (
    SELECT s.*, LEAD(start_date) OVER (
        PARTITION BY user_id ORDER BY start_date, subscription_id
    ) AS next_start
    FROM subscriptions s WHERE start_date < '2026-01-01'
) periods
WHERE subscription_status = 'Expired'
  AND DATE_ADD(end_date, INTERVAL 7 DAY) < '2026-01-01';

SELECT plan_name, COUNT(*) AS eligible_periods, SUM(renewed_within_7d) AS renewed_periods,
       ROUND(100.0 * AVG(renewed_within_7d), 2) AS renewal_pct
FROM vw_subscription_renewals GROUP BY plan_name;

SELECT auto_renew, COUNT(*) AS eligible_periods,
       ROUND(100.0 * AVG(renewed_within_7d), 2) AS renewal_pct
FROM vw_subscription_renewals GROUP BY auto_renew;

-- Billing cycle quality: plan names and scheduled durations may disagree with billing_cycle.
SELECT plan_name, billing_cycle, COUNT(*) AS periods,
       MIN(DATEDIFF(end_date, start_date)) AS min_days,
       MAX(DATEDIFF(end_date, start_date)) AS max_days
FROM subscriptions GROUP BY plan_name, billing_cycle ORDER BY plan_name, billing_cycle;
