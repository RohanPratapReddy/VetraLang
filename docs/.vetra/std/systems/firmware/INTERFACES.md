# firmware: interfaces and conventions

Facade `../firmware.vtra`, parts `errors`, `fsm`, `logic`, `model`, `surface` in this folder and the sub-modules `host`, `acpi`, `smbios`, `fdt`, `uefi`, `tpm`, `power` (each a folder with its own `vpi.vtra`). Import `$import: $stdlib::firmware;` (compile with `--root stdlib=<vetra>/std/systems`). Specification: `docs/std/systems/std-firmware-library.md`. Covers boot maps, SMBIOS, ACPI, device tree, power, watchdog, TPM, UEFI. Only `host` (and the register, signal-free kernel calls it exposes) talks to the operating system; the parsers work on byte images.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, firmwareError]` | `int64` status, 0 success, else a registered code (`ERR_FW_*` in `errors`: the band codes 10260..10279 and the module codes 1..9); results come back through `&` parameters | generics and payload enums |
| classes with methods | functions named `<class_snake>_<method>` with real parameters (a byte image, a directory, a state struct) | classes and handles |
| `$stmac` machine | state and event id constants and `firmware_fsm_next(state, event)`, 255 for no transition; guards are the caller's | state machine support |
| enum payload variants | codes only | payload enums |
| floating point values | integers (fixed point as named in each function comment) | floats |
| host paths | every host reading function takes the directory as a `str` (`/sys/firmware/acpi/tables`, `/sys/firmware/dmi/tables`, `/sys/firmware/fdt`, `/sys/firmware/efi/efivars`, `/sys/firmware/efi/runtime-map`, `/sys/class/tpm`, `/sys/class/thermal`, `/sys/devices/system/cpu`, `/sys/class/powercap`, `/sys/class/watchdog`, `/dev/cpu`) so tests can use a fake tree | none |

Conventions of the sub-modules: a function returns 0 or a code; a missing host facility is `ERR_FW_HOST_UNAVAILABLE` (the TPM functions answer `ERR_FW_TPM_NOT_PRESENT`, CPPC `ERR_FW_CPPC_UNSUPPORTED`, the thermal lookup `ERR_FW_THERMAL_ZONE_MISSING`, a missing efivar `ERR_FW_UEFI_VAR_NOT_FOUND`); every output array has a capacity and gives `ERR_FW_BUFFER_TOO_SMALL` with the count found; every offset or count read from a byte image is range checked (`ERR_FW_TABLE_TRUNCATED`, `ERR_FW_SMBIOS_INVALID`, `ERR_FW_FDT_INVALID`, `ERR_FW_TPM_RESPONSE_INVALID`, `ERR_FW_TPM_EVENT_LOG_CORRUPT`, `ERR_FW_CAPSULE_INVALID`, `ERR_FW_MEMORY_MAP_INVALID`). Names carry no digits: 16, 32 and 64 bit reads are `half`, `word` and `quad` (`fwb_le_half`, `fwb_be_word`, `fwb_le_quad`).

| Sub-module | Functions |
| :--- | :--- |
| `host` | `fwio_read_file`, `fwio_write_file`, `fwio_pread_file`, `fwio_pwrite_file`, `fwio_list_dir`, `fwio_exists`, `fwio_path_new/add/add_bytes/add_dec`, `fwio_parse_dec/hex`, `fwb_le_*`, `fwb_be_*`, `fwb_put_be_*`, `fwb_sig_is`, `fwb_cstring`, `fwb_fits` |
| `acpi` | `AcpiSet`, `acpi_sig_code`, `acpi_table_check`, `acpi_parser_new`, `acpi_parser_find_all_tables`, `acpi_rsdp_parse`, `acpi_root_entries`, `acpi_parser_ext_parse_fadt_pm1a_control/hpet_base_addr/mcfg/srat/slit/dmar_iommu_units`, `acpi_parser_ext_sleep_type`, `acpi_parser_ext_map_table`, `acpi_host_load` |
| `smbios` | `SmbiosLoc`, `SmbiosBios`, `SmbiosSystem`, `SmbiosMemory`, `SmbiosProcessor`, `smbios_parser_locate`, `smbios_host_load`, `smbios_find`, `smbios_string`, `smbios_parser_structures_count`, `smbios_parser_bios_info/system_info/memory_devices/processors` |
| `fdt` | `fdt_header_check`, `fdt_path_offset`, `fdt_subnode_offset`, `fdt_getprop`, `fdt_prop_word/quad/string`, `fdt_compatible_has`, `fdt_path_reg`, `fdt_mem_reserve`, `fdt_host_load` |
| `uefi` | `EfiTime`, `LinuxSetup`, `uefi_guid_to_bytes`, `uefi_variable_split_name`, `uefi_attr_valid`, `uefi_runtime_services_get_variable_host/set_variable_host/enumerate_variables`, `secure_boot_state`, `uefi_time_from_unix`, `uefi_runtime_services_get_time`, `uefi_time_pack`, `uefi_capsule_check`, `uefi_runtime_services_query_capsule_capabilities/update_capsule`, `uefi_reset_command`, `uefi_runtime_services_reset_system(kind, token)`, `boot_info_descriptor_parse_uefi_handover`, `uefi_runtime_map_load`, `boot_info_descriptor_parse_linux_setup` |
| `tpm` | `TpmInfo`, `tpm_cmd_get_random/pcr_read/pcr_extend/extend_banks/quote`, `tpm_resp_header/get_random/pcr_read/quote`, `tpm_device_probe/info/transmit/transmit_fd/get_random/read/extend/extend_all_banks/quote`, `tpm_event_log_parse`, `tpm_device_event_log` |
| `power` | `CppcCaps`, `WatchdogCaps`, `power_state_manager_ext_read_package_thermal_zone/set_turbo_boost_enabled/set_hwp_request/cppc_caps/set_power_limit/supported_c_states`, `fw_hwp_request_encode`, `power_state_manager_system_reset`, `hardware_watchdog_capabilities/boot_status/trigger_panic_dump`, `early_log`, `early_log_read/len/clear/flush` |

Confirmation tokens: `uefi_runtime_services_reset_system` and `power_state_manager_system_reset` call `reboot(2)` only when the token equals `FW_RESET_CONFIRM`; `hardware_watchdog_trigger_panic_dump` writes the SysRq trigger only when the token equals `FW_PANIC_CONFIRM`. Any other token answers `ERR_FW_NOT_CONFIRMED` before any system call.

Manifest: `*_symbol_name(i)` and `*_symbol_kind(i)` list the 44 exported symbols of the document; `surface` holds only the manifest.

Model part (`model`, level nine): e820, multiboot and ACPI/MADT/SMBIOS walkers over byte images, memory map normalize, watchdog, power policy, PCR bank, UEFI variable store. Calls take the model state struct by reference (`&State`), fallible calls return the module result enum (`<Mod>Res[T]`, `Ok` or `Err(code)`) with `*_res_or` / `*_res_code` helpers; callbacks are closures. Tests import at `$lang: 9`.
