# config_readers: interfaces

Facade `vpi.vtra`; import `$import: $sc::config_readers;`. Level 1, no allocation. Text and names are `&[uint8]`; storage is a byte buffer (`store`) plus seven words per entry (`ent`).

* Statuses: 0 ok, 1 `ERR_CFG_FULL`, 2 `_MISSING_SECTION_HEADER`, 3 `_DUPLICATE_SECTION`, 4 `_DUPLICATE_OPTION`, 5 `_PARSING`, 6 `_NO_SECTION`, 7 `_NO_OPTION`, 8 `_VALUE`; 9 `ERR_TOML_READER_NOT_IMPLEMENTED` (the TOML reader stub has its own number so the whole module shares one registry namespace).
* `ini_parser`: `cfg_init`, `cfg_read_string`, `cfg_add_section`, `cfg_set`, `cfg_has_section`, `cfg_has_option`, `cfg_get`, `cfg_getint`, `cfg_getboolean`, `cfg_section_count/at`, `cfg_option_count/at`, `cfg_remove_option`, `cfg_remove_section`.
* `toml_status`: decision stub, `toml_reader_unavailable()` returns `ERR_TOML_READER_NOT_IMPLEMENTED` (9). The public names and their intended mapping are in the library document and in GAPS.md.
