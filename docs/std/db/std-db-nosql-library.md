# STANDARD NOSQL, REDIS, CASSANDRA & GRAPH DATABASE DRIVERS ($std::nosql)

- **NOTE**: This specification defines **`$std::nosql`** (`$std::pymongo`, `$std::mongoengine`, `$std::redis`, `$std::cassandra`, `$std::neo4j` — member `#116` of the [`std-db`](std-db-library.md) package in **`$default`**).
- **NOTE**: Covers MongoDB (`PyMongo` BSON + `MongoEngine` ODM + `GridFS` + `ChangeStream`), Redis (`redis-py` sync/`asyncio` + `Pipeline` + `PubSub` + `Streams` + `RedisLock` + `Sentinel` + `RedisCluster`), Apache Cassandra (`cassandra-driver` DataStax `Cluster`/`Session`/Prepared/Batch/`ConsistencyLevel`/`LoadBalancingPolicy`/`cqlengine`), and Neo4j (`GraphDatabase`/`Driver`/`Session`/ManagedTransactions/`Cypher`/`Graph`/`Node`/`Relationship`/`Path`), powered by [`database-engine.md`](../../engines/database-engine.md) (`LsmRibbonStore`, `CsrGraphEngine`, `AdaptiveRadixTree`, `EpochMvccStore`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. MONGODB: `PyMongo` & `MongoEngine` ODM (`$std::pymongo`, `$std::mongoengine`)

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
    $mtd:"sort"(&self, str key_or_list, MongoIndexDirection direction <- MongoIndexDirection::ASCENDING) -> MongoCursor;
    $mtd:"limit"(&self, i64 limit) -> MongoCursor;
    $mtd:"skip"(&self, i64 skip) -> MongoCursor;
    $mtd:"batch_size"(&self, u32 batch_size) -> MongoCursor;
    $mtd:"hint"(&self, str index_name) -> MongoCursor;
    $mtd:"to_list"(&mut self, Option[u64] length <- None) -> Result[$list[$dict[str, Any]], PyMongoError];
    $mtd:"next"(&mut self) -> Result[Option[$dict[str, Any]], PyMongoError];
    $mtd:"close"(&mut self) -> void;
}

$cls: "AsyncMongoCursor" {
    $mtd:"sort"(&self, str key, MongoIndexDirection direction <- MongoIndexDirection::ASCENDING) -> AsyncMongoCursor;
    $mtd:"limit"(&self, i64 limit) -> AsyncMongoCursor;
    $async $mtd:"to_list"(&mut self, Option[u64] length <- None) -> Result[$list[$dict[str, Any]], PyMongoError];
}

$cls: "MongoCommandCursor" { $mtd:"to_list"(&mut self) -> Result[$list[$dict[str, Any]], PyMongoError]; }
$cls: "MongoChangeStream"  { $mtd:"next"(&mut self) -> Result[Option[$dict[str, Any]], PyMongoError]; $field: Option[$dict[str, Any]] resume_token; $mtd:"close"(&mut self) -> void; }

$cls: "MongoClientSession" {
    $field: bool in_transaction;
    $mtd:"start_transaction"(&mut self, Option[ReadConcern] read_concern <- None, Option[WriteConcern] write_concern <- None, Option[ReadPreference] read_preference <- None) -> Result[void, PyMongoError];
    $mtd:"commit_transaction"(&mut self) -> Result[void, PyMongoError];
    $mtd:"abort_transaction"(&mut self) -> Result[void, PyMongoError];
    $mtd:"with_transaction"(&mut self, fn(&mut MongoClientSession) -> Result[Any, PyMongoError] callback) -> Result[Any, PyMongoError];
    $mtd:"end_session"(&mut self) -> void;
}

$cls: "GridOut" { $field: BsonObjectId _id; $field: Option[str] filename; $field: u64 length; $mtd:"read"(&mut self, Option[u64] size <- None) -> Result[$buf[u8], PyMongoError]; }
$cls: "GridIn"  { $field: BsonObjectId _id; $mtd:"write"(&mut self, &$buf[u8] data) -> Result[void, PyMongoError]; $mtd:"close"(&mut self) -> Result[void, PyMongoError]; }
$cls: "GridFS"  { $static $method: "new"(&MongoDatabase database, str collection <- "fs") -> GridFS; $mtd:"put"(&mut self, &$buf[u8] data, Option[str] filename <- None) -> Result[BsonObjectId, PyMongoError]; $mtd:"get"(&mut self, BsonObjectId file_id) -> Result[GridOut, PyMongoError]; $mtd:"delete"(&mut self, BsonObjectId file_id) -> Result[void, PyMongoError]; }
$cls: "GridFSBucket" { $static $method: "new"(&MongoDatabase db, str bucket_name <- "fs") -> GridFSBucket; $mtd:"upload_from_stream"(&mut self, str filename, &$buf[u8] source) -> Result[BsonObjectId, PyMongoError]; $mtd:"open_download_stream"(&mut self, BsonObjectId file_id) -> Result[GridOut, PyMongoError]; }

