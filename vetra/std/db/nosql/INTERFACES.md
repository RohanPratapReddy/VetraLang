# db_nosql module: interfaces and conventions

Facade `../nosql.vtra`, parts `errors match collection kv driver`. Import `$import: $sd::nosql;` (compile with `--root sd=<vetra>/std/db --root sc=<vetra>/std/core`). Documents are JSON text parsed on demand into the value tree of `serialization_marshal`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| BSON values, `ObjectId` | JSON values (int64, text, bool, null, array, object); generated `_id` is an integer counter | BSON codec, floats |
| `NoSqlErrorKind` | constants `ERR_NOSQL_*` (8520 .. 8539) | enums |
| cursors | document index lists in caller buffers | iterators |
| Redis client | `NsKv` string store with counters, expiry on a caller clock, locks | sockets, other data types |

## Value container mapping

* `nosql_coll_to_container` / `nosql_coll_from_container` (`nosql_container` part): the live documents of an `NsColl` as one container record, each document a nested record (text schema, JSON text); `next_id` and count kept; decoding fills an initialized empty collection. Statuses `ERR_VALUE_CONTAINER_*`.
* `nosql_kv_to_container` / `nosql_kv_from_container`: the live entries of an `NsKv` (key text, value byte run, expire uint) and the clock as one record; dead and expired entries are dropped.

The container is the storage value format only; the in memory values keep their types. Float data would be passed as bit patterns (the container refuses non canonical NaN).
