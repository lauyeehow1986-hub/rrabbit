# rrabbit 0.2.0

* **Built-in OMOP `fkDomain` routing (`route_by_domain = TRUE`)**: `rrh_compile_sql()` can now emit post-load `domain_routing` SQL statements that move cross-domain events to the OMOP table matching `concept.domain_id` (`condition_occurrence`, `measurement`, `procedure_occurrence`, and `observation`) and extend `observation_period` derivation across all clinical event tables.
* **Cross-domain `fk_domain_violations` verification in `rrh_dry_run()`**: `rrh_dry_run()` now accepts an optional `concept` vocabulary data frame and `route_by_domain = FALSE/TRUE`, reporting `fk_domain_violations` per table and `total_fk_domain_violations` in `dq_summary` while failing `dq_summary$passed` on any domain mismatch.

# rrabbit 0.1.0

* Initial release of **rrabbit**, a pure-R, zero-Java declarative ETL workbench replacing OHDSI Rabbit-in-a-Hat for OMOP Common Data Model (CDM) implementations.

## Core Capabilities

* **Bundled OMOP Schemas (`rrh_cdm_schema()`)**: Supports OMOP CDM v5.4, v5.3, Medical Imaging CDM (`image_occurrence`, `image_feature`), Stem Table routing, and custom CSV target tables.
* **Scan Report Ingestion & Auto-Mapping (`rrh_read_scan_report()`, `rrh_suggest_mappings()`)**: Imports Java WhiteRabbit and `rwhiterabbit` Excel/JSON profiles (with pure-R unzip/XML fallback) and proposes deterministic table and field mappings.
* **Bidirectional Interoperability (`rrh_read_riah()`, `rrh_write_riah()`, `rrh_attach_vocab_mappings()`)**: Reads and writes Java Rabbit-in-a-Hat `.json.gz`/`.json` files alongside JSON/YAML specs, SSSOM TSVs, OMOP `SOURCE_TO_CONCEPT_MAP` CSVs, and 17-column Usagi CSVs.
* **DAG Planning & Static Governance (`rrh_plan_dag()`, `rrh_validate_spec()`)**: Computes topological table execution order, catches missing required CDM columns, and flags unhashed sensitive identifiers mapped into `*_source_value` fields.
* **Multi-Dialect Compilation, DuckDB Dry-Run & Documentation (`rrh_compile_sql()`, `rrh_compile_dplyr()`, `rrh_compile_targets()`, `rrh_dry_run()`, `rrh_write_etl_doc()`)**: Emits executable SQL across 6 dialects (`duckdb`, `postgresql`, `sqlserver`, `bigquery`, `spark`, `sqlite`), `dplyr` / `targets` pipelines, local DuckDB dry-runs with pre-flight data quality audits, offline HTML/Markdown/RTF ETL docs, and an optional Shiny workbench (`rrh_launch_app()`).
