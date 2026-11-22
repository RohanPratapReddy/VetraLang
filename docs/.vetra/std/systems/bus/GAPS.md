# std-bus-library: coverage by `std/systems/bus`

Status values: `done`, `subset`, `blocked`.

| Area | Status | Notes |
| :--- | :--- | :--- |
| error band, messages, classification | done | `errors`; the payload carrying variants are codes only; `ERR_BUS_NOT_SUPPORTED` is answered where a feature is really absent (octal QSPI lines, SMBus host notify from a controller, IBI on a target without the IBI capability, SMBus packet error code on quick and raw block protocols) |
| lifecycle state machine | subset | `fsm`: ids and edges; guard expressions and the `$stmac` form are blocked (compiler) |
| pure logic | subset | address rules, SMBus PEC, SPI mode and divisor, UART divisor and baud error, CAN DLC, id and bit timing |
| export manifest | done | symbol names and kinds in `surface` |
| model | done | `model` part (language level nine): I2C register devices with address pointer, SPI with device closures, bit order and chip select, UART with receive ring, transmit FIFO and shifter, CAN with filters and error state, GPIO with drive modes, event log and debounce, PWM with float64 duty |
| I2C and SMBus (`two_wire`) | done | timing record with the minimum tLOW and tHIGH of each speed class, write-then-read transactions with repeated start, message chains validated before the first byte moves, 16 bit register pointer reads, arbitration loss retries, clock stretch timeout, stuck bus; all fourteen SMBus protocols with packet error code check (write committed only on a matching code, read delivered only on a matching code) |
| I3C (`improved_two_wire`) | subset | ENTDAA arbitration on PID, BCR and DCR with address allocation (reserved and single-bit-error addresses skipped, odd parity byte), broadcast and direct common command codes (ENEC, DISEC, ENTAS, RSTDAA, SETDASA, SETNEWDA, SETMWL, SETMRL, GETMWL, GETMRL, GETPID, GETBCR, GETDCR, GETSTATUS, GETMXDS, SETAASA), private transfers within MWL and MRL, in-band interrupts with mandatory byte, payload and a queue of 8 with overflow, hot-join; not built: HDR modes, group addresses, time control, target reset actions (answered ERR_BUS_NOT_SUPPORTED) |
| SPI (`peripheral_serial`) | done | segment transfers with the Linux chip select rules, clocked reads, DMA transfers with length and alignment checks, least significant bit first order |
| QSPI (`quad_spi`) | subset | command steps against a simulated NOR flash (JEDEC id, status, write enable, reads on 1, 2 and 4 lines with dummy cycle checks, page program with AND semantics and page wrap, sector and chip erase), memory-mapped window with the active-window command lock; octal lines are not built (ERR_BUS_NOT_SUPPORTED) |
| UART (`serial`) | done | timed reads and chunk streams in virtual time with scheduled arrivals, break (frame time threshold), line status register semantics, full duplex halves; the transmit FIFO and shifter make `flush_tx` meaningful (held transmission never completes) |
| CAN and CAN FD (`controller_area`) | done | bit timing registers checked against the controller limits, FD open from two bit rates, FD frames of up to 64 bytes with flags, timed receive, receive streams |
| GPIO (`pin_control`) | done | drive modes and the resulting line level, speed class, debounce filter with glitch rejection, edge wait and edge streams over a scheduled external line, all-or-none port claim |
| I2S (`sound_stream`) | done | ping-pong DMA buffer, start and stop, receive and transmit with overrun and underrun counting |
| host backends (`host`) | subset | real Linux code through `$sys_call`: file and sysfs enumeration, a UART over a terminal or pseudo terminal (termios2, poll, modem lines, break, drain), i2c-dev (I2C_FUNCS, I2C_RDWR, I2C_SMBUS), spidev (SPI_IOC_MESSAGE), GPIO character device uapi version two, SocketCAN raw sockets with FD frames; see the test status below |
| not built, language | blocked | the document returns `$handle[...]` futures, `$chan` streams, `$list`, `Option`, classes and `float32`: the module uses status integers, out parameters, closure sinks for streams, struct handles and permille fixed point; see `docs/std/language-feature-requests.md` (bus section) |
| not built, scope | blocked | 10 bit I2C addresses and `allow_reserved` (addresses above 0x7F answer ERR_BUS_INVALID_ADDRESS), the 5 MHz ultra fast mode (clock above 3.4 MHz is refused), I2C slave and SMBus alert / host notify reception, PWM hardware backends |

Rigorous pass done (tests/stdlib/systems): seeded differential corpora against an independent oracle for every pure function with no hidden state, every error code and band edge against the document, overflow edge cases of the bounds checks (fixed), byte buffer fuzz where the module has slice functions, and mutation_check.sh (run before the sub-modules were added). Small known-answer tests of every sub-module are in `tests/stdlib/systems/bus`; the rigorous pass over them is the final pass.

## Host test status

Run on this host (a KVM guest, no bus controllers): real and checked against independent tools: pseudo terminal data both ways, baud and stop bits against `stty -F`; the real 16550 port `/dev/ttyS0` (frame format 7 data bits, odd parity, 2 stop bits at 19200 baud against `stty -a`, modem line control, drain, break; settings restored); `/dev/i2c-0` (PIIX4 adapter): I2C_FUNCS bits and the adapter name against sysfs, I2C_RDWR answers EOPNOTSUPP because the adapter has no plain I2C function (kernel i2c-dev rule); SocketCAN: the address family works and a missing interface answers ENODEV.
Reported as SKIP with the reason (no device on this host): CAN frame send and receive (no CAN interface; vcan and hardware need kernel modules, which the host rules forbid), spidev transfers (no `/dev/spidev*`), GPIO character device (no `/dev/gpiochip*`). That code is written to the uapi layouts (struct sizes and ioctl numbers from the kernel headers) but was not exercised against a device here.

## Container adapters (part `container`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| adapters i2c_transfer, spi_transfer, uart_chunk, can_frame | done | round trip, truncation, hostile count, wrong schema, every bit flip refused through seal and encryption (test `bus_container`) |
| in memory model structs of the module | not touched | owner decision: the container is not the in memory representation |
| public key signature trailer, compression | not built | belongs to the container module |
