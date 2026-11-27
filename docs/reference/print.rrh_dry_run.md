# Print an rrabbit DuckDB dry-run result

Print an rrabbit DuckDB dry-run result

## Usage

``` r
# S3 method for class 'rrh_dry_run'
print(x, ...)
```

## Arguments

- x:

  An `rrh_dry_run` object returned by
  [`rrh_dry_run()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_dry_run.md).

- ...:

  Unused additional arguments.

## Value

Invisibly returns `x`.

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
