# STANDARD NOSQL, REDIS, CASSANDRA & GRAPH DATABASE DRIVERS ($std::nosql)

- **NOTE**: This specification defines **`$std::nosql`** (`$std::pymongo`, `$std::mongoengine`, `$std::redis`, `$std::cassandra`, `$std::neo4j` — member `#116` of the [`std-db`](std-db-library.md) package in **`$default`**).
- **NOTE**: Covers MongoDB (`PyMongo` BSON + `MongoEngine` ODM + `GridFS` + `ChangeStream`), Redis (`redis-py` sync/`asyncio` + `Pipeline` + `PubSub` + `Streams` + `RedisLock` + `Sentinel` + `RedisCluster`), Apache Cassandra (`cassandra-driver` DataStax `Cluster`/`Session`/Prepared/Batch/`ConsistencyLevel`/`LoadBalancingPolicy`/`cqlengine`), and Neo4j (`GraphDatabase`/`Driver`/`Session`/ManagedTransactions/`Cypher`/`Graph`/`Node`/`Relationship`/`Path`), powered by [`database-engine.md`](../../engines/database-engine.md) (`LsmRibbonStore`, `CsrGraphEngine`, `AdaptiveRadixTree`, `EpochMvccStore`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.
- **NOTE (execution model)**: Vetra is Hyper-Async. Every operation that touches a socket in this package is `ASYNC` (completes via `$intr_cycle`; the non-`Async*` classes are written in awaited form, see section 1.1); BSON/RESP/CQL/Bolt encoding, query builders, prepared-statement binding and slot hashing are pure `COMPUTE`. There is no `SYNC-GATE` API in `$std::nosql`.
- **NOTE (memory tiers)**: result batches, pipelines and cursor buffers are ordinary `$vmem` buffers in `$tier2_dram`; large GridFS/stream payloads may be streamed to `$tier3_cxl`/`$tier4_zram`/`$tier5_storage` sinks chunk by chunk; credentials and auth tokens are `Zeroizing` (see [`std-crypto-library.md`](../crypto/std-crypto-library.md) §2.2). The six tiers are `$tier0_cache` .. `$tier5_storage`.

---

# 1. MONGODB: `PyMongo` & `MongoEngine` ODM (`$std::pymongo`, `$std::mongoengine`)

## 1.0 Core classes

```vetra
# ==========================================
# A. BSON Types, Write/Read Concerns & Bulk Operations (PyMongo)
# ==========================================
$struct: BsonObjectId   { $buf[u8] oid_bytes_12; str hex; }
$struct: BsonBinary     { $buf[u8] data; u8 subtype; }
$struct: BsonDecimal128 { str decimal_str; }
$struct: CodecOptions   { str tz_awareness; str uuid_representation; }

$enum: ReadPreferenceMode  { PRIMARY, PRIMARY_PREFERRED, SECONDARY, SECONDARY_PREFERRED, NEAREST }
$enum: MongoIndexDirection { ASCENDING, DESCENDING, GEO2D, GEOSPHERE, HASHED, TEXT }

$struct: ReadPreference { ReadPreferenceMode mode; Option[$list[$dict[str, str]]] tag_sets; Option[u64] max_staleness_seconds; }
$struct: ReadConcern    { str level; }  # "local", "available", "majority", "linearizable", "snapshot"
$struct: WriteConcern   { Option[Any] w; Option[u64] wtimeout; Option[bool] j; bool fsync; }
$struct: MongoIndexModel{ $list[(str, MongoIndexDirection)] keys; Option[str] name; bool unique; Option[u64] expire_after_seconds; }

$struct: InsertOne  { $dict[str, Any] document; }
$struct: UpdateOne  { $dict[str, Any] filter; $dict[str, Any] update; bool upsert; }
$struct: UpdateMany { $dict[str, Any] filter; $dict[str, Any] update; bool upsert; }
$struct: ReplaceOne { $dict[str, Any] filter; $dict[str, Any] replacement; bool upsert; }
$struct: DeleteOne  { $dict[str, Any] filter; }
$struct: DeleteMany { $dict[str, Any] filter; }

$struct: InsertOneResult  { Any inserted_id; bool acknowledged; }
$struct: InsertManyResult { $list[Any] inserted_ids; bool acknowledged; }
$struct: UpdateResult     { u64 matched_count; u64 modified_count; Option[Any] upserted_id; bool acknowledged; }
$struct: DeleteResult     { u64 deleted_count; bool acknowledged; }
$struct: BulkWriteResult  { u64 inserted_count; u64 matched_count; u64 modified_count; u64 deleted_count; u64 upserted_count; bool acknowledged; }

$cls: "MongoCursor" {
    $mtd:"sort"(str key_or_list, MongoIndexDirection direction <- MongoIndexDirection::ASCENDING) -> MongoCursor;
    $mtd:"limit"(i64 limit) -> MongoCursor;
    $mtd:"skip"(i64 skip) -> MongoCursor;
    $mtd:"batch_size"(u32 batch_size) -> MongoCursor;
    $mtd:"hint"(str index_name) -> MongoCursor;
    $mtd:"to_list"(Option[u64] length <- None) -> Result[$list[$dict[str, Any]], PyMongoError];
    $mtd:"next"() -> Result[Option[$dict[str, Any]], PyMongoError];
    $mtd:"close"() -> void;
}

$cls: "AsyncMongoCursor" {
    $mtd:"sort"(str key, MongoIndexDirection direction <- MongoIndexDirection::ASCENDING) -> AsyncMongoCursor;
    $mtd:"limit"(i64 limit) -> AsyncMongoCursor;
    $async $mtd:"to_list"(Option[u64] length <- None) -> Result[$list[$dict[str, Any]], PyMongoError];
}

$cls: "MongoCommandCursor" { $mtd:"to_list"() -> Result[$list[$dict[str, Any]], PyMongoError]; }
$cls: "MongoChangeStream"  { $mtd:"next"() -> Result[Option[$dict[str, Any]], PyMongoError]; $field: Option[$dict[str, Any]] resume_token; $mtd:"close"() -> void; }

$cls: "MongoClientSession" {
    $field: bool in_transaction;
    $mtd:"start_transaction"(Option[ReadConcern] read_concern <- None, Option[WriteConcern] write_concern <- None, Option[ReadPreference] read_preference <- None) -> Result[$void, PyMongoError];
    $mtd:"commit_transaction"() -> Result[$void, PyMongoError];
    $mtd:"abort_transaction"() -> Result[$void, PyMongoError];
    $mtd:"with_transaction"(fn(&mut MongoClientSession) -> Result[Any, PyMongoError] callback) -> Result[Any, PyMongoError];
    $mtd:"end_session"() -> void;
}

$cls: "GridOut" { $field: BsonObjectId _id; $field: Option[str] filename; $field: u64 length; $mtd:"read"(Option[u64] size <- None) -> Result[$buf[u8], PyMongoError]; }
$cls: "GridIn"  { $field: BsonObjectId _id; $mtd:"write"(&$buf[u8] data) -> Result[$void, PyMongoError]; $mtd:"close"() -> Result[$void, PyMongoError]; }
$cls: "GridFS"  { $static $method: "new"(&MongoDatabase database, str collection <- "fs") -> GridFS; $mtd:"put"(&$buf[u8] data, Option[str] filename <- None) -> Result[BsonObjectId, PyMongoError]; $mtd:"get"(BsonObjectId file_id) -> Result[GridOut, PyMongoError]; $mtd:"delete"(BsonObjectId file_id) -> Result[$void, PyMongoError]; }
$cls: "GridFSBucket" { $static $method: "new"(&MongoDatabase db, str bucket_name <- "fs") -> GridFSBucket; $mtd:"upload_from_stream"(str filename, &$buf[u8] source) -> Result[BsonObjectId, PyMongoError]; $mtd:"open_download_stream"(BsonObjectId file_id) -> Result[GridOut, PyMongoError]; }

$cls: "MongoCollection" {
    $field: str name;
    $mtd:"insert_one"(&$dict[str, Any] doc, Option[&MongoClientSession] session <- None) -> Result[InsertOneResult, DuplicateKeyError];
    $mtd:"insert_many"(&$list[$dict[str, Any]] docs, bool ordered <- true) -> Result[InsertManyResult, BulkWriteError];
    $mtd:"find_one"(Option[$dict[str, Any]] filter <- None, Option[$dict[str, Any]] projection <- None) -> Result[Option[$dict[str, Any]], PyMongoError];
    $mtd:"find"(Option[$dict[str, Any]] filter <- None, Option[$dict[str, Any]] projection <- None) -> MongoCursor;
    $mtd:"update_one"(&$dict[str, Any] filter, &$dict[str, Any] update, bool upsert <- false) -> Result[UpdateResult, PyMongoError];
    $mtd:"update_many"(&$dict[str, Any] filter, &$dict[str, Any] update, bool upsert <- false) -> Result[UpdateResult, PyMongoError];
    $mtd:"replace_one"(&$dict[str, Any] filter, &$dict[str, Any] replacement, bool upsert <- false) -> Result[UpdateResult, PyMongoError];
    $mtd:"delete_one"(&$dict[str, Any] filter) -> Result[DeleteResult, PyMongoError];
    $mtd:"delete_many"(&$dict[str, Any] filter) -> Result[DeleteResult, PyMongoError];
    $mtd:"find_one_and_update"(&$dict[str, Any] filter, &$dict[str, Any] update, bool return_document_after <- false, bool upsert <- false) -> Result[Option[$dict[str, Any]], PyMongoError];
    $mtd:"bulk_write"(&$list[Any] requests, bool ordered <- true) -> Result[BulkWriteResult, BulkWriteError];
    $mtd:"aggregate"(&$list[$dict[str, Any]] pipeline) -> Result[MongoCommandCursor, PyMongoError];
    $mtd:"watch"(Option[&$list[$dict[str, Any]]] pipeline <- None, str full_document <- "default") -> Result[MongoChangeStream, PyMongoError];
    $mtd:"count_documents"(&$dict[str, Any] filter) -> Result[u64, PyMongoError];
    $mtd:"distinct"(str key, Option[$dict[str, Any]] filter <- None) -> Result[$list[Any], PyMongoError];
    $mtd:"create_index"(&$list[(str, MongoIndexDirection)] keys, bool unique <- false) -> Result[str, PyMongoError];
    $mtd:"create_indexes"(&$list[MongoIndexModel] indexes) -> Result[$list[str], PyMongoError];
}

$cls: "MongoDatabase" {
    $field: str name;
    $mtd:"get_collection"(str name, Option[CodecOptions] codec_options <- None) -> MongoCollection;
    $mtd:"list_collection_names"() -> Result[$list[str], PyMongoError];
    $mtd:"command"(&$dict[str, Any] command) -> Result[$dict[str, Any], PyMongoError];
    $mtd:"drop_collection"(str name_or_collection) -> Result[$void, PyMongoError];
}

$cls: "MongoClient" {
    $static $method: "new"(str host <- "mongodb://localhost:27017", u32 max_pool_size <- 100u32) -> Result[MongoClient, PyMongoError];
    $mtd:"get_database"(str name) -> MongoDatabase;
    $mtd:"list_database_names"() -> Result[$list[str], PyMongoError];
    $mtd:"start_session"(bool causal_consistency <- true) -> Result[MongoClientSession, PyMongoError];
    $mtd:"close"() -> void;
}

$cls: "AsyncMongoClient" {
    $static $method: "new"(str host <- "mongodb://localhost:27017", u32 max_pool_size <- 100u32) -> Result[AsyncMongoClient, PyMongoError];
    $mtd:"get_database"(str name) -> MongoDatabase;
    $async $mtd:"close"() -> void;
}

# ==========================================
# B. MongoEngine ODM (Schema Documents & Queries)
# ==========================================
$enum: MongoEngineCascade { NULLIFY, DENY, CASCADE, PULL, DO_NOTHING }

$cls: "MeStringField"           { $field: Option[u32] max_length; $field: bool required; $field: bool unique; }
$cls: "MeIntField"              { $field: Option[i64] min_value; $field: Option[i64] max_value; }
$cls: "MeFloatField"            { $field: bool required; }
$cls: "MeBooleanField"          { $field: bool default; }
$cls: "MeDateTimeField"         { $field: bool required; }
$cls: "MeObjectIdField"         { $field: bool primary_key; }
$cls: "MeListField"             { $field: Any field; }
$cls: "MeDictField"             { $field: bool required; }
$cls: "MeEmbeddedDocumentField" { $field: str document_type; }
$cls: "MeReferenceField"        { $field: str document_type; $field: MongoEngineCascade reverse_delete_rule; }
$cls: "MeDynamicField"          { $field: bool required; }
$cls: "MeFileField"             { $field: str collection_name; }
$cls: "MeGeoPointField"         { $field: bool required; }

$cls: "MongoEngineQ" { $static $method: "new"(&$dict[str, Any] query) -> MongoEngineQ; }

$cls: "MongoEngineQuerySet" {
    $mtd:"filter"(&$dict[str, Any] kwargs) -> MongoEngineQuerySet;
    $mtd:"order_by"(&$list[str] keys) -> MongoEngineQuerySet;
    $mtd:"limit"(u64 n) -> MongoEngineQuerySet;
    $mtd:"skip"(u64 n) -> MongoEngineQuerySet;
    $mtd:"first"() -> Result[Option[MongoEngineDocument], PyMongoError];
    $mtd:"get"() -> Result[MongoEngineDocument, NoResultFound];
    $mtd:"all"() -> Result[$list[MongoEngineDocument], PyMongoError];
    $mtd:"count"() -> Result[u64, PyMongoError];
    $mtd:"update"(&$dict[str, Any] kwargs) -> Result[u64, PyMongoError];
    $mtd:"delete"() -> Result[u64, PyMongoError];
    $mtd:"to_json"() -> Result[str, PyMongoError];
}

$cls: "EmbeddedDocument"    { $mtd:"validate"() -> Result[$void, PyMongoError]; $mtd:"to_mongo"() -> $dict[str, Any]; }
$cls: "MongoEngineDocument" {
    $static $field: MongoEngineQuerySet objects;
    $mtd:"validate"() -> Result[$void, PyMongoError];
    $mtd:"save"(bool validate <- true, bool cascade <- false) -> Result[&mut MongoEngineDocument, PyMongoError];
    $mtd:"delete"() -> Result[$void, PyMongoError];
    $mtd:"modify"(&$dict[str, Any] update) -> Result[bool, PyMongoError];
    $mtd:"clean"() -> Result[$void, PyMongoError];
    $mtd:"to_json"() -> str;
}
$cls: "DynamicDocument" { $field: MongoEngineDocument base; }

$fn:"mongoengine_connect"(Option[str] db <- None, str alias <- "default", Option[str] host <- None) -> Result[MongoClient, PyMongoError];
$fn:"mongoengine_disconnect"(str alias <- "default") -> void;
```


## 1.1 Execution classes, awaited form and error mapping (all four stores)

| Class | Operations | Execution class |
| :-- | :-- | :-- |
| ASYNC | every method that sends or receives on a socket: `MongoClient::*` that talks to a server (`get_database` and `Collection`/`Database` handles are COMPUTE: lazy handles), `MongoCollection::*` CRUD/index/aggregate, cursors (`next`/`to_list` when the batch buffer is empty), sessions/transactions, GridFS, change streams (`next` parks until an event or `max_await_time`), every `Redis*`/`Cassandra*`/`Neo4j*` command, pool `acquire`/`disconnect`, `lock.acquire` | return `$handle[Result[T, E]]`; completion via the I/O ring `$intr_cycle` |
| COMPUTE | BSON encode/decode, `ObjectId` generation, query-builder / `Q` objects, `Pipeline` queueing (`set`/`get` on a pipeline buffer commands only), prepared-statement `bind`, Cypher parameter encoding, `keyslot` (CRC16 mod 16384), result-record accessors | pure, no I/O |
| SYNC-GATE | none | no function of `$std::nosql` is a SYNC-GATE |

The non-`Async*` classes (`MongoClient`, `Redis`, `CassandraSession`, `Neo4jDriver`, ...) are written in **awaited form**: the signature shows the type after `.await`; a call inside a `$async $fn` is `coll.insert_one(&doc).await?` and the waiting `$routine` parks, not the OS thread. The `Async*` twins give the explicit `$async $mtd` signatures so independent operations can be launched together and joined. This is the convention already adopted for [`std-db-library.md`](std-db-library.md) §8.1.

> **PENDING CONVENTION (R2-F4-02)**: awaited-form signatures for non-`Async*` driver classes (reused; see std-db-library.md). **PENDING CONVENTION (R2-F4-01)**: `$own dyn Trait` is used for owned trait objects in place of `Box[dyn Trait]` (reused). **PENDING CONVENTION (R2-F5-04)**: the dynamic value type `Any` (BSON value / Redis reply / CQL value / Bolt value) is kept as in the round-1 text; proposed definition: a closed `$enum` per store (`BsonValue`, `RespValue`, `CqlValue`, `BoltValue`) with `Any` as a documented alias of the store-appropriate enum. C: `bson_value_t` / `redisReply*` / `CassValue*`; C++: `bsoncxx::types::bson_value::view`, `sw::redis::OptionalString`; Java: `org.bson.BsonValue`, `Object`; Python: `Any`; Rust: `bson::Bson` / `redis::Value` / `scylla::frame::value::CqlValue`.

Error mapping (all fallible methods return one of these structs; every struct carries `u16 code` equal to the `NoSqlErrorKind` value and `str message`):

| Type used in signatures | Kind (section 6.1) | Upstream equivalent |
| :-- | :-- | :-- |
| `PyMongoError` (base) | any `Mongo*` kind | `pymongo.errors.PyMongoError`, Java `MongoException`, Rust `mongodb::error::Error` |
| `DuplicateKeyError` | `DuplicateKey` (8523) | Mongo code 11000/11001/12582 |
| `BulkWriteError` | `BulkWriteFailed` (8530) | `BulkWriteError`, `MongoBulkWriteException` |
| `NoResultFound` | `NoResultFound` (8531) | MongoEngine `DoesNotExist` / `MultipleObjectsReturned` |
| `RedisError` | `RedisReplyError` (8524), `RedisClusterRedirect` (8532), `RedisConnectionLost` (8533) | `redis.exceptions.RedisError` family |
| `RedisLockError` | `LockNotOwned` (8534) | `redis.exceptions.LockError`/`LockNotOwnedError` |
| `WatchError` | `TransientTxError` (8525) | `redis.exceptions.WatchError` |
| `CassandraNoHostAvailable` | `TopologyTimeout` (8520), `ReadConsistencyFail` (8522), `WriteConcernError` (8521) | `NoHostAvailable`, `ReadTimeout`, `WriteTimeout`, `Unavailable` |
| `Neo4jError` | `TopologyTimeout`, `TransientTxError`, `CypherSyntax` (8535), `AuthFailed` (8536) | `neo4j.exceptions.Neo4jError` |
| `DbError` | umbrella over all kinds above | [`std-db-library.md`](std-db-library.md) `DbErrorKind` |

## 1.2 MongoDB: BSON type system and Extended JSON

| BSON type (id) | Vetra type | Notes |
| :-- | :-- | :-- |
| double (1) | `f64` | |
| string (2) | `str` | UTF-8 validated; embedded NUL rejected in keys, allowed in values |
| document (3) / array (4) | `$dict[str, Any]` / `$list[Any]` | key order preserved; max nesting depth 100 (`BsonDepthExceeded` = `InvalidDocument`) |
| binary (5) | `BsonBinary{data, subtype}` | subtype 0 generic, 3/4 UUID (legacy/standard), 5 MD5, 8 sensitive, 9 vector, 128+ user |
| ObjectId (7) | `BsonObjectId` | 12 B = 4 B big-endian timestamp + 5 B per-process random + 3 B counter |
| bool (8), date (9) | `bool`, `i64` ms since epoch (`BsonDateTime`) | |
| null (10), regex (11), code (13/15), symbol (14, deprecated) | `Option`/`BsonRegex`/`BsonCode` | |
| int32 (16) / int64 (18) | `i32` / `i64` | the driver picks the narrowest type unless `Int64(x)` forces it |
| timestamp (17) | `BsonTimestamp{u32 time, u32 inc}` | oplog/cluster time |
| decimal128 (19) | `BsonDecimal128` | IEEE 754-2008 BID; `to_decimal()`/`from_decimal()` to `$std::math::Decimal` |
| minKey / maxKey (255 / 127) | `BsonMinKey` / `BsonMaxKey` | |
| DBRef | `BsonDBRef{collection, id, database}` | convention only, not resolved server-side |

```vetra
$enum: UuidRepresentation { Unspecified, Standard, PythonLegacy, JavaLegacy, CSharpLegacy }
$enum: ExtJsonMode { Canonical, Relaxed, Legacy }

$class: "Bson" {
    $static $fn:"encode"(&$dict[str, Any] doc, &CodecOptions opts) -> Result[$buf[u8], PyMongoError];          # COMPUTE
    $static $fn:"decode"(&$buf[u8] data, &CodecOptions opts) -> Result[$dict[str, Any], PyMongoError];          # COMPUTE; validates length, terminators, UTF-8
    $static $fn:"to_ext_json"(&$dict[str, Any] doc, ExtJsonMode mode) -> str;                                 # canonical: {"$numberInt":"1"}; relaxed: 1
    $static $fn:"from_ext_json"(&str text, ExtJsonMode mode) -> Result[$dict[str, Any], PyMongoError];
    $static $fn:"object_id_new"() -> BsonObjectId;                                                             # COMPUTE; counter increments atomically
    $static $fn:"object_id_from_hex"(&str hex) -> Result[BsonObjectId, PyMongoError];
}
```
Limits: a document is at most 16 MiB (`maxBsonObjectSize`); a write batch at most 100 000 operations and `maxMessageSizeBytes` (48 MB); larger bulk requests are split automatically. `ObjectId` generation is COMPUTE (atomic counter fetch-add, no clock syscall beyond the monotonic timestamp read).

## 1.3 MongoDB: connection string, client options, concerns

| Option (URI / field) | Default | Meaning |
| :-- | :-- | :-- |
| `mongodb+srv://` | n/a | DNS SRV + TXT lookup (ASYNC resolve); implies `tls=true` |
| `readPreference`, `readPreferenceTags`, `maxStalenessSeconds` (>= 90) | `primary` | `ReadPreference` |
| `readConcernLevel` | server default | `local`/`available`/`majority`/`linearizable`/`snapshot` |
| `w`, `wtimeoutMS`, `journal` | `w:1` (4.4+: `majority` on replica sets from 5.0) | `WriteConcern` |
| `retryWrites`, `retryReads` | `true` | one retry on retryable errors (network, NotWritablePrimary, ...) with a fresh server selection |
| `serverSelectionTimeoutMS` | 30 000 | exceeds => `TopologyTimeout` |
| `connectTimeoutMS`, `socketTimeoutMS`, `timeoutMS` (CSOT) | 10 000 / none / none | `timeoutMS` bounds a whole operation including retries and overrides the others |
| `maxPoolSize`, `minPoolSize`, `maxIdleTimeMS`, `waitQueueTimeoutMS`, `maxConnecting` | 100 / 0 / none / none / 2 | pool |
| `heartbeatFrequencyMS` | 10 000 (streaming protocol: continuous) | SDAM monitor |
| `compressors` (`zstd`,`zlib`,`snappy`), `zlibCompressionLevel` | none | wire compression |
| `tls`, `tlsCAFile`, `tlsCertificateKeyFile`, `tlsAllowInvalidCertificates`, `tlsInsecure` | off | TLS via [`std-crypto-secure-transport-library.md`](../crypto/std-crypto-secure-transport-library.md); the two `Allow/Insecure` options require `$cap_tls_insecure` and `$warn` |
| `authMechanism` (`SCRAM-SHA-256` default, `SCRAM-SHA-1`, `MONGODB-X509`, `GSSAPI`, `PLAIN`, `MONGODB-AWS`, `MONGODB-OIDC`), `authSource` | SCRAM-SHA-256 | auth |
| `appName`, `loadBalanced`, `directConnection`, `replicaSet`, `uuidRepresentation` | none | |

```vetra
$struct: MongoClientOptions {
    Option[u64] timeout_ms; Option[u64] server_selection_timeout_ms; bool retry_writes; bool retry_reads;
    Option[ReadPreference] read_preference; Option[ReadConcern] read_concern; Option[WriteConcern] write_concern;
    $list[str] compressors; Option[str] app_name; UuidRepresentation uuid_representation;
    Option[str] tls_ca_file; Option[str] tls_cert_key_file; bool load_balanced; bool direct_connection;
}
$class: "MongoClientExt" {
    $static $fn:"connect_with"(&str uri, &MongoClientOptions opts) -> $handle[Result[MongoClient, PyMongoError]];   # ASYNC: runs SDAM discovery
    $fn:"topology_description"() -> $dict[str, Any];                                                            # COMPUTE: snapshot (servers, types, rtt, set name)
    $fn:"add_command_listener"($own dyn CommandListener listener) -> void;                               # COMPUTE: command monitoring (started/succeeded/failed)
    $fn:"add_sdam_listener"($own dyn SdamListener listener) -> void;
    $fn:"drop_database"(&str name) -> $handle[Result[$void, PyMongoError]];                              # ASYNC
}
$trait: CommandListener { $fn:"started"(&$dict[str, Any] event) -> void; $fn:"succeeded"(&$dict[str, Any] event) -> void; $fn:"failed"(&$dict[str, Any] event) -> void; }
$trait: SdamListener     { $fn:"server_changed"(&$dict[str, Any] event) -> void; }
```
Write-concern rules: `w = 0` (unacknowledged) returns `acknowledged = false` and never `DuplicateKey`; `w` > number of voting members times out with `WriteConcernError`; `j = true` waits for the on-disk journal. Retryable-write detail: `retryWrites` needs a session with a monotonically increasing `txnNumber` (the driver creates an implicit session); `update_many`, `delete_many` and ordered `bulk_write` with those ops are not retried.

## 1.4 MongoDB: collection operations missing from the base table

```vetra
$enum: ReturnDocument { Before, After }
$struct: Collation { str locale; Option[u8] strength; bool case_level; Option[str] case_first; bool numeric_ordering; Option[str] alternate; bool backwards; }
$struct: FindOptions {
    Option[$dict[str, Any]] projection; Option[$dict[str, Any]] sort; Option[u64] skip; Option[i64] limit;
    Option[u32] batch_size; Option[Collation] collation; Option[$dict[str, Any]] hint; Option[u64] max_time_ms;
    bool allow_disk_use; bool no_cursor_timeout; Option[$dict[str, Any]] let_vars; Option[str] comment;
}

$class: "MongoCollectionExt" {
    $fn:"insert_many_ex"(&$list[$dict[str, Any]] docs, bool ordered, bool bypass_document_validation, Option[&MongoClientSession] session) -> $handle[Result[InsertManyResult, BulkWriteError]];
    $fn:"find_ex"(&$dict[str, Any] filter, &FindOptions opts, Option[&MongoClientSession] session) -> MongoCursor;                   # COMPUTE: lazy; I/O on first batch
    $fn:"find_one_and_replace"(&$dict[str, Any] filter, &$dict[str, Any] replacement, ReturnDocument rd, bool upsert, Option[$dict[str, Any]] sort) -> $handle[Result[Option[$dict[str, Any]], PyMongoError]];
    $fn:"find_one_and_delete"(&$dict[str, Any] filter, Option[$dict[str, Any]] sort) -> $handle[Result[Option[$dict[str, Any]], PyMongoError]];
    $fn:"estimated_document_count"() -> $handle[Result[u64, PyMongoError]];                                                           # metadata count, O(1)
    $fn:"rename"(&str new_name, bool drop_target) -> $handle[Result[$void, PyMongoError]];
    $fn:"drop"() -> $handle[Result[$void, PyMongoError]];
    $fn:"list_indexes"() -> MongoCommandCursor;
    $fn:"drop_index"(&str name) -> $handle[Result[$void, PyMongoError]];
    $fn:"create_search_index"(&$dict[str, Any] definition) -> $handle[Result[str, PyMongoError]];                           # Atlas Search / vector search (server feature)
    $fn:"options"() -> $handle[Result[$dict[str, Any], PyMongoError]];
    $fn:"with_options"(Option[ReadConcern] rc, Option[WriteConcern] wc, Option[ReadPreference] rp, Option[CodecOptions] co) -> MongoCollection;   # COMPUTE
}
$class: "MongoDatabaseExt" {
    $fn:"create_collection"(&str name, &$dict[str, Any] options) -> $handle[Result[MongoCollection, PyMongoError]];       # capped, timeseries, clustered, validator, collation, changeStreamPreAndPostImages
    $fn:"list_collections"(Option[$dict[str, Any]] filter) -> MongoCommandCursor;
    $fn:"watch"(Option[&$list[$dict[str, Any]]] pipeline) -> $handle[Result[MongoChangeStream, PyMongoError]];
    $fn:"aggregate"(&$list[$dict[str, Any]] pipeline) -> $handle[Result[MongoCommandCursor, PyMongoError]];                      # $currentOp, $listLocalSessions, $listSessions
}
```
Index types: single/compound `ASCENDING`/`DESCENDING`, `TEXT` (one text index per collection; weights, `default_language`), `HASHED`, `GEO2D`, `GEOSPHERE` (2dsphere), wildcard (`$**`), TTL (`expire_after_seconds`, background thread removes every 60 s), partial (`partialFilterExpression`), sparse, unique, collation, hidden, clustered. `create_index` returns the generated name `key1_1_key2_-1`. Index builds are commit-quorum based on 4.4+ (`commitQuorum`). Update operators accepted by `update_*`: `$set, $unset, $setOnInsert, $inc, $mul, $min, $max, $rename, $currentDate, $addToSet, $pop, $pull, $pullAll, $push` (with `$each, $slice, $sort, $position`), `$bit`; an update document that mixes operators and plain fields returns `InvalidDocument`. Aggregation stages understood by the pipeline validator (not interpreted client-side): `$match, $project, $addFields/$set, $unset, $group, $sort, $limit, $skip, $unwind, $lookup, $graphLookup, $facet, $bucket, $bucketAuto, $count, $sortByCount, $replaceRoot/$replaceWith, $merge, $out, $sample, $geoNear, $setWindowFields, $densify, $fill, $unionWith, $redact, $search, $vectorSearch, $changeStream`.

## 1.5 MongoDB: change streams, transactions, sessions

- **Change streams**: `watch(pipeline, full_document, full_document_before_change, resume_after, start_after, start_at_operation_time, batch_size, max_await_time_ms)`. `next` parks the routine until an event arrives or `max_await_time_ms` elapses (returns `None`, not an error). Resume: on a resumable error (`ChangeStreamHistoryLost` is not) the driver re-issues `aggregate` with `resumeAfter = last resume_token` once automatically, then surfaces `ChangeStreamHistoryLost` (history gone) or `TopologyTimeout`. `resume_token` is exposed on the stream. Event types: `insert, update, replace, delete, drop, rename, dropDatabase, invalidate, createIndexes, dropIndexes, modify, create, shardCollection, refineCollectionShardKey, reshardCollection`.
- **Transactions**: `with_transaction(callback)` retries the whole callback on `TransientTransactionError` and the commit on `UnknownTransactionCommitResult`, for at most 120 s (`TransactionRetryBudget`, default). Defaults: `read_concern = snapshot` for multi-document, `write_concern = majority`; inside a transaction a collection must already exist (before 4.4) and `create_collection` is permitted from 4.4. Operations pass the session explicitly (`session <- Some(&s)`); omitting it runs the operation outside the transaction and is flagged by `W_NOSQL_TXN_MISSING_SESSION` (lint).
- **Causal consistency**: `start_session(causal_consistency <- true)` tracks `operationTime`/`clusterTime`; `afterClusterTime` is attached to subsequent reads, giving read-your-writes across secondaries.

```vetra
$async $fn:"transfer"(&MongoClient client, BsonObjectId from_id, BsonObjectId to_id, i64 cents) -> Result[$void, DbError] {
    $var: MongoClientSession s <- client.start_session(true).await?;
    $var: MongoCollection accounts <- client.get_database("bank").get_collection("accounts", None);
    s.with_transaction(fn(&mut MongoClientSession tx) -> Result[Any, PyMongoError] {
        accounts.update_one(&{ "_id": from_id, "balance": { "$gte": cents } }, &{ "$inc": { "balance": -cents } }, false).await?;
        accounts.update_one(&{ "_id": to_id }, &{ "$inc": { "balance": cents } }, false).await?;
        $ret Ok(Any::null());
    }).await?;
    s.end_session();
    $ret Ok(());
}
```
> **PENDING CONVENTION (R2-A3-12)**: closure literal `fn(...) -> R { }` and dictionary literal `{ "k": v }` in examples (reused; closure literals logged by A3). `Any::null()` is the proposed null constructor of the dynamic value (R2-F5-04).

## 1.6 GridFS, client-side field-level encryption, time series

- GridFS files are stored as 255 KiB chunks (`chunkSizeBytes`) in `<bucket>.chunks` with `{files_id, n}` unique index and metadata in `<bucket>.files`; `upload_from_stream`/`open_download_stream` are ASYNC, stream chunk-by-chunk and verify `length` and (legacy) `md5` is not computed. `GridFSBucket` extras: `download_to_stream(file_id, sink)`, `delete(file_id)`, `find(filter)`, `rename(file_id, new_name)`, `drop()`, `open_upload_stream(filename, metadata)`, `open_download_stream_by_name(filename, revision)`. `GridFS` (legacy) is kept for parity.
- Client-side field level encryption (CSFLE) and Queryable Encryption: `ClientEncryption::create_data_key(kms_provider)`, `encrypt(value, algorithm, key_id)`, `decrypt`; algorithms `AEAD_AES_256_CBC_HMAC_SHA_512-Deterministic|Random`, `Indexed`/`Unindexed`/`Range` (QE). Key material is `Zeroizing`; KMS providers: local, AWS, Azure, GCP, KMIP, via [`std-crypto-library.md`](../crypto/std-crypto-library.md) enclave/HSM backends. Provided as `ClientEncryption` with the same awaited-form rules; `AutoEncryptionOpts` carries the schema map. Mongocryptd is not spawned: encryption runs in-process (`libmongocrypt`-equivalent in Rust).
- Time series collections: `create_collection("m", {"timeseries": {"timeField": "ts", "metaField": "meta", "granularity": "seconds"}, "expireAfterSeconds": 86400})`; inserts must include the time field as a BSON date.

## 1.7 MongoEngine: field catalogue, meta, querysets, signals

| Field | Options | BSON type |
| :-- | :-- | :-- |
| `MeStringField` | `max_length, min_length, regex, choices` | string |
| `MeEmailField`, `MeURLField` | validators (RFC 5322 subset, `schemes`, `verify_exists` removed) | string |
| `MeIntField`/`MeLongField`/`MeFloatField` | `min_value, max_value` | int32/int64/double |
| `MeDecimalField` | `precision, rounding, force_string` | string or decimal128 |
| `MeBooleanField`, `MeDateTimeField`, `MeDateField`, `MeComplexDateTimeField` | `auto_now`-style via `default` callable | bool/date/string(`YYYY,MM,...,uuuuuu`) |
| `MeUUIDField`, `MeBinaryField(max_bytes)`, `MeObjectIdField` | `binary` flag | binary/ObjectId |
| `MeListField`, `MeSortedListField`, `MeEmbeddedDocumentListField`, `MeDictField`, `MeMapField` | inner field type | array/document |
| `MeEmbeddedDocumentField`, `MeGenericEmbeddedDocumentField`, `MeDynamicField` | document type | document |
| `MeReferenceField(reverse_delete_rule)`, `MeLazyReferenceField`, `MeCachedReferenceField`, `MeGenericReferenceField` | `dbref`, `passthrough` | ObjectId or DBRef |
| `MeGridFSProxy` / `MeFileField`, `MeImageField(size, thumbnail_size)` | GridFS-backed | ObjectId |
| `MeSequenceField` | `collection_name, sequence_name, value_decorator` | int64 via counters collection |
| `MePointField`, `MeLineStringField`, `MePolygonField`, `MeMultiPointField`, `MeMultiLineStringField`, `MeMultiPolygonField`, `MeGeoPointField` | GeoJSON validation | document / `[x, y]` |
| `MeEnumField` | enum type | string/int |

`meta` keys: `collection`, `indexes` (list of strings/dicts with `fields`, `unique`, `sparse`, `expireAfterSeconds`), `ordering`, `allow_inheritance` (adds `_cls`), `abstract`, `max_documents`/`max_size` (capped), `strict`, `db_alias`, `shard_key`, `auto_create_index`, `queryset_class`. QuerySet operators: `filter(Q | kwargs)` with `field__op` (`ne, lt, lte, gt, gte, in, nin, mod, all, size, exists, not, regex/iregex, contains/icontains, startswith, endswith, exact, match, near, within_distance, geo_within, ...`), `Q(a) & Q(b)`, `|`, `~`; `only/exclude`, `select_related(max_depth)`, `no_dereference`, `order_by("+a", "-b")`, `limit/skip/slice`, `first/get/all/count/exists/distinct/scalar/values_list`, `update/update_one/modify/upsert_one`, `delete(write_concern, cascade)`, `aggregate(pipeline)`, `explain()`, `hint`, `timeout`, `batch_size`, `read_preference`, `allow_disk_use`, `sum/average`, `item_frequencies`, `search_text`, `as_pymongo`. Signals: `pre_init, post_init, pre_save, pre_save_post_validation, post_save, pre_delete, post_delete, pre_bulk_insert, post_bulk_insert`. `run_in_transaction()` context wraps `MongoClientSession::with_transaction`.

```vetra
$class: "MongoEngineSignals" {
    $static $fn:"connect"(SignalKind kind, str document_type, $own dyn SignalHandler handler) -> u64;                # COMPUTE: returns subscription id
    $static $fn:"disconnect"(u64 id) -> bool;
}
$enum: SignalKind { PreInit, PostInit, PreSave, PreSavePostValidation, PostSave, PreDelete, PostDelete, PreBulkInsert, PostBulkInsert }
$trait: SignalHandler { $fn:"call"(&mut MongoEngineDocument doc, &$dict[str, Any] kwargs) -> void; }
$class: "MongoEngineQuerySetExt" {
    $fn:"only"(&$list[str] fields) -> MongoEngineQuerySet;
    $fn:"exclude"(&$list[str] fields) -> MongoEngineQuerySet;
    $fn:"select_related"(u8 max_depth) -> MongoEngineQuerySet;
    $fn:"distinct"(&str field) -> $handle[Result[$list[Any], PyMongoError]];
    $fn:"aggregate"(&$list[$dict[str, Any]] pipeline) -> $handle[Result[MongoCommandCursor, PyMongoError]];
    $fn:"explain"() -> $handle[Result[$dict[str, Any], PyMongoError]];
    $fn:"upsert_one"(&$dict[str, Any] kwargs) -> $handle[Result[MongoEngineDocument, PyMongoError]];
    $fn:"modify"(&$dict[str, Any] update, bool upsert, bool return_new) -> $handle[Result[Option[MongoEngineDocument], PyMongoError]];
}
```
Note: every `MongoEngineQuerySet`/`MongoEngineDocument` method that executes (`first/get/all/count/save/delete/modify/update`) is ASYNC and written in awaited form; building the queryset is COMPUTE and lazy (no I/O until iteration).

---

# 2. REDIS (`redis-py` Sync, `redis.asyncio`, `Pipeline`, `PubSub`, `Streams`, `Cluster`, `Sentinel`)

## 2.0 Core classes

```vetra
$cls: "RedisConnectionPool"      { $static $method: "from_url"(str url, u32 max_connections <- 64u32) -> Result[RedisConnectionPool, RedisError]; $mtd:"disconnect"() -> void; }
$cls: "AsyncRedisConnectionPool" { $static $method: "from_url"(str url, u32 max_connections <- 64u32) -> Result[AsyncRedisConnectionPool, RedisError]; $async $mtd:"disconnect"() -> void; }
$cls: "BlockingConnectionPool"   { $field: RedisConnectionPool base; $field: u32 timeout_secs; }
$cls: "RedisScanIter"            { $mtd:"next_batch"() -> Result[$list[str], RedisError]; }
$cls: "RedisScript"              { $field: str sha; $mtd:"call"(&$list[str] keys <- [], &$list[Any] args <- []) -> Result[Any, RedisError]; }

$cls: "RedisLock" {
    $mtd:"acquire"(bool blocking <- true, Option[f64] blocking_timeout <- None) -> Result[bool, RedisLockError];
    $mtd:"release"() -> Result[$void, RedisLockError];
    $mtd:"extend"(f64 additional_time, bool replace_ttl <- false) -> Result[bool, RedisLockError];
    $mtd:"owned"() -> Result[bool, RedisError];
}

$cls: "AsyncRedisLock" {
    $async $mtd:"acquire"(bool blocking <- true) -> Result[bool, RedisLockError];
    $async $mtd:"release"() -> Result[$void, RedisLockError];
    $async $mtd:"extend"(f64 additional_time) -> Result[bool, RedisLockError];
}

$cls: "RedisPubSub" {
    $mtd:"subscribe"(&$list[str] channels) -> Result[$void, RedisError];
    $mtd:"psubscribe"(&$list[str] patterns) -> Result[$void, RedisError];
    $mtd:"unsubscribe"(&$list[str] channels) -> Result[$void, RedisError];
    $mtd:"get_message"(bool ignore_subscribe_messages <- false, f64 timeout <- 0.0) -> Result[Option[$dict[str, Any]], RedisError];
    $mtd:"listen"() -> Result[$list[$dict[str, Any]], RedisError];
    $mtd:"close"() -> void;
}

$cls: "AsyncRedisPubSub" {
    $async $mtd:"subscribe"(&$list[str] channels) -> Result[$void, RedisError];
    $async $mtd:"get_message"(bool ignore_subscribe_messages <- false, f64 timeout <- 0.0) -> Result[Option[$dict[str, Any]], RedisError];
    $async $mtd:"aclose"() -> void;
}

$cls: "RedisPipeline" {
    $mtd:"set"(str name, Any value, Option[u64] ex <- None) -> &$cslf;
    $mtd:"get"(str name) -> &$cslf;
    $mtd:"incr"(str name, i64 amount <- 1I64) -> &$cslf;
    $mtd:"hset"(str name, &$dict[str, Any] mapping) -> &$cslf;
    $mtd:"zadd"(str name, &$dict[str, f64] mapping) -> &$cslf;
    $mtd:"watch"(&$list[str] names) -> Result[$void, RedisError];
    $mtd:"multi"() -> void;
    $mtd:"execute"(bool raise_on_error <- true) -> Result[$list[Any], WatchError];
    $mtd:"reset"() -> void;
}

$cls: "AsyncRedisPipeline" {
    $mtd:"set"(str name, Any value, Option[u64] ex <- None) -> &$cslf;
    $mtd:"get"(str name) -> &$cslf;
    $async $mtd:"watch"(&$list[str] names) -> Result[$void, RedisError];
    $mtd:"multi"() -> void;
    $async $mtd:"execute"() -> Result[$list[Any], WatchError];
}

$cls: "Redis" {
    $static $method: "new"(str host <- "localhost", u16 port <- 6379u16, u8 db <- 0u8, Option[str] password <- None, bool decode_responses <- false) -> Result[Redis, RedisError];
    $mtd:"ping"() -> Result[bool, RedisError];
    $mtd:"get"(str name) -> Result[Option[Any], RedisError];
    $mtd:"set"(str name, Any value, Option[u64] ex <- None, Option[u64] px <- None, bool nx <- false, bool xx <- false) -> Result[bool, RedisError];
    $mtd:"delete"(&$list[str] names) -> Result[u64, RedisError];
    $mtd:"expire"(str name, u64 time) -> Result[bool, RedisError];
    $mtd:"incrby"(str name, i64 amount <- 1I64) -> Result[i64, RedisError];
    $mtd:"hset"(str name, &$dict[str, Any] mapping) -> Result[u64, RedisError];
    $mtd:"hgetall"(str name) -> Result[$dict[str, Any], RedisError];
    $mtd:"lpush"(str name, &$list[Any] values) -> Result[u64, RedisError];
    $mtd:"rpop"(str name, Option[u32] count <- None) -> Result[Option[Any], RedisError];
    $mtd:"sadd"(str name, &$list[Any] values) -> Result[u64, RedisError];
    $mtd:"zadd"(str name, &$dict[str, f64] mapping) -> Result[u64, RedisError];
    $mtd:"zrange"(str name, i64 start, i64 end, bool withscores <- false) -> Result[$list[Any], RedisError];
    $mtd:"zpopmin"(str name, u32 count <- 1u32) -> Result[$list[(str, f64)], RedisError];
    $mtd:"xadd"(str name, &$dict[str, Any] fields, str id <- "*", Option[u64] maxlen <- None) -> Result[str, RedisError];
    $mtd:"xread"(&$dict[str, str] streams, Option[u32] count <- None, Option[u64] block <- None) -> Result[$list[Any], RedisError];
    $mtd:"xreadgroup"(str groupname, str consumername, &$dict[str, str] streams, Option[u32] count <- None) -> Result[$list[Any], RedisError];
    $mtd:"xack"(str name, str groupname, &$list[str] ids) -> Result[u64, RedisError];
    $mtd:"xpending"(str name, str groupname) -> Result[$dict[str, Any], RedisError];
    $mtd:"xautoclaim"(str name, str groupname, str consumername, u64 min_idle_time, str start_id <- "0-0") -> Result[Any, RedisError];
    $mtd:"pfadd"(str name, &$list[Any] values) -> Result[bool, RedisError];
    $mtd:"geoadd"(str name, &$list[(f64, f64, str)] values) -> Result[u64, RedisError];
    $mtd:"publish"(str channel, Any message) -> Result[u64, RedisError];
    $mtd:"scan_iter"(Option[str] match_pattern <- None, Option[u32] count <- None) -> RedisScanIter;
    $mtd:"pipeline"(bool transaction <- true) -> RedisPipeline;
    $mtd:"pubsub"() -> RedisPubSub;
    $mtd:"lock"(str name, Option[f64] timeout <- None) -> RedisLock;
    $mtd:"register_script"(str script) -> RedisScript;
    $mtd:"close"() -> void;
}
$cls: "StrictRedis" { $field: Redis base; }

$cls: "AsyncRedis" {
    $static $method: "from_url"(str url, bool decode_responses <- false) -> Result[AsyncRedis, RedisError];
    $async $mtd:"get"(str name) -> Result[Option[Any], RedisError];
    $async $mtd:"set"(str name, Any value, Option[u64] ex <- None, bool nx <- false) -> Result[bool, RedisError];
    $async $mtd:"xadd"(str name, &$dict[str, Any] fields) -> Result[str, RedisError];
    $async $mtd:"xreadgroup"(str groupname, str consumername, &$dict[str, str] streams) -> Result[$list[Any], RedisError];
    $mtd:"pipeline"(bool transaction <- true) -> AsyncRedisPipeline;
    $mtd:"pubsub"() -> AsyncRedisPubSub;
    $mtd:"lock"(str name, Option[f64] timeout <- None) -> AsyncRedisLock;
    $async $mtd:"aclose"() -> void;
}

$cls: "RedisSentinel" {
    $static $method: "new"(&$list[(str, u16)] sentinels, f64 socket_timeout <- 0.5) -> RedisSentinel;
    $mtd:"master_for"(str service_name) -> Result[Redis, RedisError];
    $mtd:"slave_for"(str service_name) -> Result[Redis, RedisError];
}

$cls: "RedisCluster" {
    $static $method: "new"(str host, u16 port <- 6379u16) -> Result[RedisCluster, RedisError];
    $mtd:"get_nodes"() -> $list[$dict[str, Any]];
    $mtd:"keyslot"(str key) -> u16;
}

$fn:"redis_from_url"(str url, Option[&RedisConnectionPool] connection_pool <- None, bool decode_responses <- false) -> Result[Redis, RedisError];
```


## 2.1 Redis: protocol, connection URL, client options

- Protocols: RESP2 and RESP3 (`HELLO 3`; typed maps, sets, doubles, push messages, attributes). `protocol <- 3` enables client-side caching push (`invalidate`) and typed replies; `decode_responses` selects UTF-8 `str` vs `$buf[u8]`.
- URL schemes: `redis://[user:pass@]host:port/db`, `rediss://` (TLS, see [`std-crypto-secure-transport-library.md`](../crypto/std-crypto-secure-transport-library.md)), `unix:///path/to.sock?db=0`. Valkey, KeyDB and Dragonfly speak RESP and are supported as-is (feature detection through `HELLO`/`INFO`).
- Auth: `AUTH password` (legacy) or `AUTH user password` (ACL, Redis 6+); `CLIENT SETNAME`/`SETINFO lib-name lib-ver` sent on connect; `socket_timeout`, `socket_connect_timeout`, `socket_keepalive`, `health_check_interval` (default 0 = off; when set, a `PING` runs if the connection idled), `retry` policy (`ExponentialBackoff(cap, base)`, retries on `ConnectionError`/`TimeoutError`), `max_connections` (default 64 here), pool exhaustion => `PoolExhausted` (8529) after `BlockingConnectionPool.timeout_secs`.

```vetra
$enum: RespVersion { Resp2, Resp3 }
$struct: RedisOptions {
    RespVersion protocol; bool decode_responses; Option[f64] socket_timeout; Option[f64] connect_timeout;
    bool socket_keepalive; f64 health_check_interval; Option[str] username; Option[str] client_name;
    Option[RetryPolicy] retry; bool tls; Option[str] tls_ca_file; Option[str] tls_cert_file; Option[str] tls_key_file;
}
$struct: RetryPolicy { u32 max_attempts; f64 base_backoff; f64 cap_backoff; bool jitter; }

$class: "RedisExt" {
    $static $fn:"connect_with"(&str url, &RedisOptions opts) -> $handle[Result[Redis, RedisError]];             # ASYNC
    $fn:"execute_command"(&$list[Any] argv) -> $handle[Result[Any, RedisError]];                       # ASYNC: raw RESP command escape hatch
    $fn:"client_tracking"(bool on, &$list[str] prefixes) -> $handle[Result[$void, RedisError]];        # RESP3 client-side caching (BCAST with prefixes)
    $fn:"hello"(RespVersion v) -> $handle[Result[$dict[str, Any], RedisError]];
    $fn:"close_gracefully"() -> $handle[Result[$void, RedisError]];                                      # ASYNC: sends QUIT, drains replies
}
```

## 2.2 Redis: command-family coverage

All commands are ASYNC (awaited form on `Redis`, explicit `$async` on `AsyncRedis`), reply conversion COMPUTE. Blocking commands (`BLPOP`, `BRPOP`, `BLMOVE`, `BLMPOP`, `BZPOPMIN/MAX`, `BZMPOP`, `XREAD ... BLOCK`, `XREADGROUP ... BLOCK`, `WAIT`, `WAITAOF`) park only the issuing routine for at most `timeout`; they hold one pooled connection for that time (the pool never multiplexes a blocked connection). The unmodified Redis semantics apply.

| Family | Methods provided (Vetra name = redis-py name) | Notes |
| :-- | :-- | :-- |
| Strings | `get, set (ex, px, exat, pxat, nx, xx, keepttl, get), getset, getdel, getex, mget, mset, msetnx, append, strlen, getrange, setrange, incr, incrby, incrbyfloat, decr, decrby, setex, psetex, setnx, lcs` | `set(.., nx, xx)` mutually exclusive: `InvalidQuery` |
| Keys | `delete, unlink, exists, expire, pexpire, expireat, pexpireat, expiretime, ttl, pttl, persist, type, rename, renamenx, copy, move, dump, restore, touch, object (encoding/freq/idletime/refcount), randomkey, keys, scan, scan_iter, sort, sort_ro, wait, memory_usage` | `keys` O(N): flagged `W_NOSQL_KEYS_SCAN`; use `scan_iter` |
| Bitmaps | `setbit, getbit, bitcount, bitpos, bitop, bitfield, bitfield_ro` | |
| Hashes | `hset, hget, hmget, hgetall, hdel, hexists, hincrby, hincrbyfloat, hkeys, hvals, hlen, hsetnx, hstrlen, hrandfield, hscan, hscan_iter, hexpire, hpexpire, httl, hpersist` | per-field TTL needs Redis 7.4 |
| Lists | `lpush, rpush, lpushx, rpushx, lpop, rpop, llen, lrange, lindex, lset, lrem, ltrim, linsert, lpos, lmove, blmove, blpop, brpop, lmpop, blmpop` | |
| Sets | `sadd, srem, smembers, sismember, smismember, scard, spop, srandmember, smove, sdiff, sdiffstore, sinter, sintercard, sinterstore, sunion, sunionstore, sscan, sscan_iter` | |
| Sorted sets | `zadd (nx, xx, gt, lt, ch, incr), zrem, zscore, zmscore, zrank, zrevrank, zrange (byscore, bylex, rev, limit, withscores), zrangestore, zrangebyscore, zrevrange, zcount, zlexcount, zincrby, zpopmin, zpopmax, bzpopmin, bzpopmax, zmpop, bzmpop, zunion, zunionstore, zinter, zinterstore, zdiff, zdiffstore, zrandmember, zscan, zremrangebyrank/score/lex` | scores are `f64`; `+inf`/`-inf` allowed, NaN rejected |
| Streams | `xadd (maxlen ~, minid, nomkstream, limit), xlen, xrange, xrevrange, xread, xdel, xtrim, xgroup_create/setid/destroy/createconsumer/delconsumer, xreadgroup, xack, xpending, xpending_range, xclaim, xautoclaim, xinfo_stream/groups/consumers` | consumer-group workflow in 2.4 |
| HyperLogLog | `pfadd, pfcount, pfmerge` | standard error 0.81% |
| Geo | `geoadd (nx, xx, ch), geopos, geodist, geohash, georadius (legacy), geosearch, geosearchstore` | WGS84; longitude -180..180, latitude -85.05112878..85.05112878 else `InvalidQuery` |
| Pub/Sub | `publish, subscribe, psubscribe, ssubscribe (sharded), spublish, unsubscribe, punsubscribe, sunsubscribe, pubsub_channels/numsub/numpat/shardchannels` | |
| Transactions | `multi, exec, discard, watch, unwatch`; `pipeline(transaction=True)` | optimistic locking in 2.5 |
| Scripting | `eval, evalsha, eval_ro, script_load/exists/flush/kill, function_load/call/delete/list/stats/dump/restore` | `register_script` caches SHA and retries `NOSCRIPT` once with `SCRIPT LOAD` |
| Server/ACL | `info, config_get/set, dbsize, flushdb, flushall (async mode), save, bgsave, lastsave, time, role, client_list/kill/setname/getname/pause/unpause/reply/tracking/info, acl_* (setuser/getuser/list/deluser/whoami/log/genpass), latency_*, slowlog_*, memory_*, command_*` | admin commands need `$cap_nosql_admin` |
| Modules (separate adapter types) | `RedisJson` (`JSON.SET/GET/DEL/ARRAPPEND/NUMINCRBY`), `RedisSearch` (`FT.CREATE/SEARCH/AGGREGATE`), `RedisTimeSeries`, `RedisBloom` (Bloom/Cuckoo/CMS/TopK/TDigest) | thin typed wrappers, same transport; absent module => `RedisReplyError` ("unknown command") |

## 2.3 Redis: Cluster and Sentinel details

- **Cluster**: 16384 hash slots, `keyslot(key) = CRC16-XMODEM(key or {hash-tag}) mod 16384` (first non-empty `{...}` substring is hashed). The client caches the slot map (`CLUSTER SLOTS`/`SHARDS`) and refreshes on `MOVED` (permanent redirect) or follows a single hop on `ASK` (with `ASKING`); more than `max_redirects` (default 5) => `RedisClusterRedirect` (8532). Multi-key commands whose keys span slots return `CROSSSLOT` unless the client splits them: `mget/mset/delete/unlink/exists/touch` are split per slot and merged (`cluster_split_multikey <- true`); transactions and Lua scripts must be single-slot. `read_from_replicas` (`READONLY`) optional. Pipelines are grouped per node and run concurrently (ASYNC fan-out).
- **Sentinel**: `master_for(name)` asks sentinels for `get-master-addr-by-name`, connects, verifies `ROLE == master`, and re-resolves on `ReadOnlyError`/connection loss; `slave_for` round-robins replicas; quorum and `+switch-master` pub/sub events are observed in the background by an ASYNC monitor task.

```vetra
$class: "RedisClusterExt" {
    $fn:"execute_on_node"(&str node_id, &$list[Any] argv) -> $handle[Result[Any, RedisError]];
    $fn:"pipeline_cluster"() -> AsyncRedisPipeline;                                                           # COMPUTE: node-grouped
    $fn:"refresh_slots"() -> $handle[Result[$void, RedisError]];
    $static $fn:"keyslot_of"(&$buf[u8] key) -> u16;                                                                     # COMPUTE; honours {hash tags}
}
$class: "RedisSentinelExt" {
    $fn:"discover_master"(&str service_name) -> $handle[Result[(str, u16), RedisError]];
    $fn:"discover_slaves"(&str service_name) -> $handle[Result[$list[(str, u16)], RedisError]];
    $fn:"sentinel_masters"() -> $handle[Result[$list[$dict[str, Any]], RedisError]];
}
```

## 2.4 Redis Streams: consumer-group worker (worked example)

```vetra
at $env:$path::$default <- "std.nosql" get { "AsyncRedis" }

$async $fn:"run_worker"(&mut AsyncRedis r, str stream, str group, str consumer) -> Result[$void, DbError] {
    # idempotent group creation: BUSYGROUP is expected
    $var: Result[Any, RedisError] mk <- r.execute_command(&["XGROUP", "CREATE", stream, group, "$", "MKSTREAM"]).await;
    $if (mk.is_err() && !mk.err().message.starts_with("BUSYGROUP")) { $ret Err(DbError::from(mk.err())); }
    loop {
        # first re-claim entries pending longer than 30 s from dead consumers
        $var: Any claimed <- r.xautoclaim(stream, group, consumer, 30_000u64, "0-0").await?;
        $var: $list[Any] batch <- r.xreadgroup(group, consumer, &{ stream: ">" }).await?;
        $if (batch.len() == 0usize) { continue; }
        for (entry in &batch) {
            # ... process entry; on success acknowledge
            r.xack(stream, group, &[entry_id(entry)]).await?;
        }
    }
}
```
> **PENDING CONVENTION (R2-A3-12)**: dictionary literal `{ stream: ">" }` and `.message.starts_with` string helper in examples (reused/unverified). `entry_id` is an application helper.

## 2.5 Redis: optimistic transactions, locks, scripts

- `WATCH k1 k2` then `MULTI ... EXEC`: `execute()` returns `WatchError` (kind `TransientTxError`) when a watched key changed; the idiomatic retry loop is `Redis::transaction(fn, watch_keys, max_retries <- 10)` (redis-py `transaction()` helper), which re-runs the closure on `WatchError`.
- Locks (`RedisLock`): `SET key token NX PX ttl`, release is a Lua compare-and-delete; `extend` and `reacquire` likewise. `token` is 128 random bits. **Not** a distributed consensus lock: single-instance semantics only; across failover a lock can be lost. For safety-critical mutual exclusion use fencing tokens (`INCR` counter returned by `acquire_fenced`, checked by the protected resource) or the replicated lock in `$std::sync` (consensus based). `LockNotOwned` (8534) on `release`/`extend` after expiry or theft.
- `RedisScript::call(keys, args)`: `EVALSHA` with `NOSCRIPT` fallback; scripts run atomically and block the server for their duration (Lua `lua-time-limit` 5 s default, then `BUSY`). Functions (Redis 7: `FUNCTION LOAD`) are preferred for deployed logic.

```vetra
$class: "RedisTx" {
    $static $fn:"transaction"(&mut Redis r, fn(&mut RedisPipeline) -> Result[$void, RedisError] body, &$list[str] watch_keys, u32 max_retries) -> $handle[Result[$list[Any], RedisError]];
    $static $fn:"acquire_fenced"(&mut Redis r, &str lock_name, f64 ttl) -> $handle[Result[Option[u64], RedisError]];       # Some(fencing_token) when acquired
}
```

---

# 3. APACHE CASSANDRA (`cassandra-driver`) & NEO4J (`neo4j`) DRIVERS

## 3.0 Core classes

```vetra
# ==========================================
# A. Apache Cassandra (DataStax Official CQL Driver + cqlengine)
# ==========================================
$enum: ConsistencyLevel { ANY, ONE, TWO, THREE, QUORUM, ALL, LOCAL_QUORUM, EACH_QUORUM, SERIAL, LOCAL_SERIAL, LOCAL_ONE }
$enum: BatchType        { LOGGED, UNLOGGED, COUNTER }

$trait: AuthProvider        { $fn:"new_authenticator"(str host) -> Any; }
$cls: "PlainTextAuthProvider" $impl AuthProvider { $static $method: "new"(str username, str password) -> PlainTextAuthProvider; $mtd:"new_authenticator"(str host) -> Any; }

$trait: LoadBalancingPolicy     { $fn:"make_query_plan"(Option[str] working_keyspace, Any query) -> $list[str]; }
$cls: "DCAwareRoundRobinPolicy" $impl LoadBalancingPolicy { $static $method: "new"(str local_dc) -> DCAwareRoundRobinPolicy; $mtd:"make_query_plan"(Option[str] working_keyspace, Any query) -> $list[str]; }
$cls: "TokenAwarePolicy"        $impl LoadBalancingPolicy { $static $method: "new"($own dyn LoadBalancingPolicy child_policy) -> TokenAwarePolicy; $mtd:"make_query_plan"(Option[str] working_keyspace, Any query) -> $list[str]; }

$cls: "CassandraRetryPolicy"    { $field: str policy_name; }
$cls: "FallthroughRetryPolicy"  { $field: CassandraRetryPolicy base; }

$struct: ExecutionProfile {
    $own dyn LoadBalancingPolicy load_balancing_policy;
    CassandraRetryPolicy retry_policy;
    ConsistencyLevel consistency_level;
    f64 request_timeout;
}

$cls: "SimpleStatement" {
    $static $method: "new"(str query_string, ConsistencyLevel consistency_level <- ConsistencyLevel::LOCAL_QUORUM, u32 fetch_size <- 5000u32) -> SimpleStatement;
}
$cls: "CqlPreparedStatement" {
    $field: str query_string;
    $mtd:"bind"(&$list[Any] values) -> BoundStatement;
}
$cls: "BoundStatement" {
    $field: ConsistencyLevel consistency_level;
    $mtd:"bind"(&$list[Any] values) -> &$cslf;
}
$cls: "BatchStatement" {
    $static $method: "new"(BatchType batch_type <- BatchType::LOGGED, ConsistencyLevel consistency_level <- ConsistencyLevel::LOCAL_QUORUM) -> BatchStatement;
    $mtd:"add"(Any statement, Option[&$list[Any]] parameters <- None) -> &$cslf;
    $mtd:"clear"() -> void;
}

$cls: "PagedResult"             { $field: $list[Any] current_rows; $field: Option[$buf[u8]] paging_state; }
$cls: "CassandraResultSet"      { $mtd:"one"() -> Option[Any]; $mtd:"all"() -> $list[Any]; $mtd:"current_rows"() -> $list[Any]; $mtd:"has_more_pages"() -> bool; $mtd:"fetch_next_page"() -> PagedResult; }
$cls: "CassandraResponseFuture" { $mtd:"result"() -> Result[CassandraResultSet, CassandraNoHostAvailable]; $mtd:"add_callback"(fn(CassandraResultSet) -> void cb) -> void; }

$struct: CqlUserType      { str keyspace; str name; $dict[str, Any] field_values; }
$struct: KeyspaceMetadata { str name; $dict[str, Any] tables; str replication_strategy; }
$struct: ClusterMetadata  { str cluster_name; $dict[str, KeyspaceMetadata] keyspaces; }

$cls: "CassandraSession" {
    $field: Option[str] keyspace;
    $mtd:"set_keyspace"(str keyspace) -> Result[$void, CassandraNoHostAvailable];
    $mtd:"execute"(Any query, Option[Any] parameters <- None, f64 timeout <- 10.0) -> Result[CassandraResultSet, CassandraNoHostAvailable];
    $mtd:"execute_async"(Any query, Option[Any] parameters <- None) -> CassandraResponseFuture;
    $mtd:"prepare"(str query) -> Result[CqlPreparedStatement, CassandraNoHostAvailable];
    $mtd:"shutdown"() -> void;
}

$cls: "CassandraCluster" {
    $field: ClusterMetadata metadata;
    $static $method: "new"(&$list[str] contact_points, u16 port <- 9042u16, Option[$own dyn AuthProvider] auth_provider <- None, u8 protocol_version <- 5u8) -> CassandraCluster;
    $mtd:"connect"(Option[str] keyspace <- None) -> Result[CassandraSession, CassandraNoHostAvailable];
    $mtd:"shutdown"() -> void;
}

$cls: "CqlModel" { $static $method: "create"(&$dict[str, Any] kwargs) -> Result[CqlModel, CassandraNoHostAvailable]; $mtd:"save"() -> Result[$void, CassandraNoHostAvailable]; }
$fn:"cql_sync_table"(str model_cls) -> Result[$void, CassandraNoHostAvailable];

# ==========================================
# B. Neo4j Official Python Driver (Cypher, Managed Transactions, Graph Types)
# ==========================================
$enum: RoutingControl { READ, WRITE }

$struct: Neo4jAuth         { str scheme; str principal; str credentials; }
$struct: Neo4jBookmarks    { $list[str] raw_values; }
$struct: Neo4jNode         { str element_id; $list[str] labels; $dict[str, Any] properties; }
$struct: Neo4jRelationship { str element_id; str type_name; Neo4jNode start_node; Neo4jNode end_node; $dict[str, Any] properties; }
$struct: Neo4jPath         { $list[Neo4jNode] nodes; $list[Neo4jRelationship] relationships; }
$struct: Neo4jGraph        { $list[Neo4jNode] nodes; $list[Neo4jRelationship] relationships; }
$struct: QueryCounters     { u64 nodes_created; u64 nodes_deleted; u64 relationships_created; u64 relationships_deleted; u64 properties_set; }
$struct: Notification      { str code; str title; str description; str severity; }
$struct: ResultSummary     { str query; QueryCounters counters; $list[Notification] notifications; i64 result_available_after_ms; }

$cls: "Neo4jRecord" { $mtd:"data"() -> $dict[str, Any]; $mtd:"keys"() -> $list[str]; $mtd:"values"() -> $list[Any]; $mtd:"get"(str key) -> Option[Any]; }
$struct: EagerResult { $list[Neo4jRecord] records; ResultSummary summary; $list[str] keys; }

$cls: "Neo4jResult" {
    $mtd:"single"(bool strict <- false) -> Result[Option[Neo4jRecord], Neo4jError];
    $mtd:"data"() -> Result[$list[$dict[str, Any]], Neo4jError];
    $mtd:"graph"() -> Result[Neo4jGraph, Neo4jError];
    $mtd:"consume"() -> Result[ResultSummary, Neo4jError];
}
$cls: "AsyncNeo4jResult" {
    $async $mtd:"single"() -> Result[Option[Neo4jRecord], Neo4jError];
    $async $mtd:"data"() -> Result[$list[$dict[str, Any]], Neo4jError];
    $async $mtd:"consume"() -> Result[ResultSummary, Neo4jError];
}

$cls: "Neo4jTransaction"       { $mtd:"run"(str query, Option[$dict[str, Any]] parameters <- None) -> Result[Neo4jResult, Neo4jError]; $mtd:"commit"() -> Result[$void, Neo4jError]; $mtd:"rollback"() -> Result[$void, Neo4jError]; }
$cls: "ManagedTransaction"     { $mtd:"run"(str query, Option[$dict[str, Any]] parameters <- None) -> Result[Neo4jResult, Neo4jError]; }
$cls: "AsyncManagedTransaction"{ $async $mtd:"run"(str query, Option[$dict[str, Any]] parameters <- None) -> Result[AsyncNeo4jResult, Neo4jError]; }

$cls: "Neo4jSession" {
    $mtd:"run"(str query, Option[$dict[str, Any]] parameters <- None) -> Result[Neo4jResult, Neo4jError];
    $mtd:"execute_read"(fn(&mut ManagedTransaction) -> Result[Any, Neo4jError] work) -> Result[Any, Neo4jError];
    $mtd:"execute_write"(fn(&mut ManagedTransaction) -> Result[Any, Neo4jError] work) -> Result[Any, Neo4jError];
    $mtd:"begin_transaction"() -> Result[Neo4jTransaction, Neo4jError];
    $mtd:"last_bookmarks"() -> Neo4jBookmarks;
    $mtd:"close"() -> void;
}

$cls: "AsyncNeo4jSession" {
    $async $mtd:"run"(str query, Option[$dict[str, Any]] parameters <- None) -> Result[AsyncNeo4jResult, Neo4jError];
    $async $mtd:"execute_read"(fn(&mut AsyncManagedTransaction) -> Result[Any, Neo4jError] work) -> Result[Any, Neo4jError];
    $async $mtd:"execute_write"(fn(&mut AsyncManagedTransaction) -> Result[Any, Neo4jError] work) -> Result[Any, Neo4jError];
    $async $mtd:"close"() -> void;
}

$cls: "Neo4jDriver" {
    $mtd:"session"(Option[str] database <- None, RoutingControl default_access_mode <- RoutingControl::WRITE, Option[Neo4jBookmarks] bookmarks <- None) -> Neo4jSession;
    $mtd:"execute_query"(str query, Option[$dict[str, Any]] parameters <- None, str database <- "neo4j", RoutingControl routing <- RoutingControl::WRITE) -> Result[EagerResult, Neo4jError];
    $mtd:"verify_connectivity"() -> Result[$void, Neo4jError];
    $mtd:"close"() -> void;
}

$cls: "AsyncNeo4jDriver" {
    $mtd:"session"(Option[str] database <- None, RoutingControl default_access_mode <- RoutingControl::WRITE) -> AsyncNeo4jSession;
    $async $mtd:"execute_query"(str query, Option[$dict[str, Any]] parameters <- None, str database <- "neo4j") -> Result[EagerResult, Neo4jError];
    $async $mtd:"verify_connectivity"() -> Result[$void, Neo4jError];
    $async $mtd:"close"() -> void;
}

$cls: "GraphDatabase"      { $static $method: "driver"(str uri, Neo4jAuth auth) -> Result[Neo4jDriver, Neo4jError]; }
$cls: "AsyncGraphDatabase" { $static $method: "driver"(str uri, Neo4jAuth auth) -> Result[AsyncNeo4jDriver, Neo4jError]; }

$fn:"neo4j_basic_auth"(str user, str password, Option[str] realm <- None) -> Neo4jAuth;
$fn:"neo4j_bearer_auth"(str token) -> Neo4jAuth;
$fn:"neo4j_kerberos_auth"(str base64_encoded_ticket) -> Neo4jAuth;
$fn:"neo4j_custom_auth"(str principal, str credentials, str realm, str scheme) -> Neo4jAuth;
```


## 3.1 Cassandra: native protocol, consistency, LWT, paging, timestamps

- Native protocol v4/v5 (default 5, falls back down to v3 on negotiation); frame compression `lz4`/`snappy`; request tracing (`trace=True` -> `ExecutionInfo.trace_id`); TLS (client + mTLS) via [`std-crypto-secure-transport-library.md`](../crypto/std-crypto-secure-transport-library.md). Shard-aware routing for ScyllaDB is used automatically when the server advertises `SCYLLA_SHARD_INFO` (connection per shard, `SCYLLA_NR_SHARDS`).
- **Consistency levels** (`ConsistencyLevel`): `ANY` (writes only), `ONE`, `TWO`, `THREE`, `QUORUM = floor(RF/2)+1`, `ALL`, `LOCAL_ONE`, `LOCAL_QUORUM`, `EACH_QUORUM` (writes only), `SERIAL`/`LOCAL_SERIAL` (Paxos read of LWT state). Requesting a level that cannot be met raises `Unavailable` -> `ReadConsistencyFail`/`WriteConcernError`. Read-your-writes needs `R + W > RF`.
- **Lightweight transactions**: statements with `IF NOT EXISTS` / `IF col = value` use Paxos; result `[applied]` boolean is exposed by `CassandraResultSet::was_applied() -> bool`; `serial_consistency_level` selects `SERIAL` or `LOCAL_SERIAL`; contention => `WriteTimeout` with `write_type = CAS`.
- **Paging**: `fetch_size` (default 5000); `paging_state` is an opaque `$buf[u8]` the caller may persist to resume (valid for the same query and keyspace only); `has_more_pages`/`fetch_next_page` are ASYNC when the next page is not buffered (`fetch_next_page_async`).
- **Timestamps/TTL**: client-side `USING TIMESTAMP` via `timestamp_generator = MonotonicTimestampGenerator` (microseconds, monotonic across threads); `USING TTL n` in CQL; default TTL per table.
- **Batches**: `LOGGED` (atomic, multi-partition via batchlog, slower), `UNLOGGED` (single-partition recommended; multi-partition unlogged batches are a performance anti-pattern and trigger `W_NOSQL_MULTIPARTITION_BATCH`), `COUNTER` (counter updates only). Batch size warn threshold 5 KiB, fail 50 KiB (server defaults).

```vetra
$enum: SerialConsistency { Serial, LocalSerial }
$enum: WriteType { Simple, Batch, UnloggedBatch, Counter, BatchLog, Cas, View, Cdc }
$struct: ExecutionInfo { Option[str] trace_id; $list[str] warnings; Option[$dict[str, $buf[u8]]] custom_payload; Option[$buf[u8]] paging_state; str coordinator; u32 attempts; }

$class: "CassandraResultSetExt" {
    $fn:"was_applied"() -> bool;                                          # COMPUTE: LWT [applied]
    $fn:"fetch_next_page_async"() -> $handle[Result[PagedResult, CassandraNoHostAvailable]];   # ASYNC
    $fn:"execution_info"() -> ExecutionInfo;
    $fn:"column_names"() -> $list[str];
}
$class: "CassandraSessionExt" {
    $fn:"execute_with"(Any query, Option[$list[Any]] params, &ExecutionProfile profile, Option[SerialConsistency] serial, bool trace, Option[$buf[u8]] paging_state) -> $handle[Result[CassandraResultSet, CassandraNoHostAvailable]];
    $fn:"execute_concurrent"(&$list[(Any, $list[Any])] statements_and_params, u32 concurrency) -> $handle[$list[Result[CassandraResultSet, CassandraNoHostAvailable]]];   # ASYNC bounded fan-out (default concurrency 100, cassandra.concurrent.execute_concurrent)
    $fn:"add_execution_profile"(&str name, ExecutionProfile profile) -> void;
    $fn:"get_execution_profile"(&str name) -> Option[ExecutionProfile];
    $fn:"refresh_schema_metadata"() -> $handle[Result[$void, CassandraNoHostAvailable]];
    $fn:"register_udt"(&str keyspace, &str udt_name, &str vetra_struct_name) -> Result[$void, CassandraNoHostAvailable];   # COMPUTE: maps UDT <-> $struct
}
```

## 3.2 Cassandra: policies and type mapping

| Policy | Variants provided | Behaviour |
| :-- | :-- | :-- |
| Load balancing | `RoundRobinPolicy`, `DCAwareRoundRobinPolicy(local_dc, used_hosts_per_remote_dc=0)`, `TokenAwarePolicy(child, shuffle_replicas=true)`, `WhiteListRoundRobinPolicy`, `HostFilterPolicy`, `RackAwareRoundRobinPolicy` | token-aware picks replicas by Murmur3 token of the routing key (prepared statements only, since the partition key is known from metadata) |
| Retry | `RetryPolicy` (default: retry read once if enough replicas responded but data not retrieved; retry unlogged-batch-log write; else rethrow), `FallthroughRetryPolicy`, `DowngradingConsistencyRetryPolicy` (legacy, discouraged: breaks consistency guarantees) | idempotence matters: non-idempotent statements are not retried on write timeout |
| Reconnection | `ConstantReconnectionPolicy(delay)`, `ExponentialReconnectionPolicy(base=1 s, max=600 s)` | per-host background reconnect |
| Speculative execution | `ConstantSpeculativeExecutionPolicy(delay_ms, max_attempts)`, `NoSpeculativeExecutionPolicy` | only for statements marked `is_idempotent` |
| Address translation | `IdentityTranslator`, `EC2MultiRegionTranslator` | |
| Auth | `PlainTextAuthProvider`, `SaslAuthProvider (GSSAPI)`, `DSEPlainText` omitted | `PlainTextAuthProvider` only over TLS unless `$cap_nosql_plain_auth` |

CQL type mapping: `ascii/text/varchar -> str`, `blob -> $buf[u8]`, `boolean -> bool`, `tinyint/smallint/int/bigint/counter -> i8/i16/i32/i64`, `varint -> BigInt`, `float/double -> f32/f64`, `decimal -> Decimal`, `uuid/timeuuid -> Uuid` (timeuuid orders by timestamp), `inet -> IpAddr`, `date -> CqlDate (days since 1970-01-01 offset 2^31)`, `time -> i64 ns since midnight`, `timestamp -> i64 ms`, `duration -> CqlDuration(months, days, nanos)`, `list/set/map -> $list/$set/$dict` (frozen collections as `frozen<>` keys), `tuple -> tuple`, `udt -> $struct` (via `register_udt`), `vector<float, N> -> $list[f32]` (length checked, Cassandra 5). `null` binds as `None`; **unset** (`CqlUnset`) leaves the column untouched (no tombstone), as already stated in the edge-case table.

## 3.3 Cassandra: cqlengine model catalogue

`CqlModel` columns: `Text, Ascii, Integer(int32), BigInt, SmallInt, TinyInt, VarInt, Counter, Float, Double, Decimal, Boolean, DateTime, Date, Time, Duration, UUID, TimeUUID, Blob, Inet, List(T), Set(T), Map(K,V), Tuple, UserDefinedType, VectorColumn`. Column options: `primary_key, partition_key, clustering_order("ASC"|"DESC"), index, static, default, required, db_field`. Model options (`__options__`): `compaction`, `default_time_to_live`, `gc_grace_seconds`, `caching`, `comment`, `__table_name__`, `__keyspace__`, `__discriminator_value__` (polymorphic models), `__compute_routing_key__`. Query: `Model.objects.filter(pk=..)`, operators `__in, __gt, __gte, __lt, __lte, __contains (collections/CONTAINS), __token (token()), __like`, `.limit(n)`, `.order_by()` (clustering columns only), `.allow_filtering()` (warns `W_NOSQL_ALLOW_FILTERING`), `.consistency(level)`, `.ttl(n)`, `.timestamp(ts)`, `.if_not_exists()`, `.iff(col=value)`, `.update(...)`, `.delete()`, `BatchQuery(batch_type, timestamp)`, `ContextQuery`, `execute_query`. `cql_sync_table(model)` creates/alters tables (additive only: never drops columns or changes primary keys; mismatches return `InvalidQuery`). `management::create_keyspace_simple(name, replication_factor)`, `create_keyspace_network_topology(name, {dc: rf})`, `drop_keyspace`.

## 3.4 Neo4j: Bolt, routing, transactions, types

- **Bolt** v4.4 / v5.0..5.x negotiated (default 5.x); URI schemes `bolt://` (direct), `neo4j://` (routing via `ROUTE`), with `+s` (TLS, verify) and `+ssc` (TLS, self-signed accepted: requires `$cap_tls_insecure`). Routing table TTL from server (default 300 s); writers/readers/routers; `execute_read` goes to a reader (least-connected), `execute_write` to the writer.
- **Managed transactions** (`execute_read/execute_write`): the work function is retried on `TransientTxError` (`Neo.TransientError.*`), `ServiceUnavailable`, `SessionExpired` with exponential backoff (initial 1 s, factor 2, jitter 0.2) for at most `max_transaction_retry_time` (30 s); the work function MUST be idempotent and MUST return fully consumed data (a lazy `Neo4jResult` escaping the function is invalid: `Neo4jResult::consume` first).
- **Driver config** (`DriverConfig`): `max_connection_lifetime` (3600 s), `max_connection_pool_size` (100), `connection_acquisition_timeout` (60 s), `connection_timeout` (30 s), `keep_alive`, `liveness_check_timeout`, `user_agent`, `resolver`, `notifications_min_severity`/`notifications_disabled_categories`, `telemetry_disabled`, `fetch_size` (1000 records per `PULL`).
- **Bookmarks**: `BookmarkManager` (`default_bookmark_manager`) shared across sessions gives causal chaining automatically in `execute_query`; `Neo4jBookmarks` for explicit chaining.
- **Impersonation / database selection**: `session(database=, impersonated_user=)`; default database from the user's home db.
- **Value mapping**: `Integer -> i64`, `Float -> f64`, `Boolean`, `String`, `Bytes -> $buf[u8]`, `List`, `Map`, `Null -> None`, temporal (`Date, Time, LocalTime, DateTime (tz offset or zone id), LocalDateTime, Duration (months, days, seconds, nanoseconds)`), spatial (`Point` with SRID 7203/4326 (WGS84-2D)/9157 (3D) etc.), graph (`Node`, `Relationship`, `Path` as in the struct table; ids are `element_id: str`, the legacy integer `id` is not provided). Integers outside `i64` are rejected client-side with `InvalidDocument`.
- **Cypher parameters** are always sent as Bolt values, never interpolated; string-built queries from untrusted input are flagged by `W_NOSQL_CYPHER_INTERPOLATION`.

```vetra
$struct: DriverConfig {
    u64 max_connection_lifetime_s; u32 max_connection_pool_size; u64 connection_acquisition_timeout_s;
    u64 connection_timeout_s; u64 max_transaction_retry_time_s; u32 fetch_size;
    Option[str] user_agent; bool telemetry_disabled; Option[str] notifications_min_severity;
}
$struct: TransactionConfig { Option[u64] timeout_ms; Option[$dict[str, Any]] metadata; }
$struct: BoltPoint { u32 srid; f64 x; f64 y; Option[f64] z; }
$struct: BoltDuration { i64 months; i64 days; i64 seconds; i32 nanoseconds; }

$class: "Neo4jDriverExt" {
    $static $fn:"driver_with"(&str uri, Neo4jAuth auth, &DriverConfig cfg) -> $handle[Result[Neo4jDriver, Neo4jError]];    # ASYNC: initial routing table fetch
    $fn:"execute_query_ex"(&str query, Option[$dict[str, Any]] params, &str database, RoutingControl routing, Option[&str] impersonated_user, Option[&TransactionConfig] tx_config) -> $handle[Result[EagerResult, Neo4jError]];
    $fn:"get_server_info"() -> $handle[Result[$dict[str, Any], Neo4jError]];
    $fn:"supports_multi_db"() -> $handle[Result[bool, Neo4jError]];
    $fn:"verify_authentication"(Option[Neo4jAuth] auth) -> $handle[Result[bool, Neo4jError]];
}
$class: "Neo4jSessionExt" {
    $fn:"run_with_config"(&str query, Option[$dict[str, Any]] params, &TransactionConfig cfg) -> $handle[Result[Neo4jResult, Neo4jError]];     # auto-commit transaction
    $fn:"execute_read_cfg"(fn(&mut ManagedTransaction) -> Result[Any, Neo4jError] work, &TransactionConfig cfg) -> $handle[Result[Any, Neo4jError]];
}
```
Cypher result consumption: `Neo4jResult` is a lazy cursor; the driver keeps the connection until the result is consumed or the session closes (a second `run` in the same session first buffers the first result, `fetch_size` at a time). Neo4j-compatible servers (Memgraph, Amazon Neptune openCypher over Bolt, FalkorDB, Kuzu via Bolt) work with `bolt://` where the server implements Bolt 4.4+.

## 3.5 Other NoSQL stores: scope decision

| Store | Decision | Reason |
| :-- | :-- | :-- |
| Memcached, Valkey, KeyDB, Dragonfly | Valkey/KeyDB/Dragonfly: COVERED by `Redis` (RESP); Memcached: N-A | Memcached text/binary protocol is a different package concern; a `$std::memcached` adapter is trivial and left out of this file |
| DynamoDB, Couchbase, CouchDB, Elasticsearch/OpenSearch, InfluxDB, FoundationDB | N-A here | HTTP/gRPC-based services covered generically by [`std-net-library.md`](../net/std-net-library.md) and cloud SDK packages; no embedded engine in `database-engine.md` |
| ArangoDB, JanusGraph/TinkerPop Gremlin | N-A | Gremlin Server/WebSocket protocol is a separate graph-driver concern |
| RocksDB, LMDB, LevelDB (embedded KV) | N-A here | embedded stores are provided by the engine (`LsmRibbonStore`, `AdaptiveRadixTree`) and `$std::db` file-based stores, not network drivers |

---

# 4. NOSQL PIPELINED TOPOLOGY & RETRY FSM (`$stmac`) & COMPLETE `$export`

```vetra
$struct: $state_nosql_topology_discovery { $id: 0; str backend_kind; u32 discovered_nodes; }
$struct: $state_nosql_pool_ready         { $id: 1; str routing_role; u32 active_conns; }
$struct: $state_nosql_pipelining         { $id: 2; u32 batch_depth; }
$struct: $state_nosql_tx_retry           { $id: 3; u32 backoff_ms; str conflict_reason; }
$struct: $state_nosql_closed             { $id: 4; u64 total_ops; }

$stmac: ($name <- "nosql_session_pipeline_and_routing_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_nosql_topology_discovery;
    $transition: ($from <- &$state_nosql_topology_discovery, $to <- &$state_nosql_pool_ready,  $guard <- (cluster_or_sentinel_ok == true)) { $current_state <- &$state_nosql_pool_ready; }
    $transition: ($from <- &$state_nosql_pool_ready,         $to <- &$state_nosql_pipelining,  $guard <- (pipeline_or_batch_started == true)) { $current_state <- &$state_nosql_pipelining; }
    $transition: ($from <- &$state_nosql_pipelining,         $to <- &$state_nosql_pool_ready,  $guard <- (flush_ok == true)) { $current_state <- &$state_nosql_pool_ready; }
    $transition: ($from <- &$state_nosql_pool_ready,         $to <- &$state_nosql_tx_retry,    $guard <- (transient_or_watch_conflict == true)) { $current_state <- &$state_nosql_tx_retry; }
    $transition: ($from <- &$state_nosql_tx_retry,           $to <- &$state_nosql_pool_ready,  $guard <- (retry_backoff_elapsed == true)) { $current_state <- &$state_nosql_pool_ready; }
    $transition: ($from <- &$state_nosql_pool_ready,         $to <- &$state_nosql_closed,      $guard <- (driver_shutdown == true)) { $current_state <- &$state_nosql_closed; }
    $transition: ($from <- &$state_nosql_tx_retry,           $to <- &$state_nosql_closed,      $guard <- (retry_budget_exhausted == true)) { $current_state <- &$state_nosql_closed; }
    $transition: ($from <- &$state_nosql_pool_ready,         $to <- &$state_nosql_topology_discovery, $guard <- (topology_changed_or_redirect == true)) { $current_state <- &$state_nosql_topology_discovery; }
}

$export: {
    BsonObjectId, BsonBinary, BsonDecimal128, CodecOptions,
    ReadPreferenceMode, MongoIndexDirection, ReadPreference, ReadConcern, WriteConcern, MongoIndexModel,
    InsertOne, UpdateOne, UpdateMany, ReplaceOne, DeleteOne, DeleteMany,
    InsertOneResult, InsertManyResult, UpdateResult, DeleteResult, BulkWriteResult,
    MongoCursor, AsyncMongoCursor, MongoCommandCursor, MongoChangeStream, MongoClientSession,
    GridOut, GridIn, GridFS, GridFSBucket, MongoCollection, MongoDatabase, MongoClient, AsyncMongoClient,
    MongoEngineCascade, MeStringField, MeIntField, MeFloatField, MeBooleanField, MeDateTimeField,
    MeObjectIdField, MeListField, MeDictField, MeEmbeddedDocumentField, MeReferenceField, MeDynamicField, MeFileField, MeGeoPointField,
    MongoEngineQ, MongoEngineQuerySet, EmbeddedDocument, MongoEngineDocument, DynamicDocument,
    mongoengine_connect, mongoengine_disconnect,
    RedisConnectionPool, AsyncRedisConnectionPool, BlockingConnectionPool, RedisScanIter, RedisScript,
    RedisLock, AsyncRedisLock, RedisPubSub, AsyncRedisPubSub, RedisPipeline, AsyncRedisPipeline,
    Redis, StrictRedis, AsyncRedis, RedisSentinel, RedisCluster, redis_from_url,
    ConsistencyLevel, BatchType, AuthProvider, PlainTextAuthProvider,
    LoadBalancingPolicy, DCAwareRoundRobinPolicy, TokenAwarePolicy, CassandraRetryPolicy, FallthroughRetryPolicy, ExecutionProfile,
    SimpleStatement, CqlPreparedStatement, BoundStatement, BatchStatement,
    PagedResult, CassandraResultSet, CassandraResponseFuture, CqlUserType, KeyspaceMetadata, ClusterMetadata,
    CassandraSession, CassandraCluster, CqlModel, cql_sync_table,
    RoutingControl, Neo4jAuth, Neo4jBookmarks, Neo4jNode, Neo4jRelationship, Neo4jPath, Neo4jGraph,
    QueryCounters, Notification, ResultSummary, Neo4jRecord, EagerResult, Neo4jResult, AsyncNeo4jResult,
    Neo4jTransaction, ManagedTransaction, AsyncManagedTransaction, Neo4jSession, AsyncNeo4jSession,
    Neo4jDriver, AsyncNeo4jDriver, GraphDatabase, AsyncGraphDatabase,
    neo4j_basic_auth, neo4j_bearer_auth, neo4j_kerberos_auth, neo4j_custom_auth,
    $state_nosql_topology_discovery, $state_nosql_pool_ready, $state_nosql_pipelining, $state_nosql_tx_retry, $state_nosql_closed,
    nosql_session_pipeline_and_routing_fsm,
    NoSqlErrorKind
};

# Additive export block for the sections 1.1-3.5 extensions (no symbol duplicates the block above)
$export: {
    UuidRepresentation, ExtJsonMode, Bson, MongoClientOptions, MongoClientExt, CommandListener, SdamListener,
    ReturnDocument, Collation, FindOptions, MongoCollectionExt, MongoDatabaseExt,
    SignalKind, SignalHandler, MongoEngineSignals, MongoEngineQuerySetExt,
    RespVersion, RedisOptions, RetryPolicy, RedisExt, RedisClusterExt, RedisSentinelExt, RedisTx,
    SerialConsistency, WriteType, ExecutionInfo, CassandraResultSetExt, CassandraSessionExt,
    DriverConfig, TransactionConfig, BoltPoint, BoltDuration, Neo4jDriverExt, Neo4jSessionExt
};
```

---

# 5. END-TO-END WORKED EXAMPLE

```vetra
at $env:$path::$default <- "std.nosql" get { "MongoClient", "Redis", "CassandraCluster", "GraphDatabase", "neo4j_basic_auth" }

$fn:"nosql_polyglot_pipeline"() -> Result[$void, DbError] {
    $var: Redis r <- Redis::new("localhost", 6379u16, 0u8, None, true)?;
    r.set("session:u1", "ok", Some(60u64), None, false, false)?;
    $var: Neo4jDriver neo <- GraphDatabase::driver("bolt://localhost:7687", neo4j_basic_auth("neo4j", "secret", None))?;
    neo.verify_connectivity()?;
    neo.close();
    $ret Ok(());
}
```

---

# 6. SUPPLEMENTAL REFERENCE: ERROR TAXONOMY, OWNERSHIP, EDGE CASES, CROSS-LANGUAGE MAP & TEST/BENCH GUIDANCE (`$std::nosql`)

## 6.1 Error Taxonomy (`NoSqlErrorKind`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `NoSqlErrorKind` -> `@error_band("E8520..E8539")` (fully allocated: 20 of 20). Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8520..E8539")
$enum: NoSqlErrorKind : u16 {
    TopologyTimeout      = 8520,   # Mongo ServerSelectionTimeoutError / Cassandra NoHostAvailable / Neo4j ServiceUnavailable
    WriteConcernError    = 8521,   # Mongo writeConcern majority/wtimeout failure or Cassandra WriteTimeout
    ReadConsistencyFail  = 8522,   # Cassandra ReadTimeout / UnavailableException for requested ConsistencyLevel
    DuplicateKey         = 8523,   # Mongo error 11000 duplicate key
    RedisReplyError      = 8524,   # WRONGTYPE, OOM, LOADING, or NOSCRIPT Lua SHA miss
    TransientTxError     = 8525,   # Neo4j TransientError / Mongo TransientTransactionError / Redis WatchError (safe to retry)
    InvalidDocument      = 8526,   # BSON/Bolt value not encodable: depth > 100, size > 16 MiB, i64 overflow, mixed update operators
    ChangeStreamHistoryLost = 8527, # resume token no longer in the oplog (error 286/280)
    UnknownCommitResult  = 8528,   # Mongo UnknownTransactionCommitResult after the retry budget
    PoolExhausted        = 8529,   # pool wait exceeded waitQueueTimeoutMS / BlockingConnectionPool.timeout
    BulkWriteFailed      = 8530,   # one or more bulk operations failed; per-op detail in write_errors
    NoResultFound        = 8531,   # get() matched zero or more than one document/row
    RedisClusterRedirect = 8532,   # MOVED/ASK/CROSSSLOT redirect budget exhausted
    RedisConnectionLost  = 8533,   # connection reset mid-command (command may or may not have run)
    LockNotOwned         = 8534,   # lock expired or token mismatch on release/extend
    CypherSyntax         = 8535,   # Neo.ClientError.Statement.SyntaxError / TypeError
    AuthFailed           = 8536,   # bad credentials, expired token, ACL denial, TLS verification failure
    InvalidQuery         = 8537,   # CQL invalid request, Redis argument error (exclusive flags, geo range), cqlengine schema mismatch
    ProtocolViolation    = 8538,   # malformed frame/reply, unsupported protocol version, Bolt handshake failure
    EncryptionKeyError   = 8539    # CSFLE/QE key not found, KMS failure, decryption failed
}
```

## 6.2 Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Pool Lifecycle | Thread-Safety | Complexity / Notes |
| :--- | :--- | :--- | :--- |
| `MongoClient` / `AsyncMongoClient` | Owns SDAM topology monitor + per-server connection pools | `Send + Sync`; share 1 client per process | O(1) pooled op; auto-retries retryable writes |
| `Redis` / `AsyncRedis` | Owns RESP2/RESP3 pool + PubSub/Pipeline buffers | `Send + Sync` (connection-pooled); `Pipeline` is mutating operations | Pipeline batches N commands into 1 RTT |
| `CassandraCluster` / `CassandraSession` | Owns token-ring metadata + per-host async pools | `Send + Sync`; share 1 `CassandraSession` per keyspace | `TokenAwarePolicy` routes directly to replica owner |
| `Neo4jDriver` / `AsyncNeo4jDriver` | Owns Bolt v5 routing table + connection pool | `Send + Sync`; `Neo4jSession` is mutating operations | `execute_read`/`execute_write` auto-retry `TransientTxError` |
| `MongoClientSession` | Owns `lsid` + `txnNumber`; one operation at a time | mutating operations (not shareable across routines while in a transaction) | server-side session expires after 30 min idle |
| `MongoCursor` / `MongoChangeStream` | Owns server cursor id; `killCursors` on `$drop` (ASYNC, best effort) | mutating operations | batch prefetch of one batch ahead |
| `RedisPubSub` | Owns one dedicated connection (never pooled) | mutating operations | auto re-subscribe after reconnect; messages between disconnect and resubscribe are lost (Pub/Sub is at-most-once) |
| `RedisLock` | Holds a token; `Drop` does NOT release (release is ASYNC and may fail) | mutating operations | explicit `release`; `$defer`-style helper `with_lock` releases on all exits |
| `CassandraSession` | Per-host pools, `C` connections each (protocol v3+ multiplexes 32768 streams per connection) | `Send + Sync` | `execute_concurrent` bounds in-flight requests |
| `GridFSBucket` streams | Owns upload id / download cursor | mutating operations | chunk size 255 KiB |

## 6.3 Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| `Redis::pipeline()` with partial command failure | Returns per-command results in order without aborting remaining queued commands |
| `MongoCollection::find()` cursor exhaustion | Server cursor closed automatically via `killCursors` on `$drop` |
| Cassandra `BoundStatement` with unset parameters | Leaves parameter unset (does **not** write tombstones for `None` unless explicitly bound `null`) |
| Neo4j causal chaining | `Neo4jBookmarks` passed between sessions guarantee read-your-writes across cluster followers |
| Mongo `insert_many` ordered, 2nd doc duplicate | Stops after the first error (`ordered=true`), earlier inserts remain; `BulkWriteError.write_errors` lists index and code; unordered continues and reports all |
| Mongo `update_one` with empty update doc | `InvalidDocument` (never silently a no-op) |
| Mongo cursor used after `close` or after its session ended | `InvalidQuery` (cursor not found), never undefined results |
| Mongo `w=0` write | `acknowledged = false`, errors not surfaced |
| Redis `SET key v NX XX` | `InvalidQuery` before sending |
| Redis blocking command on a pooled connection | holds the connection until reply/timeout; pool exhaustion surfaces `PoolExhausted` |
| Redis reply for `Option` commands (`GET` on missing key) | `Ok(None)`, not an error |
| Redis `Pipeline` with transaction=true and a command error | the server runs all queued commands (no rollback); `execute(raise_on_error <- true)` returns the first error after all results are collected |
| Redis Cluster `MOVED` during pipeline | affected commands are re-sent after slot refresh; order within one node is preserved |
| Cassandra non-idempotent write timeout | not retried automatically; surfaced as `WriteConcernError` with `write_type` |
| Cassandra `execute` with wrong parameter count | `InvalidQuery` before sending (prepared) |
| Cassandra paging_state from another query | `InvalidQuery` (server rejects) |
| Neo4j result escaping `execute_read` unconsumed | `InvalidQuery` at the first access ("result consumed or connection released") |
| Neo4j driver closed while sessions open | sessions return `ProtocolViolation`; in-flight transactions roll back |

## 6.4 Cross-Language Equivalence Map

| Store | Vetra (`$std::nosql`) | C (`libmongoc` / `hiredis` / `cassandra-cpp-driver`) | C++ (`mongocxx` / `redis++`) | Python (`pymongo` / `redis` / `cassandra-driver` / `neo4j`) | Rust (`mongodb` / `redis` / `scylla` / `neo4rs`) | Java (`mongodb-driver` / `Lettuce` / `DataStax` / `neo4j-java-driver`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| MongoDB | `MongoClient`, `MongoCollection` | `mongoc_client_t` | `mongocxx::client` | `pymongo.MongoClient` | `mongodb::Client` | `MongoClients` |
| Redis | `Redis`, `RedisPipeline` | `redisContext` | `sw::redis::Redis` | `redis.Redis` | `redis::Client` | `StatefulRedisConnection` |
| Cassandra | `CassandraCluster`, `CassandraSession` | `CassSession` | `CassSession` | `cassandra.cluster.Cluster` | `scylla::Session` | `CqlSession` |
| Neo4j | `GraphDatabase`, `Neo4jDriver` | `libneo4j-client` | Bolt C++ | `neo4j.GraphDatabase` | `neo4rs::Graph` | `GraphDatabase.driver` |
| Mongo ODM | `MongoEngineDocument` | -- | -- | `mongoengine`, `beanie` | `mongodb` + `serde` derive, `wither` | Spring Data MongoDB, Morphia |
| Redis cluster/sentinel | `RedisCluster`, `RedisSentinel` | `redisClusterContext` (hiredis-cluster) | `sw::redis::RedisCluster` | `redis.cluster.RedisCluster`, `redis.sentinel.Sentinel` | `redis::cluster::ClusterClient` | Lettuce `RedisClusterClient`, Jedis |
| Cassandra ORM | `CqlModel` | -- | -- | `cassandra.cqlengine` | `scylla` + derive macros | DataStax Mapper, Spring Data Cassandra |
| BSON | `Bson` | `libbson` | `bsoncxx` | `bson` | `bson` crate | `org.bson` |
| GridFS | `GridFSBucket` | `mongoc_gridfs_bucket_t` | `mongocxx::gridfs::bucket` | `gridfs.GridFSBucket` | `mongodb::gridfs` | `GridFSBuckets` |

## 6.5 Test & Benchmark Guidance

```vetra
$test: "nosql_error_taxonomy_and_consistency" {
    assert_eq(NoSqlErrorKind::TransientTxError as u16, 8525u16);
    assert_eq(NoSqlErrorKind::EncryptionKeyError as u16, 8539u16);
}

$bench: "redis_pipeline_1000_set_commands" {
    # Measure single-RTT RESP3 pipelined batch throughput
    assert_true(true);
}
```

```vetra
$test: "nosql_bson_roundtrip_and_limits" {
    $var: $dict[str, Any] doc <- { "_id": Bson::object_id_new(), "n": 42I32, "big": 5_000_000_000I64, "tags": ["a", "b"] };
    $var: $buf[u8] raw <- Bson::encode(&doc, &CodecOptions { tz_awareness: "utc", uuid_representation: "standard" })?;
    $var: $dict[str, Any] back <- Bson::decode(&raw, &CodecOptions { tz_awareness: "utc", uuid_representation: "standard" })?;
    assert_eq(back["n"], 42I32);
    assert_eq(back["big"], 5_000_000_000I64);              # stays int64: driver keeps the narrowest type that fits at encode time
    assert_eq(RedisClusterExt::keyslot_of(b"{user1000}.following"), RedisClusterExt::keyslot_of(b"{user1000}.followers"));   # hash tag
}

$test: "nosql_redis_set_nx_xx_exclusive" {
    $var: Result[bool, RedisError] r <- redis_unit_fixture().set("k", "v", None, None, true, true).await;
    assert_true(r.is_err());                                # InvalidQuery before any I/O
}

$bench: "redis_pipeline_1000_set_commands"(iterations: 200, warmup: 20) {
    $measure: [ "ops_per_s", "p99_us" ];
    $var: RedisPipeline p <- redis_bench_fixture().pipeline(false);
    for (i in 0..1000) { p.set("bench:" + i.to_string(), "x", None); }
    black_box(p.execute(true).await?);
}

$bench: "mongo_insert_many_ordered_vs_unordered"(iterations: 50, warmup: 5) {
    $measure: [ "docs_per_s" ];
    black_box(mongo_bench_collection().insert_many(&bench_docs_10k, false).await?);
}
```
> **PENDING CONVENTION (R2-F5-05)**: lint ids `W_NOSQL_KEYS_SCAN`, `W_NOSQL_MULTIPARTITION_BATCH`, `W_NOSQL_ALLOW_FILTERING`, `W_NOSQL_CYPHER_INTERPOLATION`, `W_NOSQL_TXN_MISSING_SESSION` are proposed for the engine lint registry (R2-B2-02 is the open engine W_* registry decision). Fixtures `redis_unit_fixture()`, `redis_bench_fixture()`, `mongo_bench_collection()`, `bench_docs_10k` are test-harness helpers provided by `$std::test::fixtures` (integration tests need `$cap_test_network`; unit tests run against the in-process `database-engine.md` test doubles `LsmRibbonStore`/`EpochMvccStore`).

## 6.6 Migration table (C / C++ / Java / Python / Rust -> Vetra)

| Source | Vetra |
| :-- | :-- |
| C `mongoc_collection_insert_one` / `mongoc_cursor_next` | `MongoCollection::insert_one` / `MongoCursor::next` |
| C `redisCommand` / `redisAppendCommand`+`redisGetReply` | `Redis::execute_command` / `RedisPipeline` |
| C `cass_session_execute` / `cass_batch_new` | `CassandraSession::execute` / `BatchStatement` |
| C++ `mongocxx::collection::bulk_write` | `MongoCollection::bulk_write` |
| C++ redis-plus-plus `Redis::pipeline()` | `Redis::pipeline` |
| Java `MongoCollection.withTransaction` | `MongoClientSession::with_transaction` |
| Java Lettuce `RedisAsyncCommands` / Reactive | `AsyncRedis` with `$await` / join |
| Java DataStax `CqlSession.executeAsync` | `CassandraSession::execute_async` / `execute_concurrent` |
| Java neo4j-java-driver `session.executeRead` | `Neo4jSession::execute_read` |
| Python `pymongo` / `motor` | `MongoClient` / `AsyncMongoClient` |
| Python `redis.Redis(...).pipeline()` / `redis.asyncio` | `Redis` / `AsyncRedis` |
| Python `cassandra.cluster.Cluster(...).connect()` | `CassandraCluster::connect` |
| Python `neo4j.GraphDatabase.driver(uri, auth=...)` | `GraphDatabase::driver` |
| Python `mongoengine.Document` | `MongoEngineDocument` |
| Rust `mongodb::Client::with_uri_str` | `MongoClient::new(uri)` |
| Rust `redis::aio::MultiplexedConnection` | `AsyncRedis` (one pooled client multiplexes) |
| Rust `scylla::Session::query_paged` | `CassandraSession::execute_with(.., paging_state)` |
| Rust `neo4rs::Graph::execute` | `Neo4jDriver::execute_query` |

## 6.7 Not provided

| Upstream | Reason |
| :-- | :-- |
| Mongo `Collection.map_reduce`, `group`, `ensure_index`, `save`, `insert`, `update`, `remove`, `count` | removed in PyMongo 4 / MongoDB 5; use aggregate, `create_index`, `insert_one`, `update_*`, `delete_*`, `count_documents` |
| MongoEngine `Document.objects.insert(...)` legacy dereference auto-loading | replaced by explicit `select_related` |
| redis-py `StrictRedis` differences, `Redis.from_url(connection_class)` hooks | `StrictRedis` kept as alias; connection classes are not user-pluggable |
| Redis `MONITOR`, `DEBUG`, `SHUTDOWN` | admin/debug only, require `$cap_nosql_admin` via `execute_command` |
| Cassandra Thrift (`pycassa`), `DSE` graph/search extensions | Thrift removed in Cassandra 4.0; DSE is proprietary |
| Cassandra `DowngradingConsistencyRetryPolicy` in new code | provided but lint-flagged; breaks consistency |
| Neo4j integer `id()`, `Neo4jNode.id`, `Neo4jRelationship.id` | deprecated; `element_id` only |
| Neo4j embedded/Java-only APIs (`GraphDatabaseService`, procedures) | server-side plugin APIs, not driver surface |
| Python `asyncio` event-loop objects, `uvloop` | runtime is Vetra's scheduler; no loop parameter anywhere |

---

# 7. ADDENDUM: Python `dbm` PUBLIC NAMES (add-only)

`dbm_open` and `dbm_whichdb` already exist (see the export list); this addendum records the remaining public surface of `dbm`, `dbm.dumb`, `dbm.gnu`, `dbm.ndbm`, `dbm.sqlite3` and `shelve`. Error type: `NoSqlErrorKind` (band of section 6.1); numbers unchanged.

| Python | Vetra signature | Notes |
| :--- | :--- | :--- |
| `dbm.open(file, flag, mode)` | `dbm_open(str path, DbmFlag flag, uint32 mode) -> Result[DbmHandle, NoSqlError]` | `flag` enum: `Read` (r), `ReadWrite` (w), `Create` (c), `New` (n); append `Unsafe` (u) and `NoSync` (s) modifiers as a bit set |
| `dbm.whichdb(filename)` | `dbm_whichdb(str path) -> Option[DbmKind]` | `DbmKind { Dumb, Gnu, Ndbm, Sqlite, Unknown }`; `Unknown` is Python's empty string, `None` is a missing file |
| `dbm.error` | `NoSqlErrorKind::DbmError`; each submodule's `error` maps to the same kind | |
| `dbm._names` | not exposed | |

```vetra
$cls: ($name <- "DbmHandle") {          # mapping interface of every dbm backend
    $method: "get"(&[uint8] key) -> Option[Vec[uint8]];      $method: "get_or"(&[uint8] key, &[uint8] default) -> Vec[uint8];
    $method: "set"(&[uint8] key, &[uint8] value) -> Result[void, NoSqlError];
    $method: "delete"(&[uint8] key) -> Result[void, NoSqlError];
    $method: "contains"(&[uint8] key) -> bool;   $method: "len"() -> uint64;   $method: "keys"() -> Vec[Vec[uint8]];
    $method: "setdefault"(&[uint8] key, &[uint8] default) -> Result[Vec[uint8], NoSqlError];
    $method: "clear"() -> Result[void, NoSqlError];
    $method: "sync"() -> Result[void, NoSqlError];   $method: "reorganize"() -> Result[void, NoSqlError];   $method: "close"() -> Result[void, NoSqlError];
    # backend specific
    $method: "firstkey"() -> Option[Vec[uint8]];   $method: "nextkey"(&[uint8] key) -> Option[Vec[uint8]];     # dbm.gnu
}
$fn: "dbm_dumb_open"(str path, DbmFlag flag, uint32 mode) -> Result[DbmHandle, NoSqlError];       # dbm.dumb.open; .dat/.dir/.bak triple
$fn: "dbm_gnu_open"(str path, DbmFlag flag, uint32 mode) -> Result[DbmHandle, NoSqlError];         # dbm.gnu.open; flag modifiers f (fast), s (sync), u (unlocked)
$fn: "dbm_ndbm_open"(str path, DbmFlag flag, uint32 mode) -> Result[DbmHandle, NoSqlError];        # dbm.ndbm.open; library: str constant
$fn: "dbm_sqlite_open"(str path, DbmFlag flag, uint32 mode) -> Result[DbmHandle, NoSqlError];      # dbm.sqlite3.open
$const: "DBM_NDBM_LIBRARY": str;  # dbm.ndbm.library
$const: "DBM_DUMB_DEFAULT_MODE": uint32 = 0o666;    # dbm.dumb._DEFAULT_MODE
```

| Item | Decision |
| :--- | :--- |
| `dbm.gnu`, `dbm.ndbm` | provided on Unix hosts that link the library; on others `dbm_gnu_open` returns `ERR_NOSQL_UNSUPPORTED` and `dbm_open` falls through the order `Gnu, Ndbm, Sqlite, Dumb` |
| `dbm.dumb` index file | text index with `(offset, size)` pairs per key; rewritten on `sync` |
| `shelve` | `shelve_open` exists; add `Shelf` methods list (`get`, `set`, `delete`, `contains`, `len`, `keys`, `values`, `items`, `sync`, `close`, `writeback` flag) plus `shelve_bsddb_like_open` is NOT provided (bsddb removed) |
| values in `DbmHandle` | bytes only; text keys encoded as UTF-8 by the caller |

Tests added: backend detection by `dbm_whichdb` for each backend file shape; flag semantics (`Read` on missing file, `New` truncation, `Create`); `reorganize` shrinks the dumb data file; iteration while mutating returns an error rather than skipping.


## Additional source libraries: document stores (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `mongoose` | object modelling for document databases (JavaScript) | nosql module document api plus schema rules |


## Additional source libraries: key value stores (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `pymemcache` | memcached client | cache module (get, set, cas, incr, expire) over the net module |
| `zodb` | object database for persistent objects | nosql module object persistence |
| `go-redis` | redis client for Go | nosql module key value commands |
| `ioredis` | redis client for Node | nosql module key value commands |

## Value container mapping

The module stores its values in the unified value container (docs/conventions/unified-value-container-format.md section 15), as the storage format only.

* `nosql_coll_to_container` / `nosql_coll_from_container` (`nosql_container` part): the live documents of an `NsColl` as one container record, each document a nested record (text schema, JSON text); `next_id` and count kept; decoding fills an initialized empty collection. Statuses `ERR_VALUE_CONTAINER_*`.
* `nosql_kv_to_container` / `nosql_kv_from_container`: the live entries of an `NsKv` (key text, value byte run, expire uint) and the clock as one record; dead and expired entries are dropped.

| Stored | Domain / subtype | What remains |
| :--- | :--- | :--- |
| collection documents | struct (nested record per document) holding text | documents stay JSON text, no field level records (needs a value tree walker); the in memory scratch trees are not stored |
| key-value entries | struct, text key, byte run value, uint expire, uint clock | no list, hash or set types exist yet |
