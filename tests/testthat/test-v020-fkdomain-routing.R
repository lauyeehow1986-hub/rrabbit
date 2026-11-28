test_that("v0.2.0 route_by_domain resolves cross-domain fkDomain violations cleanly", {
  src <- list(
    patients = data.frame(id = c(1L, 2L), sex = c("M", "F"), yob = c(1980L, 1985L), stringsAsFactors = FALSE),
    conditions = data.frame(pid = c(1L, 2L), dt = c("2024-01-05", "2024-02-10"), code = c("C1", "C_OBS"), stringsAsFactors = FALSE),
    procedures = data.frame(pid = c(1L, 2L), dt = c("2024-01-06", "2024-02-11"), code = c("P1", "P_MEAS"), stringsAsFactors = FALSE)
  )
  stcm <- data.frame(
    source_code = c("C1", "C_OBS", "P1", "P_MEAS"),
    source_vocabulary_id = c("SRC_COND", "SRC_COND", "SRC_PROC", "SRC_PROC"),
    target_concept_id = c(320128L, 4060985L, 4128030L, 4211845L),
    target_vocabulary_id = rep("SNOMED", 4L),
    stringsAsFactors = FALSE
  )
  concept_tbl <- data.frame(
    concept_id = c(320128L, 4060985L, 4128030L, 4211845L),
    domain_id = c("Condition", "Observation", "Procedure", "Measurement"),
    stringsAsFactors = FALSE
  )

  spec <- rrh_new_spec("fkdomain_demo", cdm_version = "5.4", source_schema = src)
  spec <- rrh_add_table_mapping(spec, "patients", "person", completed = TRUE)
  spec <- rrh_add_field_mapping(spec, "patients", "person", "id", "person_id", "src.id")
  spec <- rrh_add_field_mapping(spec, "patients", "person", "sex", "gender_concept_id", "CASE WHEN src.sex = 'M' THEN 8507 ELSE 8532 END")
  spec <- rrh_add_field_mapping(spec, "patients", "person", "yob", "year_of_birth", "src.yob")
  spec <- rrh_add_field_mapping(spec, "patients", "person", "", "race_concept_id", "0")
  spec <- rrh_add_field_mapping(spec, "patients", "person", "", "ethnicity_concept_id", "0")

  spec <- rrh_add_table_mapping(spec, "conditions", "condition_occurrence", completed = TRUE, source_vocabulary_id = "SRC_COND", stcm_join_column = "code")
  spec <- rrh_add_field_mapping(spec, "conditions", "condition_occurrence", "", "condition_occurrence_id", "ROW_NUMBER() OVER ()")
  spec <- rrh_add_field_mapping(spec, "conditions", "condition_occurrence", "pid", "person_id", "src.pid")
  spec <- rrh_add_field_mapping(spec, "conditions", "condition_occurrence", "code", "condition_concept_id", "COALESCE(stcm.target_concept_id, 0)")
  spec <- rrh_add_field_mapping(spec, "conditions", "condition_occurrence", "dt", "condition_start_date", "CAST(src.dt AS DATE)")
  spec <- rrh_add_field_mapping(spec, "conditions", "condition_occurrence", "", "condition_type_concept_id", "32817")
  spec <- rrh_add_field_mapping(spec, "conditions", "condition_occurrence", "code", "condition_source_value", "src.code")

  spec <- rrh_add_table_mapping(spec, "procedures", "procedure_occurrence", completed = TRUE, source_vocabulary_id = "SRC_PROC", stcm_join_column = "code")
  spec <- rrh_add_field_mapping(spec, "procedures", "procedure_occurrence", "", "procedure_occurrence_id", "ROW_NUMBER() OVER ()")
  spec <- rrh_add_field_mapping(spec, "procedures", "procedure_occurrence", "pid", "person_id", "src.pid")
  spec <- rrh_add_field_mapping(spec, "procedures", "procedure_occurrence", "code", "procedure_concept_id", "COALESCE(stcm.target_concept_id, 0)")
  spec <- rrh_add_field_mapping(spec, "procedures", "procedure_occurrence", "dt", "procedure_date", "CAST(src.dt AS DATE)")
  spec <- rrh_add_field_mapping(spec, "procedures", "procedure_occurrence", "", "procedure_type_concept_id", "32817")
  spec <- rrh_add_field_mapping(spec, "procedures", "procedure_occurrence", "code", "procedure_source_value", "src.code")

  # Without route_by_domain -> flags 2 cross-domain fkDomain violations
  dr_unrouted <- rrh_dry_run(spec, src, stcm = stcm, concept = concept_tbl, route_by_domain = FALSE)
  expect_identical(dr_unrouted$dq_summary$total_fk_domain_violations, 2L)
  expect_false(dr_unrouted$dq_summary$passed)

  # With route_by_domain = TRUE -> moves 4060985 -> observation, 4211845 -> measurement, 0 violations
  dr_routed <- rrh_dry_run(spec, src, stcm = stcm, concept = concept_tbl, route_by_domain = TRUE)
  expect_identical(dr_routed$dq_summary$total_fk_domain_violations, 0L)
  expect_true(dr_routed$dq_summary$passed)
  expect_identical(nrow(dr_routed$tables$condition_occurrence), 1L)
  expect_identical(nrow(dr_routed$tables$procedure_occurrence), 1L)
  expect_identical(nrow(dr_routed$tables$observation), 1L)
  expect_identical(nrow(dr_routed$tables$measurement), 1L)
  expect_identical(as.integer(dr_routed$tables$observation$observation_concept_id[[1L]]), 4060985L)
  expect_identical(as.integer(dr_routed$tables$measurement$measurement_concept_id[[1L]]), 4211845L)
})
