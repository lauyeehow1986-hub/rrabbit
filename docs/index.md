# rrabbit

Privacy-preserving, pure-R and ‘DuckDB’ declarative ‘OMOP’ Common Data
Model (‘CDM’) Extract, Transform, and Load (‘ETL’) workbench replacing
the ‘OHDSI’ ‘Rabbit-in-a-Hat’ desktop tool.

**Documentation:** <https://lauyeehow1986-hub.github.io/rrabbit/>\
**Source & Benchmark Scripts:**
<https://github.com/lauyeehow1986-hub/rrabbit>

## Key Capabilities

- **Bundled ‘OMOP’ ‘CDM’ v5.4, v5.3, MI-CDM & Stem Schemas**: Pure-‘R’
  metadata via
  [`rrh_cdm_schema()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_cdm_schema.md)
  covering clinical, health system, health economics, derived era,
  Medical Imaging ‘CDM’ (`image_occurrence`, `image_feature`),
  `stem_table`, and custom ‘CSV’ definitions.
- **ScanReport Ingestion & Heuristic Auto-Mapping**: Reads ‘WhiteRabbit’
  `ScanReport.xlsx` (with a zero-dependency ‘R’ unzip/XML fallback) and
  `rwhiterabbit` Frictionless ‘JSON’ codebooks
  ([`rrh_read_scan_report()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_scan_report.md)),
  then proposes table and field mappings
  ([`rrh_suggest_mappings()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_suggest_mappings.md)).
- **Bidirectional ‘Rabbit-in-a-Hat’ & Crosswalk Interoperability**:
  Imports and exports Java ‘Rabbit-in-a-Hat’ `.json.gz` files
  ([`rrh_read_riah()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_riah.md),
  [`rrh_write_riah()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_riah.md)),
  ‘JSON’/‘YAML’ specs
  ([`rrh_write_spec()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_write_spec.md),
  [`rrh_read_spec()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_write_spec.md)),
  plus ‘SSSOM’ ‘TSV’, `SOURCE_TO_CONCEPT_MAP`, and ‘Usagi’ ‘CSV’
  crosswalks
  ([`rrh_attach_vocab_mappings()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_attach_vocab_mappings.md)).
- **‘DAG’ Execution Planning & ‘PII’-in-Source-Value Lint**: Computes
  topological load order
  ([`rrh_plan_dag()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_plan_dag.md))
  and flags missing required `NOT NULL` fields and unhashed sensitive
  columns (`ssn`, `nric`, `mrn`, `email`, `phone`, `address`, `name`)
  mapped into `*_source_value`
  ([`rrh_validate_spec()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_validate_spec.md)).
- **Zero-Java Multi-Dialect Compiler, ‘DuckDB’ Dry-Run & Docs**:
  Generates executable ‘SQL’ across 6 dialects (`duckdb`, `postgresql`,
  `sqlserver`, `bigquery`, `spark`, `sqlite`), `dplyr` scripts, and
  `targets` pipelines
  ([`rrh_compile_sql()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_compile_sql.md),
  [`rrh_compile_dplyr()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_compile_dplyr.md),
  [`rrh_compile_targets()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_compile_targets.md)),
  runs full local ‘DuckDB’ dry-runs with pre-flight data quality checks
  ([`rrh_dry_run()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_dry_run.md)),
  renders offline ‘HTML’/‘Markdown’/‘RTF’ docs
  ([`rrh_write_etl_doc()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_write_etl_doc.md)),
  and offers an interactive ‘Shiny’ workbench
  ([`rrh_launch_app()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_launch_app.md)).

## Installation

Install the development version from ‘GitHub’:

