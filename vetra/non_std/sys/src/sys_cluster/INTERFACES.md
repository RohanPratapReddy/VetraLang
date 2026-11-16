# sys_cluster: interfaces

Facade `../sys_cluster.vtra`, parts `errors`, `cidr`, `ring`. Import `$import: $ns::sys_cluster;` (compile with `--root ns=<vetra>/non_std/sys/src`). Status is `int64`: 0 success, else the ClusterError number (10700 .. 10719).

| Document spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, ClusterError]` | status `int64` plus out arguments | payload enums and generics |
| string node ids | `uint64` node ids | string keys in structs |
| `ConsistentHashRing` class | `ClRing` over caller buffers, `cl_ring_*` | classes, lists |
| IPv4 text addresses | host order `uint64` plus `cl_ip_parse`, `cl_ip_format` | strings in structs |

Functions: `cl_ip_parse`, `cl_cidr_parse`, `cl_cidr_contains`, `cl_overlay_addr`, `cl_ip_format`, `cl_fnv`, `cl_ring_init/add/remove/lookup/replicas`.

Part `rich`/`swim` (language level 9): generic Option and Result enums, traits and closures; importers compile at `--lang 9` (`$lang: 9;` in the unit).
