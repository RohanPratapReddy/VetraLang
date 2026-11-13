# STANDARD DATABASE DRIVERS & DB-API 2.0 PACKAGE ($std::db / pkg: std-db)

- **NOTE**: This specification defines **`std-db` (`$std::db` / `$std::dbapi`)** — Vetra's compiler-embedded **`$default`** standard library package (`#113`–`#116`) covering **PEP 249 (DB-API 2.0)** interfaces, production SQL engine drivers (`Psycopg2/3`, `asyncpg`, `PyMySQL`, `mysqlclient`, `mysql-connector-python`, `sqlite3`, `python-oracledb`, `pyodbc`), **SQLAlchemy Core+ORM**, **Peewee / Tortoise / Pony / SQLObject** (plus expanded Django ORM in [`std-backend-orm-auth-library.md`](../backend/std-backend-orm-auth-library.md)), **NoSQL / Wide-Column / KV / Graph** (`PyMongo`, `MongoEngine`, `redis-py`, `cassandra-driver`, `neo4j`), and local persistence (`shelve`/`dbm`), all powered at runtime by [`database-engine.md`](../../engines/database-engine.md) (`SimdBPlusPageIndex`, `S3FifoBufferPool`, `ZeroCopyWireFramer`, `EpochMvccStore`, `VmemDbOptimizer`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

> **PENDING CONVENTION (R2-F4-01)**: owned trait-object notation. Round-1 text used Rust's `Box<dyn Trait>`; conventions define `dyn Trait` (std-generics section 8) but not an owning wrapper spelling. This file writes `$own dyn Trait` for an owned erased value and `&mut dyn Trait` / `&dyn Trait` for borrowed ones.

> **PENDING CONVENTION (R2-F4-02)**: "awaited-form" signatures for non-`Async*` driver classes (section 8.1). Needs owner confirmation that a sync-looking `$mtd` that performs I/O is implicitly an ASYNC call whose `$handle` is awaited at the call site.

## Table of contents

1. Package manifest; 2. PEP 249 contract; 3. PostgreSQL (psycopg, asyncpg); 4. MySQL/MariaDB; 5. Oracle, ODBC, embedded bridges; 5B. PEP 249 module globals, exception tree, SQLSTATE map; 5C. extended driver surfaces (row factories, COPY, LISTEN/NOTIFY, two-phase, retry); 6. pool/transaction `$stmac` and `$export`; 7. worked example; 8. extended reference (8.1 execution classes, 8.2 ownership, 8.3 edge cases, 8.4 `DbErrorKind`, 8.5 security, 8.6 platform, 8.7 migration, 8.8 tests, 8.9 links)

---

# 1. PACKAGE MANIFEST (`$pkg`) & MODULAR COLLECTION

| # | Package File | Primary Module(s) | Core Capabilities |
| :- | :--- | :--- | :--- |
| **1** | [`std-db-library.md`](std-db-library.md) | `$std::db`, `$std::dbapi`, `$std::psycopg`, `$std::asyncpg`, `$std::pymysql`, `$std::mysqlclient`, `$std::mysql_connector`, `$std::oracledb`, `$std::pyodbc` | PEP 249 DB-API 2.0 sync/async contracts, PostgreSQL (`psycopg` 2/3 + `asyncpg`), MySQL/MariaDB (`PyMySQL`, `mysqlclient`, `mysql-connector-python`), Oracle (`python-oracledb`), ODBC/MSSQL (`pyodbc`), `$std::sqlite`/`$std::shelve`/`$std::dbm` re-exports |
| **2** | [`std-db-sqlalchemy-library.md`](std-db-sqlalchemy-library.md) | `$std::sqlalchemy` (`core`, `orm`, `asyncio`, `alembic`) | SQLAlchemy 2.x Core (`Engine`/`AsyncEngine`/`MetaData`/`Table`/`select`/`insert`/`update`/`delete`/Types/Pools) + Declarative ORM (`DeclarativeBase`/`Mapped`/`Session`/`AsyncSession`/Eager Loaders/Hybrid/Alembic) |
| **3** | [`std-db-orm-library.md`](std-db-orm-library.md) | `$std::orm`, `$std::peewee`, `$std::tortoise`, `$std::pony`, `$std::sqlobject` | Lightweight & async ORMs (`Peewee`, async-first `Tortoise ORM`, generator-AST SQL compiler `Pony ORM`, `SQLObject`) + Django ORM bridge (`$std::backend::orm`) |
| **4** | [`std-db-nosql-library.md`](std-db-nosql-library.md) | `$std::nosql`, `$std::pymongo`, `$std::mongoengine`, `$std::redis`, `$std::cassandra`, `$std::neo4j` | MongoDB (`PyMongo` + `MongoEngine` ODM + `GridFS` + `ChangeStream`), Redis (`redis-py` + `redis.asyncio` + `Pipeline`/`PubSub`/`Streams`/`Sentinel`/`Cluster`), Cassandra (`Cluster`/`Session`/`Batch`/`ConsistencyLevel`/`cqlengine`), Neo4j (`GraphDatabase`/`Driver`/`Session`/`Cypher`/`Graph`/`Node`/`Relationship`/`Path`) |

```vetra
$pkg: "std-db" {
    $version: "2.0.0";
    $scope:   $default;
    $members: [
        "std-db-library.md",
        "std-db-sqlalchemy-library.md",
        "std-db-orm-library.md",
        "std-db-nosql-library.md"
    ];
    $bridges: [
        "std-backend-orm-auth-library.md",
        "std-file-sqlite-hdf5-binary-library.md"
    ];
    $errors:  "E8001..E8022";
    $error_enums: ["DbErrorKind"];   # E8030..E8049; SqlAlchemyError E8050..E8069 lives in std-db-sqlalchemy-library.md
}
```

---

# 2. PYTHON PEP 249 (DB-API 2.0) CONTRACT (`$std::dbapi`)

Zero-overhead trait contract implemented across every SQL driver with strict `$vmem.$tier2_dram` cursor row buffers and parameterized binding preventing SQL injection (`E8009` `DbProgrammingError`):

```vetra
$enum: DbApiParamStyle    { qmark, numeric, named, format, pyformat }
$enum: DbApiIsolationLevel { ReadUncommitted, ReadCommitted, RepeatableRead, Serializable, Autocommit }
$enum: DbApiTypeTag       { STRING, BINARY, NUMBER, DATETIME, ROWID, JSON, UUID, ARRAY }

$struct: DbApiColumnDesc {
    str name;
    DbApiTypeTag type_code;
    Option[u64] display_size;
    Option[u64] internal_size;
    Option[i32] precision;
    Option[i32] scale;
    bool null_ok;
}

$struct: DbPoolStats {
    u32 pool_size;
    u32 pool_available;
    u32 requests_waiting;
    u64 usage_ms;
    u64 reconnect_count;
}

$trait: DbApiCursor {
    $fn:"description"($self_ref) -> Option[$list[DbApiColumnDesc]];
    $fn:"rowcount"($self_ref) -> i64;
    $fn:"arraysize"($self_ref) -> u32;
    $fn:"set_arraysize"(&mut self, u32 size) -> void;
    $fn:"execute"(&mut self, str operation, Option[Any] parameters <- None) -> Result[&mut Self, DbError];
    $fn:"executemany"(&mut self, str operation, &$list[Any] seq_of_parameters) -> Result[&mut Self, DbError];
    $fn:"callproc"(&mut self, str procname, Option[&$list[Any]] parameters <- None) -> Result[$list[Any], DbError];
    $fn:"fetchone"(&mut self) -> Result[Option[$list[Any]], DbError];
    $fn:"fetchmany"(&mut self, Option[u32] size <- None) -> Result[$list[$list[Any]], DbError];
    $fn:"fetchall"(&mut self) -> Result[$list[$list[Any]], DbError];
    $fn:"nextset"(&mut self) -> Result[bool, DbError];
    $fn:"close"(&mut self) -> void;
}

$trait: DbApiConnection {
    $fn:"cursor"(&mut self) -> Result[$own dyn DbApiCursor, DbError];
    $fn:"commit"(&mut self) -> Result[void, DbError];
    $fn:"rollback"(&mut self) -> Result[void, DbError];
    $fn:"close"(&mut self) -> void;
}

$trait: AsyncDbApiCursor {
    $async $fn:"execute"(&mut self, str operation, Option[Any] parameters <- None) -> Result[&mut Self, DbError];
    $async $fn:"executemany"(&mut self, str operation, &$list[Any] seq_of_parameters) -> Result[&mut Self, DbError];
    $async $fn:"fetchone"(&mut self) -> Result[Option[$list[Any]], DbError];
    $async $fn:"fetchmany"(&mut self, Option[u32] size <- None) -> Result[$list[$list[Any]], DbError];
    $async $fn:"fetchall"(&mut self) -> Result[$list[$list[Any]], DbError];
    $async $fn:"aclose"(&mut self) -> void;
}

$trait: AsyncDbApiConnection {
    $async $fn:"commit"(&mut self) -> Result[void, DbError];
    $async $fn:"rollback"(&mut self) -> Result[void, DbError];
    $async $fn:"aclose"(&mut self) -> void;
}
```

---

# 3. POSTGRESQL DRIVERS: `psycopg` (`psycopg2`/`psycopg3`) & `asyncpg`

