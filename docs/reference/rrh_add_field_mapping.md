# Add or Update a Field-to-Field Mapping

Attaches a source-column to OMOP target-column rule (with an explicit
SQL transformation expression, logic note, and completion flag) inside
an existing table mapping (creating the table mapping automatically if
needed).

## Usage

``` r
rrh_add_field_mapping(
  spec,
  source_table,
  target_table,
  source_field,
  target_field,
  sql_expr = NULL,
  logic = "",
  comment = "",
  completed = TRUE
)
```

## Arguments

- spec:

  An `rrh_etl_spec` object.

- source_table:

  Source table name.

- target_table:

  Target OMOP CDM table name.

- source_field:

  Source column name (use `""` for constants such as concept type IDs).

- target_field:

  Target OMOP CDM column name.

- sql_expr:

  SQL expression referencing source alias `src` (or `stcm` when
  crosswalks are attached). Defaults to `src.<source_field>` when NULL.

- logic:

  Optional transformation description.

- comment:

  Optional reviewer comment.

- completed:

  Logical; whether this field mapping has been reviewed.

## Value

Updated `rrh_etl_spec` object.

## Examples

``` r
spec <- rrh_new_spec("demo") |>
  rrh_add_table_mapping("patients", "person") |>
  rrh_add_field_mapping(
    "patients", "person", "patient_id", "person_id",
    "CAST(src.patient_id AS BIGINT)"
  )
print(spec)
#> <rrh_etl_spec: 'demo' | target CDM 5.4>
#>   Source tables known: 0 | Table mappings: 1 | Field mappings: 1
#>   Vocabulary crosswalks attached: 0
#>   Links: patients->person
```
