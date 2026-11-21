# Config readers: status of the INI reader, document sections 1 to 6 (vars | functions | classes)

| Name | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| `DEFAULTSECT` | var | built | literal `DEFAULT` |
| `MAX_INTERPOLATION_DEPTH`, `UNNAMED_SECTION` | var | stub | with interpolation / unnamed section |
| `RawConfigParser`, `ConfigParser` | class | subset | default dialect, strict, raw values |
| `sections add_section has_section has_option options read_string read_dict get getint getboolean set remove_option remove_section` | method | built | |
| `read`, `read_file` | method | subset | bytes via fs module then `cfg_read_string` |
| `getfloat` | method | stub | floats |
| `items defaults popitem write optionxform __getitem__ converters` | method | stub | views, iterators, closures |
| `Interpolation BasicInterpolation ExtendedInterpolation LegacyInterpolation` | class | stub | |
| `SectionProxy ConverterMapping` | class | out-of-scope | operator-method proxies |
| `Error NoSectionError DuplicateSectionError DuplicateOptionError NoOptionError ParsingError MissingSectionHeaderError` | class | built | status codes |
| `InterpolationError InterpolationDepthError InterpolationMissingOptionError InterpolationSyntaxError MultilineContinuationError UnnamedSectionDisabledError` | class | stub | with the features |

# Config readers: status of the TOML reader (document sections 8 to 13, former sections 1 to 6)

Every name below is a stub: it answers `ERR_TOML_READER_NOT_IMPLEMENTED` through `toml_reader_unavailable`. Reason: a TOML 1.0 parser needs floats, datetimes and nested tables over an owned tree; the table tree of the serialization module is the intended target

| Name | Kind | Status |
| :--- | :--- | :--- |
| `loads` | function | stub |
| `load` | function | stub |
| `TOMLDecodeError` | class | stub |
