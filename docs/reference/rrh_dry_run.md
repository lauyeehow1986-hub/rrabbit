# Execute an In-Process DuckDB Dry-Run with Pre-Flight Data Quality Audit

Compiles an `rrh_etl_spec` into DuckDB SQL, loads source tables (either
from a named list of R data frames or directly from a directory of CSV,
TSV, or Parquet files) and optional `SOURCE_TO_CONCEPT_MAP` vocabulary
crosswalks into an isolated ephemeral DuckDB session, executes the ETL +
derived era queries, and computes a pre-flight data quality summary (row
counts, required `NOT NULL` violations, unmapped `concept_id = 0` rates,
and foreign-key orphan checks).

## Usage

``` r
rrh_dry_run(
  spec,
  source_data,
  stcm = NULL,
  concept = NULL,
  run_eras = TRUE,
  route_by_domain = FALSE,
  keep_tables = TRUE,
  threads = NULL
)
```

## Arguments

- spec:

  An `rrh_etl_spec` object.

- source_data:

  A named list of data frames or a directory path containing `.csv`,
  `.tsv`, or `.parquet` source files.

- stcm:

  Optional `SOURCE_TO_CONCEPT_MAP` data.frame (overrides
  `spec$vocab_mappings` when supplied).

- concept:

  Optional OMOP `concept` vocabulary data.frame containing at least
  `concept_id` and `domain_id`. When supplied, enables `fkDomain`
  routing (when `route_by_domain = TRUE`) and reports
  `fk_domain_violations` in `dq_checks`. Default `NULL`.

- run_eras:

  Logical; generate derived `observation_period`, `condition_era`,
  `drug_era`, and `cdm_source` tables. Default `TRUE`.

- route_by_domain:

  Logical; route mapped events to the OMOP table matching
  `concept.domain_id`. Requires `concept` to be provided. Default
  `FALSE`.

- keep_tables:

  Logical; return populated OMOP CDM data frames inside `result$tables`
  (set `FALSE` on huge tables if only counts/DQ are needed). Default
  `TRUE`.

- threads:

  Optional DuckDB thread count (automatically capped at `2` during R CMD
  check).

## Value

An object of class `rrh_dry_run` containing `table_counts`, `dq_checks`,
`dq_summary`, `compiled_sql`, and `tables`.

## Examples

``` r
demo <- rrh_demo_spec()
dr <- rrh_dry_run(demo$spec, demo$source_data, stcm = demo$stcm)
print(dr)
#> <rrh_dry_run: 9 target table(s) populated>
#>              table_name n_rows
#>                  person      3
#>        visit_occurrence      3
#>    condition_occurrence      3
#>           drug_exposure      2
#>        image_occurrence      2
#>      observation_period      3
#>           condition_era      3
#>                drug_era      2
#>              cdm_source      1
#>   Pre-flight DQ checks passed: TRUE (NOT NULL issues: 0 | FK orphans: 0)
```
