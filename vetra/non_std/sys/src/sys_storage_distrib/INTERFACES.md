# sys_storage_distrib: interfaces

Facade `../sys_storage_distrib.vtra`, parts `errors`, `logic`. Import `$import: $ns::sys_storage_distrib;` (`--root ns=<vetra>/non_std/sys/src`).

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `SysStoreError` | `int64` status, band 10800 .. 10819 | enum payloads |
| `ShardedStorageRouter.route_key` | `store_route_hash` over a dense slot table | classes, lists |
| `DistributedIdGenerator` | `store_snow_pack/worker/seq/ts`, `store_tsid_pack` (caller supplies the clock) | classes, clocks |
| `Result[T, E]` | status `int64` | generics |

Functions: `store_crc_sixteen`, `store_slot`, `store_route_hash`, `store_map_apply_check`, `store_snow_*`, `store_tsid_pack`, `store_quorum`, `store_quorum_check`, `store_range_check`, `store_parts_check`, `store_stub_unavailable`, `sys_store_error_is_retryable`.

Part `rich`/`swim` (language level 9): generic Option and Result enums, traits and closures; importers compile at `--lang 9` (`$lang: 9;` in the unit).
