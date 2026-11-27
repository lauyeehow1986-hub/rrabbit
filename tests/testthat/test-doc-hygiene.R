test_that("ETL docs generate cleanly and rrabbit leaves runtime state untouched", {
  old_opts <- options()
  old_wd <- getwd()
  old_globals <- setdiff(ls(envir = .GlobalEnv, all.names = TRUE), ".Random.seed")
  old_tmp <- list.files(tempdir())

  out_dir <- tempfile("rrh_hyg_")
  dir.create(out_dir, recursive = TRUE)
  on.exit(unlink(out_dir, recursive = TRUE), add = TRUE)

  demo <- rrh_demo_spec()
  h_p <- file.path(out_dir, "etl.html")
  m_p <- file.path(out_dir, "etl.md")
  r_p <- file.path(out_dir, "etl.rtf")
  rrh_write_etl_doc(demo$spec, h_p)
  rrh_write_etl_doc(demo$spec, m_p)
  rrh_write_etl_doc(demo$spec, r_p)

  expect_true(file.exists(h_p) && file.exists(m_p) && file.exists(r_p))
  expect_true(any(grepl("OMOP ETL Documentation", readLines(h_p, warn = FALSE))))
  expect_true(any(grepl("```mermaid", readLines(m_p, warn = FALSE))))
  expect_true(any(grepl("\\\\rtf1", readLines(r_p, warn = FALSE))))

  unlink(out_dir, recursive = TRUE)

  expect_identical(getwd(), old_wd)
  expect_identical(setdiff(ls(envir = .GlobalEnv, all.names = TRUE), ".Random.seed"), old_globals)
  expect_identical(options()[names(old_opts)], old_opts)
  expect_identical(list.files(tempdir()), old_tmp)
})

test_that("rrh_launch_app is exported as a function", {
  expect_true(is.function(rrh_launch_app))
})
