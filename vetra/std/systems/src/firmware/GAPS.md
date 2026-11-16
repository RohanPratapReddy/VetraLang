# std-firmware-library: coverage by `std/systems/src/firmware`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | ACPI checksum and header checks, FourCC, memory regions, sleep rules, PM1 control, watchdog and frequency arithmetic, digest lengths |
| export manifest | done | symbol names and kinds in `surface` |
| model | subset | `model` part (language level nine): e820, multiboot, ACPI, MADT and SMBIOS parsers over byte images, memory map normalize, watchdog, power policy, PCR bank, UEFI variable store; 24 stubs replaced by in-memory models using generics, Result style enums, closures and float64 |
| stubs | blocked | 41 stubs remain in `surface` (real hardware, OS, network or JIT only), answering the registered not-supported code |

Later (rigorous): known answer corpora against the C or Linux reference values for every pure function, boundary and wrap cases, every error code, every transition of the machine, and the stubs replaced as the compiler gains the missing rungs.
