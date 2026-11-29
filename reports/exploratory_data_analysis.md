# Exploratory Data Analysis

## Customer health
- 15,000 registered users; 7,521 engagement-churned (50.14%).
- 5,271 users with a recorded paid period; 4,577 latest paid periods cancelled or expired (86.83%).
- Successful payments total INR 3,795,087; failed attempts account for 5.90% of attempts.

## Product engagement and conversion
- Highest event reach: `app_open` (97.18% of registered users).
- Lowest observed sequential funnel conversion: `first_payment` (3.84% of preceding stage). This funnel represents one recorded path, not all conversion routes.
- Among 4,739 users active in the final 30 days with no earlier successful payment, 0 recorded a successful payment within the window (0.00%).
- Latest-response NPS: -93.85 (n=6,555).

## Analytical limitations
- Observation window ends December 31, 2025; 111 notifications sent afterward are excluded.
- Cohort retention uses calendar-month activity; unavailable future periods remain blank.
- Event durations are recorded duration totals, not exclusive screen or session time.
- Churn and experience associations do not establish causality. Revenue is collected payment value, not recognized or recurring revenue.
- Source attribution: Kaggle (project-supplied; listing URL unavailable).