```vetra
# ==========================================
# A. Psycopg 2 / 3 (Sync & Async + COPY + Pipeline + sql.SQL)
# ==========================================
$enum: PsycopgRowKind { TupleRow, DictRow, ClassRow, ScalarRow, KwargsRow }
$enum: PsycopgTxStatus { Idle, Active, InTrans, InError, Unknown }

$struct: PgNotify {
    i32 pid;
    str channel;
    str payload;
}

$struct: TwoPhaseTransactionId {
    i32 format_id;
    str gtrid;
    str bqual;
}

$cls: "SqlFragment"    { $static $method: "new"(str text) -> SqlFragment; }
$cls: "SqlPlaceholder" { $static $method: "new"(Option[str] name <- None) -> SqlPlaceholder; }
$cls: "SqlLiteral"     { $static $method: "new"(Any obj) -> SqlLiteral; }
$cls: "SqlIdentifier"  { $static $method: "new"(&$list[str] strings) -> SqlIdentifier; }
$cls: "SqlComposed"    {
    $mtd:"as_string"($self_ref, &PsycopgConnection conn) -> str;
    $mtd:"join"($self_ref, &$list[SqlComposed] seq) -> SqlComposed;
}

$cls: "PsycopgCopy" {
    $mtd:"write"(&mut self, &$buf[u8] buffer) -> Result[void, DbOperationalError];
    $mtd:"write_row"(&mut self, &$list[Any] row) -> Result[void, DbDataError];
    $mtd:"read"(&mut self) -> Result[Option[$buf[u8]], DbOperationalError];
    $mtd:"read_row"(&mut self) -> Result[Option[$list[Any]], DbOperationalError];
    $mtd:"rows"(&mut self) -> $list[$list[Any]];
    $mtd:"set_types"(&mut self, &$list[str] types) -> void;
}

$cls: "AsyncPsycopgCopy" {
    $async $mtd:"write"(&mut self, &$buf[u8] buffer) -> Result[void, DbOperationalError];
    $async $mtd:"write_row"(&mut self, &$list[Any] row) -> Result[void, DbDataError];
    $async $mtd:"read"(&mut self) -> Result[Option[$buf[u8]], DbOperationalError];
    $async $mtd:"read_row"(&mut self) -> Result[Option[$list[Any]], DbOperationalError];
}

$cls: "PsycopgPipeline" {
    $static $method: "is_supported"() -> bool;
    $mtd:"sync"(&mut self) -> Result[void, DbOperationalError];
}

$cls: "AsyncPsycopgPipeline" {
    $async $mtd:"sync"(&mut self) -> Result[void, DbOperationalError];
}

$cls: "PsycopgCursor" $impl DbApiCursor {
    $field: Option[$list[DbApiColumnDesc]] description;
    $field: i64 rowcount;
    $field: u32 arraysize;
    $field: Option[Any] statusmessage;
    $mtd:"execute"(&mut self, str query, Option[Any] params <- None, Option[bool] prepare <- None, bool binary <- false) -> Result[&mut PsycopgCursor, DbError];
    $mtd:"executemany"(&mut self, str query, &$list[Any] params_seq, bool returning <- false) -> Result[&mut PsycopgCursor, DbError];
    $mtd:"stream"(&mut self, str query, Option[Any] params <- None, u32 size <- 1u32) -> $list[$list[Any]];
    $mtd:"copy"(&mut self, str statement) -> Result[PsycopgCopy, DbError];
    $mtd:"fetchone"(&mut self) -> Result[Option[Any], DbError];
    $mtd:"fetchmany"(&mut self, u32 size <- 1u32) -> Result[$list[Any], DbError];
    $mtd:"fetchall"(&mut self) -> Result[$list[Any], DbError];
    $mtd:"scroll"(&mut self, i64 value, str mode <- "relative") -> Result[void, DbError];
    $mtd:"close"(&mut self) -> void;
}

$cls: "PsycopgServerCursor" {
    $field: Option[str] name;
    $field: bool scrollable;
    $field: bool withhold;
    $field: u32 itersize;
    $mtd:"execute"(&mut self, str query, Option[Any] params <- None) -> Result[&mut PsycopgServerCursor, DbError];
    $mtd:"fetchmany"(&mut self, Option[u32] size <- None) -> Result[$list[Any], DbError];
    $mtd:"close"(&mut self) -> void;
}

$cls: "PsycopgClientCursor" { $field: i64 rowcount; $mtd:"mogrify"($self_ref, str query, Option[Any] params <- None) -> str; }
$cls: "PsycopgRawCursor"    { $field: i64 rowcount; $mtd:"execute"(&mut self, str query, Option[Any] params <- None) -> Result[&mut PsycopgRawCursor, DbError]; }

$cls: "AsyncPsycopgCursor" $impl AsyncDbApiCursor {
    $field: i64 rowcount;
    $async $mtd:"execute"(&mut self, str query, Option[Any] params <- None, Option[bool] prepare <- None, bool binary <- false) -> Result[&mut AsyncPsycopgCursor, DbError];
    $async $mtd:"executemany"(&mut self, str query, &$list[Any] params_seq, bool returning <- false) -> Result[&mut AsyncPsycopgCursor, DbError];
    $async $mtd:"copy"(&mut self, str statement) -> Result[AsyncPsycopgCopy, DbError];
    $async $mtd:"fetchone"(&mut self) -> Result[Option[Any], DbError];
    $async $mtd:"fetchmany"(&mut self, u32 size <- 1u32) -> Result[$list[Any], DbError];
    $async $mtd:"fetchall"(&mut self) -> Result[$list[Any], DbError];
    $async $mtd:"aclose"(&mut self) -> void;
}

$cls: "PsycopgConnection" $impl DbApiConnection {
    $field: bool autocommit;
    $field: DbApiIsolationLevel isolation_level;
    $field: bool read_only;
    $field: bool deferrable;
    $field: bool closed;
    $static $method: "connect"(str conninfo, bool autocommit <- false, PsycopgRowKind row_factory <- PsycopgRowKind::TupleRow) -> Result[PsycopgConnection, DbOperationalError];
    $mtd:"cursor"(&mut self, Option[str] name <- None, bool binary <- false, PsycopgRowKind row_factory <- PsycopgRowKind::TupleRow) -> Result[PsycopgCursor, DbError];
    $mtd:"execute"(&mut self, str query, Option[Any] params <- None) -> Result[PsycopgCursor, DbError];
    $mtd:"transaction"(&mut self, Option[str] savepoint_name <- None, bool force_rollback <- false) -> Result[void, DbError];
    $mtd:"pipeline"(&mut self) -> Result[PsycopgPipeline, DbError];
    $mtd:"notifies"(&mut self, Option[f64] timeout <- None) -> $list[PgNotify];
    $mtd:"xid"(&self, i32 format_id, str gtrid, str bqual) -> TwoPhaseTransactionId;
    $mtd:"tpc_begin"(&mut self, TwoPhaseTransactionId xid) -> Result[void, DbError];
    $mtd:"tpc_prepare"(&mut self) -> Result[void, DbError];
    $mtd:"tpc_commit"(&mut self, Option[TwoPhaseTransactionId] xid <- None) -> Result[void, DbError];
    $mtd:"tpc_rollback"(&mut self, Option[TwoPhaseTransactionId] xid <- None) -> Result[void, DbError];
    $mtd:"commit"(&mut self) -> Result[void, DbError];
    $mtd:"rollback"(&mut self) -> Result[void, DbError];
    $mtd:"close"(&mut self) -> void;
}

$cls: "AsyncPsycopgConnection" $impl AsyncDbApiConnection {
    $field: bool autocommit;
    $field: bool closed;
    $static $async $method: "connect"(str conninfo, bool autocommit <- false, PsycopgRowKind row_factory <- PsycopgRowKind::TupleRow) -> Result[AsyncPsycopgConnection, DbOperationalError];
    $async $mtd:"cursor"(&mut self, Option[str] name <- None, bool binary <- false) -> Result[AsyncPsycopgCursor, DbError];
    $async $mtd:"execute"(&mut self, str query, Option[Any] params <- None) -> Result[AsyncPsycopgCursor, DbError];
    $async $mtd:"pipeline"(&mut self) -> Result[AsyncPsycopgPipeline, DbError];
    $async $mtd:"commit"(&mut self) -> Result[void, DbError];
    $async $mtd:"rollback"(&mut self) -> Result[void, DbError];
    $async $mtd:"aclose"(&mut self) -> void;
}

$cls: "PsycopgConnectionPool" {
    $static $method: "new"(str conninfo, u32 min_size <- 4u32, u32 max_size <- 16u32, f64 timeout <- 30.0) -> Result[PsycopgConnectionPool, DbOperationalError];
    $mtd:"connection"(&mut self, Option[f64] timeout <- None) -> Result[PsycopgConnection, DbOperationalError];
    $mtd:"get_stats"($self_ref) -> DbPoolStats;
    $mtd:"resize"(&mut self, u32 min_size, u32 max_size) -> void;
    $mtd:"close"(&mut self) -> void;
}

$cls: "AsyncPsycopgConnectionPool" {
    $static $method: "new"(str conninfo, u32 min_size <- 4u32, u32 max_size <- 16u32, f64 timeout <- 30.0) -> Result[AsyncPsycopgConnectionPool, DbOperationalError];
    $async $mtd:"connection"(&mut self, Option[f64] timeout <- None) -> Result[AsyncPsycopgConnection, DbOperationalError];
    $async $mtd:"open"(&mut self, bool wait <- true) -> Result[void, DbOperationalError];
    $async $mtd:"close"(&mut self) -> void;
}

$fn:"psycopg_connect"(str conninfo, bool autocommit <- false) -> Result[PsycopgConnection, DbOperationalError];
$fn:"psycopg_sql"(str template) -> SqlFragment;
$fn:"psycopg_literal"(Any value) -> SqlLiteral;
$fn:"psycopg_identifier"(&$list[str] parts) -> SqlIdentifier;

# ==========================================
# B. asyncpg High-Throughput Async Binary PostgreSQL Driver
# ==========================================
$struct: AsyncpgServerVersion { u16 major; u16 minor; u16 micro; str releaselevel; }

$cls: "AsyncpgRecord" {
    $mtd:"get"($self_ref, str key, Option[Any] default_val <- None) -> Option[Any];
    $mtd:"keys"($self_ref) -> $list[str];
    $mtd:"values"($self_ref) -> $list[Any];
    $mtd:"items"($self_ref) -> $list[(str, Any)];
}

$cls: "AsyncpgPreparedStatement" {
    $mtd:"get_query"($self_ref) -> str;
    $mtd:"get_attributes"($self_ref) -> $list[DbApiColumnDesc];
    $async $mtd:"fetch"(&mut self, &$list[Any] args, Option[f64] timeout <- None) -> Result[$list[AsyncpgRecord], DbError];
    $async $mtd:"fetchrow"(&mut self, &$list[Any] args) -> Result[Option[AsyncpgRecord], DbError];
    $async $mtd:"fetchval"(&mut self, &$list[Any] args, u32 column <- 0u32) -> Result[Option[Any], DbError];
    $async $mtd:"executemany"(&mut self, &$list[$list[Any]] args) -> Result[void, DbError];
}

$cls: "AsyncpgCursor" {
    $async $mtd:"fetch"(&mut self, u32 n, Option[f64] timeout <- None) -> Result[$list[AsyncpgRecord], DbError];
    $async $mtd:"fetchrow"(&mut self, Option[f64] timeout <- None) -> Result[Option[AsyncpgRecord], DbError];
    $async $mtd:"forward"(&mut self, u32 n) -> Result[u64, DbError];
}

$cls: "AsyncpgTransaction" {
    $async $mtd:"start"(&mut self) -> Result[void, DbError];
    $async $mtd:"commit"(&mut self) -> Result[void, DbError];
    $async $mtd:"rollback"(&mut self) -> Result[void, DbError];
}

$cls: "AsyncpgConnection" {
    $async $mtd:"execute"(&mut self, str query, &$list[Any] args <- []) -> Result[str, DbError];
    $async $mtd:"executemany"(&mut self, str command, &$list[$list[Any]] args) -> Result[void, DbError];
    $async $mtd:"fetch"(&mut self, str query, &$list[Any] args <- []) -> Result[$list[AsyncpgRecord], DbError];
    $async $mtd:"fetchrow"(&mut self, str query, &$list[Any] args <- []) -> Result[Option[AsyncpgRecord], DbError];
    $async $mtd:"fetchval"(&mut self, str query, &$list[Any] args <- [], u32 column <- 0u32) -> Result[Option[Any], DbError];
    $async $mtd:"prepare"(&mut self, str query, Option[str] name <- None) -> Result[AsyncpgPreparedStatement, DbError];
    $async $mtd:"cursor"(&mut self, str query, &$list[Any] args <- [], u32 prefetch <- 50u32) -> Result[AsyncpgCursor, DbError];
    $mtd:"transaction"(&mut self, str isolation <- "read_committed", bool readonly <- false, bool deferrable <- false) -> AsyncpgTransaction;
    $async $mtd:"copy_records_to_table"(&mut self, str table_name, &$list[$list[Any]] records, Option[&$list[str]] columns <- None) -> Result[str, DbError];
    $async $mtd:"copy_from_query"(&mut self, str query, &$buf[u8] output, str format <- "csv") -> Result[str, DbError];
    $async $mtd:"set_type_codec"(&mut self, str typename, fn(&$buf[u8]) -> Any encoder, fn(&$buf[u8]) -> Any decoder, str format <- "text") -> Result[void, DbError];
    $async $mtd:"add_listener"(&mut self, str channel, fn(&AsyncpgConnection, i32, str, str) -> void callback) -> Result[void, DbError];
    $async $mtd:"remove_listener"(&mut self, str channel) -> Result[void, DbError];
    $mtd:"get_server_version"($self_ref) -> AsyncpgServerVersion;
    $async $mtd:"close"(&mut self) -> void;
}

$cls: "AsyncpgPool" {
    $async $mtd:"acquire"(&mut self, Option[f64] timeout <- None) -> Result[AsyncpgConnection, DbOperationalError];
    $async $mtd:"release"(&mut self, AsyncpgConnection conn) -> void;
    $async $mtd:"execute"(&mut self, str query, &$list[Any] args <- []) -> Result[str, DbError];
    $async $mtd:"fetch"(&mut self, str query, &$list[Any] args <- []) -> Result[$list[AsyncpgRecord], DbError];
    $async $mtd:"fetchrow"(&mut self, str query, &$list[Any] args <- []) -> Result[Option[AsyncpgRecord], DbError];
    $async $mtd:"close"(&mut self) -> void;
}

$async $fn:"asyncpg_connect"(Option[str] dsn <- None, Option[str] host <- None, u16 port <- 5432u16, Option[str] user <- None, Option[str] password <- None, Option[str] database <- None) -> Result[AsyncpgConnection, DbOperationalError];
$async $fn:"asyncpg_create_pool"(Option[str] dsn <- None, u32 min_size <- 10u32, u32 max_size <- 10u32) -> Result[AsyncpgPool, DbOperationalError];
```

