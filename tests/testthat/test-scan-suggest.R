test_that("rrh_read_scan_report reads JSON codebooks and fallback XLSX workbooks cleanly", {
  tmp_dir <- tempfile("rrh_scan_")
  dir.create(tmp_dir, recursive = TRUE)
  on.exit(unlink(tmp_dir, recursive = TRUE), add = TRUE)

  demo <- rrh_demo_spec()
  js_path <- file.path(tmp_dir, "codebook.json")
  jsonlite::write_json(
    list(
      source_name = "demo_json",
      tables = demo$spec$source_schema$tables,
      fields = demo$spec$source_schema$fields
    ),
    js_path, auto_unbox = TRUE
  )
  src_js <- rrh_read_scan_report(js_path)
  expect_identical(src_js$source_name, "demo_json")
  expect_true("patients" %in% src_js$tables$table_name)

  # Build a minimal valid OpenXML workbook to test the pure-R fallback XLSX parser
  xl_dir <- file.path(tmp_dir, "xl_build")
  dir.create(file.path(xl_dir, "_rels"), recursive = TRUE)
  dir.create(file.path(xl_dir, "xl", "_rels"), recursive = TRUE)
  dir.create(file.path(xl_dir, "xl", "worksheets"), recursive = TRUE)

  writeLines(
    '<?xml version="1.0" encoding="UTF-8"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/><Override PartName="/xl/worksheets/sheet2.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/></Types>',
    file.path(xl_dir, "[Content_Types].xml")
  )
  writeLines(
    '<?xml version="1.0" encoding="UTF-8"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>',
    file.path(xl_dir, "_rels", ".rels")
  )
  writeLines(
    '<?xml version="1.0" encoding="UTF-8"?><workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="Field Overview" sheetId="1" r:id="rId1"/><sheet name="Table Overview" sheetId="2" r:id="rId2"/></sheets></workbook>',
    file.path(xl_dir, "xl", "workbook.xml")
  )
  writeLines(
    '<?xml version="1.0" encoding="UTF-8"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet2.xml"/></Relationships>',
    file.path(xl_dir, "xl", "_rels", "workbook.xml.rels")
  )
  writeLines(
    '<?xml version="1.0" encoding="UTF-8"?><worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData><row r="1"><c r="A1" t="inlineStr"><is><t>Table</t></is></c><c r="B1" t="inlineStr"><is><t>Field</t></is></c><c r="C1" t="inlineStr"><is><t>Type</t></is></c></row><row r="2"><c r="A2" t="inlineStr"><is><t>patients</t></is></c><c r="B2" t="inlineStr"><is><t>patient_id</t></is></c><c r="C2" t="inlineStr"><is><t>VARCHAR</t></is></c></row><row r="3"><c r="A3" t="inlineStr"><is><t>patients</t></is></c><c r="B3" t="inlineStr"><is><t>gender_code</t></is></c><c r="C3" t="inlineStr"><is><t>VARCHAR</t></is></c></row><row r="4"><c r="A4" t="inlineStr"><is><t>patients</t></is></c><c r="B4" t="inlineStr"><is><t>birth_date</t></is></c><c r="C4" t="inlineStr"><is><t>DATE</t></is></c></row></sheetData></worksheet>',
    file.path(xl_dir, "xl", "worksheets", "sheet1.xml")
  )
  writeLines(
    '<?xml version="1.0" encoding="UTF-8"?><worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData><row r="1"><c r="A1" t="inlineStr"><is><t>Table</t></is></c><c r="B1" t="inlineStr"><is><t>N rows</t></is></c></row><row r="2"><c r="A2" t="inlineStr"><is><t>patients</t></is></c><c r="B2"><v>42</v></c></row></sheetData></worksheet>',
    file.path(xl_dir, "xl", "worksheets", "sheet2.xml")
  )

  xlsx_path <- file.path(tmp_dir, "ScanReport.xlsx")
  if (nzchar(Sys.which("zip"))) {
    old_wd <- getwd()
    on.exit(setwd(old_wd), add = TRUE)
    setwd(xl_dir)
    utils::zip(xlsx_path, files = list.files(".", recursive = TRUE, all.files = TRUE), flags = "-rq")
    setwd(old_wd)

    sheets_fb <- rrabbit:::.rrh_xlsx_read_sheets_fallback(xlsx_path)
    expect_true("Field Overview" %in% names(sheets_fb))
    expect_equal(nrow(sheets_fb[["Field Overview"]]), 3L)

    src_xl <- rrh_read_scan_report(xlsx_path)
    expect_equal(as.integer(src_xl$tables$row_count[[1L]]), 42L)
  }

  sug <- rrh_suggest_mappings(demo$source_data, include_mi_cdm = TRUE)
  expect_s3_class(sug, "rrh_etl_spec")
  expect_true("patients->person" %in% names(sug$table_mappings))
  expect_true("imaging_studies->image_occurrence" %in% names(sug$table_mappings))
})
