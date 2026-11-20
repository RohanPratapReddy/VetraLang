# LOGGING LIBRARY SPECIFICATION ($std::logging_lib)

- **NOTE**: Covers the public variables, functions and classes of Python `logging`, `logging.handlers` and `logging.config`. Conventions follow the `$xxx` standard; identifiers are snake_case without digits or hyphens (Python CamelCase function names are mapped to snake_case, classes keep UpperCamel as `$cls`/`$struct`).
- **NOTE (float gate)**: `LogRecord.created`, `relativeCreated` and `Formatter.converter` use `int64` nanoseconds since the Unix epoch and `Duration`; the Python `float` seconds forms are provided only as `created_secs_f64` behind the float gate.
- **NOTE (execution classes)**: record creation, filtering and formatting are `COMPUTE`; handler `emit` on files, sockets, HTTP, SMTP, syslog are `ASYNC` (park the `$routine`, never an OS thread); `QueueHandler` is wait-free `COMPUTE`.

## 1. Purpose and dependencies

Hierarchical named loggers, levels, records, filters, formatters, handlers, adapters and declarative configuration. Relation to `std-debug-library.md` section 10.2: `dlog` is the debug-time sink; `logging_lib` is the production logging facility and `dlog` may be installed as a `Handler`.

| Depends on | Used for |
| :--- | :--- |
| `std-io-library.md`, `std-streams-library.md` | stream and file handlers, `TextIO` |
| `std-fs-library.md` | rotation, `WatchedFileHandler`, file locking |
| `std-time-library.md` | record timestamps, `TimedRotatingFileHandler`, `Formatter` time |
| `std-concurrency-library.md`, `std-sync-library.md` | `QueueListener`, handler locks, `Logger` registry lock |
| `std-strings-and-format-library.md` | `%`-style, `{}`-style and `$`-template formatting |
| `std-serialization-and-marshal-library.md` | socket handler pickle-equivalent framing, `dictConfig` data, `fileConfig` ini parse |
| `std-diagnostics-library.md` | `captureWarnings`, `exc_info` text, stack info |
| network/mail library (`url_tools`, `mail_protocols`, planned) | `HTTPHandler`, `SMTPHandler` transports |

## 2. Module variables and constants

| Python | Vetra | Type | Notes |
| :--- | :--- | :--- | :--- |
| `CRITICAL`, `FATAL` | `LEVEL_CRITICAL`, `LEVEL_FATAL` | `uint32` = 50 | `FATAL` alias |
| `ERROR` | `LEVEL_ERROR` | 40 | |
| `WARNING`, `WARN` | `LEVEL_WARNING`, `LEVEL_WARN` | 30 | `WARN` deprecated alias kept |
| `INFO` | `LEVEL_INFO` | 20 | |
| `DEBUG` | `LEVEL_DEBUG` | 10 | |
| `NOTSET` | `LEVEL_NOTSET` | 0 | |
| `BASIC_FORMAT` | `BASIC_FORMAT` | `str` | `"%(levelname)s:%(name)s:%(message)s"` |
| `lastResort` | `last_resort` | `StderrHandler` | level `WARNING`; used when no handler is found |
| `raiseExceptions` | `raise_exceptions` | `bool` | default true: handler errors call `handle_error` |
| `logThreads`, `logProcesses`, `logMultiprocessing`, `logAsyncioTasks` | `log_threads`, `log_processes`, `log_multiprocessing`, `log_asyncio_tasks` | `bool` | gate collection of the matching record fields |
| `root` | `root_logger` | `RootLogger` | the process root |
| `Logger.manager` | `Logger.manager` | `Manager` | class attribute |
| `__version__`, `__date__`, `__status__`, `__author__`, `_srcfile` | `LIBRARY_VERSION`, `LIBRARY_DATE`, `LIBRARY_STATUS`; `_srcfile` not exposed | `str` | internal `_srcfile` is out of scope |
| `logging.handlers.DEFAULT_TCP_LOGGING_PORT` | `DEFAULT_TCP_LOGGING_PORT` | `uint16` = 9020 | |
| `DEFAULT_UDP_LOGGING_PORT` | `DEFAULT_UDP_LOGGING_PORT` | 9021 | |
| `DEFAULT_HTTP_LOGGING_PORT` | `DEFAULT_HTTP_LOGGING_PORT` | 9022 | |
| `DEFAULT_SOAP_LOGGING_PORT` | `DEFAULT_SOAP_LOGGING_PORT` | 9023 | kept, SOAP transport is a decision (section 9) |
| `SYSLOG_UDP_PORT`, `SYSLOG_TCP_PORT` | `SYSLOG_UDP_PORT`, `SYSLOG_TCP_PORT` | 514 | |
| `logging.config.DEFAULT_LOGGING_CONFIG_PORT` | `DEFAULT_LOGGING_CONFIG_PORT` | 9030 | |
| `logging.config.RESET_ERROR` | `RESET_ERROR` | `int32` | errno of config listener reset |
| `logging.config.IDENTIFIER` | `IDENTIFIER_PATTERN` | `Regex` | identifier validator |
| `logging.handlers.SysLogHandler.LOG_*` facility and priority tables | `SysLogHandler.facility_names`, `priority_names`, `priority_map`, `LOG_EMERG`..`LOG_DEBUG`, `LOG_KERN`..`LOG_LOCAL7` | `uint8` consts | full table of RFC 3164 facilities and priorities |

