# Self-Contained Demo EHR Dataset and OMOP CDM v5.4 Specification

Returns a small, privacy-safe synthetic EHR source database (`patients`,
`encounters`, `conditions`, `drugs`, `imaging_studies`) paired with a
complete `rrh_etl_spec` targeting OMOP CDM v5.4 and MI-CDM, suitable for
examples, tests, and vignettes without external files.

## Usage

``` r
rrh_demo_spec()
```

## Value

A named list containing `spec` (an `rrh_etl_spec` object), `source_data`
(named list of data frames), and `stcm` (a sample
`SOURCE_TO_CONCEPT_MAP` data frame).

## Examples

``` r
demo <- rrh_demo_spec()
print(demo$spec)
#> <rrh_etl_spec: 'demo_ehr_to_omop' | target CDM 5.4>
#>   Source tables known: 5 | Table mappings: 5 | Field mappings: 37
#>   Vocabulary crosswalks attached: 4
#>   Links: patients->person, encounters->visit_occurrence, conditions->condition_occurrence, drugs->drug_exposure, imaging_studies->image_occurrence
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
