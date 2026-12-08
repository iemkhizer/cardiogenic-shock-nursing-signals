# Forecasting cardiogenic shock from what nurses see
Bedside perfusion signs and surveillance patterns in the cardiac ICU (MIMIC-IV)

MSc Data Science mini project · Introduction to Data Science (IT803A), University of Skövde
Author: Mohammad Khizar Imran · Clinical advisor: Dr. Talha Shaukat

## The question
Cardiogenic shock is when the heart cannot pump enough blood to the body. Nurses see the early signs at the bedside: cold skin, weak pulses, slow capillary refill, confusion. They also check a worried patient more often.

**Do these nurse-charted signals help forecast shock in the next 6 hours, on top of what vitals, labs and scores already give?**

We compare four feature sets:

| Set | Features | Count |
|---|---|---|
| A | Vitals, labs, urine output, scores (GCS, Braden), age, sex, diagnosis, hours in the CCU (the baseline) | 54 |
| B | A + the nurse's bedside exam (skin, pulses, capillary refill, orientation, edema, lungs, Stevenson profile) | 72 |
| C | A + surveillance: how often and how much the staff chart (entries per hour, time since the last exam or lab) | 63 |
| D | A + B + C | 81 |

## Data
- MIMIC-IV v3.1 (Beth Israel Deaconess Medical Center, Boston), via PhysioNet credentialed access.
- Cohort: adult CCU stays (at least 1 day) with heart attack (AMI) or heart failure, first stay per patient, cardiac surgery and shock on arrival excluded. **4,214 stays: 358 with shock, 3,856 without.**
- Label: the ICD code decides **who** had cardiogenic shock; a rule on the bedside data (low blood pressure with signs of poor blood flow, a drip, or a heart pump) decides **when** it started.
- One row per stay per hour: **306,186 rows**. Answers for 6, 12 and 24 hours ahead (6 h is the main question).
- Every feature at time *t* uses only values that were saved in the system by *t* (`storetime`), so the model never sees the future.

## Notebooks
Run them in this order. Each notebook starts with what it does and why, and ends with a summary.

| Notebook | What it does |
|---|---|
| `00_checks` | Checks the exported tables and the item IDs (vitals, labs, exam items, heart pumps) |
| `01_cohort_label` | Builds the cohort and the shock label with its onset time |
| `02_grid` | Builds the hourly grid and the answers `y_6`, `y_12`, `y_24` |
| `03_features` | Builds the features of families A, B and C at every hour |
| `04_models` | Trains LightGBM and logistic regression for 4 feature sets × 3 horizons, with 5-fold cross-validation by stay |
| `05_evaluation` | Bootstrap confidence intervals, precision-recall curves, alarm burden, lead time, SHAP and sensitivity checks |

## Main result (LightGBM, 6 hours)

![Precision-recall curves, LightGBM, 6, 12 and 24 h](reports/figures/pr_curves_lgb_by_horizon.png)

| Set | AUPRC (95% CI) | Gain over A (95% CI) |
|---|---|---|
| A | 0.043 (0.032 to 0.056) | – |
| B | 0.048 (0.037 to 0.061) | +0.005 (−0.003 to 0.012) |
| C | 0.044 (0.035 to 0.058) | +0.002 (−0.006 to 0.009) |
| D | 0.046 (0.037 to 0.058) | +0.003 (−0.005 to 0.010) |

Only 0.58% of the hours have shock in the next 6 hours, so a model that guesses gets an AUPRC of 0.0058. All four models are 7 to 8 times better than guessing (AUROC 0.83 to 0.84).

- **Nurse signals at 6 h:** B, C and D were all a little better than A, but none of the gains was bigger than chance (every 95% interval includes 0).
- **All 18 comparisons** (3 horizons × 2 algorithms × B, C, D against A): every gain was above 0, but none was bigger than chance. The nurse's signals point the same way every time, but our 358 shock stays are too few to prove a gain this small.
- **At the bedside:** to catch 80% of the shock hours, only 1.5 to 1.6% of the alarms are right, and there are about 7 alarm hours per patient-day. That is too many alarms for real use.
- **What the model uses (SHAP, set D):** family A gives 83% of the model's decisions, the bedside exam 11.5% and surveillance 5%. Orientation is the strongest nurse signal (rank 3).

The full numbers are in `reports/tables/` and the discussion is in the summary of `05_evaluation`.

## Reproducibility
- Seed 42 for the folds, LightGBM and the bootstrap.
- When two values have exactly the same time, the features notebook picks one with a fixed rule, so every run gives the same features. It prints a fingerprint of `features.parquet` (`13333113144864486938` in our run) to check this.
- Before these rules were added, a few values were picked at random, and two runs gave a 6 h D − A of +0.004 (−0.004 to 0.011) and +0.007 (0.0001 to 0.017). This shows how close to chance the gain is.

## Limitations
- All features use `storetime`. We did not rerun them with `charttime`.
- One hospital and no external validation.
- The ICD code is written after discharge, so some labels may be wrong.
- The model settings were fixed, not tuned, and the model was not tested on new patients in real time.

## Repository
- `sql/cshock_extract.sql`: cohort and data extraction on BigQuery (written by Talha)
- `scripts/download.py`: copies the BigQuery tables to local Parquet files
- `src/config.py`: data paths; `src/itemids.py`: MIMIC-IV item IDs
- `notebooks/`: the analysis, 00 to 05
- `reports/tables/`: result tables (totals only); `reports/figures/`: figures

## Data and privacy
**No patient data is stored in this repository.** Raw data lives in `~/mimic/cshock_export/` and patient-level working files (grid, features, predictions) in `~/mimic/work/`, both outside the repo. Only totals are saved in `reports/`. Notebook outputs are removed on commit with `nbstripout`.

## How to run
1. Get PhysioNet credentialed access to MIMIC-IV v3.1 on BigQuery.
2. Run `sql/cshock_extract.sql` in BigQuery, then `python scripts/download.py`.
3. Set up the environment (Python 3.11):
   ```bash
   python3 -m venv .venv
   source .venv/bin/activate
   pip install -r requirements.txt
   nbstripout --install   # strips notebook outputs on commit; run once per clone
   ```
4. Run the notebooks 00 to 05 in order (Restart + Run All). `04_models` takes about 20 minutes and `05_evaluation` about 40 minutes.

## License
MIT
