-- MIMIC-IV v3.1 cohort and data extraction (Google BigQuery)
-- Prerequisite: a dataset named `cshock` (location: US) in the project running these queries.

-- 1. Cohort
CREATE OR REPLACE TABLE `cshock.cohort` AS
WITH ccu AS (
  SELECT i.subject_id, i.hadm_id, i.stay_id,
         i.first_careunit, i.last_careunit, i.intime, i.outtime, i.los
  FROM `physionet-data.mimiciv_3_1_icu.icustays` i
  WHERE i.first_careunit = 'Coronary Care Unit (CCU)'
    AND i.los >= 1
),
dx AS (
  SELECT hadm_id,
    MAX(IF( (icd_version = 10 AND (STARTS_WITH(icd_code,'I21') OR STARTS_WITH(icd_code,'I22')))
         OR (icd_version = 9  AND STARTS_WITH(icd_code,'410')), 1, 0)) AS dx_ami,
    MAX(IF( (icd_version = 10 AND (STARTS_WITH(icd_code,'I50')
                                   OR icd_code IN ('I110','I130','I132')))
         OR (icd_version = 9  AND (STARTS_WITH(icd_code,'428')
                                   OR icd_code IN ('40201','40211','40291','40401','40403',
                                                   '40411','40413','40491','40493'))), 1, 0)) AS dx_hf
  FROM `physionet-data.mimiciv_3_1_hosp.diagnoses_icd`
  GROUP BY hadm_id
),
cardsurg AS (
  SELECT hadm_id, MIN(chartdate) AS cardsurg_date
  FROM `physionet-data.mimiciv_3_1_hosp.procedures_icd`
  WHERE (icd_version = 9  AND (STARTS_WITH(icd_code,'361') OR STARTS_WITH(icd_code,'350')
                               OR STARTS_WITH(icd_code,'351') OR STARTS_WITH(icd_code,'352')
                               OR icd_code = '3961'))
     OR (icd_version = 10 AND (STARTS_WITH(icd_code,'0210') OR STARTS_WITH(icd_code,'0211')
                               OR STARTS_WITH(icd_code,'0212') OR STARTS_WITH(icd_code,'0213')
                               OR REGEXP_CONTAINS(icd_code, r'^02[RQ][FGHJ]0')
                               OR icd_code = '5A1221Z'))
  GROUP BY hadm_id
)
SELECT
  c.subject_id, c.hadm_id, c.stay_id,
  c.first_careunit, c.last_careunit, c.intime, c.outtime, c.los,
  p.gender,
  p.anchor_age + (EXTRACT(YEAR FROM c.intime) - p.anchor_year) AS age,
  p.dod,
  a.admittime, a.dischtime, a.deathtime, a.hospital_expire_flag,
  a.admission_type, a.admission_location, a.race, a.insurance,
  dx.dx_ami, dx.dx_hf,
  IF(cs.hadm_id IS NULL, 0, 1) AS cardsurg_flag,
  cs.cardsurg_date,
  ROW_NUMBER() OVER (PARTITION BY c.subject_id ORDER BY c.intime) AS ccu_stay_seq
FROM ccu c
JOIN `physionet-data.mimiciv_3_1_hosp.patients`   p  ON p.subject_id = c.subject_id
JOIN `physionet-data.mimiciv_3_1_hosp.admissions` a  ON a.hadm_id    = c.hadm_id
JOIN dx                                              ON dx.hadm_id   = c.hadm_id
LEFT JOIN cardsurg cs                                ON cs.hadm_id   = c.hadm_id
WHERE (dx.dx_ami = 1 OR dx.dx_hf = 1)
  AND p.anchor_age + (EXTRACT(YEAR FROM c.intime) - p.anchor_year) >= 18;

SELECT COUNT(*) AS n_stays, COUNT(DISTINCT stay_id) AS n_unique_stays,
       COUNT(DISTINCT subject_id) AS n_patients,
       SUM(dx_ami) AS n_ami, SUM(dx_hf) AS n_hf, SUM(cardsurg_flag) AS n_cardsurg
FROM `cshock.cohort`;


-- 2. Chart events (all items, cohort stays)
CREATE OR REPLACE TABLE `cshock.chartevents` AS
SELECT ce.subject_id, ce.hadm_id, ce.stay_id, ce.caregiver_id,
       ce.charttime, ce.storetime, ce.itemid,
       ce.value, ce.valuenum, ce.valueuom, ce.warning
FROM `physionet-data.mimiciv_3_1_icu.chartevents` ce
JOIN `cshock.cohort` c ON ce.stay_id = c.stay_id;

