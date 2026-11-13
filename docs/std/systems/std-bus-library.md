# UNIVERSAL PERIPHERAL INTERCONNECTS & SERIAL BUSES LIBRARY ($std::bus)

- **NOTE**: This specification defines the complete Universal Peripheral Interconnects & Serial Buses Library (`$std::bus`, aliased as `$std::sys::bus`). It provides hardware peripheral controllers for I2C/SMBus, SPI full-duplex transfers, UART asynchronous serial frames, CAN Bus automotive/robotics frames, and edge-triggered GPIO pin controls, serving as the physical DMA transport layer for [`$std::signals`](../math/std-signals-library.md) (`$std::signals::converters` ADC capture & DAC playback streams).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::bus` provides unified hardware interfaces to physical wire interconnects:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::bus::i2c`**  | I2C / SMBus master/slave transactions, clock stretching, 7-bit/10-bit addressing | Hardware I2C Controller BARs |
| **`$std::bus::spi`**  | SPI full-duplex synchronous streaming, CPOL/CPHA modes 0–3, chip select pins | Hardware SPI Controller BARs |
| **`$std::bus::uart`** | UART serial framing (8N1/7E1), baud rate clock divisors, FIFO queues, RTS/CTS flow | Hardware UART Controller FIFO |
| **`$std::bus::can`**  | CAN Bus 2.0A/B and CAN-FD frames, arbitration IDs, error frame detection | Hardware CAN Controller |
| **`$std::bus::gpio`** | GPIO pin direction, pull-up/down resistors, edge-triggered interrupt handlers | Hardware GPIO Register Bank |

- **Interrupt & Fault Bridge**: Edge-triggered GPIO IRQs (`TriggerMode::EdgeRising`/`EdgeFalling`), UART RX/TX FIFO IRQs, SPI/I2C transfer-complete IRQs, and CAN error-frame interrupts bind cleanly to `CustomInterruptBuilder`, `$@ InterruptHandler`, `SharedIrqChain`, `ThreadedIrqWorker`, and `HardwareIrqFault` in [`$std::interrupts`](std-interrupts-library.md).

---

# 2. I2C & SPI SERIAL BUSES ($std::bus::i2c & spi)

## 1. I2C Bus Controller
```vetra
$struct: I2cTransaction {
    u16 target_address;         # 7-bit or 10-bit slave address
    bool is_read;
    $buf[u8]: write_buffer;
    u32 read_length;
    bool repeated_start;
}

$class: "I2cController" {
    $field: u32 bus_index;
    $field: u32 clock_speed_hz; # e.g. 100_000 (standard), 400_000 (fast), 1_000_000 (fast-plus)

    $fn:"open"(u32 bus_idx, u32 speed_hz) -> Result[I2cController, string];
    $fn:"transfer"(I2cTransaction transaction) -> Result[$buf[u8], string];
    $fn:"read_register"(u16 dev_addr, u8 reg_addr) -> Result[u8, string];
    $fn:"write_register"(u16 dev_addr, u8 reg_addr, u8 value) -> Result[void, string];
}
```

## 2. SPI Synchronous Streaming
```vetra
$enum: SpiMode {
    Mode0, # CPOL=0, CPHA=0
    Mode1, # CPOL=0, CPHA=1
    Mode2, # CPOL=1, CPHA=0
    Mode3  # CPOL=1, CPHA=1
}

$struct: SpiConfig {
    u32 max_speed_hz;
    SpiMode mode;
    u8 bits_per_word;
    bool cs_active_high;
}

$class: "SpiBus" {
    $fn:"open"(u32 bus_idx, u32 cs_pin, SpiConfig config) -> Result[SpiBus, string];
    $fn:"transfer_full_duplex"(&$buf[u8] tx_buf, &mut $buf[u8] rx_buf) -> Result[u32, string];
}
```

---

# 3. UART & CAN BUS CONTROLLERS ($std::bus::uart & can)

## 1. UART Asynchronous Channel
```vetra
$struct: UartFrameConfig {
    u32 baud_rate;
    u8 data_bits;
    u8 stop_bits;
    bool enable_parity;
    bool hardware_flow_control;
}

$class: "UartChannel" {
    $fn:"open"(string device_path, UartFrameConfig config) -> Result[UartChannel, string];
    $fn:"write"(&$buf[u8] data) -> Result[u64, string];
    $fn:"read"(&mut $buf[u8] buffer) -> Result[u64, string];
}
```

