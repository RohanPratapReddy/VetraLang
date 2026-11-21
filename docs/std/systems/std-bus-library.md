# UNIVERSAL PERIPHERAL INTERCONNECTS & SERIAL BUSES LIBRARY ($std::bus)

- **NOTE**: This specification defines the complete Universal Peripheral Interconnects & Serial Buses Library (`$std::bus`, aliased as `$std::sys::bus`). It provides hardware peripheral controllers for I2C/SMBus/I3C, SPI full-duplex and Quad-SPI transfers, UART asynchronous serial frames (RS-232/RS-485), CAN Bus automotive/robotics frames (classic + CAN-FD), edge-triggered GPIO pin controls, PWM, and I2S/TDM audio, serving as the physical DMA transport layer for [`$std::signals`](../math/std-signals-library.md) (`$std::signals::converters` ADC capture & DAC playback streams).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (execution model)**: Vetra is Hyper-Async. Every operation that waits on the wire (a transfer, a frame, an edge, a DMA half-buffer, a bus recovery) is `ASYNC`: it returns `$handle[Result[T, BusError]]` and completes via `$intr`/`$intr_cycle` (controller transfer-complete / FIFO / error IRQs on bare metal; `io_uring`/`epoll` readiness on Linux `/dev/i2c-N`, `/dev/spidevN.M`, `/dev/ttyS*`, SocketCAN and `gpiochipN`; overlapped I/O on Windows), so no OS thread blocks. The first-round blocking spelling (`-> Result[T, string]`) survives only as a *synchronous shim* named `blocking()` on each controller (`i2c.blocking().transfer(...)`), legal only in the `$baremetal`/`$bootstrap` profiles and in tests.

> **PENDING CONVENTION (R2-G2-02)**: the `blocking()` synchronous-shim accessor is a proposal; conventions define no spelling for a profile-gated blocking view of an `ASYNC` API. Register-level accessors that finish in one bus cycle (`GpioPin::read/set_high/set_low/toggle`, `GpioPort::read_all/write_masked`, status getters) are non-blocking `COMPUTE`-class MMIO operations and carry no handle. The **only** `SYNC-GATE`s are the ISR top-half acknowledge (IRQ ack + timestamp capture in `attach_interrupt` callbacks), the atomic `__pipeline__` slot commit of the lock-free RX rings, and the constant-time zeroization of buffers tagged secret (e.g. SPI-attached secure-element transfers). Section 1.1 lists the class of every API group. Every `string` error payload of the first round is the `Display` rendering of a `BusError` (Section 8.1).

## Table of contents
1. Architecture, sub-namespace layout & execution classes
2. I2C / SMBus / I3C
3. SPI and Quad-SPI
4. UART (RS-232 / RS-485)
5. CAN / CAN-FD
6. GPIO and PWM
7. I2S / TDM digital audio bus
8. Typed error model (`BusError`)
9. Formal state machine: bus transaction lifecycle (`$stmac`)
10. Unified `$export` manifest
11. Ownership, thread-safety & complexity
12. Cross-language mapping & migration tables
13. Performance & platform notes
14. Testing & benchmark guidance
15. Worked examples
16. Addendum `$export`

---

# 1. ARCHITECTURE, SUB-NAMESPACE LAYOUT & EXECUTION CLASSES

`$std::bus` provides unified hardware interfaces to physical wire interconnects:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::bus::i2c`**  | I2C / SMBus master/slave transactions, clock stretching, 7-bit/10-bit addressing, I3C dynamic addressing | Hardware I2C Controller BARs (device MMIO); transfer buffers `$tier2_dram` |
| **`$std::bus::spi`**  | SPI full-duplex synchronous streaming, CPOL/CPHA modes 0-3, chip select pins, Quad-SPI/OctoSPI command phases | Hardware SPI Controller BARs; DMA buffers coherent `$tier2_dram` |
| **`$std::bus::uart`** | UART serial framing (8N1/7E1), baud rate clock divisors, FIFO queues, RTS/CTS flow, RS-485 driver-enable | Hardware UART Controller FIFO; RX ring `$tier2_dram` |
| **`$std::bus::can`**  | CAN Bus 2.0A/B and CAN-FD frames, arbitration IDs, acceptance filters, error frame detection | Hardware CAN Controller (message RAM) |
| **`$std::bus::gpio`** | GPIO pin direction, pull-up/down resistors, edge-triggered interrupt handlers, PWM | Hardware GPIO Register Bank |
| **`$std::bus::i2s`**  | I2S / TDM / PDM frame streams over DMA ping-pong circular buffers | DMA descriptors in `$tier0_cache`-adjacent SRAM (device); sample rings `$tier2_dram` |

On bare-metal targets controller BARs map through [`std-driver-library.md`](std-driver-library.md) `MmioRegion`; the buffer tiers named above are the host/runtime `$vmem` tiers of the *software* buffers, never the device MMIO window (which is uncached device memory and outside `$vmem`).

- **Interrupt & Fault Bridge**: Edge-triggered GPIO IRQs (`TriggerMode::EdgeRising`/`EdgeFalling`), UART RX/TX FIFO IRQs, SPI/I2C transfer-complete IRQs, and CAN error-frame interrupts bind cleanly to `CustomInterruptBuilder`, `$@ InterruptHandler`, `SharedIrqChain`, `ThreadedIrqWorker`, and `HardwareIrqFault` in [`$std::interrupts`](std-interrupts-library.md).

## 1.1 Execution class of every API group

| API group | Class | Notes |
| :--- | :--- | :--- |
| `open`, `transfer`, `transfer_chain`, `read_*`, `write_*`, `smbus_transfer`, `scan_bus`, `recover_bus`, `send_frame`, `receive_frame*`, `wait_for_edge`, `read_dma_frame`, `write_dma_frame`, `flush_tx`, `send_break` | `ASYNC` | `$handle[Result[T, BusError]]`; completion by transfer-complete / FIFO / error IRQ (`$intr`) or `$intr_cycle` poll on controllers without an IRQ line |
| `set_clock_speed`, `set_config`, `set_baud_rate`, `set_filters`, `set_bit_order`, `set_loopback`, `set_drive`, `set_debounce` | `ASYNC` for controller reconfiguration that must wait for the bus to idle; each returns `$handle[Result[void, BusError]]` | rejected with `ERR_BUS_BUS_BUSY` if a transfer is in flight |
| `GpioPin::read/set_high/set_low/toggle/write`, `GpioPort::read_all/write_masked`, `UartChannel::line_status/bytes_available`, `CanBusController::statistics/error_state` | `COMPUTE` (MMIO, wait-free, one bus cycle) | no handle; never blocks |
| `uart_baud_divisor`, `uart_baud_error_percent`, `i2c_timing_for`, `can_bit_timing`, `spi_divisor_for` | `COMPUTE` | pure arithmetic |
| ISR top-half of `attach_interrupt` callbacks, RX ring slot commit | `SYNC-GATE` | ISR ack + atomic slot commit; must be allocation-free and <= 1 us |
| zeroization of secret-tagged transfer buffers | `SYNC-GATE` (constant-time) | after secure-element / key-material transfers |

---

# 2. I2C / SMBus / I3C

## 2.1 I2C bus controller

```vetra
$struct: I2cTransaction {
    u16 target_address;         # 7-bit or 10-bit slave address
    bool is_read;
    $buf[u8] write_buffer;
    u32 read_length;
    bool repeated_start;
}

$enum: I2cSpeedMode { Standard100k, Fast400k, FastPlus1M, HighSpeed3M4, UltraFast5M }

$struct: I2cBusTiming {
    u32 clock_speed_hz;
    u32 stretch_timeout_us;     # default 25_000 (SMBus 25 ms)
    u32 transaction_timeout_ms; # default 100
    u8  scl_glitch_filter_ns;
    u8  retries_on_arbitration_loss; # default 3
    u32 rise_time_ns <- 300u32; # tr, drives the SCL high/low split (Standard 1000, Fast 300, Fast+ 120 ns max)
    u32 fall_time_ns <- 300u32;
}

