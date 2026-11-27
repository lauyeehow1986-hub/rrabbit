.rrh_schema_from_data_list <- function(data_list) {
  stopifnot(is.list(data_list), length(data_list) > 0L)
  t_rows <- vector("list", length(data_list))
  f_rows <- vector("list", length(data_list))
  nms <- names(data_list)
  for (i in seq_along(data_list)) {
    tn <- nms[[i]]
    df <- as.data.frame(data_list[[i]], stringsAsFactors = FALSE)
    t_rows[[i]] <- data.frame(
      table_name = tn,
      row_count = nrow(df),
      rows_checked = nrow(df),
      stringsAsFactors = FALSE
    )
    cnms <- names(df)
    tps <- vapply(df, function(col) {
      if (is.integer(col)) return("INTEGER")
      if (is.numeric(col)) return("DOUBLE")
      if (inherits(col, "Date")) return("DATE")
      if (inherits(col, "POSIXt")) return("TIMESTAMP")
      "VARCHAR"
    }, character(1L))
    n_uniq <- vapply(df, function(col) length(unique(col[!is.na(col)])), integer(1L))
    f_empty <- vapply(df, function(col) {
      if (length(col) == 0L) return(1.0)
      mean(is.na(col) | (is.character(col) & !nzchar(trimws(col))))
    }, numeric(1L))
    top_vals <- vapply(df, function(col) {
      v <- as.character(col[!is.na(col)])
      v <- v[nzchar(v)]
      if (length(v) == 0L) return("")
      tab <- sort(table(v), decreasing = TRUE)
      paste(names(utils::head(tab, 5L)), collapse = "; ")
    }, character(1L))
    f_rows[[i]] <- data.frame(
      table_name = rep(tn, length(cnms)),
      column_name = cnms,
      data_type = tps,
      fraction_empty = round(f_empty, 4),
      unique_count = n_uniq,
      max_length = rep(NA_integer_, length(cnms)),
      description = rep("", length(cnms)),
      top_values = top_vals,
      stringsAsFactors = FALSE
    )
  }
  list(
    source_name = "r_data_list",
    tables = do.call(rbind, t_rows),
    fields = do.call(rbind, f_rows)
  )
}

.rrh_col_idx <- function(ref) {
  letters_part <- sub("[0-9]+$", "", ref)
  chars <- utf8ToInt(toupper(letters_part)) - utf8ToInt("A") + 1L
  val <- 0L
  for (c_i in chars) val <- val * 26L + c_i
  val
}