---

# 4. MYSQL & MARIADB (`PyMySQL`, `mysqlclient`, `mysql-connector-python`)

```vetra
# ==========================================
# A. PyMySQL (Pure Vetra / Zero C-FFI Dependencies)
# ==========================================
$cls: "PyMySqlCursor"     $impl DbApiCursor { $field: i64 rowcount; $field: Option[i64] lastrowid; $mtd:"execute"(&mut self, str query, Option[Any] args <- None) -> Result[&mut PyMySqlCursor, DbError]; $mtd:"fetchall"(&mut self) -> Result[$list[$list[Any]], DbError]; $mtd:"close"(&mut self) -> void; }
$cls: "PyMySqlDictCursor" $impl DbApiCursor { $field: i64 rowcount; $mtd:"fetchall"(&mut self) -> Result[$list[$dict[str, Any]], DbError]; $mtd:"close"(&mut self) -> void; }
$cls: "PyMySqlSSCursor"     { $mtd:"read_next"(&mut self) -> Result[Option[$list[Any]], DbError]; $mtd:"close"(&mut self) -> void; }
$cls: "PyMySqlSSDictCursor" { $mtd:"read_next"(&mut self) -> Result[Option[$dict[str, Any]], DbError]; $mtd:"close"(&mut self) -> void; }

$cls: "PyMySqlConnection" $impl DbApiConnection {
    $field: bool open;
    $field: str charset;
    $static $method: "connect"(str host, u16 port <- 3306u16, str user <- "", str password <- "", str database <- "", bool autocommit <- false) -> Result[PyMySqlConnection, DbOperationalError];
    $mtd:"cursor"(&mut self) -> Result[PyMySqlCursor, DbError];
    $mtd:"dict_cursor"(&mut self) -> Result[PyMySqlDictCursor, DbError];
    $mtd:"ping"(&mut self, bool reconnect <- true) -> Result[void, DbOperationalError];
    $mtd:"select_db"(&mut self, str db) -> Result[void, DbError];
    $mtd:"escape"($self_ref, str value) -> str;
    $mtd:"commit"(&mut self) -> Result[void, DbError];
    $mtd:"rollback"(&mut self) -> Result[void, DbError];
    $mtd:"close"(&mut self) -> void;
}

$fn:"pymysql_connect"(str host, u16 port <- 3306u16, str user <- "", str password <- "", str database <- "", bool autocommit <- false) -> Result[PyMySqlConnection, DbOperationalError];
$fn:"pymysql_escape_string"(str s) -> str;

# ==========================================
# B. mysqlclient (MySQLdb High-Speed C-API Client)
# ==========================================
$cls: "MySqlDbCursor"     $impl DbApiCursor { $field: i64 rowcount; $field: i64 lastrowid; $mtd:"fetchall"(&mut self) -> Result[$list[$list[Any]], DbError]; $mtd:"close"(&mut self) -> void; }
$cls: "MySqlDbDictCursor"   { $mtd:"fetchall"(&mut self) -> Result[$list[$dict[str, Any]], DbError]; }
$cls: "MySqlDbSSCursor"     { $mtd:"fetchone"(&mut self) -> Result[Option[$list[Any]], DbError]; }
$cls: "MySqlDbSSDictCursor" { $mtd:"fetchone"(&mut self) -> Result[Option[$dict[str, Any]], DbError]; }

$cls: "MySqlDbConnection" $impl DbApiConnection {
    $mtd:"cursor"(&mut self) -> Result[MySqlDbCursor, DbError];
    $mtd:"autocommit"(&mut self, bool on) -> void;
    $mtd:"query"(&mut self, str q) -> Result[void, DbError];
    $mtd:"store_result"(&mut self) -> Result[$list[$list[Any]], DbError];
    $mtd:"commit"(&mut self) -> Result[void, DbError];
    $mtd:"rollback"(&mut self) -> Result[void, DbError];
    $mtd:"close"(&mut self) -> void;
}

$fn:"mysqldb_connect"(str host <- "localhost", str user <- "", str passwd <- "", str db <- "", u16 port <- 3306u16) -> Result[MySqlDbConnection, DbOperationalError];

# ==========================================
# C. mysql-connector-python (Oracle Official Client & Pool)
# ==========================================
$struct: MySqlConnectorConfig {
    str host;
    u16 port;
    str user;
    str password;
    str database;
    bool use_pure;
    bool autocommit;
    u32 pool_size;
    str pool_name;
}

$cls: "MySqlConnectorCursor"         $impl DbApiCursor { $field: i64 rowcount; $field: Option[i64] lastrowid; $mtd:"execute"(&mut self, str op, Option[Any] params <- None, bool multi <- false) -> Result[&mut MySqlConnectorCursor, DbError]; $mtd:"close"(&mut self) -> void; }
$cls: "MySqlConnectorCursorDict"     { $mtd:"fetchall"(&mut self) -> Result[$list[$dict[str, Any]], DbError]; }
$cls: "MySqlConnectorCursorPrepared" { $mtd:"execute"(&mut self, str op, Option[&$list[Any]] params <- None) -> Result[void, DbError]; }

$cls: "MySqlConnectorConnection" $impl DbApiConnection {
    $mtd:"is_connected"($self_ref) -> bool;
    $mtd:"cursor"(&mut self, bool buffered <- false, bool raw <- false, bool prepared <- false, bool dictionary <- false) -> Result[MySqlConnectorCursor, DbError];
    $mtd:"start_transaction"(&mut self, bool consistent_snapshot <- false, DbApiIsolationLevel isolation <- DbApiIsolationLevel::RepeatableRead, bool readonly <- false) -> Result[void, DbError];
    $mtd:"commit"(&mut self) -> Result[void, DbError];
    $mtd:"rollback"(&mut self) -> Result[void, DbError];
    $mtd:"close"(&mut self) -> void;
}

$cls: "CMysqlConnection" { $mtd:"cmd_query"(&mut self, str query) -> Result[Any, DbError]; }

$cls: "MySqlConnectorPool" {
    $static $method: "new"(MySqlConnectorConfig cfg) -> Result[MySqlConnectorPool, DbOperationalError];
    $mtd:"get_connection"(&mut self) -> Result[MySqlConnectorConnection, DbOperationalError];
    $mtd:"set_config"(&mut self, MySqlConnectorConfig cfg) -> Result[void, DbError];
}

$fn:"mysql_connector_connect"(MySqlConnectorConfig cfg) -> Result[MySqlConnectorConnection, DbOperationalError];
```

---

# 5. ORACLE (`python-oracledb`), ODBC / MSSQL (`pyodbc`) & EMBEDDED `$std::sqlite`/`$std::shelve`/`$std::dbm` BRIDGES

