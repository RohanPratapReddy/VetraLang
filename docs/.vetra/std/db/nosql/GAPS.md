# db_nosql: status of the document sections

Rigorous tests still to write: operator corpus against a MongoDB server, nested array traversal, update operator matrix, sort on mixed types, compaction under load, Redis command parity.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 1.0 collection operations | subset | insert, find, count, sort, project, update, replace, delete; no bulk write results, indexes, aggregation pipeline |
| 1.2 BSON types, Extended JSON | blocked | only JSON types; no floats, dates, ObjectId, Decimal128 |
| query operators | subset | $eq $ne $gt $gte $lt $lte $in $nin $exists $size $all $not $elemMatch $mod $type, $and $or $nor; no $regex, $expr, geo, text |
| update operators | subset | $set $unset $inc $push on top level fields; no $pull $rename $min $max, no dotted paths |
| 1.5 change streams, transactions, GridFS, encryption | blocked | need a server |
| 1.7 MongoEngine documents | blocked | need classes |
| 2 Redis | subset | strings, counters, expiry, locks; no lists, hashes, sets, streams, pub/sub, cluster |
| 3 Cassandra, Neo4j | blocked | URL kinds only; connect returns `ERR_DB_DRIVER_UNAVAILABLE` |
| 6.1 `NoSqlErrorKind` | done | all 20 codes defined; produced: 8523, 8524, 8526, 8534, 8537 |

## Value container mapping

| Stored | Domain / subtype | What remains |
| :--- | :--- | :--- |
| collection documents | struct (nested record per document) holding text | documents stay JSON text, no field level records (needs a value tree walker); the in memory scratch trees are not stored |
| key-value entries | struct, text key, byte run value, uint expire, uint clock | no list, hash or set types exist yet |
