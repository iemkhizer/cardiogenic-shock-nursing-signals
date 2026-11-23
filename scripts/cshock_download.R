# Download the BigQuery extraction tables to local Parquet files

library(bigrquery)
library(arrow)

proj    <- "YOUR_GCP_PROJECT_ID"
dataset <- "cshock"
out_dir <- path.expand("~/mimic/cshock_export")
dir.create(out_dir, showWarnings = FALSE)

bq_auth()

small_tabs <- c("cohort", "chartevents_exam", "labevents", "inputevents",
                "outputevents", "procedureevents", "diagnoses_icd",
                "d_vasoactive_agent", "d_urine_output_rate", "d_weight_durations",
                "d_kdigo_stages", "d_gcs", "d_items", "d_labitems",
                "discharge_notes")

for (t in small_tabs) {
  message("Downloading ", t)
  df <- bq_table_download(bq_table(proj, dataset, t))
  write_parquet(df, file.path(out_dir, paste0(t, ".parquet")))
}

# chartevents is downloaded in 10 parts by stay_id
for (k in 0:9) {
  message("chartevents part ", k)
  sql <- sprintf("SELECT * FROM `%s.%s.chartevents` WHERE MOD(stay_id, 10) = %d",
                 proj, dataset, k)
  df <- bq_table_download(bq_project_query(proj, sql))
  write_parquet(df, file.path(out_dir, sprintf("chartevents_part%02d.parquet", k)))
  rm(df); gc()
}
