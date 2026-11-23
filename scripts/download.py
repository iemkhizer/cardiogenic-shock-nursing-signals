"""Download the cshock BigQuery tables to local Parquet files.

Reads the tables built by sql/cshock_extract.sql in BigQuery (project cshock-khizar, dataset cshock).
Output goes to ~/mimic/cshock_export, outside the repo, so data can never be committed.
"""

import gc
from pathlib import Path

import pyarrow.parquet as pq
from google.cloud import bigquery

# ---------- Settings ----------
PROJECT = "cshock-khizar"
DATASET = "cshock"
OUT_DIR = Path.home() / "mimic" / "cshock_export"

# All tables built by sql/cshock_extract.sql, except discharge_notes (section 7 skipped).
SMALL_TABLES = [
    "cohort", "chartevents_exam", "labevents", "inputevents",
    "outputevents", "procedureevents", "diagnoses_icd",
    "d_vasoactive_agent", "d_urine_output_rate", "d_weight_durations",
    "d_kdigo_stages", "d_gcs", "d_items", "d_labitems",
]
N_CHART_PARTS = 10

OUT_DIR.mkdir(parents=True, exist_ok=True)
client = bigquery.Client(project=PROJECT)


def download_table(name: str) -> int:
    """Copy one whole table to Parquet.

    list_rows reads the stored table directly, so it costs no query quota.
    to_arrow keeps BigQuery's column types and uses less memory than pandas.
    """
    table_id = f"{PROJECT}.{DATASET}.{name}"
    tbl = client.list_rows(table_id).to_arrow()
    pq.write_table(tbl, OUT_DIR / f"{name}.parquet")
    print(f"{name:<24}{tbl.num_rows:>12,} rows")
    return tbl.num_rows


def download_chartevents(n_parts: int = N_CHART_PARTS) -> int:
    """Copy chartevents in parts split by stay_id, so each stay sits in exactly one file.

    Each query reads the full cshock.chartevents (~2.2 GB), so ~22 GB of query quota in total.
    """
    total = 0
    for k in range(n_parts):
        sql = f"""
            SELECT *
            FROM `{PROJECT}.{DATASET}.chartevents`
            WHERE MOD(stay_id, {n_parts}) = {k}
        """
        tbl = client.query(sql).to_arrow()
        pq.write_table(tbl, OUT_DIR / f"chartevents_part{k:02d}.parquet")
        print(f"chartevents part {k:02d}     {tbl.num_rows:>12,} rows")
        total += tbl.num_rows
        del tbl
        gc.collect()
    print(f"{'chartevents (total)':<24}{total:>12,} rows")
    return total


if __name__ == "__main__":
    # Test run: download only the cohort first (expect 6,354 rows).
    # download_table("cohort")

    # Full run: comment out the test line above and uncomment the lines below.
    for t in SMALL_TABLES:
        download_table(t)
    download_chartevents()
