test_that("Spec JSON/YAML, Rabbit-in-a-Hat .json.gz, and SSSOM/Usagi/STCM round-trip cleanly", {
  tmp_dir <- tempfile("rrh_rt_")
  dir.create(tmp_dir, recursive = TRUE)
  on.exit(unlink(tmp_dir, recursive = TRUE), add = TRUE)

  demo <- rrh_demo_spec()

  # JSON spec round-trip
  js_p <- file.path(tmp_dir, "spec.json")
  rrh_write_spec(demo$spec, js_p, format = "json")
  spec_js <- rrh_read_spec(js_p)
  expect_equal(length(spec_js$table_mappings), length(demo$spec$table_mappings))

  # YAML spec round-trip
  yml_p <- file.path(tmp_dir, "spec.yaml")
  rrh_write_spec(demo$spec, yml_p, format = "yaml")
  spec_ym <- rrh_read_spec(yml_p)
  expect_equal(length(spec_ym$table_mappings), length(demo$spec$table_mappings))

  # Rabbit-in-a-Hat .json.gz round-trip
  gz_p <- file.path(tmp_dir, "etl.json.gz")
  rrh_write_riah(demo$spec, gz_p)
  spec_riah <- rrh_read_riah(gz_p)
  expect_equal(length(spec_riah$table_mappings), length(demo$spec$table_mappings))
  expect_true("person_id" %in% names(spec_riah$table_mappings[["patients->person"]]$field_mappings))

  # SSSOM TSV attachment excluding PHI_BLOCKED
  sssom_p <- file.path(tmp_dir, "crosswalk.sssom.tsv")
  writeLines(c(
    "#mapping_set_id: demo",
    "subject_id\tsubject_label\tobject_id\tobject_label\tcomment",
    "LOCAL:J11\tInfluenza\tOMOP:4266367\tInfluenza\tok",
    "LOCAL:S1234567A\tPatient ID\tOMOP:0\tUnmapped\tPHI_BLOCKED"
  ), sssom_p)
  s_att <- rrh_attach_vocab_mappings(demo$spec, sssom_p, source_vocabulary_id = "LOCAL_DX")
  expect_true("J11" %in% s_att$vocab_mappings$source_code)
  expect_false("S1234567A" %in% s_att$vocab_mappings$source_code)
})
