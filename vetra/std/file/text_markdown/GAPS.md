# text_markdown: status of the document sections

Rigorous tests still to write: the CommonMark spec examples (by section, against `markdown_it`), emphasis rule corpus, list tightness and nesting corpus, tab handling, nesting limit, arena exhaustion, UTF-8 validator against Python over generated sequences.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2.1 charsets, BOM | subset | UTF-8 only: BOM skipped by the parser, `txt_utf8_check` validates; other charsets blocked (`encoding`) |
| 2.2 newlines | done | LF, CRLF, CR |
| 2.3 file API, 2.4 fileinput, 2.5 textwrap/normalization/line index | subset | `txt_wrap` greedy fill, `txt_lines_fold` closure, `TxtResult[T]`; fs, unicode tables, streams blocked |
| 3.1 LogTailer, 3.2 log parsers | blocked | not built |
| 4.1 to 4.4 Markdown parse and render | subset | blocks and inline per `block.vtra` and `html.vtra` headers; no reference links, tables, strikethrough, footnotes, task lists; HTML block start conditions simplified |
| 4.5 sanitizer | blocked | not built; `allow_html = 0` only escapes |
| 4.6 slugs, TOC, frontmatter | subset | `txt_frontmatter` split; `txt_slug` (`slug`); TOC blocked |
| 4.7 reStructuredText bridge | blocked | not built |
| 5.x diff, patch, merge | blocked | not built |

## Value container mapping

Storage format: the unified value container (docs/conventions/unified-value-container-format.md section 15), never used for in-memory values. Tier one `md_to_container` / `md_from_container` wraps the image unchanged and checks its sha256 on decode (ERR_VALUE_CONTAINER_INVALID_VALUE on mismatch).

| Stored | Domain and subtype |
| :--- | :--- |
| Whole image bytes (unchanged) | byte run, domain scalar subtype byte |
| Image content hash | address, content hash (sha256 and length) |
| Schema name "markdown_text_image", version one, kind "markdown_document_image" | text, uint |

Remaining: node tree as struct (tier two).
