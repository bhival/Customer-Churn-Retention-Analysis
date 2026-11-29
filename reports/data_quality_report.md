# Phase 01 — Data Quality Report

## Scope
Eight raw analytical CSVs; observation cutoff 2025-12-31. All data is synthetic.

| Check | Observed result | Proposed treatment |
|---|---:|---|
| Duplicate event rows | 250 | Remove exact duplicates after identifier checks |
| Duplicate transaction rows | 35 | Remove exact duplicates before revenue aggregation |
| Invalid feedback ratings | 35 | Flag and set invalid rating to missing; preserve other fields |
| Missing event duration | 1,443 | Retain event; exclude unknown durations from duration metrics |
| Missing subscription price | 47 | Investigate plan/cycle price consistency before filling |
| Missing gender / city / acquisition channel | 375 / 175 / 120 | Keep unknown explicit for segmentation |
| Missing payment method | 33 | Keep unknown explicit |
| Missing notification opened flag | 126 | Keep unknown unless supported by other fields |
| Missing support resolution time | 1,135 | Check ticket status; do not blindly impute |
| Foreign-key and payment ownership violations | 0 | Preserve relational integrity |
| Churn label mismatches | 0 for both labels | Preserve separate churn definitions |

No raw data has been modified. Numeric range checks are screening rules, not proof that every value is valid. Category standardization and conditional missingness checks remain cleaning tasks. See the generated CSV audit tables for detail.
