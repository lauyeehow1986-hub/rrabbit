# Summarize an rrabbit ETL specification

Summarize an rrabbit ETL specification

## Usage

``` r
# S3 method for class 'rrh_etl_spec'
summary(object, ...)
```

## Arguments

- object:

  An `rrh_etl_spec` object.

- ...:

  Unused additional arguments.

## Value

A data.frame summarizing mapped tables, field mapping counts, and
required NOT NULL coverage, returned invisibly.

## Examples

``` r
demo <- rrh_demo_spec()
summary(demo$spec)
#> ETL Specification Summary (demo_ehr_to_omop, CDM 5.4)
#>   Valid: TRUE | Errors: 0 | Warnings: 0 | PII flags: 0
#>   patients -> person (8 fields, completed=TRUE)
#>   encounters -> visit_occurrence (7 fields, completed=TRUE)
#>   conditions -> condition_occurrence (7 fields, completed=TRUE)
#>   drugs -> drug_exposure (9 fields, completed=TRUE)
#>   imaging_studies -> image_occurrence (6 fields, completed=TRUE)
```