```vetra
# ==========================================
# A. python-oracledb (Thin Default & Thick OCI Modes, SODA, AQ, Vector)
# ==========================================
$enum: OracleDriverMode { Thin, Thick }
$enum: OracleAuthMode   { AuthDefault, AuthSysdba, AuthSysoper, AuthSysasm, AuthSysbackup }

$cls: "OracleLob" {
    $mtd:"read"(&self, u64 offset <- 1u64, Option[u64] amount <- None) -> Result[Any, DbOperationalError];
    $mtd:"write"(&mut self, Any data, u64 offset <- 1u64) -> Result[void, DbOperationalError];
    $mtd:"size"($self_ref) -> Result[u64, DbError];
    $mtd:"trim"(&mut self, u64 new_size <- 0u64) -> Result[void, DbError];
}

$cls: "OracleVar"          { $mtd:"getvalue"($self_ref, u32 pos <- 0u32) -> Any; $mtd:"setvalue"(&mut self, u32 pos, Any val) -> void; }
$cls: "OracleDbObject"     { $mtd:"aslist"($self_ref) -> $list[Any]; $mtd:"asdict"($self_ref) -> $dict[str, Any]; $mtd:"copy"($self_ref) -> OracleDbObject; }
$cls: "OracleDbObjectType" { $mtd:"newobject"(&self, Option[&$list[Any]] value <- None) -> OracleDbObject; }
$struct: OracleVector      { $list[f64] values; str format_kind; }

$cls: "SodaDoc"        { $mtd:"get_content"($self_ref) -> $dict[str, Any]; $field: str key; $field: str version; }
$cls: "SodaCollection" { $mtd:"insert_one_and_get"(&mut self, &$dict[str, Any] content) -> Result[SodaDoc, DbError]; $mtd:"find"(&mut self) -> $list[SodaDoc]; }
$cls: "SodaDatabase"   { $mtd:"create_collection"(&mut self, str name) -> Result[SodaCollection, DbError]; $mtd:"open_collection"(&mut self, str name) -> Result[Option[SodaCollection], DbError]; }

$struct: OracleMessageProperties { str payload; Option[str] correlation; Option[u32] delay; Option[u32] expiration; }
$cls: "OracleAqQueue" {
    $mtd:"enqone"(&mut self, OracleMessageProperties props) -> Result[void, DbError];
    $mtd:"deqone"(&mut self) -> Result[Option[OracleMessageProperties], DbError];
}

$cls: "OracleCursor" $impl DbApiCursor {
    $field: i64 rowcount;
    $field: u32 arraysize;
    $field: u32 prefetchrows;
    $mtd:"execute"(&mut self, str statement, Option[Any] parameters <- None) -> Result[&mut OracleCursor, DbError];
    $mtd:"executemany"(&mut self, str statement, &$list[Any] parameters, bool batcherrors <- false, bool arraydmlrowcounts <- false) -> Result[&mut OracleCursor, DbError];
    $mtd:"callfunc"(&mut self, str name, DbApiTypeTag return_type, Option[&$list[Any]] parameters <- None) -> Result[Any, DbError];
    $mtd:"callproc"(&mut self, str name, Option[&$list[Any]] parameters <- None) -> Result[$list[Any], DbError];
    $mtd:"var"(&mut self, DbApiTypeTag typ, u32 size <- 0u32, u32 arraysize <- 1u32) -> OracleVar;
    $mtd:"fetchall"(&mut self) -> Result[$list[$list[Any]], DbError];
    $mtd:"close"(&mut self) -> void;
}

$cls: "AsyncOracleCursor" {
    $async $mtd:"execute"(&mut self, str statement, Option[Any] parameters <- None) -> Result[&mut AsyncOracleCursor, DbError];
    $async $mtd:"fetchall"(&mut self) -> Result[$list[$list[Any]], DbError];
    $async $mtd:"close"(&mut self) -> void;
}

$cls: "OracleConnection" $impl DbApiConnection {
    $field: bool autocommit;
    $field: bool thin;
    $mtd:"cursor"(&mut self) -> Result[OracleCursor, DbError];
    $mtd:"gettype"(&mut self, str name) -> Result[OracleDbObjectType, DbError];
    $mtd:"get_soda_database"(&mut self) -> Result[SodaDatabase, DbError];
    $mtd:"queue"(&mut self, str name) -> Result[OracleAqQueue, DbError];
    $mtd:"ping"(&mut self) -> Result[void, DbOperationalError];
    $mtd:"commit"(&mut self) -> Result[void, DbError];
    $mtd:"rollback"(&mut self) -> Result[void, DbError];
    $mtd:"close"(&mut self) -> void;
}

$cls: "AsyncOracleConnection" {
    $async $mtd:"cursor"(&mut self) -> Result[AsyncOracleCursor, DbError];
    $async $mtd:"commit"(&mut self) -> Result[void, DbError];
    $async $mtd:"rollback"(&mut self) -> Result[void, DbError];
    $async $mtd:"close"(&mut self) -> void;
}

$cls: "OracleConnectionPool" {
    $mtd:"acquire"(&mut self) -> Result[OracleConnection, DbOperationalError];
    $mtd:"release"(&mut self, OracleConnection conn) -> void;
    $mtd:"close"(&mut self, bool force <- false) -> void;
}

$cls: "AsyncOracleConnectionPool" {
    $async $mtd:"acquire"(&mut self) -> Result[AsyncOracleConnection, DbOperationalError];
    $async $mtd:"close"(&mut self, bool force <- false) -> void;
}

$fn:"init_oracle_client"(Option[str] lib_dir <- None, Option[str] config_dir <- None) -> Result[OracleDriverMode, DbOperationalError];
$fn:"oracledb_connect"(Option[str] user <- None, Option[str] password <- None, Option[str] dsn <- None, OracleAuthMode mode <- OracleAuthMode::AuthDefault) -> Result[OracleConnection, DbOperationalError];
$fn:"oracledb_create_pool"(str user, str password, str dsn, u32 min <- 1u32, u32 max <- 2u32, u32 increment <- 1u32) -> Result[OracleConnectionPool, DbOperationalError];

# ==========================================
# B. pyodbc (ODBC & Microsoft SQL Server Standard Driver)
# ==========================================
$enum: OdbcSqlType { SQL_CHAR, SQL_VARCHAR, SQL_WCHAR, SQL_WVARCHAR, SQL_INTEGER, SQL_BIGINT, SQL_DECIMAL, SQL_VARBINARY, SQL_TYPE_TIMESTAMP, SQL_GUID, SQL_SS_VARIANT }
$enum: OdbcAttr    { SQL_ATTR_CONNECTION_TIMEOUT, SQL_ATTR_ACCESS_MODE, SQL_ATTR_AUTOCOMMIT, SQL_ATTR_TRACE }

$cls: "OdbcRow" {
    $field: $list[DbApiColumnDesc] cursor_description;
    $mtd:"get"($self_ref, u32 idx_or_name) -> Option[Any];
}

$cls: "OdbcCursor" $impl DbApiCursor {
    $field: i64 rowcount;
    $field: bool fast_executemany;
    $mtd:"execute"(&mut self, str sql, Option[&$list[Any]] params <- None) -> Result[&mut OdbcCursor, DbError];
    $mtd:"executemany"(&mut self, str sql, &$list[$list[Any]] params) -> Result[&mut OdbcCursor, DbError];
    $mtd:"tables"(&mut self, Option[str] table <- None, Option[str] catalog <- None, Option[str] schema <- None, Option[str] table_type <- None) -> Result[&mut OdbcCursor, DbError];
    $mtd:"columns"(&mut self, Option[str] table <- None, Option[str] catalog <- None, Option[str] schema <- None, Option[str] column <- None) -> Result[&mut OdbcCursor, DbError];
    $mtd:"primaryKeys"(&mut self, str table, Option[str] catalog <- None, Option[str] schema <- None) -> Result[&mut OdbcCursor, DbError];
    $mtd:"foreignKeys"(&mut self, Option[str] table <- None, Option[str] foreignTable <- None) -> Result[&mut OdbcCursor, DbError];
    $mtd:"statistics"(&mut self, str table) -> Result[&mut OdbcCursor, DbError];
    $mtd:"procedures"(&mut self, Option[str] procedure <- None) -> Result[&mut OdbcCursor, DbError];
    $mtd:"fetchall"(&mut self) -> Result[$list[OdbcRow], DbError];
    $mtd:"close"(&mut self) -> void;
}

$cls: "OdbcConnection" $impl DbApiConnection {
    $field: bool autocommit;
    $field: i64 timeout;
    $mtd:"cursor"(&mut self) -> Result[OdbcCursor, DbError];
    $mtd:"setdecoding"(&mut self, OdbcSqlType sqltype, str encoding <- "utf-8", bool ctype <- false) -> void;
    $mtd:"setencoding"(&mut self, str encoding <- "utf-8", Option[i32] ctype <- None) -> void;
    $mtd:"getinfo"($self_ref, i32 infotype) -> Result[Any, DbError];
    $mtd:"add_output_converter"(&mut self, OdbcSqlType sqltype, fn(&$buf[u8]) -> Any func) -> void;
    $mtd:"commit"(&mut self) -> Result[void, DbError];
    $mtd:"rollback"(&mut self) -> Result[void, DbError];
    $mtd:"close"(&mut self) -> void;
}

$fn:"pyodbc_connect"(str connection_string, bool autocommit <- false, i64 timeout <- 0i64, bool ansi <- false) -> Result[OdbcConnection, DbOperationalError];
$fn:"odbc_drivers"() -> $list[str];
$fn:"odbc_data_sources"() -> $dict[str, str];
$fn:"pyodbc_set_pooling"(bool enabled) -> void;

# Note: Built-in SQLite 3 (`$std::sqlite`), Python `shelve` (`$std::shelve`), and `dbm` (`$std::dbm`)
# full definitions live in `std-file-sqlite-hdf5-binary-library.md` and re-export into `$std::db`:
# `SqliteFile`, `SqliteCursor`, `SqliteRow`, `SqliteBlob`, `Shelf`, `BsdDbShelf`, `DbfilenameShelf`, `DbmDatabase`.
```

---

# 5B. DB-API 2.0 (PEP 249) MODULE GLOBALS, TYPE CONSTRUCTORS, EXCEPTION HIERARCHY & SQLSTATE MAP (`$std::dbapi`)

PEP 249 requires each driver module to export `apilevel`, `threadsafety`, `paramstyle`, the type constructors (`Date`, `Time`, `Timestamp`, `DateFromTicks`, `TimeFromTicks`, `TimestampFromTicks`, `Binary`), the type singletons (`STRING`, `BINARY`, `NUMBER`, `DATETIME`, `ROWID`) and the exception tree. Vetra exports them as typed constants and `$struct` error types (the struct form is the reserved legacy set `E8001..E8010` of the registry, [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) section 8.3; definitions of record live in [`std-errors-and-exceptions-library.md`](../core/std-errors-and-exceptions-library.md) section 13).

```vetra
$struct: DbApiModuleInfo {
    str  driver;               # "psycopg", "asyncpg", "pymysql", ...
    u8   apilevel_major;       # always 2 ("2.0")
    u8   apilevel_minor;       # always 0
    u8   threadsafety;         # 0..3 per PEP 249 (see table below)
    DbApiParamStyle paramstyle;
    bool supports_async;       # an Async* twin exists
    bool supports_pipeline;    # protocol-level pipelining
    bool supports_two_phase;   # tpc_* methods implemented
}

# PEP 249 type constructors (all COMPUTE; pure value construction)
$fn:"db_date"(i32 year, u8 month, u8 day) -> $std::time::Date;
$fn:"db_time"(u8 hour, u8 minute, u8 second) -> $std::time::Time;
$fn:"db_timestamp"(i32 year, u8 month, u8 day, u8 hour, u8 minute, u8 second) -> $std::time::DateTime;
$fn:"db_date_from_ticks"(f64 unix_seconds) -> $std::time::Date;
$fn:"db_time_from_ticks"(f64 unix_seconds) -> $std::time::Time;
$fn:"db_timestamp_from_ticks"(f64 unix_seconds) -> $std::time::DateTime;
$fn:"db_binary"(&$buf[u8] data) -> DbBinary;          # opaque BLOB wrapper; never decoded as text

$struct: DbBinary { $buf[u8] bytes; }

# Exception tree (PEP 249). `DbError` is the root of the error branch; `DbWarning` is separate.
#   DbWarning
#   DbError
#     +- DbInterfaceError                 E8003  (driver/API misuse: closed cursor, bad arg shape)
#     +- DbDatabaseError                  E8004
#          +- DbDataError                 E8005  (22xxx: numeric out of range, invalid datetime)
#          +- DbOperationalError          E8006  (08xxx/53xxx/57xxx: disconnect, OOM, abort)
#          +- DbIntegrityError            E8007  (23xxx: unique, FK, NOT NULL, CHECK)
#          +- DbInternalError             E8008  (XX000: cursor not valid, out-of-sync)
#          +- DbProgrammingError          E8009  (42xxx: syntax, unknown table, wrong param count)
#          +- DbNotSupportedError         E8010  (0A000: feature not supported by server/driver)
$trait: DbErrorLike {
    $fn:"code"(&self) -> u32;                   # E80xx registry number
    $fn:"sqlstate"(&self) -> Option[str];       # 5-char SQLSTATE if the server supplied one
    $fn:"is_retryable"(&self) -> bool;          # 40001, 40P01, 08006 (reconnect), pool timeout
    $fn:"is_transient"(&self) -> bool;
    $fn:"kind"(&self) -> DbErrorKind;           # symbolic ERR_DB_* classification (section 8.4)
}
```

| Driver | `apilevel` | `threadsafety` | `paramstyle` | Async twin | Pipeline | Two-phase | Default port | Wire protocol |
| :--- | :-: | :-: | :--- | :-: | :-: | :-: | :-: | :--- |
| `psycopg` (2/3 surface) | 2.0 | 2 (connections shareable via pool; cursors not) | `pyformat` (client binding) + `format`/server `$n` | yes | yes (libpq 14+) | yes | 5432 | PostgreSQL v3 frontend/backend |
| `asyncpg` | n/a (not DB-API) | per-connection single-flight | native `$1,$2` | async-only | implicit (prepared pipelining) | no | 5432 | PostgreSQL v3, binary format |
| `PyMySQL` | 2.0 | 1 | `pyformat` | no | no | no | 3306 | MySQL classic protocol (pure Vetra) |
| `mysqlclient` | 2.0 | 1 | `format` (`%s`) | no | no | no | 3306 | `libmysqlclient` ABI (`$extern`) |
| `mysql-connector` | 2.0 | 1 | `pyformat`/`format` (+`?` prepared) | no | no | no | 3306 | classic + X DevAPI(not provided) |
| `oracledb` | 2.0 | 2 | `named` (`:name`) / `numeric` | yes | yes (23ai pipelining) | yes | 1521 | TNS (Thin) / OCI (Thick) |
| `pyodbc` | 2.0 | 1 | `qmark` | no | no | no | driver-defined | ODBC 3.8 Driver Manager |

`threadsafety` semantics: 0 = nothing shared; 1 = module shared; 2 = connections shared; 3 = cursors shared. In Vetra a "shared" object is `Sync` and every call is serialised per connection by a per-connection `$mutex` held across the awaited round trip only when the protocol is not pipelined; Vetra never blocks an OS thread for that wait (the waiting `$routine` parks).

## 5B.1 SQLSTATE class -> exception type map

