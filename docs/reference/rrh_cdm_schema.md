# Retrieve Bundled OMOP CDM, MI-CDM, Stem, or Custom Target Schemas

Provides pure-R structural definitions (tables, column data types,
`NOT NULL` requirements, primary keys, and foreign-key edges) for OMOP
CDM v5.4, v5.3, Medical Imaging CDM (`mi_cdm`), Stem Table (`stem`), or
custom CSV target definitions matching the Rabbit-in-a-Hat custom schema
layout.

## Usage

``` r
rrh_cdm_schema(
  version = c("5.4", "5.3", "mi_cdm", "stem", "custom"),
  custom_csv = NULL,
  include_mi_cdm = TRUE,
  include_stem = TRUE
)
```

## Arguments

- version:

  Character scalar selecting `"5.4"` (default, includes core CDM v5.4 +
  optional MI-CDM and Stem extensions via `include_mi_cdm` /
  `include_stem`), `"5.3"`, `"mi_cdm"`, `"stem"`, or `"custom"`.

- custom_csv:

  Optional path or data.frame defining custom target tables with columns
  `table_name`, `column_name`, `data_type`, and optional `is_required`,
  `is_primary_key`, `fk_table`, `fk_column` (also accepts OHDSI
  `TABLE_NAME`, `COLUMN_NAME`, `IS_REQUIRED`, `CDT` / `DATA_TYPE`).

- include_mi_cdm:

  Logical; include OHDSI Medical Imaging CDM tables (`image_occurrence`,
  `image_feature`). Default `TRUE`.

- include_stem:

  Logical; include the intermediate `stem_table` routing definition.
  Default `TRUE`.

## Value

An object of class `rrh_cdm_schema` containing `version`, `fields`,
`tables`, and `foreign_keys`.

## Examples

``` r
cdm <- rrh_cdm_schema("5.4")
print(cdm)
#> <rrh_cdm_schema: CDM 5.4>
#>   Tables: 23 | Fields: 317 | FK Edges: 55
#>   Sample tables: location, care_site, provider, person, observation_period, visit_occurrence, visit_detail, condition_occurrence
head(cdm$tables)
#>                            table_name     cdm_group n_columns n_required
#> location                     location health_system        12          1
#> care_site                   care_site health_system         6          1
#> provider                     provider health_system        13          1
#> person                         person      clinical        18          5
#> observation_period observation_period      clinical         5          5
#> visit_occurrence     visit_occurrence      clinical        17          6
```
