# json_jsonl module: interfaces and conventions

Facade `../json_jsonl.vtra`, parts `json` and `jsonl`. Import `$import: $sf::json_jsonl;` (compile with `--root sf=<vetra>/std/file --root sc=<vetra>/std/core`). The value tree is the one of `$sc::serialization_marshal` (`SerDoc`, `SerNode`, `SerError`), imported by the part `json`, so a program can build and read values with the `ser_*` functions and use `ser_mp_*`, `ser_cbor_*` on the same tree.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[JsonValue, JsonError]` | status `int64` (0 or the band number 8600 .. 8619) plus the tree in the caller's `SerDoc`; detail in `SerError.offset` | payload enums and generics |
| `JsonValue` enum | flat node table of `serialization_marshal` | recursive payload enums |
| integers beyond int64, floats | kept as `SER_NUMTEXT` text | float rung |
| iterator over JSONL lines | `jsonl_next` resets the document and parses the next line | iterators |

Functions: `json_loads`, `json_check_duplicates`, `json_dumps` (compact or pretty), `json_pointer_get`, `json_error_code`, `jsonl_init`, `jsonl_next`, `jsonl_write`.

Parts added with the language ladder: `jfloat` (`$lang: 9`, so units that import the facade compile at that level).

Part `json_jsonl_container` (`$lang: 1`): `json_to_container`, `json_from_container`, `json_tree_to_container`, `json_tree_from_container`. Signatures are in the header of the part file.
