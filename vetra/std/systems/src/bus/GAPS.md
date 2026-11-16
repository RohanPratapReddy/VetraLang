# std-bus-library: coverage by `std/systems/src/bus`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | address rules, SMBus PEC, SPI mode and divisor, UART divisor and baud error, CAN DLC, id and bit timing |
| export manifest | done | symbol names and kinds in `surface` |
| stubs | blocked | every controller class method (hardware access, async handles): 95 stubs answering `ERR_BUS_NOT_SUPPORTED`; needs hardware, ring 0, the OS, floats, generics or handles |

Later (rigorous): known answer corpora against the C or Linux reference values for every pure function, boundary and wrap cases, every error code, every transition of the machine, and the stubs replaced as the compiler gains the missing rungs.
