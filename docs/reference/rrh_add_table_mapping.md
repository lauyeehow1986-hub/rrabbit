# Add or Update a Table-to-Table Mapping

Registers a directional mapping from a source table to an OMOP CDM
target table in an `rrh_etl_spec` object.

## Usage

``` r
rrh_add_table_mapping(
  spec,
  source_table,
  target_table,
  logic = "",
  comment = "",
  completed = FALSE,
  source_vocabulary_id = "",
  stcm_join_column = "",
  where = ""
)
```

## Arguments

- spec:

  An `rrh_etl_spec` object.

- source_table:

  Source table name.

- target_table:

  Target OMOP CDM table name.

- logic:

  Optional SQL filter or transformation note.

- comment:

  Optional reviewer comment.

- completed:

  Logical; whether a human reviewer approved the mapping.

- source_vocabulary_id:

  Optional `source_vocabulary_id` in attached `SOURCE_TO_CONCEPT_MAP`
  data for automatic concept lookup join.

- stcm_join_column:

  Optional source column joined to `stcm.source_code`.

- where:

  Optional SQL `WHERE` predicate applied to source table alias `src`.

## Value

Updated `rrh_etl_spec` object.

## Examples

``` r
spec <- rrh_new_spec("demo")
spec <- rrh_add_table_mapping(spec, "patients", "person", completed = TRUE)
print(spec)
#> <rrh_etl_spec: 'demo' | target CDM 5.4>
#>   Source tables known: 0 | Table mappings: 1 | Field mappings: 0
#>   Vocabulary crosswalks attached: 0
#>   Links: patients->person
```
