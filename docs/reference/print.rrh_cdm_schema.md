# Print an rrabbit CDM schema

Print an rrabbit CDM schema

## Usage

``` r
# S3 method for class 'rrh_cdm_schema'
print(x, ...)
```

## Arguments

- x:

  An `rrh_cdm_schema` object returned by
  [`rrh_cdm_schema()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_cdm_schema.md).

- ...:

  Unused additional arguments.

## Value

Invisibly returns `x`.

## Examples

``` r
cdm <- rrh_cdm_schema("5.4")
print(cdm)
#> <rrh_cdm_schema: CDM 5.4>
#>   Tables: 23 | Fields: 317 | FK Edges: 55
#>   Sample tables: location, care_site, provider, person, observation_period, visit_occurrence, visit_detail, condition_occurrence
```
