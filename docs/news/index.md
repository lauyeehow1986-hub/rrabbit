# Changelog

## rrabbit 0.1.0

- Initial release of **rrabbit**, a pure-R, zero-Java declarative ETL
  workbench replacing OHDSI Rabbit-in-a-Hat for OMOP Common Data Model
  (CDM) implementations.

### Core Capabilities

- **Bundled OMOP Schemas
  ([`rrh_cdm_schema()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_cdm_schema.md))**:
  Supports OMOP CDM v5.4, v5.3, Medical Imaging CDM (`image_occurrence`,
  `image_feature`), Stem Table routing, and custom CSV target tables.
- **Scan Report Ingestion & Auto-Mapping
  ([`rrh_read_scan_report()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_scan_report.md),
  [`rrh_suggest_mappings()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_suggest_mappings.md))**:
  Imports Java WhiteRabbit and `rwhiterabbit` Excel/JSON profiles (with
  pure-R unzip/XML fallback) and proposes deterministic table and field
  mappings.
- **Bidirectional Interoperability
  ([`rrh_read_riah()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_riah.md),
  [`rrh_write_riah()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_riah.md),
  [`rrh_attach_vocab_mappings()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_attach_vocab_mappings.md))**:
  Reads and writes Java Rabbit-in-a-Hat `.json.gz`/`.json` files
  alongside JSON/YAML specs, SSSOM TSVs, OMOP `SOURCE_TO_CONCEPT_MAP`
  CSVs, and 17-column Usagi CSVs.
- **DAG Planning & Static Governance
  ([`rrh_plan_dag()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_plan_dag.md),
  [`rrh_validate_spec()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_validate_spec.md))**:
  Computes topological table execution order, catches missing required
  CDM columns, and flags unhashed sensitive identifiers mapped into
  `*_source_value` fields.
- **Multi-Dialect Compilation, DuckDB Dry-Run & Documentation
  ([`rrh_compile_sql()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_compile_sql.md),
  [`rrh_compile_dplyr()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_compile_dplyr.md),
  [`rrh_compile_targets()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_compile_targets.md),
  [`rrh_dry_run()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_dry_run.md),
  [`rrh_write_etl_doc()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_write_etl_doc.md))**:
  Emits executable SQL across 6 dialects (`duckdb`, `postgresql`,
  `sqlserver`, `bigquery`, `spark`, `sqlite`), `dplyr` / `targets`
  pipelines, local DuckDB dry-runs with pre-flight data quality audits,
  offline HTML/Markdown/RTF ETL docs, and an optional Shiny workbench
  ([`rrh_launch_app()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_launch_app.md)).