$class: "I2cController" {
    $field: u32 bus_index;
    $field: u32 clock_speed_hz; # e.g. 100_000 (standard), 400_000 (fast), 1_000_000 (fast-plus)

    $fn:"open"(u32 bus_idx, u32 speed_hz) -> $handle[Result[I2cController, BusError]];
    $fn:"open_with_timing"(u32 bus_idx, I2cBusTiming timing) -> $handle[Result[I2cController, BusError]];
    $fn:"transfer"(I2cTransaction transaction) -> $handle[Result[$buf[u8], BusError]];
    $fn:"transfer_chain"($list[I2cTransaction] chain) -> $handle[Result[$list[$buf[u8]], BusError]];     # combined transfer, repeated START between elements (atomic on the wire)
    $fn:"read_register"(u16 dev_addr, u8 reg_addr) -> $handle[Result[u8, BusError]];
    $fn:"write_register"(u16 dev_addr, u8 reg_addr, u8 value) -> $handle[Result[void, BusError]];
    $fn:"read_register_block"(u16 dev_addr, u8 reg_addr, u32 length) -> $handle[Result[$buf[u8], BusError]];
    $fn:"write_register_block"(u16 dev_addr, u8 reg_addr, &$buf[u8] data) -> $handle[Result[void, BusError]];
    $fn:"read_register16"(u16 dev_addr, u16 reg_addr, u32 length) -> $handle[Result[$buf[u8], BusError]];    # two-byte (big-endian) register pointer, e.g. EEPROMs 24LC256
    $fn:"smbus_transfer"(u16 dev_addr, SmbusProtocol protocol, u8 command, &mut $buf[u8] data, bool use_pec) -> $handle[Result[u32, BusError]];
    $fn:"scan_bus"(bool use_quick_command) -> $handle[Result[$list[u16], BusError]];        # probes 0x08..=0x77, returns responding addresses
    $fn:"recover_bus"() -> $handle[Result[void, BusError]];                                     # 9 SCL pulses + STOP to free a stuck slave
    $fn:"set_clock_speed"(u32 speed_hz) -> $handle[Result[void, BusError]];
    $fn:"close"() -> void;
}
```

The first-round `I2cControllerExt` split class is **merged** into `I2cController` (all its methods are listed above); the name `I2cControllerExt` no longer exists.

| Item | Contract |
| :--- | :--- |
| **Valid 7-bit range** | `0x08..=0x77`. `0x00-0x07` and `0x78-0x7F` are reserved (general call, CBUS, 10-bit prefix `11110xx`, device-ID); using them returns `ERR_BUS_INVALID_ADDRESS` unless `allow_reserved <- true`. |
| **10-bit addressing** | `target_address > 0x7F` selects the two-byte `11110xx0` + low-byte form automatically. |
| **Ownership** | `I2cController` owns the controller BAR mapping; `$buf[u8]` returned from `transfer` is owned by the caller. Dropping the controller releases the bus (`close` is idempotent). |
| **Thread-safety** | One `I2cController` serializes transactions internally with an async bus mutex (a queued `$handle` per caller, FIFO fair); concurrent `transfer` from many routines is safe but fully serialized. A repeated-start sequence must be issued as **one** `I2cTransaction` list through `transfer_chain` to remain atomic. |
| **Complexity** | `O(n)` in bytes transferred; wall-time ~ `(9 * n) / clock_speed_hz` seconds for `n` payload bytes plus addressing. |
| **SCL timing** | For `Fast400k`: `tLOW >= 1.3 us`, `tHIGH >= 0.6 us`; the controller divisor rounds **up** (slower than requested, never faster) and the achieved rate is readable as `clock_speed_hz`. |

**Edge cases**: a zero-length `write_buffer` with `is_read == false` is an SMBus *Quick Command* (address-only probe). `read_length == 0 && is_read == true` returns `ERR_BUS_INVALID_CONFIG`. `read_register` on a 16-bit-register device must use `read_register16`. `scan_bus` with `use_quick_command <- true` can corrupt write-only/EEPROM write-cycle devices; the default `false` uses a 1-byte read probe (as recommended by the SMBus specification), and addresses `0x30-0x37`, `0x50-0x5F` (EEPROM/SPD) are probed with read-byte only. A NACK on the address phase is `ERR_BUS_NO_DEVICE`; NACK on a later data byte is `ERR_BUS_NACK_ON_DATA`; both leave the bus in `STOP` state (the controller always issues STOP after an error).

## 2.2 SMBus / PMBus protocol helpers

```vetra
$enum: SmbusProtocol {
    QuickCommand, SendByte, ReceiveByte, WriteByteData, ReadByteData, WriteWordData, ReadWordData,
    ProcessCall, BlockWrite, BlockRead, BlockProcessCall, HostNotify, I2cBlockRead, I2cBlockWrite
}

$struct: SmbusAlert { u16 address; u8 data_low; u8 data_high; u64 timestamp_ns; }

$fn:"smbus_pec"(&$buf[u8] bytes) -> u8;         # CRC-8 poly 0x07, init 0x00 over address+R/W+command+data (COMPUTE)
```

Block transfers carry a length byte (1..32); `I2cBlockRead`/`I2cBlockWrite` are the Linux/SMBus-2.0 raw variants without the length byte constraint. PEC (`use_pec == true`) appends/checks the CRC-8; a mismatch is `ERR_BUS_CRC`. Host Notify (slave-initiated, address `0x08`) is delivered through `$chan[SmbusAlert]` when `enable_host_notify` is set; SMBus Alert (ARA, address `0x0C`) is resolved with `alert_response_address()`.

## 2.3 I3C (MIPI I3C Basic v1.1)

```vetra
$struct: I3cDevice { u64 provisioned_id; u8 bcr; u8 dcr; u8 dynamic_address; Option[u16] static_address; }
$enum: I3cCcc { Enec, Disec, Entas0, Rstdaa, Setdasa, Setnewda, Setmwl, Setmrl, Getpid, Getbcr, Getdcr, Getstatus, Getmxds, Entdaa, Setaasa }

$class: "I3cController" {
    $fn:"open"(u32 bus_idx, u32 sdr_hz <- 12_500_000u32) -> $handle[Result[I3cController, BusError]];
    $fn:"enter_dynamic_address_assignment"() -> $handle[Result[$list[I3cDevice], BusError]];           # ENTDAA: arbitrates on 48-bit PID + BCR + DCR
    $fn:"ccc_broadcast"(I3cCcc cmd, &$buf[u8] payload) -> $handle[Result[void, BusError]];
    $fn:"ccc_direct"(u8 dyn_addr, I3cCcc cmd, &mut $buf[u8] data) -> $handle[Result[void, BusError]];
    $fn:"private_transfer"(u8 dyn_addr, &$buf[u8] tx, &mut $buf[u8] rx) -> $handle[Result[u32, BusError]];
    $fn:"enable_ibi"(u8 dyn_addr) -> $handle[Result[$chan[I3cIbi], BusError]];                        # in-band interrupts
    $fn:"hot_join"(bool enable) -> $handle[Result[void, BusError]];
}
$struct: I3cIbi { u8 dyn_addr; $buf[u8] mandatory_byte_and_payload; u64 timestamp_ns; }
```

I3C runs push-pull SDR up to 12.5 MHz (12.5 Mbit/s raw) and is backward compatible with legacy I2C devices on the same wires (legacy devices must be 50 ns spike-filtered and are addressed only in open-drain phases). `ENTDAA` assigns 7-bit dynamic addresses by arbitrating on the 64-bit `PID/BCR/DCR` word (lower value wins); a duplicate Provisioned ID returns `ERR_BUS_SLAVE_ADDR_COLLISION`. IBI payloads are bounded (default 16 bytes); an IBI burst larger than the `$chan` capacity increments the drop counter and returns `ERR_BUS_IBI_OVERFLOW` on the next call.

---

# 3. SPI AND QUAD-SPI

## 3.1 SPI synchronous streaming

```vetra
$enum: SpiMode {
    Mode0, # CPOL=0, CPHA=0
    Mode1, # CPOL=0, CPHA=1
    Mode2, # CPOL=1, CPHA=0
    Mode3  # CPOL=1, CPHA=1
}

