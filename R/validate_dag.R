#' Compute Topological Execution Order (DAG) for an ETL Specification
#'
#' Analyzes foreign-key dependencies among the target OMOP CDM tables mapped
#' in an `rrh_etl_spec` object and returns a deterministic Kahn topological
#' execution order along with Mermaid and Graphviz DOT representations.
#'
#' @param spec An `rrh_etl_spec` object.
#' @return A list with `execution_order` (character vector), `table_edges`
#'   (data.frame), `has_cycle` (logical), `mermaid` (character scalar), and
#'   `dot` (character scalar).
#' @examples
#' demo <- rrh_demo_spec()
#' dag <- rrh_plan_dag(demo$spec)
#' dag$execution_order
#' @export
rrh_plan_dag <- function(spec) {
  stopifnot(inherits(spec, "rrh_etl_spec"))
  mapped_targets <- unique(vapply(spec$table_mappings, function(tm) tm$target_table, character(1L)))
  if (length(mapped_targets) == 0L) {
    return(list(
      execution_order = character(0),
      table_edges = data.frame(from_table = character(0), to_table = character(0), via_column = character(0), stringsAsFactors = FALSE),
      has_cycle = FALSE,
      mermaid = "flowchart LR\n  empty[\"No mapped tables\"]",
      dot = "digraph rrabbit_etl {\n}"
    ))
  }

  fks <- spec$cdm_schema$foreign_keys
  edges <- fks[fks$table_name %in% mapped_targets & fks$fk_table %in% mapped_targets, , drop = FALSE]
  if (nrow(edges) > 0L) {
    edges_df <- data.frame(
      from_table = edges$fk_table,
      to_table = edges$table_name,
      via_column = edges$column_name,
      stringsAsFactors = FALSE
    )
    edges_df <- edges_df[!duplicated(paste(edges_df$from_table, edges_df$to_table, sep = "|")), , drop = FALSE]
  } else {
    edges_df <- data.frame(from_table = character(0), to_table = character(0), via_column = character(0), stringsAsFactors = FALSE)
  }

  # Standard CDM priority tie-breaker so independent tables execute deterministically
  prio <- c(
    location = 1L, care_site = 2L, provider = 3L, person = 4L,
    visit_occurrence = 5L, visit_detail = 6L, condition_occurrence = 7L,
    drug_exposure = 8L, procedure_occurrence = 9L, device_exposure = 10L,
    measurement = 11L, observation = 12L, note = 13L, death = 14L,
    image_occurrence = 15L, image_feature = 16L, stem_table = 17L,
    payer_plan_period = 18L, cost = 19L, observation_period = 20L,
    condition_era = 21L, drug_era = 22L, cdm_source = 23L
  )
  rank_of <- function(tbls) {
    vapply(tbls, function(t) if (t %in% names(prio)) prio[[t]] else 50L, integer(1L))
  }

  in_deg <- stats::setNames(integer(length(mapped_targets)), mapped_targets)
  for (i in seq_len(nrow(edges_df))) {
    tt <- edges_df$to_table[[i]]
    in_deg[[tt]] <- in_deg[[tt]] + 1L
  }

  order_out <- character(0)
  avail <- names(in_deg)[in_deg == 0L]
  while (length(avail) > 0L) {
    avail <- avail[order(rank_of(avail), avail)]
    cur <- avail[[1L]]
    avail <- avail[-1L]
    order_out <- c(order_out, cur)
    children <- edges_df$to_table[edges_df$from_table == cur]
    for (ch in children) {
      in_deg[[ch]] <- in_deg[[ch]] - 1L
      if (in_deg[[ch]] == 0L) {
        avail <- c(avail, ch)
      }
    }
  }

  has_cycle <- length(order_out) < length(mapped_targets)
  if (has_cycle) {
    rem <- setdiff(mapped_targets, order_out)
    order_out <- c(order_out, rem[order(rank_of(rem), rem)])
  }

  mmd_lines <- "flowchart LR"
  for (tm in spec$table_mappings) {
    mmd_lines <- c(mmd_lines, sprintf("  src_%s[\"%s\"] --> %s[\"%s\"]",
                                      gsub("[^A-Za-z0-9_]", "_", tm$source_table), tm$source_table,
                                      tm$target_table, tm$target_table))
  }
  for (i in seq_len(nrow(edges_df))) {
    mmd_lines <- c(mmd_lines, sprintf("  %s -.->|%s| %s",
                                      edges_df$from_table[[i]], edges_df$via_column[[i]], edges_df$to_table[[i]]))
  }

  dot_lines <- "digraph rrabbit_etl {\n  rankdir=LR;"
  for (i in seq_len(nrow(edges_df))) {
    dot_lines <- c(dot_lines, sprintf("  \"%s\" -> \"%s\" [label=\"%s\"];",
                                      edges_df$from_table[[i]], edges_df$to_table[[i]], edges_df$via_column[[i]]))
  }
  dot_lines <- c(dot_lines, "}")

  list(
    execution_order = order_out,
    table_edges = edges_df,
    has_cycle = has_cycle,
    mermaid = paste(mmd_lines, collapse = "\n"),
    dot = paste(dot_lines, collapse = "\n")
  )
}

