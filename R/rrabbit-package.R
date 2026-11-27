#' rrabbit: Privacy-Preserving Declarative OMOP Mapping Workbench
#'
#' Pure-R, zero-Java replacement for OHDSI Rabbit-in-a-Hat supporting OMOP CDM
#' v5.4, v5.3, Medical Imaging CDM (MI-CDM), and Stem Table ETL design,
#' bidirectional Rabbit-in-a-Hat `.json.gz` interoperability, static DAG and
#' PII governance, multi-dialect SQL/`dplyr`/`targets` compilation, ephemeral
#' DuckDB dry-runs with pre-flight data quality checks, offline HTML/Markdown/RTF
#' ETL documentation, and an optional Shiny workbench.
#'
#' @keywords internal
"_PACKAGE"

`%||%` <- function(x, y) {
  if (is.null(x) || length(x) == 0L) y else x
}

.open_duckdb_rrh <- function(dbdir = ":memory:", read_only = FALSE, threads = NULL) {
  cfg <- list()
  if (!is.null(threads) && !is.na(threads)) {
    cfg$threads <- as.character(as.integer(threads))
  } else if (nzchar(Sys.getenv("_R_CHECK_LIMIT_CORES_")) ||
      nzchar(Sys.getenv("_R_CHECK_PACKAGE_NAME_")) ||
      identical(tolower(Sys.getenv("NOT_CRAN")), "false")) {
    cfg$threads <- "2"
  }
  drv <- duckdb::duckdb(dbdir = dbdir, read_only = isTRUE(read_only), config = cfg)
  con <- DBI::dbConnect(drv)
  attr(con, "rrh_drv") <- drv
  con
}

.close_duckdb_rrh <- function(con) {
  if (!is.null(con) && DBI::dbIsValid(con)) {
    DBI::dbDisconnect(con, shutdown = TRUE)
  }
  invisible(NULL)
}

.quote_ident <- function(x, dialect = "duckdb") {
  x <- as.character(x)
  if (identical(dialect, "sqlserver")) {
    return(paste0("[", gsub("\\]", "]]", x), "]"))
  }
  if (dialect %in% c("bigquery", "spark")) {
    return(paste0("`", gsub("`", "", x), "`"))
  }
  paste0('"', gsub('"', '""', x), '"')
}

#' Print an rrabbit CDM schema
#'
#' @param x An `rrh_cdm_schema` object returned by [rrh_cdm_schema()].
#' @param ... Unused additional arguments.
#' @return Invisibly returns `x`.
#' @examples
#' cdm <- rrh_cdm_schema("5.4")
#' print(cdm)
#' @export
print.rrh_cdm_schema <- function(x, ...) {
  n_tbl <- length(unique(x$fields$table_name))
  n_col <- nrow(x$fields)
  message_lines <- c(
    sprintf("<rrh_cdm_schema: CDM %s>", x$version),
    sprintf("  Tables: %d | Fields: %d | FK Edges: %d", n_tbl, n_col, nrow(x$foreign_keys)),
    sprintf("  Sample tables: %s", paste(utils::head(unique(x$fields$table_name), 8L), collapse = ", "))
  )
  writeLines(message_lines)
  invisible(x)
}

#' Print an rrabbit ETL specification
#'
#' @param x An `rrh_etl_spec` object.
#' @param ... Unused additional arguments.
#' @return Invisibly returns `x`.
#' @examples
#' demo <- rrh_demo_spec()
#' print(demo$spec)
#' @export
print.rrh_etl_spec <- function(x, ...) {
  n_tmap <- length(x$table_mappings)
  n_fmap <- sum(vapply(x$table_mappings, function(tm) length(tm$field_mappings %||% list()), integer(1L)))
  n_src <- if (!is.null(x$source_schema)) nrow(x$source_schema$tables) else 0L
  lines <- c(
    sprintf("<rrh_etl_spec: '%s' | target CDM %s>", x$name %||% "unnamed", x$cdm_version %||% "5.4"),
    sprintf("  Source tables known: %d | Table mappings: %d | Field mappings: %d", n_src, n_tmap, n_fmap),
    sprintf("  Vocabulary crosswalks attached: %d", length(x$vocab_mappings %||% list()))
  )
  if (n_tmap > 0L) {
    pairs <- vapply(x$table_mappings, function(tm) sprintf("%s->%s", tm$source_table, tm$target_table), character(1L))
    lines <- c(lines, sprintf("  Links: %s", paste(utils::head(pairs, 6L), collapse = ", ")))
  }
  writeLines(lines)
  invisible(x)
}

#' Summarize an rrabbit ETL specification
#'
#' @param object An `rrh_etl_spec` object.
#' @param ... Unused additional arguments.
#' @return A data.frame summarizing mapped tables, field mapping counts, and
#'   required NOT NULL coverage, returned invisibly.
#' @examples
#' demo <- rrh_demo_spec()
#' summary(demo$spec)
#' @export
summary.rrh_etl_spec <- function(object, ...) {
  val <- rrh_validate_spec(object)
  tbl <- if (length(object$table_mappings) == 0L) {
    data.frame(
      source_table = character(0),
      target_table = character(0),
      field_mappings = integer(0),
      completed = logical(0),
      stringsAsFactors = FALSE
    )
  } else {
    data.frame(
      source_table = vapply(object$table_mappings, function(tm) tm$source_table %||% "", character(1L)),
      target_table = vapply(object$table_mappings, function(tm) tm$target_table %||% "", character(1L)),
      field_mappings = vapply(object$table_mappings, function(tm) length(tm$field_mappings %||% list()), integer(1L)),
      completed = vapply(object$table_mappings, function(tm) isTRUE(tm$completed), logical(1L)),
      stringsAsFactors = FALSE
    )
  }
  writeLines(c(
    sprintf("ETL Specification Summary (%s, CDM %s)", object$name %||% "unnamed", object$cdm_version %||% "5.4"),
    sprintf("  Valid: %s | Errors: %d | Warnings: %d | PII flags: %d",
            val$valid, nrow(val$errors), nrow(val$warnings), nrow(val$pii_findings))
  ))
  if (nrow(tbl) > 0L) {
    fmt_rows <- vapply(seq_len(nrow(tbl)), function(i) {
      sprintf("  %s -> %s (%d fields, completed=%s)",
              tbl$source_table[[i]], tbl$target_table[[i]], tbl$field_mappings[[i]], tbl$completed[[i]])
    }, character(1L))
    writeLines(fmt_rows)
  }
  invisible(tbl)
}

#' Print an rrabbit DuckDB dry-run result
#'
#' @param x An `rrh_dry_run` object returned by [rrh_dry_run()].
#' @param ... Unused additional arguments.
#' @return Invisibly returns `x`.
#' @examples
#' demo <- rrh_demo_spec()
#' dr <- rrh_dry_run(demo$spec, demo$source_data, stcm = demo$stcm)
#' print(dr)
#' @export
print.rrh_dry_run <- function(x, ...) {
  writeLines(c(
    sprintf("<rrh_dry_run: %d target table(s) populated>", nrow(x$table_counts)),
    paste0("  ", utils::capture.output(print(x$table_counts, row.names = FALSE))),
    sprintf("  Pre-flight DQ checks passed: %s (NOT NULL issues: %d | FK orphans: %d)",
            isTRUE(x$dq_summary$passed),
            sum(x$dq_checks$null_violations),
            sum(x$dq_checks$orphan_count))
  ))
  invisible(x)
}