$enum: SpiBitOrder { MsbFirst, LsbFirst }

$struct: SpiConfig {
    u32 max_speed_hz;
    SpiMode mode;
    u8 bits_per_word;
    bool cs_active_high;
    SpiBitOrder bit_order <- SpiBitOrder::MsbFirst;
    u32 cs_setup_ns <- 0u32;    # CS-to-first-clock
    u32 cs_hold_ns <- 0u32;     # last-clock-to-CS-release
    u8 tx_fill <- 0x00u8;       # byte clocked out for read-only transfers
}

$struct: SpiTransferSegment {
    &$buf[u8] tx;           # may be empty -> clocks out tx_fill
    &mut $buf[u8] rx;       # may be empty -> received bytes discarded
    u32 delay_after_us;     # CS held low during this inter-segment delay
    bool cs_change;         # deassert CS after this segment
    u32 speed_override_hz;  # 0 = use SpiConfig.max_speed_hz
}

$class: "SpiBus" {
    $field: u32 effective_speed_hz;

    $fn:"open"(u32 bus_idx, u32 cs_pin, SpiConfig config) -> $handle[Result[SpiBus, BusError]];
    $fn:"transfer_full_duplex"(&$buf[u8] tx_buf, &mut $buf[u8] rx_buf) -> $handle[Result[u32, BusError]];
    $fn:"transfer_segments"($list[SpiTransferSegment] segments) -> $handle[Result[u32, BusError]];
    $fn:"write_only"(&$buf[u8] tx) -> $handle[Result[u32, BusError]];
    $fn:"read_only"(&mut $buf[u8] rx, u8 tx_fill) -> $handle[Result[u32, BusError]];
    $fn:"transfer_dma"(&$buf[u8] tx, &mut $buf[u8] rx) -> $handle[Result[u32, BusError]];       # tx.len() == rx.len(), buffers must be DMA-coherent
    $fn:"set_config"(SpiConfig config) -> $handle[Result[void, BusError]];
    $fn:"set_bit_order"(SpiBitOrder order) -> $handle[Result[void, BusError]];
    $fn:"hold_cs"(bool hold) -> void;     # manual chip-select for protocols spanning several calls
    $fn:"close"() -> void;
}
```

| Item | Contract |
| :--- | :--- |
| **Length rule** | `transfer_full_duplex` requires `tx_buf.len() == rx_buf.len()`; mismatch returns `ERR_BUS_INVALID_CONFIG`. |
| **Mode switching** | Changing `SpiMode` between transfers re-programs CPOL/CPHA before CS asserts; changing it while CS is held (`hold_cs(true)`) returns `ERR_BUS_WRONG_MODE`. |
| **Speed** | Requests above controller capability are clamped down to the nearest supported divisor; the effective rate is readable from `SpiBus.effective_speed_hz`. |
| **Thread-safety** | `SpiBus` is `!Sync`; share through an async `$mutex` or route all transfers via one `$routine` owner. Multiple `SpiBus` handles on the same controller with different CS pins arbitrate through the controller lock (FIFO). |
| **CS conflicts** | Two handles claiming the same `(bus, cs_pin)` fail with `ERR_BUS_CS_CONFLICT`. |
| **Word size** | `bits_per_word` 4..32; for > 8 the buffer is little-endian packed in `u16`/`u32` words with `rx.len()` a multiple of the word byte width. |

`SpiBusExt` of the first round is merged into `SpiBus`; the split name no longer exists.

## 3.2 Quad-SPI / OctoSPI (NOR flash, PSRAM)

```vetra
$enum: QspiLines { One, Two, Four, Eight }

$struct: QspiCommand {
    u8 opcode;  QspiLines opcode_lines;
    Option[u32] address;  u8 address_bytes <- 3u8;  QspiLines address_lines;
    u8 dummy_cycles <- 0u8;
    QspiLines data_lines;
    bool ddr <- false;          # double-data-rate (DTR) transfer
}

$class: "QspiBus" {
    $fn:"open"(u32 bus_idx, u32 cs_pin, u32 max_speed_hz) -> $handle[Result[QspiBus, BusError]];
    $fn:"command"(&QspiCommand cmd, &$buf[u8] tx, &mut $buf[u8] rx) -> $handle[Result[u32, BusError]];
    $fn:"enter_memory_mapped"(&QspiCommand read_cmd) -> $handle[Result[u64, BusError]];               # XIP window base address
    $fn:"exit_memory_mapped"() -> $handle[Result[void, BusError]];
    $fn:"read_jedec_id"() -> $handle[Result[(u8, u16), BusError]];                                      # (manufacturer, device) via opcode 0x9F
}
```

In memory-mapped (XIP) mode CPU loads from the window trigger controller reads; `command()` while XIP is active returns `ERR_BUS_QSPI_XIP_ACTIVE`. `Four`-line modes require the flash's Quad-Enable bit (QE in status register 2 for Winbond, bit 6 in SR1 for Macronix): `enable_quad` helpers are provided in [`std-devtools-firmware-library.md`](../devtools/base/std-devtools-firmware-library.md) flash-algorithm tooling; the library never sets QE implicitly.

---

# 4. UART (RS-232 / RS-485)

```vetra
$enum: UartParity { None, Even, Odd, Mark, Space }

$struct: UartFrameConfig {
    u32 baud_rate;
    u8 data_bits;
    u8 stop_bits;
    bool enable_parity;
    bool hardware_flow_control;
    UartParity parity <- UartParity::None;      # takes precedence over enable_parity when both are set
    bool strict_baud <- false;                  # reject |error| > 2.0 %
    Option[Rs485Config] rs485;                  # half-duplex driver-enable control
}

$struct: Rs485Config { bool de_active_high <- true; u32 de_assert_delay_us <- 0u32; u32 de_deassert_delay_us <- 0u32; bool rx_during_tx <- false; }

$struct: UartLineStatus {
    bool data_ready;
    bool overrun_error;
    bool parity_error;
    bool framing_error;
    bool break_interrupt;
    bool tx_empty;
    bool cts_asserted;
    bool dsr_asserted;
}

$class: "UartChannel" {
    $fn:"open"(string device_path, UartFrameConfig config) -> $handle[Result[UartChannel, BusError]];
    $fn:"write"(&$buf[u8] data) -> $handle[Result[u64, BusError]];
    $fn:"read"(&mut $buf[u8] buffer) -> $handle[Result[u64, BusError]];
    $fn:"read_timeout"(&mut $buf[u8] buffer, u32 timeout_ms) -> $handle[Result[u64, BusError]];
    $fn:"read_exact"(&mut $buf[u8] buffer, u32 timeout_ms) -> $handle[Result[void, BusError]];
    $fn:"read_until"(u8 delimiter, u64 max_len, u32 timeout_ms) -> $handle[Result[$buf[u8], BusError]];
    $fn:"read_stream"(u32 chunk) -> $chan[$buf[u8]];                                     # continuous RX frames, backpressure via channel capacity
    $fn:"flush_tx"() -> $handle[Result[void, BusError]];                                    # completes when the shifter is empty
    $fn:"discard_rx"() -> void;
    $fn:"send_break"(u32 duration_ms) -> $handle[Result[void, BusError]];
    $fn:"set_baud_rate"(u32 baud_rate) -> $handle[Result[void, BusError]];
    $fn:"line_status"() -> UartLineStatus;
    $fn:"set_rts"(bool asserted) -> void;
    $fn:"set_dtr"(bool asserted) -> void;
    $fn:"bytes_available"() -> u32;
    $fn:"split"() -> (UartRx, UartTx);                                                          # full-duplex halves, each Send
    $fn:"close"() -> void;
}