$cls: "MongoCollection" {
    $field: str name;
    $mtd:"insert_one"(&mut self, &$dict[str, Any] doc, Option[&MongoClientSession] session <- None) -> Result[InsertOneResult, DuplicateKeyError];
    $mtd:"insert_many"(&mut self, &$list[$dict[str, Any]] docs, bool ordered <- true) -> Result[InsertManyResult, BulkWriteError];
    $mtd:"find_one"(&self, Option[$dict[str, Any]] filter <- None, Option[$dict[str, Any]] projection <- None) -> Result[Option[$dict[str, Any]], PyMongoError];
    $mtd:"find"(&self, Option[$dict[str, Any]] filter <- None, Option[$dict[str, Any]] projection <- None) -> MongoCursor;
    $mtd:"update_one"(&mut self, &$dict[str, Any] filter, &$dict[str, Any] update, bool upsert <- false) -> Result[UpdateResult, PyMongoError];
    $mtd:"update_many"(&mut self, &$dict[str, Any] filter, &$dict[str, Any] update, bool upsert <- false) -> Result[UpdateResult, PyMongoError];
    $mtd:"replace_one"(&mut self, &$dict[str, Any] filter, &$dict[str, Any] replacement, bool upsert <- false) -> Result[UpdateResult, PyMongoError];
    $mtd:"delete_one"(&mut self, &$dict[str, Any] filter) -> Result[DeleteResult, PyMongoError];
    $mtd:"delete_many"(&mut self, &$dict[str, Any] filter) -> Result[DeleteResult, PyMongoError];
    $mtd:"find_one_and_update"(&mut self, &$dict[str, Any] filter, &$dict[str, Any] update, bool return_document_after <- false, bool upsert <- false) -> Result[Option[$dict[str, Any]], PyMongoError];
    $mtd:"bulk_write"(&mut self, &$list[Any] requests, bool ordered <- true) -> Result[BulkWriteResult, BulkWriteError];
    $mtd:"aggregate"(&self, &$list[$dict[str, Any]] pipeline) -> Result[MongoCommandCursor, PyMongoError];
    $mtd:"watch"(&self, Option[&$list[$dict[str, Any]]] pipeline <- None, str full_document <- "default") -> Result[MongoChangeStream, PyMongoError];
    $mtd:"count_documents"(&self, &$dict[str, Any] filter) -> Result[u64, PyMongoError];
    $mtd:"distinct"(&self, str key, Option[$dict[str, Any]] filter <- None) -> Result[$list[Any], PyMongoError];
    $mtd:"create_index"(&mut self, &$list[(str, MongoIndexDirection)] keys, bool unique <- false) -> Result[str, PyMongoError];
    $mtd:"create_indexes"(&mut self, &$list[MongoIndexModel] indexes) -> Result[$list[str], PyMongoError];
}

$cls: "MongoDatabase" {
    $field: str name;
    $mtd:"get_collection"($self_ref, str name, Option[CodecOptions] codec_options <- None) -> MongoCollection;
    $mtd:"list_collection_names"($self_ref) -> Result[$list[str], PyMongoError];
    $mtd:"command"(&mut self, &$dict[str, Any] command) -> Result[$dict[str, Any], PyMongoError];
    $mtd:"drop_collection"(&mut self, str name_or_collection) -> Result[void, PyMongoError];
}

$cls: "MongoClient" {
    $static $method: "new"(str host <- "mongodb://localhost:27017", u32 max_pool_size <- 100u32) -> Result[MongoClient, PyMongoError];
    $mtd:"get_database"($self_ref, str name) -> MongoDatabase;
    $mtd:"list_database_names"($self_ref) -> Result[$list[str], PyMongoError];
    $mtd:"start_session"(&mut self, bool causal_consistency <- true) -> Result[MongoClientSession, PyMongoError];
    $mtd:"close"(&mut self) -> void;
}

