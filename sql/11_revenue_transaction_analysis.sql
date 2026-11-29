USE connectsphere;

-- Successful payment value is a cash collection proxy, not recognized accounting revenue.
CREATE OR REPLACE VIEW vw_monthly_payment_metrics AS
SELECT DATE_FORMAT(transaction_date, '%Y-%m') AS payment_month,
       COUNT(*) AS payment_attempts,
       SUM(CASE WHEN payment_status = 'Success' THEN 1 ELSE 0 END) AS successful_attempts,
       SUM(CASE WHEN payment_status = 'Failed' THEN 1 ELSE 0 END) AS failed_attempts,
       SUM(CASE WHEN payment_status = 'Success' THEN amount_inr ELSE 0 END) AS collected_inr,
       COUNT(DISTINCT CASE WHEN payment_status = 'Success' THEN user_id END) AS paying_users
FROM transactions WHERE transaction_date < '2026-01-01' AND currency = 'INR'
GROUP BY DATE_FORMAT(transaction_date, '%Y-%m');

SELECT *, ROUND(100.0 * failed_attempts / NULLIF(payment_attempts, 0), 2) AS failure_pct,
       ROUND(collected_inr / NULLIF(paying_users, 0), 2) AS collection_per_payer_inr
FROM vw_monthly_payment_metrics ORDER BY payment_month;

SELECT payment_month, collected_inr,
       ROUND(100.0 * (collected_inr - previous_month) / NULLIF(previous_month, 0), 2) AS mom_collection_growth_pct
FROM (
    SELECT payment_month, collected_inr,
           LAG(collected_inr) OVER (ORDER BY payment_month) AS previous_month
    FROM vw_monthly_payment_metrics
) monthly ORDER BY payment_month;

SELECT payment_method, COUNT(*) AS attempts,
       SUM(CASE WHEN payment_status = 'Failed' THEN 1 ELSE 0 END) AS failures,
       ROUND(100.0 * AVG(CASE WHEN payment_status = 'Failed' THEN 1 ELSE 0 END), 2) AS failure_pct
FROM transactions WHERE transaction_date < '2026-01-01'
GROUP BY payment_method ORDER BY failure_pct DESC;

SELECT s.plan_name, COUNT(DISTINCT t.user_id) AS paying_users,
       SUM(t.amount_inr) AS collected_inr
FROM transactions t JOIN subscriptions s ON t.subscription_id = s.subscription_id
WHERE t.payment_status = 'Success' AND t.currency = 'INR' AND t.transaction_date < '2026-01-01'
GROUP BY s.plan_name ORDER BY collected_inr DESC;

SELECT COUNT(*) AS subscriptions_with_failed_attempt,
       SUM(recovered) AS subscriptions_with_later_success,
       ROUND(100.0 * AVG(recovered), 2) AS recovery_pct
FROM (
    SELECT f.subscription_id,
           MAX(CASE WHEN t.transaction_id IS NOT NULL THEN 1 ELSE 0 END) AS recovered
    FROM (
        SELECT subscription_id, MIN(transaction_date) AS first_failure
        FROM transactions WHERE payment_status = 'Failed' AND transaction_date < '2026-01-01'
        GROUP BY subscription_id
    ) f LEFT JOIN transactions t ON f.subscription_id = t.subscription_id
        AND t.payment_status = 'Success' AND t.transaction_date > f.first_failure
        AND t.transaction_date < '2026-01-01'
    GROUP BY f.subscription_id
) recovery;

-- Estimated monthly run-rate from scheduled period length, not billing_cycle labels.
-- Last-period value for churned customers is historical exposure, not realized revenue loss.
SELECT subscription_status, COUNT(*) AS customers,
       ROUND(SUM(price_inr * 30.0 / NULLIF(DATEDIFF(end_date, start_date), 0)), 2) AS estimated_30d_plan_value_inr
FROM vw_latest_subscription
GROUP BY subscription_status;

SELECT ROUND(SUM(price_inr * 30.0 / NULLIF(DATEDIFF(end_date, start_date), 0)), 2) AS estimated_active_monthly_run_rate_inr
FROM vw_latest_subscription
WHERE subscription_status = 'Active' AND end_date >= '2026-01-01';