## 3. Functions (module level)

| Python | Vetra | Signature | Notes |
| :--- | :--- | :--- | :--- |
| `getLogger(name=None)` | `get_logger` | `(Option[str] name) -> Logger` | dotted hierarchy; `None` returns root |
| `getLoggerClass()` | `get_logger_class` | `() -> $type_id` | |
| `setLoggerClass(klass)` | `set_logger_class` | `($type_id klass) -> Result[$void, LoggingError]` | must derive `Logger` (`ERR_LOGGING_BAD_LOGGER_CLASS`) |
| `getLogRecordFactory()` | `get_log_record_factory` | `() -> LogRecordFactory` | |
| `setLogRecordFactory(f)` | `set_log_record_factory` | `(LogRecordFactory f) -> $void` | |
| `makeLogRecord(dict)` | `make_log_record` | `(Map[str, Any] attrs) -> LogRecord` | |
| `basicConfig(**kw)` | `basic_config` | `(BasicConfig kw) -> Result[$void, LoggingError]` | `BasicConfig` fields: `filename, filemode, format, datefmt, style, level, stream, handlers, force, encoding, errors` (`ERR_LOGGING_BASIC_CONFIG_CONFLICT` when `stream` with `filename`, or `handlers` with either) |
| `shutdown(handlerList=_handlerList)` | `shutdown` | `() -> $void` | flush+close all handlers; registered at exit |
| `disable(level=CRITICAL)` | `disable` | `(uint32 level) -> $void` | |
| `getLevelName(level)` | `get_level_name` | `(uint32 level) -> str` | |
| `getLevelNamesMapping()` | `get_level_names_mapping` | `() -> Map[str, uint32]` | |
| `getLevelName(str)` reverse form | `get_level_value` | `(str name) -> Option[uint32]` | split from the polymorphic Python function |
| `addLevelName(level, name)` | `add_level_name` | `(uint32 level, str name) -> $void` | |
| `getHandlerByName(name)` | `get_handler_by_name` | `(str name) -> Option[Handler]` | |
| `getHandlerNames()` | `get_handler_names` | `() -> str[]` | |
| `captureWarnings(capture)` | `capture_warnings` | `(bool capture) -> $void` | routes `diagnostics` warnings to logger `py.warnings` equivalent `vetra.warnings` |
| `debug/info/warning/warn/error/critical/fatal(msg, *args, **kw)` | `debug`, `info`, `warning`, `warn`, `error`, `critical`, `fatal` | `(str msg, LogArgs args) -> $void` | root logger shortcuts; call `basic_config` when root has no handler |
| `exception(msg, *args, exc_info=True)` | `exception` | `(str msg, LogArgs args) -> $void` | `ERROR` with exception text |
| `log(level, msg, *args, **kw)` | `log` | `(uint32 level, str msg, LogArgs args) -> $void` | |
| `currentframe` | `current_frame` | `() -> FrameSummary` | uses `diagnostics` |
| `logging.handlers.*` classes | see section 5 | | |
| `logging.config.dictConfig(config)` | `dict_config` | `(ConfigDict config) -> Result[$void, LoggingError]` | schema 1 only (`version` must be 1, `ERR_LOGGING_CONFIG_BAD_VERSION`) |
| `logging.config.fileConfig(fname, defaults=None, disable_existing_loggers=True, encoding=None)` | `file_config` | `(str|TextIO fname, Option[Map[str, str]] defaults, bool disable_existing_loggers, Option[str] encoding) -> Result[$void, LoggingError]` | ini sections `loggers handlers formatters logger_* handler_* formatter_*` |
| `logging.config.listen(port=..., verify=None)` | `listen_config` | `(uint16 port, Option[VerifyFn] verify) -> Result[ConfigListener, LoggingError]` | `ConfigListener.start/stop` (Thread equivalent) |
| `logging.config.stopListening()` | `stop_listening_config` | `() -> $void` | |
| `logging.config.valid_ident(s)` | `valid_ident` | `(str s) -> bool` | |