## 2. CAN Bus Automotive / Robotics Frames
```vetra
$struct: CanFrame {
    u32 arbitration_id;
    bool is_extended_id;        # True for 29-bit, False for 11-bit
    bool is_remote_frame;
    u8 data_length;
    $arr[u8, 64]: data;         # Up to 64 bytes for CAN-FD
}

$class: "CanBusController" {
    $fn:"open"(string can_interface, u32 bitrate) -> Result[CanBusController, string];
    $fn:"send_frame"(CanFrame frame) -> Result[void, string];
    $fn:"receive_frame"() -> Result[CanFrame, string];
}
```

---

# 4. GPIO PIN MANAGEMENT ($std::bus::gpio)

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

$class: "GpioPin" {
    $field: u32 pin_number;

    $fn:"configure"(u32 pin_number, GpioDirection direction, GpioPull pull) -> Result[GpioPin, string];
    $fn:"set_high"(&mut GpioPin self) -> void;
    $fn:"set_low"(&mut GpioPin self) -> void;
    $fn:"read"(&GpioPin self) -> bool;
    $fn:"attach_interrupt"(&mut GpioPin self, GpioEdge edge, fn() -> void callback) -> Result[void, string];
}
```

---

## 2. I2S / TDM Digital Audio & Mixed-Signal Converter Bus (`$std::bus::i2s`)
Bridges `$std::bus` directly with `$std::signals::converters` (`AdcModel` / `DacModel`) via DMA ping-pong circular buffers:
```vetra
$struct: I2sBusConfig {
    u32 sample_rate_hz;
    u8 bits_per_channel;
    u8 channels;
    bool master_clock_out;
}

$class: "I2sDmaStream" {
    $fn:"open"(u32 port_idx, I2sBusConfig cfg) -> Result[I2sDmaStream, string];
    $fn:"read_dma_frame"(&mut $buf[i32] pcm_out) -> Result[u32, string];
    $fn:"write_dma_frame"(&$buf[i32] pcm_in) -> Result[u32, string];
}
```

---

# 5. FORMAL STATE MACHINE: BUS TRANSACTION LIFECYCLE ($stmac)

The lifecycle of a physical wire transaction is governed by **`bus_transaction_lifecycle_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_bus_idle {
    $id: 0;
    $name: "BUS_IDLE";
    $desc: "Wire bus in high-impedance state; clock idle; ready for start condition";
}

$struct: $state_bus_arbitration {
    $id: 1;
    $name: "BUS_ARBITRATION";
    $desc: "Start bit driven; multi-master arbitration and target addressing active";
}

$struct: $state_bus_transmitting {
    $id: 2;
    $name: "BUS_TRANSMITTING";
    $desc: "Clock pulses driving serialized payload bits onto physical transmit wire";
}

$struct: $state_bus_receiving {
    $id: 3;
    $name: "BUS_RECEIVING";
    $desc: "Sampling serialized input bits into hardware FIFO receiver buffer";
}

$struct: $state_bus_acknowledged {
    $id: 4;
    $name: "BUS_ACKNOWLEDGED";
    $desc: "ACK/NACK bit confirmed by slave peripheral; transaction verified";
}

$struct: $state_bus_collision_error {
    $id: 5;
    $name: "BUS_COLLISION_ERROR";
    $desc: "Arbitration lost, clock stretch timeout, or bus collision detected";
}

