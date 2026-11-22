# db_core module: interfaces and conventions

Facade `vetra/std/db/core/vpi.vtra`, parts `sink errors dialect value bind dsn txn driver container` and the sub-module `wire` (`postgres`, `mysql`, `resp`; import `$sd::core::wire`). Import `$import: $sd::core;` (compile with `--root sd=<vetra>/std/db`). Nothing allocates and nothing touches a network: buffers belong to the caller.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, DbError]`, `DbErrorKind` enum | status `int64` (0 or the code 8030 .. 8047, legacy PEP 249 classes 8001 .. 8010) in `ERR_DB_*` constants | payload enums, generics |
| value enum, `Option` | record `DbVal { kind i s }` (null, int, text, bytes, bool) | enums with payloads |
| `str`, `bytes` | `&[uint8]` slices of caller memory | none needed |
| parameter lists | `DbParam { name val }` slices, `DbPhRef` source list | generics |
| driver classes, pools | `DbPool`, `DbTxn` counters and state machine; `db_execute` builds request bytes and `db_fetch_row` decodes reply bytes through the codecs of `wire/`; opening a connection (`db_connect`) answers `ERR_DB_DRIVER_UNAVAILABLE` | sockets, async |

Functions: `dbs_*` (text sink), `db_error_name`, `db_sqlstate_class/kind`, `db_error_retryable`, `db_dialect_*`, `db_quote_ident`, `db_write_placeholder`, `dbv_*`, `db_ph_next`, `db_bind_rewrite`, `db_bind_values`, `db_inline`, `db_dsn_*`, `db_pct_decode`, `db_txn_*`, `db_isolation_sql`, `db_pool_*`, `db_retry_*`, `db_connect`.

## Value container mapping

* `db_rows_to_container` / `db_rows_from_container` (`core_container` part): a row major `DbVal` table as one record; per column a kind byte run, a signed value run, a length run and a byte run of text and bytes cells; column names as text.
* `db_page_to_container` / `db_page_from_container`: a table page as a byte run plus its content hash address (SHA-256 and length); decoding verifies the hash.

The container is the storage value format only; the in memory values keep their types. Float data would be passed as bit patterns (the container refuses non canonical NaN).

## Wire codecs (`wire/`)

| File | Functions |
| :--- | :--- |
| postgres | dbpg_startup dbpg_query dbpg_extended dbpg_message dbpg_data_row dbpg_error dbpg_ready_status dbpg_command_rows |
| mysql | dbmy_query dbmy_packet dbmy_kind dbmy_lenenc dbmy_text_row dbmy_ok dbmy_error |
| resp | dbrs_command dbrs_reply |
| driver | db_driver_available db_connect db_execute db_fetch_row |

Values never enter SQL text on the PostgreSQL path (Bind carries them); the MySQL text protocol path writes literals through `dbv_write_literal` and refuses a count mismatch. Decoded cells are views into the caller's input buffer.
