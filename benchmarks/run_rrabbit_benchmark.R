args <- commandArgs(trailingOnly = TRUE)
scan_xlsx <- if (length(args) >= 1L) args[[1L]] else file.path("benchmarks", "ScanReport.xlsx")
synthea_dir <- if (length(args) >= 2L) args[[2L]] else file.path("benchmarks", "synthea_csv")
out_java <- if (length(args) >= 3L) args[[3L]] else file.path("benchmarks", "out_java")
out_r <- if (length(args) >= 4L) args[[4L]] else file.path("benchmarks", "out_r")

dir.create(out_r, recursive = TRUE, showWarnings = FALSE)
library(rrabbit)
gc(reset = TRUE)

t0 <- proc.time()[["elapsed"]]
src <- rrh_read_scan_report(scan_xlsx)
sug <- rrh_suggest_mappings(src, cdm_version = "5.4", include_mi_cdm = TRUE, spec_name = "synthea_suggested")
t1 <- proc.time()[["elapsed"]]

riah_gz <- file.path(out_r, "r_etl.json.gz")
rrh_write_riah(sug, riah_gz)
t2 <- proc.time()[["elapsed"]]

rrh_write_etl_doc(sug, file.path(out_r, "r_doc.html"), format = "html")
rrh_write_etl_doc(sug, file.path(out_r, "r_doc.md"), format = "md")
rrh_write_etl_doc(sug, file.path(out_r, "r_doc.rtf"), format = "rtf")
t3 <- proc.time()[["elapsed"]]

dialects <- c("duckdb", "postgresql", "sqlserver", "bigquery", "spark", "sqlite")
for (dl in dialects) {
  rrh_compile_sql(sug, dialect = dl, path = file.path(out_r, sprintf("r_sql_%s.sql", dl)))
}
t4 <- proc.time()[["elapsed"]]

j_spec <- rrh_read_riah(file.path(out_java, "java_etl.json.gz"))
j_n_tmaps <- length(j_spec$table_mappings)
j_n_fmaps <- sum(vapply(j_spec$table_mappings, function(tm) length(tm$field_mappings %||% list()), integer(1L)))

j_poison <- rrh_read_riah(file.path(out_java, "java_poisoned.json.gz"))
v_poison <- rrh_validate_spec(j_poison, strict_pii = TRUE)

