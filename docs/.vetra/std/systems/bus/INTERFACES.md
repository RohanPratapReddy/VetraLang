# bus: interfaces and conventions

Facade `../bus.vtra`, parts `errors`, `fsm`, `logic`, `model`, `surface`, `container` and the sub-modules `two_wire`, `serial`, `controller_area`, `pin_control`, `peripheral_serial`, `improved_two_wire`, `quad_spi`, `sound_stream`, `host` in this folder. Import `$import: $stdlib::bus;` (compile with `--root stdlib=<vetra>/std/systems`). Specification: `docs/std/systems/std-bus-library.md`. Covers I2C, SMBus, I3C, SPI, QSPI, UART, CAN, GPIO, PWM, I2S controllers. The protocol layers run on simulated devices (model); the `host` sub-module is the Linux backend through `$sys_call`.

| Final spelling in the document | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, busError]` | `int64` status, 0 success, else the registered band code (`ERR_*` constants in `errors`); counts and lengths come back in out parameters; host functions answer a count or the negated errno | generics and payload enums |
| classes with methods | `<class_snake>_<method>(&State, ...)` over a state struct by reference | classes and handles |
| `$handle[...]` async calls | synchronous calls; waiting is virtual time (`now_us`) in the models and poll or blocking calls in `host` | async rung |
| `$chan[T]` streams | `*_read_stream`, `*_receive_stream`, `*_edge_stream`: a closure sink gets every item and answers nonzero to close; the stream ends after an idle time | channels |
| `$list`, `Option` | parallel slices (`addrs`, `is_read`, `lens`, `data`), out parameters | collections |
| `$stmac` machine | state and event id constants and `bus_fsm_next(state, event)`, 255 for no transition; guards are the caller's | state machine support |
| floating point values | permille or hertz integers (sample point, rates); PWM duty stays float64 | float32 |

Manifest: `*_symbol_name(i)` and `*_symbol_kind(i)` list the 51 exported symbols of the document.

Model part (`model`, level nine): state structs `I2cBus`, `SpiBus`, `UartCh`, `CanCtl`, `GpioPort`, `PwmCh`; fallible calls return the module result enum (`BusRes[T]`, `Ok` or `Err(code)`) with `bus_res_or` / `bus_res_code` helpers; callbacks are closures. Tests import at `$lang: 9`. Hooks of the simulated hardware are named `*_sim_*` (`i2c_sim_attach`, `i2c_sim_lose_arbitration`, `uart_sim_hold_tx`, `uart_sim_inject_at`, `can_sim_inject_at`, `gpio_sim_drive`, `gpio_sim_schedule`, `i3c_sim_attach`, `i3c_sim_raise_ibi`, `i2s_sim_receive`, `i2s_sim_transmit`).

Sub-modules (each a folder with `vpi.vtra`): `two_wire` (`transfer`, `smbus`), `improved_two_wire` (`controller`, `ccc`, `interrupts`; state `I3cCtl`), `peripheral_serial` (`segments`), `quad_spi` (`flash`; state `QspiBus`), `serial` (`receive`, `halves`; `UartRx`, `UartTx`), `controller_area` (`timing`, `frames`), `pin_control` (`config`, `edges`), `sound_stream` (`dma`; state `I2sStream`), `host` (`files`, `uart_tty`, `two_wire_dev`, `spi_dev`, `gpio_dev`, `can_socket`; every function `bus_host_*`).

## Container adapters

Part `container` (`bus_container_<record>_encode(lim, fields..., body, dst, start, &end)` and `_decode(lim, buf, start, &fields..., &end)`; binary and text fields take a slice and return `<field>_len`). `body` is the caller's scratch buffer. Records: i2c_transfer, spi_transfer, uart_chunk, can_frame. First two children: schema name (text) and version (uint 1).
