# Forecasting cardiogenic shock from what nurses see
Bedside perfusion signs and surveillance patterns in the cardiac ICU (MIMIC-IV)

MSc Data Science mini project · Introduction to Data Science (IT803A), University of Skövde
Author: Mohammad Khizar Imran · Clinical advisor: Dr. Talha Shaukat 

## Data
MIMIC-IV v3.1 via PhysioNet credentialed access.
**No patient data is stored in this repository.** Data live in `~/mimic/cshock_export/`, outside the repo.

## Structure
- `sql/` – cohort and data extraction on BigQuery (written by Talha)
- `scripts/` – download from BigQuery to local Parquet
- `notebooks/` – analysis, in order (01_, 02_, ...)
- `src/` – reusable functions
- `reports/figures/` – summary figures only

## Setup
```bash
python3 -m venv .venv
source .venv/bin/activate
pip install nbstripout
nbstripout --install   # strips notebook outputs on commit; run once per clone
```