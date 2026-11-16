# firmware: interfaces and conventions

Facade `../firmware.vtra`, parts `errors`, `fsm`, `logic`, `surface` in this folder. Import `$import: $stdlib::firmware;` (compile with `--root stdlib=<vetra>/std/systems/src`). Specification: `docs/std/systems/std-firmware-library.md`. Covers boot maps, SMBIOS, ACPI, power, watchdog, TPM, UEFI. Nothing here calls the operating system or touches hardware.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, firmwareError]` | `int64` status, 0 success, else the registered band code (`ERR_*` constants in `errors`) | generics and payload enums |
| classes with methods | stub functions `<class_snake>_<method>(uint64, uint64) -> int64` in `surface` | classes and handles |
| `$stmac` machine | state and event id constants and `firmware_fsm_next(state, event)`, 255 for no transition; guards are the caller's | state machine support |
| enum payload variants | codes only | payload enums |
| floating point values | integers (fixed point as named in each function comment) | floats |

Manifest: `*_symbol_name(i)` and `*_symbol_kind(i)` list the 44 exported symbols of the document; 65 stub functions return `ERR_FW_NOT_SUPPORTED`.

Model part (`model`, level nine): e820, multiboot and ACPI/MADT/SMBIOS parsers over byte images, memory map normalize, watchdog, power policy, PCR bank, UEFI variable store. Calls take the model state struct by reference (`&State`), fallible calls return the module result enum (`<Mod>Res[T]`, `Ok` or `Err(code)`) with `*_res_or` / `*_res_code` helpers; callbacks are closures. Tests import at `$lang: 9`.
