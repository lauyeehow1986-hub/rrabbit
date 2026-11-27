# Write or Read Declarative JSON/YAML ETL Specifications

Serializes an `rrh_etl_spec` to JSON or YAML (also importing
`templates/` `table_mappings` JSON files directly).

## Usage

``` r
rrh_write_spec(spec, path, format = c("auto", "json", "yaml"))

rrh_read_spec(path)
```

## Arguments

- spec:

  An `rrh_etl_spec` object (for `rrh_write_spec()`).

- path:

  File path ending in `.json`, `.yaml`, or `.yml`.

- format:

  Output format (`"auto"`, `"json"`, or `"yaml"`).

## Value

For `rrh_write_spec()`, invisibly returns `path`; for `rrh_read_spec()`,
returns an `rrh_etl_spec` object.

## Examples

``` r
demo <- rrh_demo_spec()
tmp <- tempfile(fileext = ".json")
rrh_write_spec(demo$spec, tmp)
spec2 <- rrh_read_spec(tmp)
unlink(tmp)
```