$fn:"uart_baud_divisor"(u32 uart_clock_hz, u32 baud_rate, u8 oversampling) -> Result[u32, BusError];
$fn:"uart_baud_error_percent"(u32 uart_clock_hz, u32 baud_rate, u8 oversampling) -> f32;
```

`UartChannelExt` of the first round is merged into `UartChannel`; the split name no longer exists. **Edge cases**: `uart_baud_error_percent` above `+/-2.0` (the usual 8N1 tolerance budget is ~ +/-3 % end-to-end) logs a warning and `open` returns `ERR_BUS_INVALID_CONFIG` when `strict_baud <- true`. A `write` of an empty buffer is a no-op returning `Ok(0)`. `read` on a non-blocking channel with no data completes immediately with `Ok(0)`, never `ERR_BUS_TIMEOUT`. A line-status error (`parity_error`/`framing_error`/`overrun_error`) discards the offending byte and surfaces `ERR_BUS_PARITY`/`ERR_BUS_FRAMING`/`ERR_BUS_OVERRUN` on the **next** read together with the count of good bytes already delivered (data before the error is never lost). In RS-485 mode the driver asserts DE `de_assert_delay_us` before the first start bit and deasserts it `de_deassert_delay_us` after the **last stop bit leaves the shifter** (TC flag, not TXE), the common source of truncated last bytes. Baud divisor math: `div = round(uart_clock / (oversampling * baud))`, `actual = uart_clock / (oversampling * div)`; oversampling 16 (or 8 on STM32 `OVER8`) is selected to minimise error.

---

# 5. CAN / CAN-FD

```vetra
$struct: CanFrame {
    u32 arbitration_id;
    bool is_extended_id;        # True for 29-bit, False for 11-bit
    bool is_remote_frame;
    u8 data_length;
    $arr[u8, 64] data;          # Up to 64 bytes for CAN-FD
    bool is_fd <- false;        # FD format (EDL bit)
    bool bit_rate_switch <- false;     # BRS: data phase at data_bitrate
    bool error_state_indicator <- false;   # ESI (received frames)
    Option[u64] hw_timestamp_ns;           # controller timestamp when supported
}
```

**CAN-FD DLC to payload size (normative)**:

| CAN-FD DLC | Payload bytes |
| :-: | :-: |
| 0-8 | 0-8 |
| 9 | 12 |
| 10 | 16 |
| 11 | 20 |
| 12 | 24 |
| 13 | 32 |
| 14 | 48 |
| 15 | 64 |

`CanFrame.data_length values that are not valid CAN-FD sizes (e.g. `9`) are rounded **up** to the next valid DLC with zero padding when `auto_pad <- true`, otherwise `send_frame` returns `ERR_BUS_INVALID_CONFIG`.

```vetra
$struct: CanFilter {
    u32 id;
    u32 mask;               # bit set => bit must match
    bool extended;
    bool invert <- false;   # SocketCAN CAN_INV_FILTER
}

$struct: CanBitTiming { u32 bitrate; u16 brp; u8 prop_seg; u8 phase_seg1; u8 phase_seg2; u8 sjw; float32 sample_point; }

$struct: CanStatistics {
    u64 frames_tx;
    u64 frames_rx;
    u32 tx_error_counter;   # TEC
    u32 rx_error_counter;   # REC
    u64 arbitration_lost;
    u64 bus_off_events;
    u64 overruns;
    u64 form_errors;
    u64 ack_errors;
    u64 stuff_errors;
    u64 crc_errors;
}

# classification enum — exempt from @error_band (registry §8.13)
$enum: CanErrorState { ErrorActive, ErrorPassive, BusOff }

$class: "CanBusController" {
    $fn:"open"(string can_interface, u32 bitrate) -> $handle[Result[CanBusController, BusError]];
    $fn:"open_fd"(string can_interface, u32 nominal_bitrate, u32 data_bitrate) -> $handle[Result[CanBusController, BusError]];
    $fn:"open_with_timing"(string can_interface, &CanBitTiming nominal, Option[CanBitTiming] data) -> $handle[Result[CanBusController, BusError]];
    $fn:"send_frame"(CanFrame frame) -> $handle[Result[void, BusError]];
    $fn:"receive_frame"() -> $handle[Result[CanFrame, BusError]];
    $fn:"receive_frame_timeout"(u32 timeout_ms) -> $handle[Result[Option[CanFrame], BusError]];
    $fn:"receive_stream"() -> $chan[CanFrame];
    $fn:"set_filters"($list[CanFilter] filters) -> $handle[Result[void, BusError]];
    $fn:"error_state"() -> CanErrorState;
    $fn:"restart_from_bus_off"() -> $handle[Result[void, BusError]];
    $fn:"statistics"() -> CanStatistics;
    $fn:"set_loopback"(bool enabled) -> $handle[Result[void, BusError]];
    $fn:"set_listen_only"(bool enabled) -> $handle[Result[void, BusError]];
}

$fn:"can_bit_timing"(u32 can_clock_hz, u32 bitrate, float32 target_sample_point) -> Result[CanBitTiming, BusError];   # COMPUTE: brp/seg search, tq = (1 + seg1 + seg2)
```

`CanBusControllerExt` is merged into `CanBusController`; the split name no longer exists. Higher-layer protocols are separate extension points: **ISO-TP (ISO 15765-2)** segmentation (`IsoTpChannel`: single frame / first frame + flow control / consecutive frames, block size and STmin honoured, up to 4095 bytes classic or `2^32-1` extended length) and **J1939** (PGN/SA addressing, address claim) are provided by the automotive profile of [`std-devtools-library.md`](../devtools/base/std-devtools-library.md) and are not part of `$std::bus`.

**Edge cases**: `arbitration_id > 0x7FF` with `is_extended_id == false` returns `ERR_BUS_INVALID_CONFIG`; above `0x1FFF_FFFF` always fails. `send_frame` while `error_state == BusOff` completes immediately with `ERR_BUS_BUS_OFF` (never queues). Automatic bus-off recovery is disabled by default; call `restart_from_bus_off` after the mandated 128 x 11 consecutive recessive bits. TEC/REC rules: `ErrorActive` while TEC and REC <= 127, `ErrorPassive` when either > 127, `BusOff` when TEC > 255. `can_bit_timing` hits the requested sample point (default 87.5 % for >= 500 kbit/s, 75 % below) within 1 % and a bitrate error < 0.5 %; `data_bitrate` requires `nominal_bitrate` and a transceiver delay compensation (TDC) offset for `data_bitrate > 1 Mbit/s`.

---

# 6. GPIO AND PWM

## 6.1 GPIO pins and ports

```vetra
$enum: GpioDirection {
    Input,
    Output,
    AlternateFunction(u32)
}

$enum: GpioPull {
    Floating,
    PullUp,
    PullDown
}

$enum: GpioEdge {
    None,
    Rising,
    Falling,
    Both
}

$enum: GpioDrive { PushPull, OpenDrain, OpenSource }
$enum: GpioLevel { Low, High }
$enum: GpioSpeed { Low2MHz, Medium10MHz, High50MHz, VeryHigh100MHz }

$struct: GpioEvent {
    u32 pin_number;
    GpioEdge edge;
    u64 timestamp_ns;       # monotonic, captured in the ISR top half
}

$class: "GpioPin" {
    $field: u32 pin_number;

    $fn:"configure"(u32 pin_number, GpioDirection direction, GpioPull pull) -> $handle[Result[GpioPin, BusError]];
    $fn:"set_high"() -> void;
    $fn:"set_low"() -> void;
    $fn:"toggle"() -> void;
    $fn:"write"(GpioLevel level) -> void;
    $fn:"read"() -> bool;
    $fn:"set_drive"(GpioDrive drive) -> Result[void, BusError];
    $fn:"set_speed"(GpioSpeed speed) -> Result[void, BusError];
    $fn:"set_debounce"(u32 microseconds) -> Result[void, BusError];
    $fn:"attach_interrupt"(GpioEdge edge, fn() -> void callback) -> Result[void, BusError];          # callback runs in the ISR top half (SYNC-GATE context)
    $fn:"wait_for_edge"(GpioEdge edge, u32 timeout_ms) -> $handle[Result[Option[GpioEvent], BusError]];
    $fn:"edge_stream"(GpioEdge edge) -> $chan[GpioEvent];                                              # preferred over callbacks: bottom half is an ordinary routine
    $fn:"detach_interrupt"() -> void;
    $fn:"release"() -> void;                                                                            # returns pin to Floating input
}

$class: "GpioPort" {
    $fn:"claim"($list[u32] pins, GpioDirection direction) -> Result[GpioPort, BusError];
    $fn:"read_all"() -> u64;                                          # bit i = pins[i]
    $fn:"write_masked"(u64 mask, u64 value) -> void;            # single atomic BSRR-style write
}
```

