# Package index

## OMOP CDM Schemas & Demo Corpus

Bundled OMOP CDM v5.4, v5.3, Medical Imaging CDM, Stem Table, custom CSV
targets, and synthetic demo workflow.

- [`rrh_cdm_schema()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_cdm_schema.md)
  : Retrieve Bundled OMOP CDM, MI-CDM, Stem, or Custom Target Schemas
- [`rrh_demo_spec()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_demo_spec.md)
  : Self-Contained Demo EHR Dataset and OMOP CDM v5.4 Specification
- [`print(`*`<rrh_cdm_schema>`*`)`](https://lauyeehow1986-hub.github.io/rrabbit/reference/print.rrh_cdm_schema.md)
  : Print an rrabbit CDM schema

## ScanReport Ingestion & Auto-Mapping

Read Java WhiteRabbit / rwhiterabbit Excel and JSON scan reports and
propose heuristic CDM mappings.

- [`rrh_read_scan_report()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_scan_report.md)
  : Read a Source ScanReport (Excel or JSON Codebook)
- [`rrh_suggest_mappings()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_suggest_mappings.md)
  : Deterministically Suggest OMOP CDM Table and Field Mappings

## Declarative Spec Builder & Interoperability

Pipeable specification authoring, SSSOM/STCM/Usagi crosswalks, JSON/YAML
I/O, and bidirectional Java Rabbit-in-a-Hat .json.gz support.

- [`rrh_new_spec()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_new_spec.md)
  : Create a New Declarative OMOP ETL Specification
- [`rrh_add_table_mapping()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_add_table_mapping.md)
  : Add or Update a Table-to-Table Mapping
- [`rrh_add_field_mapping()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_add_field_mapping.md)
  : Add or Update a Field-to-Field Mapping
- [`rrh_attach_vocab_mappings()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_attach_vocab_mappings.md)
  : Attach Vocabulary Mappings (SSSOM TSV, OMOP STCM CSV, or Usagi CSV)
- [`rrh_write_spec()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_write_spec.md)
  [`rrh_read_spec()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_write_spec.md)
  : Write or Read Declarative JSON/YAML ETL Specifications
- [`rrh_read_riah()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_riah.md)
  [`rrh_write_riah()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_riah.md)
  : Import or Export OHDSI Rabbit-in-a-Hat Compressed JSON Files
- [`print(`*`<rrh_etl_spec>`*`)`](https://lauyeehow1986-hub.github.io/rrabbit/reference/print.rrh_etl_spec.md)
  : Print an rrabbit ETL specification
- [`summary(`*`<rrh_etl_spec>`*`)`](https://lauyeehow1986-hub.github.io/rrabbit/reference/summary.rrh_etl_spec.md)
  : Summarize an rrabbit ETL specification

## DAG Planning, Static PII Governance, Compilation & Dry-Run

Topological load ordering, required field & PII lints, 6-dialect SQL /
dplyr / targets compilation, DuckDB dry-runs, ETL docs, and Shiny
workbench.

- [`rrh_plan_dag()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_plan_dag.md)
  : Compute Topological Execution Order (DAG) for an ETL Specification

- [`rrh_validate_spec()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_validate_spec.md)
  : Validate an ETL Specification (Schema, DAG, Required Fields, and PII
  Lint)

- [`rrh_compile_sql()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_compile_sql.md)
  : Compile an OMOP ETL Specification into Multi-Dialect Executable SQL

- [`rrh_compile_dplyr()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_compile_dplyr.md)
  :

  Compile an ETL Specification into a Pure-R Pipeline Script (`dplyr` /
  `DBI`)

- [`rrh_compile_targets()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_compile_targets.md)
  :

  Generate Reproducible `targets` Pipeline Scaffolding (`_targets.R`)

- [`rrh_dry_run()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_dry_run.md)
  : Execute an In-Process DuckDB Dry-Run with Pre-Flight Data Quality
  Audit

- [`print(`*`<rrh_dry_run>`*`)`](https://lauyeehow1986-hub.github.io/rrabbit/reference/print.rrh_dry_run.md)
  : Print an rrabbit DuckDB dry-run result

- [`rrh_write_etl_doc()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_write_etl_doc.md)
  : Write Offline ETL Documentation (HTML, Markdown, or Word-Compatible
  RTF)

- [`rrh_launch_app()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_launch_app.md)
  : Launch the Interactive rrabbit OMOP ETL Workbench

## Package Overview

- [`rrabbit`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrabbit-package.md)
  [`rrabbit-package`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrabbit-package.md)
  : rrabbit: Privacy-Preserving Declarative OMOP Mapping Workbench