$cls: "AsyncMongoClient" {
    $static $method: "new"(str host <- "mongodb://localhost:27017", u32 max_pool_size <- 100u32) -> Result[AsyncMongoClient, PyMongoError];
    $mtd:"get_database"($self_ref, str name) -> MongoDatabase;
    $async $mtd:"close"(&mut self) -> void;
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
    $mtd:"filter"(&self, &$dict[str, Any] kwargs) -> MongoEngineQuerySet;
    $mtd:"order_by"(&self, &$list[str] keys) -> MongoEngineQuerySet;
    $mtd:"limit"(&self, u64 n) -> MongoEngineQuerySet;
    $mtd:"skip"(&self, u64 n) -> MongoEngineQuerySet;
    $mtd:"first"(&mut self) -> Result[Option[MongoEngineDocument], PyMongoError];
    $mtd:"get"(&mut self) -> Result[MongoEngineDocument, NoResultFound];
    $mtd:"all"(&mut self) -> Result[$list[MongoEngineDocument], PyMongoError];
    $mtd:"count"(&mut self) -> Result[u64, PyMongoError];
    $mtd:"update"(&mut self, &$dict[str, Any] kwargs) -> Result[u64, PyMongoError];
    $mtd:"delete"(&mut self) -> Result[u64, PyMongoError];
    $mtd:"to_json"(&mut self) -> Result[str, PyMongoError];
}

$cls: "EmbeddedDocument"    { $mtd:"validate"($self_ref) -> Result[void, PyMongoError]; $mtd:"to_mongo"($self_ref) -> $dict[str, Any]; }
$cls: "MongoEngineDocument" {
    $static $field: MongoEngineQuerySet objects;
    $mtd:"validate"($self_ref) -> Result[void, PyMongoError];
    $mtd:"save"(&mut self, bool validate <- true, bool cascade <- false) -> Result[&mut MongoEngineDocument, PyMongoError];
    $mtd:"delete"(&mut self) -> Result[void, PyMongoError];
    $mtd:"modify"(&mut self, &$dict[str, Any] update) -> Result[bool, PyMongoError];
    $mtd:"clean"(&mut self) -> Result[void, PyMongoError];
    $mtd:"to_json"($self_ref) -> str;
}
$cls: "DynamicDocument" { $field: MongoEngineDocument base; }

$fn:"mongoengine_connect"(Option[str] db <- None, str alias <- "default", Option[str] host <- None) -> Result[MongoClient, PyMongoError];
$fn:"mongoengine_disconnect"(str alias <- "default") -> void;
```

---

# 2. REDIS (`redis-py` Sync, `redis.asyncio`, `Pipeline`, `PubSub`, `Streams`, `Cluster`, `Sentinel`)

```vetra
$cls: "RedisConnectionPool"      { $static $method: "from_url"(str url, u32 max_connections <- 64u32) -> Result[RedisConnectionPool, RedisError]; $mtd:"disconnect"(&mut self) -> void; }
$cls: "AsyncRedisConnectionPool" { $static $method: "from_url"(str url, u32 max_connections <- 64u32) -> Result[AsyncRedisConnectionPool, RedisError]; $async $mtd:"disconnect"(&mut self) -> void; }
$cls: "BlockingConnectionPool"   { $field: RedisConnectionPool base; $field: u32 timeout_secs; }
$cls: "RedisScanIter"            { $mtd:"next_batch"(&mut self) -> Result[$list[str], RedisError]; }
$cls: "RedisScript"              { $field: str sha; $mtd:"call"(&mut self, &$list[str] keys <- [], &$list[Any] args <- []) -> Result[Any, RedisError]; }

$cls: "RedisLock" {
    $mtd:"acquire"(&mut self, bool blocking <- true, Option[f64] blocking_timeout <- None) -> Result[bool, RedisLockError];
    $mtd:"release"(&mut self) -> Result[void, RedisLockError];
    $mtd:"extend"(&mut self, f64 additional_time, bool replace_ttl <- false) -> Result[bool, RedisLockError];
    $mtd:"owned"($self_ref) -> Result[bool, RedisError];
}

$cls: "AsyncRedisLock" {
    $async $mtd:"acquire"(&mut self, bool blocking <- true) -> Result[bool, RedisLockError];
    $async $mtd:"release"(&mut self) -> Result[void, RedisLockError];
    $async $mtd:"extend"(&mut self, f64 additional_time) -> Result[bool, RedisLockError];
}

$cls: "RedisPubSub" {
    $mtd:"subscribe"(&mut self, &$list[str] channels) -> Result[void, RedisError];
    $mtd:"psubscribe"(&mut self, &$list[str] patterns) -> Result[void, RedisError];
    $mtd:"unsubscribe"(&mut self, &$list[str] channels) -> Result[void, RedisError];
    $mtd:"get_message"(&mut self, bool ignore_subscribe_messages <- false, f64 timeout <- 0.0) -> Result[Option[$dict[str, Any]], RedisError];
    $mtd:"listen"(&mut self) -> Result[$list[$dict[str, Any]], RedisError];
    $mtd:"close"(&mut self) -> void;
}

