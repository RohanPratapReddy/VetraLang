# CONFIG READERS LIBRARY ($std::config_readers)

- **NOTE**: Sections 1 to 6 cover Python `configparser` (public constants, functions, classes only). Pure `COMPUTE` over caller buffers; file reading goes through `std-fs-library.md` (`SYNC-GATE`).
- **NOTE**: Snake_case, no dunder names. Reference: CPython `Lib/configparser.py` (`RawConfigParser._read` line state machine with indent levels, `_sections`, `_defaults`, `_proxies`, interpolation classes).

## 1. Purpose, layering, internals
INI style configuration with sections, options and defaults. Reference algorithm (`_read`): per line strip inline comments (prefixes, default none) and full-line comments (`#`, `;`); an empty line ends or, with `empty_lines_in_values`, is part of a value; a line indented more than the current option's indent continues its value (joined with a line feed); `[header]` starts a section (`DuplicateSectionError` in strict mode, `DEFAULT` goes to the defaults dict); otherwise the first delimiter (`=` or `:`) splits option and value (`optionxform` = lower case; `DuplicateOptionError` in strict mode; no delimiter -> `ParsingError`); an option before any header -> `MissingSectionHeaderError`; all errors of a file are collected and raised together. `get` looks in the section, then the defaults, then raises `NoSectionError` / `NoOptionError`; `BasicInterpolation` expands `%(name)s` recursively up to depth 10.

## 2. Python-to-Vetra mapping
### 2.1 Variables
| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `DEFAULTSECT` (`"DEFAULT"`) | the literal `"DEFAULT"` recognised by `cfg_get`, `cfg_has_option`, `cfg_section_*` | |
| `MAX_INTERPOLATION_DEPTH` (10) | `CFG_INTERPOLATION_DEPTH` | built |
| `UNNAMED_SECTION` | none | out of scope: a reference feature of the newest release; a missing header is `CFG_ERR_MISSING_SECTION_HEADER` |
### 2.2 Classes and methods
| Python | Vetra | Status |
| :--- | :--- | :--- |
| `RawConfigParser`, `ConfigParser` | `ConfigParser` record + `cfg_init(&c, store, ent)` | subset (default dialect, strict, raw values) |
| `.sections()` | `cfg_section_count`, `cfg_section_at` | built |
| `.add_section(name)` | `cfg_add_section` | built |
| `.has_section`, `.has_option` | `cfg_has_section`, `cfg_has_option` | built (DEFAULT fallback) |
| `.options(section)` | `cfg_option_count`, `cfg_option_at` (own options), `cfg_item_name` (merged with DEFAULT) | built |
| `.read_string(text)` | `cfg_read_string(&c, text, &err_line)` | built; first error returned with line number |
| `.read(filenames)`, `.read_file(f)` | read bytes with `std-fs`, then `cfg_read_string` | subset (no file API here) |
| `.read_dict(d)` | repeated `cfg_add_section` + `cfg_set` | built |
| `.get`, `.getint`, `.getboolean` | `cfg_get`, `cfg_getint`, `cfg_getboolean` | built (booleans 1 yes true on / 0 no false off) |
| `.getfloat` | `cfg_getfloat` | built |
| `.set` | `cfg_set` | built |
| `.remove_option`, `.remove_section` | `cfg_remove_option`, `cfg_remove_section` | built |
| `.items`, `.defaults`, `.write` | `cfg_item_name`, `cfg_item_value`, `cfg_default_count`, `cfg_default_at`, `cfg_write` | built |
| `.popitem`, `.optionxform`, `__getitem__` (`SectionProxy`), `converters` | none | out of scope: closure valued members and operator-method proxies (the key folding is fixed, ASCII lower case) |
| `BasicInterpolation`, `ExtendedInterpolation` | `cfg_get_interpolated(extended)` | built |
| `Interpolation`, `LegacyInterpolation` | none | out of scope (base class and the deprecated form) |
| `SectionProxy`, `ConverterMapping` | out of scope until classes with operator methods exist | |
### 2.3 Exceptions
`Error`, `NoSectionError` -> `ERR_CFG_NO_SECTION`, `DuplicateSectionError` -> `ERR_CFG_DUPLICATE_SECTION`, `DuplicateOptionError` -> `ERR_CFG_DUPLICATE_OPTION`, `NoOptionError` -> `ERR_CFG_NO_OPTION`, `ParsingError` -> `ERR_CFG_PARSING`, `MissingSectionHeaderError` -> `ERR_CFG_MISSING_SECTION_HEADER`, `ValueError` of `getint`/`getboolean` -> `ERR_CFG_VALUE`; `InterpolationError` family, `MultilineContinuationError`, `UnnamedSectionDisabledError` -> not registered until the features exist.
## 3. Error band
`ERR_CFG_FULL` 1, `_MISSING_SECTION_HEADER` 2, `_DUPLICATE_SECTION` 3, `_DUPLICATE_OPTION` 4, `_PARSING` 5, `_NO_SECTION` 6, `_NO_OPTION` 7, `_VALUE` 8 (registry assigns).
## 4. Reverse engineered design in Vetra code format
```vetra
$class: "ConfigParser" {
    $fn:"new"(Dialect d) -> ConfigParser;
    $method: "read_string"(str text) -> Result[void, CfgError];   # error carries Vec[(line, text)]
    $method: "get"(str section, str option, Option[Interpolation] i) -> Result[str, CfgError];
    $method: "getint"(str s, str o) -> Result[int64, CfgError];   $method: "getboolean"(str s, str o) -> Result[bool, CfgError];
    $method: "set"(str s, str o, str v) -> Result[void, CfgError]; $method: "sections"() -> $list[str];
}
```
## 5. Edge cases and notes
Option names are folded to ASCII lower case only. Continuation lines need more indentation than the option line is the reference rule; the subset accepts any indented non-blank line directly after an option. Replacing a value leaves the old bytes in the store (compaction when full is a later task). Security: no `%` or `$` expansion in the raw dialect (so no injection), buffers bounded, no file access in the parser.
## 6. Test plan
`tests/stdlib/misc_modules/configparser_basic` (oracle: CPython `RawConfigParser`): sections, defaults, get/getint/getboolean, continuation, set/remove, all four error kinds with line numbers. Later: interpolation, write round trip, blank lines in values, 10k option load.

