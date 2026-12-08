"""Paths to the data, kept outside the repository.

DATA_DIR: the raw tables exported from MIMIC-IV (BigQuery to Parquet).
WORK_DIR: the patient-level files made by the notebooks (grid, features, folds, predictions).
Both folders are outside the repo, so patient data can never be committed.
"""

from pathlib import Path

DATA_DIR = Path.home() / "mimic" / "cshock_export"
WORK_DIR = Path.home() / "mimic" / "work"