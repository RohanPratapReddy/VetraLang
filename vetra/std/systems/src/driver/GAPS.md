# std-driver-library: coverage by `std/systems/src/driver`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | bit fields, register access types, MMIO bounds, PCI BDF and BAR decoding, DMA mask and ring arithmetic, ISR vector |
| export manifest | done | symbol names and kinds in `surface` |
| model | subset | `model` part (language level nine): MMIO region, register block, driver registry with probe closures, devres, PCI config space, DMA ring and allocator, IOMMU table, interrupt controller, power, ioctl codec, clock; 63 stubs replaced by in-memory models using generics, Result style enums, closures, float64 and poll futures |
| stubs | blocked | 102 stubs remain in `surface` (real hardware, OS, network or JIT only), answering the registered not-supported code |

Later (rigorous): known answer corpora against the C or Linux reference values for every pure function, boundary and wrap cases, every error code, every transition of the machine, and the stubs replaced as the compiler gains the missing rungs.