## 4. Classes in `logging`

### 4.1 `Logger` (`$cls`)

Attributes: `name`, `level`, `parent`, `propagate` (bool, default true), `handlers` (`Handler[]`), `disabled` (bool), `filters` (`Filter[]`), `manager`, `root`.

| Method | Signature | Notes |
| :--- | :--- | :--- |
| `setLevel` | `(uint32|str level) -> Result[$void, LoggingError]` | `ERR_LOGGING_UNKNOWN_LEVEL` |
| `isEnabledFor` -> `is_enabled_for` | `(uint32 level) -> bool` | cached |
| `getEffectiveLevel` -> `get_effective_level` | `() -> uint32` | |
| `getChild` -> `get_child` | `(str suffix) -> Logger` | |
| `getChildren` -> `get_children` | `() -> Set[Logger]` | immediate children |
| `debug/info/warning/warn/error/critical/fatal` | `(str msg, LogArgs args, LogOptions opts) -> $void` | `LogOptions`: `exc_info, stack_info, stacklevel (uint32), extra (Map[str, Any])` |
| `exception` | `(str msg, LogArgs args, LogOptions opts) -> $void` | `exc_info` default true |
| `log` | `(uint32 level, str msg, LogArgs args, LogOptions opts) -> $void` | non-int level: `ERR_LOGGING_BAD_LEVEL` |
| `findCaller` -> `find_caller` | `(bool stack_info, uint32 stacklevel) -> CallerInfo` | `CallerInfo { str filename; uint32 lineno; str func; Option[str] stack }` |
| `makeRecord` -> `make_record` | `(str name, uint32 level, str fn, uint32 lno, str msg, LogArgs args, Option[ExcInfo] exc_info, Option[str] func, Option[Map[str, Any]] extra, Option[str] sinfo) -> LogRecord` | `extra` key clash: `ERR_LOGGING_EXTRA_KEY_CLASH` |
| `handle` | `(LogRecord record) -> $void` | applies disabled, filters, then `call_handlers` |
| `addHandler` -> `add_handler` / `removeHandler` -> `remove_handler` | `(Handler h) -> $void` | |
| `hasHandlers` -> `has_handlers` | `() -> bool` | walks parents while `propagate` |
| `callHandlers` -> `call_handlers` | `(LogRecord r) -> $void` | falls back to `last_resort` |
| `addFilter` / `removeFilter` / `filter` -> `add_filter`, `remove_filter`, `filter` | `(Filter|FilterFn f) -> $void`; `filter(LogRecord r) -> Result[LogRecord, $void]` | filter may replace the record |
| `_log` | not public | internal |

`RootLogger(level)` (`$cls`, derives `Logger`, name `root`). `PlaceHolder(alogger)` (`$cls`, `loggerMap`, `append(alogger)`) and `Manager(rootnode)` (`$cls`: `root`, `disable`, `emittedNoHandlerWarning`, `loggerDict`, `loggerClass`, `logRecordFactory`; `getLogger` -> `get_logger`, `setLoggerClass` -> `set_logger_class`, `setLogRecordFactory` -> `set_log_record_factory`, `_fixupParents`/`_fixupChildren` internal, `_clear_cache` -> `clear_cache`) are documented classes; their field names become snake_case (`logger_dict`, `emitted_no_handler_warning`, `logger_class`, `log_record_factory`).

