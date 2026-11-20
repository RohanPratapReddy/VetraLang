# excel: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 formats and capability matrix | blocked | needs zip plus xml wiring over archive_bundle and xml_html; stubs |
| 2 workbook, sheets | subset | sheet name rules, A1 references, column letters |
| 3 cell values, styles, number formats | subset | cells as float64, fixed decimal formats; styles and maps stubs |
| 4 dates | subset | serial to civil date in the 1900 (with the false leap day) and 1904 systems; civil to serial not built |
| 5 formulas | subset | + - * / and parentheses evaluator; functions and references blocked |
| 6 streaming | blocked | needs streams |
| 9 errors | done | band E8760..E8779 constants |
| models (added) | subset | sheets (add, remove, rename, find), cells, merges, range visitor closure, fixed decimal number format, float64 formula evaluator; fixed capacity tables, status codes; rigorous corpora still to write |

## Value container mapping

Storage format: the unified value container (docs/conventions/unified-value-container-format.md section 15), never used for in-memory values. Tier one `xl_to_container` / `xl_from_container` wraps the image unchanged and checks its sha256 on decode (ERR_VALUE_CONTAINER_INVALID_VALUE on mismatch).

| Stored | Domain and subtype |
| :--- | :--- |
| Whole image bytes (unchanged) | byte run, domain scalar subtype byte |
| Image content hash | address, content hash (sha256 and length) |
| Schema name "excel_workbook_image", version one, kind "excel_package_image" | text, uint |

Remaining: cells and sheets as columns (tier two): the workbook model is entangled with the formula evaluator.
