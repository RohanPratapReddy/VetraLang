# pdf_docx: status of the document sections

Status words: `done`, `subset`, `blocked`. Rigorous tests still to write: every error code, boundary values of each table, doc worked examples, comparison with the reference implementation named in the doc.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1 PDF objects, xref, repair | subset | header and startxref checks only; object parser, xref streams blocked |
| 2 content streams, text, fonts | blocked | needs filters (flate wiring), floats; stubs |
| 3 encryption, signatures | blocked | needs crypto wiring; stubs |
| 4 forms, redaction | blocked | stubs |
| 5 DOCX, PPTX | subset | OOXML package check, EMU and twip conversions; document model blocked |
| 6 errors | done | band E8780..E8799 constants |
| models (added) | subset | open summaries, xref repair, text extract, render size, split and merge maps, docx paragraph, table and style xml; fixed capacity tables, status codes; rigorous corpora still to write |
