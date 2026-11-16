# db_nosql module: interfaces and conventions

Facade `../db_nosql.vtra`, parts `errors match collection kv driver`. Import `$import: $sd::db_nosql;` (compile with `--root sd=<vetra>/std/db/src --root sc=<vetra>/std/core/src`). Documents are JSON text parsed on demand into the value tree of `serialization_marshal`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| BSON values, `ObjectId` | JSON values (int64, text, bool, null, array, object); generated `_id` is an integer counter | BSON codec, floats |
| `NoSqlErrorKind` | constants `ERR_NOSQL_*` (8520 .. 8539) | enums |
| cursors | document index lists in caller buffers | iterators |
| Redis client | `NsKv` string store with counters, expiry on a caller clock, locks | sockets, other data types |
