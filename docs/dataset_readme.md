# ConnectSphere Synthetic Customer Churn & Retention Dataset

## Business scenario
ConnectSphere is a fictional consumer social networking app where users discover profiles, follow people, like posts, match, message, join groups, and make voice/video calls. The app has free and paid subscription tiers.

## Important disclosure
**All records in this dataset are synthetic and generated for learning/portfolio use.** They do not represent real customers or a real company. Subscription, payment, support, satisfaction and product-event records are simulated. Do not describe the results as findings from a real business.

## Observation window
- User acquisition: 2025-01-01 through 2025-09-30
- Activity and business records: through 2025-12-31
- Churn observation cut-off: 2025-12-31

## Files and row counts
- `users.csv` — 15,000 rows, 11 columns
- `app_events.csv` — 360,446 rows, 8 columns
- `subscriptions.csv` — 7,878 rows, 10 columns
- `transactions.csv` — 8,285 rows, 10 columns
- `support_tickets.csv` — 5,200 rows, 9 columns
- `user_feedback.csv` — 8,500 rows, 8 columns
- `notifications.csv` — 42,000 rows, 8 columns
- `user_churn_labels.csv` — 15,000 rows, 8 columns

## Table relationships
- `users.user_id` is the parent key for all user-level tables.
- `app_events.user_id` -> `users.user_id`
- `subscriptions.user_id` -> `users.user_id`
- `transactions.subscription_id` -> `subscriptions.subscription_id`
- `transactions.user_id` -> `users.user_id`
- `support_tickets.user_id` -> `users.user_id`
- `user_feedback.user_id` -> `users.user_id`
- `notifications.user_id` -> `users.user_id`
- `user_churn_labels.user_id` -> `users.user_id`

## Churn definitions
1. **Engagement churn (30-day inactivity proxy):** `engagement_churn_30d = TRUE` when the user has had no recorded app event for at least 30 days before 2025-12-31.
2. **Paid subscription churn:** `paid_subscription_churn = TRUE` when the latest recorded paid subscription period is `Cancelled` or `Expired`.
3. These are different outcomes. A user can stop using the app without cancelling a subscription, and a free user can become inactive without ever having a paid subscription.
4. The labels are supplied for convenience. For a stronger portfolio project, independently recreate them from `app_events` and `subscriptions`, then compare your result with this label file.

## Intentional data-quality issues
The files are mostly relationally consistent, but a small number of realistic cleaning issues have been deliberately introduced:
- Missing demographic fields and acquisition channel values.
- Inconsistent capitalization and leading/trailing spaces in selected category values.
- Missing event durations and subscription prices.
- A small number of duplicated event and transaction rows.
- A few invalid satisfaction ratings (`6` on a 1–5 scale).
- Missing notification-open values.
- Unresolved support tickets have missing resolution times.

Do not assume every missing value is an error. For example, unresolved tickets naturally have no resolution time, and unopened notifications naturally have no `opened_at` timestamp.

## How the files support the eight analyses
1. Overall churn: `user_churn_labels.csv`, `app_events.csv`, `subscriptions.csv`
2. Customer segmentation: `users.csv` joined to churn labels
3. Product usage and behaviour: `app_events.csv`, `notifications.csv`
4. Revenue and subscriptions: `subscriptions.csv`, `transactions.csv`
5. Customer satisfaction: `user_feedback.csv`, `support_tickets.csv`
6. Retention and cohorts: `users.csv`, `app_events.csv`, `subscriptions.csv`
7. Churn prediction: `users.csv`, `app_events.csv`, `subscriptions.csv`, `notifications.csv`, `support_tickets.csv`, `user_feedback.csv`; use only features available before the prediction date to avoid target leakage
8. Business recommendations: combine findings from all analyses

## Suggested first steps
- Inspect row counts, data types, null percentages and duplicates.
- Check primary keys and foreign-key integrity.
- Standardize category text and timestamps.
- Investigate outliers rather than deleting them automatically.
- Create a user-level feature table for modelling.
- Split train/test data by time where possible.
- Report precision, recall, F1 and ROC-AUC for churn prediction; do not rely on accuracy alone.

## Suggested project title
**ConnectSphere: Product Engagement, Customer Churn & Subscription Retention Analysis**
