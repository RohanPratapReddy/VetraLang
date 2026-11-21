# Config readers: status of the INI reader, document sections 1 to 6 (vars | functions | classes)

| Name | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| `DEFAULTSECT` | var | built | literal `DEFAULT` |
| `MAX_INTERPOLATION_DEPTH` | var | built | `CFG_INTERPOLATION_DEPTH` (10) |
| `UNNAMED_SECTION` | var | out-of-scope | the unnamed section is a reference feature of the newest release; the reader reports a missing header (`CFG_ERR_MISSING_SECTION_HEADER`) like the default dialect |
| `RawConfigParser`, `ConfigParser` | class | subset | default dialect, strict mode, delimiters `=` and `:`, full line comments, no inline comments, no allow_no_value |
| `sections add_section has_section has_option options read_string read_dict get getint getboolean set remove_option remove_section` | method | built | `options` is `cfg_item_name` (own options, then the DEFAULT options the section does not define) |
| `read`, `read_file` | method | subset | bytes via the fs module then `cfg_read_string` |
| `getfloat` | method | built | `cfg_getfloat`, exact through decimal_float |
| `items defaults write` | method | built | `cfg_item_name`, `cfg_item_value`, `cfg_default_count`, `cfg_default_at`, `cfg_write` (spaced or dense delimiters, multi-line values continue on tab lines) |
| `popitem optionxform __getitem__ converters` | method | out-of-scope | closure valued and operator-method members: the key folding is fixed (ASCII lower case), no converter table |
| `Interpolation BasicInterpolation ExtendedInterpolation` | class | built | `cfg_get_interpolated` with `extended` false or true |
| `LegacyInterpolation` | class | out-of-scope | deprecated and removed in the newest release |
| `SectionProxy ConverterMapping` | class | out-of-scope | operator-method proxies |
| `Error NoSectionError DuplicateSectionError DuplicateOptionError NoOptionError ParsingError MissingSectionHeaderError` | class | built | status codes |
| `InterpolationError InterpolationDepthError InterpolationMissingOptionError InterpolationSyntaxError` | class | built | `CFG_ERR_INTERPOLATION_DEPTH`, `_MISSING_OPTION`, `_SYNTAX` (18 to 20) |
| `MultilineContinuationError UnnamedSectionDisabledError` | class | out-of-scope | belong to dialect options the reader does not have |

# Config readers: status of the TOML reader (document sections 8 to 13, former sections 1 to 6)

TOML 1.0 is built over an owned node tree in caller storage (`TomlDoc`: 1024 nodes, 65536 bytes of keys and strings, nesting 64). Exact float conversion comes from `decimal_float`.

| Name | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| `loads` | function | built | `toml_loads`: every form of the language (bare, quoted and dotted keys; basic, literal and multi-line strings; integers with underscores and 0x 0o 0b; floats, inf, nan; booleans; offset and local date-times, dates, times; arrays with comments and a trailing comma; inline tables; headers and arrays of tables) and every redefinition rule |
| `load` | function | built | `toml_load(fd, buf, doc)` reads the whole file into the caller buffer |
| `TOMLDecodeError` | class | built | `TOML_READER_ERR_SYNTAX`, `_DUPLICATE`, `_RANGE`, `_ENCODING`, `_NESTING`, `_TOO_LARGE` with `TomlDoc.err_line` and `err_col` |
| `parse_float` argument | arg | out-of-scope | floats are always float64, the exact source text is kept (`toml_float_text`) |

Differences from the reference reader, all deliberate: integers are limited to 64 bits (the language requires at least that, the reference reader has unbounded integers: `-9223372036854775809` is `TOML_READER_ERR_RANGE`); a leap second (second 60) is `TOML_READER_ERR_RANGE`; date-time fractions keep nanoseconds; the error column is the cursor position, only the line is meant to equal the reference. A differential run of about 150000 generated and mutated documents against the reference reader had no accept/reject mismatch apart from the 64 bit limit, and every value was equal.
