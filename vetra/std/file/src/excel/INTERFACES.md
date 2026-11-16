# excel module: interfaces and conventions

Facade `../excel.vtra`, parts `errors`, `core`, `stubs` in this folder. Import `$import: $sf::excel;` (compile with `--root sf=<vetra>/std/file/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `xl_*`.

Functions (core): xl_col_index xl_col_name xl_sheet_name_check xl_serial_to_date 

Stubs (answer `ERR_XL_NOT_IMPLEMENTED`): xl_workbook_open workbook_save workbook_save_to_buffer sheet_add sheet_remove sheet_rename cell_get cell_set range_read range_write style_apply number_format formula_evaluate defined_name_add chart_add image_add merge_cells conditional_format data_validation stream_read_rows stream_write_rows export_csv import_csv biff_read ods_read xlsb_read 