#' Validate an ETL Specification (Schema, DAG, Required Fields, and PII Lint)
#'
#' Checks mapped source and target tables/columns against the bundled OMOP CDM
#' schema and source ScanReport metadata, verifies DAG acyclicity, identifies
#' unmapped `NOT NULL` target columns, and flags potential personally
#' identifiable information (PII) columns mapped unhashed into
#' `*_source_value` fields.
#'
#' @param spec An `rrh_etl_spec` object.
#' @param strict_pii Logical; if `TRUE`, unhashed PII mapped to
#'   `*_source_value` is classified as a blocking validation error instead of a
#'   warning. Default `FALSE`.
#' @return A list of class `rrh_validation` with `valid` (logical), `errors`
#'   (data.frame), `warnings` (data.frame), `pii_findings` (data.frame), and
#'   `dag` (output of [rrh_plan_dag()]).
#' @examples
#' demo <- rrh_demo_spec()
#' val <- rrh_validate_spec(demo$spec)
#' val$valid
#' @export
rrh_validate_spec <- function(spec, strict_pii = FALSE) {
  stopifnot(inherits(spec, "rrh_etl_spec"))
  err_list <- list()
  warn_list <- list()
  pii_list <- list()

  add_issue <- function(kind, table_name, field_name, code, message) {
    row <- data.frame(
      table = as.character(table_name %||% ""),
      field = as.character(field_name %||% ""),
      code = as.character(code),
      message = as.character(message),
      stringsAsFactors = FALSE
    )
    if (identical(kind, "error")) {
      err_list[[length(err_list) + 1L]] <<- row
    } else if (identical(kind, "warning")) {
      warn_list[[length(warn_list) + 1L]] <<- row
    } else {
      pii_list[[length(pii_list) + 1L]] <<- row
    }
  }

  dag <- rrh_plan_dag(spec)
  if (isTRUE(dag$has_cycle)) {
    add_issue("error", "", "", "DAG_CYCLE", "Foreign-key dependency graph contains a cycle.")
  }

  cdm_f <- spec$cdm_schema$fields
  src_f <- if (!is.null(spec$source_schema)) spec$source_schema$fields else NULL
  pii_col_regex <- "(^|_)(ssn|nric|fin|passport|mrn|patient_name|first_name|last_name|maiden|drivers|license|email|phone|mobile|address|street)($|_)"
  hash_guard_regex <- "(SHA|MD5|HASH|HMAC|REDACT|MASK|'REDACTED'|NULL)"

  if (length(spec$table_mappings) == 0L) {
    add_issue("warning", "", "", "NO_MAPPINGS", "Specification contains no table mappings.")
  }

  for (tm in spec$table_mappings) {
    st <- tm$source_table
    tt <- tm$target_table
    if (!(tt %in% cdm_f$table_name)) {
      add_issue("error", tt, "", "UNKNOWN_TARGET_TABLE",
                sprintf("Target table '%s' is not defined in CDM schema '%s'.", tt, spec$cdm_version))
      next
    }
    if (!is.null(src_f) && nrow(spec$source_schema$tables) > 0L && !(st %in% spec$source_schema$tables$table_name)) {
      add_issue("error", st, "", "UNKNOWN_SOURCE_TABLE",
                sprintf("Source table '%s' was not found in attached source_schema.", st))
    }

    req_cols <- cdm_f$column_name[cdm_f$table_name == tt & cdm_f$is_required]
    valid_tgt_cols <- cdm_f$column_name[cdm_f$table_name == tt]
    mapped_tgt_cols <- names(tm$field_mappings %||% list())

    missing_req <- setdiff(req_cols, mapped_tgt_cols)
    for (mr in missing_req) {
      add_issue("error", tt, mr, "MISSING_REQUIRED_FIELD",
                sprintf("Required NOT NULL column '%s.%s' is unmapped (from '%s').", tt, mr, st))
    }

    for (fm in tm$field_mappings) {
      tf <- fm$target_field
      sf <- fm$source_field %||% ""
      expr <- fm$sql_expr %||% ""
      if (!(tf %in% valid_tgt_cols)) {
        add_issue("error", tt, tf, "UNKNOWN_TARGET_FIELD",
                  sprintf("Target field '%s.%s' is not part of CDM '%s'.", tt, tf, spec$cdm_version))
      }
      if (!is.null(src_f) && nzchar(sf) && (st %in% src_f$table_name)) {
        s_cols <- src_f$column_name[src_f$table_name == st]
        if (!(sf %in% s_cols)) {
          add_issue("error", st, sf, "UNKNOWN_SOURCE_FIELD",
                    sprintf("Source column '%s.%s' does not exist in ScanReport metadata.", st, sf))
        }
      }
      # PII leak lint into *_source_value columns
      if (grepl("_source_value$", tf) || tf %in% c("address_1", "address_2", "npi", "dea")) {
        if ((grepl(pii_col_regex, tolower(sf)) || grepl(pii_col_regex, tolower(expr))) &&
            !grepl(hash_guard_regex, toupper(expr))) {
          msg <- sprintf("Potential unhashed PII column '%s.%s' mapped to '%s.%s'. Hash or redact before export.",
                         st, if (nzchar(sf)) sf else expr, tt, tf)
          add_issue("pii", tt, tf, "PII_IN_SOURCE_VALUE", msg)
          add_issue(if (isTRUE(strict_pii)) "error" else "warning", tt, tf, "PII_IN_SOURCE_VALUE", msg)
        }
      }
    }
  }

  empty_df <- data.frame(table = character(0), field = character(0), code = character(0), message = character(0), stringsAsFactors = FALSE)
  errs <- if (length(err_list) > 0L) do.call(rbind, err_list) else empty_df
  warns <- if (length(warn_list) > 0L) do.call(rbind, warn_list) else empty_df
  piis <- if (length(pii_list) > 0L) do.call(rbind, pii_list) else empty_df

  structure(
    list(
      valid = nrow(errs) == 0L,
      errors = errs,
      warnings = warns,
      pii_findings = piis,
      dag = dag
    ),
    class = "rrh_validation"
  )
}