### 4.2 `LoggerAdapter`

`LoggerAdapter(logger, extra=None, merge_extra=False)`: attributes `logger`, `extra`, `manager`, `name`. Methods: `process(msg, kwargs) -> (str, LogOptions)`, `debug/info/warning/warn/error/exception/critical/fatal/log`, `isEnabledFor` -> `is_enabled_for`, `setLevel` -> `set_level`, `getEffectiveLevel` -> `get_effective_level`, `hasHandlers` -> `has_handlers`. `StyleAdapter`-style user adapters implement `process`.

### 4.3 `LogRecord`

`LogRecord(name, level, pathname, lineno, msg, args, exc_info, func=None, sinfo=None)`. Attributes (all public): `name`, `msg`, `args`, `levelname`, `levelno`, `pathname`, `filename`, `module`, `exc_info`, `exc_text`, `stack_info`, `lineno`, `funcName` -> `func_name`, `created` (int64 ns), `msecs` (`uint32`), `relativeCreated` -> `relative_created` (int64 ns), `thread` (`uint64`), `threadName` -> `thread_name`, `processName` -> `process_name`, `process` (`uint32`), `taskName` -> `task_name`, `message`, `asctime`. Methods: `getMessage` -> `get_message() -> str` (applies `msg % args` or the configured style), `__repr__` -> `$repr`. `LogRecordFactory` is `$fn(name, level, pathname, lineno, msg, args, exc_info, func, sinfo) -> LogRecord`.

### 4.4 `Formatter` family

| Class | Constructor | Methods and attributes |
| :--- | :--- | :--- |
| `Formatter` | `(fmt=None, datefmt=None, style='%', validate=True, defaults=None)` | `converter` (`(int64 ns) -> TimeParts`), `default_time_format`, `default_msec_format`; `format(record)`, `formatTime` -> `format_time(record, datefmt)`, `formatException` -> `format_exception(exc_info)`, `formatMessage` -> `format_message(record)`, `formatStack` -> `format_stack(stack_info)`, `usesTime` -> `uses_time()`; validation failure `ERR_LOGGING_BAD_FORMAT` |
| `BufferingFormatter` | `(linefmt=None)` | `formatHeader`, `formatFooter`, `format(records)` (snake_case: `format_header`, `format_footer`) |
| `PercentStyle`, `StrFormatStyle`, `StringTemplateStyle` | `(fmt, defaults=None)` | `default_format`, `asctime_format`, `asctime_search`, `validation_pattern`; `usesTime` -> `uses_time`, `validate`, `format(record)`; `_STYLES` -> `STYLES` map |

### 4.5 `Filter`, `Filterer`

`Filter(name='')`: `name`, `nlen`; `filter(record) -> bool|LogRecord`. `Filterer`: `filters`, `addFilter`, `removeFilter`, `filter` (snake_case as 4.1). A `FilterFn` is accepted wherever `Filter` is.

### 4.6 `Handler` family (`logging`)

`Handler(level=NOTSET)`: attributes `level`, `formatter`, `name`, `lock` (`Mutex`), `filters`. Methods: `get_name`, `set_name`, `createLock` -> `create_lock`, `acquire`, `release`, `setLevel` -> `set_level`, `setFormatter` -> `set_formatter`, `flush`, `close`, `handle`, `handleError` -> `handle_error`, `format`, `emit` (abstract), `addFilter`, `removeFilter`, `filter`.

| Class | Constructor | Extra members |
| :--- | :--- | :--- |
| `StreamHandler` | `(stream=None)` | `stream`, `terminator` (default `"\n"`), `setStream` -> `set_stream` (returns old stream or none), `flush`, `emit` |
| `FileHandler` | `(filename, mode='a', encoding=None, delay=False, errors=None)` | `baseFilename` -> `base_filename`, `mode`, `encoding`, `delay`, `errors`, `_open` -> `open_stream`, `close` |
| `NullHandler` | `()` | `emit`, `handle`, `createLock` all no-ops |
| `StderrHandler` (`_StderrHandler`) | `(level)` | `stream` property resolves `sys_runtime` stderr at use time; public here because `last_resort` is |
| `PlaceHolder`, `Manager` | section 4.1 | |