# State machine declaration
$stmac: ($name <- "bus_transaction_lifecycle_fsm"; $model <- "hardware-bus") {
    $current_state: &$state_bus_idle;

    $transition: ($from <- &$state_bus_idle, $to <- &$state_bus_arbitration, $guard <- (start_condition == true)) {
        $current_state <- &$state_bus_arbitration;
    }

    $transition: ($from <- &$state_bus_arbitration, $to <- &$state_bus_transmitting, $guard <- (arbitration_won_write == true)) {
        $current_state <- &$state_bus_transmitting;
    }

    $transition: ($from <- &$state_bus_arbitration, $to <- &$state_bus_receiving, $guard <- (arbitration_won_read == true)) {
        $current_state <- &$state_bus_receiving;
    }

    $transition: ($from <- &$state_bus_transmitting, $to <- &$state_bus_acknowledged, $guard <- (ack_received == true)) {
        $current_state <- &$state_bus_acknowledged;
    }

    $transition: ($from <- &$state_bus_receiving, $to <- &$state_bus_acknowledged, $guard <- (read_complete == true)) {
        $current_state <- &$state_bus_acknowledged;
    }

    $transition: ($from <- &$state_bus_acknowledged, $to <- &$state_bus_idle, $guard <- (stop_condition == true)) {
        $current_state <- &$state_bus_idle;
    }

    $transition: ($from <- &$state_bus_arbitration, $to <- &$state_bus_collision_error, $guard <- (bus_conflict == true)) {
        $current_state <- &$state_bus_collision_error;
    }

    $transition: ($from <- &$state_bus_collision_error, $to <- &$state_bus_idle, $guard <- (bus_reset == true)) {
        $current_state <- &$state_bus_idle;
    }
}
```

---

# 6. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        I2cController,
        SpiBus,
        UartChannel,
        CanBusController,
        GpioPin,
        I2sDmaStream
    };
    $struct: {
        I2cTransaction,
        SpiConfig,
        UartFrameConfig,
        CanFrame,
        I2sBusConfig,
        $state_bus_idle,
        $state_bus_arbitration,
        $state_bus_transmitting,
        $state_bus_receiving,
        $state_bus_acknowledged,
        $state_bus_collision_error
    };
    $enum: {
        SpiMode,
        GpioDirection,
        GpioPull,
        GpioEdge
    };
    $stmac: {
        bus_transaction_lifecycle_fsm
    }
}
```

---

# 7. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. Reading an I2C Temperature Sensor
```vetra
at $env:$path::$default <- "std.bus" get { "I2cController" }

$fn:"poll_ambient_temperature"() -> f32 {
    $var: I2cController i2c <- I2cController.open(1, 400_000).unwrap();
    # Read 2 bytes from sensor at address 0x48, register 0x00
    u8 msb <- i2c.read_register(0x48, 0x00).unwrap();
    u8 lsb <- i2c.read_register(0x48, 0x01).unwrap();

    i16 raw_temp <- ((msb as i16) << 8) | (lsb as i16);
    $ret (raw_temp as f32) * 0.0625;
}
```


---

# 8. COMPLETE API REFERENCE ADDENDUM (SIGNATURES, PARAMETERS, RETURNS, ERRORS)

- **NOTE**: Sections 2–4 give the primary controller signatures with a flat `Result<T, string>` error channel. This addendum defines the **typed error model**, the **missing controller operations** (SMBus protocol helpers, I2C bus scan/recovery, SPI half-duplex and multi-chip-select, UART break/line-status/timeouts, CAN acceptance filters/bus-off recovery/statistics, GPIO bulk ports/debounce/edge timestamps), and the per-operation contract tables. Every `string` error payload in Sections 2–4 is the `Display` rendering of a `BusError` (Section 8.1); callers that want to branch on failure kind use the typed `*_checked` variants.
- **NOTE**: Numeric `E####` diagnostic ranges are **not** yet allocated for `$std::bus` in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md); symbolic `ERR_BUS_*` names are used below (see the normative error-band note in Section 8.1). State-machine misuse of `bus_transaction_lifecycle_fsm` continues to raise the language-level `E4000`–`E4999` family.

## 1. Typed Error Model (`BusError`)

