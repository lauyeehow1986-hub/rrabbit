#' Create a New Declarative OMOP ETL Specification
#'
#' Initializes an empty `rrh_etl_spec` object targeting a specified OMOP CDM
#' version (or custom CSV schema) and optionally attaches source database
#' metadata from [rrh_read_scan_report()].
#'
#' @param name Character scalar naming the ETL project.
#' @param cdm_version Target CDM version (`"5.4"`, `"5.3"`, `"mi_cdm"`,
#'   `"stem"`, or `"custom"`). Default `"5.4"`.
#' @param source_schema Optional `rrh_source_schema` object or named list of data
#'   frames.
#' @param source_schema_name SQL schema/database name for source staging tables.
#'   Default `"staging_clean"`.
#' @param cdm_schema_name SQL schema name for target OMOP CDM tables. Default
#'   `"omop"`.
#' @param custom_csv Optional custom target schema CSV or data.frame when
#'   `cdm_version = "custom"`.
#' @return An object of class `rrh_etl_spec`.
#' @examples
#' spec <- rrh_new_spec("hospital_etl", cdm_version = "5.4")
#' print(spec)
#' @export
rrh_new_spec <- function(
  name = "omop_etl",
  cdm_version = "5.4",
  source_schema = NULL,
  source_schema_name = "staging_clean",
  cdm_schema_name = "omop",
  custom_csv = NULL
) {
  if (!is.null(source_schema) && is.list(source_schema) && !("tables" %in% names(source_schema))) {
    source_schema <- .rrh_schema_from_data_list(source_schema)
  }
  cdm_obj <- rrh_cdm_schema(cdm_version, custom_csv = custom_csv)
  structure(
    list(
      name = as.character(name),
      cdm_version = cdm_obj$version,
      source_schema_name = as.character(source_schema_name),
      cdm_schema_name = as.character(cdm_schema_name),
      source_schema = source_schema,
      cdm_schema = cdm_obj,
      table_mappings = list(),
      vocab_mappings = list(),
      metadata = list(
        created_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
        tool = "rrabbit 0.1.0"
      )
    ),
    class = "rrh_etl_spec"
  )
}

#' Add or Update a Table-to-Table Mapping
#'
#' Registers a directional mapping from a source table to an OMOP CDM target
#' table in an `rrh_etl_spec` object.
#'
#' @param spec An `rrh_etl_spec` object.
#' @param source_table Source table name.
#' @param target_table Target OMOP CDM table name.
#' @param logic Optional SQL filter or transformation note.
#' @param comment Optional reviewer comment.
#' @param completed Logical; whether a human reviewer approved the mapping.
#' @param source_vocabulary_id Optional `source_vocabulary_id` in attached
#'   `SOURCE_TO_CONCEPT_MAP` data for automatic concept lookup join.
#' @param stcm_join_column Optional source column joined to `stcm.source_code`.
#' @param where Optional SQL `WHERE` predicate applied to source table alias
#'   `src`.
#' @return Updated `rrh_etl_spec` object.
#' @examples
#' spec <- rrh_new_spec("demo")
#' spec <- rrh_add_table_mapping(spec, "patients", "person", completed = TRUE)
#' print(spec)
#' @export
rrh_add_table_mapping <- function(
  spec,
  source_table,
  target_table,
  logic = "",
  comment = "",
  completed = FALSE,
  source_vocabulary_id = "",
  stcm_join_column = "",
  where = ""
) {
  stopifnot(inherits(spec, "rrh_etl_spec"))
  key <- paste0(source_table, "->", target_table)
  existing <- spec$table_mappings[[key]] %||% list(field_mappings = list())
  spec$table_mappings[[key]] <- list(
    source_table = as.character(source_table),
    target_table = as.character(target_table),
    logic = as.character(logic %||% ""),
    comment = as.character(comment %||% ""),
    completed = isTRUE(completed),
    source_vocabulary_id = as.character(source_vocabulary_id %||% ""),
    stcm_join_column = as.character(stcm_join_column %||% ""),
    where = as.character(where %||% ""),
    field_mappings = existing$field_mappings %||% list()
  )
  spec
}

