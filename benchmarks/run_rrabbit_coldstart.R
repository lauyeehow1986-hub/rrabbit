args <- commandArgs(trailingOnly = TRUE)
scan_xlsx <- if (length(args) >= 1L) args[[1L]] else file.path("benchmarks", "ScanReport.xlsx")
out_r <- if (length(args) >= 2L) args[[2L]] else file.path("benchmarks", "out_r")

dir.create(out_r, recursive = TRUE, showWarnings = FALSE)
library(rrabbit)
t0 <- proc.time()[["elapsed"]]
src <- rrh_read_scan_report(scan_xlsx)
sug <- rrh_suggest_mappings(src, cdm_version = "5.4", include_mi_cdm = TRUE)
rrh_write_riah(sug, file.path(out_r, "r_etl_cold.json.gz"))
rrh_write_etl_doc(sug, file.path(out_r, "r_doc_cold.html"), format = "html")
rrh_write_etl_doc(sug, file.path(out_r, "r_doc_cold.md"), format = "md")
rrh_write_etl_doc(sug, file.path(out_r, "r_doc_cold.rtf"), format = "rtf")
rrh_compile_sql(sug, dialect = "duckdb", path = file.path(out_r, "r_sql_cold.sql"))
t1 <- proc.time()[["elapsed"]]
cat(sprintf("rrabbit_coldstart_in_script_sec=%.4f\n", t1 - t0))
