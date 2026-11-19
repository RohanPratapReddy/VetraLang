# regex_parser engine: interfaces and conventions

Facade `../regex_parser.vtra`, parts in this folder: see the module list of `vpi.vtra`. Import `$import: $er::regex_parser;` (compile with `--root er=<vetra>/engines/regex_parser/src`, plus the roots named in the facade header). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else the registered band number of `errors.vtra`); `Result[T, E]`, enums with payloads, classes, floats, async handles and `$stmac` of the doc become status codes, out parameters, `uint64` or Q16 `int64` forms and functions with the engine prefix.

Reused libraries: std/core regex is the complete matcher; this engine adds the D-FSA configuration, dispatch and flat-table scanner and uses no other library.

Functions (config): rgx_config_default rgx_config_check rgx_is_div rgx_catch_next rgx_quant_ok rgx_dispatch_model rgx_passes rgx_group_size rgx_persistence_step 

Functions (dfa): rgx_dfa_match_at rgx_dfa_find rgx_dfa_count 

Functions (regex): rgx_prog_init rgx_prog_len rgx_prog_groups rgx_emit rgx_insert rgx_copy rgx_new_class rgx_class_escape rgx_escape_char rgx_is_class_escape rgx_parse_class rgx_repeat rgx_parse_num rgx_parse_quant rgx_parse_atom rgx_parse_seq rgx_parse_alt rgx_compile_pattern rgx_compile_res rgx_bt rgx_bt_match_at rgx_bt_find rgx_search rgx_consuming rgx_closure rgx_nfa_match_at rgx_dfa_build rgx_prefilter_build rgx_stream_open rgx_stream_feed 

Stubs (answer the not-implemented status): rgx_compile rgx_compile_set rgx_build_dfsa rgx_scan_sime rgx_scan_mime rgx_scan_gpu rgx_stream_close rgx_arbitrate rgx_recmem_lookup rgx_tail_fallback_run rgx_pipeline_run rgx_worker_pool_scan 

Tables: `pipeline.tbl` (name, execution class, built or stub).

Language level: every unit of this package is `$lang: 7;` (units of one compilation share a level); tests compile through `tests/engines/regex_parser/build_unit.sh`, which passes the level by option. Floats, generics, closures and enums with payloads are used where the engine needs them.
