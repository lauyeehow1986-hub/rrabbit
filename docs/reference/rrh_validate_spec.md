# Validate an ETL Specification (Schema, DAG, Required Fields, and PII Lint)

Checks mapped source and target tables/columns against the bundled OMOP
CDM schema and source ScanReport metadata, verifies DAG acyclicity,
identifies unmapped `NOT NULL` target columns, and flags potential
personally identifiable information (PII) columns mapped unhashed into
`*_source_value` fields.

## Usage

``` r
rrh_validate_spec(spec, strict_pii = FALSE)
```

## Arguments

- spec:

  An `rrh_etl_spec` object.

- strict_pii:

  Logical; if `TRUE`, unhashed PII mapped to `*_source_value` is
  classified as a blocking validation error instead of a warning.
  Default `FALSE`.

## Value

A list of class `rrh_validation` with `valid` (logical), `errors`
(data.frame), `warnings` (data.frame), `pii_findings` (data.frame), and
`dag` (output of
[`rrh_plan_dag()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_plan_dag.md)).

## Examples

``` r
demo <- rrh_demo_spec()
val <- rrh_validate_spec(demo$spec)
val$valid
#> [1] TRUE
```