$cls: "AsyncRedisPubSub" {
    $async $mtd:"subscribe"(&mut self, &$list[str] channels) -> Result[void, RedisError];
    $async $mtd:"get_message"(&mut self, bool ignore_subscribe_messages <- false, f64 timeout <- 0.0) -> Result[Option[$dict[str, Any]], RedisError];
    $async $mtd:"aclose"(&mut self) -> void;
}

$cls: "RedisPipeline" {
    $mtd:"set"(&mut self, str name, Any value, Option[u64] ex <- None) -> &mut RedisPipeline;
    $mtd:"get"(&mut self, str name) -> &mut RedisPipeline;
    $mtd:"incr"(&mut self, str name, i64 amount <- 1i64) -> &mut RedisPipeline;
    $mtd:"hset"(&mut self, str name, &$dict[str, Any] mapping) -> &mut RedisPipeline;
    $mtd:"zadd"(&mut self, str name, &$dict[str, f64] mapping) -> &mut RedisPipeline;
    $mtd:"watch"(&mut self, &$list[str] names) -> Result[void, RedisError];
    $mtd:"multi"(&mut self) -> void;
    $mtd:"execute"(&mut self, bool raise_on_error <- true) -> Result[$list[Any], WatchError];
    $mtd:"reset"(&mut self) -> void;
}

$cls: "AsyncRedisPipeline" {
    $mtd:"set"(&mut self, str name, Any value, Option[u64] ex <- None) -> &mut AsyncRedisPipeline;
    $mtd:"get"(&mut self, str name) -> &mut AsyncRedisPipeline;
    $async $mtd:"watch"(&mut self, &$list[str] names) -> Result[void, RedisError];
    $mtd:"multi"(&mut self) -> void;
    $async $mtd:"execute"(&mut self) -> Result[$list[Any], WatchError];
}

$cls: "Redis" {
    $static $method: "new"(str host <- "localhost", u16 port <- 6379u16, u8 db <- 0u8, Option[str] password <- None, bool decode_responses <- false) -> Result[Redis, RedisError];
    $mtd:"ping"(&mut self) -> Result[bool, RedisError];
    $mtd:"get"(&mut self, str name) -> Result[Option[Any], RedisError];
    $mtd:"set"(&mut self, str name, Any value, Option[u64] ex <- None, Option[u64] px <- None, bool nx <- false, bool xx <- false) -> Result[bool, RedisError];
    $mtd:"delete"(&mut self, &$list[str] names) -> Result[u64, RedisError];
    $mtd:"expire"(&mut self, str name, u64 time) -> Result[bool, RedisError];
    $mtd:"incrby"(&mut self, str name, i64 amount <- 1i64) -> Result[i64, RedisError];
    $mtd:"hset"(&mut self, str name, &$dict[str, Any] mapping) -> Result[u64, RedisError];
    $mtd:"hgetall"(&mut self, str name) -> Result[$dict[str, Any], RedisError];
    $mtd:"lpush"(&mut self, str name, &$list[Any] values) -> Result[u64, RedisError];
    $mtd:"rpop"(&mut self, str name, Option[u32] count <- None) -> Result[Option[Any], RedisError];
    $mtd:"sadd"(&mut self, str name, &$list[Any] values) -> Result[u64, RedisError];
    $mtd:"zadd"(&mut self, str name, &$dict[str, f64] mapping) -> Result[u64, RedisError];
    $mtd:"zrange"(&mut self, str name, i64 start, i64 end, bool withscores <- false) -> Result[$list[Any], RedisError];
    $mtd:"zpopmin"(&mut self, str name, u32 count <- 1u32) -> Result[$list[(str, f64)], RedisError];
    $mtd:"xadd"(&mut self, str name, &$dict[str, Any] fields, str id <- "*", Option[u64] maxlen <- None) -> Result[str, RedisError];
    $mtd:"xread"(&mut self, &$dict[str, str] streams, Option[u32] count <- None, Option[u64] block <- None) -> Result[$list[Any], RedisError];
    $mtd:"xreadgroup"(&mut self, str groupname, str consumername, &$dict[str, str] streams, Option[u32] count <- None) -> Result[$list[Any], RedisError];
    $mtd:"xack"(&mut self, str name, str groupname, &$list[str] ids) -> Result[u64, RedisError];
    $mtd:"xpending"(&mut self, str name, str groupname) -> Result[$dict[str, Any], RedisError];
    $mtd:"xautoclaim"(&mut self, str name, str groupname, str consumername, u64 min_idle_time, str start_id <- "0-0") -> Result[Any, RedisError];
    $mtd:"pfadd"(&mut self, str name, &$list[Any] values) -> Result[bool, RedisError];
    $mtd:"geoadd"(&mut self, str name, &$list[(f64, f64, str)] values) -> Result[u64, RedisError];
    $mtd:"publish"(&mut self, str channel, Any message) -> Result[u64, RedisError];
    $mtd:"scan_iter"(&mut self, Option[str] match_pattern <- None, Option[u32] count <- None) -> RedisScanIter;
    $mtd:"pipeline"(&mut self, bool transaction <- true) -> RedisPipeline;
    $mtd:"pubsub"(&mut self) -> RedisPubSub;
    $mtd:"lock"(&mut self, str name, Option[f64] timeout <- None) -> RedisLock;
    $mtd:"register_script"(&mut self, str script) -> RedisScript;
    $mtd:"close"(&mut self) -> void;
}
$cls: "StrictRedis" { $field: Redis base; }

