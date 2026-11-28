.rrh_map_dtype <- function(dtype, dialect = "duckdb") {
  dt <- toupper(trimws(as.character(dtype %||% "VARCHAR(255)")))
  if (identical(dialect, "bigquery")) {
    if (grepl("BIGINT|INT", dt)) return("INT64")
    if (grepl("DOUBLE|FLOAT|NUMERIC", dt)) return("FLOAT64")
    if (grepl("TIMESTAMP|DATETIME", dt)) return("TIMESTAMP")
    if (identical(dt, "DATE")) return("DATE")
    return("STRING")
  }
  if (identical(dialect, "spark")) {
    if (grepl("BIGINT", dt)) return("BIGINT")
    if (grepl("INT", dt)) return("INT")
    if (grepl("DOUBLE|FLOAT", dt)) return("DOUBLE")
    if (grepl("VARCHAR", dt)) return("STRING")
    return(dt)
  }
  if (identical(dialect, "sqlserver")) {
    if (identical(dt, "DOUBLE")) return("FLOAT")
    if (identical(dt, "TIMESTAMP")) return("DATETIME2")
    return(dt)
  }
  if (identical(dialect, "postgresql")) {
    if (identical(dt, "DOUBLE")) return("DOUBLE PRECISION")
    return(dt)
  }
  if (identical(dialect, "sqlite")) {
    if (grepl("BIGINT|INT", dt)) return("INTEGER")
    if (grepl("DOUBLE|FLOAT|NUMERIC", dt)) return("REAL")
    return("TEXT")
  }
  dt
}

.rrh_rewrite_expr_dialect <- function(expr, dialect = "duckdb") {
  out <- as.character(expr)
  if (identical(dialect, "sqlserver")) {
    out <- gsub("EXTRACT\\(YEAR FROM ([^)]+)\\)", "YEAR(\\1)", out)
    out <- gsub("EXTRACT\\(MONTH FROM ([^)]+)\\)", "MONTH(\\1)", out)
    out <- gsub("EXTRACT\\(DAY FROM ([^)]+)\\)", "DAY(\\1)", out)
    out <- gsub("AS DOUBLE\\b", "AS FLOAT", out)
  } else if (identical(dialect, "bigquery")) {
    out <- gsub("AS BIGINT\\b", "AS INT64", out)
    out <- gsub("AS INTEGER\\b", "AS INT64", out)
    out <- gsub("AS DOUBLE\\b", "AS FLOAT64", out)
    out <- gsub("AS VARCHAR\\b", "AS STRING", out)
  } else if (identical(dialect, "sqlite")) {
    out <- gsub("EXTRACT\\(YEAR FROM CAST\\(([^ )]+) AS DATE\\)\\)", "CAST(strftime('%Y', \\1) AS INTEGER)", out)
    out <- gsub("EXTRACT\\(MONTH FROM CAST\\(([^ )]+) AS DATE\\)\\)", "CAST(strftime('%m', \\1) AS INTEGER)", out)
    out <- gsub("EXTRACT\\(DAY FROM CAST\\(([^ )]+) AS DATE\\)\\)", "CAST(strftime('%d', \\1) AS INTEGER)", out)
    out <- gsub("AS BIGINT\\b", "AS INTEGER", out)
    out <- gsub("AS VARCHAR\\b", "AS TEXT", out)
  }
  out
}

