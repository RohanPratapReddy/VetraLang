# DIRECT INPUT/OUTPUT STANDARD LIBRARY SPECIFICATION ($std::io)

- **NOTE**: This specification defines the complete architecture, types, functions, asynchronous stream protocols, and hardware kernel-bypass hooks for the Vetra Standard Direct I/O Library (`$std::io`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

The `$std::io` library provides ultra-low latency, non-blocking asynchronous I/O and direct hardware stream management.

| Sub-Namespace | Description | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::io::console`** | Synchronous and buffered terminal I/O, formatted output, ANSI escapes | `$vmem.$tier2_dram` |
| **`$std::io::stream`** | Generic streaming abstractions (`Reader`, `Writer`, `Seeker`) | `$vmem.$tier2_dram` |
| **`$std::io::async`** | High-performance asynchronous ring drivers (`io_uring`, `IOCP`, `kqueue`) | `$vmem.$tier2_dram` (DMA Staging) |
| **`$std::io::buf`** | Zero-copy circular memory buffers and DMA-mapped byte channels | `$vmem.$tier2_dram` |

---

# 2. CONSOLE & TERMINAL I/O ($std::io::console)

Provides formatted output, standard error streams, and interactive terminal input with compile-time format string validation.

```vetra
$fn:"println"(string format, ...any args) -> void;
$fn:"print"(string format, ...any args) -> void;
$fn:"eprintln"(string format, ...any args) -> void;
$fn:"read_line"() -> Result<string, IoError>;
```

### Usage Example:
```vetra
at $env:$path::$default <- "std.io.console" get { "println", "read_line" }

$fn:"main"() -> void {
    println("System Ready. Please enter node identifier: ");
    $reg: $result <- read_line();
    $match ($result) {
        Ok(line) -> println("Node ID confirmed: {line}");
        Err(err) -> println("I/O Error: {err.message}");
    }
}
```

---

# 3. NON-BLOCKING ASYNCHRONOUS BYTE STREAMS ($std::io::stream)

Core streaming interfaces providing zero-copy transfers between memory buffers and descriptors.

```vetra
$struct: IoError {
    i32 error_code;
    string message;
}

$interface: Reader {
    $fn:"read"(&mut $buf[u8] target_buffer) -> Result<u64, IoError>;
    $fn:"read_exact"(&mut $buf[u8] target_buffer, u64 length) -> Result<void, IoError>;
}

$interface: Writer {
    $fn:"write"(&$buf[u8] source_buffer) -> Result<u64, IoError>;
    $fn:"write_all"(&$buf[u8] source_buffer) -> Result<void, IoError>;
    $fn:"flush"() -> Result<void, IoError>;
}
```

---

# 4. KERNEL-BYPASS EVENT NOTIFICATION ($std::io::async)

Direct binding to modern asynchronous OS rings:
- Linux: `io_uring` submission and completion queues.
- Windows: I/O Completion Ports (`IOCP`).
- macOS/BSD: `kqueue`.

```vetra
$struct: AsyncRingConfig {
    u32 queue_depth;
    bool sq_poll_enabled;
    u32 cpu_affinity;
}

$class: "AsyncIoRing" {
    $field: $buf[u8] submission_queue;
    $field: $buf[u8] completion_queue;

    $fn:"submit_read"(i32 fd, &mut $buf[u8] target, u64 offset) -> u64;
    $fn:"submit_write"(i32 fd, &$buf[u8] source, u64 offset) -> u64;
    $fn:"poll_completion"(u32 max_events, u64 timeout_ns) -> u32;
}
```

---

# 5. STATE MACHINE LIFECYCLE MODEL ($stmac)

The state of an active I/O byte stream is governed by the `io_stream_lifecycle_fsm`.
- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_io_uninit {
    $id: 0;
    $name: "IO_UNINITIALIZED";
}

$struct: $state_io_open {
    $id: 1;
    $name: "IO_STREAM_OPEN";
}

$struct: $state_io_streaming {
    $id: 2;
    $name: "IO_STREAMING_ACTIVE";
}

$struct: $state_io_flushing {
    $id: 3;
    $name: "IO_FLUSHING_BUFFERS";
}

$struct: $state_io_closed {
    $id: 4;
    $name: "IO_STREAM_CLOSED";
}

$struct: $state_io_fault {
    $id: 5;
    $name: "IO_HARDWARE_FAULT";
}

# State machine declaration
$stmac: ($name <- "io_stream_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_io_uninit;

    $transition: ($from <- &$state_io_uninit, $to <- &$state_io_open, $guard <- (handle_valid == true)) {
        $current_state <- &$state_io_open;
    }

    $transition: ($from <- &$state_io_open, $to <- &$state_io_streaming, $guard <- (data_available == true)) {
        $current_state <- &$state_io_streaming;
    }

    $transition: ($from <- &$state_io_streaming, $to <- &$state_io_flushing, $guard <- (stream_flush_requested == true)) {
        $current_state <- &$state_io_flushing;
    }

    $transition: ($from <- &$state_io_flushing, $to <- &$state_io_open, $guard <- (flush_complete == true)) {
        $current_state <- &$state_io_open;
    }

    $transition: ($from <- &$state_io_open, $to <- &$state_io_closed, $guard <- (close_invoked == true)) {
        $current_state <- &$state_io_closed;
    }

    $transition: ($from <- &$state_io_streaming, $to <- &$state_io_fault, $guard <- (hardware_error == true)) {
        $current_state <- &$state_io_fault;
    }
}
```

---

# 6. BUFFERED READERS, WRITERS & ZERO-COPY SPLICE PIPELINE (`$std::io::buffered`)

Provides ergonomic `BufReader`, `BufWriter`, and zero-copy kernel `splice` / `sendfile` descriptors layered over `AsyncIoRing`:

```vetra
$class: "BufReader"[R: Reader] {
    $field: R inner;
    $field: $buf[u8] staging_buf;
    $field: u64 pos;
    $field: u64 cap;

    $fn:"with_capacity"(u64 cap_bytes, R reader) -> BufReader[R];
    $fn:"read_until"(u8 delimiter, &mut $buf[u8] out) -> Result<u64, IoError>;
    $fn:"fill_buf"() -> Result<&$buf[u8], IoError>;
    $fn:"consume"(u64 amt) -> void;
}

$class: "BufWriter"[W: Writer] {
    $field: W inner;
    $field: $buf[u8] staging_buf;
    $fn:"with_capacity"(u64 cap_bytes, W writer) -> BufWriter[W];
    $fn:"write_all"(&$buf[u8] payload) -> Result<void, IoError>;
    $fn:"flush"() -> Result<void, IoError>;
}

$pl: ($name <- "io_uring_sqpoll_pipeline"; $pipelining <- "parallel"; $parallelism <- "MIME") {
    $stage: "sqe_enqueue" { $micro_routine: "push_ring_sqe"() -> void {} }
    $stage: "cqe_reap"    { $nano_routine: "harvest_ring_cqe"() -> void {} }
}
```

---

# 7. EXPORT DECLARATIONS ($export) & WORKED EXAMPLE

The public API of `$std::io` is exported conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: { AsyncIoRing, BufReader, BufWriter },
    $fn: { println, print, eprintln, read_line },
    $struct: { IoError, AsyncRingConfig, $state_io_uninit, $state_io_open, $state_io_streaming, $state_io_flushing, $state_io_closed, $state_io_fault },
    $stmac: { io_stream_lifecycle_fsm },
    $pl: { io_uring_sqpoll_pipeline }
}
```

```vetra
at $env:$path::$default <- "std.io" get { "AsyncIoRing", "AsyncRingConfig", "println" }

$fn:"submit_registered_read"(i32 fd, &mut $buf[u8] target) -> Result<u64, IoError> {
    $var: AsyncRingConfig cfg <- AsyncRingConfig { sq_entries: 256, cq_entries: 512, kernel_sqpoll: true, registered_buffers_count: 16 };
    $var: AsyncIoRing ring <- AsyncIoRing.init(cfg)?;
    ring.submit_read(fd, target, 0);
    ret ring.wait_completion();
}
```
