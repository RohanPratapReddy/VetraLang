# std-driver-library: coverage by `std/systems/src/driver`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | bit fields, register access types, MMIO bounds, PCI BDF and BAR decoding, DMA mask and ring arithmetic, ISR vector |
| export manifest | done | symbol names and kinds in `surface` |
| stubs | blocked | every class method (bus access, DMA, IRQ registration, USB): 165 stubs answering `ERR_DRIVER_NOT_SUPPORTED`; needs hardware, ring 0, the OS, floats, generics or handles |

Later (rigorous): known answer corpora against the C or Linux reference values for every pure function, boundary and wrap cases, every error code, every transition of the machine, and the stubs replaced as the compiler gains the missing rungs.