## 5. Classes in `logging.handlers`

| Class | Constructor | Members |
| :--- | :--- | :--- |
| `BaseRotatingHandler` (derives `FileHandler`) | `(filename, mode, encoding=None, delay=False, errors=None)` | `namer`, `rotator`, `shouldRollover` -> `should_rollover(record)`, `doRollover` -> `do_rollover()`, `rotation_filename(name)`, `rotate(source, dest)`, `emit` |
| `RotatingFileHandler` | `(filename, mode='a', maxBytes=0, backupCount=0, encoding=None, delay=False, errors=None)` | `max_bytes`, `backup_count`, `do_rollover`, `should_rollover` |
| `TimedRotatingFileHandler` | `(filename, when='h', interval=1, backupCount=0, encoding=None, delay=False, utc=False, atTime=None, errors=None)` | `when` (`S M H D W0..W6 midnight`), `interval`, `suffix`, `ext_match`, `rollover_at`, `at_time`, `compute_rollover(current_time) -> int64`, `get_files_to_delete() -> str[]`, `do_rollover`, `should_rollover`; bad `when`: `ERR_LOGGING_BAD_WHEN` |
| `WatchedFileHandler` | `(filename, mode='a', encoding=None, delay=False, errors=None)` | `dev`, `ino`, `reopen_if_needed()`, `emit`; Unix inode check, Windows decision: no-op reopen |
| `SocketHandler` | `(host, port)` | `host`, `port`, `address`, `sock`, `closeOnError` -> `close_on_error`, `retryTime` -> `retry_time`, `retryStart/retryMax/retryFactor` -> `retry_start`, `retry_max`, `retry_factor`, `makeSocket` -> `make_socket()`, `createSocket` -> `create_socket()`, `send(bytes)`, `makePickle` -> `make_frame(record) -> bytes` (length-prefixed `$serialize` frame; Python pickle format not produced), `handleError`, `emit`, `close` |
| `DatagramHandler` | `(host, port)` | derives `SocketHandler`; `make_socket` UDP, `send` datagram |
| `SysLogHandler` | `(address=('localhost', 514), facility=LOG_USER, socktype=None)` | `address`, `facility`, `socktype`, `unixsocket`, `ident`, `append_nul`, `encodePriority` -> `encode_priority(facility, priority) -> uint32`, `mapPriority` -> `map_priority(levelname) -> str`, `createSocket` -> `create_socket`, `emit`, `close`; Unix-domain path `/dev/log`; RFC 5424 option: `Rfc5424Formatter` |
| `NTEventLogHandler` | `(appname, dllname=None, logtype='Application')` | decision: Windows-only, registered `ERR_LOGGING_PLATFORM_UNSUPPORTED` off Windows; Windows build maps to `windows_services` event log (`getEventCategory`, `getMessageID`, `emit`, `close`) |
| `SMTPHandler` | `(mailhost, fromaddr, toaddrs, subject, credentials=None, secure=None, timeout=5.0)` | `mailhost`, `mailport`, `username`, `password`, `fromaddr`, `toaddrs`, `subject`, `secure`, `timeout`, `getSubject` -> `get_subject(record)`, `emit` (ASYNC through `mail_protocols`) |
| `BufferingHandler` | `(capacity)` | `capacity`, `buffer`, `shouldFlush` -> `should_flush(record)`, `flush`, `close`, `emit` |
| `MemoryHandler` | `(capacity, flushLevel=ERROR, target=None, flushOnClose=True)` | `flush_level`, `target`, `flush_on_close`, `setTarget` -> `set_target`, `should_flush`, `flush`, `close` |
| `HTTPHandler` | `(host, url, method='GET', secure=False, credentials=None, context=None)` | `host`, `url`, `method`, `secure`, `credentials`, `context`, `mapLogRecord` -> `map_log_record(record) -> Map[str, str]`, `getConnection` -> `get_connection(host, secure)`, `emit` |
| `QueueHandler` | `(queue)` | `queue`, `prepare(record)`, `enqueue(record)`, `emit`, `listener` |
| `QueueListener` | `(queue, *handlers, respect_handler_level=False)` | `queue`, `handlers`, `respect_handler_level`, `_thread` -> `worker`, `dequeue(block)`, `prepare(record)`, `start()`, `handle(record)`, `enqueue_sentinel()`, `stop()`, context-manager `$enter`/`$exit` start and stop |
| `Rfc5424Formatter` (decision: extension, not in Python) | `(fmt, datefmt, style, validate)` | optional structured-data helper for `SysLogHandler`; may be deferred |