`GpioPinExt` of the first round is merged into `GpioPin`; the split name no longer exists. **Edge cases**: `attach_interrupt` callbacks run in the **ISR top half** context: they must be allocation-free, non-blocking, and <= 1 us of work; anything heavier must forward to a `$chan` consumed by a `$routine` (see the top-half/bottom-half pattern in [`std-driver-library.md`](std-driver-library.md)); `edge_stream` implements exactly that pattern with a lock-free ring. `AlternateFunction(n)` with `n` outside the SoC mux table returns `ERR_BUS_NOT_SUPPORTED`. Two `configure` calls for one pin return `ERR_BUS_PIN_IN_USE` for the second. Debounce is a hardware filter when available, else a timestamp comparison in the top half (`edge ignored if t - last < debounce_us`). `write_masked` on controllers without a set/reset register (BSRR/`GPSET`/`GPCLR`) falls back to a critical-section read-modify-write and reports `W_BUS_GPIO_NONATOMIC`.

## 6.2 PWM

```vetra
$struct: PwmConfig { u32 frequency_hz; float32 duty_cycle; bool active_high <- true; bool complementary <- false; u32 dead_time_ns <- 0u32; }

$class: "PwmChannel" {
    $fn:"open"(u32 timer_idx, u32 channel, PwmConfig cfg) -> $handle[Result[PwmChannel, BusError]];
    $fn:"set_duty"(float32 duty_cycle) -> Result[void, BusError];               # 0.0..=1.0, glitch-free via the shadow register at the next update event
    $fn:"set_frequency"(u32 hz) -> Result[void, BusError];
    $fn:"enable"() -> void;
    $fn:"disable"() -> void;
    $fn:"max_duty_steps"() -> u32;                                                    # timer ARR + 1: resolution = log2(steps) bits
}
```

A duty cycle outside `[0, 1]` returns `ERR_BUS_PWM_RANGE`; `frequency_hz` is rounded to the nearest `timer_clock / (PSC+1) / (ARR+1)` and the achieved value is reported by `frequency()`.

---

# 7. I2S / TDM DIGITAL AUDIO & MIXED-SIGNAL CONVERTER BUS (`$std::bus::i2s`)

Bridges `$std::bus` directly with `$std::signals::converters` (`AdcModel` / `DacModel`) via DMA ping-pong circular buffers:

```vetra
$enum: I2sFormat { Philips, LeftJustified, RightJustified, PcmShort, PcmLong, Tdm }

$struct: I2sBusConfig {
    u32 sample_rate_hz;
    u8 bits_per_channel;
    u8 channels;
    bool master_clock_out;
    I2sFormat format <- I2sFormat::Philips;
    u32 mclk_multiplier <- 256u32;      # MCLK = mclk_multiplier * fs (128/256/384/512)
    u8 slot_width_bits <- 32u8;         # slot >= bits_per_channel
    bool is_master <- true;
}

$class: "I2sDmaStream" {
    $fn:"open"(u32 port_idx, I2sBusConfig cfg) -> $handle[Result[I2sDmaStream, BusError]];
    $fn:"read_dma_frame"(&mut $buf[i32] pcm_out) -> $handle[Result[u32, BusError]];     # completes on the next DMA half/full-transfer IRQ
    $fn:"write_dma_frame"(&$buf[i32] pcm_in) -> $handle[Result[u32, BusError]];
    $fn:"start"() -> $handle[Result[void, BusError]];
    $fn:"stop"() -> $handle[Result[void, BusError]];
    $fn:"xrun_count"() -> u64;                                                                 # over/underruns
}
```

Latency: the ping-pong half-buffer length `N` samples gives `N / fs` of latency (e.g. 256 samples @ 48 kHz = 5.33 ms). A consumer that falls behind causes `ERR_BUS_OVERRUN` (capture) or `ERR_BUS_UNDERRUN` (playback) and increments `xrun_count`; the stream continues (never stalls the clocks). Samples are left-aligned `i32` regardless of `bits_per_channel` (16/24/32-bit hardware formats are shifted), matching [`std-signals-library.md`](../math/std-signals-library.md) converter buffers.

---

# 8. TYPED ERROR MODEL (`BusError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `BusError` -> `@error_band("E10280..E10329")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 8.1 `BusError`

```vetra
@error_band("E10280..E10329")
$enum: BusError : u16 {
    ERR_BUS_NO_DEVICE            = 10280,   # NACK on address phase (I2C) / no CAN ACK / no responding slave
    ERR_BUS_NACK_ON_DATA         = 10281,   # NACK on a data byte after a successful address phase
    ERR_BUS_ARBITRATION_LOST     = 10282,   # Multi-master arbitration lost (I2C) or CAN arbitration lost to lower ID
    ERR_BUS_CLOCK_STRETCH_TIMEOUT = 10283,  # Slave held SCL low longer than the configured stretch_timeout_us
    ERR_BUS_BUS_BUSY             = 10284,   # SDA/SCL stuck low, bus owned by another master, or reconfiguration during a transfer
    ERR_BUS_TIMEOUT              = 10285,   # Generic transfer deadline exceeded
    ERR_BUS_OVERRUN              = 10286,   # RX FIFO overflow (UART/SPI/I2S) - data lost
    ERR_BUS_UNDERRUN             = 10287,   # TX FIFO empty during a streaming transfer (SPI slave / I2S DMA)
    ERR_BUS_FRAMING              = 10288,   # UART stop-bit missing
    ERR_BUS_PARITY               = 10289,   # UART parity mismatch
    ERR_BUS_BREAK_DETECTED       = 10290,   # UART line held low for longer than one full frame
    ERR_BUS_CRC                  = 10291,   # SMBus PEC / CAN CRC mismatch
    ERR_BUS_BIT_STUFFING         = 10292,   # CAN bit-stuffing rule violated
    ERR_BUS_BUS_OFF              = 10293,   # CAN controller entered bus-off (TEC > 255)
    ERR_BUS_INVALID_ADDRESS      = 10294,   # Reserved or out-of-range I2C address (see 2.1)
    ERR_BUS_INVALID_CONFIG       = 10295,   # Mode/baud/word-size not supported by the controller
    ERR_BUS_BUFFER_TOO_LARGE     = 10296,   # Transfer exceeds controller max transfer length / DMA window
    ERR_BUS_PIN_IN_USE           = 10297,   # GPIO pin already claimed by another owner
    ERR_BUS_PERMISSION_DENIED    = 10298,   # Caller lacks capability for the device node / BAR
    ERR_BUS_NOT_SUPPORTED        = 10299,   # Feature absent on this platform (e.g. CAN-FD on classic CAN)
    ERR_BUS_DEVICE_CLOSED        = 10300,   # Operation after close()
    ERR_BUS_IO(string),                     # 10301: Platform errno / HAL status text preserved verbatim
    ERR_BUS_FORM_ERROR           = 10302,   # CAN form error (fixed-form bit violated)
    ERR_BUS_ACK_ERROR            = 10303,   # CAN ACK slot recessive (transmitter-side; distinct from NO_DEVICE on I2C)
    ERR_BUS_DMA_FAULT            = 10304,   # bus-master DMA/IOMMU fault during a transfer
    ERR_BUS_SLAVE_ADDR_COLLISION = 10305,   # I3C ENTDAA: duplicate Provisioned ID
    ERR_BUS_IBI_OVERFLOW         = 10306,   # I3C in-band-interrupt queue overflow
    ERR_BUS_CS_CONFLICT          = 10307,   # two owners claim one (bus, chip-select)
    ERR_BUS_RS485_COLLISION      = 10308,   # RS-485 TX readback mismatch (another driver active)
    ERR_BUS_LINE_NOISE           = 10309,   # UART noise flag (NF) on majority-vote sampling
    ERR_BUS_WRONG_MODE           = 10310,   # SPI mode change while CS held
    ERR_BUS_QSPI_XIP_ACTIVE      = 10311,   # command issued while memory-mapped (XIP) mode is enabled
    ERR_BUS_DEVICE_REMOVED       = 10312,   # surprise removal / hot-unplug detected (reads return all ones)
    ERR_BUS_PWM_RANGE            = 10313    # duty cycle or frequency outside the timer's range (band keeps 10314..10329 free)
}

$fn:"bus_error_message"(BusError err) -> string;
$fn:"bus_error_is_retryable"(BusError err) -> bool;  # true for ARBITRATION_LOST, BUS_BUSY, TIMEOUT, CLOCK_STRETCH_TIMEOUT, DMA_FAULT
```