| SQLSTATE class | Meaning | Vetra error struct (code) | `DbErrorKind` | Retryable |
| :-: | :--- | :--- | :--- | :-: |
| `00`/`01` | success / warning | `DbWarning` (E8001) | - | n/a |
| `02` | no data | none (empty result is not an error) | - | n/a |
| `08` | connection exception | `DbOperationalError` (E8006) | `ERR_DB_CONNECTION_FAILED` | yes after reconnect |
| `0A` | feature not supported | `DbNotSupportedError` (E8010) | `ERR_DB_PROGRAMMING` | no |
| `22` | data exception | `DbDataError` (E8005) | `ERR_DB_DATA` | no |
| `23` | integrity constraint violation | `DbIntegrityError` (E8007) | `ERR_DB_INTEGRITY` | no |
| `25` | invalid transaction state | `DbInternalError` (E8008) | `ERR_DB_NOT_IN_TRANSACTION` | no |
| `28` | invalid authorization | `DbOperationalError` | `ERR_DB_CONNECTION_FAILED` | no |
| `40` (`40001`,`40P01`) | serialization failure / deadlock | `DbOperationalError` | `ERR_DB_SERIALIZATION_FAILURE` / `ERR_DB_DEADLOCK_DETECTED` | yes (whole transaction) |
| `42` | syntax error / access rule | `DbProgrammingError` (E8009) | `ERR_DB_PROGRAMMING` | no |
| `53`/`54`/`57` | resources / limits / operator intervention (`57014` canceled) | `DbOperationalError` | `ERR_DB_OPERATIONAL` / `ERR_DB_QUERY_CANCELED` | `57014` no, others backoff |
| `HY`/`IM` (ODBC) | CLI-generated / driver manager | `DbInterfaceError` (E8003) | `ERR_DB_DRIVER_UNAVAILABLE` for `IM002` | no |
| `XX` | internal | `DbInternalError` | `ERR_DB_PROTOCOL_VIOLATION` | no |
| MySQL `1213`/`1205` | deadlock / lock wait timeout (not SQLSTATE) | `DbOperationalError` | `ERR_DB_DEADLOCK_DETECTED` | yes |
| MySQL `1062`/`1452` | duplicate key / FK | `DbIntegrityError` | `ERR_DB_INTEGRITY` | no |
| Oracle `ORA-00060` / `ORA-08177` | deadlock / cannot serialize | `DbOperationalError` | deadlock / serialization | yes |

---

# 5C. EXTENDED DRIVER SURFACES, ROW FACTORIES, `COPY`, LISTEN/NOTIFY, TWO-PHASE & RETRY

All signatures below use the same receiver form as section 3 (dominant `&self`/`&mut self` notation; gap `R2-A5-02`). Execution classes: see section 8.1. Types not defined in this file come from `$std::time` (`Date`, `Time`, `DateTime`, `Duration`), `$std::decimal`, `$std::uuid`, `$std::json` ([`std-file-json-jsonl-library.md`](../file/std-file-json-jsonl-library.md)) and `$std::net` (`TlsConfig`).

```vetra
# ---------- connection configuration shared by all drivers ----------
$enum: DbSslMode { Disable, Allow, Prefer, Require, VerifyCa, VerifyFull }

$struct: DbConnectOptions {
    str host;
    u16 port;
    str database;
    str user;
    Option[str] password;               # held in Zeroizing memory ($tier1 secure SRAM when available); wiped after auth
    DbSslMode ssl_mode;                 # default Prefer for psycopg/asyncpg, VerifyFull when "?sslmode" absent and host is non-loopback
    Option[str] ssl_root_cert;
    Option[str] application_name;
    f64 connect_timeout_s;              # default 10.0; applies to TCP + TLS + auth together
    f64 statement_timeout_s;            # 0.0 = server default
    bool autocommit;
    $dict[str, str] server_params;      # e.g. {"search_path": "app,public", "TimeZone": "UTC"}
}

$fn:"db_parse_dsn"(str dsn) -> Result[DbConnectOptions, DbProgrammingError];     # postgresql://, mysql://, oracle://, odbc:// URLs + libpq key=value
$fn:"db_quote_ident"(str ident) -> str;        # "a""b"; never used with bind parameters, only for dynamic identifiers
$fn:"db_quote_literal"(str value) -> str;      # server-version-aware; prefer binding

# ---------- psycopg row factories (psycopg.rows) ----------
$enum: PsycopgRowFactoryKind { Tuple, Dict, NamedTuple, Class, Scalar, Kwargs, Args, Custom }
$cls: "PsycopgRowFactory" {
    $static $method: "tuple_row"() -> PsycopgRowFactory;
    $static $method: "dict_row"() -> PsycopgRowFactory;
    $static $method: "namedtuple_row"() -> PsycopgRowFactory;
    $static $method: "class_row"(str class_name) -> PsycopgRowFactory;
    $static $method: "scalar_row"() -> PsycopgRowFactory;
    $static $method: "kwargs_row"(str fn_name) -> PsycopgRowFactory;
    $static $method: "args_row"(str fn_name) -> PsycopgRowFactory;
}

# ---------- psycopg connection extras (psycopg.Connection / ConnectionInfo / Cancellation) ----------
$struct: PsycopgConnectionInfo {
    str dsn;  str host;  u16 port;  str dbname;  str user;
    str server_version_text;  u32 server_version;      # e.g. 160002
    u32 backend_pid;  PsycopgTxStatus transaction_status;
    str encoding;  bool ssl_in_use;  Option[str] ssl_cipher;
    $dict[str, str] parameter_status;                  # server_encoding, DateStyle, TimeZone, ...
}
$cls: "PsycopgConnectionExtras" {
    $mtd:"info"(&self) -> PsycopgConnectionInfo;
    $async $mtd:"cancel_safe"(&mut self, f64 timeout <- 5.0) -> Result[void, DbOperationalError];   # opens a side connection with the backend key
    $mtd:"cancel"(&mut self) -> void;                                                                    # PQcancel-style, fire-and-forget
    $mtd:"add_notify_handler"(&mut self, fn(PgNotify) -> void callback) -> void;
    $mtd:"remove_notify_handler"(&mut self, fn(PgNotify) -> void callback) -> void;
    $mtd:"add_notice_handler"(&mut self, fn(str severity, str message) -> void callback) -> void;
    $mtd:"set_autocommit"(&mut self, bool on) -> Result[void, DbProgrammingError];
    $mtd:"set_isolation_level"(&mut self, DbApiIsolationLevel level) -> Result[void, DbProgrammingError];   # E8009 inside a transaction
    $mtd:"set_read_only"(&mut self, bool on) -> Result[void, DbProgrammingError];
    $mtd:"set_deferrable"(&mut self, bool on) -> Result[void, DbProgrammingError];
    $mtd:"prepare_threshold"($self_ref) -> Option[u32];          # default Some(5): server-side prepare after the 5th identical execution
    $mtd:"set_prepare_threshold"(&mut self, Option[u32] n) -> void;
    $mtd:"prepared_max"($self_ref) -> u32;                       # default 100 (LRU of prepared statements per connection)
    $mtd:"set_client_encoding"(&mut self, str enc) -> Result[void, DbProgrammingError];
}

# ---------- psycopg pool variants ----------
$cls: "PsycopgNullConnectionPool" {                  # psycopg_pool.NullConnectionPool: no idle connections kept
    $static $method: "new"(str conninfo, u32 max_size <- 16u32, f64 timeout <- 30.0) -> Result[PsycopgNullConnectionPool, DbOperationalError];
    $mtd:"connection"(&mut self, Option[f64] timeout <- None) -> Result[PsycopgConnection, DbOperationalError];
    $mtd:"close"(&mut self) -> void;
}
$struct: DbPoolConfig {
    u32 min_size;  u32 max_size;                       # defaults 4 / 16 (psycopg), 10 / 10 (asyncpg), 1 / 2 (oracledb)
    f64 timeout_s;                                      # wait for an idle slot
    f64 max_lifetime_s;                                 # default 3600.0; jittered +-10 % to avoid thundering herd
    f64 max_idle_s;                                     # default 600.0
    f64 reconnect_timeout_s;                            # default 300.0 total retry budget for a failing backend
    bool check_on_checkout;                             # run the driver's cheap liveness probe (SELECT 1 / COM_PING / ping)
    Option[fn(&mut dyn DbApiConnection) -> void] configure; # per-connection setup (asyncpg `setup`, psycopg `configure`)
    Option[fn(&mut dyn DbApiConnection) -> void] reset;     # after return (default: ROLLBACK + DISCARD ALL / RESET)
}
$struct: DbPoolStatsExt {
    DbPoolStats base;
    u64 connections_num;  u64 connections_ms;  u64 connections_errors;  u64 connections_lost;
    u64 returns_bad;  u64 requests_num;  u64 requests_queued;  u64 requests_wait_ms;  u64 requests_errors;
    u64 usage_ms;
}

# ---------- COPY (PostgreSQL) both text and binary ----------
$enum: PgCopyFormat { Text, Csv, Binary }
$struct: PgCopyOptions { PgCopyFormat format; Option[str] delimiter; Option[str] null_marker; bool header; Option[str] quote; Option[str] encoding; }
$cls: "PsycopgCopyHelpers" {
    $async $mtd:"copy_from_iter"(&mut self, str table, &$list[str] columns, $iter[$list[Any]] rows, PgCopyOptions opts) -> Result[u64, DbError];   # returns rows copied
    $async $mtd:"copy_to_writer"(&mut self, str query, $own dyn $std::io::Writer sink, PgCopyOptions opts) -> Result[u64, DbError];
}

# ---------- asyncpg extras ----------
$cls: "AsyncpgConnectionExtras" {
    $async $mtd:"fetchmany"(&mut self, str command, &$list[$list[Any]] args, Option[f64] timeout <- None) -> Result[$list[AsyncpgRecord], DbError];
    $async $mtd:"copy_to_table"(&mut self, str table_name, &$buf[u8] source, str format <- "csv", Option[&$list[str]] columns <- None) -> Result[str, DbError];
    $async $mtd:"copy_from_table"(&mut self, str table_name, &mut $buf[u8] output, str format <- "csv") -> Result[str, DbError];
    $async $mtd:"set_builtin_type_codec"(&mut self, str typename, str codec_name, str format <- "text") -> Result[void, DbError];
    $async $mtd:"reset_type_codec"(&mut self, str typename) -> Result[void, DbError];
    $async $mtd:"reload_schema_state"(&mut self) -> Result[void, DbError];       # drop cached type OIDs / prepared statements
    $async $mtd:"set_type_codec_composite"(&mut self, str typename, &$list[str] field_names) -> Result[void, DbError];
    $async $mtd:"reset"(&mut self, Option[f64] timeout <- None) -> Result[void, DbError];      # UNLISTEN *, CLOSE ALL, RESET ALL
    $mtd:"terminate"(&mut self) -> void;                                          # abort immediately, no goodbye message
    $mtd:"is_closed"($self_ref) -> bool;
    $mtd:"is_in_transaction"($self_ref) -> bool;
    $mtd:"get_settings"($self_ref) -> $dict[str, str];
    $mtd:"get_reset_query"($self_ref) -> str;
}
$cls: "AsyncpgPoolExtras" {
    $async $mtd:"executemany"(&mut self, str command, &$list[$list[Any]] args) -> Result[void, DbError];
    $async $mtd:"fetchval"(&mut self, str query, &$list[Any] args <- []) -> Result[Option[Any], DbError];
    $async $mtd:"copy_records_to_table"(&mut self, str table_name, &$list[$list[Any]] records) -> Result[str, DbError];
    $async $mtd:"expire_connections"(&mut self) -> void;
    $mtd:"terminate"(&mut self) -> void;
    $mtd:"get_size"($self_ref) -> u32;
    $mtd:"get_idle_size"($self_ref) -> u32;
    $mtd:"get_min_size"($self_ref) -> u32;
    $mtd:"get_max_size"($self_ref) -> u32;
    $mtd:"set_connect_args"(&mut self, DbConnectOptions opts) -> void;
}

# ---------- MySQL/MariaDB extras ----------
$enum: MySqlClientFlag { LongPassword, FoundRows, LongFlag, ConnectWithDb, Compress, LocalFiles, IgnoreSpace, Protocol41, Interactive, Ssl, Transactions, SecureConnection, MultiStatements, MultiResults, PsMultiResults, PluginAuth, ConnectAttrs, CanHandleExpiredPasswords, SessionTrack, DeprecateEof }
$cls: "MySqlConnectionExtras" {
    $mtd:"insert_id"($self_ref) -> u64;
    $mtd:"affected_rows"($self_ref) -> u64;
    $mtd:"warning_count"($self_ref) -> u32;
    $mtd:"show_warnings"(&mut self) -> Result[$list[(str, u32, str)], DbError];       # (level, code, message)
    $mtd:"begin"(&mut self) -> Result[void, DbError];
    $mtd:"set_charset"(&mut self, str charset) -> Result[void, DbError];              # utf8mb4 default; "utf8" (3-byte) rejected unless explicit
    $mtd:"thread_id"($self_ref) -> u32;
    $mtd:"kill"(&mut self, u32 thread_id) -> Result[void, DbError];
    $mtd:"next_result"(&mut self) -> Result[bool, DbError];                           # multi-statement / CALL result sets
    $mtd:"server_info"($self_ref) -> str;
    $mtd:"local_infile_allowed"($self_ref) -> bool;                                   # default FALSE (CVE class: server-requested file read)
    $mtd:"auth_plugin"($self_ref) -> str;                                             # caching_sha2_password | mysql_native_password | ed25519 | ...
}
$cls: "MySqlCursorExtras" {
    $mtd:"callproc"(&mut self, str procname, &$list[Any] args) -> Result[$list[Any], DbError];
    $mtd:"nextset"(&mut self) -> Result[bool, DbError];
    $mtd:"mogrify"($self_ref, str query, Option[Any] args <- None) -> str;            # client-side interpolation for logging only
    $mtd:"lastrowid"($self_ref) -> Option[i64];
    $mtd:"scroll"(&mut self, i64 value, str mode <- "relative") -> Result[void, DbError];
}

# ---------- oracledb extras ----------
$struct: OracleConnectParams {
    DbConnectOptions base;  Option[str] service_name;  Option[str] sid;  Option[str] cclass;           # DRCP connection class
    str purity;  Option[str] edition;  Option[str] wallet_location;  Option[str] config_dir;
    Option[str] tcp_connect_timeout;  Option[str] expire_time;  bool externalauth;  bool events;
}
$cls: "OracleConnectionExtras" {
    $mtd:"tpc_begin"(&mut self, TwoPhaseTransactionId xid) -> Result[void, DbError];
    $mtd:"tpc_prepare"(&mut self) -> Result[bool, DbError];
    $mtd:"tpc_commit"(&mut self, Option[TwoPhaseTransactionId] xid <- None, bool one_phase <- false) -> Result[void, DbError];
    $mtd:"tpc_rollback"(&mut self, Option[TwoPhaseTransactionId] xid <- None) -> Result[void, DbError];
    $mtd:"tpc_recover"(&mut self) -> Result[$list[TwoPhaseTransactionId], DbError];
    $mtd:"subscribe"(&mut self, str name, u32 namespace_id <- 1u32, fn(Any) -> void callback) -> Result[Any, DbError];   # CQN / AQ notifications
    $mtd:"createlob"(&mut self, DbApiTypeTag lob_type) -> Result[OracleLob, DbError];
    $mtd:"current_schema"($self_ref) -> str;
    $mtd:"set_current_schema"(&mut self, str s) -> void;
    $mtd:"call_timeout_ms"($self_ref) -> u32;
    $mtd:"set_call_timeout_ms"(&mut self, u32 ms) -> void;                            # default 0 = unlimited; honours cancel
    $mtd:"version"($self_ref) -> str;
    $mtd:"max_open_cursors"($self_ref) -> u32;
    $mtd:"stmtcachesize"($self_ref) -> u32;                                          # default 20
}
$cls: "OracleCursorExtras" {
    $mtd:"setinputsizes"(&mut self, &$list[Option[DbApiTypeTag]] sizes) -> void;
    $mtd:"getbatcherrors"($self_ref) -> $list[(u32, i32, str)];                      # (offset, ora_code, message)
    $mtd:"getarraydmlrowcounts"($self_ref) -> $list[u64];
    $mtd:"getimplicitresults"($self_ref) -> $list[OracleCursor];
    $mtd:"fetchmany"(&mut self, Option[u32] size <- None) -> Result[$list[$list[Any]], DbError];
    $mtd:"parse"(&mut self, str statement) -> Result[void, DbError];
    $mtd:"bindnames"($self_ref) -> $list[str];
    $mtd:"scrollable"($self_ref) -> bool;
    $mtd:"statement"($self_ref) -> Option[str];
}

# ---------- ODBC extras ----------
$cls: "OdbcCursorExtras" {
    $mtd:"skip"(&mut self, u32 count) -> Result[void, DbError];
    $mtd:"getTypeInfo"(&mut self, OdbcSqlType sql_type) -> Result[&mut OdbcCursor, DbError];
    $mtd:"specialColumns"(&mut self, str table, Option[str] catalog <- None, Option[str] schema <- None) -> Result[&mut OdbcCursor, DbError];
    $mtd:"rowIdColumns"(&mut self, str table) -> Result[&mut OdbcCursor, DbError];
    $mtd:"rowVerColumns"(&mut self, str table) -> Result[&mut OdbcCursor, DbError];
    $mtd:"commit"(&mut self) -> Result[void, DbError];
    $mtd:"cancel"(&mut self) -> void;                                               # SQLCancel; the only call legal while another call is in flight
    $mtd:"messages"($self_ref) -> $list[(str, str)];
    $mtd:"setinputsizes"(&mut self, &$list[(OdbcSqlType, u32, u32)] sizes) -> void;
}
$cls: "OdbcConnectionExtras" {
    $mtd:"set_attr"(&mut self, OdbcAttr attr, i64 value) -> Result[void, DbError];
    $mtd:"clear_output_converters"(&mut self) -> void;
    $mtd:"execute"(&mut self, str sql, Option[&$list[Any]] params <- None) -> Result[OdbcCursor, DbError];
    $mtd:"messages"($self_ref) -> $list[(str, str)];
}

# ---------- retry helper (all drivers) ----------
$struct: DbRetryPolicy {
    u32 max_attempts;            # default 5
    f64 base_delay_s;            # default 0.025; decorrelated jitter: delay = min(cap, rand(base, prev*3))
    f64 max_delay_s;             # default 2.0
    bool retry_serialization;    # default true  (E8006 with ERR_DB_SERIALIZATION_FAILURE)
    bool retry_deadlock;         # default true
    bool retry_connection_lost;  # default true only when the transaction had not started
}
$async $fn:"db_run_in_transaction"[T](&mut dyn DbApiConnection conn, DbRetryPolicy policy, DbApiIsolationLevel level, fn(&mut dyn DbApiConnection) -> $handle[Result[T, DbError]] body) -> Result[T, DbError];
```

