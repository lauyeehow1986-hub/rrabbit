test_that("rrh_cdm_schema supports 5.4, 5.3, mi_cdm, stem, and custom CSV", {
  s54 <- rrh_cdm_schema("5.4")
  expect_s3_class(s54, "rrh_cdm_schema")
  expect_true(all(c("person", "visit_occurrence", "condition_occurrence",
                    "drug_exposure", "image_occurrence", "stem_table") %in% s54$tables$table_name))
  expect_true("admitted_from_concept_id" %in% s54$fields$column_name[s54$fields$table_name == "visit_occurrence"])

  s53 <- rrh_cdm_schema("5.3", include_mi_cdm = FALSE, include_stem = FALSE)
  expect_true("admitting_source_concept_id" %in% s53$fields$column_name[s53$fields$table_name == "visit_occurrence"])
  expect_false("image_occurrence" %in% s53$tables$table_name)

  smi <- rrh_cdm_schema("mi_cdm")
  expect_true(all(c("image_occurrence", "image_feature") %in% smi$tables$table_name))

  sst <- rrh_cdm_schema("stem")
  expect_true("stem_table" %in% sst$tables$table_name)

  custom_df <- data.frame(
    table_name = c("custom_enc", "custom_enc"),
    column_name = c("enc_id", "person_id"),
    data_type = c("BIGINT", "BIGINT"),
    is_required = c(TRUE, TRUE),
    stringsAsFactors = FALSE
  )
  sc <- rrh_cdm_schema("custom", custom_csv = custom_df)
  expect_identical(sc$version, "custom")
  expect_identical(sc$tables$table_name, "custom_enc")
})
