.rrh_html_escape <- function(x) {
  x <- as.character(x)
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  x <- gsub('"', "&quot;", x, fixed = TRUE)
  x
}

.rrh_rtf_escape <- function(x) {
  x <- as.character(x)
  x <- gsub("\\\\", "\\\\\\\\", x)
  x <- gsub("\\{", "\\\\{", x)
  x <- gsub("\\}", "\\\\}", x)
  x
}

#' Write Offline ETL Documentation (HTML, Markdown, or Word-Compatible RTF)
#'
#' Generates human-readable OMOP ETL documentation from an `rrh_etl_spec`,
#' including table execution order, validation and PII audit cards,
#' source-to-target field transformation tables, and a Mermaid dependency graph.
#' All HTML outputs are 100 percent offline and self-contained.
#'
#' @param spec An `rrh_etl_spec` object.
#' @param path Output file path (extension `.html`, `.md`, or `.rtf` when
#'   `format = "auto"`).
#' @param format Output format: `"auto"` (default), `"html"`, `"md"`, or
#'   `"rtf"`.
#' @param include_validation Logical; run [rrh_validate_spec()] and embed
#'   errors, warnings, and PII-in-`*_source_value` findings. Default `TRUE`.
#' @return Invisibly returns `path`.
#' @examples
#' demo <- rrh_demo_spec()
#' out_html <- tempfile(fileext = ".html")
#' rrh_write_etl_doc(demo$spec, out_html)
#' unlink(out_html)
#' @export
rrh_write_etl_doc <- function(
  spec,
  path,
  format = c("auto", "html", "md", "rtf"),
  include_validation = TRUE
) {
  stopifnot(inherits(spec, "rrh_etl_spec"))
  format <- match.arg(format)
  if (identical(format, "auto")) {
    ext <- tolower(tools::file_ext(path))
    format <- if (ext %in% c("md", "markdown")) "md" else if (ext %in% c("rtf", "doc")) "rtf" else "html"
  }

  val <- if (isTRUE(include_validation)) rrh_validate_spec(spec) else NULL
  dag <- if (!is.null(val)) val$dag else rrh_plan_dag(spec)
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)

  if (identical(format, "md")) {
    lines <- c(
      sprintf("# OMOP ETL Specification: %s (CDM %s)", spec$name %||% "unnamed", spec$cdm_version %||% "5.4"),
      "",
      sprintf("- **Execution Order (DAG):** `%s`", paste(dag$execution_order, collapse = " -> ")),
      if (!is.null(val)) sprintf("- **Governance Status:** Valid = `%s` | Errors = `%d` | Warnings = `%d` | PII Findings = `%d`",
                                   val$valid, nrow(val$errors), nrow(val$warnings), nrow(val$pii_findings)),
      "",
      "## Table Dependency Graph",
      "",
      "```mermaid",
      dag$mermaid,
      "```",
      ""
    )
    if (!is.null(val) && nrow(val$pii_findings) > 0L) {
      lines <- c(lines, "## PII-in-Source-Value Warnings", "")
      for (k in seq_len(nrow(val$pii_findings))) {
        lines <- c(lines, sprintf("- **%s.%s**: %s", val$pii_findings$table[[k]], val$pii_findings$field[[k]], val$pii_findings$message[[k]]))
      }
      lines <- c(lines, "")
    }
    lines <- c(lines, "## Table & Field Mappings", "")
    for (tm in spec$table_mappings) {
      lines <- c(
        lines,
        sprintf("### `%s` -> `%s`", tm$source_table, tm$target_table),
        if (nzchar(tm$logic)) sprintf("> %s", tm$logic),
        "",
        "| Target Field | Source Field | SQL Expression | Completed |",
        "| :--- | :--- | :--- | :--- |"
      )
      for (fm in tm$field_mappings) {
        lines <- c(lines, sprintf("| `%s` | `%s` | `%s` | %s |",
                                  fm$target_field,
                                  if (nzchar(fm$source_field)) fm$source_field else "(const)",
                                  gsub("|", "\\|", fm$sql_expr %||% "", fixed = TRUE),
                                  if (isTRUE(fm$completed)) "Yes" else "No"))
      }
      lines <- c(lines, "")
    }
    writeLines(lines, path, useBytes = FALSE)
    return(invisible(path))
  }

  if (identical(format, "rtf")) {
    rtf_lines <- c(
      "{\\rtf1\\ansi\\deff0{\\fonttbl{\\f0 Calibri;}{\\f1 Consolas;}}",
      sprintf("\\fs32\\b OMOP ETL Specification: %s (CDM %s)\\b0\\par\\fs22", .rrh_rtf_escape(spec$name), .rrh_rtf_escape(spec$cdm_version)),
      sprintf("\\b DAG Execution Order:\\b0  %s\\par", .rrh_rtf_escape(paste(dag$execution_order, collapse = " -> "))),
      if (!is.null(val)) sprintf("\\b Governance:\\b0  Valid=%s, Errors=%d, Warnings=%d, PII Flags=%d\\par\\par",
                                   val$valid, nrow(val$errors), nrow(val$warnings), nrow(val$pii_findings)) else "\\par"
    )
    for (tm in spec$table_mappings) {
      rtf_lines <- c(rtf_lines, sprintf("\\fs26\\b %s -> %s\\b0\\par\\fs20", .rrh_rtf_escape(tm$source_table), .rrh_rtf_escape(tm$target_table)))
      if (nzchar(tm$logic)) {
        rtf_lines <- c(rtf_lines, sprintf("\\i %s\\i0\\par", .rrh_rtf_escape(tm$logic)))
      }
      for (fm in tm$field_mappings) {
        rtf_lines <- c(rtf_lines, sprintf("  \\bullet  %s  <-  %s  [{\\f1 %s}]\\par",
                                          .rrh_rtf_escape(fm$target_field),
                                          .rrh_rtf_escape(if (nzchar(fm$source_field)) fm$source_field else "(constant)"),
                                          .rrh_rtf_escape(fm$sql_expr %||% "")))
      }
      rtf_lines <- c(rtf_lines, "\\par")
    }
    rtf_lines <- c(rtf_lines, "}")
    writeLines(rtf_lines, path, useBytes = FALSE)
    return(invisible(path))
  }

  # Offline self-contained HTML
  cards <- c(
    sprintf("<div class=\"card\"><strong>Tables Mapped</strong><span>%d</span></div>", length(spec$table_mappings)),
    sprintf("<div class=\"card\"><strong>Target CDM</strong><span>v%s</span></div>", .rrh_html_escape(spec$cdm_version)),
    if (!is.null(val)) sprintf("<div class=\"card\"><strong>Errors</strong><span>%d</span></div>", nrow(val$errors)),
    if (!is.null(val)) sprintf("<div class=\"card\"><strong>PII Flags</strong><span>%d</span></div>", nrow(val$pii_findings))
  )

  sec_blocks <- character(0)
  for (tm in spec$table_mappings) {
    rows_html <- vapply(tm$field_mappings, function(fm) {
      sprintf(
        "<tr><td><code>%s</code></td><td><code>%s</code></td><td><code>%s</code></td><td>%s</td></tr>",
        .rrh_html_escape(fm$target_field),
        .rrh_html_escape(if (nzchar(fm$source_field)) fm$source_field else "(const)"),
        .rrh_html_escape(fm$sql_expr %||% ""),
        if (isTRUE(fm$completed)) "Yes" else "Pending"
      )
    }, character(1L))
    sec_blocks <- c(sec_blocks, sprintf(
      "<section><h2>%s &rarr; %s</h2><p class=\"logic\">%s</p><table><thead><tr><th>Target Field</th><th>Source Field</th><th>SQL Expression</th><th>Completed</th></tr></thead><tbody>%s</tbody></table></section>",
      .rrh_html_escape(tm$source_table),
      .rrh_html_escape(tm$target_table),
      .rrh_html_escape(tm$logic %||% ""),
      paste(rows_html, collapse = "\n")
    ))
  }

  html <- paste(c(
    "<!DOCTYPE html><html lang=\"en\"><head><meta charset=\"utf-8\">",
    sprintf("<title>OMOP ETL Spec - %s</title>", .rrh_html_escape(spec$name)),
    "<style>body{font-family:system-ui,-apple-system,sans-serif;max-width:1080px;margin:2rem auto;padding:0 1.2rem;color:#1b263b;background:#f8fafc;}",
    "h1{color:#0d3b66;border-bottom:2px solid #0d3b66;padding-bottom:.4rem;}",
    ".grid{display:flex;gap:1rem;flex-wrap:wrap;margin:1rem 0;}.card{background:#fff;border:1px solid #cbd5e1;border-radius:8px;padding:.8rem 1.2rem;min-width:140px;}",
    ".card strong{display:block;font-size:.8rem;color:#64748b;}.card span{font-size:1.4rem;font-weight:700;color:#0f172a;}",
    "section{background:#fff;border:1px solid #e2e8f0;border-radius:8px;padding:1rem 1.2rem;margin:1rem 0;}",
    "table{width:100%;border-collapse:collapse;font-size:.9rem;}th,td{border-bottom:1px solid #e2e8f0;padding:.45rem .6rem;text-align:left;}",
    "th{background:#f1f5f9;}code{background:#f1f5f9;padding:.1rem .3rem;border-radius:4px;font-size:.85rem;}.logic{color:#475569;}</style>",
    "</head><body>",
    sprintf("<h1>OMOP ETL Documentation: %s</h1>", .rrh_html_escape(spec$name)),
    sprintf("<p><strong>DAG Execution Order:</strong> <code>%s</code></p>", .rrh_html_escape(paste(dag$execution_order, collapse = " -> "))),
    sprintf("<div class=\"grid\">%s</div>", paste(cards, collapse = "")),
    paste(sec_blocks, collapse = "\n"),
    "</body></html>"
  ), collapse = "\n")

  writeLines(html, path, useBytes = FALSE)
  invisible(path)
}