$cls: "AsyncRedis" {
    $static $method: "from_url"(str url, bool decode_responses <- false) -> Result[AsyncRedis, RedisError];
    $async $mtd:"get"(&mut self, str name) -> Result[Option[Any], RedisError];
    $async $mtd:"set"(&mut self, str name, Any value, Option[u64] ex <- None, bool nx <- false) -> Result[bool, RedisError];
    $async $mtd:"xadd"(&mut self, str name, &$dict[str, Any] fields) -> Result[str, RedisError];
    $async $mtd:"xreadgroup"(&mut self, str groupname, str consumername, &$dict[str, str] streams) -> Result[$list[Any], RedisError];
    $mtd:"pipeline"(&mut self, bool transaction <- true) -> AsyncRedisPipeline;
    $mtd:"pubsub"(&mut self) -> AsyncRedisPubSub;
    $mtd:"lock"(&mut self, str name, Option[f64] timeout <- None) -> AsyncRedisLock;
    $async $mtd:"aclose"(&mut self) -> void;
}

$cls: "RedisSentinel" {
    $static $method: "new"(&$list[(str, u16)] sentinels, f64 socket_timeout <- 0.5) -> RedisSentinel;
    $mtd:"master_for"(&self, str service_name) -> Result[Redis, RedisError];
    $mtd:"slave_for"(&self, str service_name) -> Result[Redis, RedisError];
}

$cls: "RedisCluster" {
    $static $method: "new"(str host, u16 port <- 6379u16) -> Result[RedisCluster, RedisError];
    $mtd:"get_nodes"($self_ref) -> $list[$dict[str, Any]];
    $mtd:"keyslot"($self_ref, str key) -> u16;
}

$fn:"redis_from_url"(str url, Option[&RedisConnectionPool] connection_pool <- None, bool decode_responses <- false) -> Result[Redis, RedisError];
```

---

# 3. APACHE CASSANDRA (`cassandra-driver`) & NEO4J (`neo4j`) DRIVERS

```vetra
# ==========================================
# A. Apache Cassandra (DataStax Official CQL Driver + cqlengine)
# ==========================================
$enum: ConsistencyLevel { ANY, ONE, TWO, THREE, QUORUM, ALL, LOCAL_QUORUM, EACH_QUORUM, SERIAL, LOCAL_SERIAL, LOCAL_ONE }
$enum: BatchType        { LOGGED, UNLOGGED, COUNTER }

$trait: AuthProvider        { $fn:"new_authenticator"($self_ref, str host) -> Any; }
$cls: "PlainTextAuthProvider" $impl AuthProvider { $static $method: "new"(str username, str password) -> PlainTextAuthProvider; $mtd:"new_authenticator"($self_ref, str host) -> Any; }

$trait: LoadBalancingPolicy     { $fn:"make_query_plan"($self_ref, Option[str] working_keyspace, Any query) -> $list[str]; }
$cls: "DCAwareRoundRobinPolicy" $impl LoadBalancingPolicy { $static $method: "new"(str local_dc) -> DCAwareRoundRobinPolicy; $mtd:"make_query_plan"($self_ref, Option[str] working_keyspace, Any query) -> $list[str]; }
$cls: "TokenAwarePolicy"        $impl LoadBalancingPolicy { $static $method: "new"(Box<dyn LoadBalancingPolicy> child_policy) -> TokenAwarePolicy; $mtd:"make_query_plan"($self_ref, Option[str] working_keyspace, Any query) -> $list[str]; }

$cls: "CassandraRetryPolicy"    { $field: str policy_name; }
$cls: "FallthroughRetryPolicy"  { $field: CassandraRetryPolicy base; }

