# yaml_toml_ini: status of the document sections

Rigorous tests still to write: YAML test suite subset against PyYAML (block, flow, scalars, block scalar chomping and indentation indicators), toml-test valid and invalid corpora against `tomllib`, INI cases against `configparser`, writer round trips (write then parse equals tree), error offsets, limits, string escape tables.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 3.1 schemas, implicit resolution | subset | core schema; floats and big integers as number text; keys are strings |
| 3.2 syntax coverage | subset | block maps and sequences, flow on one line, quoted and plain single line scalars, `|` and `>` with chomping; no anchors, aliases, tags, merge keys, `?` keys, multi line plain or flow, directives, several documents |
| 3.3 loader API, 3.4 events, 3.5 round trip, 3.7 PyYAML view, 3.8 example | blocked | events, comments and styles are not kept |
| 3.6 dump rules | subset | block style, quoting when needed |
| 4.1 TOML types | subset | tables, arrays of tables, dotted keys, strings, integers, booleans, arrays, inline tables, floats, inf, nan (as `SER_NUMTEXT`, read with `cfg_num_f64`); dates blocked (8679); integer part beyond int64 in a float is 8669 |
| 4.2 API, 4.3 edit preserving comments | blocked | comments are not kept |
| 5.1 configparser semantics | subset | sections, `=` and `:`, continuation, comments, strict duplicates; no interpolation, no DEFAULT inheritance, no inline comments, keys keep case |
| 5.2 INI API | subset | parse and write only |
| 5.3 .properties, 6 dotenv | blocked | not built |
| 7 schema, typed deserialization, layering, env overrides, atomic editing | subset | `cfgfloat`: `CfgResult[T]`, `cfg_get_f64`, closure reader `cfg_get_with`; schema, layering, env, atomic editing blocked (fs) |
| error enum | subset | 8660, 8662, 8663, 8666 to 8671, 8673, 8679 produced |

## Value container mapping

Storage format: the unified value container (docs/conventions/unified-value-container-format.md section 15), never used for in-memory values. Tier one `cfg_to_container` / `cfg_from_container` wraps the image unchanged and checks its sha256 on decode (ERR_VALUE_CONTAINER_INVALID_VALUE on mismatch).

| Stored | Domain and subtype |
| :--- | :--- |
| Whole image bytes (unchanged) | byte run, domain scalar subtype byte |
| Image content hash | address, content hash (sha256 and length) |
| Schema name "config_text_image", version one, kind "config_document_image" | text, uint |

Remaining: value tree through the same preorder mapping as json_tree_to_container (tier two).