.rrh_domain_routing_stmts <- function(cdm_schema_name, dialect, tbl_ref, mapped_targets) {
  routable <- c("condition_occurrence", "drug_exposure", "procedure_occurrence", "measurement", "observation")
  if (!any(routable %in% mapped_targets)) {
    return(character(0))
  }
  c_ref <- tbl_ref(cdm_schema_name, "concept")
  obs_ref <- tbl_ref(cdm_schema_name, "observation")
  cond_ref <- tbl_ref(cdm_schema_name, "condition_occurrence")
  proc_ref <- tbl_ref(cdm_schema_name, "procedure_occurrence")
  meas_ref <- tbl_ref(cdm_schema_name, "measurement")
  stmts <- character(0)

  if ("condition_occurrence" %in% mapped_targets) {
    stmts <- c(
      stmts,
      sprintf(
        "INSERT INTO %s (observation_id, person_id, observation_concept_id, observation_date, observation_datetime, observation_type_concept_id, provider_id, visit_occurrence_id, visit_detail_id, observation_source_value, observation_source_concept_id)\nSELECT COALESCE((SELECT MAX(observation_id) FROM %s), 0) + ROW_NUMBER() OVER (ORDER BY src.condition_occurrence_id), src.person_id, src.condition_concept_id, src.condition_start_date, src.condition_start_datetime, src.condition_type_concept_id, src.provider_id, src.visit_occurrence_id, src.visit_detail_id, src.condition_source_value, src.condition_source_concept_id\nFROM %s AS src\nINNER JOIN %s AS c ON src.condition_concept_id = c.concept_id\nWHERE c.domain_id = 'Observation';",
        obs_ref, obs_ref, cond_ref, c_ref
      ),
      sprintf(
        "DELETE FROM %s\nWHERE condition_concept_id IN (SELECT concept_id FROM %s WHERE domain_id = 'Observation');",
        cond_ref, c_ref
      )
    )
  }

  if ("measurement" %in% mapped_targets) {
    stmts <- c(
      stmts,
      sprintf(
        "INSERT INTO %s (observation_id, person_id, observation_concept_id, observation_date, observation_datetime, observation_type_concept_id, value_as_number, value_as_concept_id, unit_concept_id, provider_id, visit_occurrence_id, visit_detail_id, observation_source_value, observation_source_concept_id, unit_source_value, value_source_value)\nSELECT COALESCE((SELECT MAX(observation_id) FROM %s), 0) + ROW_NUMBER() OVER (ORDER BY src.measurement_id), src.person_id, src.measurement_concept_id, src.measurement_date, src.measurement_datetime, src.measurement_type_concept_id, src.value_as_number, src.value_as_concept_id, src.unit_concept_id, src.provider_id, src.visit_occurrence_id, src.visit_detail_id, src.measurement_source_value, src.measurement_source_concept_id, src.unit_source_value, src.value_source_value\nFROM %s AS src\nINNER JOIN %s AS c ON src.measurement_concept_id = c.concept_id\nWHERE c.domain_id = 'Observation';",
        obs_ref, obs_ref, meas_ref, c_ref
      ),
      sprintf(
        "INSERT INTO %s (procedure_occurrence_id, person_id, procedure_concept_id, procedure_date, procedure_datetime, procedure_type_concept_id, provider_id, visit_occurrence_id, visit_detail_id, procedure_source_value, procedure_source_concept_id)\nSELECT COALESCE((SELECT MAX(procedure_occurrence_id) FROM %s), 0) + ROW_NUMBER() OVER (ORDER BY src.measurement_id), src.person_id, src.measurement_concept_id, src.measurement_date, src.measurement_datetime, src.measurement_type_concept_id, src.provider_id, src.visit_occurrence_id, src.visit_detail_id, src.measurement_source_value, src.measurement_source_concept_id\nFROM %s AS src\nINNER JOIN %s AS c ON src.measurement_concept_id = c.concept_id\nWHERE c.domain_id = 'Procedure';",
        proc_ref, proc_ref, meas_ref, c_ref
      ),
      sprintf(
        "DELETE FROM %s\nWHERE measurement_concept_id IN (SELECT concept_id FROM %s WHERE domain_id IN ('Observation', 'Procedure'));",
        meas_ref, c_ref
      )
    )
  }

  if ("procedure_occurrence" %in% mapped_targets) {
    stmts <- c(
      stmts,
      sprintf(
        "INSERT INTO %s (measurement_id, person_id, measurement_concept_id, measurement_date, measurement_datetime, measurement_type_concept_id, provider_id, visit_occurrence_id, visit_detail_id, measurement_source_value, measurement_source_concept_id)\nSELECT COALESCE((SELECT MAX(measurement_id) FROM %s), 0) + ROW_NUMBER() OVER (ORDER BY src.procedure_occurrence_id), src.person_id, src.procedure_concept_id, src.procedure_date, src.procedure_datetime, src.procedure_type_concept_id, src.provider_id, src.visit_occurrence_id, src.visit_detail_id, src.procedure_source_value, src.procedure_source_concept_id\nFROM %s AS src\nINNER JOIN %s AS c ON src.procedure_concept_id = c.concept_id\nWHERE c.domain_id = 'Measurement';",
        meas_ref, meas_ref, proc_ref, c_ref
      ),
      sprintf(
        "INSERT INTO %s (condition_occurrence_id, person_id, condition_concept_id, condition_start_date, condition_start_datetime, condition_type_concept_id, provider_id, visit_occurrence_id, visit_detail_id, condition_source_value, condition_source_concept_id)\nSELECT COALESCE((SELECT MAX(condition_occurrence_id) FROM %s), 0) + ROW_NUMBER() OVER (ORDER BY src.procedure_occurrence_id), src.person_id, src.procedure_concept_id, src.procedure_date, src.procedure_datetime, src.procedure_type_concept_id, src.provider_id, src.visit_occurrence_id, src.visit_detail_id, src.procedure_source_value, src.procedure_source_concept_id\nFROM %s AS src\nINNER JOIN %s AS c ON src.procedure_concept_id = c.concept_id\nWHERE c.domain_id = 'Condition';",
        cond_ref, cond_ref, proc_ref, c_ref
      ),
      sprintf(
        "INSERT INTO %s (observation_id, person_id, observation_concept_id, observation_date, observation_datetime, observation_type_concept_id, provider_id, visit_occurrence_id, visit_detail_id, observation_source_value, observation_source_concept_id)\nSELECT COALESCE((SELECT MAX(observation_id) FROM %s), 0) + ROW_NUMBER() OVER (ORDER BY src.procedure_occurrence_id), src.person_id, src.procedure_concept_id, src.procedure_date, src.procedure_datetime, src.procedure_type_concept_id, src.provider_id, src.visit_occurrence_id, src.visit_detail_id, src.procedure_source_value, src.procedure_source_concept_id\nFROM %s AS src\nINNER JOIN %s AS c ON src.procedure_concept_id = c.concept_id\nWHERE c.domain_id = 'Observation';",
        obs_ref, obs_ref, proc_ref, c_ref
      ),
      sprintf(
        "DELETE FROM %s\nWHERE procedure_concept_id IN (SELECT concept_id FROM %s WHERE domain_id IN ('Measurement', 'Condition', 'Observation'));",
        proc_ref, c_ref
      )
    )
  }

  stmts
}