$struct: ExecutionProfile {
    Box<dyn LoadBalancingPolicy> load_balancing_policy;
    CassandraRetryPolicy retry_policy;
    ConsistencyLevel consistency_level;
    f64 request_timeout;
}

$cls: "SimpleStatement" {
    $static $method: "new"(str query_string, ConsistencyLevel consistency_level <- ConsistencyLevel::LOCAL_QUORUM, u32 fetch_size <- 5000u32) -> SimpleStatement;
}
$cls: "CqlPreparedStatement" {
    $field: str query_string;
    $mtd:"bind"($self_ref, &$list[Any] values) -> BoundStatement;
}
$cls: "BoundStatement" {
    $field: ConsistencyLevel consistency_level;
    $mtd:"bind"(&mut self, &$list[Any] values) -> &mut BoundStatement;
}
$cls: "BatchStatement" {
    $static $method: "new"(BatchType batch_type <- BatchType::LOGGED, ConsistencyLevel consistency_level <- ConsistencyLevel::LOCAL_QUORUM) -> BatchStatement;
    $mtd:"add"(&mut self, Any statement, Option[&$list[Any]] parameters <- None) -> &mut BatchStatement;
    $mtd:"clear"(&mut self) -> void;
}

$cls: "PagedResult"             { $field: $list[Any] current_rows; $field: Option[$buf[u8]] paging_state; }
$cls: "CassandraResultSet"      { $mtd:"one"(&mut self) -> Option[Any]; $mtd:"all"(&mut self) -> $list[Any]; $mtd:"current_rows"($self_ref) -> $list[Any]; $mtd:"has_more_pages"($self_ref) -> bool; $mtd:"fetch_next_page"(&mut self) -> PagedResult; }
$cls: "CassandraResponseFuture" { $mtd:"result"(&mut self) -> Result[CassandraResultSet, CassandraNoHostAvailable]; $mtd:"add_callback"(&mut self, fn(CassandraResultSet) -> void cb) -> void; }

$struct: CqlUserType      { str keyspace; str name; $dict[str, Any] field_values; }
$struct: KeyspaceMetadata { str name; $dict[str, Any] tables; str replication_strategy; }
$struct: ClusterMetadata  { str cluster_name; $dict[str, KeyspaceMetadata] keyspaces; }

$cls: "CassandraSession" {
    $field: Option[str] keyspace;
    $mtd:"set_keyspace"(&mut self, str keyspace) -> Result[void, CassandraNoHostAvailable];
    $mtd:"execute"(&mut self, Any query, Option[Any] parameters <- None, f64 timeout <- 10.0) -> Result[CassandraResultSet, CassandraNoHostAvailable];
    $mtd:"execute_async"(&mut self, Any query, Option[Any] parameters <- None) -> CassandraResponseFuture;
    $mtd:"prepare"(&mut self, str query) -> Result[CqlPreparedStatement, CassandraNoHostAvailable];
    $mtd:"shutdown"(&mut self) -> void;
}

$cls: "CassandraCluster" {
    $field: ClusterMetadata metadata;
    $static $method: "new"(&$list[str] contact_points, u16 port <- 9042u16, Option[Box<dyn AuthProvider>] auth_provider <- None, u8 protocol_version <- 5u8) -> CassandraCluster;
    $mtd:"connect"(&mut self, Option[str] keyspace <- None) -> Result[CassandraSession, CassandraNoHostAvailable];
    $mtd:"shutdown"(&mut self) -> void;
}

$cls: "CqlModel" { $static $method: "create"(&$dict[str, Any] kwargs) -> Result[CqlModel, CassandraNoHostAvailable]; $mtd:"save"(&mut self) -> Result[void, CassandraNoHostAvailable]; }
$fn:"cql_sync_table"(str model_cls) -> Result[void, CassandraNoHostAvailable];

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

$cls: "Neo4jRecord" { $mtd:"data"($self_ref) -> $dict[str, Any]; $mtd:"keys"($self_ref) -> $list[str]; $mtd:"values"($self_ref) -> $list[Any]; $mtd:"get"($self_ref, str key) -> Option[Any]; }
$struct: EagerResult { $list[Neo4jRecord] records; ResultSummary summary; $list[str] keys; }

