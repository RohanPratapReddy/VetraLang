# std-firmware-library: coverage by `std/systems/firmware`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the band E10260..E10279 is full, nine overflow codes (1 to 9, module namespace) cover host and table failures: FDT invalid, buffer too small, host unavailable, host I/O, not confirmed, TPM response invalid, capsule invalid, no such property, table truncated; payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | ACPI checksum and header checks, FourCC, memory regions, sleep rules, PM1 control, watchdog and frequency arithmetic, digest lengths |
| export manifest | done | symbol names and kinds in `surface` (no function bodies left there) |
| model | subset | `model` part (language level nine): e820, multiboot, ACPI, MADT and SMBIOS walkers over byte images, memory map normalize, watchdog, power policy, PCR bank, UEFI variable store; in-memory models using generics, Result style enums, closures and float64 |
| host file access (`host`) | done | open/read/write/close/getdents/access/pread/pwrite, path building, decimal and hex parsing, little and big endian readers; the only code in the module that calls the kernel |
| ACPI (`acpi`) | done | RSDP v1/v2, RSDT/XSDT entries, packed table sets (64), FADT PM1a control (block and extended generic address), HPET, MCFG, SRAT (CPU, memory, x2APIC affinity), SLIT, DMAR DRHD units, `_S5_` sleep type from AML, loader of `/sys/firmware/acpi/tables` (FACS has no checksum and is indexed without one) |
| SMBIOS (`smbios`) | done | 32 and 64 bit entry points with both checksums, structure walker with string sets, BIOS, system, memory device and processor records, loader of `/sys/firmware/dmi/tables` |
| device tree (`fdt`) | done | header checks, path lookup (with and without unit address), properties, typed readers, compatible list, reg with parent cell counts, memory reservations, loader of `/sys/firmware/fdt` |
| UEFI (`uefi`) | subset | efivarfs get/set/enumerate, GUID layout, secure boot state, EFI_TIME conversion and layout, capsule header rules and capsule loader write, reset (token guarded), memory map handover, runtime map files, Linux x86 setup header. Not built: see below |
| TPM (`tpm`) | subset | TPM 2.0 GetRandom, PCR_Read, PCR_Extend (one bank and all banks), Quote marshalling; response parsers; device channel; sysfs probe and info; crypto agile and old format event log. Not built: see below |
| power (`power`) | done | package thermal zone, turbo, HWP request (MSR 0x774), CPPC capabilities, power limit, C states, watchdog description, panic dump request (token guarded), reset (token guarded), early log ring |

## What was verified against what

- SMBIOS and ACPI: `tests/stdlib/systems/host_oracle/run.sh` runs the parsers on this host and compares with `dmidecode -s ...` (BIOS and system strings, processor and memory device counts, version) and with `od` over the raw table files (table count, FADT PM1a control block, HPET base): 12 of 12 agree. `firmware_smbios` embeds the bytes of a real SMBIOS 2.8 machine and the values dmidecode printed for them.
- Device tree: no `dtc` on the build host, so the blob of `firmware_fdt` is written byte by byte by a shell script that does not share code with the parser; the expected values are hand derived.
- TPM: the GetRandom, PCR_Read and PCR_Extend command strings are the ones every TPM 2.0 tool prints; a forked process plays the TPM over a socket pair for the device channel.
- The host has no UEFI (`/sys/firmware/efi` absent), no TPM, no device tree, no cpuidle, no thermal package zone, no RAPL and no watchdog; every one of those paths runs against a fake directory tree the test builds (a regular file stands in for the MSR device, the capsule loader and the SysRq trigger). Real hardware behaviour of those facilities is therefore not exercised here; the host oracle SKIPs report absent tables on hosts without them.

## Not built (exact reasons)

- `fsm` guard expressions and the `$stmac` form: compiler feature (see `docs/std/language-feature-requests.md`).
- UEFI `QueryCapsuleCapabilities`: Linux offers no runtime services passthrough; `uefi_runtime_services_query_capsule_capabilities` answers what the capsule header demands (reset, persist, populate) and nothing about the firmware's maximum capsule size or reset type. `GetTime` returns the kernel wall clock in the EFI_TIME layout, not the firmware's own clock. Time based authenticated variable writes and append writes are not built (the attribute bits are validated, the payload is written as given).
- TPM: only the password session is marshalled; HMAC and policy sessions, parameter encryption, key creation and quote signature verification are not built; response parsing does not decode the signature bytes (the algorithm id is returned). The event log is parsed, not replayed against PCR values (that needs a digest primitive wired in). TPM 1.2 is not covered.
- ACPI: no AML interpreter; `_S5_` is found by the byte pattern the specification examples use (NameOp or root prefix, then package of byte prefix, zero or one values). Other AML objects are not evaluated.
- Real reboot and panic dump calls (`reboot(2)`, SysRq `c`) exist and refuse without their confirmation token; the guarded calls themselves are never made by the tests.

Rigorous pass done (tests/stdlib/systems): seeded differential corpora against an independent oracle for every pure function with no hidden state, every error code and band edge against the document, overflow edge cases of the bounds checks (fixed), byte buffer fuzz where the module has slice functions, and mutation_check.sh. The new sub-modules have small known answer and hostile input suites (`firmware_acpi` 55, `firmware_smbios` 32, `firmware_fdt` 40, `firmware_uefi` 67, `firmware_tpm` 67, `firmware_power` 50 checks); a rigorous differential and mutation pass over them is still to do.