Rename table from the first-round names (deprecated aliases kept one release): `ErrNoDevice` -> `ERR_BUS_NO_DEVICE`, `ErrNackOnData` -> `ERR_BUS_NACK_ON_DATA`, `ErrArbitrationLost` -> `ERR_BUS_ARBITRATION_LOST`, `ErrClockStretchTimeout` -> `ERR_BUS_CLOCK_STRETCH_TIMEOUT`, `ErrBusBusy` -> `ERR_BUS_BUS_BUSY`, `ErrTimeout` -> `ERR_BUS_TIMEOUT`, `ErrOverrun` -> `ERR_BUS_OVERRUN`, `ErrUnderrun` -> `ERR_BUS_UNDERRUN`, `ErrFraming` -> `ERR_BUS_FRAMING`, `ErrParity` -> `ERR_BUS_PARITY`, `ErrBreakDetected` -> `ERR_BUS_BREAK_DETECTED`, `ErrCrc` -> `ERR_BUS_CRC`, `ErrBitStuffing` -> `ERR_BUS_BIT_STUFFING`, `ErrBusOff` -> `ERR_BUS_BUS_OFF`, `ErrInvalidAddress` -> `ERR_BUS_INVALID_ADDRESS`, `ErrInvalidConfig` -> `ERR_BUS_INVALID_CONFIG`, `ErrBufferTooLarge` -> `ERR_BUS_BUFFER_TOO_LARGE`, `ErrPinInUse` -> `ERR_BUS_PIN_IN_USE`, `ErrPermissionDenied` -> `ERR_BUS_PERMISSION_DENIED`, `ErrNotSupported` -> `ERR_BUS_NOT_SUPPORTED`, `ErrDeviceClosed` -> `ERR_BUS_DEVICE_CLOSED`, `ErrIo` -> `ERR_BUS_IO`. Registry (§8.12) count: 34 of 50 slots. State-machine misuse of `bus_transaction_lifecycle_fsm` continues to raise the language-level `E4000`-`E4999` family.

---

# 9. FORMAL STATE MACHINE: BUS TRANSACTION LIFECYCLE ($stmac)

The lifecycle of a physical wire transaction is governed by **`bus_transaction_lifecycle_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.
- The machine uses the registered `$model` identifier `finite-state-machines` (the first-round identifier `"hardware-bus"` is not in the model registry of [`state-machines.md`](../../conventions/state-machines.md) section 1.6) and the edge-list transition form (Form E); the first-round guarded-block form (Form G) with free-identifier guards is replaced by named events (`on:`) plus guards over the current state's fields. Per-state `$id/$name/$desc` metadata pseudo-fields are replaced by typed fields.

```vetra
# Definition of individual state structs
$struct: $state_bus_idle {
    u8 id <- 0u8;                  # BUS_IDLE: wire bus in high-impedance state; clock idle; ready for start condition
}

$struct: $state_bus_arbitration {
    u8 id <- 1u8;                  # BUS_ARBITRATION: start bit driven; multi-master arbitration and target addressing active
    u16 target_address;
    bool is_read;
}

$struct: $state_bus_transmitting {
    u8 id <- 2u8;                  # BUS_TRANSMITTING: clock pulses driving serialized payload bits onto physical transmit wire
    u32 bytes_sent;
    u32 bytes_total;
}

$struct: $state_bus_receiving {
    u8 id <- 3u8;                  # BUS_RECEIVING: sampling serialized input bits into hardware FIFO receiver buffer
    u32 bytes_received;
    u32 bytes_expected;
}

$struct: $state_bus_acknowledged {
    u8 id <- 4u8;                  # BUS_ACKNOWLEDGED: ACK/NACK bit confirmed by slave peripheral; transaction verified
    bool ack;
}

$struct: $state_bus_collision_error {
    u8 id <- 5u8;                  # BUS_COLLISION_ERROR: arbitration lost, clock stretch timeout, or bus collision detected
    u16 error_code;                # BusError code (10282, 10283, 10284, ...)
}

$struct: $state_bus_recovering {
    u8 id <- 6u8;                  # BUS_RECOVERING: 9 SCL pulses + STOP (I2C) / bus-off recovery sequence (CAN)
    u8 clock_pulses_sent;
}

# State machine declaration
$stmac: ($name <- "bus_transaction_lifecycle_fsm"; $model <- finite-state-machines) {
    $states: [
        $struct:$state_bus_idle, $struct:$state_bus_arbitration, $struct:$state_bus_transmitting,
        $struct:$state_bus_receiving, $struct:$state_bus_acknowledged, $struct:$state_bus_collision_error,
        $struct:$state_bus_recovering
    ];
    $init: $struct:$state_bus_idle;

    $transition: (from: $state_bus_idle,            to: $state_bus_arbitration,    on: start_condition);
    $transition: (from: $state_bus_arbitration,     to: $state_bus_transmitting,   on: arbitration_won_write, if: $state_bus_arbitration.is_read === false);
    $transition: (from: $state_bus_arbitration,     to: $state_bus_receiving,      on: arbitration_won_read,  if: $state_bus_arbitration.is_read === true);
    $transition: (from: $state_bus_transmitting,    to: $state_bus_acknowledged,   on: ack_received, if: $state_bus_transmitting.bytes_sent === $state_bus_transmitting.bytes_total);
    $transition: (from: $state_bus_receiving,       to: $state_bus_acknowledged,   on: read_complete, if: $state_bus_receiving.bytes_received === $state_bus_receiving.bytes_expected);
    $transition: (from: $state_bus_acknowledged,    to: $state_bus_idle,           on: stop_condition);
    $transition: (from: $state_bus_arbitration,     to: $state_bus_collision_error, on: bus_conflict);
    $transition: (from: $state_bus_transmitting,    to: $state_bus_collision_error, on: nack_on_data);
    $transition: (from: $state_bus_collision_error, to: $state_bus_recovering,     on: begin_recovery);
    $transition: (from: $state_bus_recovering,      to: $state_bus_idle,           on: bus_reset);
    $transition: (from: $state_bus_collision_error, to: $state_bus_idle,           on: bus_reset);
}
```

Events (`start_condition`, `arbitration_won_*`, `ack_received`, `read_complete`, `stop_condition`, `bus_conflict`, `nack_on_data`, `begin_recovery`, `bus_reset`) are raised by the controller driver from its IRQ top half through `trigger bus_transaction_lifecycle_fsm.<event>` (ASYNC; the event enqueue is the SYNC-GATE slot commit). The machine is a **model/trace aid and a test oracle** (`KernelTestHarness`/virtual-bus simulators replay wire events through it to prove no illegal sequence occurs); controller hardware has its own native FSM and the library does not add software latency to the data path.

---

# 10. UNIFIED `$export` MANIFEST

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        I2cController,
        I3cController,
        SpiBus,
        QspiBus,
        UartChannel,
        CanBusController,
        GpioPin,
        GpioPort,
        PwmChannel,
        I2sDmaStream
    };
    $struct: {
        I2cTransaction,
        I2cBusTiming,
        I3cDevice,
        I3cIbi,
        SpiConfig,
        SpiTransferSegment,
        QspiCommand,
        UartFrameConfig,
        Rs485Config,
        UartLineStatus,
        CanFrame,
        CanFilter,
        CanBitTiming,
        CanStatistics,
        GpioEvent,
        PwmConfig,
        I2sBusConfig,
        $state_bus_idle,
        $state_bus_arbitration,
        $state_bus_transmitting,
        $state_bus_receiving,
        $state_bus_acknowledged,
        $state_bus_collision_error,
        $state_bus_recovering
    };
    $enum: {
        SpiMode,
        SpiBitOrder,
        QspiLines,
        I2cSpeedMode,
        I3cCcc,
        UartParity,
        GpioDirection,
        GpioPull,
        GpioEdge,
        GpioDrive,
        GpioLevel,
        GpioSpeed,
        I2sFormat,
        BusError,
        CanErrorState
    };
    $stmac: {
        bus_transaction_lifecycle_fsm
    };
    $fn: { bus_error_message, bus_error_is_retryable, smbus_pec, uart_baud_divisor, uart_baud_error_percent, can_bit_timing }
}
```

