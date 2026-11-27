.rrh_id_registry <- function(obj, reg = new.env(parent = emptyenv())) {
  if (is.list(obj)) {
    if (!is.null(obj$`@id`)) {
      reg[[as.character(obj$`@id`)]] <- obj
    }
    for (el in obj) {
      .rrh_id_registry(el, reg)
    }
  }
  reg
}

.rrh_resolve_node <- function(node, reg) {
  if (is.list(node) && !is.null(node$`@ref`)) {
    key <- as.character(node$`@ref`)
    if (exists(key, envir = reg, inherits = FALSE)) {
      return(get(key, envir = reg, inherits = FALSE))
    }
  }
  node
}

.rrh_unwrap_items <- function(x) {
  if (is.null(x)) return(list())
  if (is.list(x) && !is.null(x$`@items`)) return(x$`@items`)
  if (is.list(x) && is.null(names(x))) return(x)
  list(x)
}

#' Import or Export OHDSI Rabbit-in-a-Hat Compressed JSON Files
#'
#' Provides bidirectional interoperability with Java OHDSI Rabbit-in-a-Hat
#' (`GzipJson` `.json.gz` and `.json`) files serialized using
#' `com.cedarsoftware.util.io.JsonWriter`.
#'
#' @param path File path to read or write (typically ending in `.json.gz` or
#'   `.json`).
#' @param spec An `rrh_etl_spec` object (for [rrh_write_riah()]).
#' @return For [rrh_read_riah()], an `rrh_etl_spec` object; for
#'   [rrh_write_riah()], invisibly returns `path`.
#' @examples
#' demo <- rrh_demo_spec()
#' tmp <- tempfile(fileext = ".json.gz")
#' rrh_write_riah(demo$spec, tmp)
#' spec2 <- rrh_read_riah(tmp)
#' print(spec2)
#' unlink(tmp)
#' @export
rrh_read_riah <- function(path) {
  if (!is.character(path) || length(path) != 1L || !file.exists(path)) {
    stop("Rabbit-in-a-Hat file not found: ", path, call. = FALSE)
  }
  con <- gzfile(path, open = "rb")
  on.exit(close(con), add = TRUE)
  raw_txt <- paste(readLines(con, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  js <- jsonlite::fromJSON(raw_txt, simplifyVector = FALSE)

  reg <- .rrh_id_registry(js)
  src_db <- .rrh_resolve_node(js$sourceDb, reg)
  cdm_db <- .rrh_resolve_node(js$cdmDb, reg)

  src_tables_raw <- .rrh_unwrap_items(src_db$tables)
  t_rows <- list()
  f_rows <- list()
  for (tr in src_tables_raw) {
    tr <- .rrh_resolve_node(tr, reg)
    if (!is.list(tr) || is.null(tr$name)) next
    tn <- as.character(tr$name)
    t_rows[[length(t_rows) + 1L]] <- data.frame(
      table_name = tn,
      row_count = as.integer(tr$rowCount %||% NA_integer_),
      rows_checked = as.integer(tr$rowsCheckedCount %||% NA_integer_),
      stringsAsFactors = FALSE
    )
    flds <- .rrh_unwrap_items(tr$fields)
    for (fl in flds) {
      fl <- .rrh_resolve_node(fl, reg)
      if (!is.list(fl) || is.null(fl$name)) next
      f_rows[[length(f_rows) + 1L]] <- data.frame(
        table_name = tn,
        column_name = as.character(fl$name),
        data_type = toupper(as.character(fl$type %||% "VARCHAR")),
        fraction_empty = suppressWarnings(as.numeric(fl$fractionEmpty %||% NA_real_)),
        unique_count = suppressWarnings(as.integer(fl$uniqueCount %||% NA_integer_)),
        max_length = suppressWarnings(as.integer(fl$maxLength %||% NA_integer_)),
        description = as.character(fl$description %||% ""),
        top_values = "",
        stringsAsFactors = FALSE
      )
    }
  }

  src_schema <- if (length(t_rows) > 0L) {
    list(
      source_name = as.character(src_db$dbName %||% basename(path)),
      tables = do.call(rbind, t_rows),
      fields = if (length(f_rows) > 0L) do.call(rbind, f_rows) else data.frame(table_name = character(0), column_name = character(0), stringsAsFactors = FALSE)
    )
  } else {
    NULL
  }

  ver <- "5.4"
  cdm_name <- as.character(cdm_db$dbName %||% "")
  if (grepl("5\\.3", cdm_name)) ver <- "5.3"
  spec <- rrh_new_spec(
    name = sub("\\.json(\\.gz)?$", "", basename(path)),
    cdm_version = ver,
    source_schema = src_schema
  )

  tmaps <- .rrh_unwrap_items(js$tableToTableMaps)
  fmap_obj <- js$tableMapToFieldToFieldMaps
  f_keys <- if (is.list(fmap_obj) && !is.null(fmap_obj$`@keys`)) fmap_obj$`@keys` else list()
  f_vals <- if (is.list(fmap_obj) && !is.null(fmap_obj$`@items`)) fmap_obj$`@items` else list()

  for (tm_node in tmaps) {
    tm <- .rrh_resolve_node(tm_node, reg)
    if (!is.list(tm)) next
    s_item <- .rrh_resolve_node(tm$sourceItem, reg)
    t_item <- .rrh_resolve_node(tm$cdmItem %||% tm$targetItem, reg)
    st <- as.character(s_item$name %||% "")
    tt <- as.character(t_item$name %||% "")
    if (!nzchar(st) || !nzchar(tt)) next

    spec <- rrh_add_table_mapping(
      spec,
      source_table = st,
      target_table = tt,
      logic = as.character(tm$logic %||% ""),
      comment = as.character(tm$comment %||% ""),
      completed = isTRUE(tm$isCompleted) || isTRUE(tm$completed)
    )

    # Locate field maps keyed by either tm$`@id` or matching source/target names
    tm_id <- as.character(tm$`@id` %||% "")
    for (k_i in seq_along(f_keys)) {
      kn <- .rrh_resolve_node(f_keys[[k_i]], reg)
      k_st <- as.character(.rrh_resolve_node(kn$sourceItem, reg)$name %||% "")
      k_tt <- as.character(.rrh_resolve_node(kn$cdmItem %||% kn$targetItem, reg)$name %||% "")
      k_id <- as.character(f_keys[[k_i]]$`@ref` %||% f_keys[[k_i]]$`@id` %||% "")
      if ((nzchar(tm_id) && identical(k_id, tm_id)) || (identical(k_st, st) && identical(k_tt, tt))) {
        fm_list <- .rrh_unwrap_items(f_vals[[k_i]])
        for (fm_node in fm_list) {
          fm <- .rrh_resolve_node(fm_node, reg)
          if (!is.list(fm)) next
          fs <- .rrh_resolve_node(fm$sourceItem, reg)
          ft <- .rrh_resolve_node(fm$cdmItem %||% fm$targetItem, reg)
          sf <- as.character(fs$name %||% "")
          tf <- as.character(ft$name %||% "")
          if (!nzchar(tf)) next
          f_logic <- as.character(fm$logic %||% "")
          spec <- rrh_add_field_mapping(
            spec,
            source_table = st,
            target_table = tt,
            source_field = sf,
            target_field = tf,
            sql_expr = if (nzchar(f_logic) && grepl("src\\.|CASE |CAST\\(|EXTRACT\\(|COALESCE\\(", f_logic)) f_logic else NULL,
            logic = f_logic,
            comment = as.character(fm$comment %||% ""),
            completed = isTRUE(fm$isCompleted) || isTRUE(fm$completed)
          )
        }
      }
    }
  }

  spec
}

#' @rdname rrh_read_riah
#' @export
rrh_write_riah <- function(spec, path) {
  stopifnot(inherits(spec, "rrh_etl_spec"))
  next_id <- 0L
  alloc_id <- function() {
    next_id <<- next_id + 1L
    next_id
  }

  build_db_node <- function(db_id, db_name, tbl_df, fld_df, is_cdm = FALSE) {
    tbl_nodes <- vector("list", nrow(tbl_df))
    tbl_refs <- list()
    fld_refs <- list()
    for (i in seq_len(nrow(tbl_df))) {
      tn <- as.character(tbl_df$table_name[[i]])
      tid <- alloc_id()
      sub_f <- fld_df[fld_df$table_name == tn, , drop = FALSE]
      f_nodes <- vector("list", nrow(sub_f))
      for (j in seq_len(nrow(sub_f))) {
        fn <- as.character(sub_f$column_name[[j]])
        fid <- alloc_id()
        fld_refs[[paste0(tn, ".", fn)]] <- fid
        f_nodes[[j]] <- list(
          `@type` = "org.ohdsi.rabbitInAHat.dataModel.Field",
          `@id` = fid,
          name = fn,
          table = list(`@ref` = tid),
          isNullable = if (is_cdm && "is_required" %in% names(sub_f)) !isTRUE(sub_f$is_required[[j]]) else TRUE,
          type = as.character(sub_f$data_type[[j]] %||% "VARCHAR"),
          description = as.character(sub_f$description[[j]] %||% ""),
          comment = "",
          isStem = identical(tn, "stem_table"),
          valueCounts = list(`@type` = "org.ohdsi.rabbitInAHat.dataModel.ValueCounts", counts = list(`@items` = list())),
          conceptIdHints = list(`@type` = "java.util.ArrayList", `@items` = list())
        )
      }
      tbl_refs[[tn]] <- tid
      tbl_nodes[[i]] <- list(
        `@type` = "org.ohdsi.rabbitInAHat.dataModel.Table",
        `@id` = tid,
        db = list(`@ref` = db_id),
        name = tn,
        description = "",
        rowCount = if ("row_count" %in% names(tbl_df) && !is.na(tbl_df$row_count[[i]])) as.integer(tbl_df$row_count[[i]]) else 0L,
        rowsCheckedCount = if ("rows_checked" %in% names(tbl_df) && !is.na(tbl_df$rows_checked[[i]])) as.integer(tbl_df$rows_checked[[i]]) else 0L,
        comment = "",
        isStem = identical(tn, "stem_table"),
        fields = list(`@type` = "java.util.ArrayList", `@items` = f_nodes)
      )
    }
    list(
      node = list(
        `@type` = "org.ohdsi.rabbitInAHat.dataModel.Database",
        `@id` = db_id,
        dbName = db_name,
        conceptIdHintsVocabularyVersion = "",
        tables = list(`@type` = "java.util.ArrayList", `@items` = tbl_nodes)
      ),
      tbl_refs = tbl_refs,
      fld_refs = fld_refs
    )
  }

  # Ensure every mapped source table/column exists in source_schema for valid Java refs
  src_tbls <- if (!is.null(spec$source_schema)) spec$source_schema$tables else data.frame(table_name = character(0), row_count = integer(0), rows_checked = integer(0), stringsAsFactors = FALSE)
  src_flds <- if (!is.null(spec$source_schema)) spec$source_schema$fields else data.frame(table_name = character(0), column_name = character(0), data_type = character(0), description = character(0), stringsAsFactors = FALSE)
  for (tm in spec$table_mappings) {
    if (!(tm$source_table %in% src_tbls$table_name)) {
      src_tbls <- rbind(src_tbls, data.frame(table_name = tm$source_table, row_count = 0L, rows_checked = 0L, stringsAsFactors = FALSE))
    }
    for (fm in tm$field_mappings) {
      if (nzchar(fm$source_field) && !any(src_flds$table_name == tm$source_table & src_flds$column_name == fm$source_field)) {
        src_flds <- rbind(src_flds, data.frame(table_name = tm$source_table, column_name = fm$source_field, data_type = "VARCHAR", fraction_empty = 0, unique_count = 0L, max_length = NA_integer_, description = "", top_values = "", stringsAsFactors = FALSE))
      }
    }
  }

  src_db_id <- alloc_id()
  src_built <- build_db_node(src_db_id, spec$source_schema$source_name %||% spec$name, src_tbls, src_flds, is_cdm = FALSE)

  cdm_tbls <- spec$cdm_schema$tables
  cdm_flds <- spec$cdm_schema$fields
  cdm_db_id <- alloc_id()
  cdm_built <- build_db_node(cdm_db_id, paste0("CDMV", gsub("\\.", "", spec$cdm_version)), cdm_tbls, cdm_flds, is_cdm = TRUE)

  tmap_items <- list()
  fmap_keys <- list()
  fmap_vals <- list()

  for (tm in spec$table_mappings) {
    s_tid <- src_built$tbl_refs[[tm$source_table]]
    t_tid <- cdm_built$tbl_refs[[tm$target_table]]
    if (is.null(s_tid) || is.null(t_tid)) next
    tmid <- alloc_id()
    tmap_items[[length(tmap_items) + 1L]] <- list(
      `@type` = "org.ohdsi.rabbitInAHat.dataModel.ItemToItemMap",
      sourceItem = list(`@ref` = s_tid),
      cdmItem = list(`@ref` = t_tid),
      extraFieldToValue = list(`@type` = "java.util.HashMap"),
      comment = as.character(tm$comment %||% ""),
      logic = as.character(tm$logic %||% ""),
      isCompleted = isTRUE(tm$completed)
    )

    f_items <- list()
    for (fm in tm$field_mappings) {
      if (!nzchar(fm$source_field)) next
      s_fid <- src_built$fld_refs[[paste0(tm$source_table, ".", fm$source_field)]]
      t_fid <- cdm_built$fld_refs[[paste0(tm$target_table, ".", fm$target_field)]]
      if (is.null(s_fid) || is.null(t_fid)) next
      f_items[[length(f_items) + 1L]] <- list(
        `@type` = "org.ohdsi.rabbitInAHat.dataModel.ItemToItemMap",
        sourceItem = list(`@ref` = s_fid),
        cdmItem = list(`@ref` = t_fid),
        extraFieldToValue = list(`@type` = "java.util.HashMap"),
        comment = as.character(fm$comment %||% ""),
        logic = as.character(if (nzchar(fm$logic)) fm$logic else fm$sql_expr %||% ""),
        isCompleted = isTRUE(fm$completed)
      )
    }
    fmap_keys[[length(fmap_keys) + 1L]] <- list(
      `@type` = "org.ohdsi.rabbitInAHat.dataModel.ItemToItemMap",
      sourceItem = list(`@ref` = s_tid),
      cdmItem = list(`@ref` = t_tid),
      extraFieldToValue = list(`@type` = "java.util.HashMap"),
      comment = "",
      logic = "",
      isCompleted = FALSE
    )
    fmap_vals[[length(fmap_vals) + 1L]] <- list(`@type` = "java.util.ArrayList", `@items` = f_items)
  }

  etl_obj <- list(
    `@type` = "org.ohdsi.rabbitInAHat.dataModel.ETL",
    sourceDb = src_built$node,
    cdmDb = cdm_built$node,
    tableToTableMaps = list(`@type` = "java.util.ArrayList", `@items` = tmap_items),
    tableMapToFieldToFieldMaps = list(
      `@type` = "java.util.HashMap",
      `@keys` = fmap_keys,
      `@items` = fmap_vals
    )
  )

  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  json_str <- jsonlite::toJSON(etl_obj, auto_unbox = TRUE, pretty = TRUE)
  if (grepl("\\.gz$", tolower(path))) {
    con <- gzfile(path, open = "wb")
    on.exit(close(con), add = TRUE)
    writeLines(json_str, con, useBytes = TRUE)
  } else {
    writeLines(json_str, path, useBytes = FALSE)
  }
  invisible(path)
}