```vetra
@error_band("E10280..E10329")
$enum: BusError {
    ErrNoDevice,             # NACK on address phase (I2C) / no CAN ACK / no responding slave
    ErrNackOnData,           # NACK on a data byte after a successful address phase
    ErrArbitrationLost,      # Multi-master arbitration lost (I2C) or CAN arbitration lost to lower ID
    ErrClockStretchTimeout,  # Slave held SCL low longer than the configured stretch_timeout_us
    ErrBusBusy,              # SDA/SCL stuck low or bus owned by another master at start
    ErrTimeout,              # Generic transfer deadline exceeded
    ErrOverrun,              # RX FIFO overflow (UART/SPI/I2S) - data lost
    ErrUnderrun,             # TX FIFO empty during a streaming transfer (SPI slave / I2S DMA)
    ErrFraming,              # UART stop-bit missing
    ErrParity,               # UART parity mismatch
    ErrBreakDetected,        # UART line held low for longer than one full frame
    ErrCrc,                  # SMBus PEC / CAN CRC mismatch
    ErrBitStuffing,          # CAN bit-stuffing rule violated
    ErrBusOff,               # CAN controller entered bus-off (TEC > 255)
    ErrInvalidAddress,       # Reserved or out-of-range I2C address (see 8.2)
    ErrInvalidConfig,        # Mode/baud/word-size not supported by the controller
    ErrBufferTooLarge,       # Transfer exceeds controller max transfer length / DMA window
    ErrPinInUse,             # GPIO pin already claimed by another owner
    ErrPermissionDenied,     # Caller lacks capability for the device node / BAR
    ErrNotSupported,         # Feature absent on this platform (e.g. CAN-FD on classic CAN)
    ErrDeviceClosed,         # Operation after close()
    ErrIo(string)            # Platform errno / HAL status text preserved verbatim
}

$fn:"bus_error_message"(BusError err) -> string;
$fn:"bus_error_is_retryable"(BusError err) -> bool;  # true for ErrArbitrationLost, ErrBusBusy, ErrTimeout, ErrClockStretchTimeout
```

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `BusError` -> `@error_band("E10280..E10329")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

## 2. I2C / SMBus Extended Operations

| Item | Contract |
| :--- | :--- |
| **Valid 7-bit range** | `0x08..=0x77`. `0x00–0x07` and `0x78–0x7F` are reserved (general call, CBUS, 10-bit prefix `11110xx`, device-ID); using them returns `ErrInvalidAddress` unless `allow_reserved <- true`. |
| **10-bit addressing** | `target_address > 0x7F` selects the two-byte `11110xx0` + low-byte form automatically. |
| **Ownership** | `I2cController` owns the controller BAR mapping; `$buf[u8]` returned from `transfer` is owned by the caller. Dropping the controller releases the bus (`close` is idempotent). |
| **Thread-safety** | One `I2cController` serializes transactions internally with a bus mutex; concurrent `transfer` from many routines is safe but fully serialized. A repeated-start sequence must be issued as **one** `I2cTransaction` list through `transfer_chain` to remain atomic. |
| **Complexity** | `O(n)` in bytes transferred; wall-time ≈ `(9 * n) / clock_speed_hz` seconds for `n` payload bytes plus addressing. |

```vetra
$enum: SmbusProtocol {
    QuickCommand,
    SendByte,
    ReceiveByte,
    WriteByteData,
    ReadByteData,
    WriteWordData,
    ReadWordData,
    ProcessCall,
    BlockWrite,
    BlockRead,
    BlockProcessCall
}

$struct: I2cBusTiming {
    u32 clock_speed_hz;
    u32 stretch_timeout_us;     # default 25_000 (SMBus 25 ms)
    u32 transaction_timeout_ms; # default 100
    u8  scl_glitch_filter_ns;
    u8  retries_on_arbitration_loss; # default 3
}