# 7. TOML READER (part of $std::config_readers)

- **NOTE (merged document)**: this part was the document `std-tomllib-library.md`; its sections keep their order and are numbered here as former number + 7 (its former section k is section 7+k of this document); a textual "Section k" inside this part means section 7+k.

- **NOTE**: Covers Python `tomllib` (public constants, functions, classes only): `loads`, `load`, `TOMLDecodeError`. The module is built over a node tree in caller storage.
- **NOTE**: Snake_case, no dunder names. Reference implementation: CPython `Lib/tomllib/_parser.py` (a hand written recursive descent parser: `parse_key`, `parse_value`, `parse_inline_table`, `NestedDict`/`Flags` to reject redefinition of tables and keys; strings with escapes, integers with `_`, floats, offset/local date-times, arrays, tables, arrays of tables).

## 8. Purpose and decision
Parse TOML 1.0 text into a table tree (`TomlDoc` in caller storage: nodes, decoded strings, limits 1024 nodes, 65536 bytes, nesting 64). Floats are exact (decimal_float) and the source text of a float is kept. The configuration files of the toolchain may use either this reader or the INI reader.

## 9. Python-to-Vetra mapping
| Python | Vetra | Status |
| :--- | :--- | :--- |
| `tomllib.loads(s, parse_float=float)` | `toml_loads(&[uint8] text, &TomlDoc d) -> int64` | built |
| `tomllib.load(fp, parse_float=float)` | `toml_load(int64 fd, &[uint8] buf, &TomlDoc d)` | built |
| `tomllib.TOMLDecodeError(ValueError)` | `TOML_READER_ERR_SYNTAX`, `_DUPLICATE`, `_RANGE`, `_ENCODING`, `_NESTING`, `_TOO_LARGE` with `err_line` and `err_col` | built |

## 10. Error band
`TOML_READER_ERR_*` 9 to 17 (the INI reader takes 1 to 8 and 18 to 20), local values.

## 11. Reverse engineered design in Vetra code format
```vetra
$fn:"toml_loads"(str text, &TomlTree out) -> Result[void, TomlError];   # keys: bare, quoted, dotted; values: string, int, float, bool, datetime, array, inline table
$enum: "TomlValue" { Str(str), Int(int64), Float(float64), Bool(bool), Date(DateTimeUtc), Array($list[TomlValue]), Table(Map[str, TomlValue]) }
```

## 12. Edge cases, platform and security notes
Duplicate keys and redefinition of a table are errors (TOML 1.0). Integers must fit 64 bits. Input must be valid UTF-8; control characters are rejected in strings. Untrusted input: bounded nesting depth and size are required in the implementation.

## 13. Test plan
`vetra/tests/stdlib/core/misc_modules/config_readers`: scalars, tree, documents, invalid documents, hostile inputs, INI extras; compared with the reference readers (CPython tomllib and configparser).
