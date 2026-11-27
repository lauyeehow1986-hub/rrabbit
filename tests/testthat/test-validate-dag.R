test_that("DAG planner orders tables topologically and validation catches missing fields & PII", {
  demo <- rrh_demo_spec()
  dag <- rrh_plan_dag(demo$spec)
  expect_false(dag$has_cycle)
  expect_true(which(dag$execution_order == "person") < which(dag$execution_order == "visit_occurrence"))
  expect_true(which(dag$execution_order == "visit_occurrence") < which(dag$execution_order == "condition_occurrence"))
  expect_true(grepl("flowchart LR", dag$mermaid, fixed = TRUE))

  val_ok <- rrh_validate_spec(demo$spec)
  expect_true(val_ok$valid)
  expect_equal(nrow(val_ok$pii_findings), 0L)

  # Poisoned spec: missing gender_concept_id (NOT NULL) + raw SSN mapped into person_source_value
  bad_spec <- rrh_new_spec("bad") |>
    rrh_add_table_mapping("patients", "person") |>
    rrh_add_field_mapping("patients", "person", "patient_id", "person_id", "CAST(src.patient_id AS BIGINT)") |>
    rrh_add_field_mapping("patients", "person", "ssn", "person_source_value", "src.ssn")

  val_bad <- rrh_validate_spec(bad_spec, strict_pii = TRUE)
  expect_false(val_bad$valid)
  expect_true("MISSING_REQUIRED_FIELD" %in% val_bad$errors$code)
  expect_true(nrow(val_bad$pii_findings) >= 1L)
  expect_true("PII_IN_SOURCE_VALUE" %in% val_bad$errors$code)
})