#' Compile an OMOP ETL Specification into Multi-Dialect Executable SQL
#'
#' Translates an `rrh_etl_spec` into topologically ordered Data Definition
#' Language (DDL), `INSERT INTO ... SELECT ...` transformation statements, and
#' optional derived `observation_period`, `condition_era`, `drug_era`, and
#' `cdm_source` tables without requiring Java or `SqlRender`.
#'
#' @param spec An `rrh_etl_spec` object.
#' @param dialect Target SQL dialect: `"duckdb"`, `"postgresql"`, `"sqlserver"`,
#'   `"bigquery"`, `"spark"`, or `"sqlite"`. Default `"duckdb"`.
#' @param include_ddl Logical; emit `CREATE TABLE IF NOT EXISTS` statements
#'   before `INSERT` statements. Default `TRUE`.
#' @param include_eras Logical; emit SQL building `observation_period`,
#'   `condition_era`, `drug_era`, and `cdm_source` when upstream clinical tables
#'   are mapped. Default `TRUE`.
#' @param qualify_schemas Logical; qualify table names with
#'   `spec$source_schema_name` and `spec$cdm_schema_name`. Default `FALSE`.
#' @param route_by_domain Logical; emit post-load `fkDomain` routing SQL that
#'   moves mapped events to the OMOP table matching `concept.domain_id` (e.g.,
#'   SNOMED Observation/Measurement/Condition codes appearing in a procedures
#'   extract). Requires a `concept` table in the target CDM schema. Default
#'   `FALSE`.
#' @param path Optional file path to write the compiled SQL script.
#' @return A list with `dialect`, `ddl` (character vector), `dml` (character
#'   vector), `domain_routing` (character vector), `eras` (character vector),
#'   and `sql` (combined script string).
#' @examples
#' demo <- rrh_demo_spec()
#' pg <- rrh_compile_sql(demo$spec, dialect = "postgresql")
#' cat_len <- nchar(pg$sql)
#' cat_len > 0
#' @export
rrh_compile_sql <- function(
  spec,
  dialect = c("duckdb", "postgresql", "sqlserver", "bigquery", "spark", "sqlite"),
  include_ddl = TRUE,
  include_eras = TRUE,
  qualify_schemas = FALSE,
  route_by_domain = FALSE,
  path = NULL
) {
  stopifnot(inherits(spec, "rrh_etl_spec"))
  dialect <- match.arg(dialect)
  dag <- rrh_plan_dag(spec)
  cdm_f <- spec$cdm_schema$fields

  tbl_ref <- function(sch, tbl) {
    qt <- .quote_ident(tbl, dialect)
    if (isTRUE(qualify_schemas) && nzchar(sch)) {
      paste0(.quote_ident(sch, dialect), ".", qt)
    } else {
      qt
    }
  }

  ddl_stmts <- character(0)
  dml_stmts <- character(0)
  routing_stmts <- character(0)
  era_stmts <- character(0)

  routable_tbls <- c("condition_occurrence", "drug_exposure", "procedure_occurrence", "measurement", "observation")
  mapped_targets <- dag$execution_order
  if (isTRUE(route_by_domain) && any(routable_tbls %in% mapped_targets)) {
    mapped_targets <- unique(c(mapped_targets, routable_tbls))
  }
  if (isTRUE(include_eras)) {
    if (("person" %in% mapped_targets) && !("observation_period" %in% mapped_targets)) {
      mapped_targets <- unique(c(mapped_targets, "observation_period"))
    }
    if (("condition_occurrence" %in% mapped_targets) && !("condition_era" %in% mapped_targets)) {
      mapped_targets <- unique(c(mapped_targets, "condition_era"))
    }
    if (("drug_exposure" %in% mapped_targets) && !("drug_era" %in% mapped_targets)) {
      mapped_targets <- unique(c(mapped_targets, "drug_era"))
    }
    if (!("cdm_source" %in% mapped_targets)) {
      mapped_targets <- unique(c(mapped_targets, "cdm_source"))
    }
  }

  if (isTRUE(include_ddl)) {
    for (tt in mapped_targets) {
      sub_f <- cdm_f[cdm_f$table_name == tt, , drop = FALSE]
      if (nrow(sub_f) == 0L) next
      col_defs <- vapply(seq_len(nrow(sub_f)), function(i) {
        sprintf("  %s %s", .quote_ident(sub_f$column_name[[i]], dialect),
                .rrh_map_dtype(sub_f$data_type[[i]], dialect))
      }, character(1L))
      create_hdr <- if (identical(dialect, "sqlserver")) {
        sprintf("IF OBJECT_ID('%s', 'U') IS NULL CREATE TABLE %s", tt, tbl_ref(spec$cdm_schema_name, tt))
      } else {
        sprintf("CREATE TABLE IF NOT EXISTS %s", tbl_ref(spec$cdm_schema_name, tt))
      }
      ddl_stmts <- c(ddl_stmts, sprintf("%s (\n%s\n);", create_hdr, paste(col_defs, collapse = ",\n")))
    }
  }

  for (tt in dag$execution_order) {
    matches <- Filter(function(tm) identical(tm$target_table, tt), spec$table_mappings)
    for (tm in matches) {
      fms <- tm$field_mappings %||% list()
      if (length(fms) == 0L) next
      tgt_cols <- vapply(fms, function(fm) .quote_ident(fm$target_field, dialect), character(1L))
      exprs <- vapply(fms, function(fm) {
        ex <- .rrh_rewrite_expr_dialect(fm$sql_expr %||% "NULL", dialect)
        sprintf("%s AS %s", ex, .quote_ident(fm$target_field, dialect))
      }, character(1L))

      join_sql <- ""
      needs_stcm <- (nzchar(tm$stcm_join_column) && nzchar(tm$source_vocabulary_id)) ||
        any(grepl("\\bstcm\\.", vapply(fms, function(x) x$sql_expr %||% "", character(1L))))
      if (isTRUE(needs_stcm)) {
        jcol <- tm$stcm_join_column
        if (!nzchar(jcol)) {
          stcm_fms <- Filter(function(x) grepl("\\bstcm\\.", x$sql_expr %||% "") && nzchar(x$source_field %||% ""), fms)
          jcol <- if (length(stcm_fms) > 0L) stcm_fms[[1L]]$source_field else "code"
        }
        sv_id <- if (nzchar(tm$source_vocabulary_id)) tm$source_vocabulary_id else "LOCAL_CODEBOOK"
        sv_esc <- gsub("'", "''", sv_id)
        join_sql <- sprintf(
          "\nLEFT JOIN %s AS stcm\n  ON CAST(src.%s AS %s) = CAST(stcm.source_code AS %s)\n  AND stcm.source_vocabulary_id = '%s'",
          tbl_ref(spec$cdm_schema_name, "stcm"),
          .quote_ident(jcol, dialect),
          if (dialect %in% c("bigquery", "spark")) "STRING" else if (identical(dialect, "sqlite")) "TEXT" else "VARCHAR",
          if (dialect %in% c("bigquery", "spark")) "STRING" else if (identical(dialect, "sqlite")) "TEXT" else "VARCHAR",
          sv_esc
        )
      }

      where_sql <- if (nzchar(tm$where)) sprintf("\nWHERE %s", tm$where) else ""
      stmt <- sprintf(
        "INSERT INTO %s (%s)\nSELECT\n  %s\nFROM %s AS src%s%s;",
        tbl_ref(spec$cdm_schema_name, tt),
        paste(tgt_cols, collapse = ", "),
        paste(exprs, collapse = ",\n  "),
        tbl_ref(spec$source_schema_name, tm$source_table),
        join_sql,
        where_sql
      )
      dml_stmts <- c(dml_stmts, stmt)
    }
  }

  if (isTRUE(route_by_domain)) {
    routing_stmts <- .rrh_domain_routing_stmts(spec$cdm_schema_name, dialect, tbl_ref, mapped_targets)
  }

  if (isTRUE(include_eras)) {
    # Derived observation_period from clinical event min/max dates per person
    event_unions <- character(0)
    if ("visit_occurrence" %in% mapped_targets) {
      event_unions <- c(event_unions, sprintf("SELECT person_id, visit_start_date AS d1, COALESCE(visit_end_date, visit_start_date) AS d2 FROM %s", tbl_ref(spec$cdm_schema_name, "visit_occurrence")))
    }
    if ("condition_occurrence" %in% mapped_targets) {
      event_unions <- c(event_unions, sprintf("SELECT person_id, condition_start_date AS d1, COALESCE(condition_end_date, condition_start_date) AS d2 FROM %s", tbl_ref(spec$cdm_schema_name, "condition_occurrence")))
    }
    if ("drug_exposure" %in% mapped_targets) {
      event_unions <- c(event_unions, sprintf("SELECT person_id, drug_exposure_start_date AS d1, COALESCE(drug_exposure_end_date, drug_exposure_start_date) AS d2 FROM %s", tbl_ref(spec$cdm_schema_name, "drug_exposure")))
    }
    if ("procedure_occurrence" %in% mapped_targets) {
      event_unions <- c(event_unions, sprintf("SELECT person_id, procedure_date AS d1, COALESCE(procedure_end_date, procedure_date) AS d2 FROM %s", tbl_ref(spec$cdm_schema_name, "procedure_occurrence")))
    }
    if ("measurement" %in% mapped_targets) {
      event_unions <- c(event_unions, sprintf("SELECT person_id, measurement_date AS d1, measurement_date AS d2 FROM %s", tbl_ref(spec$cdm_schema_name, "measurement")))
    }
    if ("observation" %in% mapped_targets) {
      event_unions <- c(event_unions, sprintf("SELECT person_id, observation_date AS d1, observation_date AS d2 FROM %s", tbl_ref(spec$cdm_schema_name, "observation")))
    }
    if (("person" %in% dag$execution_order) && length(event_unions) > 0L && !("observation_period" %in% dag$execution_order)) {
      era_stmts <- c(era_stmts, sprintf(
        "INSERT INTO %s (observation_period_id, person_id, observation_period_start_date, observation_period_end_date, period_type_concept_id)\nSELECT ROW_NUMBER() OVER (ORDER BY person_id), person_id, MIN(d1), MAX(d2), 32817\nFROM (\n  %s\n) AS obs_span\nGROUP BY person_id;",
        tbl_ref(spec$cdm_schema_name, "observation_period"),
        paste(event_unions, collapse = "\n  UNION ALL\n  ")
      ))
    }
    if ("condition_occurrence" %in% mapped_targets && !("condition_era" %in% dag$execution_order)) {
      era_stmts <- c(era_stmts, sprintf(
        "INSERT INTO %s (condition_era_id, person_id, condition_concept_id, condition_era_start_date, condition_era_end_date, condition_occurrence_count)\nSELECT ROW_NUMBER() OVER (ORDER BY person_id, condition_concept_id), person_id, condition_concept_id, MIN(condition_start_date), MAX(COALESCE(condition_end_date, condition_start_date)), CAST(COUNT(*) AS INTEGER)\nFROM %s\nWHERE condition_concept_id > 0\nGROUP BY person_id, condition_concept_id;",
        tbl_ref(spec$cdm_schema_name, "condition_era"),
        tbl_ref(spec$cdm_schema_name, "condition_occurrence")
      ))
    }
    if ("drug_exposure" %in% mapped_targets && !("drug_era" %in% dag$execution_order)) {
      era_stmts <- c(era_stmts, sprintf(
        "INSERT INTO %s (drug_era_id, person_id, drug_concept_id, drug_era_start_date, drug_era_end_date, drug_exposure_count, gap_days)\nSELECT ROW_NUMBER() OVER (ORDER BY person_id, drug_concept_id), person_id, drug_concept_id, MIN(drug_exposure_start_date), MAX(COALESCE(drug_exposure_end_date, drug_exposure_start_date)), CAST(COUNT(*) AS INTEGER), 0\nFROM %s\nWHERE drug_concept_id > 0\nGROUP BY person_id, drug_concept_id;",
        tbl_ref(spec$cdm_schema_name, "drug_era"),
        tbl_ref(spec$cdm_schema_name, "drug_exposure")
      ))
    }
    today_iso <- format(Sys.Date(), "%Y-%m-%d")
    era_stmts <- c(era_stmts, sprintf(
      "INSERT INTO %s (cdm_source_name, cdm_source_abbreviation, cdm_holder, source_description, cdm_etl_reference, source_release_date, cdm_release_date, cdm_version, cdm_version_concept_id, vocabulary_version)\nSELECT '%s', 'RRABBIT', 'OHDSI Pure-R Toolchain', 'Compiled by rrabbit 0.2.0', 'https://github.com/lauyeehow1986-hub/rrabbit', CAST('%s' AS DATE), CAST('%s' AS DATE), '%s', 756265, 'v5.0';",
      tbl_ref(spec$cdm_schema_name, "cdm_source"),
      gsub("'", "''", spec$name %||% "omop_etl"),
      today_iso,
      today_iso,
      gsub("'", "''", paste0("v", spec$cdm_version %||% "5.4"))
    ))
  }

  all_stmts <- c(ddl_stmts, dml_stmts, routing_stmts, era_stmts)
  sql_text <- paste(c(
    sprintf("-- Compiled by rrabbit 0.2.0 (dialect: %s | CDM %s)", dialect, spec$cdm_version),
    sprintf("-- DAG execution order: %s", paste(dag$execution_order, collapse = " -> ")),
    "",
    all_stmts
  ), collapse = "\n\n")

  if (!is.null(path)) {
    dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
    writeLines(sql_text, path, useBytes = FALSE)
  }

  list(
    dialect = dialect,
    ddl = ddl_stmts,
    dml = dml_stmts,
    domain_routing = routing_stmts,
    eras = era_stmts,
    sql = sql_text
  )
}

