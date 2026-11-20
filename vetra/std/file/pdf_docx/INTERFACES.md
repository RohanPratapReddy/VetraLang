# pdf_docx module: interfaces and conventions

Facade `../pdf_docx.vtra`, parts `errors`, `core`, `models`, `stubs` in this folder. Import `$import: $sf::pdf_docx;` (compile with `--root sf=<vetra>/std/file`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `pd_*`.

Functions (core): pd_starts pd_header pd_startxref pd_ooxml_check pd_page_check pd_emu_from_twips pd_emu_from_points pd_points_from_emu pd_paper_width pd_paper_height 

Models (part `models`, `$lang: 9`; generics, closures, float64 and enums in use): open summaries, xref repair, text extract, render size, split and merge maps, docx paragraph, table and style xml. Names of the document that took real signatures are no longer stubs.

Stubs (answer the not-implemented code, need OS, network, hardware or an engine): pd_pdf_save pd_pdf_page_get pd_pdf_decrypt pd_pdf_encrypt pd_pdf_form_fill pd_pdf_sign pd_pdf_verify pd_pdf_redact pd_docx_save pd_docx_to_pdf pd_pptx_slide_add pd_xlsx_bridge pd_font_embed 

Part `pdf_docx_container` (`$lang: 1`): `pd_to_container`, `pd_from_container`. Signatures are in the header of the part file.
