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

## Value container mapping

Storage format: the unified value container (docs/conventions/unified-value-container-format.md section 15), never used for in-memory values. Tier one `pd_to_container` / `pd_from_container` wraps the image unchanged and checks its sha256 on decode (ERR_VALUE_CONTAINER_INVALID_VALUE on mismatch).

| Stored | Domain and subtype |
| :--- | :--- |
| Whole image bytes (unchanged) | byte run, domain scalar subtype byte |
| Image content hash | address, content hash (sha256 and length) |
| Schema name "pdf_document_image", version one, kind "portable_document_image" | text, uint |

Remaining: page text, objects and xref as struct (tier two); the PDF and OOXML bytes keep their own sections and hashes.