$class: "I2cControllerExt" {
    $fn:"open_with_timing"(u32 bus_idx, I2cBusTiming timing) -> Result[I2cController, BusError];
    $fn:"transfer_checked"(&mut I2cController self, I2cTransaction transaction) -> Result[$buf[u8], BusError];
    $fn:"transfer_chain"(&mut I2cController self, $list<I2cTransaction> chain) -> Result[$list<$buf[u8]>, BusError]; # combined transfer with repeated START between elements
    $fn:"scan_bus"(&I2cController self, bool use_quick_command) -> $list<u16>;                 # probes 0x08..=0x77, returns responding addresses
    $fn:"recover_bus"(&mut I2cController self) -> Result[void, BusError];                       # 9 SCL pulses + STOP to free a stuck slave
    $fn:"read_register_block"(&I2cController self, u16 dev_addr, u8 reg_addr, u32 length) -> Result[$buf[u8], BusError];
    $fn:"write_register_block"(&mut I2cController self, u16 dev_addr, u8 reg_addr, &$buf[u8] data) -> Result[void, BusError];
    $fn:"smbus_transfer"(&mut I2cController self, u16 dev_addr, SmbusProtocol protocol, u8 command, &mut $buf[u8] data, bool use_pec) -> Result[u32, BusError];
    $fn:"set_clock_speed"(&mut I2cController self, u32 speed_hz) -> Result[void, BusError];
    $fn:"close"(&mut I2cController self) -> void;
}
```

**Edge cases**: a zero-length `write_buffer` with `is_read == false` is an SMBus *Quick Command* (address-only probe). `read_length == 0 && is_read == true` returns `ErrInvalidConfig`. `read_register` on a 16-bit-register device must use `read_register_block` with a two-byte pointer written first. `scan_bus` with `use_quick_command <- true` can corrupt write-only/EEPROM write-cycle devices; the default `false` uses a 1-byte read probe (as recommended by the SMBus specification).

## 3. SPI Extended Operations

```vetra
$enum: SpiBitOrder { MsbFirst, LsbFirst }

$struct: SpiTransferSegment {
    &$buf[u8] tx;           # may be empty -> clocks out 0x00 (or tx_fill)
    &mut $buf[u8] rx;       # may be empty -> received bytes discarded
    u32 delay_after_us;     # CS held low during this inter-segment delay
    bool cs_change;         # deassert CS after this segment
    u32 speed_override_hz;  # 0 = use SpiConfig.max_speed_hz
}

$class: "SpiBusExt" {
    $fn:"transfer_segments"(&mut SpiBus self, $list<SpiTransferSegment> segments) -> Result[u32, BusError];
    $fn:"write_only"(&mut SpiBus self, &$buf[u8] tx) -> Result[u32, BusError];
    $fn:"read_only"(&mut SpiBus self, &mut $buf[u8] rx, u8 tx_fill) -> Result[u32, BusError];
    $fn:"set_config"(&mut SpiBus self, SpiConfig config) -> Result[void, BusError];
    $fn:"set_bit_order"(&mut SpiBus self, SpiBitOrder order) -> Result[void, BusError];
    $fn:"hold_cs"(&mut SpiBus self, bool hold) -> void;   # manual chip-select for protocols spanning several calls
    $fn:"transfer_dma"(&mut SpiBus self, &$buf[u8] tx, &mut $buf[u8] rx) -> Result[u32, BusError]; # tx.len() == rx.len(), buffers must be DMA-coherent
}
```

| Item | Contract |
| :--- | :--- |
| **Length rule** | `transfer_full_duplex` requires `tx_buf.len() == rx_buf.len()`; mismatch returns `ErrInvalidConfig`. |
| **Mode switching** | Changing `SpiMode` between transfers re-programs CPOL/CPHA before CS asserts; changing it while CS is held (`hold_cs(true)`) returns `ErrBusBusy`. |
| **Speed** | Requests above controller capability are clamped down to the nearest supported divisor; the effective rate is readable from `SpiBus.effective_speed_hz`. |
| **Thread-safety** | `SpiBus` is `!Sync`; share through a `$mutex` or route all transfers via one `$routine` owner. Multiple `SpiBus` handles on the same controller with different CS pins arbitrate through the controller lock. |

## 4. UART Extended Operations

```vetra
$enum: UartParity { None, Even, Odd, Mark, Space }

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

$class: "UartChannelExt" {
    $fn:"read_timeout"(&mut UartChannel self, &mut $buf[u8] buffer, u32 timeout_ms) -> Result[u64, BusError];
    $fn:"read_exact"(&mut UartChannel self, &mut $buf[u8] buffer, u32 timeout_ms) -> Result[void, BusError];
    $fn:"read_until"(&mut UartChannel self, u8 delimiter, u64 max_len, u32 timeout_ms) -> Result[$buf[u8], BusError];
    $fn:"flush_tx"(&mut UartChannel self) -> Result[void, BusError];     # blocks until the shifter is empty
    $fn:"discard_rx"(&mut UartChannel self) -> void;
    $fn:"send_break"(&mut UartChannel self, u32 duration_ms) -> Result[void, BusError];
    $fn:"set_baud_rate"(&mut UartChannel self, u32 baud_rate) -> Result[void, BusError];
    $fn:"line_status"(&UartChannel self) -> UartLineStatus;
    $fn:"set_rts"(&mut UartChannel self, bool asserted) -> void;
    $fn:"bytes_available"(&UartChannel self) -> u32;
    $fn:"close"(&mut UartChannel self) -> void;
}

