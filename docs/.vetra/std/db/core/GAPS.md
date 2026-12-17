# db_core: status of the document sections

Rigorous tests still to write: placeholder scanner corpus (comments, nested quotes, dollar quoting), SQLSTATE table over every class, literal escaping per dialect against real servers, DSN corpus (IPv6, userinfo with escapes), transaction and savepoint state sequences, pool fairness.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 PEP 249 type constructors, value model | subset | null, int64, text, bytes, bool; no floats, decimals, dates |
| 3 to 5 drivers (psycopg, asyncpg, MySQL, Oracle, ODBC) | subset | byte codecs of PostgreSQL v3 (startup, simple and extended query with bound parameters, DataRow, ErrorResponse with SQLSTATE map, ReadyForQuery, CommandComplete), MySQL packets (COM_QUERY, text rows, OK, ERR, length encoded integers) and RESP2 (commands, replies), checked on hand derived byte fixtures (tests `wire`); `db_execute` / `db_fetch_row` over them. Connections, TLS, authentication exchanges (SCRAM, native password), binary formats, COPY and prepared MySQL statements need a socket layer and are not built; Oracle, ODBC, MSSQL have no codec (`ERR_DB_DRIVER_UNAVAILABLE`). The SQLite file format is covered by std/file, not here |
| 5B exceptions and SQLSTATE map | subset | classes and the specific states 40001, 40P01, 57014, 25xxx, 34000, 08xxx |
| 5C connection configuration | subset | URL parser; no percent decoding of fields inside the parser (`db_pct_decode` is separate) |
| PEP 249 / JDBC-style client for PostgreSQL (`pg_client`) | subset | sans-IO connection state machine: SCRAM-SHA-256, MD5, cleartext, trust; simple and extended queries with text parameters; results, errors with SQLSTATE, implicit transactions, cursor and cell readers, NOTIFY messages kept; checked against a SQLite-backed protocol server whose framing and authentication were checked with psql 18.7. No TLS, no sockets, no GSS, no channel binding, no binary format, no prepared statement reuse; MySQL has the codecs only |
| 5C COPY, two step commit, pipeline | blocked | COPY is refused with `ERR_DB_COPY_ABORTED`; the rest needs a connection |
| 6 pool and transaction state machine | subset | counters and states; no waiting, timeouts or idle reaping |
| 8.4 `DbErrorKind` | done | all 18 codes (the two step commit failure is `ERR_DB_TWO_STEP_COMMIT_FAILED`) |
| bound parameters | done | five styles plus dollar; quotes, comments, casts, percent doubling; dollar quoted strings are not scanned |

## Value container mapping

| Stored | Domain / subtype | What remains |
| :--- | :--- | :--- |
| result set columns | scalar dense runs (signed 64, unsigned lengths) and byte runs | row major cells only; no per column schema types beyond DBV kinds; text cells are opaque bytes (no utf8 check) |
| table pages | byte run + address (content hash) | no page header model: the module has no page format, the caller supplies the bytes |