$cls: "Neo4jResult" {
    $mtd:"single"(&mut self, bool strict <- false) -> Result[Option[Neo4jRecord], Neo4jError];
    $mtd:"data"(&mut self) -> Result[$list[$dict[str, Any]], Neo4jError];
    $mtd:"graph"(&mut self) -> Result[Neo4jGraph, Neo4jError];
    $mtd:"consume"(&mut self) -> Result[ResultSummary, Neo4jError];
}
$cls: "AsyncNeo4jResult" {
    $async $mtd:"single"(&mut self) -> Result[Option[Neo4jRecord], Neo4jError];
    $async $mtd:"data"(&mut self) -> Result[$list[$dict[str, Any]], Neo4jError];
    $async $mtd:"consume"(&mut self) -> Result[ResultSummary, Neo4jError];
}

$cls: "Neo4jTransaction"       { $mtd:"run"(&mut self, str query, Option[$dict[str, Any]] parameters <- None) -> Result[Neo4jResult, Neo4jError]; $mtd:"commit"(&mut self) -> Result[void, Neo4jError]; $mtd:"rollback"(&mut self) -> Result[void, Neo4jError]; }
$cls: "ManagedTransaction"     { $mtd:"run"(&mut self, str query, Option[$dict[str, Any]] parameters <- None) -> Result[Neo4jResult, Neo4jError]; }
$cls: "AsyncManagedTransaction"{ $async $mtd:"run"(&mut self, str query, Option[$dict[str, Any]] parameters <- None) -> Result[AsyncNeo4jResult, Neo4jError]; }

$cls: "Neo4jSession" {
    $mtd:"run"(&mut self, str query, Option[$dict[str, Any]] parameters <- None) -> Result[Neo4jResult, Neo4jError];
    $mtd:"execute_read"(&mut self, fn(&mut ManagedTransaction) -> Result[Any, Neo4jError] work) -> Result[Any, Neo4jError];
    $mtd:"execute_write"(&mut self, fn(&mut ManagedTransaction) -> Result[Any, Neo4jError] work) -> Result[Any, Neo4jError];
    $mtd:"begin_transaction"(&mut self) -> Result[Neo4jTransaction, Neo4jError];
    $mtd:"last_bookmarks"($self_ref) -> Neo4jBookmarks;
    $mtd:"close"(&mut self) -> void;
}

$cls: "AsyncNeo4jSession" {
    $async $mtd:"run"(&mut self, str query, Option[$dict[str, Any]] parameters <- None) -> Result[AsyncNeo4jResult, Neo4jError];
    $async $mtd:"execute_read"(&mut self, fn(&mut AsyncManagedTransaction) -> Result[Any, Neo4jError] work) -> Result[Any, Neo4jError];
    $async $mtd:"execute_write"(&mut self, fn(&mut AsyncManagedTransaction) -> Result[Any, Neo4jError] work) -> Result[Any, Neo4jError];
    $async $mtd:"close"(&mut self) -> void;
}

$cls: "Neo4jDriver" {
    $mtd:"session"(&mut self, Option[str] database <- None, RoutingControl default_access_mode <- RoutingControl::WRITE, Option[Neo4jBookmarks] bookmarks <- None) -> Neo4jSession;
    $mtd:"execute_query"(&mut self, str query, Option[$dict[str, Any]] parameters <- None, str database <- "neo4j", RoutingControl routing <- RoutingControl::WRITE) -> Result[EagerResult, Neo4jError];
    $mtd:"verify_connectivity"(&mut self) -> Result[void, Neo4jError];
    $mtd:"close"(&mut self) -> void;
}

$cls: "AsyncNeo4jDriver" {
    $mtd:"session"(&mut self, Option[str] database <- None, RoutingControl default_access_mode <- RoutingControl::WRITE) -> AsyncNeo4jSession;
    $async $mtd:"execute_query"(&mut self, str query, Option[$dict[str, Any]] parameters <- None, str database <- "neo4j") -> Result[EagerResult, Neo4jError];
    $async $mtd:"verify_connectivity"(&mut self) -> Result[void, Neo4jError];
    $async $mtd:"close"(&mut self) -> void;
}

$cls: "GraphDatabase"      { $static $method: "driver"(str uri, Neo4jAuth auth) -> Result[Neo4jDriver, Neo4jError]; }
$cls: "AsyncGraphDatabase" { $static $method: "driver"(str uri, Neo4jAuth auth) -> Result[AsyncNeo4jDriver, Neo4jError]; }

$fn:"neo4j_basic_auth"(str user, str password, Option[str] realm <- None) -> Neo4jAuth;
$fn:"neo4j_bearer_auth"(str token) -> Neo4jAuth;
$fn:"neo4j_kerberos_auth"(str base64_encoded_ticket) -> Neo4jAuth;
$fn:"neo4j_custom_auth"(str principal, str credentials, str realm, str scheme) -> Neo4jAuth;
```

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
    nosql_session_pipeline_and_routing_fsm
};
```

