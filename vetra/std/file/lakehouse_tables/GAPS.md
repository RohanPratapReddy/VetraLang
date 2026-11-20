# lakehouse_tables: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| append, overwrite, delete commits | functions | built | |
| time travel | functions | built | |
| rollback | functions | built | |
| snapshot count and current | functions | built | |
| schema evolution, partition specs, manifests, statistics | functions and classes | stub | see the library document section 2 |
| optimistic concurrency, compaction, vacuum, merge | functions and classes | stub | see the library document section 2 |
| catalogs and checkpoints | functions and classes | stub | see the library document section 2 |

## Value container mapping

The container is the storage value format only (`docs/conventions/unified-value-container-format.md` section 15); external formats keep their bytes and are wrapped. Part `lakehouse_tables_container`.

| Value | Container form | Status |
| :--- | :--- | :--- |
| Serialized table log image | byte run plus content hash address | Tier one, `lake_image_*` |
| TableLog snapshots and data file ids | struct with dense runs of ids | Remaining: the log is an in memory structure with fixed capacity tables |
