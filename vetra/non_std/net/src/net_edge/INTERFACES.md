# net_edge module: interfaces and conventions

Facade `../net_edge.vtra`, parts `errors`, `ratelimit`, `lb`, `dns`. Import `$import: $ns::net_edge;` (compile with `--root ns=<vetra>/non_std/net/src`). Status values are `int64`: 0 or the band number 10660 .. 10679. Time is passed in milliseconds by the caller; nothing reads a clock. Signatures are in the header comment of each part.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, EdgeError]` | status `int64` | payload enums and generics |
| `RateLimiter` class with keyed shards | `RateState` words per key owned by the caller | classes, dictionaries, atomics |
| `LoadBalancer` targets | health bit mask and counter slices | classes |

Part `rich` (language level 9): generic Option and Result enums, traits, floats and closures; importers compile at `--lang 9`.