#' Add or Update a Field-to-Field Mapping
#'
#' Attaches a source-column to OMOP target-column rule (with an explicit SQL
#' transformation expression, logic note, and completion flag) inside an
#' existing table mapping (creating the table mapping automatically if needed).
#'
#' @param spec An `rrh_etl_spec` object.
#' @param source_table Source table name.
#' @param target_table Target OMOP CDM table name.
#' @param source_field Source column name (use `""` for constants such as
#'   concept type IDs).
#' @param target_field Target OMOP CDM column name.
#' @param sql_expr SQL expression referencing source alias `src` (or `stcm`
#'   when crosswalks are attached). Defaults to `src.<source_field>` when NULL.
#' @param logic Optional transformation description.
#' @param comment Optional reviewer comment.
#' @param completed Logical; whether this field mapping has been reviewed.
#' @return Updated `rrh_etl_spec` object.
#' @examples
#' spec <- rrh_new_spec("demo") |>
#'   rrh_add_table_mapping("patients", "person") |>
#'   rrh_add_field_mapping(
#'     "patients", "person", "patient_id", "person_id",
#'     "CAST(src.patient_id AS BIGINT)"
#'   )
#' print(spec)
#' @export
rrh_add_field_mapping <- function(
  spec,
  source_table,
  target_table,
  source_field,
  target_field,
  sql_expr = NULL,
  logic = "",
  comment = "",
  completed = TRUE
) {
  stopifnot(inherits(spec, "rrh_etl_spec"))
  key <- paste0(source_table, "->", target_table)
  if (is.null(spec$table_mappings[[key]])) {
    spec <- rrh_add_table_mapping(spec, source_table, target_table)
  }
  sf <- as.character(source_field %||% "")
  tf <- as.character(target_field)
  if (is.null(sql_expr) || !nzchar(sql_expr)) {
    sql_expr <- if (nzchar(sf)) paste0("src.", sf) else "NULL"
  }
  spec$table_mappings[[key]]$field_mappings[[tf]] <- list(
    source_field = sf,
    target_field = tf,
    sql_expr = as.character(sql_expr),
    logic = as.character(logic %||% ""),
    comment = as.character(comment %||% ""),
    completed = isTRUE(completed)
  )
  spec
}

