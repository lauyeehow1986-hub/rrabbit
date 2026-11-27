# Read a Source ScanReport (Excel or JSON Codebook)

Imports source database metadata produced by OHDSI WhiteRabbit
(`ScanReport.xlsx`) or `rwhiterabbit` (`ScanReport.xlsx` or Frictionless
codebook JSON). Works even when optional `readxl` is unavailable via a
built-in pure-R XLSX XML reader.

## Usage

``` r
rrh_read_scan_report(path)
```

## Arguments

- path:

  Path to a `ScanReport.xlsx` or `codebook.json` file.

## Value

A normalized `rrh_source_schema` list containing `source_name`,
`tables`, and `fields`.

## Examples

``` r
demo <- rrh_demo_spec()
tmp <- tempfile(fileext = ".json")
jsonlite::write_json(
  list(source_name = "demo", tables = demo$spec$source_schema$tables,
       fields = demo$spec$source_schema$fields),
  tmp, auto_unbox = TRUE
)
src <- rrh_read_scan_report(tmp)
unlink(tmp)
```
