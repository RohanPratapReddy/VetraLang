# net_nat module: interfaces and conventions

Facade `../net_nat.vtra`, parts `errors`, `checksum`, `table`, `verbs`. Import `$import: $ns::net_nat;` (compile with `--root ns=<vetra>/non_std/net/src`). Status values are `int64`: 0 or the band number 10680 .. 10699. The table works over a caller `[uint64]` buffer, eight words per binding. Signatures are in the header comment of each part.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, NatError]` | status `int64` | payload enums and generics |
| `StatefulNatEngine` class | `NatTable` plus `nat_*` functions | classes |
| 5-tuple keys | internal ip, port, protocol (remote pair words reserved) | hash index and wider keys |

Part `rich` (language level 9): generic Option and Result enums, traits, floats and closures; importers compile at `--lang 9`.
