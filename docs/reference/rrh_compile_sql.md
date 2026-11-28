# Compile an OMOP ETL Specification into Multi-Dialect Executable SQL

Translates an `rrh_etl_spec` into topologically ordered Data Definition
Language (DDL), `INSERT INTO ... SELECT ...` transformation statements,
and optional derived `observation_period`, `condition_era`, `drug_era`,
and `cdm_source` tables without requiring Java or `SqlRender`.

## Usage

``` r
rrh_compile_sql(
  spec,
  dialect = c("duckdb", "postgresql", "sqlserver", "bigquery", "spark", "sqlite"),
  include_ddl = TRUE,
  include_eras = TRUE,
  qualify_schemas = FALSE,
  route_by_domain = FALSE,
  path = NULL
)
```

## Arguments

- spec:

  An `rrh_etl_spec` object.

- dialect:

  Target SQL dialect: `"duckdb"`, `"postgresql"`, `"sqlserver"`,
  `"bigquery"`, `"spark"`, or `"sqlite"`. Default `"duckdb"`.

- include_ddl:

  Logical; emit `CREATE TABLE IF NOT EXISTS` statements before `INSERT`
  statements. Default `TRUE`.

- include_eras:

  Logical; emit SQL building `observation_period`, `condition_era`,
  `drug_era`, and `cdm_source` when upstream clinical tables are mapped.
  Default `TRUE`.

- qualify_schemas:

  Logical; qualify table names with `spec$source_schema_name` and
  `spec$cdm_schema_name`. Default `FALSE`.

- route_by_domain:

  Logical; emit post-load `fkDomain` routing SQL that moves mapped
  events to the OMOP table matching `concept.domain_id` (e.g., SNOMED
  Observation/Measurement/Condition codes appearing in a procedures
  extract). Requires a `concept` table in the target CDM schema. Default
  `FALSE`.

- path:

  Optional file path to write the compiled SQL script.

## Value

A list with `dialect`, `ddl` (character vector), `dml` (character
vector), `domain_routing` (character vector), `eras` (character vector),
and `sql` (combined script string).

## Examples

``` r
demo <- rrh_demo_spec()
pg <- rrh_compile_sql(demo$spec, dialect = "postgresql")
cat_len <- nchar(pg$sql)
cat_len > 0
#> [1] TRUE
```
