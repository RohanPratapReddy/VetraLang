# TOML READER LIBRARY (::tomllib)

- **NOTE**: Covers Python `tomllib` (public constants, functions, classes only): `loads`, `load`, `TOMLDecodeError`. Decision document: the module is built as a registered not-implemented stub with the mapping below fixed.
- **NOTE**: Snake_case, no dunder names. Reference implementation: CPython `Lib/tomllib/_parser.py` (a hand written recursive descent parser: `parse_key`, `parse_value`, `parse_inline_table`, `NestedDict`/`Flags` to reject redefinition of tables and keys; strings with escapes, integers with `_`, floats, offset/local date-times, arrays, tables, arrays of tables).

## 1. Purpose and decision
Parse TOML 1.0 text into a table tree. The grammar is pure text work and fits the language; what is missing is the owned tree for nested tables and arrays and the float and date-time values, so the module is a stub with the planned API. The configuration files of the toolchain use the simpler INI reader (`std-configparser-library.md`).

## 2. Python-to-Vetra mapping
| Python | Vetra | Status |
| :--- | :--- | :--- |
| `loads(s, parse_float=float)` | `toml_loads(str text, &TomlTree out) -> Result[void, TomlError]` | stub |
| `load(fp, parse_float=float)` | `toml_load(&Reader r, &TomlTree out)` (binary reader, UTF-8 only) | stub |
| `TOMLDecodeError(ValueError)` | status `ERR_TOMLLIB_NOT_IMPLEMENTED` now; later `ERR_TOML_SYNTAX` carrying line and column | stub |

## 3. Error band
`ERR_TOMLLIB_NOT_IMPLEMENTED` 1 (registry assigns). Probe: `tomllib_unavailable()`.

## 4. Reverse engineered design in Vetra code format
```vetra
$fn:"toml_loads"(str text, &TomlTree out) -> Result[void, TomlError];   # keys: bare, quoted, dotted; values: string, int, float, bool, datetime, array, inline table
$enum: "TomlValue" { Str(str), Int(int64), Float(float64), Bool(bool), Date(DateTimeUtc), Array($list[TomlValue]), Table(Map[str, TomlValue]) }
```

## 5. Edge cases, platform and security notes
Duplicate keys and redefinition of a table are errors (TOML 1.0). Integers must fit 64 bits. Input must be valid UTF-8; control characters are rejected in strings. Untrusted input: bounded nesting depth and size are required in the implementation.

## 6. Test plan
`tests/stdlib/misc_modules/decision_stubs` asserts the registered status; the real tests arrive with the implementation (after the tree type exists).