## 6. `logging.config` classes

| Class | Constructor and members |
| :--- | :--- |
| `ConvertingMixin` | `convert_with_key(key, value, replace=True)`, `convert(value)` |
| `ConvertingDict` (Map), `ConvertingList`, `ConvertingTuple` | `get`, `pop`, `__getitem__` -> `$index` with lazy `ext://` and `cfg://` conversion |
| `BaseConfigurator` | `CONVERT_PATTERN`, `WORD_PATTERN`, `DOT_PATTERN`, `INDEX_PATTERN`, `DIGIT_PATTERN`, `value_converters`, `importer`, `config`; `resolve(s) -> Any`, `ext_convert`, `cfg_convert`, `convert`, `configure_custom(config)`, `as_tuple(value)` |
| `DictConfigurator` | `configure() -> Result[$void, LoggingError]`, `configure_formatter`, `configure_filter`, `add_filters`, `configure_handler`, `add_handlers`, `common_logger_config`, `configure_logger`, `configure_root` |
| `ConfigStreamHandler` / `ConfigSocketReceiver` | listener internals: `handle`, `serve_until_stopped`, `abort`, `allow_reuse_address`, `request_queue_size`; public through `ConfigListener` |
| ini helpers | `_create_formatters`, `_install_handlers`, `_install_loggers`, `_handle_existing_loggers`, `_resolve`, `_strip_spaces`, `_encoded` are internal and not exposed |

dictConfig keys: `version`, `formatters` (`format`, `datefmt`, `style`, `validate`, `defaults`, `class`), `filters` (`name`, `()` factory), `handlers` (`class`, `level`, `formatter`, `filters`, plus constructor args; `()` factory; Vetra additionally accepts `$type_path` strings in place of dotted paths; `queue` and `listener` keys for `QueueHandler`), `loggers`, `root`, `incremental`, `disable_existing_loggers`.

## 7. Error band and names

Band `E14590..E14609` (**PENDING** registry confirmation; request `R13-LOG-01`). Enum `LoggingError : uint16`:

| Name | Number | Meaning |
| :--- | :--- | :--- |
| `ERR_LOGGING_UNKNOWN_LEVEL` | PENDING | name not in level table |
| `ERR_LOGGING_BAD_LEVEL` | PENDING | level not an integer |
| `ERR_LOGGING_BAD_FORMAT` | PENDING | format string fails style validation |
| `ERR_LOGGING_BAD_LOGGER_CLASS` | PENDING | not a `Logger` subtype |
| `ERR_LOGGING_BASIC_CONFIG_CONFLICT` | PENDING | incompatible `basic_config` arguments |
| `ERR_LOGGING_EXTRA_KEY_CLASH` | PENDING | `extra` overwrites record attribute |
| `ERR_LOGGING_CONFIG_BAD_VERSION` | PENDING | `dict_config` version not 1 |
| `ERR_LOGGING_CONFIG_BAD_VALUE` | PENDING | unresolved `ext://` or `cfg://`, bad key |
| `ERR_LOGGING_CONFIG_PARSE` | PENDING | ini or text parse failure |
| `ERR_LOGGING_BAD_WHEN` | PENDING | invalid rotation `when` |
| `ERR_LOGGING_ROTATE_FAILED` | PENDING | rename or delete failed during rollover |
| `ERR_LOGGING_HANDLER_CLOSED` | PENDING | emit after close |
| `ERR_LOGGING_QUEUE_FULL` | PENDING | `QueueHandler` bounded queue overflow |
| `ERR_LOGGING_LISTENER_STATE` | PENDING | start twice or stop before start |
| `ERR_LOGGING_PLATFORM_UNSUPPORTED` | PENDING | `NTEventLogHandler` off Windows |
| `ERR_LOGGING_TRANSPORT` | PENDING | socket, HTTP or SMTP delivery failure (also routed to `handle_error`) |