CREATE OR REPLACE TABLE `cshock.chartevents_exam` AS
SELECT *
FROM `cshock.chartevents`
WHERE itemid IN (224027, 224028, 224860,
                 223951, 224308,
                 223934, 223935, 223936, 223943, 223947, 223948,
                 223986, 223987, 223988, 223989,
                 224031,
                 223898,
                 224054, 224055, 224056, 224057, 224058, 224059);

SELECT itemid, label, category, param_type
FROM `physionet-data.mimiciv_3_1_icu.d_items`
WHERE itemid IN (224027,224028,224860,223951,224308,223934,223935,223936,223943,223947,
                 223948,223986,223987,223988,223989,224031,223898,
                 224054,224055,224056,224057,224058,224059)
ORDER BY itemid;


-- 3. Laboratory events (24 h before CCU admission to CCU discharge)
CREATE OR REPLACE TABLE `cshock.labevents` AS
SELECT c.stay_id,
       le.labevent_id, le.subject_id, le.hadm_id, le.specimen_id, le.itemid,
       le.charttime, le.storetime, le.value, le.valuenum, le.valueuom,
       le.ref_range_lower, le.ref_range_upper, le.flag, le.priority
FROM `physionet-data.mimiciv_3_1_hosp.labevents` le
JOIN `cshock.cohort` c
  ON le.subject_id = c.subject_id
 AND le.charttime BETWEEN DATETIME_SUB(c.intime, INTERVAL 24 HOUR) AND c.outtime;


-- 4. ICU event tables and diagnoses
CREATE OR REPLACE TABLE `cshock.inputevents` AS
SELECT x.* FROM `physionet-data.mimiciv_3_1_icu.inputevents` x
JOIN `cshock.cohort` c ON x.stay_id = c.stay_id;

CREATE OR REPLACE TABLE `cshock.outputevents` AS
SELECT x.* FROM `physionet-data.mimiciv_3_1_icu.outputevents` x
JOIN `cshock.cohort` c ON x.stay_id = c.stay_id;

CREATE OR REPLACE TABLE `cshock.procedureevents` AS
SELECT x.* FROM `physionet-data.mimiciv_3_1_icu.procedureevents` x
JOIN `cshock.cohort` c ON x.stay_id = c.stay_id;

CREATE OR REPLACE TABLE `cshock.diagnoses_icd` AS
SELECT x.* FROM `physionet-data.mimiciv_3_1_hosp.diagnoses_icd` x
WHERE x.hadm_id IN (SELECT hadm_id FROM `cshock.cohort`);


-- 5. MIMIC-IV derived concepts
CREATE OR REPLACE TABLE `cshock.d_vasoactive_agent` AS
SELECT x.* FROM `physionet-data.mimiciv_3_1_derived.vasoactive_agent` x
JOIN `cshock.cohort` c ON x.stay_id = c.stay_id;

CREATE OR REPLACE TABLE `cshock.d_urine_output_rate` AS
SELECT x.* FROM `physionet-data.mimiciv_3_1_derived.urine_output_rate` x
JOIN `cshock.cohort` c ON x.stay_id = c.stay_id;

CREATE OR REPLACE TABLE `cshock.d_weight_durations` AS
SELECT x.* FROM `physionet-data.mimiciv_3_1_derived.weight_durations` x
JOIN `cshock.cohort` c ON x.stay_id = c.stay_id;

CREATE OR REPLACE TABLE `cshock.d_kdigo_stages` AS
SELECT x.* FROM `physionet-data.mimiciv_3_1_derived.kdigo_stages` x
JOIN `cshock.cohort` c ON x.stay_id = c.stay_id;

CREATE OR REPLACE TABLE `cshock.d_gcs` AS
SELECT x.* FROM `physionet-data.mimiciv_3_1_derived.gcs` x
JOIN `cshock.cohort` c ON x.stay_id = c.stay_id;


-- 6. Dictionaries
CREATE OR REPLACE TABLE `cshock.d_items` AS
SELECT * FROM `physionet-data.mimiciv_3_1_icu.d_items`;

CREATE OR REPLACE TABLE `cshock.d_labitems` AS
SELECT * FROM `physionet-data.mimiciv_3_1_hosp.d_labitems`;


-- 7. Discharge summaries (MIMIC-IV-Note)
CREATE OR REPLACE TABLE `cshock.discharge_notes` AS
SELECT n.note_id, n.subject_id, n.hadm_id, n.charttime, n.storetime, n.text
FROM `physionet-data.mimiciv_note.discharge` n
WHERE n.hadm_id IN (SELECT hadm_id FROM `cshock.cohort`);


-- 8. Table sizes
SELECT table_id, row_count, ROUND(size_bytes / 1e9, 2) AS size_gb
FROM `cshock.__TABLES__`
ORDER BY size_bytes DESC;