.rrh_xlsx_read_sheets_fallback <- function(path) {
  tmp <- tempfile("rrh_xlsx_")
  dir.create(tmp, recursive = TRUE)
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
  utils::unzip(path, exdir = tmp)

  ss_path <- file.path(tmp, "xl", "sharedStrings.xml")
  shared_strings <- character(0)
  if (file.exists(ss_path)) {
    ss_txt <- paste(readLines(ss_path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
    si_matches <- gregexpr("<si>.*?</si>", ss_txt, perl = TRUE)[[1L]]
    if (length(si_matches) > 0L && si_matches[[1L]] != -1L) {
      si_raw <- regmatches(ss_txt, list(si_matches))[[1L]]
      shared_strings <- vapply(si_raw, function(si) {
        t_m <- gregexpr("<t(?:\\s+[^>]*)?>([^<]*)</t>", si, perl = TRUE)[[1L]]
        if (length(t_m) == 0L || t_m[[1L]] == -1L) return("")
        parts <- regmatches(si, list(t_m))[[1L]]
        cleaned <- sub("^<t[^>]*>", "", sub("</t>$", "", parts))
        paste(cleaned, collapse = "")
      }, character(1L))
      shared_strings <- gsub("&amp;", "&", shared_strings, fixed = TRUE)
      shared_strings <- gsub("&lt;", "<", shared_strings, fixed = TRUE)
      shared_strings <- gsub("&gt;", ">", shared_strings, fixed = TRUE)
      shared_strings <- gsub("&quot;", '"', shared_strings, fixed = TRUE)
    }
  }

  wb_path <- file.path(tmp, "xl", "workbook.xml")
  rels_path <- file.path(tmp, "xl", "_rels", "workbook.xml.rels")
  if (!file.exists(wb_path)) {
    stop("Invalid ScanReport.xlsx: missing xl/workbook.xml", call. = FALSE)
  }
  wb_txt <- paste(readLines(wb_path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  sh_m <- gregexpr("<sheet\\s+[^>]+/>|<sheet\\s+[^>]+></sheet>", wb_txt, perl = TRUE)[[1L]]
  sh_tags <- if (sh_m[[1L]] != -1L) regmatches(wb_txt, list(sh_m))[[1L]] else character(0)

  rels_map <- list()
  if (file.exists(rels_path)) {
    rel_txt <- paste(readLines(rels_path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
    r_m <- gregexpr("<Relationship\\s+[^>]+/?>", rel_txt, perl = TRUE)[[1L]]
    r_tags <- if (r_m[[1L]] != -1L) regmatches(rel_txt, list(r_m))[[1L]] else character(0)
    for (rt in r_tags) {
      rid <- sub('^.*Id="([^"]+)".*$', "\\1", rt)
      tgt <- sub('^.*Target="([^"]+)".*$', "\\1", rt)
      if (nzchar(rid) && nzchar(tgt)) {
        rels_map[[rid]] <- sub("^/?xl/", "", sub("^/", "", tgt))
      }
    }
  }

  parse_sheet_df <- function(sheet_file) {
    if (!file.exists(sheet_file)) return(data.frame())
    txt <- paste(readLines(sheet_file, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
    row_m <- gregexpr("<row\\b[^>]*>.*?</row>", txt, perl = TRUE)[[1L]]
    if (length(row_m) == 0L || row_m[[1L]] == -1L) return(data.frame())
    row_raw <- regmatches(txt, list(row_m))[[1L]]
    parsed_rows <- lapply(row_raw, function(rw) {
      c_m <- gregexpr("<c\\b[^>]*>.*?</c>|<c\\b[^>]*/>", rw, perl = TRUE)[[1L]]
      if (length(c_m) == 0L || c_m[[1L]] == -1L) return(list(cols = integer(0), vals = character(0)))
      c_tags <- regmatches(rw, list(c_m))[[1L]]
      idxs <- integer(length(c_tags))
      vals <- character(length(c_tags))
      for (k in seq_along(c_tags)) {
        ct <- c_tags[[k]]
        ref <- if (grepl('r="[A-Za-z]+[0-9]+"', ct)) sub('^.*r="([A-Za-z]+[0-9]+)".*$', "\\1", ct) else paste0(LETTERS[min(k, 26L)], "1")
        idxs[[k]] <- .rrh_col_idx(ref)
        ctype <- if (grepl('t="[^"]+"', ct)) sub('^.*t="([^"]+)".*$', "\\1", ct) else ""
        if (grepl("<is>.*?</is>", ct, perl = TRUE)) {
          val <- sub('^.*<t(?:\\s+[^>]*)?>([^<]*)</t>.*$', "\\1", ct)
        } else if (grepl("<v>([^<]*)</v>", ct, perl = TRUE)) {
          val <- sub('^.*<v>([^<]*)</v>.*$', "\\1", ct)
          if (identical(ctype, "s") && length(shared_strings) > 0L) {
            si <- suppressWarnings(as.integer(val)) + 1L
            if (!is.na(si) && si >= 1L && si <= length(shared_strings)) {
              val <- shared_strings[[si]]
            }
          }
        } else {
          val <- ""
        }
        val <- gsub("&amp;", "&", val, fixed = TRUE)
        val <- gsub("&lt;", "<", val, fixed = TRUE)
        val <- gsub("&gt;", ">", val, fixed = TRUE)
        vals[[k]] <- val
      }
      list(cols = idxs, vals = vals)
    })
    max_col <- max(vapply(parsed_rows, function(r) if (length(r$cols)) max(r$cols) else 0L, integer(1L)))
    if (max_col == 0L || length(parsed_rows) < 1L) return(data.frame())
    mat <- matrix("", nrow = length(parsed_rows), ncol = max_col)
    for (r_i in seq_along(parsed_rows)) {
      pr <- parsed_rows[[r_i]]
      if (length(pr$cols) > 0L) mat[r_i, pr$cols] <- pr$vals
    }
    hdr <- as.character(mat[1L, ])
    hdr[!nzchar(hdr)] <- paste0("V", which(!nzchar(hdr)))
    if (nrow(mat) == 1L) {
      out <- as.data.frame(matrix(nrow = 0L, ncol = max_col), stringsAsFactors = FALSE)
      names(out) <- hdr
      return(out)
    }
    out <- as.data.frame(mat[-1L, , drop = FALSE], stringsAsFactors = FALSE)
    names(out) <- hdr
    out
  }

  out <- list()
  for (i in seq_along(sh_tags)) {
    st <- sh_tags[[i]]
    nm <- sub('^.*name="([^"]+)".*$', "\\1", st)
    rid <- if (grepl('r:id="([^"]+)"', st)) sub('^.*r:id="([^"]+)".*$', "\\1", st) else ""
    rel_target <- if (nzchar(rid) && rid %in% names(rels_map)) rels_map[[rid]] else sprintf("worksheets/sheet%d.xml", i)
    sh_file <- file.path(tmp, "xl", rel_target)
    out[[nm]] <- parse_sheet_df(sh_file)
  }
  out
}

#' Read a Source ScanReport (Excel or JSON Codebook)
#'
#' Imports source database metadata produced by OHDSI WhiteRabbit
#' (`ScanReport.xlsx`) or `rwhiterabbit` (`ScanReport.xlsx` or Frictionless
#' codebook JSON). Works even when optional `readxl` is unavailable via a
#' built-in pure-R XLSX XML reader.
#'
#' @param path Path to a `ScanReport.xlsx` or `codebook.json` file.
#' @return A normalized `rrh_source_schema` list containing `source_name`,
#'   `tables`, and `fields`.
#' @examples
#' demo <- rrh_demo_spec()
#' tmp <- tempfile(fileext = ".json")
#' jsonlite::write_json(
#'   list(source_name = "demo", tables = demo$spec$source_schema$tables,
#'        fields = demo$spec$source_schema$fields),
#'   tmp, auto_unbox = TRUE
#' )
#' src <- rrh_read_scan_report(tmp)
#' unlink(tmp)
#' @export
rrh_read_scan_report <- function(path) {
  if (!is.character(path) || length(path) != 1L || !file.exists(path)) {
    stop("Scan report file not found: ", path, call. = FALSE)
  }
  ext <- tolower(tools::file_ext(path))
  if (identical(ext, "json")) {
    js <- jsonlite::read_json(path, simplifyVector = TRUE)
    if (!is.null(js$tables) && is.data.frame(js$tables) && !is.null(js$fields) && is.data.frame(js$fields)) {
      t_df <- js$tables
      f_df <- js$fields
      names(t_df) <- tolower(names(t_df))
      names(f_df) <- tolower(names(f_df))
      if (!("table_name" %in% names(t_df)) && ("name" %in% names(t_df))) t_df$table_name <- t_df$name
      if (!("row_count" %in% names(t_df))) t_df$row_count <- NA_integer_
      if (!("rows_checked" %in% names(t_df))) t_df$rows_checked <- t_df$row_count
      if (!("table_name" %in% names(f_df)) && ("table" %in% names(f_df))) f_df$table_name <- f_df$table
      if (!("column_name" %in% names(f_df)) && ("field" %in% names(f_df))) f_df$column_name <- f_df$field
      if (!("data_type" %in% names(f_df)) && ("type" %in% names(f_df))) f_df$data_type <- f_df$type
      if (!("fraction_empty" %in% names(f_df))) f_df$fraction_empty <- NA_real_
      if (!("unique_count" %in% names(f_df))) f_df$unique_count <- NA_integer_
      if (!("max_length" %in% names(f_df))) f_df$max_length <- NA_integer_
      if (!("description" %in% names(f_df))) f_df$description <- ""
      if (!("top_values" %in% names(f_df))) f_df$top_values <- ""
      return(list(
        source_name = js$source_name %||% tools::file_path_sans_ext(basename(path)),
        tables = t_df,
        fields = f_df
      ))
    }
    if (!is.null(js$resources) && is.data.frame(js$resources)) {
      res_df <- js$resources
      t_list <- vector("list", nrow(res_df))
      f_list <- vector("list", nrow(res_df))
      for (i in seq_len(nrow(res_df))) {
        tn <- res_df$name[[i]]
        rc <- if ("row_count" %in% names(res_df)) as.integer(res_df$row_count[[i]]) else NA_integer_
        t_list[[i]] <- data.frame(table_name = tn, row_count = rc, rows_checked = rc, stringsAsFactors = FALSE)
        sch_flds <- res_df$schema$fields[[i]]
        if (is.data.frame(sch_flds) && nrow(sch_flds) > 0L) {
          f_list[[i]] <- data.frame(
            table_name = rep(tn, nrow(sch_flds)),
            column_name = as.character(sch_flds$name),
            data_type = if ("type" %in% names(sch_flds)) toupper(as.character(sch_flds$type)) else "VARCHAR",
            fraction_empty = if ("fraction_empty" %in% names(sch_flds)) as.numeric(sch_flds$fraction_empty) else NA_real_,
            unique_count = if ("n_distinct" %in% names(sch_flds)) as.integer(sch_flds$n_distinct) else NA_integer_,
            max_length = rep(NA_integer_, nrow(sch_flds)),
            description = rep("", nrow(sch_flds)),
            top_values = rep("", nrow(sch_flds)),
            stringsAsFactors = FALSE
          )
        }
      }
      return(list(
        source_name = js$title %||% js$name %||% tools::file_path_sans_ext(basename(path)),
        tables = do.call(rbind, t_list),
        fields = do.call(rbind, f_list)
      ))
    }
    stop("Unrecognized JSON scan report format: ", path, call. = FALSE)
  }

  # Excel ScanReport.xlsx (read only Overview sheets for fast metadata ingestion)
  sheets <- if (requireNamespace("readxl", quietly = TRUE)) {
    sh_names <- readxl::excel_sheets(path)
    sh_low <- tolower(sh_names)
    keep_idx <- which(sh_low %in% c("field overview", "field_overview", "fields",
                                    "table overview", "table_overview", "tables"))
    if (length(keep_idx) == 0L) keep_idx <- seq_along(sh_names)
    res <- lapply(sh_names[keep_idx], function(sn) {
      as.data.frame(readxl::read_excel(path, sheet = sn, .name_repair = "minimal"), stringsAsFactors = FALSE)
    })
    names(res) <- sh_names[keep_idx]
    res
  } else {
    .rrh_xlsx_read_sheets_fallback(path)
  }

  sh_lower <- tolower(names(sheets))
  ov_idx <- which(sh_lower %in% c("field overview", "field_overview", "fields"))
  to_idx <- which(sh_lower %in% c("table overview", "table_overview", "tables"))
  if (length(ov_idx) == 0L) {
    stop("ScanReport.xlsx does not contain a 'Field Overview' sheet.", call. = FALSE)
  }
  ov <- sheets[[ov_idx[[1L]]]]
  names(ov) <- tolower(trimws(names(ov)))
  tbl_col <- intersect(c("table", "table_name", "tablename"), names(ov))[[1L]]
  fld_col <- intersect(c("field", "column_name", "fieldname"), names(ov))[[1L]]
  typ_col <- intersect(c("type", "data_type"), names(ov))
  fe_col <- intersect(c("fraction empty", "fraction_empty"), names(ov))
  nd_col <- intersect(c("n unique values", "unique_count", "n_unique"), names(ov))
  ml_col <- intersect(c("max length", "max_length"), names(ov))
  ov_clean <- ov[!is.na(ov[[tbl_col]]) & nzchar(trimws(as.character(ov[[tbl_col]]))) &
                   !is.na(ov[[fld_col]]) & nzchar(trimws(as.character(ov[[fld_col]]))), , drop = FALSE]
  fields_df <- data.frame(
    table_name = as.character(ov_clean[[tbl_col]]),
    column_name = as.character(ov_clean[[fld_col]]),
    data_type = if (length(typ_col)) toupper(as.character(ov_clean[[typ_col[[1L]]]])) else "VARCHAR",
    fraction_empty = if (length(fe_col)) suppressWarnings(as.numeric(ov_clean[[fe_col[[1L]]]])) else NA_real_,
    unique_count = if (length(nd_col)) suppressWarnings(as.integer(ov_clean[[nd_col[[1L]]]])) else NA_integer_,
    max_length = if (length(ml_col)) suppressWarnings(as.integer(ov_clean[[ml_col[[1L]]]])) else NA_integer_,
    description = if ("description" %in% names(ov_clean)) as.character(ov_clean$description) else "",
    top_values = rep("", nrow(ov_clean)),
    stringsAsFactors = FALSE
  )

  if (length(to_idx) > 0L) {
    to <- sheets[[to_idx[[1L]]]]
    names(to) <- tolower(trimws(names(to)))
    t_col <- intersect(c("table", "table_name"), names(to))[[1L]]
    r_col <- intersect(c("n rows", "row_count", "rows"), names(to))
    rc_col <- intersect(c("n rows checked", "rows_checked"), names(to))
    to_clean <- to[!is.na(to[[t_col]]) & nzchar(trimws(as.character(to[[t_col]]))), , drop = FALSE]
    tables_df <- data.frame(
      table_name = as.character(to_clean[[t_col]]),
      row_count = if (length(r_col)) suppressWarnings(as.integer(to_clean[[r_col[[1L]]]])) else NA_integer_,
      rows_checked = if (length(rc_col)) suppressWarnings(as.integer(to_clean[[rc_col[[1L]]]])) else NA_integer_,
      stringsAsFactors = FALSE
    )
  } else {
    u_tbls <- unique(fields_df$table_name)
    tables_df <- data.frame(table_name = u_tbls, row_count = NA_integer_, rows_checked = NA_integer_, stringsAsFactors = FALSE)
  }

  list(
    source_name = tools::file_path_sans_ext(basename(path)),
    tables = tables_df,
    fields = fields_df
  )
}

#' Deterministically Suggest OMOP CDM Table and Field Mappings
#'
#' Analyzes a source schema (from [rrh_read_scan_report()] or data frames) and
#' returns a populated `rrh_etl_spec` with heuristic table-to-table and
#' field-to-field mappings across OMOP CDM v5.4, v5.3, and optional MI-CDM.
#'
#' @param source_schema An `rrh_source_schema` object (from
#'   [rrh_read_scan_report()]) or a named list of data frames.
#' @param cdm_version Target CDM version (`"5.4"` or `"5.3"`). Default `"5.4"`.
#' @param include_mi_cdm Logical; propose `image_occurrence` mappings for
#'   imaging tables (`imaging_studies`, `dicom`, `radiology`). Default `FALSE`.
#' @param min_score Numeric `[0, 1]` threshold controlling table/field suggestion
#'   sensitivity. Default `0.50`.
#' @param spec_name Optional specification name.
#' @return An `rrh_etl_spec` object containing suggested mappings, marked
#'   `completed = FALSE` for human review.
#' @examples
#' demo <- rrh_demo_spec()
#' sug <- rrh_suggest_mappings(demo$source_data, include_mi_cdm = TRUE)
#' print(sug)
#' @export
rrh_suggest_mappings <- function(
  source_schema,
  cdm_version = c("5.4", "5.3"),
  include_mi_cdm = FALSE,
  min_score = 0.50,
  spec_name = "suggested_omop_etl"
) {
  cdm_version <- match.arg(cdm_version)
  if (is.list(source_schema) && !("tables" %in% names(source_schema))) {
    source_schema <- .rrh_schema_from_data_list(source_schema)
  }
  cdm <- rrh_cdm_schema(cdm_version, include_mi_cdm = include_mi_cdm, include_stem = TRUE)
  spec <- rrh_new_spec(name = spec_name, cdm_version = cdm_version, source_schema = source_schema)

  table_rules <- list(
    list(target = "person", patterns = c("^patient", "^demog", "^person", "^member", "^subject")),
    list(target = "visit_occurrence", patterns = c("^encounter", "^visit", "^admission", "^inpatient", "^outpatient")),
    list(target = "condition_occurrence", patterns = c("^condition", "^diagnos", "^dx", "^problem", "^allergy", "^allergies")),
    list(target = "drug_exposure", patterns = c("^drug", "^medicat", "^prescri", "^rx", "^immuniz", "^vaccin")),
    list(target = "procedure_occurrence", patterns = c("^procedure", "^surgery", "^cpt", "^proc")),
    list(target = "measurement", patterns = c("^measure", "^lab", "^vital", "^observ")),
    list(target = "device_exposure", patterns = c("^device", "^implant")),
    list(target = "payer_plan_period", patterns = c("^payer", "^insur", "^coverage")),
    list(target = "location", patterns = c("^location", "^address")),
    list(target = "provider", patterns = c("^provider", "^clinician", "^physician", "^doctor")),
    list(target = "care_site", patterns = c("^organization", "^care_site", "^hospital", "^clinic", "^facility"))
  )
  if (isTRUE(include_mi_cdm)) {
    table_rules <- c(table_rules, list(
      list(target = "image_occurrence", patterns = c("^imaging", "^dicom", "^radiolog", "^study", "^pacs"))
    ))
  }

  pick_col <- function(cols, pats) {
    cl <- tolower(cols)
    for (p in pats) {
      hit <- which(grepl(p, cl))
      if (length(hit) > 0L) return(cols[[hit[[1L]]]])
    }
    NULL
  }

  src_tables <- as.character(source_schema$tables$table_name)
  for (st in src_tables) {
    st_low <- tolower(st)
    matched_tgt <- NULL
    score <- 0.0
    for (rl in table_rules) {
      if (any(vapply(rl$patterns, function(p) grepl(p, st_low), logical(1L)))) {
        matched_tgt <- rl$target
        score <- 0.85
        break
      }
    }
    if (is.null(matched_tgt) || score < min_score) next

    spec <- rrh_add_table_mapping(
      spec,
      source_table = st,
      target_table = matched_tgt,
      logic = sprintf("Heuristic suggestion (%0.2f confidence) from scan report", score),
      completed = FALSE
    )

    src_cols <- source_schema$fields$column_name[source_schema$fields$table_name == st]
    tgt_cols <- cdm$fields$column_name[cdm$fields$table_name == matched_tgt]

    person_col <- pick_col(src_cols, c("^person_id$", "^patient_id$", "^patient$", "^subject_id$", "^mrn_hash$"))
    if (!is.null(person_col) && ("person_id" %in% tgt_cols)) {
      spec <- rrh_add_field_mapping(spec, st, matched_tgt, person_col, "person_id",
                                    sprintf("CAST(src.%s AS BIGINT)", person_col))
    }

    visit_col <- pick_col(src_cols, c("^visit_occurrence_id$", "^encounter_id$", "^encounter$", "^visit_id$"))
    if (!is.null(visit_col) && ("visit_occurrence_id" %in% tgt_cols)) {
      spec <- rrh_add_field_mapping(spec, st, matched_tgt, visit_col, "visit_occurrence_id",
                                    sprintf("CAST(src.%s AS BIGINT)", visit_col))
    }

    if (identical(matched_tgt, "person")) {
      gcol <- pick_col(src_cols, c("^gender", "^sex"))
      bcol <- pick_col(src_cols, c("^birth_?date$", "^dob$", "^birthdate$"))
      rcol <- pick_col(src_cols, c("^race"))
      ecol <- pick_col(src_cols, c("^ethnic"))
      if (!is.null(gcol)) {
        spec <- rrh_add_field_mapping(spec, st, "person", gcol, "gender_concept_id",
                                      sprintf("CASE WHEN UPPER(CAST(src.%s AS VARCHAR)) IN ('M','MALE') THEN 8507 WHEN UPPER(CAST(src.%s AS VARCHAR)) IN ('F','FEMALE') THEN 8532 ELSE 0 END", gcol, gcol))
        spec <- rrh_add_field_mapping(spec, st, "person", gcol, "gender_source_value", sprintf("src.%s", gcol))
      }
      if (!is.null(bcol)) {
        spec <- rrh_add_field_mapping(spec, st, "person", bcol, "year_of_birth", sprintf("EXTRACT(YEAR FROM CAST(src.%s AS DATE))", bcol))
        spec <- rrh_add_field_mapping(spec, st, "person", bcol, "month_of_birth", sprintf("EXTRACT(MONTH FROM CAST(src.%s AS DATE))", bcol))
        spec <- rrh_add_field_mapping(spec, st, "person", bcol, "day_of_birth", sprintf("EXTRACT(DAY FROM CAST(src.%s AS DATE))", bcol))
      }
      if (!is.null(rcol)) {
        spec <- rrh_add_field_mapping(spec, st, "person", rcol, "race_concept_id", "0")
        spec <- rrh_add_field_mapping(spec, st, "person", rcol, "race_source_value", sprintf("src.%s", rcol))
      } else {
        spec <- rrh_add_field_mapping(spec, st, "person", "", "race_concept_id", "0")
      }
      if (!is.null(ecol)) {
        spec <- rrh_add_field_mapping(spec, st, "person", ecol, "ethnicity_concept_id", "0")
      } else {
        spec <- rrh_add_field_mapping(spec, st, "person", "", "ethnicity_concept_id", "0")
      }
    } else {
      pk_col <- tgt_cols[cdm$fields$is_primary_key[cdm$fields$table_name == matched_tgt]]
      id_src <- pick_col(src_cols, c("^id$", "_id$", "^uid$"))
      if (length(pk_col) > 0L) {
        expr_pk <- if (!is.null(id_src) && grepl("numeric|int", tolower(paste(source_schema$fields$data_type[source_schema$fields$table_name == st & source_schema$fields$column_name == id_src], collapse = "")))) {
          sprintf("CAST(src.%s AS BIGINT)", id_src)
        } else {
          "ROW_NUMBER() OVER ()"
        }
        spec <- rrh_add_field_mapping(spec, st, matched_tgt, id_src %||% "", pk_col[[1L]], expr_pk)
      }

      sd <- pick_col(src_cols, c("^start_?date$", "^start$", "^onset", "_date$", "^date$", "^study_date$"))
      ed <- pick_col(src_cols, c("^end_?date$", "^stop_?date$", "^stop$", "^abatement"))
      cc <- pick_col(src_cols, c("^code$", "_code$", "^modality"))

      if (!is.null(sd)) {
        tgt_sd <- intersect(c("visit_start_date", "condition_start_date", "drug_exposure_start_date",
                              "procedure_date", "measurement_date", "observation_date",
                              "device_exposure_start_date", "image_occurrence_date",
                              "payer_plan_period_start_date"), tgt_cols)
        if (length(tgt_sd) > 0L) {
          spec <- rrh_add_field_mapping(spec, st, matched_tgt, sd, tgt_sd[[1L]], sprintf("CAST(src.%s AS DATE)", sd))
        }
      }
      if (!is.null(ed %||% sd)) {
        tgt_ed <- intersect(c("visit_end_date", "condition_end_date", "drug_exposure_end_date",
                              "device_exposure_end_date", "payer_plan_period_end_date"), tgt_cols)
        if (length(tgt_ed) > 0L) {
          ed_use <- ed %||% sd
          spec <- rrh_add_field_mapping(spec, st, matched_tgt, ed_use, tgt_ed[[1L]], sprintf("CAST(src.%s AS DATE)", ed_use))
        }
      }
      if (!is.null(cc)) {
        tgt_sv <- tgt_cols[grepl("_source_value$", tgt_cols)]
        tgt_cid <- setdiff(tgt_cols[grepl("_concept_id$", tgt_cols)],
                           c(tgt_cols[grepl("_type_concept_id$", tgt_cols)], "person_id"))
        if (length(tgt_sv) > 0L) {
          spec <- rrh_add_field_mapping(spec, st, matched_tgt, cc, tgt_sv[[1L]], sprintf("CAST(src.%s AS VARCHAR)", cc))
        }
        if (length(tgt_cid) > 0L) {
          spec <- rrh_add_field_mapping(spec, st, matched_tgt, cc, tgt_cid[[1L]], "COALESCE(stcm.target_concept_id, 0)")
        }
      }
      type_cid <- tgt_cols[grepl("_type_concept_id$", tgt_cols)]
      if (length(type_cid) > 0L) {
        spec <- rrh_add_field_mapping(spec, st, matched_tgt, "", type_cid[[1L]], "32817")
      }
      if (identical(matched_tgt, "image_occurrence")) {
        uid_col <- pick_col(src_cols, c("uid$", "^id$")) %||% "study_id"
        spec <- rrh_add_field_mapping(spec, st, "image_occurrence", uid_col, "image_study_uid",
                                      sprintf("CAST(src.%s AS VARCHAR)", uid_col))
      }
    }
  }

  spec
}