#' Compile an ETL Specification into a Pure-R Pipeline Script (`dplyr` / `DBI`)
#'
#' Generates standalone R transformation code executing compiled ETL steps
#' against any DBI/DuckDB connection without external Java tooling.
#'
#' @param spec An `rrh_etl_spec` object.
#' @param path Optional output `.R` file path.
#' @return Character scalar containing the generated R script.
#' @examples
#' demo <- rrh_demo_spec()
#' code <- rrh_compile_dplyr(demo$spec)
#' nzchar(code)
#' @export
rrh_compile_dplyr <- function(spec, path = NULL) {
  stopifnot(inherits(spec, "rrh_etl_spec"))
  compiled <- rrh_compile_sql(spec, dialect = "duckdb", include_ddl = TRUE, include_eras = TRUE)
  lines <- c(
    sprintf("# Auto-generated OMOP ETL runner for '%s' (CDM %s)", spec$name, spec$cdm_version),
    "run_omop_etl <- function(con, spec_json = NULL) {",
    "  stopifnot(DBI::dbIsValid(con))",
    "  stmts <- c("
  )
  esc <- vapply(c(compiled$ddl, compiled$dml, compiled$eras), function(s) {
    paste0('    "', gsub('"', '\\"', gsub("\n", " ", s, fixed = TRUE), fixed = TRUE), '"')
  }, character(1L))
  lines <- c(lines, paste(esc, collapse = ",\n"), "  )", "  for (s in stmts) DBI::dbExecute(con, s)", "  invisible(TRUE)", "}")
  out <- paste(lines, collapse = "\n")
  if (!is.null(path)) {
    dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
    writeLines(out, path, useBytes = FALSE)
  }
  out
}

