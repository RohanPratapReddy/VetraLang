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

    $fn:"open"(u32 bus_idx, u32 speed_hz) -> Result<I2cController, string>;
    $fn:"transfer"(I2cTransaction transaction) -> Result<$buf[u8], string>;
    $fn:"read_register"(u16 dev_addr, u8 reg_addr) -> Result<u8, string>;
    $fn:"write_register"(u16 dev_addr, u8 reg_addr, u8 value) -> Result<void, string>;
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
    $fn:"open"(u32 bus_idx, u32 cs_pin, SpiConfig config) -> Result<SpiBus, string>;
    $fn:"transfer_full_duplex"(&$buf[u8] tx_buf, &mut $buf[u8] rx_buf) -> Result<u32, string>;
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
    $fn:"open"(string device_path, UartFrameConfig config) -> Result<UartChannel, string>;
    $fn:"write"(&$buf[u8] data) -> Result<u64, string>;
    $fn:"read"(&mut $buf[u8] buffer) -> Result<u64, string>;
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
    $fn:"open"(string can_interface, u32 bitrate) -> Result<CanBusController, string>;
    $fn:"send_frame"(CanFrame frame) -> Result<void, string>;
    $fn:"receive_frame"() -> Result<CanFrame, string>;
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

    $fn:"configure"(u32 pin_number, GpioDirection direction, GpioPull pull) -> Result<GpioPin, string>;
    $fn:"set_high"(&mut GpioPin self) -> void;
    $fn:"set_low"(&mut GpioPin self) -> void;
    $fn:"read"(&GpioPin self) -> bool;
    $fn:"attach_interrupt"(&mut GpioPin self, GpioEdge edge, fn() -> void callback) -> Result<void, string>;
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
    $fn:"open"(u32 port_idx, I2sBusConfig cfg) -> Result<I2sDmaStream, string>;
    $fn:"read_dma_frame"(&mut $buf[i32] pcm_out) -> Result<u32, string>;
    $fn:"write_dma_frame"(&$buf[i32] pcm_in) -> Result<u32, string>;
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
    ret (raw_temp as f32) * 0.0625;
}
```
