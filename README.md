# rrabbit <img src="https://lauyeehow1986-hub.github.io/rrabbit/logo.png" align="right" height="139" alt="rrabbit hex logo" />

<!-- badges: start -->
[![R-CMD-check](https://github.com/lauyeehow1986-hub/rrabbit/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/lauyeehow1986-hub/rrabbit/actions/workflows/R-CMD-check.yaml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)
<!-- badges: end -->

Privacy-preserving, pure-R and 'DuckDB' declarative 'OMOP' Common Data Model ('CDM') Extract, Transform, and Load ('ETL') workbench replacing the 'OHDSI' 'Rabbit-in-a-Hat' desktop tool.

**Documentation:** <https://lauyeehow1986-hub.github.io/rrabbit/>  
**Source & Benchmark Scripts:** <https://github.com/lauyeehow1986-hub/rrabbit>

## Key Capabilities

- **Bundled 'OMOP' 'CDM' v5.4, v5.3, MI-CDM & Stem Schemas**: Pure-'R' metadata via `rrh_cdm_schema()` covering clinical, health system, health economics, derived era, Medical Imaging 'CDM' (`image_occurrence`, `image_feature`), `stem_table`, and custom 'CSV' definitions.
- **ScanReport Ingestion & Heuristic Auto-Mapping**: Reads 'WhiteRabbit' `ScanReport.xlsx` (with a zero-dependency 'R' unzip/XML fallback) and `rwhiterabbit` Frictionless 'JSON' codebooks (`rrh_read_scan_report()`), then proposes table and field mappings (`rrh_suggest_mappings()`).
- **Bidirectional 'Rabbit-in-a-Hat' & Crosswalk Interoperability**: Imports and exports Java 'Rabbit-in-a-Hat' `.json.gz` files (`rrh_read_riah()`, `rrh_write_riah()`), 'JSON'/'YAML' specs (`rrh_write_spec()`, `rrh_read_spec()`), plus 'SSSOM' 'TSV', `SOURCE_TO_CONCEPT_MAP`, and 'Usagi' 'CSV' crosswalks (`rrh_attach_vocab_mappings()`).
- **'DAG' Execution Planning & 'PII'-in-Source-Value Lint**: Computes topological load order (`rrh_plan_dag()`) and flags missing required `NOT NULL` fields and unhashed sensitive columns (`ssn`, `nric`, `mrn`, `email`, `phone`, `address`, `name`) mapped into `*_source_value` (`rrh_validate_spec()`).
- **Zero-Java Multi-Dialect Compiler, 'DuckDB' Dry-Run & Docs**: Generates executable 'SQL' across 6 dialects (`duckdb`, `postgresql`, `sqlserver`, `bigquery`, `spark`, `sqlite`), `dplyr` scripts, and `targets` pipelines (`rrh_compile_sql()`, `rrh_compile_dplyr()`, `rrh_compile_targets()`), runs full local 'DuckDB' dry-runs with pre-flight data quality checks (`rrh_dry_run()`), renders offline 'HTML'/'Markdown'/'RTF' docs (`rrh_write_etl_doc()`), and offers an interactive 'Shiny' workbench (`rrh_launch_app()`).

## Installation

Install the development version from 'GitHub':

```r
# install.packages("remotes")
remotes::install_github("lauyeehow1986-hub/rrabbit")

# Or using pak:
# pak::pak("lauyeehow1986-hub/rrabbit")
```

Optional suggested packages enable 'YAML' parsing (`yaml`), fast 'Excel' reading (`readxl`), and interactive UI (`shiny`, `DT`):

```r
install.packages(c("yaml", "readxl", "shiny", "DT"))
```

## Benchmark vs. OHDSI Rabbit-in-a-Hat (`v1.0.0`)

Evaluated head-to-head against official **'OHDSI' 'Rabbit-in-a-Hat' `v1.0.0`** (`rabbitinahat-1.0.0.jar`, 'Java' 8) on the **Synthea EHR CSV dataset** (`16` tables, `471,836` rows) and `ScanReport.xlsx`:

| Metric | OHDSI Rabbit-in-a-Hat `v1.0.0` | `rrabbit` 0.1.0 | Result |
| :--- | :--- | :--- | :--- |
| **Cold-start CLI workflow (`ScanReport.xlsx` -> `.json.gz` + Docs + SQL)** | `2.1237 s` (`75.49 MB` OS WS) | **`0.7583 s`** (`0.58 s` in-script, `129.15 MB` OS WS) | **2.80x faster CLI** |
| **Headless documentation (`HTML`, `Markdown`, `DOCX`/`RTF`)** | **`0 / 3` succeeded** (`NullPointerException` in Swing UI) | **`3 / 3` succeeded (`0.02 s`)** | **100% headless & CI safe** |
| **Generated SQL executability** | `0` runnable scripts (skeleton stubs only) | **6 SQL dialects** + DDL + derived Eras (`0.14 s`) | **Full executable pipeline** |
| **`.json.gz` disk size (Synthea CDM v5.4)** | `512,078` bytes | **`11,051` bytes** (accepted by Java `ETL.fromFile()`) | **46.3x smaller + bidirectional** |
| **Poisoned spec & 'PII' governance audit** | `0` warnings (allowed missing `NOT NULL` + raw `SSN`) | **Caught `MISSING_REQUIRED_FIELD` + `PII_IN_SOURCE_VALUE`** | **Static privacy & schema gate** |
| **Full `471,836`-row Synthea 'DuckDB' dry-run** | Not supported | **`454,681` CDM rows across `11` tables in `1.31 s`** (`0` NULL / `0` FK orphan issues) | **Verified end-to-end execution** |

Read the full reproducible benchmark and charts at <https://lauyeehow1986-hub.github.io/rrabbit/articles/benchmark.html> (scripts at <https://github.com/lauyeehow1986-hub/rrabbit/tree/main/benchmarks>).

## Quick Start

```r
library(rrabbit)

demo <- rrh_demo_spec()
val <- rrh_validate_spec(demo$spec)
print(val$valid)

# Execute in isolated in-memory DuckDB + check pre-flight DQ
dr <- rrh_dry_run(demo$spec, demo$source_data, stcm = demo$stcm)
print(dr)

# Compile PostgreSQL SQL and export Rabbit-in-a-Hat .json.gz in tempdir
out_dir <- tempfile("rrabbit_demo_")
dir.create(out_dir)
rrh_compile_sql(demo$spec, dialect = "postgresql", path = file.path(out_dir, "etl_pg.sql"))
rrh_write_riah(demo$spec, file.path(out_dir, "demo.json.gz"))
unlink(out_dir, recursive = TRUE)
```

## OHDSI Pure-R Toolchain Family

| Package | Replaces | Role in OMOP ETL Workflow | Status |
| :--- | :--- | :--- | :--- |
| **`rwhiterabbit`** | OHDSI WhiteRabbit (Java) | Privacy-preserving source data profiling & synthetic data | **Available** (<https://lauyeehow1986-hub.github.io/rwhiterabbit/>) |
| **`rusagi`** | OHDSI Usagi (Java/Lucene) | Pure-R + DuckDB terminology mapper & SSSOM workbench | **Available** (<https://lauyeehow1986-hub.github.io/rusagi/>) |
| **`rrabbit`** | OHDSI Rabbit-in-a-Hat (Java) | Declarative OMOP ETL compiler, DuckDB dry-run & doc generator | **Available** (<https://lauyeehow1986-hub.github.io/rrabbit/>) |
