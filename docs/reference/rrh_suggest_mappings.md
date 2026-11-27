# Deterministically Suggest OMOP CDM Table and Field Mappings

Analyzes a source schema (from
[`rrh_read_scan_report()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_scan_report.md)
or data frames) and returns a populated `rrh_etl_spec` with heuristic
table-to-table and field-to-field mappings across OMOP CDM v5.4, v5.3,
and optional MI-CDM.

## Usage

``` r
rrh_suggest_mappings(
  source_schema,
  cdm_version = c("5.4", "5.3"),
  include_mi_cdm = FALSE,
  min_score = 0.5,
  spec_name = "suggested_omop_etl"
)
```

## Arguments

- source_schema:

  An `rrh_source_schema` object (from
  [`rrh_read_scan_report()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_scan_report.md))
  or a named list of data frames.

- cdm_version:

  Target CDM version (`"5.4"` or `"5.3"`). Default `"5.4"`.

- include_mi_cdm:

  Logical; propose `image_occurrence` mappings for imaging tables
  (`imaging_studies`, `dicom`, `radiology`). Default `FALSE`.

- min_score:

  Numeric `[0, 1]` threshold controlling table/field suggestion
  sensitivity. Default `0.50`.

- spec_name:

  Optional specification name.

## Value

An `rrh_etl_spec` object containing suggested mappings, marked
`completed = FALSE` for human review.

## Examples

``` r
demo <- rrh_demo_spec()
sug <- rrh_suggest_mappings(demo$source_data, include_mi_cdm = TRUE)
print(sug)
#> <rrh_etl_spec: 'suggested_omop_etl' | target CDM 5.4>
#>   Source tables known: 5 | Table mappings: 5 | Field mappings: 36
#>   Vocabulary crosswalks attached: 0
#>   Links: patients->person, encounters->visit_occurrence, conditions->condition_occurrence, drugs->drug_exposure, imaging_studies->image_occurrence
```
