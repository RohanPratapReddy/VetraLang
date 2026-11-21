# Logging module: status per section of std-logging-lib-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 constants, ports, syslog tables | done | `LEVEL_*`, ports, `LOG_*` facility and priority; `last_resort` is the dispatch fallback; mutable flags (`raise_exceptions`, `log_threads`) are not stored |
| 3 module functions | subset | get_logger, level names, disable, basic_config and dict_config checks; no global root state, no shutdown registry |
| 4.1 Logger, Manager | subset | filters and handlers as closures in `dispatch` (`log_emit[R]`, `log_emit_two[R]`); hierarchy, effective level, is_enabled_for, child name, has_handlers; no filters, no `find_caller`, no `LoggerAdapter` |
| 4.3 LogRecord | subset | fields with span storage; no `extra`, no exc_info |
| 4.4 Formatter | subset | percent style with validation and asctime (utc); `{` and `$` styles blocked |
| 4.6 handlers | subset | stream, null, memory flush logic; file handlers need the file layer |
| 5 rotating, timed rotating | subset | rollover decision, names, interval and next rollover; renames blocked |
| 6 network handlers | subset | built over descriptors in `transport`: `log_connect_tcp/udp/unix`, `log_socket_send` (4 byte big endian length frame, no pickle payload: the doc says Vetra frame only), `log_datagram_send`, `log_syslog_format` and `log_syslog_send`, `log_smtp_send` (EHLO, MAIL FROM, RCPT TO, DATA with dot stuffing, QUIT), `log_http_send` and `log_http_urlencode`; no TLS, no AUTH, no retry or backoff timers (`retry_time`), no host name resolution (an IPv4 number is passed) |
| 6 queue handler and listener | subset | `queue`: bounded ring `log_queue_enqueue`/`log_queue_dequeue`, `log_queue_listener_start/stop/pump` with `respect_handler_level`; the listener has no worker thread of its own (threads: concurrency wave), the owner calls `pump` or `stop` (stop delivers everything queued first); blocking `dequeue(block)` not built |
| 6 watched file | subset | `watched`: `log_watched_open/changed/reopen/close` over dev and inode (Unix rule of the doc); the Windows no-op reopen is the same code path without effect; `emit` writing is the caller (handler kinds are stream, null, memory) |
| 6 nt event | blocked | `log_nt_event_check`, `log_nt_event_type` are built; the ReportEvent call needs `windows_services` (Windows host, not this one) |
| 3 capture_warnings | subset | `capture`: `log_capture_warnings`, `log_capture_text`, `log_capture_route` (record text of `warnings.formatwarning`, logger `py.warnings`); the hook into the diagnostics showwarning is the caller that calls `log_capture_route` first |
| 5 config | subset | `config`: `log_dict_config` (JSON text of the dict: version 1, formatters, handlers with classes of the logging handlers, loggers, root, disable_existing_loggers, level names or numbers, reference checks), `log_file_config` (INI sections loggers, handlers, formatters, logger_X, handler_X, formatter_X), `log_cfg_apply` (levels, propagate, disabled, stream, null and memory handlers into the tables), `log_listen_config` and `log_listen_serve_one` (length framed payload applied as data, nothing evaluated); `()` factories, `ext://` and `cfg://`, filters, incremental, `style`/`validate`/`defaults` of formatters, `args` of ini handlers and the `verify` callback are not built; classes of other handler kinds are listed in `cfg.deferred` |
| 7 error band | subset | numbers PENDING in the doc; 14590..14605 taken here (the not-implemented code was removed with its stubs) |
| tests | later | formatter styles, rotation naming, hierarchy edge cases, handler errors |
