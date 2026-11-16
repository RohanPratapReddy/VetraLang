# network engine: interfaces and conventions

Facade `../network.vtra`, parts errors http policy stubs in this folder. Import `$import: $en::network;` (compile with `--root en=<vetra>/engines/network/src`, plus the roots named in the facade header). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else the registered band number of `errors.vtra`); `Result[T, E]`, enums with payloads, classes, floats, async handles and `$stmac` of the doc become status codes, out parameters, `uint64` or Q16 `int64` forms and functions with the engine prefix.

Reused libraries: none.

Functions (http): net_lower net_is_tchar net_ieq net_method_id net_http1_request_line net_http1_headers net_chunk_size net_hpack_int 

Functions (policy): net_backend_supported net_backend_fallback net_backend_select net_wheel_place net_ssrf_check net_bomb_check net_flood_check 

Stubs (answer the not-implemented status): net_reactor_open net_reactor_poll net_reactor_set_opt net_socket_listen net_socket_connect net_socket_send net_socket_recv net_packet_ring_attach net_dma_attach net_bpf_compile net_tls_handshake net_ktls_enable net_h2_connection net_h3_connection net_quic_connection net_dns_resolve net_proxy_connect net_ws_upgrade net_dom_extract net_cuckoo_insert net_conn_pool_get net_rate_limiter_run 

Tables: `pipeline.tbl` (name, execution class, built or stub).
