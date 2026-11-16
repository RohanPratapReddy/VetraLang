# regex_parser engine: interfaces and conventions

Facade `../regex_parser.vtra`, parts config dfa errors stubs in this folder. Import `$import: $er::regex_parser;` (compile with `--root er=<vetra>/engines/regex_parser/src`, plus the roots named in the facade header). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else the registered band number of `errors.vtra`); `Result[T, E]`, enums with payloads, classes, floats, async handles and `$stmac` of the doc become status codes, out parameters, `uint64` or Q16 `int64` forms and functions with the engine prefix.

Reused libraries: std/core regex is the complete matcher; this engine adds the D-FSA configuration, dispatch and flat-table scanner and uses no other library.

Functions (config): rgx_config_default rgx_config_check rgx_is_div rgx_catch_next rgx_quant_ok rgx_dispatch_model rgx_passes rgx_group_size rgx_persistence_step 

Functions (dfa): rgx_dfa_match_at rgx_dfa_find rgx_dfa_count 

Stubs (answer the not-implemented status): rgx_compile rgx_compile_set rgx_build_dfsa rgx_prefilter_build rgx_scan_sime rgx_scan_mime rgx_scan_gpu rgx_stream_open rgx_stream_feed rgx_stream_close rgx_arbitrate rgx_recmem_lookup rgx_tail_fallback_run rgx_pipeline_run rgx_worker_pool_scan 

Tables: `pipeline.tbl` (name, execution class, built or stub).
