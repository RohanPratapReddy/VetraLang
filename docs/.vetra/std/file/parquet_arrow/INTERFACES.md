# parquet_arrow module: interfaces and conventions

Facade `../parquet_arrow.vtra`, parts `errors`, `core`, `models`, `stubs` in this folder. Import `$import: $sf::parquet_arrow;` (compile with `--root sf=<vetra>/std/file`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `pa_*`.

Functions (core): pa_starts pa_parquet_check pa_footer_len pa_arrow_message pa_arrow_file_check pa_varint pa_zigzag_decode pa_bit_width pa_type_size 

Models (part `models`, `$lang: 9`; generics, closures, float64 and enums in use): rle hybrid, dictionary, plain pages, statistics, generic pushdown, bloom probe, schema merge, batch slice, buffer view, partitions, snappy. Names of the document that took real signatures are no longer stubs.

Stubs (answer the not-implemented code, need OS, network, hardware or an engine): pa_parquet_read pa_parquet_write pa_row_group_read pa_column_chunk_decode pa_schema_read pa_dataset_scan pa_arrow_ipc_read pa_arrow_ipc_write pa_arrow_stream_read pa_table_to_parquet pa_encryption_open 

Value container (part `parquet_arrow_container`): pa_image_to_container pa_image_from_container pa_columns_to_container pa_columns_from_container