## 5C.1 Worked example: serialisable transfer with retry, COPY load and LISTEN/NOTIFY

```vetra
at $env:$path::$default <- "std.db" get { "PsycopgConnectionPool", "DbRetryPolicy", "db_run_in_transaction", "DbApiIsolationLevel" }

$async $fn:"transfer_funds"(&mut PsycopgConnection conn, i64 from_id, i64 to_id, i64 cents) -> Result[void, DbError] {
    $var: DbRetryPolicy policy <- DbRetryPolicy {
        max_attempts: 6u32, base_delay_s: 0.025, max_delay_s: 2.0,
        retry_serialization: true, retry_deadlock: true, retry_connection_lost: false
    };
    $ret db_run_in_transaction(conn, policy, DbApiIsolationLevel::Serializable, $async fn(&mut dyn DbApiConnection c) -> Result[void, DbError] {
        $var: PsycopgCursor cur <- c.execute("UPDATE accounts SET balance = balance - %s WHERE id = %s AND balance >= %s", Some([cents, from_id, cents])).await?;
        $if (cur.rowcount != 1i64) {
            $ret Err(DbIntegrityError { code: 8007u, error_id: "E8007", sqlstate: "23514", constraint: "balance_nonneg", message: "insufficient funds" });
        }
        c.execute("UPDATE accounts SET balance = balance + %s WHERE id = %s", Some([cents, to_id])).await?;
        c.execute("SELECT pg_notify(%s, %s)", Some(["ledger", to_id.to_str()])).await?;   # NOTIFY accepts no bind parameters; pg_notify(channel, payload) does
        $ret Ok(());
    }).await;
}

$async $fn:"bulk_load"(&mut PsycopgConnection conn, $iter[$list[Any]] rows) -> Result[u64, DbError] {
    $var: PgCopyOptions opts <- PgCopyOptions { format: PgCopyFormat::Binary, delimiter: None, null_marker: None, header: false, quote: None, encoding: None };
    $ret conn.copy_from_iter("ledger_entries", ["id", "account_id", "amount", "at"], rows, opts).await;
}
```

---

# 6. CONNECTION POOL & TRANSACTION LIFECYCLE STATE MACHINE (`$stmac`) & COMPLETE `$export`

```vetra
$struct: $state_dbp_idle      { $id: 0; u32 idle_connections; }
$struct: $state_dbp_acquired  { $id: 1; str driver_name; u64 conn_id; }
$struct: $state_dbp_in_tx     { $id: 2; DbApiIsolationLevel isolation; }
$struct: $state_dbp_savepoint { $id: 3; str savepoint_name; u32 depth; }
$struct: $state_dbp_faulted   { $id: 4; str error_id; bool transient; }
$struct: $state_dbp_closed    { $id: 5; u64 total_queries; }

$stmac: ($name <- "db_connection_pool_tx_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_dbp_idle;
    $transition: ($from <- &$state_dbp_idle,      $to <- &$state_dbp_acquired,  $guard <- (pool_acquire_ok == true)) { $current_state <- &$state_dbp_acquired; }
    $transition: ($from <- &$state_dbp_acquired,  $to <- &$state_dbp_in_tx,     $guard <- (begin_tx_issued == true)) { $current_state <- &$state_dbp_in_tx; }
    $transition: ($from <- &$state_dbp_in_tx,     $to <- &$state_dbp_savepoint, $guard <- (savepoint_created == true)) { $current_state <- &$state_dbp_savepoint; }
    $transition: ($from <- &$state_dbp_savepoint, $to <- &$state_dbp_in_tx,     $guard <- (savepoint_released_or_rolled_back == true)) { $current_state <- &$state_dbp_in_tx; }
    $transition: ($from <- &$state_dbp_in_tx,     $to <- &$state_dbp_acquired,  $guard <- (tx_committed_or_rolled_back == true)) { $current_state <- &$state_dbp_acquired; }
    $transition: ($from <- &$state_dbp_acquired,  $to <- &$state_dbp_idle,      $guard <- (returned_clean == true)) { $current_state <- &$state_dbp_idle; }
    $transition: ($from <- &$state_dbp_in_tx,     $to <- &$state_dbp_faulted,   $guard <- (sql_or_socket_error == true)) { $current_state <- &$state_dbp_faulted; }
    $transition: ($from <- &$state_dbp_faulted,   $to <- &$state_dbp_idle,      $guard <- (pool_recycled_conn == true)) { $current_state <- &$state_dbp_idle; }
    $transition: ($from <- &$state_dbp_idle,      $to <- &$state_dbp_closed,    $guard <- (pool_shutdown == true)) { $current_state <- &$state_dbp_closed; }
}

$export: {
    DbApiParamStyle, DbApiIsolationLevel, DbApiTypeTag, DbApiColumnDesc,
    DbApiCursor, DbApiConnection, AsyncDbApiCursor, AsyncDbApiConnection, DbPoolStats,
    PsycopgRowKind, PsycopgTxStatus, PgNotify, TwoPhaseTransactionId,
    SqlFragment, SqlPlaceholder, SqlLiteral, SqlIdentifier, SqlComposed,
    PsycopgCopy, AsyncPsycopgCopy, PsycopgPipeline, AsyncPsycopgPipeline,
    PsycopgCursor, PsycopgServerCursor, PsycopgClientCursor, PsycopgRawCursor,
    AsyncPsycopgCursor, PsycopgConnection, AsyncPsycopgConnection,
    PsycopgConnectionPool, AsyncPsycopgConnectionPool,
    psycopg_connect, psycopg_sql, psycopg_literal, psycopg_identifier,
    AsyncpgServerVersion, AsyncpgRecord, AsyncpgPreparedStatement, AsyncpgCursor,
    AsyncpgTransaction, AsyncpgConnection, AsyncpgPool, asyncpg_connect, asyncpg_create_pool,
    PyMySqlCursor, PyMySqlDictCursor, PyMySqlSSCursor, PyMySqlSSDictCursor, PyMySqlConnection,
    pymysql_connect, pymysql_escape_string,
    MySqlDbCursor, MySqlDbDictCursor, MySqlDbSSCursor, MySqlDbSSDictCursor, MySqlDbConnection, mysqldb_connect,
    MySqlConnectorConfig, MySqlConnectorCursor, MySqlConnectorCursorDict, MySqlConnectorCursorPrepared,
    MySqlConnectorConnection, CMysqlConnection, MySqlConnectorPool, mysql_connector_connect,
    OracleDriverMode, OracleAuthMode, OracleLob, OracleVar, OracleDbObject, OracleDbObjectType, OracleVector,
    SodaDoc, SodaCollection, SodaDatabase, OracleMessageProperties, OracleAqQueue,
    OracleCursor, AsyncOracleCursor, OracleConnection, AsyncOracleConnection,
    OracleConnectionPool, AsyncOracleConnectionPool, init_oracle_client, oracledb_connect, oracledb_create_pool,
    OdbcSqlType, OdbcAttr, OdbcRow, OdbcCursor, OdbcConnection,
    pyodbc_connect, odbc_drivers, odbc_data_sources, pyodbc_set_pooling,
    DbApiModuleInfo, DbBinary, DbErrorLike, DbErrorKind, DbSslMode, DbConnectOptions, PsycopgRowFactoryKind, PsycopgRowFactory,
    PsycopgConnectionInfo, PsycopgConnectionExtras, PsycopgNullConnectionPool, DbPoolConfig, DbPoolStatsExt, PgCopyFormat, PgCopyOptions,
    PsycopgCopyHelpers, AsyncpgConnectionExtras, AsyncpgPoolExtras, MySqlClientFlag, MySqlConnectionExtras, MySqlCursorExtras,
    OracleConnectParams, OracleConnectionExtras, OracleCursorExtras, OdbcCursorExtras, OdbcConnectionExtras, DbRetryPolicy,
    db_date, db_time, db_timestamp, db_date_from_ticks, db_time_from_ticks, db_timestamp_from_ticks, db_binary,
    db_parse_dsn, db_quote_ident, db_quote_literal, db_run_in_transaction,
    $state_dbp_idle, $state_dbp_acquired, $state_dbp_in_tx, $state_dbp_savepoint, $state_dbp_faulted, $state_dbp_closed,
    db_connection_pool_tx_fsm
};
```

