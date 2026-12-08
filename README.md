# Forecasting cardiogenic shock from what nurses see
Bedside perfusion signs and surveillance patterns in the cardiac ICU (MIMIC-IV)

## The question
Cardiogenic shock is when the heart cannot pump enough blood to the body. Nurses see the early signs at the bedside: cold skin, weak pulses, slow capillary refill, confusion. They also check a worried patient more often.

**Do these nurse-charted signals help forecast shock in the next 6 hours, on top of what vitals, labs and scores already give?**

I compare four feature sets:

| Set | Features | Count |
|---|---|---|
| A | Vitals, labs, urine output, scores (GCS, Braden), age, sex, diagnosis, hours in the CCU (the baseline) | 54 |
| B | A + the nurse's bedside exam (skin, pulses, capillary refill, orientation, edema, lungs, Stevenson profile) | 72 |
| C | A + surveillance: how often and how much the staff chart (entries per hour, time since the last exam or lab) | 63 |
| D | A + B + C | 81 |

## Data
- MIMIC-IV v3.1 (Beth Israel Deaconess Medical Center, Boston), via PhysioNet credentialed access.
- Cohort: adult CCU stays (at least 1 day) with heart attack (AMI) or heart failure, first stay per patient, cardiac surgery and shock on arrival excluded.
- Label: the ICD code decides **who** had cardiogenic shock; a rule on the bedside data (low blood pressure with signs of poor blood flow, a drip, or a heart pump) decides **when** it started.
- One row per stay per hour, with answers for 6, 12 and 24 hours ahead (6 h is the main question).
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

## What I found

![Precision-recall curves of models A-D (LightGBM) for 6, 12 and 24 hours](reports/figures/pr_curves_lgb_by_horizon.png)

*Precision-recall curves of models A-D (LightGBM) for 6, 12 and 24 hours ahead. The dashed line is the base rate, the precision of random alarms.*

At 6 hours, adding the nurse's signals did not improve the forecast beyond chance. The models with the bedside exam, surveillance or both were a little better than the baseline at every horizon and with both algorithms, but the gains were small and every confidence interval included zero. At a threshold that catches most shock hours, the models also gave far too many false alarms for use at the bedside.

## Reproducibility
- Seed 42 for the folds, LightGBM and the bootstrap.
- When two values have exactly the same time, the features notebook picks one with a fixed rule, so every run gives the same features. It prints a fingerprint of `features.parquet` to check this.

## Limitations
- All features use `storetime`. I did not rerun them with `charttime`.
- One hospital and no external validation.
- The ICD code is written after discharge, so some labels may be wrong.
- The model settings were fixed, not tuned, and the model was not tested on new patients in real time.

## Repository
- `sql/cshock_extract.sql`: cohort and data extraction on BigQuery
- `scripts/download.py`: copies the BigQuery tables to local Parquet files
- `src/config.py`: data paths; `src/itemids.py`: MIMIC-IV item IDs
- `notebooks/`: the analysis, 00 to 05

## Data and privacy
**No patient data is stored in this repository.** Raw data lives in `~/mimic/cshock_export/` and patient-level working files (grid, features, predictions) in `~/mimic/work/`, both outside the repo. The result tables and figures that the notebooks write to `reports/` stay on the local machine and are not part of this repository, except the precision-recall figure above. Notebook outputs are removed on commit with `nbstripout`.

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
