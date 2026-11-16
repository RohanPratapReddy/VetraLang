# devtools_firmware module: interfaces and conventions

Facade `../devtools_firmware.vtra`, parts in this folder. Import `$import: $sd::devtools_firmware;` (compile with `--root sd=<vetra>/std/devtools/src`). Nothing allocates and nothing calls the operating system: every buffer is the caller's.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, E]`, typed error enum with payloads | status `int64` (0 success, else the band code `ERR_*` of `errors.vtra`) and out parameters | payload enums and generics |
| classes, builders, traits, async handles | records and `*_` functions; operating system parts are stubs | classes, async, OS access |

Functions: `fw_ihex_checksum`, `fw_crc_thirty_two`, `fw_budget_check`, `fw_regions_overlap`, `fw_pll_solve`, stubs `fw_elf_analyze`, `fw_svd_parse`, `fw_probe_open`, `fw_flash_write`, `fw_mcuboot_sign`.
