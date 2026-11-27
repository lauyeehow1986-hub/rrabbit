# Compile an ETL Specification into a Pure-R Pipeline Script (`dplyr` / `DBI`)

Generates standalone R transformation code executing compiled ETL steps
against any DBI/DuckDB connection without external Java tooling.

## Usage

``` r
rrh_compile_dplyr(spec, path = NULL)
```

## Arguments

- spec:

  An `rrh_etl_spec` object.

- path:

  Optional output `.R` file path.

## Value

Character scalar containing the generated R script.

## Examples

``` r
demo <- rrh_demo_spec()
code <- rrh_compile_dplyr(demo$spec)
nzchar(code)
#> [1] TRUE
```