$fn:"uart_baud_divisor"(u32 uart_clock_hz, u32 baud_rate, u8 oversampling) -> Result[u32, BusError];
$fn:"uart_baud_error_percent"(u32 uart_clock_hz, u32 baud_rate, u8 oversampling) -> f32;
```

**Edge cases**: `uart_baud_error_percent` above `±2.0` (the usual 8N1 tolerance budget is ≈ ±3 % end-to-end) logs a warning and `open` returns `ErrInvalidConfig` when `strict_baud <- true`. A `write` of an empty buffer is a no-op returning `Ok(0)`. `read` on a non-blocking channel with no data returns `Ok(0)`, never `ErrTimeout`.

## 5. CAN / CAN-FD Extended Operations

| CAN-FD DLC | Payload bytes |
| :-: | :-: |
| 0–8 | 0–8 |
| 9 | 12 |
| 10 | 16 |
| 11 | 20 |
| 12 | 24 |
| 13 | 32 |
| 14 | 48 |
| 15 | 64 |

`CanFrame.data_length` values that are not valid CAN-FD sizes (e.g. `9`) are rounded **up** to the next valid DLC with zero padding when `auto_pad <- true`, otherwise `send_frame` returns `ErrInvalidConfig`.

```vetra
$struct: CanFilter {
    u32 id;
    u32 mask;               # bit set => bit must match
    bool extended;
}

$struct: CanStatistics {
    u64 frames_tx;
    u64 frames_rx;
    u32 tx_error_counter;   # TEC
    u32 rx_error_counter;   # REC
    u64 arbitration_lost;
    u64 bus_off_events;
    u64 overruns;
}

@error_band("E13750..E13769", discr: "external")
$enum: CanErrorState { ErrorActive, ErrorPassive, BusOff }

$class: "CanBusControllerExt" {
    $fn:"open_fd"(string can_interface, u32 nominal_bitrate, u32 data_bitrate) -> Result[CanBusController, BusError];
    $fn:"set_filters"(&mut CanBusController self, $list<CanFilter> filters) -> Result[void, BusError];
    $fn:"receive_frame_timeout"(&mut CanBusController self, u32 timeout_ms) -> Result[Option<CanFrame>, BusError];
    $fn:"error_state"(&CanBusController self) -> CanErrorState;
    $fn:"restart_from_bus_off"(&mut CanBusController self) -> Result[void, BusError];
    $fn:"statistics"(&CanBusController self) -> CanStatistics;
    $fn:"set_loopback"(&mut CanBusController self, bool enabled) -> Result[void, BusError];
    $fn:"set_listen_only"(&mut CanBusController self, bool enabled) -> Result[void, BusError];
}
```

**Edge cases**: `arbitration_id > 0x7FF` with `is_extended_id == false` returns `ErrInvalidConfig`; above `0x1FFF_FFFF` always fails. `send_frame` while `error_state == BusOff` returns `ErrBusOff` immediately (never blocks). Automatic bus-off recovery is disabled by default; call `restart_from_bus_off` after the mandated 128×11 recessive-bit sequence.

## 6. GPIO Extended Operations

```vetra
$enum: GpioDrive { PushPull, OpenDrain, OpenSource }
$enum: GpioLevel { Low, High }

$struct: GpioEvent {
    u32 pin_number;
    GpioEdge edge;
    u64 timestamp_ns;       # monotonic, captured in the ISR top half
}

