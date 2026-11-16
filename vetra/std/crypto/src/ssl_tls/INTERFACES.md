# ssl_tls module: interfaces and conventions

Facade `../ssl_tls.vtra`, parts `errors`, `core`, `stubs` in this folder. Import `$import: $cr::ssl_tls;` (compile with `--root cr=<vetra>/std/crypto/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's. Status is an `int64` (0 success, else a band code from `errors.vtra`); `Result[T, E]`, enums with payloads, classes and floats of the doc become status codes, out parameters, `uint64` records and functions `ssl_*`.

Functions (core): ssl_suite_known ssl_suite_key_len ssl_suite_tag_len ssl_suite_default ssl_group_known ssl_group_hybrid ssl_sigalg_known ssl_alert_known ssl_alert_fatal ssl_context_check ssl_keyupdate_flood ssl_lower ssl_hostname_match ssl_record_header_check ssl_fsm_next 

Stubs (answer `ERR_SSL_NOT_IMPLEMENTED`): ssl_context_new context_load_cert context_wrap_socket object_do_handshake object_read object_write bio_read bio_write session_resume channel_binding connector_connect acceptor_accept stream_read stream_write key_update ticket_rotate early_data ech_config keylog_open trust_store_load certifi_where openssl_connection_new dtls_handshake quic_tls_step 
