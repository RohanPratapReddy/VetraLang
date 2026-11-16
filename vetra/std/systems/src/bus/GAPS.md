# std-bus-library: coverage by `std/systems/src/bus`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | address rules, SMBus PEC, SPI mode and divisor, UART divisor and baud error, CAN DLC, id and bit timing |
| export manifest | done | symbol names and kinds in `surface` |
| model | subset | `model` part (language level nine): I2C register devices, SPI with device closures, UART ring, CAN filters and error state, GPIO with edge callbacks, PWM with float64 duty; 54 stubs replaced by in-memory models using generics, Result style enums, closures, float64 and poll futures |
| stubs | blocked | 41 stubs remain in `surface` (real hardware, OS, network or JIT only), answering the registered not-supported code |

Later (rigorous): known answer corpora against the C or Linux reference values for every pure function, boundary and wrap cases, every error code, every transition of the machine, and the stubs replaced as the compiler gains the missing rungs.
