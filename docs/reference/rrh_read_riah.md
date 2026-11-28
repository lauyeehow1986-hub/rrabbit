# Import or Export OHDSI Rabbit-in-a-Hat Compressed JSON Files

Provides bidirectional interoperability with Java OHDSI Rabbit-in-a-Hat
(`GzipJson` `.json.gz` and `.json`) files serialized using
`com.cedarsoftware.util.io.JsonWriter`.

## Usage

``` r
rrh_read_riah(path)

rrh_write_riah(spec, path)
```

## Arguments

- path:

  File path to read or write (typically ending in `.json.gz` or
  `.json`).

- spec:

  An `rrh_etl_spec` object (for `rrh_write_riah()`).

## Value

For `rrh_read_riah()`, an `rrh_etl_spec` object; for `rrh_write_riah()`,
invisibly returns `path`.

## Examples

``` r
demo <- rrh_demo_spec()
tmp <- tempfile(fileext = ".json.gz")
rrh_write_riah(demo$spec, tmp)
spec2 <- rrh_read_riah(tmp)
print(spec2)
#> <rrh_etl_spec: 'file7eb014a76c91' | target CDM 5.4>
#>   Source tables known: 5 | Table mappings: 5 | Field mappings: 34
#>   Vocabulary crosswalks attached: 0
#>   Links: patients->person, encounters->visit_occurrence, conditions->condition_occurrence, drugs->drug_exposure, imaging_studies->image_occurrence
unlink(tmp)
```