---

# 11. OWNERSHIP, THREAD-SAFETY & COMPLEXITY

| Type | Send | Sync | Ownership of hardware | Blocking behavior (execution class) |
| :--- | :-: | :-: | :--- | :--- |
| `I2cController` | yes | yes (internal async mutex) | Exclusive bus-index claim | ASYNC; completes within `transaction_timeout_ms` |
| `I3cController` | yes | yes (internal async mutex) | Exclusive bus claim | ASYNC |
| `SpiBus` | yes | no | Exclusive CS-pin claim, shared controller | ASYNC; `8*n/speed` seconds on the wire |
| `QspiBus` | yes | no | Exclusive flash CS + memory-mapped window | ASYNC |
| `UartChannel` | yes | no (split RX/TX halves via `split()` are individually `Send`) | Exclusive device node | `read` ASYNC (suspends the routine); non-blocking mode completes immediately |
| `CanBusController` | yes | yes (RX queue is MPMC-safe) | Exclusive interface | `receive_frame` ASYNC; `_timeout` variant bounded |
| `GpioPin` | yes | no | Exclusive pin claim | MMIO accessors COMPUTE; `wait_for_edge` ASYNC bounded |
| `GpioPort` | yes | no | Exclusive set of pins | COMPUTE (one atomic write) |
| `PwmChannel` | yes | no | Exclusive timer channel | COMPUTE |
| `I2sDmaStream` | yes | no | Exclusive port + DMA channel | ASYNC until a DMA half-buffer completes |

Memory ownership: every `$buf[u8]` returned by a bus call is a **caller-owned heap buffer** (`$tier2_dram`); `&mut $buf[u8]` parameters are borrowed for the duration of the call only and the borrow-checker (`E2000` family) rejects retaining them across the `$await`. DMA-capable calls (`transfer_dma`, `I2sDmaStream`) additionally require the buffer to be allocated from `$std::driver::dma` coherent memory; non-coherent buffers are bounce-copied (`O(n)` extra) and flagged by the `bus_dma_bounce` profiler counter. Handles in flight keep their buffers pinned (not migratable across `$vmem` tiers) until completion.

---

# 12. CROSS-LANGUAGE MAPPING & MIGRATION TABLES

| Capability | C (POSIX/Linux) | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| I2C transfer | `ioctl(I2C_RDWR)` | none in STL | `smbus2`, `periphery` (3rd party) | `embedded-hal::i2c`, `i2cdev` | none in `java.*` | `I2cController.transfer`, `transfer_chain` |
| SMBus / PMBus | `i2c_smbus_*` (`i2c-dev`) | none | `smbus2` | `i2cdev::smbus` | none | `smbus_transfer`, `smbus_pec` |
| I3C | `i3c` subsystem (Linux 5.0+) | none | none | `embedded-hal` I3C (WIP) | none | `I3cController` |
| SPI transfer | `ioctl(SPI_IOC_MESSAGE)` | none | `spidev` (3rd party) | `embedded-hal::spi` | none | `SpiBus.transfer_segments` |
| Quad-SPI flash | `spi-mem` / `mtd` | none | none | `embedded-storage` + HAL QSPI | none | `QspiBus` |
| UART/serial | `termios` | `boost::asio::serial_port` | `pyserial` (3rd party) | `serialport` crate | `javax.comm` (ext.) / jSerialComm | `UartChannel` |
| RS-485 | `TIOCSRS485` | none | `serial.rs485` | HAL-specific | none | `Rs485Config` |
| CAN | `SocketCAN` | none | `python-can` | `socketcan` crate | none | `CanBusController` |
| ISO-TP / J1939 | `can-isotp`, `can-j1939` kernel | none | `can-isotp` | `isotp-rs` | none | automotive profile (extension) |
| GPIO | `libgpiod` / sysfs (deprecated) | none | `gpiod` | `gpio-cdev` / `embedded-hal::digital` | none | `GpioPin`, `GpioPort` |
| PWM | sysfs `pwm`/`libpwm` | none | `rpi-pwm` | `embedded-hal::pwm` | none | `PwmChannel` |
| I2S/ALSA | `snd_pcm_*` | none | `sounddevice` / `pyalsaaudio` | `cpal` / HAL I2S | `javax.sound` | `I2sDmaStream` |
| Errors | `errno` | `std::error_code` | `OSError` | `embedded_hal::*::Error` kinds | `IOException` | `BusError` |

Vetra ships all of these in the standard library so that a pure-Vetra firmware or Linux user-space service needs no third-party binding.

**Not provided (consciously)**: Linux sysfs GPIO (`/sys/class/gpio`, removed upstream in favour of the character device); bit-banged software I2C/SPI as a library type (use `GpioPort::write_masked` with the timing helpers; a `BitBangI2c` would duplicate controller logic with worse timing - documented as an example in Section 15 instead); USB host/device stacks (separate library); 1-Wire and LIN (not in scope; extension points via `$std::driver`).

---

# 13. PERFORMANCE & PLATFORM NOTES

- **I2C**: at 400 kHz a 2-byte register read costs ~ 70 us on the wire; prefer `read_register_block` (single repeated-start burst) over repeated `read_register` calls to cut per-transaction software overhead (~ 20-50 us per syscall on Linux user space; ~ 1 us on bare-metal firmware). Because transfers are ASYNC, other routines run during the wire time (`9 * n / f` seconds), so an I2C-heavy sensor loop scales with controller count, not core count.
- **SPI**: use `transfer_dma` for payloads above ~ 64 bytes; below that, PIO FIFO transfers are faster than DMA setup. Linux `spidev` caps one transfer at 4096 bytes by default (`bufsiz`); larger transfers are split transparently into `transfer_segments` with `cs_change <- false`.
- **UART**: RX FIFO depth is 16 bytes on classic 16550 and 64-256 on modern SoCs; at 921 600 baud run `read_stream` in a `$routine` pinned with `$std::process::affinity` to avoid FIFO overrun, or enable the DMA ring (`rx_ring_bytes` >= 2 x `baud/10/1000 * max_latency_ms`).
- **CAN**: bus load above ~ 70 % raises worst-case latency of low-priority IDs sharply; use `statistics().arbitration_lost` for monitoring. Classic CAN at 1 Mbit/s: max ~ 8 000-10 000 frames/s (8-byte); CAN-FD with BRS 5 Mbit/s data phase reaches ~ 3x payload throughput.
- **GPIO**: Linux character-device GPIO has ~ 5-20 us toggle latency; bare-metal register writes complete in a single bus cycle; `edge_stream` timestamps come from the hardware event clock (`CLOCK_MONOTONIC` via `gpio-v2` uAPI) so jitter is the scheduler's, not the ISR's.
- **I2S**: choose `N` (half-buffer samples) such that `N/fs` is >= 3x the worst-case routine scheduling latency; typical audio 128-512 samples.
- **Platforms**: Linux uses `/dev/i2c-N`, `/dev/spidevN.M`, `/dev/ttyS*`, SocketCAN and `gpiochipN`; bare-metal targets (see [`std-firmware-library.md`](std-firmware-library.md)) bind straight to controller BARs through [`std-driver-library.md`](std-driver-library.md) `MmioRegion`. Windows supports UART and (via vendor APIs) CAN only; other buses return `ERR_BUS_NOT_SUPPORTED`. x86-64 PCH-integrated SMBus/I2C (Intel i801, AMD PIIX4) are exposed as `I2cController` through the PCI driver path.

