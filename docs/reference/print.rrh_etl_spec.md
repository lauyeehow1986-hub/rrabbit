# Print an rrabbit ETL specification

Print an rrabbit ETL specification

## Usage

``` r
# S3 method for class 'rrh_etl_spec'
print(x, ...)
```

## Arguments

- x:

  An `rrh_etl_spec` object.

- ...:

  Unused additional arguments.

## Value

Invisibly returns `x`.

## Examples

``` r
demo <- rrh_demo_spec()
print(demo$spec)
#> <rrh_etl_spec: 'demo_ehr_to_omop' | target CDM 5.4>
#>   Source tables known: 5 | Table mappings: 5 | Field mappings: 37
#>   Vocabulary crosswalks attached: 4
#>   Links: patients->person, encounters->visit_occurrence, conditions->condition_occurrence, drugs->drug_exposure, imaging_studies->image_occurrence
```
