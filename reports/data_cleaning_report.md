# Data Cleaning Report

Raw records: 462,309. Cleaned records: 462,024. Exact duplicates removed: 285.

Validation: 41 checks; 0 violations.

## Transformation register

| Table | Field | Action | Records |
|---|---|---|---:|
| users | * | Remove exact duplicates | 0 |
| app_events | * | Remove exact duplicates | 250 |
| subscriptions | * | Remove exact duplicates | 0 |
| transactions | * | Remove exact duplicates | 35 |
| support_tickets | * | Remove exact duplicates | 0 |
| user_feedback | * | Remove exact duplicates | 0 |
| notifications | * | Remove exact duplicates | 0 |
| user_churn_labels | * | Remove exact duplicates | 0 |
| users | city | Normalize category casing and whitespace | 120 |
| users | acquisition_channel | Normalize category casing and whitespace | 99 |
| subscriptions | plan_name | Normalize category casing and whitespace | 31 |
| support_tickets | ticket_status | Normalize category casing and whitespace | 80 |
| app_events | event_name | Normalize event names | 540 |
| users | gender | Represent missing category explicitly | 375 |
| users | city | Represent missing category explicitly | 175 |
| users | acquisition_channel | Represent missing category explicitly | 120 |
| transactions | payment_method | Represent missing category explicitly | 33 |
| subscriptions | price_inr | Recover price from consistent plan and billing cycle | 47 |
| user_feedback | rating_1_to_5 | Null invalid satisfaction ratings | 35 |
| notifications | opened | Recover open flag from recorded timestamp | 58 |
| notifications | opened | Retain unknown open flags | 68 |
| app_events | duration_seconds | Retain unknown event durations | 1,440 |
| support_tickets | resolution_time_hours | Retain missing resolution times | 1,135 |
| support_tickets | support_rating | Retain missing support ratings | 1,135 |
| users | signup_date | Parse timestamp | 15,000 |
| app_events | event_timestamp | Parse timestamp | 360,196 |
| subscriptions | start_date | Parse timestamp | 7,878 |
| subscriptions | end_date | Parse timestamp | 7,878 |
| subscriptions | cancellation_date | Parse timestamp | 563 |
| transactions | transaction_date | Parse timestamp | 8,250 |
| support_tickets | ticket_created_at | Parse timestamp | 5,200 |
| user_feedback | feedback_date | Parse timestamp | 8,500 |
| notifications | sent_at | Parse timestamp | 42,000 |
| notifications | opened_at | Parse timestamp | 17,656 |
| user_churn_labels | observation_end_date | Parse timestamp | 15,000 |
| user_churn_labels | last_activity_at | Parse timestamp | 15,000 |
| user_churn_labels | subscription_churn_date | Parse timestamp | 4,577 |

## Analytical limitations

Unknown event durations and notification outcomes remain missing. Unresolved support outcomes are not imputed. Invalid ratings are excluded from rating denominators, not from feedback counts. Subscription prices recovered from consistent plan and billing-cycle groups represent listed prices, not realized revenue. Payment success determines realized transaction revenue. Raw files remain unchanged.