$class: "GpioPinExt" {
    $fn:"toggle"(&mut GpioPin self) -> void;
    $fn:"write"(&mut GpioPin self, GpioLevel level) -> void;
    $fn:"set_drive"(&mut GpioPin self, GpioDrive drive) -> Result[void, BusError];
    $fn:"set_debounce"(&mut GpioPin self, u32 microseconds) -> Result[void, BusError];
    $fn:"wait_for_edge"(&mut GpioPin self, GpioEdge edge, u32 timeout_ms) -> Result[Option<GpioEvent>, BusError];
    $fn:"detach_interrupt"(&mut GpioPin self) -> void;
    $fn:"release"(&mut GpioPin self) -> void;                  # returns pin to Floating input
}

$class: "GpioPort" {
    $fn:"claim"($list<u32> pins, GpioDirection direction) -> Result[GpioPort, BusError];
    $fn:"read_all"(&GpioPort self) -> u64;                      # bit i = pins[i]
    $fn:"write_masked"(&mut GpioPort self, u64 mask, u64 value) -> void; # single atomic BSRR-style write
}
```

**Edge cases**: `attach_interrupt` callbacks run in the **ISR top half** context: they must be allocation-free, non-blocking, and ≤ 1 µs of work; anything heavier must forward to a `$chan` consumed by a `$routine` (see the top-half/bottom-half pattern in [`std-driver-library.md`](std-driver-library.md)). `AlternateFunction(n)` with `n` outside the SoC mux table returns `ErrNotSupported`. Two `configure` calls for one pin return `ErrPinInUse` for the second.

# 9. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership of hardware | Blocking behavior |
| :--- | :-: | :-: | :--- | :--- |
| `I2cController` | yes | yes (internal mutex) | Exclusive bus-index claim | Blocks up to `transaction_timeout_ms` |
| `SpiBus` | yes | no | Exclusive CS-pin claim, shared controller | Blocks for `8*n/speed` seconds |
| `UartChannel` | yes | no (split RX/TX halves via `split()` are individually `Send`) | Exclusive device node | `read` blocking unless opened non-blocking |
| `CanBusController` | yes | yes (RX queue is MPMC-safe) | Exclusive interface | `receive_frame` blocks; `_timeout` variant bounded |
| `GpioPin` | yes | no | Exclusive pin claim | Non-blocking (`wait_for_edge` bounded) |
| `I2sDmaStream` | yes | no | Exclusive port + DMA channel | Blocks until a DMA half-buffer completes |

Memory ownership: every `$buf[u8]` returned by a bus call is a **caller-owned heap buffer**; `&mut $buf[u8]` parameters are borrowed for the duration of the call only and the borrow-checker (`E2000` family) rejects retaining them. DMA-capable calls (`transfer_dma`, `I2sDmaStream`) additionally require the buffer to be allocated from `$std::driver::dma` coherent memory; non-coherent buffers are bounce-copied (`O(n)` extra) and flagged by the `bus_dma_bounce` profiler counter.

# 10. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C (POSIX/Linux) | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| I2C transfer | `ioctl(I2C_RDWR)` | none in STL | `smbus2`, `periphery` (3rd party) | `embedded-hal::i2c`, `i2cdev` | none in `java.*` | `I2cController.transfer`, `transfer_chain` |
| SPI transfer | `ioctl(SPI_IOC_MESSAGE)` | none | `spidev` (3rd party) | `embedded-hal::spi` | none | `SpiBus.transfer_segments` |
| UART/serial | `termios` | none | `pyserial` (3rd party) | `serialport` crate | `javax.comm` (ext.) | `UartChannel` |
| CAN | `SocketCAN` | none | `python-can` | `socketcan` crate | none | `CanBusController` |
| GPIO | `libgpiod` | none | `gpiod` | `gpio-cdev` | none | `GpioPin`, `GpioPort` |
| Errors | `errno` | `std::error_code` | `OSError` | `embedded_hal::*::Error` kinds | `IOException` | `BusError` |

Vetra ships all of these in the standard library so that a pure-Vetra firmware or Linux user-space service needs no third-party binding.

# 11. PERFORMANCE & PLATFORM NOTES

- **I2C**: at 400 kHz a 2-byte register read costs ≈ 70 µs on the wire; prefer `read_register_block` (single repeated-start burst) over repeated `read_register` calls to cut per-transaction software overhead (≈ 20–50 µs per syscall on Linux user space; ≈ 1 µs on bare-metal firmware).
- **SPI**: use `transfer_dma` for payloads above ≈ 64 bytes; below that, PIO FIFO transfers are faster than DMA setup.
- **UART**: RX FIFO depth is 16 bytes on classic 16550 and 64–256 on modern SoCs; at 921 600 baud run `read` from a `$routine` pinned with `$std::process::affinity` to avoid FIFO overrun.
- **CAN**: bus load above ≈ 70 % raises worst-case latency of low-priority IDs sharply; use `statistics().arbitration_lost` for monitoring.
- **GPIO**: Linux character-device GPIO has ≈ 5–20 µs toggle latency; bare-metal register writes complete in a single bus cycle.
- **Platforms**: Linux uses `/dev/i2c-N`, `/dev/spidevN.M`, `/dev/ttyS*`, SocketCAN and `gpiochipN`; bare-metal targets (see [`std-firmware-library.md`](std-firmware-library.md)) bind straight to controller BARs through [`std-driver-library.md`](std-driver-library.md) `MmioRegion`. Windows supports UART and (via vendor APIs) CAN only; other buses return `ErrNotSupported`.

# 12. TESTING & BENCHMARK GUIDANCE

- Use `$std::devtools::firmware` virtual-peripheral simulators (see [`std-devtools-firmware-library.md`](../devtools/std-devtools-firmware-library.md)) to emulate I2C slaves, SPI flash, UART loopback, and CAN buses in CI without hardware.
- Mandatory test matrix: (1) NACK on address, (2) NACK on data byte, (3) arbitration loss with retry, (4) clock-stretch timeout, (5) UART framing/parity/overrun injection, (6) CAN bus-off → restart, (7) GPIO debounce with a 100 µs glitch train, (8) zero-length and maximum-length transfers.
- Benchmarks must report throughput in bytes/s **and** per-transaction latency (p50/p99) and CPU utilisation; compare loopback (`SpiBus` MOSI↔MISO, `UartChannel` TX↔RX) against vendor-reference numbers.
- State-machine coverage: drive every `$transition` of `bus_transaction_lifecycle_fsm` at least once, including both `$state_bus_collision_error` entries (arbitration and bus conflict).

# 13. ADDITIONAL PRACTICAL EXAMPLES

## 1. SPI Flash JEDEC-ID Read with Typed Errors
```vetra
at $env:$path::$default <- "std.bus" get { "SpiBus", "SpiConfig", "SpiMode", "BusError" }

