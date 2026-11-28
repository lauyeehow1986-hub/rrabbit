## Initial CRAN submission

Initial CRAN submission of `rrabbit` (`0.1.0`).

## Resubmission

This resubmission resolves the two NOTEs reported by CRAN's incoming auto-check (`00check.log`):

* **Rd line widths (`rrh_add_field_mapping.Rd`)**: Wrapped the `\examples{}` call across lines `< 80` characters and explicitly added `Depends: R (>= 4.1.0)` for base pipe (`|>`) usage.
* **`DESCRIPTION` spelling (`CDM`, `ETL`, `HyperText`, `PII`, `RTF`)**: Replaced flagged unquoted/hyphenated abbreviations and capitalization in `Description` with plain prose wording (`extract, transform, and load`, `Medical Imaging 'CDM'`, `personally identifiable information`, `hypertext markup language (HTML)`, and `rich text format`).

## Test environments

* Local Windows 11 x64 (`x86_64-w64-mingw32`), R 4.5.2 (standard `--as-cran` and `_R_CHECK_DEPENDS_ONLY_=true` `noSuggests` checks)
* GitHub Actions `macos-latest` (`release`)
* GitHub Actions `windows-latest` (`release`)
* GitHub Actions `ubuntu-latest` (`release`)

## R CMD check results

0 errors | 0 warnings | 1 note

* This is a new submission.
* Note on Windows 11 local host only: `checking for non-standard things in the check directory` may report an empty `'NULL'` directory created by `duckdb::duckdb()` default user directory initialization during example checks; all ephemeral dry-run connections execute inside memory or clean up temporary files inside `tempdir()`.

## Notes for CRAN reviewers

* **References**: There are no published references or DOIs describing the methods in this utility package.
* **CPU threads**: Inside `.open_duckdb_rrh()`, DuckDB thread count is explicitly capped (`threads = "2"`) whenever `_R_CHECK_LIMIT_CORES_`, `_R_CHECK_PACKAGE_NAME_`, or `NOT_CRAN == "false"` is set.
* **Filesystem & state hygiene**: All examples, unit tests, and vignettes write exclusively inside `tempdir()` and clean up all temporary files immediately (`unlink(..., recursive = TRUE)`).

## Downstream dependencies

There are currently no downstream dependencies for this package (initial submission).
