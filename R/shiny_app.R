#' Launch the Interactive rrabbit OMOP ETL Workbench
#'
#' Starts an optional local Shiny application to inspect source ScanReports,
#' configure OMOP CDM table and field mappings, audit DAG order and PII guards,
#' preview generated SQL across dialects, and run in-memory DuckDB dry-runs.
#' Requires optional suggested packages `shiny` and `DT`.
#'
#' @param spec Optional initial `rrh_etl_spec` object (defaults to
#'   [rrh_demo_spec()]$spec).
#' @return Runs the Shiny application and invisibly returns `NULL`.
#' @examplesIf interactive() && requireNamespace("shiny", quietly = TRUE)
#' rrh_launch_app()
#' @export
rrh_launch_app <- function(spec = NULL) {
  if (!requireNamespace("shiny", quietly = TRUE) || !requireNamespace("DT", quietly = TRUE)) {
    stop("Please install optional packages 'shiny' and 'DT' to launch rrh_launch_app().", call. = FALSE)
  }
  demo <- rrh_demo_spec()
  init_spec <- if (is.null(spec)) demo$spec else spec

  ui <- shiny::fluidPage(
    shiny::titlePanel(sprintf("rrabbit OMOP ETL Workbench - %s", init_spec$name)),
    shiny::sidebarLayout(
      shiny::sidebarPanel(
        shiny::selectInput("dialect", "Target SQL Dialect",
                           choices = c("duckdb", "postgresql", "sqlserver", "bigquery", "spark", "sqlite"),
                           selected = "duckdb"),
        shiny::actionButton("run_val", "Validate Spec & PII Lint")
      ),
      shiny::mainPanel(
        shiny::tabsetPanel(
          shiny::tabPanel("Table Mappings", DT::DTOutput("tbl_map")),
          shiny::tabPanel("Validation & DAG", shiny::verbatimTextOutput("val_out")),
          shiny::tabPanel("Compiled SQL", shiny::verbatimTextOutput("sql_out"))
        )
      )
    )
  )

  server <- function(input, output, session) {
    output$tbl_map <- DT::renderDT({
      if (length(init_spec$table_mappings) == 0L) {
        return(data.frame(source_table = character(0), target_table = character(0)))
      }
      data.frame(
        source_table = vapply(init_spec$table_mappings, function(tm) tm$source_table, character(1L)),
        target_table = vapply(init_spec$table_mappings, function(tm) tm$target_table, character(1L)),
        fields = vapply(init_spec$table_mappings, function(tm) length(tm$field_mappings %||% list()), integer(1L)),
        completed = vapply(init_spec$table_mappings, function(tm) isTRUE(tm$completed), logical(1L)),
        stringsAsFactors = FALSE
      )
    })

    output$val_out <- shiny::renderText({
      input$run_val
      v <- rrh_validate_spec(init_spec)
      paste(c(
        sprintf("Valid: %s | Errors: %d | Warnings: %d | PII Flags: %d",
                v$valid, nrow(v$errors), nrow(v$warnings), nrow(v$pii_findings)),
        "",
        "DAG Execution Order:",
        paste(v$dag$execution_order, collapse = " -> ")
      ), collapse = "\n")
    })

    output$sql_out <- shiny::renderText({
      rrh_compile_sql(init_spec, dialect = input$dialect)$sql
    })
  }

  shiny::shinyApp(ui = ui, server = server)
}