$fn:"read_jedec_id"() -> Result[u32, BusError] {
    $var: SpiConfig cfg <- SpiConfig(max_speed_hz: 10_000_000, mode: SpiMode.Mode0, bits_per_word: 8, cs_active_high: false);
    $var: SpiBus flash <- SpiBus.open(0, 0, cfg)?;
    $arr[u8, 4]: tx <- [0x9F, 0x00, 0x00, 0x00];
    $arr[u8, 4]: rx <- [0, 0, 0, 0];
    flash.transfer_full_duplex(&tx, &mut rx)?;
    $ret Ok(((rx[1] as u32) << 16) | ((rx[2] as u32) << 8) | (rx[3] as u32));
}
```

## 2. CAN Receive Loop with Bus-Off Recovery
```vetra
$fn:"can_rx_supervisor"(CanBusController can) -> void {
    $var: CanBusController bus <- can;
    $loop {
        $match (bus.receive_frame_timeout(100)) {
            Ok(Some(frame)) -> $std::io::println("rx id=0x{frame.arbitration_id}"),
            Ok(None) -> {},
            Err(BusError.ErrBusOff) -> { bus.restart_from_bus_off(); },
            Err(other) -> $std::io::println("can error: {bus_error_message(other)}")
        }
    }
}
```

# 14. ADDENDUM EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $obj: { I2cControllerExt, SpiBusExt, UartChannelExt, CanBusControllerExt, GpioPinExt, GpioPort };
    $struct: { I2cBusTiming, SpiTransferSegment, UartLineStatus, CanFilter, CanStatistics, GpioEvent };
    $enum: { BusError, SmbusProtocol, SpiBitOrder, UartParity, CanErrorState, GpioDrive, GpioLevel };
    $fn: { bus_error_message, bus_error_is_retryable, uart_baud_divisor, uart_baud_error_percent }
}
```
