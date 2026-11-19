# database engine: interfaces and conventions

Facade `../database.vtra`, parts in this folder: see the module list of `vpi.vtra`. Import `$import: $ed::database;` (compile with `--root ed=<vetra>/engines/database/src`, plus the roots named in the facade header). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else the registered band number of `errors.vtra`); `Result[T, E]`, enums with payloads, classes, floats, async handles and `$stmac` of the doc become status codes, out parameters, `uint64` or Q16 `int64` forms and functions with the engine prefix.

Reused libraries: std/core hash (CRC32C).

Functions (layout): dbe_pow256 dbe_put dbe_get dbe_page_size_ok dbe_page_init dbe_page_crc dbe_page_seal dbe_page_verify dbe_slot_pos dbe_page_free_bytes dbe_page_insert dbe_page_slot dbe_wal_put dbe_wal_check dbe_wal_seal dbe_type_size 

Functions (mvcc): dbe_hlc dbe_isolation_norm dbe_visible dbe_write_check dbe_ssi_dangerous dbe_siread_level dbe_backoff_ms dbe_retry_status dbe_deadlock_members dbe_lock_conflict 

Functions (store): dbe_btree_init dbe_bt_alloc dbe_bt_split dbe_bt_child dbe_btree_put dbe_bt_leaf dbe_btree_get dbe_btree_delete dbe_btree_range dbe_btree_count dbe_btree_height dbe_lsm_init dbe_lower_bound dbe_lsm_flush dbe_lsm_put dbe_lsm_delete dbe_lsm_get dbe_lsm_compact dbe_lsm_run_count dbe_vs_init dbe_vs_newest dbe_vs_put dbe_vs_delete dbe_vs_get dbe_vs_vacuum dbe_buffer_pool_init dbe_buffer_pool_pin dbe_buffer_pool_unpin 

Functions (optimizer): dbe_wfg_victim dbe_wfg_status dbe_ln dbe_log2 dbe_cost_seq_scan dbe_cost_index_scan dbe_cost_sort dbe_cost_nested_loop dbe_cost_hash_join dbe_cost_merge_join dbe_sel_range dbe_optimize dbe_join_choice 

Stubs (answer the not-implemented status): dbe_open dbe_close dbe_begin dbe_commit_async dbe_rollback dbe_exec dbe_query dbe_sql_parse dbe_wal_flush dbe_checkpoint dbe_recover dbe_wire_frame dbe_graph_traverse dbe_prepare_transaction 

Tables: `pipeline.tbl` (name, execution class, built or stub).

Language level: every unit of this package is `$lang: 6;` (units of one compilation share a level); tests compile through `tests/engines/database/build_unit.sh`, which passes the level by option. Floats, generics, closures and enums with payloads are used where the engine needs them.
