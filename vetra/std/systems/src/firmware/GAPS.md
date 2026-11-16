# std-firmware-library: coverage by `std/systems/src/firmware`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | ACPI checksum and header checks, FourCC, memory regions, sleep rules, PM1 control, watchdog and frequency arithmetic, digest lengths |
| export manifest | done | symbol names and kinds in `surface` |
| stubs | blocked | table parsers over live firmware, MSR power, TPM, UEFI runtime calls: 65 stubs answering `ERR_FW_NOT_SUPPORTED`; needs hardware, ring 0, the OS, floats, generics or handles |

Later (rigorous): known answer corpora against the C or Linux reference values for every pure function, boundary and wrap cases, every error code, every transition of the machine, and the stubs replaced as the compiler gains the missing rungs.
