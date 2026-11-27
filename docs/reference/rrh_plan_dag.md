# Compute Topological Execution Order (DAG) for an ETL Specification

Analyzes foreign-key dependencies among the target OMOP CDM tables
mapped in an `rrh_etl_spec` object and returns a deterministic Kahn
topological execution order along with Mermaid and Graphviz DOT
representations.

## Usage

``` r
rrh_plan_dag(spec)
```

## Arguments

- spec:

  An `rrh_etl_spec` object.

## Value

A list with `execution_order` (character vector), `table_edges`
(data.frame), `has_cycle` (logical), `mermaid` (character scalar), and
`dot` (character scalar).

## Examples

``` r
demo <- rrh_demo_spec()
dag <- rrh_plan_dag(demo$spec)
dag$execution_order
#> [1] "person"               "visit_occurrence"     "condition_occurrence"
#> [4] "drug_exposure"        "image_occurrence"    
```