---

# 7. END-TO-END WORKED EXAMPLE

```vetra
at $env:$path::$default <- "std.db" get { "PsycopgConnectionPool", "AsyncpgPool" }

$async $fn:"run_pg_driver_smoke"() -> Result[void, DbError] {
    $var: PsycopgConnectionPool pool <- PsycopgConnectionPool::new("postgresql://app@localhost/vetra", 4u32, 16u32, 30.0)?;
    $var: PsycopgConnection conn <- pool.connection(None)?;
    $var: PsycopgCursor cur <- conn.execute("SELECT id, name FROM accounts WHERE active = %s", Some([true]))?;
    conn.commit()?;
    pool.close();
    $ret Ok(());
}
```

---

# 8. EXTENDED API REFERENCE: EXECUTION CLASSES, OWNERSHIP, ERRORS, SECURITY, PARITY & TESTS (`$std::db`)

## 8.1 Execution classes

Vetra is Hyper-Async: no database call parks an OS thread. The classes below are normative for every method in sections 2-5C.

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **ASYNC** | every method that sends or receives on a socket/pipe/TNS/ODBC channel: `connect`, `execute*`, `fetch*` (when the row buffer is empty), `callproc`, `commit`, `rollback`, `copy*`, `tpc_*`, `ping`, `pool.connection/acquire`, `close` (graceful goodbye), `cancel_safe` | return `$handle[Result[T, E]]`; completion via the I/O ring `$intr_cycle`. The non-`Async*` classes of this file (`PsycopgConnection`, `PyMySqlConnection`, `OdbcConnection`, ...) are written in **awaited form** (the signature shows the type after `.await`); a call from a `$async $fn` is `conn.execute(...).await?`; the waiting `$routine` parks, the OS thread does not (gap `R2-F4-02`). `Async*` twins expose the same operations with explicit `$async $mtd` signatures and may be driven concurrently on different connections. |
| **COMPUTE** | `db_parse_dsn`, `db_quote_ident`, `db_quote_literal`, type constructors, `SqlComposed.as_string`, `PsycopgCursor.description/rowcount`, row-factory application over an already received row, pool `get_stats`, `OracleVar.getvalue`, `*.is_closed` | pure CPU on the caller; no yield needed (bounded by row size) |
| **SYNC-GATE** | none. (`$secure_zero` of the password buffer after authentication is a constant-time zeroization gate of at most one cache line per 64 bytes and is not an API.) | - |

Cancellation: `cancel` / `cancel_safe` / `SQLCancel` / `OCIBreak` / `KILL QUERY` are the only operations permitted while another call on the same connection is in flight; they are fire-and-forget (`cancel`) or ASYNC (`cancel_safe`). A cancelled statement completes with `DbOperationalError` / `ERR_DB_QUERY_CANCELED` (SQLSTATE `57014` on PostgreSQL, MySQL error 1317, `ORA-01013`, ODBC `HY008`).

## 8.2 Ownership, tiers, thread-safety & complexity

| Type / Class | Ownership & pool lifecycle | `$vmem` tier / buffers | Thread-safety | Complexity / notes |
| :--- | :--- | :--- | :--- | :--- |
| `PsycopgConnectionPool` / `AsyncpgPool` / `MySqlConnectorPool` / `OracleConnectionPool` | owns `[min_size, max_size]` live connections; drains and closes on `$drop` (grace `timeout`, then abort) | connection state in `$tier2_dram`; password in `Zeroizing` / `$tier1` secure SRAM when present | `Sync`; lock-free MPMC idle queue | acquire O(1) warm; liveness probe only if idle > `max_idle_s` or `check_on_checkout` |
| `PsycopgConnection` / `OracleConnection` / `OdbcConnection` | borrowed from a pool (returned on `$drop`, uncommitted TX rolled back, never committed) or owns its socket | wire framing buffers: 8 KiB default read buffer, grows to `max_message_bytes` (default 1 GiB for PG `COPY`, 64 MiB for MySQL packets `max_allowed_packet`) | one in-flight call per connection (pipelining queues commands, completion in order) | O(1) per statement + O(rows) |
| `PsycopgCursor` / `AsyncpgCursor` / `OracleCursor` | borrows `&mut Connection`; closes server portal on `$drop` | client row buffer sized `arraysize x row bytes` in `$tier2_dram` | not `Sync` | `fetchmany(n)` O(n); server-side cursor streams in O(batch) RAM |
| `AsyncpgRecord` / `OdbcRow` / `SaRow`-like rows | immutable value; shares the column-descriptor table `Shared[...]` with the result | zero-copy slices into the receive buffer for text/bytea when `row_lifetime == BorrowedUntilNext` | `Sync` (immutable) | field access O(1) by index, O(columns) by name (hash after 8 columns) |
| `SqlComposed` / `SqlFragment` | immutable AST; composition never concatenates untrusted text | `.rodata`/arena | `Sync` | `as_string` O(len) |

## 8.3 Edge cases & normative behaviours

| Case | Required behaviour |
| :--- | :--- |
| Connection returned to pool with open uncommitted TX | automatic `ROLLBACK`, then `reset` (default `DISCARD ALL` PG / `COM_RESET_CONNECTION` MySQL / session pool reset Oracle); a failing reset discards the connection (`returns_bad += 1`) |
| Parameter binding (`%s`, `$1`, `?`, `:name`) | always bound server-side via the wire protocol (`Bind`/`COM_STMT_EXECUTE`/OCI bind/SQLBindParameter). Client-side interpolation (`mogrify`, psycopg `ClientCursor`) escapes per server `standard_conforming_strings`/`NO_BACKSLASH_ESCAPES` and is for logging or legacy servers only |
| `executemany` with empty parameter list | no-op, `rowcount == 0`, no round trip |
| `NULL` column read into a non-`Option[T]` slot | `Err(DbDataError)` (`ERR_DB_DATA`), never `0`/`""` |
| `fetchone` after the result set is exhausted | `Ok(None)` (not an error); `fetch*` before any `execute` -> `DbInterfaceError` |
| `execute` on a closed cursor/connection | `DbInterfaceError` with `ERR_DB_CURSOR_CLOSED` |
| `commit()` with no transaction | no-op on drivers with implicit begin; `ERR_DB_NOT_IN_TRANSACTION` only for explicit `tpc_commit` without `tpc_begin` |
| `SerializationFail` (SQLSTATE `40001`) / deadlock (`40P01`, MySQL 1213) | `DbOperationalError`, `is_retryable() == true`; the whole transaction must be replayed (`db_run_in_transaction`) - a retry of the single statement is never attempted |
| Server restarts mid-transaction | in-flight call completes with `ERR_DB_CONNECTION_FAILED`; the transaction is lost; the pool reconnects with exponential backoff up to `reconnect_timeout_s` |
| Integer/NUMERIC mapping | `int2/4/8` -> `i16/i32/i64`; `numeric` -> `$std::decimal::Decimal` (never `f64`); `NUMBER` in Oracle -> `Decimal` unless `outputtypehandler` says otherwise; unsigned MySQL `BIGINT UNSIGNED` -> `u64` |
| Timestamps | `timestamptz` -> `DateTime` in UTC with offset preserved in `tz_offset_s`; naive types never silently interpreted in local zone |
| LISTEN/NOTIFY overflow | handler queue bound (default 1024); overflow drops oldest and raises `ERR_DB_NOTIFY_OVERFLOW` on the next call |
| Pipeline abort | first error in a pipeline aborts the remaining statements until `sync()`; every skipped statement reports `ERR_DB_PIPELINE_ABORTED` |
| `SELECT` with 0 columns (`CALL`, DDL) | `description == None`, `rowcount` as reported |
| Truncated COPY stream | `ERR_DB_COPY_ABORTED`; server rolled back the statement; connection stays usable after `CopyFail` |
| Oracle Thick mode requested but client libs absent | `init_oracle_client` -> `Err(DbOperationalError)` with `ERR_DB_DRIVER_UNAVAILABLE`; Thin mode is the default and needs no libraries |

## 8.4 Error enum `DbErrorKind` (`E8030..E8049`)

> **Convention (`ERR-RANGE`)**: every error `$enum` carries one mandatory band; `DbErrorKind` -> `@error_band("E8030..E8049")` (slot registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) section 8.12). The PEP 249 structs `DbError ... DbNotSupportedError` keep their reserved legacy codes `E8001..E8010` (section 5B); `DbErrorKind` is the symbolic classification returned by `DbErrorLike::kind()`. 18 of 20 slots are used; `E8048`-`E8049` are growth headroom.

