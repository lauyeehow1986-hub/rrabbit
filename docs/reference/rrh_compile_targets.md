# Generate Reproducible `targets` Pipeline Scaffolding (`_targets.R`)

Writes a ready-to-run `targets` workflow directory containing
`etl_spec.json`, `etl.sql`, and `_targets.R` connecting `rrabbit`
compilation, DuckDB loading, and pre-flight validation.

## Usage

``` r
rrh_compile_targets(spec, out_dir)
```

## Arguments

- spec:

  An `rrh_etl_spec` object.

- out_dir:

  Directory path where pipeline files should be written.

## Value

Invisibly returns `out_dir`.

## Examples

``` r
demo <- rrh_demo_spec()
out <- tempfile("rrh_targets_")
rrh_compile_targets(demo$spec, out)
unlink(out, recursive = TRUE)
```
