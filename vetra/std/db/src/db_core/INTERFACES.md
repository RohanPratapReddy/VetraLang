# db_core module: interfaces and conventions

Facade `../db_core.vtra`, parts `sink errors dialect value bind dsn txn driver`. Import `$import: $sd::db_core;` (compile with `--root sd=<vetra>/std/db/src`). Nothing allocates and nothing touches a network: buffers belong to the caller.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, DbError]`, `DbErrorKind` enum | status `int64` (0 or the code 8030 .. 8047, legacy PEP 249 classes 8001 .. 8010) in `ERR_DB_*` constants | payload enums, generics |
| value enum, `Option` | record `DbVal { kind i s }` (null, int, text, bytes, bool) | enums with payloads |
| `str`, `bytes` | `&[uint8]` slices of caller memory | none needed |
| parameter lists | `DbParam { name val }` slices, `DbPhRef` source list | generics |
| driver classes, pools | `DbPool`, `DbTxn` counters and state machine; driver calls return `ERR_DB_DRIVER_UNAVAILABLE` | sockets, async |

Functions: `dbs_*` (text sink), `db_error_name`, `db_sqlstate_class/kind`, `db_error_retryable`, `db_dialect_*`, `db_quote_ident`, `db_write_placeholder`, `dbv_*`, `db_ph_next`, `db_bind_rewrite`, `db_bind_values`, `db_inline`, `db_dsn_*`, `db_pct_decode`, `db_txn_*`, `db_isolation_sql`, `db_pool_*`, `db_retry_*`, `db_connect`.
