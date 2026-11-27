# Benchmark: rrabbit vs. OHDSI Rabbit-in-a-Hat v1.0.0

## Methodology & Synthea OMOP CDM v5.4 Corpus

To compare **`rrabbit` (`0.1.0`)** against official **OHDSI
Rabbit-in-a-Hat `v1.0.0`** (`rabbitinahat-1.0.0.jar`, Java
`jre1.8.0_503`), both engines were evaluated on the open-source
**Synthea EHR CSV dataset** (`16` tables, `471,836` total rows,
including `imaging_studies.csv`) and its matching `ScanReport.xlsx`:

- **Workflow benchmark**: Load `ScanReport.xlsx`, populate
  Synthea-to-OMOP CDM v5.4 mappings (`8` manual tables in Java; `14`
  heuristic-suggested tables with `80` field rules including MI-CDM in
  `rrabbit`), export `.json.gz`, generate ETL documentation (`HTML`,
  `Markdown`, `DOCX`/`RTF`), and compile SQL.
- **Bidirectional interoperability**: Load Java’s `java_etl.json.gz` in
  [`rrabbit::rrh_read_riah()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_read_riah.md),
  and load `rrabbit`’s `r_etl.json.gz` in Java
  `ETL.fromFile(path, ETL.FileFormat.GzipJson)`.
- **Governance audit**: Feed a poisoned spec (missing
  `gender_concept_id` `NOT NULL` and mapping raw `patients.csv.SSN` into
  `person_source_value`) into both tools.
- **Full Synthea dry-run**: Compile and execute the OMOP CDM v5.4 +
  MI-CDM ETL in DuckDB across all `471,836` Synthea CSV rows.

All reproduction scripts and JSON outputs live in
[`benchmarks/`](https://github.com/lauyeehow1986-hub/rrabbit/tree/main/benchmarks).

## 1. Speed Comparison (CLI & End-to-End Workflow)

![](benchmark_files/figure-html/speed-chart-1.png)

- **2.80x faster cold-start CLI**: `rrabbit` finished `ScanReport.xlsx`
  ingestion, 14-table heuristic suggestion, `.json.gz` export, HTML +
  Markdown + RTF doc generation, and DuckDB SQL compilation in
  **`0.7583 s`** wall-clock (`0.58 s` in-script, `129.15 MB` OS working
  set) vs. **`2.1237 s`** (`0.8526 s` internal, `75.49 MB` OS working
  set) for Java Rabbit-in-a-Hat.
- **Headless reliability**: Java’s `ETLMarkupDocumentGenerator` (HTML
  and Markdown) and `ETLWordDocumentGenerator` (DOCX) all crashed
  (`NullPointerException` inside Swing `MappingPanel`) in headless
  execution (`0 / 3` succeeded), whereas `rrabbit` generated all `3` doc
  formats cleanly in **`0.02 s`**.

## 2. Artifact Compactness & Capability Matrix

![](benchmark_files/figure-html/cap-chart-1.png)

| Capability | Java Rabbit-in-a-Hat `v1.0.0` | `rrabbit` 0.1.0 |
|:---|:---|:---|
| **Headless HTML / Markdown / Word Docs** | Crashed (`0 / 3` — requires Swing GUI) | **`3 / 3` offline files (`0.02 s`)** |
| **Executable Multi-Dialect SQL + DDL + Eras** | `0` (skeleton column stubs only) | **`6` dialects (`duckdb`, `postgresql`, `sqlserver`, `bigquery`, `spark`, `sqlite`)** |
| **Bidirectional `.json.gz` Interop** | `512,078` bytes (`java_etl.json.gz`) | **`11,051` bytes (`46.3x` smaller)** — verified by `Java ETL.fromFile()` (`14` tables, `64` fields) |
| **Poisoned Spec & PII Lint** | `0` warnings (accepted raw `SSN`) | **Blocked `MISSING_REQUIRED_FIELD` & `PII_IN_SOURCE_VALUE`** |

## 3. Full 471,836-Row Synthea DuckDB Dry-Run (`1.31 s`)

![](benchmark_files/figure-html/dryrun-chart-1.png)

In **`1.31 s`** (`130.8 MB` R heap),
[`rrabbit::rrh_dry_run()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_dry_run.md)
streamed all `16` Synthea CSV files directly via DuckDB SQL views,
populated **`454,681` rows across `11` OMOP CDM v5.4 + MI-CDM
(`image_occurrence`) + derived Era tables**, and confirmed **`0`
`NOT NULL` violations** and **`0` FK orphans**.

## 4. `.json.gz` Size & Bidirectional Interop Summary

![](benchmark_files/figure-html/size-chart-1.png)
