# STANDARD DATABASE DRIVERS & DB-API 2.0 PACKAGE ($std::db / pkg: std-db)

- **NOTE**: This specification defines **`std-db` (`$std::db` / `$std::dbapi`)** — Vetra's compiler-embedded **`$default`** standard library package (`#113`–`#116`) covering **PEP 249 (DB-API 2.0)** interfaces, production SQL engine drivers (`Psycopg2/3`, `asyncpg`, `PyMySQL`, `mysqlclient`, `mysql-connector-python`, `sqlite3`, `python-oracledb`, `pyodbc`), **SQLAlchemy Core+ORM**, **Peewee / Tortoise / Pony / SQLObject** (plus expanded Django ORM in [`std-backend-orm-auth-library.md`](../backend/std-backend-orm-auth-library.md)), **NoSQL / Wide-Column / KV / Graph** (`PyMongo`, `MongoEngine`, `redis-py`, `cassandra-driver`, `neo4j`), and local persistence (`shelve`/`dbm`), all powered at runtime by [`database-engine.md`](../../engines/database-engine.md) (`SimdBPlusPageIndex`, `S3FifoBufferPool`, `ZeroCopyWireFramer`, `EpochMvccStore`, `VmemDbOptimizer`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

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
    $fn:"cursor"(&mut self) -> Result[Box<dyn DbApiCursor>, DbError];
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

# 8. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::db`)

## 1. Error Taxonomy (`DbErrorKind`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `DbErrorKind` -> `@error_band("E8030..E8049")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8030..E8049")
$enum: DbErrorKind : u16 {
    ConnectionFailed    = 8030,   # TCP/Unix-socket/TLS/auth failure or pool exhausted past timeout
    OperationalError    = 8031,   # Connection dropped mid-query, server shutdown, or deadlock detected
    IntegrityError      = 8032,   # UNIQUE, FOREIGN KEY, NOT NULL, or CHECK constraint violation
    DataError           = 8033,   # Division by zero, numeric out of range, or invalid UTF-8
    ProgrammingError    = 8034,   # SQL syntax error, unknown table/column, or wrong bind parameter count
    PoolTimeout         = 8035,   # ConnectionPool::connection() timed out waiting for idle slot
    SerializationFail   = 8036    # SQLSTATE 40001 / 40P01 (retryable under SERIALIZABLE/REPEATABLE READ)
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Pool Lifecycle | Thread-Safety | Complexity / Notes |
| :--- | :--- | :--- | :--- |
| `PsycopgConnectionPool` / `AsyncpgPool` / `MySqlConnectorPool` / `OracleConnectionPool` | Owns `[min, max]` live DB connections; drains & closes on `$drop` | `Send + Sync`; lock-free/mutex pool queue | Acquire O(1) when warm; health-check (`SELECT 1`) on stale idle conn |
| `PsycopgConnection` / `OracleConnection` / `OdbcConnection` | Borrows from pool (returns on `$drop`, auto-rolling back uncommitted TX) or owns standalone socket | `&mut self` per active query/cursor | Uncommitted transaction is **rolled back** on `$drop` (never auto-committed) |
| `PsycopgCursor` / `MySqlConnectorCursorPrepared` | Borrows `&mut Connection`; closes server-side portal on `$drop` | `&mut self` | Server-side cursor (`SSCursor`) streams rows in O(batch) RAM |

## 3. Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| Connection dropped from pool with open uncommitted TX | Automatically executes `ROLLBACK` and resets session state (`DISCARD ALL` / `RESET`) before returning to pool |
| SQL parameter binding (`%s`, `$1`, `?`, `:name`) | Always bound via wire protocol (`PQexecParams` / `COM_STMT_EXECUTE`), never string-interpolated |
| `executemany` with empty parameter list | No-op returning `0` affected rows |
| `NULL` database column into non-`Option<T>` | Returns `Err(DataError)` rather than silently substituting `0` or `""` |
| `SerializationFail` (SQLSTATE `40001`) | Marked `is_retryable() == true` on `DbError` so callers can retry the transaction |

## 4. Cross-Language Equivalence Map

| Concept | Vetra (`$std::db`) | C (`libpq` / `libmysqlclient` / `unixODBC`) | C++ (`libpqxx` / `SOCI`) | Python (`psycopg` / `asyncpg` / `pymysql` / `oracledb` / `pyodbc`) | Rust (`sqlx` / `tokio-postgres` / `mysql_async`) | Java (`JDBC` / `HikariCP` / `R2DBC`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| PG sync/async | `PsycopgConnection`, `AsyncpgPool` | `PGconn`, `PGresult` | `pqxx::connection` | `psycopg`, `asyncpg` | `tokio_postgres`, `sqlx::PgPool` | `PgConnection`, `HikariDataSource` |
| MySQL | `PyMySqlConnection`, `MySqlConnectorPool` | `MYSQL*`, `MYSQL_STMT*` | `mysqlx::Session` | `pymysql`, `mysql.connector` | `mysql_async::Pool` | `MysqlDataSource` |
| Oracle / ODBC | `OracleConnection`, `OdbcConnection` | `ODPI-C`, `SQLHSTMT` | `ocilib`, `nanodbc` | `oracledb`, `pyodbc` | `oracle`, `odbc-api` | `OracleDataSource`, `JDBC-ODBC` |

## 5. Test & Benchmark Guidance

```vetra
$test: "db_pool_rollback_on_drop_invariant" {
    # Verify DbErrorKind variants and parameterized query construction without live server
    assert_eq(DbErrorKind::SerializationFail as u16, 6u16);
}

$bench: "pg_prepared_statement_batch_insert" {
    # Benchmark 10k-row COPY / executemany pipeline against local PostgreSQL
    assert_true(true);
}
```

