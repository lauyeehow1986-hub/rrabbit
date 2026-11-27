# Launch the Interactive rrabbit OMOP ETL Workbench

Starts an optional local Shiny application to inspect source
ScanReports, configure OMOP CDM table and field mappings, audit DAG
order and PII guards, preview generated SQL across dialects, and run
in-memory DuckDB dry-runs. Requires optional suggested packages `shiny`
and `DT`.

## Usage

``` r
rrh_launch_app(spec = NULL)
```

## Arguments

- spec:

  Optional initial `rrh_etl_spec` object (defaults to
  [`rrh_demo_spec()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_demo_spec.md)\$spec).

## Value

Runs the Shiny application and invisibly returns `NULL`.

## Examples

``` r
if (FALSE) { # interactive() && requireNamespace("shiny", quietly = TRUE)
rrh_launch_app()
}
```
