# KPI Dictionary

Observation cut-off: December 31, 2025 (inclusive). All time-based metrics exclude later events. The final 30 calendar days are December 2–31; engagement churn uses the supplied calendar-day inactivity definition (`DATEDIFF >= 30`). Distinct users are counted once per metric population. Undefined ratios remain null.

| KPI | Definition | Source |
|---|---|---|
| Registered users | Distinct registered user IDs by cut-off | users |
| Engagement churn rate | Users with no event for at least 30 calendar days / registered users | app_events, users, user_churn_labels |
| Engagement retention proxy | 1 minus engagement churn rate; not cohort retention | user_churn_labels |
| Paid subscription churn rate | Users whose latest paid period is Cancelled or Expired / users with a recorded paid period | subscriptions, user_churn_labels |
| DAU / WAU / MAU | Distinct event users in a calendar day / trailing 7 / trailing 30 calendar days | app_events |
| Stickiness | DAU / trailing 30-day MAU at the same date | app_events |
| Feature reach | Distinct users recording a feature event / registered users | app_events, users |
| Recorded feature duration | Sum of known event durations; report missing duration coverage separately | app_events |
| Funnel conversion | Users reaching a stage in timestamp order / users reaching the preceding stage | users, app_events, transactions |
| Funnel drop-off | 1 minus stage conversion | users, app_events, transactions |
| Monthly cohort retention | Distinct active users from signup-month cohort in month N / original cohort size; unobserved months null | users, app_events |
| First paid conversion | Users with first successful payment / registered users | users, transactions |
| Final 30-day conversion | Users active Dec 2–31 with no successful payment before Dec 2 who make a successful payment in the window / same eligible population | app_events, transactions |
| Renewal rate | Eligible paid periods ending by cut-off with a subsequent paid period beginning within a defined grace window / eligible periods with full follow-up | subscriptions |
| Successful payment value | Sum of amount_inr for successful attempts; not recognized revenue | transactions |
| Payment failure rate | Failed payment attempts / all payment attempts | transactions |
| ARPU | Successful payment value / registered users in defined population and period | transactions, users |
| ARPPU | Successful payment value / distinct successful payers in period | transactions |
| MRR estimate | Active paid periods at snapshot, monthly price equivalent (monthly / 1, quarterly / 3, annual / 12); avoid overlapping periods per user | subscriptions |
| ARR estimate | 12 × MRR estimate | subscriptions |
| CSAT | Valid ratings 4 or 5 / valid ratings 1–5 | user_feedback |
| NPS | 100 × (promoter share 9–10 minus detractor share 0–6), latest valid response per user | user_feedback |
| Ticket resolution rate | Resolved tickets / tickets created in scope | support_tickets |
| Average resolution time | Mean known resolution hours for resolved tickets | support_tickets |
| Notification delivery rate | Delivered notifications / sent notifications | notifications |
| Notification open rate | Known opens by cut-off / delivered notifications with known by-cut-off open outcome; report unknown coverage | notifications |

Subscription churn is a latest-period outcome, not a period-start subscriber churn rate. Event duration is not exclusive screen or session time. Observational associations do not establish causal effects. Historical revenue retention and lifetime value require additional assumptions and are not treated as verified KPIs.
