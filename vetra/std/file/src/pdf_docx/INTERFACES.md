# pdf_docx module: interfaces and conventions

Facade `../pdf_docx.vtra`, parts `errors`, `core`, `stubs` in this folder. Import `$import: $sf::pdf_docx;` (compile with `--root sf=<vetra>/std/file/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `pd_*`.

Functions (core): pd_starts pd_header pd_startxref pd_ooxml_check pd_page_check pd_emu_from_twips pd_emu_from_points pd_points_from_emu pd_paper_width pd_paper_height 

Stubs (answer `ERR_PD_NOT_IMPLEMENTED`): pd_pdf_open pdf_save pdf_page_get pdf_text_extract pdf_render pdf_merge pdf_split pdf_decrypt pdf_encrypt pdf_form_fill pdf_sign pdf_verify pdf_redact docx_open docx_save docx_paragraph_add docx_table_add docx_style_apply docx_to_pdf pptx_open pptx_slide_add xlsx_bridge font_embed repair_xref 
