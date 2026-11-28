# Get Started with rrabbit

`rrabbit` replaces the Java desktop OHDSI Rabbit-in-a-Hat application
with a pure-R declarative OMOP Common Data Model (CDM) ETL workbench. It
unifies `ScanReport` ingestion, heuristic auto-mapping, bidirectional
Rabbit-in-a-Hat `.json.gz` interoperability, static DAG and PII
governance, zero-Java multi-dialect SQL compilation, local DuckDB
dry-runs, and offline HTML/Markdown/RTF documentation.

## 1. Inspect Bundled OMOP CDM Schemas & Suggest Mappings

[`rrh_cdm_schema()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_cdm_schema.md)
provides pure-R metadata for OMOP CDM v5.4, v5.3, Medical Imaging CDM
(`image_occurrence`, `image_feature`), Stem Table routing, or custom CSV
definitions. Given a source profile (from
[`rrh_read_scan_report()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_scan_report.md)
or in-memory tables),
[`rrh_suggest_mappings()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_suggest_mappings.md)
proposes table and field rules:

[`library`](https://rdrr.io/r/base/library.html)`(`[`rrabbit`](https://github.com/lauyeehow1986-hub/rrabbit)`)`` `` ``cdm`` ``<-`` `[`rrh_cdm_schema`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_cdm_schema.md)`(``"5.4"``, include_mi_cdm ``=`` ``TRUE``)`` `[`print`](https://rdrr.io/r/base/print.html)`(``cdm``)`` ``#> <rrh_cdm_schema: CDM 5.4>`` ``#> Tables: 23 | Fields: 317 | FK Edges: 55`` ``#> Sample tables: location, care_site, provider, person, observation_period, visit_occurrence, visit_detail, condition_occurrence`` `` ``demo`` ``<-`` `[`rrh_demo_spec`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_demo_spec.md)`(``)`` ``sug`` ``<-`` `[`rrh_suggest_mappings`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_suggest_mappings.md)`(``demo``$``source_data``, include_mi_cdm ``=`` ``TRUE``)`` `[`print`](https://rdrr.io/r/base/print.html)`(``sug``)`` ``#> <rrh_etl_spec: 'suggested_omop_etl' | target CDM 5.4>`` ``#> Source tables known: 5 | Table mappings: 5 | Field mappings: 36`` ``#> Vocabulary crosswalks attached: 0`` ``#> Links: patients->person, encounters->visit_occurrence, conditions->condition_occurrence, drugs->drug_exposure, imaging_studies->image_occurrence`

## 2. Validate DAG Order, Required Columns & PII Guards

[`rrh_plan_dag()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_plan_dag.md)
orders OMOP target tables topologically so parent entities (`person`,
`visit_occurrence`) load before clinical events (`condition_occurrence`,
`drug_exposure`, `image_occurrence`).
[`rrh_validate_spec()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_validate_spec.md)
checks required `NOT NULL` fields and warns if sensitive identifiers
(such as `ssn`, `nric`, or `mrn`) are mapped unhashed into
`*_source_value` columns:

`dag`` ``<-`` `[`rrh_plan_dag`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_plan_dag.md)`(``demo``$``spec``)`` ``dag``$``execution_order`` ``#> [1] "person" "visit_occurrence" "condition_occurrence"`` ``#> [4] "drug_exposure" "image_occurrence"`` `` ``val`` ``<-`` `[`rrh_validate_spec`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_validate_spec.md)`(``demo``$``spec``)`` ``val``$``valid`` ``#> [1] TRUE`` `[`summary`](https://rdrr.io/r/base/summary.html)`(``demo``$``spec``)`` ``#> ETL Specification Summary (demo_ehr_to_omop, CDM 5.4)`` ``#> Valid: TRUE | Errors: 0 | Warnings: 0 | PII flags: 0`` ``#> patients -> person (8 fields, completed=TRUE)`` ``#> encounters -> visit_occurrence (7 fields, completed=TRUE)`` ``#> conditions -> condition_occurrence (7 fields, completed=TRUE)`` ``#> drugs -> drug_exposure (9 fields, completed=TRUE)`` ``#> imaging_studies -> image_occurrence (6 fields, completed=TRUE)`

## 3. Compile Multi-Dialect SQL & Run an Isolated DuckDB Dry-Run

[`rrh_compile_sql()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_compile_sql.md)
targets `duckdb`, `postgresql`, `sqlserver`, `bigquery`, `spark`, and
`sqlite` without Java.
[`rrh_dry_run()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_dry_run.md)
executes the compiled DuckDB pipeline against toy or directory data and
computes pre-flight data quality checks:

`pg`` ``<-`` `[`rrh_compile_sql`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_compile_sql.md)`(``demo``$``spec``, dialect ``=`` ``"postgresql"``)`` `[`substr`](https://rdrr.io/r/base/substr.html)`(``pg``$``sql``, ``1L``, ``320L``)`` ``#> [1] "-- Compiled by rrabbit 0.2.0 (dialect: postgresql | CDM 5.4)\n\n-- DAG execution order: person -> visit_occurrence -> condition_occurrence -> drug_exposure -> image_occurrence\n\n\n\nCREATE TABLE IF NOT EXISTS \"person\" (\n \"person_id\" BIGINT,\n \"gender_concept_id\" INTEGER,\n \"year_of_birth\" INTEGER,\n \"month_of_birth\" INTEGE"`` `` ``dr`` ``<-`` `[`rrh_dry_run`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_dry_run.md)`(``demo``$``spec``, ``demo``$``source_data``, stcm ``=`` ``demo``$``stcm``)`` `[`print`](https://rdrr.io/r/base/print.html)`(``dr``)`` ``#> <rrh_dry_run: 9 target table(s) populated>`` ``#> table_name n_rows`` ``#> person 3`` ``#> visit_occurrence 3`` ``#> condition_occurrence 3`` ``#> drug_exposure 2`` ``#> image_occurrence 2`` ``#> observation_period 3`` ``#> condition_era 3`` ``#> drug_era 2`` ``#> cdm_source 1`` ``#> Pre-flight DQ checks passed: TRUE (NOT NULL issues: 0 | FK orphans: 0)`` ``dr``$``dq_checks`` ``#> table_name n_rows null_violations unmapped_concepts pct_unmapped`` ``#> 1 person 3 0 0 0`` ``#> 2 visit_occurrence 3 0 0 0`` ``#> 3 condition_occurrence 3 0 0 0`` ``#> 4 drug_exposure 2 0 0 0`` ``#> 5 image_occurrence 2 0 0 0`` ``#> 6 observation_period 3 0 0 0`` ``#> 7 condition_era 3 0 0 0`` ``#> 8 drug_era 2 0 0 0`` ``#> 9 cdm_source 1 0 0 0`` ``#> orphan_count fk_domain_violations`` ``#> 1 0 0`` ``#> 2 0 0`` ``#> 3 0 0`` ``#> 4 0 0`` ``#> 5 0 0`` ``#> 6 0 0`` ``#> 7 0 0`` ``#> 8 0 0`` ``#> 9 0 0`

## 4. Interoperate with Rabbit-in-a-Hat & Generate Offline Docs

Export and reload Rabbit-in-a-Hat `.json.gz` specs
([`rrh_write_riah()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_riah.md),
[`rrh_read_riah()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_riah.md)),
JSON/YAML specs
([`rrh_write_spec()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_write_spec.md),
[`rrh_read_spec()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_write_spec.md)),
and offline HTML/Markdown/RTF ETL docs
([`rrh_write_etl_doc()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_write_etl_doc.md)):

`out_dir`` ``<-`` `[`tempfile`](https://rdrr.io/r/base/tempfile.html)`(``"rrh_vig_"``)`` `[`dir.create`](https://rdrr.io/r/base/files2.html)`(``out_dir``, recursive ``=`` ``TRUE``)`` `` ``riah_gz`` ``<-`` `[`file.path`](https://rdrr.io/r/base/file.path.html)`(``out_dir``, ``"demo_etl.json.gz"``)`` `[`rrh_write_riah`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_riah.md)`(``demo``$``spec``, ``riah_gz``)`` ``spec_rt`` ``<-`` `[`rrh_read_riah`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_riah.md)`(``riah_gz``)`` `[`length`](https://rdrr.io/r/base/length.html)`(``spec_rt``$``table_mappings``)`` ``#> [1] 5`` `` ``doc_html`` ``<-`` `[`file.path`](https://rdrr.io/r/base/file.path.html)`(``out_dir``, ``"etl_doc.html"``)`` `[`rrh_write_etl_doc`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_write_etl_doc.md)`(``demo``$``spec``, ``doc_html``)`` `[`file.exists`](https://rdrr.io/r/base/files.html)`(``doc_html``)`` ``#> [1] TRUE`` `` `[`unlink`](https://rdrr.io/r/base/unlink.html)`(``out_dir``, recursive ``=`` ``TRUE``)`
