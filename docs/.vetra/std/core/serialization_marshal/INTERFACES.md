# Serialization module: interfaces and conventions

Facade `../serialization_marshal.vtra`, parts in this folder. Import `$import: $sc::serialization_marshal;` (compile with `--root sc=<vetra>/std/core`). Everything works in caller storage: nothing allocates, nothing calls the operating system.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| value tree as payload enum | flat node table `SerNode { kind a b first next }` plus a byte arena in `SerDoc` (index 0 is nil) | recursive payload enums with owned children |
| `Result[T, SerializeError]` | status `int64` (0 success, -1 failure) and a `SerError { kind, offset }` | generics |
| `ERR_SER_nnn` | constants `SER_ERR_*` holding the historic numbers 8821 to 8846 (see RENAMES.md) | the registered enum |
| `SerializeLimits` | `max_depth` argument of `ser_doc_init` (default 256, at most 1024); node and byte limits are the capacities of the caller slices; counts are checked against the bytes left before anything is built | full limits record |
| `f64` | bit patterns in `SER_FLOAT`; JSON numbers that are not int64 stay text in `SER_NUMTEXT` | float rung |

Parts: `tree` (kinds, errors, `ser_doc_init`, `ser_new`, `ser_stash`, `ser_attach`, `ser_text`), `json_form` (`ser_json_parse`, `ser_json_write`, the sink `SerOut`), `wire_form` (`ser_mp_parse`, `ser_mp_write`, `ser_cbor_parse`, `ser_cbor_write`), `marshal` (`ser_marshal_encode`, `ser_marshal_decode`: magic `VMAR`, version 1, CRC-32 trailer, minimal varints). Wire pieces come from `encoding` (`enc_json_*`, `enc_mp_*`, `enc_cbor_*`, `enc_pb_*`) and the checksum from `hash/crc` by import.

Value container mapping (part `marshal_container`; status `int64`, 0 or an ERR_VALUE_CONTAINER_* code; import `$sc::value_container::base` needs `--root cr=<std/crypto>` at build):
* `ser_to_container`, `ser_from_container`: SerDoc value tree (null, bool, int, uint, float, str, bytes, numtext, array, map) (one struct record; pre order nodes, each a uint kind then payload; floats as 64 bit float scalars)
