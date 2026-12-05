# PesaPap growth analysis

PesaPap is a Kenyan digital-payments start-up. The growth team wants a clear view of performance and a decision on an onboarding experiment (group B saw a simplified sign-up screen). This project delivers a KPI scorecard, SQL answers to the growth questions, cohort and RFM analysis, an A/B test of the onboarding change, and a one-page memo for the Head of Growth.

## Headline recommendation

**Roll out the simplified onboarding screen.** Group B converted at 13.81% versus 10.46% for group A (+3.34 percentage points, +32% relative; chi-square p = 0.005; 95% CI for the lift +1.0 to +5.7 points). Roll out in stages, investigate the slightly uneven group split (1,443 vs 1,557, p = 0.037), and track 30-day activity for B cohorts. See `reports/growth_memo.md`.

## Repository contents

| Path | Purpose |
|---|---|
| `generate_data.py` | The PesaPap dataset generator (seed 77), unchanged. Writes the three CSVs. |
| `sql/queries.sql` | Validation query and questions a to h, plus two supporting experiment queries. Each is preceded by the business question it answers. |
| `pesapap_analysis.ipynb` | Builds `pesapap.db`, runs every query through `pd.read_sql`, KPI scorecard and metric dictionary, RFM segments, cohort retention, experiment analysis. |
| `reports/growth_memo.md` | One-page memo: Result, Impact, Recommendation, Caveats. |
| `requirements.txt` | Python libraries used. |
| `.gitignore` | Excludes `*.db` and the generated CSV files. |

## Tables

| Table | Rows | Primary key | Foreign key | Columns |
|---|---|---|---|---|
| `users` | 3,000 | `user_id` | none | `user_id`, `signup_date`, `county`, `acquisition_channel` |
| `transactions` | 12,000 | `txn_id` | `user_id` references `users(user_id)` | `txn_id`, `user_id`, `txn_date`, `product`, `amount` (KES) |
| `experiment` | 3,000 | `user_id` | `user_id` references `users(user_id)` (one row per user) | `user_id`, `group` (A or B), `converted` (0 or 1) |

Relationships: one user has many transactions (`users` 1:N `transactions`) and exactly one experiment row (`users` 1:1 `experiment`).

## Questions in `sql/queries.sql`

The brief names questions a to h without listing their wording here, so they were mapped as follows. If your wording differs, the matching query is the one to adjust.

| Id | Business question |
|---|---|
| validation | Is the data trustworthy (keys, orphans, nulls, date ranges, pre-signup transactions)? |
| a | Headline KPIs: users, active users, transactions, GPV, averages |
| b | Monthly active users, transactions and GPV trend |
| c | Product mix by transactions and GPV |
| d | County performance |
| e | Acquisition channel performance |
| f | Signup-cohort retention |
| g | Month-over-month GPV growth with trend label (CTE, CASE WHEN, LAG) |
| h | RFM customer segmentation (CTE, CASE WHEN, LAG) |

## How to run

```bash
pip install -r requirements.txt
python generate_data.py                      # creates users.csv, transactions.csv, experiment.csv
jupyter nbconvert --to notebook --execute pesapap_analysis.ipynb --inplace
# or open pesapap_analysis.ipynb in Jupyter and run all cells
```

The notebook builds `pesapap.db` (SQLite) from the CSVs. If the CSVs are missing, it runs `generate_data.py` itself. Run everything from the repository root.

## Data caveats

- About 31% of transactions (3,737) are dated before the user's signup date. The generator draws the dates independently. KPIs ignore signup date; cohort retention only counts transactions on or after signup.
- Data covers 15 Jan to 13 Jun 2026, so January and June are partial months. Incomplete cohort cells are flagged in the notebook.
- The data is synthetic: activation (98%) and repeat rate (93%) are unrealistically high and should not be presented as real product behaviour.
