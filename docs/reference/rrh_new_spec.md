# Create a New Declarative OMOP ETL Specification

Initializes an empty `rrh_etl_spec` object targeting a specified OMOP
CDM version (or custom CSV schema) and optionally attaches source
database metadata from
[`rrh_read_scan_report()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_scan_report.md).

## Usage

``` r
rrh_new_spec(
  name = "omop_etl",
  cdm_version = "5.4",
  source_schema = NULL,
  source_schema_name = "staging_clean",
  cdm_schema_name = "omop",
  custom_csv = NULL
)
```

## Arguments

- name:

  Character scalar naming the ETL project.

- cdm_version:

  Target CDM version (`"5.4"`, `"5.3"`, `"mi_cdm"`, `"stem"`, or
  `"custom"`). Default `"5.4"`.

- source_schema:

  Optional `rrh_source_schema` object or named list of data frames.

- source_schema_name:

  SQL schema/database name for source staging tables. Default
  `"staging_clean"`.

- cdm_schema_name:

  SQL schema name for target OMOP CDM tables. Default `"omop"`.

- custom_csv:

  Optional custom target schema CSV or data.frame when
  `cdm_version = "custom"`.

## Value

An object of class `rrh_etl_spec`.

## Examples

``` r
spec <- rrh_new_spec("hospital_etl", cdm_version = "5.4")
print(spec)
#> <rrh_etl_spec: 'hospital_etl' | target CDM 5.4>
#>   Source tables known: 0 | Table mappings: 0 | Field mappings: 0
#>   Vocabulary crosswalks attached: 0
```
