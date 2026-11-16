# excel: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 formats and capability matrix | blocked | needs zip plus xml wiring over archive_bundle and xml_html; stubs |
| 2 workbook, sheets | subset | sheet name rules, A1 references, column letters |
| 3 cell values, styles, number formats | blocked | needs maps, floats; stubs |
| 4 dates | subset | serial to civil date in the 1900 (with the false leap day) and 1904 systems; civil to serial not built |
| 5 formulas | blocked | needs a floating point evaluator; stubs |
| 6 streaming | blocked | needs streams |
| 9 errors | done | band E8760..E8779 constants |
