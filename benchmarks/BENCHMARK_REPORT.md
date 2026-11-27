# Benchmark Report: `rrabbit` 0.1.0 vs. OHDSI Rabbit-in-a-Hat `v1.0.0`

This benchmark evaluates **`rrabbit` 0.1.0** (pure-R + DuckDB SQL) head-to-head against **OHDSI Rabbit-in-a-Hat `v1.0.0`** (`rabbitinahat-1.0.0.jar`, Java `jre1.8.0_503`) using the open-source **Synthea EHR CSV dataset** (`16` tables, `471,836` data rows) and `ScanReport.xlsx`.

## 1. Speed, Disk Footprint & Headless Capabilities

| Metric | Java Rabbit-in-a-Hat `v1.0.0` | `rrabbit` 0.1.0 | Comparison |
| :--- | :--- | :--- | :--- |
| **Cold-start CLI (`ScanReport.xlsx` -> `.json.gz` + Docs + SQL)** | `2.1237 s` (`75.49 MB` OS WS) | **`0.7583 s`** (`0.58 s` in-script, `129.15 MB` OS WS) | **2.80x faster CLI** |
| **In-process workflow (`14` auto-mapped tables, `80` fields, `.json.gz`, 3 doc formats, 6 SQL dialects)** | `0.8526 s` internal (failed on docs; `8` manual tables) | **`0.72 s`** total (`0.31 s` load+suggest, `0.25 s` save, `0.02 s` 3 docs, `0.14 s` 6 dialects) | **All docs + 6 SQL dialects succeed** |
| **Headless Doc Generation (HTML, Markdown, DOCX/RTF)** | **`0 / 3` succeeded** (all threw `NullPointerException` in `MappingPanel`) | **`3 / 3` succeeded** (`0.02 s` total: offline HTML, MD, Word RTF) | **Zero AWT/Swing dependency** |
| **Generated `.json.gz` size** | `512,078` bytes | **`11,051` bytes** | **46.3x smaller** |
| **Generated SQL executability** | `0` executable scripts (skeleton column stubs, unquoted `.csv`, no DDL/eras) | **6 dialects** (`duckdb`, `postgresql`, `sqlserver`, `bigquery`, `spark`, `sqlite`) + `dplyr`/`targets` | **Full DDL + DML + Derived Eras** |

## 2. Bidirectional Interoperability & Static Governance

* **Bidirectional `.json.gz` Compatibility**:
  * `rrabbit::rrh_read_riah()` imported Java's `java_etl.json.gz` cleanly (`8` table maps, `36` field maps).
  * Official Java `ETL.fromFile(r_etl.json.gz, ETL.FileFormat.GzipJson)` loaded `rrabbit`'s heuristic `r_etl.json.gz` cleanly (`JAVA_READ_OK: table_maps=14 field_maps=64`).
* **Poisoned Spec & PII Governance Audit (`java_poisoned.json.gz`)**:
  * **Java Rabbit-in-a-Hat `v1.0.0`**: Saved missing `NOT NULL` columns (`gender_concept_id`) and unhashed `patients.csv.SSN -> person.person_source_value` with **`0` errors and `0` PII warnings**.
  * **`rrabbit` 0.1.0 (`rrh_validate_spec(strict_pii = TRUE)`)**: Rejected the poisoned spec (`poison_valid = FALSE`), flagging both **`MISSING_REQUIRED_FIELD`** and **`PII_IN_SOURCE_VALUE`** (`1` PII exposure finding).

## 3. Full 471,836-Row Synthea DuckDB Dry-Run (`dry_run_synthea_sec = 1.31 s`)

Executing the compiled DuckDB ETL directly against all `16` Synthea CSV files populated **`11` OMOP CDM v5.4 + MI-CDM + derived Era tables (`454,681` output rows)** in **`1.31 s`** (`130.8 MB` R heap) with **`0` `NOT NULL` violations** and **`0` FK orphans**:

| OMOP CDM Target Table | Rows Populated |
| :--- | :--- |
| `person` | `1,171` |
| `visit_occurrence` | `53,346` |
| `condition_occurrence` | `8,376` |
| `drug_exposure` | `42,989` |
| `procedure_occurrence` | `34,981` |
| `measurement` | `299,697` |
| `image_occurrence` (MI-CDM) | `855` |
| `observation_period` (derived) | `1,171` |
| `condition_era` (derived) | `7,070` |
| `drug_era` (derived) | `5,024` |
| `cdm_source` (metadata) | `1` |
| **Total (`dq_summary$passed = TRUE`)** | **`454,681`** |

## 4. Reproducible Artifacts & Scripts

* Recorded JSON outputs: [`results/timings_java_riah.json`](results/timings_java_riah.json), [`results/timings_rrabbit.json`](results/timings_rrabbit.json), [`results/timings_rrabbit_coldstart.json`](results/timings_rrabbit_coldstart.json)
* Harness scripts: [`RiahBenchDriver.java`](RiahBenchDriver.java), [`run_rrabbit_benchmark.R`](run_rrabbit_benchmark.R), [`run_rrabbit_coldstart.R`](run_rrabbit_coldstart.R), [`README.md`](README.md)