```vetra
@error_band("E8030..E8049")
$enum: DbErrorKind : u16 {
    ERR_DB_CONNECTION_FAILED       = 8030,   # TCP/Unix socket/TLS/auth failure; pool backend unreachable
    ERR_DB_OPERATIONAL             = 8031,   # dropped mid-query, server shutdown, resource limits
    ERR_DB_INTEGRITY               = 8032,   # UNIQUE / FOREIGN KEY / NOT NULL / CHECK violation
    ERR_DB_DATA                    = 8033,   # division by zero, out of range, invalid UTF-8, NULL into non-Option
    ERR_DB_PROGRAMMING             = 8034,   # syntax error, unknown relation/column, wrong parameter count
    ERR_DB_POOL_TIMEOUT            = 8035,   # pool.connection()/acquire() timed out waiting for an idle slot
    ERR_DB_SERIALIZATION_FAILURE   = 8036,   # SQLSTATE 40001 / ORA-08177 (retry whole transaction)
    ERR_DB_DEADLOCK_DETECTED       = 8037,   # SQLSTATE 40P01 / MySQL 1213 / ORA-00060
    ERR_DB_QUERY_CANCELED          = 8038,   # 57014 / 1317 / ORA-01013 / HY008
    ERR_DB_TLS_REQUIRED            = 8039,   # ssl_mode Require/VerifyFull but server offered no TLS or verify failed
    ERR_DB_PROTOCOL_VIOLATION      = 8040,   # malformed backend message, unexpected message in state, bad packet sequence
    ERR_DB_CURSOR_CLOSED           = 8041,   # use of closed cursor/connection/portal
    ERR_DB_NOT_IN_TRANSACTION      = 8042,   # tpc_commit/rollback without begin; savepoint outside TX
    ERR_DB_COPY_ABORTED            = 8043,   # COPY stream truncated, malformed row, or CopyFail
    ERR_DB_TWO_PHASE_FAILED        = 8044,   # PREPARE TRANSACTION / XA heuristic outcome
    ERR_DB_DRIVER_UNAVAILABLE      = 8045,   # ODBC driver / Oracle Thick client / auth plugin not present
    ERR_DB_PIPELINE_ABORTED        = 8046,   # statement skipped because an earlier pipelined statement failed
    ERR_DB_NOTIFY_OVERFLOW         = 8047    # LISTEN/NOTIFY handler queue overflowed
}
```

| Legacy variant (round 1) | Now | Notes |
| :--- | :--- | :--- |
| `ConnectionFailed`=8030 | `ERR_DB_CONNECTION_FAILED` | same code |
| `OperationalError`=8031 | `ERR_DB_OPERATIONAL` | same code |
| `IntegrityError`=8032 | `ERR_DB_INTEGRITY` | same code |
| `DataError`=8033 | `ERR_DB_DATA` | same code |
| `ProgrammingError`=8034 | `ERR_DB_PROGRAMMING` | same code |
| `PoolTimeout`=8035 | `ERR_DB_POOL_TIMEOUT` | same code |
| `SerializationFail`=8036 | `ERR_DB_SERIALIZATION_FAILURE` | same code |

In `Result[T, DbError]` signatures of this file `DbError` denotes the PEP 249 family: any of the structs of section 5B (they all implement `DbErrorLike` and convert into `AnyError`); pattern-match on `kind()` for the symbolic classification.

## 8.5 Security contract

- **Injection**: no public API concatenates caller text into SQL. Dynamic identifiers go through `SqlIdentifier`/`db_quote_ident`; dynamic values through binds. `SqlFragment.new` accepts only a compile-time `$const str` (a runtime `str` needs `SqlFragment::unchecked`, `@unsafe`, flagged by the linter).
- **TLS**: loopback hosts default to `Prefer`; every non-loopback host defaults to `VerifyFull` with the system trust store; downgrade requires an explicit `ssl_mode`. SCRAM-SHA-256 (PG), `caching_sha2_password` (MySQL 8), Oracle O5LOGON/`Thin` verifier 12C and Kerberos/GSS are supported; `md5`, `mysql_native_password`, `mysql_clear_password` over non-TLS and `trust` are refused unless `allow_weak_auth: true` is set on the options.
- **Secrets**: passwords and tokens are `Zeroizing`; they never appear in `Debug`/log output (`DbConnectOptions` prints `password: ***`). DSNs in errors are redacted (`postgresql://app:***@host/db`).
- **`LOCAL INFILE`/`COPY ... FROM PROGRAM`**: MySQL `LOCAL INFILE` is disabled unless `MySqlClientFlag::LocalFiles` is set; the handler receives the server-requested path and must allow-list it. PostgreSQL `COPY FROM PROGRAM` is a server-side privilege and is never emitted by the client.
- **Pickling/deserialising server values**: no driver executes code from data; `hstore`/`json` map to `$dict`/`JsonValue` only.

## 8.6 Platform & numerics notes

| Topic | Note |
| :--- | :--- |
| x86-64 / ARM64 | CRC/SCRAM hashing uses SHA-NI / ARMv8 crypto when `HardwareCryptoCaps` reports it; text-protocol integer parsing uses SIMD digit parsing (AVX2 / NEON) over the receive buffer |
| Windows | `OdbcConnection` binds to `odbc32.dll`; Linux/macOS to `unixODBC`/iODBC through `$extern`; the pure-Vetra drivers (psycopg wire client, asyncpg-style client, PyMySQL, oracledb Thin) have no native dependency |
| Unix sockets | `host` beginning with `/` selects a Unix-domain socket (PG `/var/run/postgresql`, MySQL `mysql.sock`); peer-credential auth (`SO_PEERCRED`) supported for PG `peer` |
| Floating/decimal | `float4/8` round-trip exactly (shortest-repr text or binary IEEE); `numeric` precision up to 131072 digits before the decimal point; NaN/Infinity map to IEEE specials, never to `NULL` |
| Time | server `timestamp` has microsecond resolution; Oracle `TIMESTAMP(9)` nanoseconds preserved in `DateTime.nanos` |
| GPU/TPU | none; result sets can be handed to the dataframe/tensor layer zero-copy as Arrow-compatible columns through `$std::dataframe::from_db_result` (see [`std-dataframe-library.md`](std-dataframe-library.md)) |

## 8.7 Migration table (upstream -> Vetra)

| Upstream | C | C++ | Java | Python | Rust | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Connect | `PQconnectdb`, `mysql_real_connect`, `SQLDriverConnect`, `OCILogon2` | `pqxx::connection`, `soci::session` | `DriverManager.getConnection`, `DataSource` | `psycopg.connect`, `pymysql.connect`, `pyodbc.connect`, `oracledb.connect` | `tokio_postgres::connect`, `sqlx::PgPool::connect`, `mysql_async::Pool::new` | `PsycopgConnection::connect`, `PyMySqlConnection::connect`, `pyodbc_connect`, `oracledb_connect` (await form) |
| Prepared/bind | `PQexecParams`, `mysql_stmt_bind_param`, `SQLBindParameter` | `pqxx::prepare`, `soci::use` | `PreparedStatement.setX` | `cursor.execute(sql, params)` | `sqlx::query(...).bind(...)` | `execute(sql, Some(params))` (server-side bind) |
| Rows | `PQgetvalue`, `mysql_fetch_row` | `pqxx::row` | `ResultSet` | `fetchone/many/all`, `psycopg.rows` | `Row::get`, `FromRow` | `fetch*`, `PsycopgRowFactory`, `AsyncpgRecord` |
| Transactions | `BEGIN`/`COMMIT` text | `pqxx::work` | `setAutoCommit(false)`, `Savepoint` | `with conn.transaction()` | `Transaction` | `transaction()`, `$stmac` section 6, `db_run_in_transaction` |
| Bulk | `PQputCopyData`, `LOAD DATA` | `pqxx::stream_to` | `CopyManager`, batch updates | `cursor.copy`, `executemany` | `copy_in_raw` | `PsycopgCopy`, `copy_records_to_table`, `executemany` |
| Pool | `pgbouncer` (external) | `soci::connection_pool` | `HikariCP`, `c3p0` | `psycopg_pool`, `asyncpg.create_pool` | `deadpool`, `bb8`, `sqlx::Pool` | `*ConnectionPool`, `DbPoolConfig` |
| Not provided | libpq single-threaded `PQsetnonblocking` polling loop (replaced by the I/O ring); Java `Connection.setNetworkTimeout` executor (replaced by `$handle` timeouts); Python `autocommit` thread-local default (explicit option) | | | | | |

## 8.8 Test & benchmark guidance

```vetra
$test: "dberrorkind_codes_are_absolute_registry_numbers" {
    assert_eq(DbErrorKind::ERR_DB_CONNECTION_FAILED as u16, 8030u16);
    assert_eq(DbErrorKind::ERR_DB_SERIALIZATION_FAILURE as u16, 8036u16);
    assert_eq(DbErrorKind::ERR_DB_NOTIFY_OVERFLOW as u16, 8047u16);
}

$test: "sqlstate_40001_is_retryable_but_23505_is_not" {
    $var: DbOperationalError ser <- DbOperationalError { code: 8006u, error_id: "E8006", sqlstate: "40001", transient: true, message: "could not serialize access" };
    $var: DbIntegrityError dup <- DbIntegrityError { code: 8007u, error_id: "E8007", sqlstate: "23505", constraint: "accounts_pkey", message: "duplicate key" };
    assert_true(ser.is_retryable());
    assert_false(dup.is_retryable());
    assert_eq(dup.kind(), DbErrorKind::ERR_DB_INTEGRITY);
}

$test: "db_parse_dsn_redacts_password_in_debug_output" {
    $var: DbConnectOptions o <- db_parse_dsn("postgresql://app:s3cret@db.internal:6432/vetra?sslmode=verify-full").unwrap();
    assert_eq(o.port, 6432u16);
    assert_eq(o.ssl_mode, DbSslMode::VerifyFull);
    assert_false(format("{:?}", o).contains("s3cret"));
}

$test: "empty_executemany_is_a_noop" {
    # runs against the in-process loopback PG wire fixture ($std::testing::pgwire_fixture)
    $var: PsycopgConnection c <- $std::testing::pgwire_fixture().connect().await.unwrap();
    $var: PsycopgCursor cur <- c.execute("CREATE TEMP TABLE t(x int)", None).await.unwrap();
    $var: PsycopgCursor cur2 <- cur.executemany("INSERT INTO t VALUES (%s)", &[], false).await.unwrap().clone();
    assert_eq(cur2.rowcount, 0i64);
}

$bench: "pg_prepared_statement_batch_insert"(iterations: 5, warmup: 1) {
    # 10k-row executemany pipeline vs binary COPY on a local PostgreSQL; report rows/s and p99 round trips
    $var: PsycopgConnection c <- $std::testing::pgwire_fixture().connect().await.unwrap();
    black_box(c.execute("SELECT 1", None).await);
}
```

Fuzz targets: PG backend-message parser, MySQL packet/auth-switch parser, TNS packet parser, ODBC diagnostic-record decoder (`$fuzz` with bit-flip and truncation corpora; zero panics, zero out-of-bounds reads; any malformed input -> `ERR_DB_PROTOCOL_VIOLATION`). Chaos tests: kill the backend at each protocol state of `$stmac: db_connection_pool_tx_fsm` and assert the pool returns to `idle` with all connections either healthy or discarded.

## 8.9 Cross-links

- Runtime: [`database-engine.md`](../../engines/database-engine.md); error structs: [`std-errors-and-exceptions-library.md`](../core/std-errors-and-exceptions-library.md) section 13; TLS: [`std-ssl-tls-library.md`](../crypto/std-ssl-tls-library.md); sockets/ring: [`std-net-library.md`](../net/std-net-library.md); embedded stores: [`std-file-sqlite-hdf5-binary-library.md`](../file/std-file-sqlite-hdf5-binary-library.md); ORM layers: [`std-db-sqlalchemy-library.md`](std-db-sqlalchemy-library.md), [`std-db-orm-library.md`](std-db-orm-library.md); NoSQL: [`std-db-nosql-library.md`](std-db-nosql-library.md); frames: [`std-dataframe-library.md`](std-dataframe-library.md).
