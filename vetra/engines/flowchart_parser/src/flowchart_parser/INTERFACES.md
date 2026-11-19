# flowchart_parser engine: interfaces and conventions

Facade `../flowchart_parser.vtra`, parts in this folder: see the module list of `vpi.vtra`. Import `$import: $ef::flowchart_parser;` (compile with `--root ef=<vetra>/engines/flowchart_parser/src`, plus the roots named in the facade header). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else the registered band number of `errors.vtra`); `Result[T, E]`, enums with payloads, classes, floats, async handles and `$stmac` of the doc become status codes, out parameters, `uint64` or Q16 `int64` forms and functions with the engine prefix.

Reused libraries: none (std/core flowchart is not committed; the engine tables are self contained).

Functions (graph): fpe_closure fpe_scc fpe_cycle_nodes fpe_unguarded_cycle fpe_unreachable fpe_find_entry fpe_dominates 

Functions (lex): fpe_limits_default fpe_limits_mermaid fpe_check_size fpe_depth_check fpe_word_at fpe_parse_header fpe_shape_open fpe_shape_close_len fpe_shape_closes fpe_link_scan 

Functions (parse): fpe_graph_init fpe_graph_nodes fpe_graph_edges fpe_node_base fpe_edge_base fpe_is_id_char fpe_find_node fpe_skip_spaces fpe_parse_node fpe_parse_group fpe_add_edge fpe_parse_chain fpe_parse_graph 

Functions (scc): fpe_build_csr fpe_tarjan_scc fpe_dominator_tree fpe_dfs_post 

Functions (layout): fpe_node_height fpe_node_width fpe_layout_crossings fpe_reorder fpe_layout_sugiyama 

Functions (render): fpe_out_str fpe_out_num fpe_out_text fpe_render_dot fpe_round fpe_render_svg 

Stubs (answer the not-implemented status): fpe_parse fpe_parse_async fpe_prescan_simd fpe_borrow_check_forks fpe_port_unify fpe_ppl_verify fpe_lower_pipeline fpe_lower_parampipeline fpe_render_ansi fpe_reparse_delta fpe_code_node_lower fpe_pipeline_run_batch 

Tables: `pipeline.tbl` (name, execution class, built or stub).

Language level: every unit of this package is `$lang: 6;` (units of one compilation share a level); tests compile through `tests/engines/flowchart_parser/build_unit.sh`, which passes the level by option. Floats, generics, closures and enums with payloads are used where the engine needs them.
