#' Execute an In-Process DuckDB Dry-Run with Pre-Flight Data Quality Audit
#'
#' Compiles an `rrh_etl_spec` into DuckDB SQL, loads source tables (either from
#' a named list of R data frames or directly from a directory of CSV, TSV, or
#' Parquet files) and optional `SOURCE_TO_CONCEPT_MAP` vocabulary crosswalks into
#' an isolated ephemeral DuckDB session, executes the ETL + derived era
#' queries, and computes a pre-flight data quality summary (row counts,
#' required `NOT NULL` violations, unmapped `concept_id = 0` rates, and
#' foreign-key orphan checks).
#'
#' @param spec An `rrh_etl_spec` object.
#' @param source_data A named list of data frames or a directory path containing
#'   `.csv`, `.tsv`, or `.parquet` source files.
#' @param stcm Optional `SOURCE_TO_CONCEPT_MAP` data.frame (overrides
#'   `spec$vocab_mappings` when supplied).
#' @param concept Optional OMOP `concept` vocabulary data.frame containing at
#'   least `concept_id` and `domain_id`. When supplied, enables `fkDomain`
#'   routing (when `route_by_domain = TRUE`) and reports `fk_domain_violations`
#'   in `dq_checks`. Default `NULL`.
#' @param run_eras Logical; generate derived `observation_period`,
#'   `condition_era`, `drug_era`, and `cdm_source` tables. Default `TRUE`.
#' @param route_by_domain Logical; route mapped events to the OMOP table
#'   matching `concept.domain_id`. Requires `concept` to be provided. Default
#'   `FALSE`.
#' @param keep_tables Logical; return populated OMOP CDM data frames inside
#'   `result$tables` (set `FALSE` on huge tables if only counts/DQ are needed).
#'   Default `TRUE`.
#' @param threads Optional DuckDB thread count (automatically capped at `2`
#'   during R CMD check).
#' @return An object of class `rrh_dry_run` containing `table_counts`,
#'   `dq_checks`, `dq_summary`, `compiled_sql`, and `tables`.
#' @examples
#' demo <- rrh_demo_spec()
#' dr <- rrh_dry_run(demo$spec, demo$source_data, stcm = demo$stcm)
#' print(dr)
#' @export
rrh_dry_run <- function(
  spec,
  source_data,
  stcm = NULL,
  concept = NULL,
  run_eras = TRUE,
  route_by_domain = FALSE,
  keep_tables = TRUE,
  threads = NULL
) {
  stopifnot(inherits(spec, "rrh_etl_spec"))
  con <- .open_duckdb_rrh(dbdir = ":memory:", read_only = FALSE, threads = threads)
  on.exit(.close_duckdb_rrh(con), add = TRUE)

  if (is.character(source_data) && length(source_data) == 1L && dir.exists(source_data)) {
    files <- list.files(source_data, pattern = "\\.(csv|tsv|parquet)$", ignore.case = TRUE, full.names = TRUE)
    if (length(files) == 0L) stop("No CSV/TSV/Parquet files found in directory: ", source_data, call. = FALSE)
    for (fp in files) {
      tbl <- tools::file_path_sans_ext(basename(fp))
      ext <- tolower(tools::file_ext(fp))
      norm_p <- normalizePath(fp, winslash = "/", mustWork = TRUE)
      norm_esc <- gsub("'", "''", norm_p)
      if (identical(ext, "parquet")) {
        DBI::dbExecute(con, sprintf("CREATE OR REPLACE VIEW %s AS SELECT * FROM read_parquet('%s');",
                                    .quote_ident(tbl, "duckdb"), norm_esc))
      } else {
        DBI::dbExecute(con, sprintf("CREATE OR REPLACE VIEW %s AS SELECT * FROM read_csv_auto('%s', all_varchar=TRUE);",
                                    .quote_ident(tbl, "duckdb"), norm_esc))
      }
    }
  } else if (is.list(source_data) && length(source_data) > 0L) {
    for (tn in names(source_data)) {
      df <- as.data.frame(source_data[[tn]], stringsAsFactors = FALSE)
      DBI::dbWriteTable(con, tn, df, overwrite = TRUE)
    }
  } else {
    stop("source_data must be a non-empty list of data frames or an existing directory.", call. = FALSE)
  }

  stcm_use <- if (!is.null(stcm)) {
    as.data.frame(stcm, stringsAsFactors = FALSE)
  } else if (is.data.frame(spec$vocab_mappings) && nrow(spec$vocab_mappings) > 0L) {
    spec$vocab_mappings
  } else {
    data.frame(
      source_code = character(0),
      source_vocabulary_id = character(0),
      target_concept_id = integer(0),
      target_vocabulary_id = character(0),
      stringsAsFactors = FALSE
    )
  }
  DBI::dbWriteTable(con, "stcm", stcm_use, overwrite = TRUE)

  has_concept <- FALSE
  if (!is.null(concept)) {
    if (!is.data.frame(concept) || !all(c("concept_id", "domain_id") %in% names(concept))) {
      stop("`concept` must be a data.frame with at least `concept_id` and `domain_id` columns.", call. = FALSE)
    }
    DBI::dbWriteTable(con, "concept", as.data.frame(concept, stringsAsFactors = FALSE), overwrite = TRUE)
    has_concept <- TRUE
  }
  if (isTRUE(route_by_domain) && !has_concept) {
    stop("`concept` data.frame must be provided when `route_by_domain = TRUE`.", call. = FALSE)
  }

  compiled <- rrh_compile_sql(
    spec,
    dialect = "duckdb",
    include_ddl = TRUE,
    include_eras = run_eras,
    route_by_domain = route_by_domain,
    qualify_schemas = FALSE
  )
  for (stmt in c(compiled$ddl, compiled$dml, compiled$domain_routing, compiled$eras)) {
    DBI::dbExecute(con, stmt)
  }

  routable_tbls <- c("condition_occurrence", "drug_exposure", "procedure_occurrence", "measurement", "observation")
  spec_targets <- vapply(spec$table_mappings, function(tm) tm$target_table, character(1L))
  cdm_tables_built <- DBI::dbListTables(con)
  target_candidates <- unique(c(
    spec_targets,
    if (isTRUE(route_by_domain) && any(routable_tbls %in% spec_targets)) routable_tbls else character(0),
    if (isTRUE(run_eras)) c("observation_period", "condition_era", "drug_era", "cdm_source") else character(0)
  ))
  pop_tbls <- intersect(target_candidates, cdm_tables_built)

  cdm_f <- spec$cdm_schema$fields
  count_rows <- vector("list", length(pop_tbls))
  dq_rows <- vector("list", length(pop_tbls))
  out_tables <- list()

  for (i in seq_along(pop_tbls)) {
    tt <- pop_tbls[[i]]
    qt <- .quote_ident(tt, "duckdb")
    n_r <- as.integer(DBI::dbGetQuery(con, sprintf("SELECT CAST(COUNT(*) AS INTEGER) AS n FROM %s;", qt))$n[[1L]])
    count_rows[[i]] <- data.frame(table_name = tt, n_rows = n_r, stringsAsFactors = FALSE)

    # Check required NOT NULL violations
    req_cols <- cdm_f$column_name[cdm_f$table_name == tt & cdm_f$is_required]
    null_cnt <- 0L
    if (length(req_cols) > 0L && n_r > 0L) {
      null_pred <- paste(sprintf("%s IS NULL", .quote_ident(req_cols, "duckdb")), collapse = " OR ")
      null_cnt <- as.integer(DBI::dbGetQuery(con, sprintf("SELECT CAST(COUNT(*) AS INTEGER) AS n FROM %s WHERE %s;", qt, null_pred))$n[[1L]])
    }

    # Unmapped standard concept rate for main domain *_concept_id column
    main_cids <- setdiff(
      cdm_f$column_name[cdm_f$table_name == tt & grepl("_concept_id$", cdm_f$column_name) & cdm_f$is_required],
      cdm_f$column_name[cdm_f$table_name == tt & grepl("_type_concept_id$", cdm_f$column_name)]
    )
    unmapped_cnt <- 0L
    if (length(main_cids) > 0L && n_r > 0L) {
      mc <- .quote_ident(main_cids[[1L]], "duckdb")
      unmapped_cnt <- as.integer(DBI::dbGetQuery(con, sprintf("SELECT CAST(COUNT(*) AS INTEGER) AS n FROM %s WHERE COALESCE(%s, 0) = 0;", qt, mc))$n[[1L]])
    }

    # FK orphan check for person_id when person table exists
    orphan_cnt <- 0L
    has_person_col <- "person_id" %in% cdm_f$column_name[cdm_f$table_name == tt]
    if (!identical(tt, "person") && has_person_col && ("person" %in% pop_tbls) && n_r > 0L) {
      orphan_cnt <- as.integer(DBI::dbGetQuery(con, sprintf(
        "SELECT CAST(COUNT(*) AS INTEGER) AS n FROM %s t LEFT JOIN \"person\" p ON t.person_id = p.person_id WHERE t.person_id IS NOT NULL AND p.person_id IS NULL;",
        qt
      ))$n[[1L]])
    }

    # fkDomain check when concept table is loaded
    fk_dom_cnt <- 0L
    expected_dom_map <- c(
      condition_occurrence = "Condition",
      drug_exposure = "Drug",
      procedure_occurrence = "Procedure",
      measurement = "Measurement",
      observation = "Observation"
    )
    if (isTRUE(has_concept) && (tt %in% names(expected_dom_map)) && length(main_cids) > 0L && n_r > 0L) {
      mc <- .quote_ident(main_cids[[1L]], "duckdb")
      exp_d <- expected_dom_map[[tt]]
      fk_dom_cnt <- as.integer(DBI::dbGetQuery(con, sprintf(
        "SELECT CAST(COUNT(*) AS INTEGER) AS n FROM %s t INNER JOIN \"concept\" c ON t.%s = c.concept_id WHERE t.%s > 0 AND c.domain_id <> '%s';",
        qt, mc, mc, exp_d
      ))$n[[1L]])
    }

    dq_rows[[i]] <- data.frame(
      table_name = tt,
      n_rows = n_r,
      null_violations = null_cnt,
      unmapped_concepts = unmapped_cnt,
      pct_unmapped = if (n_r > 0L) round(100.0 * unmapped_cnt / n_r, 2) else 0.0,
      orphan_count = orphan_cnt,
      fk_domain_violations = fk_dom_cnt,
      stringsAsFactors = FALSE
    )

    if (isTRUE(keep_tables)) {
      out_tables[[tt]] <- DBI::dbReadTable(con, tt)
    }
  }

  counts_df <- if (length(count_rows)) do.call(rbind, count_rows) else data.frame(table_name = character(0), n_rows = integer(0), stringsAsFactors = FALSE)
  dq_df <- if (length(dq_rows)) do.call(rbind, dq_rows) else data.frame(table_name = character(0), n_rows = integer(0), null_violations = integer(0), unmapped_concepts = integer(0), pct_unmapped = numeric(0), orphan_count = integer(0), fk_domain_violations = integer(0), stringsAsFactors = FALSE)

  structure(
    list(
      table_counts = counts_df,
      dq_checks = dq_df,
      dq_summary = list(
        passed = (sum(dq_df$null_violations) == 0L && sum(dq_df$orphan_count) == 0L && sum(dq_df$fk_domain_violations) == 0L),
        total_rows = sum(counts_df$n_rows),
        total_null_violations = sum(dq_df$null_violations),
        total_orphans = sum(dq_df$orphan_count),
        total_fk_domain_violations = sum(dq_df$fk_domain_violations)
      ),
      compiled_sql = compiled,
      tables = out_tables
    ),
    class = "rrh_dry_run"
  )
}