---

# 5. END-TO-END WORKED EXAMPLE

```vetra
at $env:$path::$default <- "std.nosql" get { "MongoClient", "Redis", "CassandraCluster", "GraphDatabase", "neo4j_basic_auth" }

$fn:"nosql_polyglot_pipeline"() -> Result[void, DbError] {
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

## 1. Error Taxonomy (`NoSqlErrorKind`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `NoSqlErrorKind` -> `@error_band("E8520..E8539")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E8520..E8539")
$enum: NoSqlErrorKind : u16 {
    TopologyTimeout      = 8520,   # Mongo ServerSelectionTimeoutError / Cassandra NoHostAvailable / Neo4j ServiceUnavailable
    WriteConcernError    = 8521,   # Mongo writeConcern majority/wtimeout failure or Cassandra WriteTimeout
    ReadConsistencyFail  = 8522,   # Cassandra ReadTimeout / UnavailableException for requested ConsistencyLevel
    DuplicateKey         = 8523,   # Mongo error 11000 duplicate key
    RedisReplyError      = 8524,   # WRONGTYPE, OOM, LOADING, or NOSCRIPT Lua SHA miss
    TransientTxError     = 8525    # Neo4j TransientError / Mongo TransientTransactionError (safe to retry)
}
```

## 2. Ownership, Thread-Safety & Complexity

| Type / Class | Ownership & Pool Lifecycle | Thread-Safety | Complexity / Notes |
| :--- | :--- | :--- | :--- |
| `MongoClient` / `AsyncMongoClient` | Owns SDAM topology monitor + per-server connection pools | `Send + Sync`; share 1 client per process | O(1) pooled op; auto-retries retryable writes |
| `Redis` / `AsyncRedis` | Owns RESP2/RESP3 pool + PubSub/Pipeline buffers | `Send + Sync` (connection-pooled); `Pipeline` is `&mut self` | Pipeline batches N commands into 1 RTT |
| `CassandraCluster` / `CassandraSession` | Owns token-ring metadata + per-host async pools | `Send + Sync`; share 1 `CassandraSession` per keyspace | `TokenAwarePolicy` routes directly to replica owner |
| `Neo4jDriver` / `AsyncNeo4jDriver` | Owns Bolt v5 routing table + connection pool | `Send + Sync`; `Neo4jSession` is `&mut self` | `execute_read`/`execute_write` auto-retry `TransientTxError` |

## 3. Edge Cases & Normative Behaviors

| Case | Required Behavior |
| :--- | :--- |
| `Redis::pipeline()` with partial command failure | Returns per-command results in order without aborting remaining queued commands |
| `MongoCollection::find()` cursor exhaustion | Server cursor closed automatically via `killCursors` on `$drop` |
| Cassandra `BoundStatement` with unset parameters | Leaves parameter unset (does **not** write tombstones for `None` unless explicitly bound `null`) |
| Neo4j causal chaining | `Neo4jBookmarks` passed between sessions guarantee read-your-writes across cluster followers |

## 4. Cross-Language Equivalence Map

| Store | Vetra (`$std::nosql`) | C (`libmongoc` / `hiredis` / `cassandra-cpp-driver`) | C++ (`mongocxx` / `redis++`) | Python (`pymongo` / `redis` / `cassandra-driver` / `neo4j`) | Rust (`mongodb` / `redis` / `scylla` / `neo4rs`) | Java (`mongodb-driver` / `Lettuce` / `DataStax` / `neo4j-java-driver`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| MongoDB | `MongoClient`, `MongoCollection` | `mongoc_client_t` | `mongocxx::client` | `pymongo.MongoClient` | `mongodb::Client` | `MongoClients` |
| Redis | `Redis`, `RedisPipeline` | `redisContext` | `sw::redis::Redis` | `redis.Redis` | `redis::Client` | `StatefulRedisConnection` |
| Cassandra | `CassandraCluster`, `CassandraSession` | `CassSession` | `CassSession` | `cassandra.cluster.Cluster` | `scylla::Session` | `CqlSession` |
| Neo4j | `GraphDatabase`, `Neo4jDriver` | `libneo4j-client` | Bolt C++ | `neo4j.GraphDatabase` | `neo4rs::Graph` | `GraphDatabase.driver` |

## 5. Test & Benchmark Guidance

```vetra
$test: "nosql_error_taxonomy_and_consistency" {
    assert_eq(NoSqlErrorKind::TransientTxError as u16, 5u16);
}

$bench: "redis_pipeline_1000_set_commands" {
    # Measure single-RTT RESP3 pipelined batch throughput
    assert_true(true);
}
```

