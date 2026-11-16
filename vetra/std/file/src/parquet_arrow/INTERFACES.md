# parquet_arrow module: interfaces and conventions

Facade `../parquet_arrow.vtra`, parts `errors`, `core`, `stubs` in this folder. Import `$import: $sf::parquet_arrow;` (compile with `--root sf=<vetra>/std/file/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `pa_*`.

Functions (core): pa_starts pa_parquet_check pa_footer_len pa_arrow_message pa_arrow_file_check pa_varint pa_zigzag_decode pa_bit_width pa_type_size 

Stubs (answer `ERR_PA_NOT_IMPLEMENTED`): pa_parquet_read parquet_write row_group_read column_chunk_decode page_decode dictionary_decode statistics_read bloom_filter_probe predicate_pushdown schema_read schema_merge dataset_scan partition_discover arrow_ipc_read arrow_ipc_write arrow_stream_read record_batch_slice buffer_view table_to_parquet compression_codec encryption_open 
