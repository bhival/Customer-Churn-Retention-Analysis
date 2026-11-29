USE connectsphere;

SELECT feedback_source, COUNT(*) AS responses, COUNT(rating_1_to_5) AS valid_ratings,
       ROUND(AVG(rating_1_to_5), 2) AS avg_rating,
       ROUND(100 * AVG(CASE WHEN rating_1_to_5 BETWEEN 4 AND 5 THEN 1 WHEN rating_1_to_5 BETWEEN 1 AND 3 THEN 0 END), 2) AS csat_pct
FROM user_feedback WHERE feedback_date < '2026-01-01'
GROUP BY feedback_source ORDER BY responses DESC;

CREATE OR REPLACE VIEW vw_latest_satisfaction AS
SELECT user_id, rating_1_to_5, feedback_date
FROM (SELECT user_id, rating_1_to_5, feedback_date,
             ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY feedback_date DESC, feedback_id DESC) AS rn
      FROM user_feedback WHERE feedback_date < '2026-01-01' AND rating_1_to_5 BETWEEN 1 AND 5) ranked
WHERE rn = 1;

SELECT f.rating_1_to_5, COUNT(*) AS customers,
       ROUND(100 * AVG(c.engagement_churn_30d), 2) AS engagement_churn_pct,
       ROUND(100 * AVG(CASE WHEN c.latest_subscription_status <> 'Never Paid' THEN c.paid_subscription_churn END), 2) AS paid_churn_pct
FROM vw_latest_satisfaction f JOIN user_churn_labels c ON f.user_id = c.user_id
GROUP BY f.rating_1_to_5 ORDER BY f.rating_1_to_5;

CREATE OR REPLACE VIEW vw_latest_nps AS
SELECT user_id, nps_score FROM (
    SELECT user_id, nps_score, ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY feedback_date DESC, feedback_id DESC) AS rn
    FROM user_feedback WHERE feedback_date < '2026-01-01' AND nps_score BETWEEN 0 AND 10
) ranked WHERE rn = 1;

SELECT COUNT(*) AS respondents,
       ROUND(100 * AVG(CASE WHEN nps_score >= 9 THEN 1 WHEN nps_score <= 6 THEN -1 ELSE 0 END), 2) AS nps
FROM vw_latest_nps;

SELECT CASE WHEN f.nps_score >= 9 THEN 'Promoter' WHEN f.nps_score >= 7 THEN 'Passive' ELSE 'Detractor' END AS nps_segment,
       COUNT(*) AS customers, ROUND(100 * AVG(c.engagement_churn_30d), 2) AS engagement_churn_pct
FROM vw_latest_nps f JOIN user_churn_labels c ON f.user_id = c.user_id GROUP BY nps_segment;

SELECT feedback_text, COUNT(*) AS responses FROM user_feedback
WHERE feedback_date < '2026-01-01' AND rating_1_to_5 BETWEEN 1 AND 2
GROUP BY feedback_text ORDER BY responses DESC LIMIT 20;