syn_spec <- rrh_new_spec("synthea_omop_v54", cdm_version = "5.4") |>
  rrh_add_table_mapping("patients", "person", logic = "Synthea patients -> person", completed = TRUE) |>
  rrh_add_field_mapping("patients", "person", "Id", "person_id", "CAST(hash(src.Id) % 9000000000000000 AS BIGINT)") |>
  rrh_add_field_mapping("patients", "person", "GENDER", "gender_concept_id", "CASE WHEN UPPER(src.GENDER) = 'M' THEN 8507 WHEN UPPER(src.GENDER) = 'F' THEN 8532 ELSE 0 END") |>
  rrh_add_field_mapping("patients", "person", "BIRTHDATE", "year_of_birth", "EXTRACT(YEAR FROM CAST(substr(src.BIRTHDATE, 1, 10) AS DATE))") |>
  rrh_add_field_mapping("patients", "person", "BIRTHDATE", "month_of_birth", "EXTRACT(MONTH FROM CAST(substr(src.BIRTHDATE, 1, 10) AS DATE))") |>
  rrh_add_field_mapping("patients", "person", "BIRTHDATE", "day_of_birth", "EXTRACT(DAY FROM CAST(substr(src.BIRTHDATE, 1, 10) AS DATE))") |>
  rrh_add_field_mapping("patients", "person", "RACE", "race_concept_id", "CASE WHEN LOWER(src.RACE) = 'white' THEN 8527 WHEN LOWER(src.RACE) = 'black' THEN 8516 WHEN LOWER(src.RACE) = 'asian' THEN 8515 ELSE 0 END") |>
  rrh_add_field_mapping("patients", "person", "ETHNICITY", "ethnicity_concept_id", "CASE WHEN LOWER(src.ETHNICITY) = 'hispanic' THEN 38003563 ELSE 38003564 END") |>
  rrh_add_field_mapping("patients", "person", "GENDER", "gender_source_value", "src.GENDER") |>

  rrh_add_table_mapping("encounters", "visit_occurrence", logic = "Synthea encounters -> visit_occurrence", completed = TRUE) |>
  rrh_add_field_mapping("encounters", "visit_occurrence", "Id", "visit_occurrence_id", "CAST(hash(src.Id) % 9000000000000000 AS BIGINT)") |>
  rrh_add_field_mapping("encounters", "visit_occurrence", "PATIENT", "person_id", "CAST(hash(src.PATIENT) % 9000000000000000 AS BIGINT)") |>
  rrh_add_field_mapping("encounters", "visit_occurrence", "ENCOUNTERCLASS", "visit_concept_id", "CASE WHEN LOWER(src.ENCOUNTERCLASS) = 'inpatient' THEN 9201 WHEN LOWER(src.ENCOUNTERCLASS) = 'emergency' THEN 9203 ELSE 9202 END") |>
  rrh_add_field_mapping("encounters", "visit_occurrence", "START", "visit_start_date", "CAST(substr(src.START, 1, 10) AS DATE)") |>
  rrh_add_field_mapping("encounters", "visit_occurrence", "STOP", "visit_end_date", "COALESCE(TRY_CAST(substr(NULLIF(src.STOP, ''), 1, 10) AS DATE), CAST(substr(src.START, 1, 10) AS DATE))") |>
  rrh_add_field_mapping("encounters", "visit_occurrence", "", "visit_type_concept_id", "32817") |>
  rrh_add_field_mapping("encounters", "visit_occurrence", "ENCOUNTERCLASS", "visit_source_value", "src.ENCOUNTERCLASS") |>

  rrh_add_table_mapping("conditions", "condition_occurrence", logic = "Synthea conditions -> condition_occurrence", completed = TRUE) |>
  rrh_add_field_mapping("conditions", "condition_occurrence", "", "condition_occurrence_id", "ROW_NUMBER() OVER ()") |>
  rrh_add_field_mapping("conditions", "condition_occurrence", "PATIENT", "person_id", "CAST(hash(src.PATIENT) % 9000000000000000 AS BIGINT)") |>
  rrh_add_field_mapping("conditions", "condition_occurrence", "ENCOUNTER", "visit_occurrence_id", "CAST(hash(src.ENCOUNTER) % 9000000000000000 AS BIGINT)") |>
  rrh_add_field_mapping("conditions", "condition_occurrence", "CODE", "condition_concept_id", "COALESCE(TRY_CAST(src.CODE AS INTEGER), 0)") |>
  rrh_add_field_mapping("conditions", "condition_occurrence", "START", "condition_start_date", "CAST(substr(src.START, 1, 10) AS DATE)") |>
  rrh_add_field_mapping("conditions", "condition_occurrence", "STOP", "condition_end_date", "TRY_CAST(substr(NULLIF(src.STOP, ''), 1, 10) AS DATE)") |>
  rrh_add_field_mapping("conditions", "condition_occurrence", "", "condition_type_concept_id", "32817") |>
  rrh_add_field_mapping("conditions", "condition_occurrence", "CODE", "condition_source_value", "src.CODE") |>

  rrh_add_table_mapping("medications", "drug_exposure", logic = "Synthea medications -> drug_exposure", completed = TRUE) |>
  rrh_add_field_mapping("medications", "drug_exposure", "", "drug_exposure_id", "ROW_NUMBER() OVER ()") |>
  rrh_add_field_mapping("medications", "drug_exposure", "PATIENT", "person_id", "CAST(hash(src.PATIENT) % 9000000000000000 AS BIGINT)") |>
  rrh_add_field_mapping("medications", "drug_exposure", "ENCOUNTER", "visit_occurrence_id", "CAST(hash(src.ENCOUNTER) % 9000000000000000 AS BIGINT)") |>
  rrh_add_field_mapping("medications", "drug_exposure", "CODE", "drug_concept_id", "COALESCE(TRY_CAST(src.CODE AS INTEGER), 0)") |>
  rrh_add_field_mapping("medications", "drug_exposure", "START", "drug_exposure_start_date", "CAST(substr(src.START, 1, 10) AS DATE)") |>
  rrh_add_field_mapping("medications", "drug_exposure", "STOP", "drug_exposure_end_date", "COALESCE(TRY_CAST(substr(NULLIF(src.STOP, ''), 1, 10) AS DATE), CAST(substr(src.START, 1, 10) AS DATE))") |>
  rrh_add_field_mapping("medications", "drug_exposure", "", "drug_type_concept_id", "32817") |>
  rrh_add_field_mapping("medications", "drug_exposure", "CODE", "drug_source_value", "src.CODE") |>

  rrh_add_table_mapping("procedures", "procedure_occurrence", logic = "Synthea procedures -> procedure_occurrence", completed = TRUE) |>
  rrh_add_field_mapping("procedures", "procedure_occurrence", "", "procedure_occurrence_id", "ROW_NUMBER() OVER ()") |>
  rrh_add_field_mapping("procedures", "procedure_occurrence", "PATIENT", "person_id", "CAST(hash(src.PATIENT) % 9000000000000000 AS BIGINT)") |>
  rrh_add_field_mapping("procedures", "procedure_occurrence", "ENCOUNTER", "visit_occurrence_id", "CAST(hash(src.ENCOUNTER) % 9000000000000000 AS BIGINT)") |>
  rrh_add_field_mapping("procedures", "procedure_occurrence", "CODE", "procedure_concept_id", "COALESCE(TRY_CAST(src.CODE AS INTEGER), 0)") |>
  rrh_add_field_mapping("procedures", "procedure_occurrence", "DATE", "procedure_date", "CAST(substr(src.DATE, 1, 10) AS DATE)") |>
  rrh_add_field_mapping("procedures", "procedure_occurrence", "", "procedure_type_concept_id", "32817") |>
  rrh_add_field_mapping("procedures", "procedure_occurrence", "CODE", "procedure_source_value", "src.CODE") |>

  rrh_add_table_mapping("observations", "measurement", logic = "Synthea observations -> measurement", completed = TRUE) |>
  rrh_add_field_mapping("observations", "measurement", "", "measurement_id", "ROW_NUMBER() OVER ()") |>
  rrh_add_field_mapping("observations", "measurement", "PATIENT", "person_id", "CAST(hash(src.PATIENT) % 9000000000000000 AS BIGINT)") |>
  rrh_add_field_mapping("observations", "measurement", "ENCOUNTER", "visit_occurrence_id", "CAST(hash(src.ENCOUNTER) % 9000000000000000 AS BIGINT)") |>
  rrh_add_field_mapping("observations", "measurement", "CODE", "measurement_concept_id", "0") |>
  rrh_add_field_mapping("observations", "measurement", "DATE", "measurement_date", "CAST(substr(src.DATE, 1, 10) AS DATE)") |>
  rrh_add_field_mapping("observations", "measurement", "", "measurement_type_concept_id", "32817") |>
  rrh_add_field_mapping("observations", "measurement", "VALUE", "value_as_number", "TRY_CAST(src.VALUE AS DOUBLE)") |>
  rrh_add_field_mapping("observations", "measurement", "VALUE", "value_source_value", "CAST(substr(src.VALUE, 1, 50) AS VARCHAR)") |>
  rrh_add_field_mapping("observations", "measurement", "CODE", "measurement_source_value", "src.CODE") |>

  rrh_add_table_mapping("imaging_studies", "image_occurrence", logic = "Synthea imaging_studies -> MI-CDM image_occurrence", completed = TRUE) |>
  rrh_add_field_mapping("imaging_studies", "image_occurrence", "Id", "image_occurrence_id", "CAST(hash(src.Id) % 9000000000000000 AS BIGINT)") |>
  rrh_add_field_mapping("imaging_studies", "image_occurrence", "PATIENT", "person_id", "CAST(hash(src.PATIENT) % 9000000000000000 AS BIGINT)") |>
  rrh_add_field_mapping("imaging_studies", "image_occurrence", "ENCOUNTER", "visit_occurrence_id", "CAST(hash(src.ENCOUNTER) % 9000000000000000 AS BIGINT)") |>
  rrh_add_field_mapping("imaging_studies", "image_occurrence", "MODALITY_CODE", "modality_concept_id", "CASE WHEN UPPER(src.MODALITY_CODE) = 'DX' THEN 4058286 ELSE 4300757 END") |>
  rrh_add_field_mapping("imaging_studies", "image_occurrence", "DATE", "image_occurrence_date", "CAST(substr(src.DATE, 1, 10) AS DATE)") |>
  rrh_add_field_mapping("imaging_studies", "image_occurrence", "Id", "image_study_uid", "src.Id")

