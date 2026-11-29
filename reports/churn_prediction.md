# Predictive engagement churn

Data source: Kaggle (as attributed by the project); accompanying documentation describes simulated records.

Regularized logistic regression trained on October snapshots, with November threshold selection and December held-out evaluation. Eligible users had activity in the preceding 30 days. The outcome is no activity in the following 30 days.

| Metric | Held-out result |
|---|---:|
| ROC AUC | 0.636 |
| Average precision | 0.520 |
| Precision | 0.548 |
| Recall | 0.352 |
| F1 | 0.429 |
| Inactivity prevalence | 0.366 |

Scores are retrospective and apply to recently active users only. Repeat customers across snapshots are permitted; independent customer generalization and probability calibration are not established. Retention interventions require experimental validation.