`# install.packages("remotes")`` ``remotes``::`[`install_github`](https://remotes.r-lib.org/reference/install_github.html)`(``"lauyeehow1986-hub/rrabbit"``)`` `` ``# Or using pak:`` ``# pak::pak("lauyeehow1986-hub/rrabbit")`

Optional suggested packages enable ‘YAML’ parsing (`yaml`), fast ‘Excel’
reading (`readxl`), and interactive UI (`shiny`, `DT`):

[`install.packages`](https://rdrr.io/r/utils/install.packages.html)`(`[`c`](https://rdrr.io/r/base/c.html)`(``"yaml"``, ``"readxl"``, ``"shiny"``, ``"DT"``)``)`

## Benchmark vs. OHDSI Rabbit-in-a-Hat (`v1.0.0`)

Evaluated head-to-head against official **‘OHDSI’ ‘Rabbit-in-a-Hat’
`v1.0.0`** (`rabbitinahat-1.0.0.jar`, ‘Java’ 8) on the **Synthea EHR CSV
dataset** (`16` tables, `471,836` rows) and `ScanReport.xlsx`:

| Metric | OHDSI Rabbit-in-a-Hat `v1.0.0` | `rrabbit` 0.1.0 | Result |
|:---|:---|:---|:---|
| **Cold-start CLI workflow (`ScanReport.xlsx` -\> `.json.gz` + Docs + SQL)** | `2.1237 s` (`75.49 MB` OS WS) | **`0.7583 s`** (`0.58 s` in-script, `129.15 MB` OS WS) | **2.80x faster CLI** |
| **Headless documentation (`HTML`, `Markdown`, `DOCX`/`RTF`)** | **`0 / 3` succeeded** (`NullPointerException` in Swing UI) | **`3 / 3` succeeded (`0.02 s`)** | **100% headless & CI safe** |
| **Generated SQL executability** | `0` runnable scripts (skeleton stubs only) | **6 SQL dialects** + DDL + derived Eras (`0.14 s`) | **Full executable pipeline** |
| **`.json.gz` disk size (Synthea CDM v5.4)** | `512,078` bytes | **`11,051` bytes** (accepted by Java `ETL.fromFile()`) | **46.3x smaller + bidirectional** |
| **Poisoned spec & ‘PII’ governance audit** | `0` warnings (allowed missing `NOT NULL` + raw `SSN`) | **Caught `MISSING_REQUIRED_FIELD` + `PII_IN_SOURCE_VALUE`** | **Static privacy & schema gate** |
| **Full `471,836`-row Synthea ‘DuckDB’ dry-run** | Not supported | **`454,681` CDM rows across `11` tables in `1.31 s`** (`0` NULL / `0` FK orphan issues) | **Verified end-to-end execution** |

Read the full reproducible benchmark and charts at
<https://lauyeehow1986-hub.github.io/rrabbit/articles/benchmark.html>
(scripts at
<https://github.com/lauyeehow1986-hub/rrabbit/tree/main/benchmarks>).

## Quick Start

[`library`](https://rdrr.io/r/base/library.html)`(`[`rrabbit`](https://github.com/lauyeehow1986-hub/rrabbit)`)`` `` ``demo`` ``<-`` `[`rrh_demo_spec`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_demo_spec.md)`(``)`` ``val`` ``<-`` `[`rrh_validate_spec`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_validate_spec.md)`(``demo``$``spec``)`` `[`print`](https://rdrr.io/r/base/print.html)`(``val``$``valid``)`` `` ``# Execute in isolated in-memory DuckDB + check pre-flight DQ`` ``dr`` ``<-`` `[`rrh_dry_run`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_dry_run.md)`(``demo``$``spec``, ``demo``$``source_data``, stcm ``=`` ``demo``$``stcm``)`` `[`print`](https://rdrr.io/r/base/print.html)`(``dr``)`` `` ``# Compile PostgreSQL SQL and export Rabbit-in-a-Hat .json.gz in tempdir`` ``out_dir`` ``<-`` `[`tempfile`](https://rdrr.io/r/base/tempfile.html)`(``"rrabbit_demo_"``)`` `[`dir.create`](https://rdrr.io/r/base/files2.html)`(``out_dir``)`` `[`rrh_compile_sql`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_compile_sql.md)`(``demo``$``spec``, dialect ``=`` ``"postgresql"``, path ``=`` `[`file.path`](https://rdrr.io/r/base/file.path.html)`(``out_dir``, ``"etl_pg.sql"``)``)`` `[`rrh_write_riah`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_riah.md)`(``demo``$``spec``, `[`file.path`](https://rdrr.io/r/base/file.path.html)`(``out_dir``, ``"demo.json.gz"``)``)`` `[`unlink`](https://rdrr.io/r/base/unlink.html)`(``out_dir``, recursive ``=`` ``TRUE``)`

## OHDSI Pure-R Toolchain Family

| Package | Replaces | Role in OMOP ETL Workflow | Status |
|:---|:---|:---|:---|
| **`rwhiterabbit`** | OHDSI WhiteRabbit (Java) | Privacy-preserving source data profiling & synthetic data | **Available** (<https://lauyeehow1986-hub.github.io/rwhiterabbit/>) |
| **`rusagi`** | OHDSI Usagi (Java/Lucene) | Pure-R + DuckDB terminology mapper & SSSOM workbench | **Available** (<https://lauyeehow1986-hub.github.io/rusagi/>) |
| **`rrabbit`** | OHDSI Rabbit-in-a-Hat (Java) | Declarative OMOP ETL compiler, DuckDB dry-run & doc generator | **Available** (<https://lauyeehow1986-hub.github.io/rrabbit/>) |