#' Attach Vocabulary Mappings (SSSOM TSV, OMOP STCM CSV, or Usagi CSV)
#'
#' Imports terminology crosswalks generated by `rusagi`, OHDSI Usagi, or custom
#' SSSOM TSV pipelines into `spec$vocab_mappings` so SQL compilation and DuckDB
#' dry-runs resolve `stcm.target_concept_id` cleanly.
#'
#' @param spec An `rrh_etl_spec` object.
#' @param path Path to a `.sssom.tsv`, `.csv` STCM/Usagi file, or a data.frame.
#' @param source_vocabulary_id Optional fallback `source_vocabulary_id` label.
#' @param approved_only Logical; when reading SSSOM or Usagi files, exclude rows
#'   marked `UNAPPROVED`/`REJECTED` or `PHI_BLOCKED`. Default `TRUE`.
#' @return Updated `rrh_etl_spec` object.
#' @examples
#' demo <- rrh_demo_spec()
#' spec <- rrh_attach_vocab_mappings(rrh_new_spec("demo"), demo$stcm)
#' print(spec)
#' @export
rrh_attach_vocab_mappings <- function(
  spec,
  path,
  source_vocabulary_id = "LOCAL_CODEBOOK",
  approved_only = TRUE
) {
  stopifnot(inherits(spec, "rrh_etl_spec"))
  df <- if (is.data.frame(path)) {
    path
  } else if (is.character(path) && file.exists(path)) {
    raw_lines <- readLines(path, warn = FALSE, encoding = "UTF-8")
    keep_lines <- raw_lines[!grepl("^#", raw_lines)]
    if (length(keep_lines) == 0L) stop("Empty vocabulary mapping file: ", path, call. = FALSE)
    sep <- if (grepl("\t", keep_lines[[1L]], fixed = TRUE)) "\t" else ","
    utils::read.table(text = paste(keep_lines, collapse = "\n"), sep = sep, header = TRUE,
                      stringsAsFactors = FALSE, quote = '"', fill = TRUE, check.names = FALSE)
  } else {
    stop("path must be an existing file path or data.frame.", call. = FALSE)
  }

  nms <- names(df)
  if ("subject_id" %in% nms && "object_id" %in% nms) {
    # SSSOM TSV
    if (isTRUE(approved_only) && ("mapping_justification" %in% nms || "comment" %in% nms)) {
      bad_phi <- if ("comment" %in% nms) grepl("PHI_BLOCKED", df$comment, fixed = TRUE) else rep(FALSE, nrow(df))
      df <- df[!bad_phi, , drop = FALSE]
    }
    sc <- sub("^[^:]+:", "", as.character(df$subject_id))
    sv <- if ("subject_source" %in% nms) as.character(df$subject_source) else rep(source_vocabulary_id, nrow(df))
    tc <- suppressWarnings(as.integer(sub("^[^:]+:", "", as.character(df$object_id))))
    tv <- rep("OMOP", nrow(df))
  } else if ("sourceCode" %in% nms && "conceptId" %in% nms) {
    # 17-column Usagi CSV
    if (isTRUE(approved_only) && ("mappingStatus" %in% nms)) {
      df <- df[toupper(df$mappingStatus) %in% c("APPROVED", "AUTO_MAPPED", "SEMI_APPROVED"), , drop = FALSE]
    }
    sc <- as.character(df$sourceCode)
    sv <- rep(source_vocabulary_id, nrow(df))
    tc <- suppressWarnings(as.integer(df$conceptId))
    tv <- if ("vocabularyId" %in% nms) as.character(df$vocabularyId) else rep("OMOP", nrow(df))
  } else if ("source_code" %in% nms && "target_concept_id" %in% nms) {
    # OMOP STCM
    sc <- as.character(df$source_code)
    sv <- if ("source_vocabulary_id" %in% nms) as.character(df$source_vocabulary_id) else rep(source_vocabulary_id, nrow(df))
    tc <- suppressWarnings(as.integer(df$target_concept_id))
    tv <- if ("target_vocabulary_id" %in% nms) as.character(df$target_vocabulary_id) else rep("OMOP", nrow(df))
  } else {
    stop("Unrecognized vocabulary crosswalk columns.", call. = FALSE)
  }

  stcm_norm <- data.frame(
    source_code = sc,
    source_vocabulary_id = sv,
    target_concept_id = ifelse(is.na(tc), 0L, tc),
    target_vocabulary_id = tv,
    stringsAsFactors = FALSE
  )
  stcm_norm <- stcm_norm[nzchar(stcm_norm$source_code) & !grepl("PHI_BLOCKED", stcm_norm$source_code, fixed = TRUE), , drop = FALSE]

  cur <- if (is.data.frame(spec$vocab_mappings)) spec$vocab_mappings else data.frame()
  spec$vocab_mappings <- unique(rbind(cur, stcm_norm))
  rownames(spec$vocab_mappings) <- NULL
  spec
}

#' Write or Read Declarative JSON/YAML ETL Specifications
#'
#' Serializes an `rrh_etl_spec` to JSON or YAML (also importing `templates/`
#' `table_mappings` JSON files directly).
#'
#' @param spec An `rrh_etl_spec` object (for [rrh_write_spec()]).
#' @param path File path ending in `.json`, `.yaml`, or `.yml`.
#' @param format Output format (`"auto"`, `"json"`, or `"yaml"`).
#' @return For [rrh_write_spec()], invisibly returns `path`; for
#'   [rrh_read_spec()], returns an `rrh_etl_spec` object.
#' @examples
#' demo <- rrh_demo_spec()
#' tmp <- tempfile(fileext = ".json")
#' rrh_write_spec(demo$spec, tmp)
#' spec2 <- rrh_read_spec(tmp)
#' unlink(tmp)
#' @export
rrh_write_spec <- function(spec, path, format = c("auto", "json", "yaml")) {
  stopifnot(inherits(spec, "rrh_etl_spec"))
  format <- match.arg(format)
  if (identical(format, "auto")) {
    ext <- tolower(tools::file_ext(path))
    format <- if (ext %in% c("yaml", "yml")) "yaml" else "json"
  }

  payload <- list(
    name = spec$name,
    cdm_version = spec$cdm_version,
    source_schema = spec$source_schema_name,
    cdm_schema = spec$cdm_schema_name,
    table_mappings = lapply(unname(spec$table_mappings), function(tm) {
      cols <- stats::setNames(
        lapply(tm$field_mappings, function(fm) fm$sql_expr),
        vapply(tm$field_mappings, function(fm) fm$target_field, character(1L))
      )
      list(
        target_table = tm$target_table,
        source_table = tm$source_table,
        logic = tm$logic,
        comment = tm$comment,
        completed = tm$completed,
        source_vocabulary_id = tm$source_vocabulary_id,
        stcm_join_column = tm$stcm_join_column,
        where = tm$where,
        columns = cols,
        field_details = unname(tm$field_mappings)
      )
    }),
    vocab_mappings = if (is.data.frame(spec$vocab_mappings) && nrow(spec$vocab_mappings) > 0L) spec$vocab_mappings else list(),
    source_tables = if (!is.null(spec$source_schema)) spec$source_schema$tables else list(),
    source_fields = if (!is.null(spec$source_schema)) spec$source_schema$fields else list()
  )

  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  if (identical(format, "yaml")) {
    if (requireNamespace("yaml", quietly = TRUE)) {
      writeLines(yaml::as.yaml(payload), path, useBytes = FALSE)
    } else {
      # Valid YAML 1.2 superset fallback without external deps
      writeLines(jsonlite::toJSON(payload, auto_unbox = TRUE, pretty = TRUE), path, useBytes = FALSE)
    }
  } else {
    jsonlite::write_json(payload, path, auto_unbox = TRUE, pretty = TRUE)
  }
  invisible(path)
}

