# network engine: interfaces and conventions

Facade `../network.vtra`, parts in this folder: see the module list of `vpi.vtra`. Import `$import: $en::network;` (compile with `--root en=<vetra>/engines/network/src`, plus the roots named in the facade header). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else the registered band number of `errors.vtra`); `Result[T, E]`, enums with payloads, classes, floats, async handles and `$stmac` of the doc become status codes, out parameters, `uint64` or Q16 `int64` forms and functions with the engine prefix.

Reused libraries: none.

Functions (http): net_lower net_is_tchar net_ieq net_method_id net_http1_request_line net_http1_headers net_chunk_size net_hpack_int 

Functions (policy): net_backend_supported net_backend_fallback net_backend_select net_wheel_place net_ssrf_check net_bomb_check net_flood_check 

Functions (wire): net_http1_response_line net_chunk_decode net_h2_frame_header net_h2_frame_write net_hpack_int_encode 

Functions (wheel): net_wheel_slots net_wheel_tbase net_wheel_init net_wheel_link net_wheel_unlink net_wheel_add net_wheel_cancel net_wheel_advance net_wheel_pending 

Functions (congestion): net_cbrt net_cubic_init net_cubic_target net_cubic_on_loss net_cubic_on_ack net_bbr_init net_bbr_bdp net_bbr_pacing_rate net_bbr_cwnd net_bbr_mode net_bbr_on_round net_bucket_init net_rate_limiter_run 

Functions (sim): net_sim_init net_sim_alloc net_sim_ring net_socket_listen net_socket_connect net_sim_accept net_socket_send net_socket_recv net_sim_close net_sim_state net_reactor_poll 

Stubs (answer the not-implemented status): net_reactor_open net_reactor_set_opt net_packet_ring_attach net_dma_attach net_bpf_compile net_tls_handshake net_ktls_enable net_h2_connection net_h3_connection net_quic_connection net_dns_resolve net_proxy_connect net_ws_upgrade net_dom_extract net_cuckoo_insert net_conn_pool_get 

Tables: `pipeline.tbl` (name, execution class, built or stub).

Language level: every unit of this package is `$lang: 6;` (units of one compilation share a level); tests compile through `tests/engines/network/build_unit.sh`, which passes the level by option. Floats, generics, closures and enums with payloads are used where the engine needs them.
