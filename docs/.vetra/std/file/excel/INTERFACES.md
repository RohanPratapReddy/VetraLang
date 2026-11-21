# excel module: interfaces and conventions

Facade `../excel.vtra`, parts `errors`, `core`, `models`, `stubs` in this folder. Import `$import: $sf::excel;` (compile with `--root sf=<vetra>/std/file`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `xl_*`.

Functions (core): xl_col_index xl_col_name xl_sheet_name_check xl_serial_to_date 

Models (part `models`, `$lang: 9`; generics, closures, float64 and enums in use): sheets (add, remove, rename, find), cells, merges, range visitor closure, fixed decimal number format, float64 formula evaluator. Names of the document that took real signatures are no longer stubs.

Stubs (answer the not-implemented code, need OS, network, hardware or an engine): xl_workbook_open xl_workbook_save xl_workbook_save_to_buffer xl_range_write xl_style_apply xl_defined_name_add xl_chart_add xl_image_add xl_conditional_format xl_data_validation xl_stream_read_rows xl_stream_write_rows xl_export_csv xl_import_csv xl_biff_read xl_ods_read xl_xlsb_read 

Part `excel_container` (`$lang: 1`): `xl_to_container`, `xl_from_container`. Signatures are in the header of the part file.