---

# 14. TESTING & BENCHMARK GUIDANCE

- Use `$std::devtools::firmware` virtual-peripheral simulators (see [`std-devtools-firmware-library.md`](../devtools/base/std-devtools-firmware-library.md)) to emulate I2C slaves, SPI flash, UART loopback, and CAN buses in CI without hardware.
- Mandatory test matrix: (1) NACK on address, (2) NACK on data byte, (3) arbitration loss with retry, (4) clock-stretch timeout, (5) UART framing/parity/overrun injection, (6) CAN bus-off -> restart, (7) GPIO debounce with a 100 us glitch train, (8) zero-length and maximum-length transfers, (9) I3C ENTDAA with a duplicate PID, (10) QSPI command during XIP, (11) RS-485 DE timing around the last stop bit, (12) I2S xrun accounting.
- Benchmarks must report throughput in bytes/s **and** per-transaction latency (p50/p99) and CPU utilisation; compare loopback (`SpiBus` MOSI<->MISO, `UartChannel` TX<->RX) against vendor-reference numbers.
- State-machine coverage: drive every `$transition` of `bus_transaction_lifecycle_fsm` at least once, including both `$state_bus_collision_error` entries (arbitration and bus conflict) and the `recovering` loop.
- Property tests: `uart_baud_divisor`/`can_bit_timing` against a brute-force enumeration for 1000 random clock/baud pairs; `smbus_pec` against the CRC-8 test vector `check("123456789") = 0xF4`.

```vetra
$test: "bus_uart_baud_and_pec" {
    $var: u32 div <- uart_baud_divisor(84_000_000u32, 115_200u32, 16u8)?;
    assert_eq(div, 46u32);                                                  # 84e6 / (16 * 115200) = 45.57 -> 46
    assert_true(uart_baud_error_percent(84_000_000u32, 115_200u32, 16u8).abs() < 1.0f32);
    assert_eq(smbus_pec(&$buf[u8]::from_str("123456789")), 0xF4u8);
}

$bench: "i2c_read_register_block_loopback" {
    $var: I2cController i2c <- $await I2cController::open(1u32, 400_000u32)?;
    black_box($await i2c.read_register_block(0x48u16, 0x00u8, 16u32)?);
}
```

---

# 15. WORKED EXAMPLES

## 15.1 Reading an I2C temperature sensor

```vetra
at $env:$path::$default <- "std.bus" get { "I2cController", "BusError" }

$async $fn:"poll_ambient_temperature"() -> Result[f32, BusError] {
    $var: I2cController i2c <- $await I2cController::open(1u32, 400_000u32)?;
    # Read the two data bytes from sensor at address 0x48 (LM75-class), registers 0x00/0x01, in one repeated-start burst
    $var: $buf[u8] raw <- $await i2c.read_register_block(0x48u16, 0x00u8, 2u32)?;
    $var: i16 raw_temp <- ((raw[0] as i16) << 8) | (raw[1] as i16);
    $ret Ok(((raw_temp >> 5) as f32) * 0.125);                  # 11-bit, 0.125 C per LSB
}
```

## 15.2 SPI flash JEDEC-ID read with typed errors

```vetra
at $env:$path::$default <- "std.bus" get { "SpiBus", "SpiConfig", "SpiMode", "BusError" }

$async $fn:"read_jedec_id"() -> Result[u32, BusError] {
    $var: SpiConfig cfg <- SpiConfig(max_speed_hz: 10_000_000, mode: SpiMode::Mode0, bits_per_word: 8, cs_active_high: false,
                                     bit_order: SpiBitOrder::MsbFirst, cs_setup_ns: 0u32, cs_hold_ns: 0u32, tx_fill: 0x00u8);
    $var: SpiBus flash <- $await SpiBus::open(0, 0, cfg)?;
    $arr[u8, 4] tx <- [0x9F, 0x00, 0x00, 0x00];
    $arr[u8, 4] rx <- [0, 0, 0, 0];
    $await flash.transfer_full_duplex(&tx, &mut rx)?;
    $ret Ok(((rx[1] as u32) << 16) | ((rx[2] as u32) << 8) | (rx[3] as u32));
}
```

## 15.3 CAN receive loop with bus-off recovery

```vetra
$async $fn:"can_rx_supervisor"(CanBusController can) -> void {
    $var: CanBusController bus <- can;
    $loop {
        $match: $await bus.receive_frame_timeout(100u32) {
            Ok(Some(frame)) => { $std::io::println("rx id=0x{frame.arbitration_id}"); },
            Ok(None) => {},
            Err(BusError::ERR_BUS_BUS_OFF) => { $await bus.restart_from_bus_off(); },
            Err(other) => { $std::io::println("can error: {bus_error_message(other)}"); }
        }
    }
}
```

## 15.4 Interrupt-driven button with debounce, forwarded to a routine

```vetra
$async $fn:"button_task"(u32 pin) -> Result[void, BusError] {
    $var: GpioPin btn <- $await GpioPin::configure(pin, GpioDirection::Input, GpioPull::PullUp)?;
    btn.set_debounce(2000u32)?;                                        # 2 ms hardware/ts debounce
    $var: $chan[GpioEvent] ev <- btn.edge_stream(GpioEdge::Falling);   # ISR top half only timestamps + commits a ring slot
    $loop {
        $var: GpioEvent e <- $await ev.recv();
        $std::io::println("button press at {e.timestamp_ns} ns");
    }
}
```

## 15.5 RS-485 Modbus-RTU request with driver-enable control

```vetra
$async $fn:"modbus_read_holding"(string dev, u8 unit, u16 addr, u16 count) -> Result[$buf[u8], BusError] {
    $var: UartFrameConfig cfg <- UartFrameConfig(baud_rate: 19200u32, data_bits: 8u8, stop_bits: 1u8, enable_parity: true,
                                                 hardware_flow_control: false, parity: UartParity::Even, strict_baud: true,
                                                 rs485: Some(Rs485Config(de_active_high: true, de_assert_delay_us: 100u32,
                                                                         de_deassert_delay_us: 100u32, rx_during_tx: false)));
    $var: UartChannel port <- $await UartChannel::open(dev, cfg)?;
    $var: $buf[u8] req <- modbus_frame(unit, 0x03u8, addr, count);     # includes CRC-16/MODBUS
    $await port.write(&req)?;
    $await port.flush_tx()?;                                           # wait for the last stop bit before DE drops
    $ret $await port.read_until(0u8, 256u64, 200u32);                  # inter-frame silence of 3.5 chars handled by the driver
}
```

---

# 16. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $struct: { SmbusAlert };
    $enum: { SmbusProtocol };
}
```

Merged first-round split classes (`I2cControllerExt`, `SpiBusExt`, `UartChannelExt`, `CanBusControllerExt`, `GpioPinExt`) are **removed** from the export surface; import the primary class instead. The main manifest of Section 10 exports every other public symbol exactly once (`SmbusProtocol` is exported here additively and therefore must not appear in Section 10; it is deliberately listed only in this block).

## Container adapters

Records of this module that cross a process, node or storage boundary are encoded as unified value container values (`docs/conventions/unified-value-container-format.md`, section 15): one sequential struct per record, never an in memory dump. Part `container` of the module; statuses are the `ERR_VALUE_CONTAINER_*` band; seal and encrypt with the crypto facing `seal_value` and `encrypt_value` of `std/crypto/secure_transport` before transfer.

| Functions | Record | Layout |
| :--- | :--- | :--- |
| `bus_container_i2c_transfer_encode` / `_decode` | record `i2c_transfer` | schema text `i2c_transfer`, version 1, then the fields in parameter order |
| `bus_container_spi_transfer_encode` / `_decode` | record `spi_transfer` | schema text `spi_transfer`, version 1, then the fields in parameter order |
| `bus_container_uart_chunk_encode` / `_decode` | record `uart_chunk` | schema text `uart_chunk`, version 1, then the fields in parameter order |
| `bus_container_can_frame_encode` / `_decode` | record `can_frame` | schema text `can_frame`, version 1, then the fields in parameter order |