Handler failures during `emit` never propagate to the caller when `raise_exceptions` is false; with true they are reported on stderr with the failing record, as Python does.

## 8. Mapping notes

| Python behaviour | Vetra decision |
| :--- | :--- |
| `msg % args` laziness | formatting is performed only after the level check and filters pass |
| `exc_info=True` or tuple | `ExcInfo` is the `diagnostics` `TracebackException` |
| threads | `thread` is the `$routine`/OS thread id, `thread_name` the routine name |
| `multiprocessing` process name | from `concurrency` process API |
| pickle socket framing | `$serialize` length-prefixed frame (4 byte big-endian length), receiver `make_log_record` |
| global `logging._lock` | `RwLock` over the registry; hot path takes no lock thanks to the per-logger level cache |
| `warnings` capture | via `capture_warnings`, see `std-diagnostics-library.md` |

## 9. Decisions

| Item | Decision |
| :--- | :--- |
| `NTEventLogHandler` | Windows-only; stub elsewhere |
| `SOAP` constants | constants kept, no SOAP transport |
| `pickle`-compatible `SocketHandler` payload | not produced; Vetra frame only |
| `logging.config` listener `eval` of received text | not allowed; received payload is parsed as data only, `verify` is mandatory unless bound to loopback |
| `Logger._log`, `_checkLevel`, `_acquireLock`, `_releaseLock`, `_addHandlerRef`, `_removeHandlerByName` | internal, not exposed |

## 10. Examples

```vetra
$import: $std::logging_lib;
$fn:"main"() -> Result[$void, LoggingError] {
    $var: $mut BasicConfig bc <- BasicConfig { level: LEVEL_INFO, format: "%(asctime)s %(levelname)s %(name)s %(message)s" };
    basic_config(bc)?;
    $var: Logger log <- get_logger(Option::Some("app.db"));
    log.info("opened {}", LogArgs::of(path));
    $ret Ok($void);
}
```

```vetra
$var: RotatingFileHandler rh <- RotatingFileHandler::new("app.log", "a", 1048576, 5, Option::None, false, Option::None)?;
get_logger(Option::None).add_handler(rh);
```

## 11. Test list

| Area | Cases |
| :--- | :--- |
| levels | name/value both directions, `add_level_name`, `disable`, effective-level inheritance, `get_level_names_mapping` |
| hierarchy | parents/children, placeholders, `propagate`, `get_child`, `get_children`, `has_handlers` |
| record | every attribute present, `get_message` with args, `extra` clash, `make_log_record` round trip |
| formatter | three styles, `format_time` default and custom, defaults dict, validation failure, `BufferingFormatter` |
| handlers | stream terminator and `set_stream`, file delay open, rotation by size and time (injected clock), `Watched` reopen after move, memory flush by level and capacity, queue plus listener ordering and `respect_handler_level`, null handler, syslog priority encode, socket frame round trip, http and smtp via loopback fakes |
| config | `basic_config` conflict and `force`, `dict_config` full schema incl. incremental and `ext://`/`cfg://`, `file_config` ini, listener `verify` |
| adapter | `process` merge_extra both ways |
| errors | each `ERR_LOGGING_*` triggered once; `raise_exceptions` both values |
| concurrency | 8 routines logging to one `RotatingFileHandler`, no torn lines |


## Additional source libraries: logging observability (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `loguru` | simple logging with sinks | logging module handlers and formatters |
| `structlog` | structured key value logging | logging module structured records |
| `zerolog` | zero allocation json logger for Go | logging module json handler |
| `logrus` | structured logger for Go | logging module |
| `tracing-subscriber` | collects spans and events in Rust | loom observability spans plus logging handlers |
| `env_logger` | log level from environment | logging module configuration from environment |
| `slf4j` | logging facade for Java | logging module facade (loggers, levels) |
| `SLF4J` | logging facade for Java | logging module facade |
| `winston` | transport based logger for Node | logging module handlers |
| `client_golang` | metrics client for Prometheus | loom observability metrics (counter, gauge, histogram) |
| `logfire` | observability client over traces | loom observability traces |
