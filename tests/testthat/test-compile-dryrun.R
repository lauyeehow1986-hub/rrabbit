test_that("Multi-dialect SQL compilation and DuckDB dry-run execute cleanly", {
  demo <- rrh_demo_spec()

  for (dl in c("duckdb", "postgresql", "sqlserver", "bigquery", "spark", "sqlite")) {
    comp <- rrh_compile_sql(demo$spec, dialect = dl)
    expect_true(length(comp$ddl) > 0L)
    expect_true(length(comp$dml) > 0L)
    expect_false(grepl("->", paste(comp$dml, collapse = " "), fixed = TRUE))
  }

  dr <- rrh_dry_run(demo$spec, demo$source_data, stcm = demo$stcm, run_eras = TRUE)
  expect_s3_class(dr, "rrh_dry_run")
  expect_true(dr$dq_summary$passed)
  expect_equal(nrow(dr$tables$person), 3L)
  expect_equal(nrow(dr$tables$visit_occurrence), 3L)
  expect_equal(nrow(dr$tables$condition_occurrence), 3L)
  expect_equal(nrow(dr$tables$drug_exposure), 2L)
  expect_equal(nrow(dr$tables$image_occurrence), 2L)
  expect_equal(nrow(dr$tables$observation_period), 3L)
  expect_true(nrow(dr$tables$condition_era) >= 1L)
  expect_true(nrow(dr$tables$drug_era) >= 1L)

  # Compile dplyr & targets artifacts into tempdir
  tmp_dir <- tempfile("rrh_tdir_")
  on.exit(unlink(tmp_dir, recursive = TRUE), add = TRUE)
  r_code <- rrh_compile_dplyr(demo$spec, path = file.path(tmp_dir, "etl.R"))
  expect_true(file.exists(file.path(tmp_dir, "etl.R")))
  expect_true(grepl("run_omop_etl", r_code, fixed = TRUE))

  rrh_compile_targets(demo$spec, file.path(tmp_dir, "pipe"))
  expect_true(file.exists(file.path(tmp_dir, "pipe", "_targets.R")))
})