syn_val <- rrh_validate_spec(syn_spec)
t5 <- proc.time()[["elapsed"]]
dr <- rrh_dry_run(syn_spec, synthea_dir, run_eras = TRUE, keep_tables = FALSE)
t6 <- proc.time()[["elapsed"]]

mem_info <- gc()
peak_r_mb <- round(sum(mem_info[, 6L]), 2)

summary_out <- list(
  load_suggest_sec = round(t1 - t0, 4),
  save_gz_sec = round(t2 - t1, 4),
  docs_all_3_sec = round(t3 - t2, 4),
  sql_all_6_dialects_sec = round(t4 - t3, 4),
  total_workflow_sec = round(t4 - t0, 4),
  dry_run_synthea_sec = round(t6 - t5, 4),
  gz_bytes = file.info(riah_gz)$size,
  n_suggested_tables = length(sug$table_mappings),
  n_suggested_fields = sum(vapply(sug$table_mappings, function(tm) length(tm$field_mappings %||% list()), integer(1L))),
  java_import_table_maps = j_n_tmaps,
  java_import_field_maps = j_n_fmaps,
  poison_valid = v_poison$valid,
  poison_error_codes = unique(v_poison$errors$code),
  poison_pii_count = nrow(v_poison$pii_findings),
  synthea_spec_valid = syn_val$valid,
  synthea_dry_run_passed = dr$dq_summary$passed,
  synthea_total_cdm_rows = dr$dq_summary$total_rows,
  synthea_null_violations = dr$dq_summary$total_null_violations,
  synthea_fk_orphans = dr$dq_summary$total_orphans,
  synthea_table_counts = dr$table_counts,
  peak_r_heap_mb = peak_r_mb
)

if (requireNamespace("jsonlite", quietly = TRUE)) {
  jsonlite::write_json(summary_out, file.path(out_r, "timings_rrabbit.json"), auto_unbox = TRUE, pretty = TRUE)
}
print(dr)
