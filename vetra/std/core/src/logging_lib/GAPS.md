# Logging module: status per section of std-logging-lib-library.md

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 constants, ports, syslog tables | done | `LEVEL_*`, ports, `LOG_*` facility and priority; `last_resort` is the dispatch fallback; mutable flags (`raise_exceptions`, `log_threads`) are not stored |
| 3 module functions | subset | get_logger, level names, disable, basic_config and dict_config checks; no global root state, no shutdown registry, no `capture_warnings` |
| 4.1 Logger, Manager | subset | filters and handlers as closures in `dispatch` (`log_emit[R]`, `log_emit_two[R]`); hierarchy, effective level, is_enabled_for, child name, has_handlers; no filters, no `find_caller`, no `LoggerAdapter` |
| 4.3 LogRecord | subset | fields with span storage; no `extra`, no exc_info |
| 4.4 Formatter | subset | percent style with validation and asctime (utc); `{` and `$` styles blocked |
| 4.6 handlers | subset | stream, null, memory flush logic; file handlers need the file layer |
| 5 rotating, timed rotating | subset | rollover decision, names, interval and next rollover; renames blocked |
| 5 socket, datagram, syslog send, smtp, http, nt event, queue, watched | blocked | stubs (LOG_E_NOT_IMPLEMENTED, nt event: LOG_E_PLATFORM_UNSUPPORTED); needs sockets, threads, os |
| 6 config | blocked | dict_config, file_config, listen: stubs; version check real |
| 7 error band | subset | numbers PENDING in the doc; 14590..14606 taken here |
| tests | later | formatter styles, rotation naming, hierarchy edge cases, handler errors |
