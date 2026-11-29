# ConnectSphere: Product Engagement, Customer Churn & Subscription Retention Analysis

## Business objective
Identify customer drop-off, engagement and retention patterns, subscription conversion opportunities and revenue risks through product analytics.

## Data source
Kaggle (source attribution supplied with the project; original listing URL not provided). The accompanying dataset documentation describes ConnectSphere as a fictional application with simulated records.

Eight analytical tables cover 15,000 registered users. Acquisition spans January–September 2025; the observation cut-off is December 31, 2025. See the [data dictionary](docs/data_dictionary.json) and [dataset documentation](docs/dataset_readme.md).

## Technology
Python (Pandas, NumPy, Matplotlib, Seaborn), Jupyter Notebook and VS Code.

## Analysis
| Notebook | Purpose |
|---|---|
| [01_data_understanding.ipynb](notebooks/01_data_understanding.ipynb) | Schema, missingness, duplicate records, relational integrity and churn labels |
| [02_data_cleaning.ipynb](notebooks/02_data_cleaning.ipynb) | Data normalization, business-specific cleaning, validation and exports |

| [03_exploratory_data_analysis.ipynb](notebooks/03_exploratory_data_analysis.ipynb) | Customer health, engagement, funnel, cohorts, payments and experience |

## Exploratory analysis
See the [EDA findings](reports/exploratory_data_analysis.md) for descriptive results and metric limitations.

## Data preparation results
The cleaning workflow removes 285 exact duplicate records, retains unresolved or unknown observations where appropriate, and validates the two distinct churn outcomes. See the [data quality report](reports/data_quality_report.md) and [data cleaning report](reports/data_cleaning_report.md).

## Repository structure
- `data/raw/`: original CSV files
- `data/cleaned/`: validated analytical tables
- `notebooks/`: reproducible Python analysis
- `docs/`: dataset and business documentation
- `reports/`: analytical reports
- `outputs/`: exported tables and visualizations

## Reproducibility
The notebooks resolve paths relative to the repository and execute in numerical order. Dependencies are listed in `requirements.txt`.
