# Write Offline ETL Documentation (HTML, Markdown, or Word-Compatible RTF)

Generates human-readable OMOP ETL documentation from an `rrh_etl_spec`,
including table execution order, validation and PII audit cards,
source-to-target field transformation tables, and a Mermaid dependency
graph. All HTML outputs are 100 percent offline and self-contained.

## Usage

``` r
rrh_write_etl_doc(
  spec,
  path,
  format = c("auto", "html", "md", "rtf"),
  include_validation = TRUE
)
```

## Arguments

- spec:

  An `rrh_etl_spec` object.

- path:

  Output file path (extension `.html`, `.md`, or `.rtf` when
  `format = "auto"`).

- format:

  Output format: `"auto"` (default), `"html"`, `"md"`, or `"rtf"`.

- include_validation:

  Logical; run
  [`rrh_validate_spec()`](https://lauyeehow1986-hub.github.io/rrabbit/reference/rrh_validate_spec.md)
  and embed errors, warnings, and PII-in-`*_source_value` findings.
  Default `TRUE`.

## Value

Invisibly returns `path`.

## Examples

``` r
demo <- rrh_demo_spec()
out_html <- tempfile(fileext = ".html")
rrh_write_etl_doc(demo$spec, out_html)
unlink(out_html)
```
