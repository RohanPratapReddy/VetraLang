# yaml_toml_ini module: interfaces and conventions

Facade `../yaml_toml_ini.vtra`, parts `tree`, `ini`, `toml`, `yaml`. Import `$import: $sf::yaml_toml_ini;` (compile with `--root sf=<vetra>/std/file --root sc=<vetra>/std/core`). All three formats produce and consume the tree of `$sc::serialization_marshal` (`SerDoc`), so a document converts between formats, to JSON (`ser_json_write`) and to the wire forms through the tree.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `ConfigValue` enum | `SerDoc` nodes (maps, arrays, str, int, true, false, null, number text) | recursive payload enums |
| `Result[T, ConfigError]` | status `int64` (0 or the band number 8660 .. 8679), detail in `SerError.offset` | payload enums and generics |
| floats | `SER_NUMTEXT` text in YAML, blocked in TOML | float rung |
| dates and times | blocked (TOML: 8679) | date library |

Functions: `cfg_ini_parse/write`, `cfg_toml_parse/write`, `cfg_yaml_parse/write` (the YAML parser takes a scratch table of four words per line), helpers `cfg_str`, `cfg_map_add`, `cfg_arr_add`, `cfg_map_find`, `cfg_line`. The TOML writer keeps a static path buffer (not reentrant).

Part `cfgfloat` added (`$lang: 9`): float64 reads of tree numbers, `CfgResult[T]`. TOML floats are `SER_NUMTEXT` nodes.

Part `yaml_toml_ini_container` (`$lang: 1`): `cfg_to_container`, `cfg_from_container`. Signatures are in the header of the part file.