#' @rdname rrh_write_spec
#' @export
rrh_read_spec <- function(path) {
  if (!is.character(path) || length(path) != 1L || !file.exists(path)) {
    stop("Specification file not found: ", path, call. = FALSE)
  }
  ext <- tolower(tools::file_ext(path))
  js <- if (ext %in% c("yaml", "yml") && requireNamespace("yaml", quietly = TRUE)) {
    yaml::yaml.load_file(path)
  } else {
    jsonlite::read_json(path, simplifyVector = FALSE)
  }

  src_sch <- NULL
  if (!is.null(js$source_tables) && length(js$source_tables) > 0L && !is.null(js$source_fields)) {
    t_df <- jsonlite::fromJSON(jsonlite::toJSON(js$source_tables, auto_unbox = TRUE))
    f_df <- jsonlite::fromJSON(jsonlite::toJSON(js$source_fields, auto_unbox = TRUE))
    if (is.data.frame(t_df) && is.data.frame(f_df)) {
      src_sch <- list(source_name = js$name %||% "imported", tables = t_df, fields = f_df)
    }
  }

  spec <- rrh_new_spec(
    name = js$name %||% tools::file_path_sans_ext(basename(path)),
    cdm_version = js$cdm_version %||% "5.4",
    source_schema = src_sch,
    source_schema_name = js$source_schema %||% "staging_clean",
    cdm_schema_name = js$cdm_schema %||% "omop"
  )

  if (!is.null(js$table_mappings)) {
    for (tm in js$table_mappings) {
      spec <- rrh_add_table_mapping(
        spec,
        source_table = tm$source_table,
        target_table = tm$target_table,
        logic = tm$logic %||% "",
        comment = tm$comment %||% "",
        completed = isTRUE(tm$completed),
        source_vocabulary_id = tm$source_vocabulary_id %||% "",
        stcm_join_column = tm$stcm_join_column %||% "",
        where = tm$where %||% ""
      )
      if (!is.null(tm$field_details) && length(tm$field_details) > 0L) {
        for (fd in tm$field_details) {
          spec <- rrh_add_field_mapping(
            spec,
            source_table = tm$source_table,
            target_table = tm$target_table,
            source_field = fd$source_field %||% "",
            target_field = fd$target_field,
            sql_expr = fd$sql_expr %||% "",
            logic = fd$logic %||% "",
            comment = fd$comment %||% "",
            completed = isTRUE(fd$completed)
          )
        }
      } else if (!is.null(tm$columns)) {
        for (tf in names(tm$columns)) {
          expr <- as.character(tm$columns[[tf]])
          m <- regexpr("src\\.([A-Za-z0-9_]+)", expr, perl = TRUE)
          sf <- if (m > 0L) sub("^src\\.", "", regmatches(expr, m)) else ""
          spec <- rrh_add_field_mapping(
            spec,
            source_table = tm$source_table,
            target_table = tm$target_table,
            source_field = sf,
            target_field = tf,
            sql_expr = expr,
            completed = TRUE
          )
        }
      }
    }
  }

  if (!is.null(js$vocab_mappings) && length(js$vocab_mappings) > 0L) {
    vm_df <- jsonlite::fromJSON(jsonlite::toJSON(js$vocab_mappings, auto_unbox = TRUE))
    if (is.data.frame(vm_df)) spec <- rrh_attach_vocab_mappings(spec, vm_df)
  }

  spec
}
