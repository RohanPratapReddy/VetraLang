# LAKEHOUSE TABLES LIBRARY ($std::file::lakehouse_tables)

- **NOTE**: One function module for open table format commit logic. Source libraries merged: pyiceberg (Apache Iceberg), deltalake (Delta Lake), hudi (Apache Hudi), and the table layers of Spark, DuckDB and DataFusion extensions. Parquet data files are `std-file-parquet-arrow-library.md`; manifests as JSON or Avro need those modules. Snake_case, no brand names in identifiers.

## 1. Purpose and internals
A table is a log of snapshots over immutable data files. Iceberg: each commit writes a new metadata file with a snapshot (manifest list) and an atomic pointer swap; Delta: numbered JSON commit files with `add` and `remove` actions and periodic checkpoints; Hudi: a timeline of instants. Common semantics modelled here: append adds files, overwrite replaces the whole file set, delete removes named files; readers pick a snapshot (time travel); rollback makes an earlier snapshot current without deleting later ones.

## 2. Mapping
| Source | Vetra |
| :--- | :--- |
| `Table.append` (pyiceberg), `write_deltalake(mode='append')`, Hudi `insert` | `lake_commit(&t, LAKE_APPEND, file_ids, &snapshot)` |
| `Table.overwrite`, `write_deltalake(mode='overwrite')`, Hudi `insert_overwrite` | `lake_commit(&t, LAKE_OVERWRITE, ...)` |
| `Table.delete`, Delta `remove` actions, Hudi delete | `lake_commit(&t, LAKE_DELETE, ...)` |
| `table.scan(snapshot_id=)`, `DeltaTable(version=)`, `as.of.instant` | `lake_files_at(&t, snapshot, out, &n)` |
| `table.current_snapshot()`, `DeltaTable.version()` | `lake_current(&t)`, `lake_snapshot_count(&t)` |
| `manage_snapshots().rollback_to_snapshot`, `DeltaTable.restore` | `lake_rollback(&t, snapshot)` |
| schema evolution, partition specs, manifests and manifest lists, statistics and pruning, optimistic concurrency and conflict detection, compaction and vacuum, merge (upsert), change data feed, catalogs (REST, Glue, Hive), checkpoints | stubs (GAPS.md) |
## 3. Error band
`ERR_LAKE_FULL` 1, `ERR_LAKE_NO_SNAPSHOT` 2.
## 4. Design in Vetra code format
```vetra
$fn:"lake_files_at"(&TableLog t, uint64 id, &[uint64] out, &uint64 n) -> int64;
$trait TableFormat { $fn:"commit"(&mut self, Operation op, $list[DataFile] files) -> Result[SnapshotId, TableError]; }
```
## 5. Edge cases and notes
Snapshot ids start at 1 (0 means "current" or "none"). A delete of an absent file is ignored. Rolling back does not delete later snapshots (the reference formats keep them until expiry). Chains are limited to 64 snapshots in this port (`ERR_LAKE_FULL`); the real formats checkpoint. Concurrent writers need compare and swap on the log head (not modelled).
## 6. Test plan
`tests/stdlib/misc_modules/lakehouse_tables_basic`: append, time travel, delete, overwrite, old snapshots intact, rollback, errors. Later: random commit sequences against a set model.

## Value container mapping

The container is the storage value format only (`docs/conventions/unified-value-container-format.md` section 15); external formats keep their bytes and are wrapped. Part `lakehouse_tables_container`.

| Value | Container form | Status |
| :--- | :--- | :--- |
| Serialized table log image | byte run plus content hash address | Tier one, `lake_image_*` |
| TableLog snapshots and data file ids | struct with dense runs of ids | Remaining: the log is an in memory structure with fixed capacity tables |