#' Generate Reproducible `targets` Pipeline Scaffolding (`_targets.R`)
#'
#' Writes a ready-to-run `targets` workflow directory containing `etl_spec.json`,
#' `etl.sql`, and `_targets.R` connecting `rrabbit` compilation, DuckDB loading,
#' and pre-flight validation.
#'
#' @param spec An `rrh_etl_spec` object.
#' @param out_dir Directory path where pipeline files should be written.
#' @return Invisibly returns `out_dir`.
#' @examples
#' demo <- rrh_demo_spec()
#' out <- tempfile("rrh_targets_")
#' rrh_compile_targets(demo$spec, out)
#' unlink(out, recursive = TRUE)
#' @export
rrh_compile_targets <- function(spec, out_dir) {
  stopifnot(inherits(spec, "rrh_etl_spec"))
  dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
  rrh_write_spec(spec, file.path(out_dir, "etl_spec.json"), format = "json")
  rrh_compile_sql(spec, dialect = "duckdb", path = file.path(out_dir, "etl.sql"))
  targets_code <- paste(c(
    "# Generated by rrabbit 0.1.0",
    "library(targets)",
    "tar_option_set(packages = c('rrabbit', 'DBI', 'duckdb'))",
    "list(",
    "  tar_target(spec_file, 'etl_spec.json', format = 'file'),",
    "  tar_target(spec, rrh_read_spec(spec_file)),",
    "  tar_target(validation, {",
    "    v <- rrh_validate_spec(spec)",
    "    if (!v$valid) stop('Spec validation failed')",
    "    v",
    "  }),",
    "  tar_target(compiled_sql, rrh_compile_sql(spec, dialect = 'duckdb'))",
    ")"
  ), collapse = "\n")
  writeLines(targets_code, file.path(out_dir, "_targets.R"), useBytes = FALSE)
  invisible(out_dir)
}
