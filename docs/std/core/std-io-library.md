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

- **Interrupt Completion & `EINTR` Bridge**: `AsyncIoRing` (`io_uring` CQE / `IOCP` / `kqueue`) hardware completion IRQs, `DefaultSelector` readiness events, and `EINTR` signal/trap handling coordinate with `InterruptKind::MsiX`, `SoftIrqDispatcher`, and `IrqEventPayload` in [`$std::interrupts`](../systems/std-interrupts-library.md).

---

# 2. CONSOLE & TERMINAL I/O ($std::io::console)

Provides **dual-idiomatic Python + C `<cstdio>`** formatted output/input, global thread-safe console stream locks (`Stdin` / `Stdout` / `Stderr`), buffering control (`Unbuffered`, `LineBuffered`, `BlockBuffered`), automatic `stdin -> stdout` prompt flushing, TTY echo control (`read_password`), and compile-time format-string / scanf arity verification (see [`constants,notations-and-operators.md`](../../conventions/constants,notations-and-operators.md) §10 for language conventions and unshadowable `$`-prefixed intrinsics `$print`, `$println`, `$input`, `$printf`, `$scanf`, `$flush`, `$fflush`, `$stdin`, `$stdout`, `$stderr`).

## 2.1 Global Stream Handles, Thread-Safe Locks & Buffering Modes

```vetra
$enum: BufferMode : u8 {
    Unbuffered    = 0,  # _IONBF: write-through immediately (default for stderr)
    LineBuffered  = 1,  # _IOLBF: flush on '\n', EOF, tied input, or capacity full (default for TTY stdout)
    BlockBuffered = 2   # _IOFBF: flush on 64 KiB cap, explicit flush(), or close (default for redirected stdout)
}

@error_band("E13220..E13239")
$enum: ScanErrorKind : u16 {
    Eof           = 13220,
    ParseMismatch = 13221,
    Overflow      = 13222,
    BufferTooSmall = 13223,
    InvalidFormat = 13224
}

$struct: ScanError {
    $field: ScanErrorKind kind;
    $field: u32           items_matched;
    $field: u64           byte_offset;
    $field: string        message;
}

$struct: TerminalSize {
    $field: u16 cols;
    $field: u16 rows;
}

$class: "StdinLock" {
    $fn:"read_line"(&mut string out_buf) -> Result[u64, IoError];
    $fn:"read_until"(u8 delim, &mut $buf[u8] out_buf) -> Result[u64, IoError];
    $fn:"read_to_end"(&mut $buf[u8] out_buf) -> Result[u64, IoError];
    $fn:"read_to_string"(&mut string out_str) -> Result[u64, IoError];
    $fn:"unlock"() -> void;
}

$class: "StdoutLock" {
    $fn:"write_all"(&$buf[u8] bytes) -> Result[void, IoError];
    $fn:"write_str"(str s) -> Result[void, IoError];
    $fn:"flush"() -> Result[void, IoError];
    $fn:"unlock"() -> void;
}

$class: "StderrLock" {
    $fn:"write_all"(&$buf[u8] bytes) -> Result[void, IoError];
    $fn:"write_str"(str s) -> Result[void, IoError];
    $fn:"flush"() -> Result[void, IoError];
    $fn:"unlock"() -> void;
}

$class: "Stdin" {
    $field: i32 fd;                     # 0
    $field: bool tied_to_stdout;        # true by default (auto-flushes stdout before read)
    $fn:"lock"() -> StdinLock;
    $fn:"read_line"(&mut string out_buf) -> Result[u64, IoError];
    $fn:"is_terminal"() -> bool;
    $fn:"tie_stdout"(bool enable) -> void;
    $fn:"set_buffer_mode"(BufferMode mode, u64 cap_bytes <- 65536) -> Result[void, IoError];
}

$class: "Stdout" {
    $field: i32 fd;                     # 1
    $field: BufferMode mode;
    $fn:"lock"() -> StdoutLock;
    $fn:"write_all"(&$buf[u8] bytes) -> Result[void, IoError];
    $fn:"flush"() -> Result[void, IoError];
    $fn:"is_terminal"() -> bool;
    $fn:"set_buffer_mode"(BufferMode mode, u64 cap_bytes <- 65536) -> Result[void, IoError];
}

$class: "Stderr" {
    $field: i32 fd;                     # 2
    $field: BufferMode mode;            # BufferMode::Unbuffered by default
    $fn:"lock"() -> StderrLock;
    $fn:"write_all"(&$buf[u8] bytes) -> Result[void, IoError];
    $fn:"flush"() -> Result[void, IoError];
    $fn:"is_terminal"() -> bool;
    $fn:"set_buffer_mode"(BufferMode mode, u64 cap_bytes <- 4096) -> Result[void, IoError];
}

$var: Stdin  stdin;
$var: Stdout stdout;
$var: Stderr stderr;
```

## 2.2 Python-Parity Console Functions (`print`, `println`, `input`, `read_password`, `flush`)

```vetra
# Formatted / variadic output with optional Python keyword parameters (sep, end, file, flush)
$fn:"print"(string fmt <- "", ...any args, string sep <- " ", string end <- "", &mut Writer file <- &mut stdout, bool flush <- false) -> void;
$fn:"println"(string fmt <- "", ...any args, string sep <- " ", string end <- "\n", &mut Writer file <- &mut stdout, bool flush <- false) -> void;
$fn:"eprint"(string fmt <- "", ...any args, string sep <- " ", string end <- "", bool flush <- true) -> void;
$fn:"eprintln"(string fmt <- "", ...any args, string sep <- " ", string end <- "\n", bool flush <- true) -> void;
$fn:"dbg_print"[T](T value, str expr_label <- "") -> T;

# Prompting interactive input (flushes stdout automatically, strips trailing \r\n / \n by default)
$fn:"input"(Option[string] prompt <- None, bool strip_newline <- true) -> Result[string, IoError];
$fn:"read_line"() -> Result[string, IoError];
$fn:"read_until_delim"(u8 delim) -> Result[string, IoError];
$fn:"read_lines"() -> Result[$list<string>, IoError];
$fn:"read_all_stdin"() -> Result[string, IoError];

# Secure zero-echo password entry (disables TTY ECHO, zeroes staging buffer, binds to Tier-1 SRAM)
$fn:"read_password"(string prompt <- "Password: ") -> Result[$tier1_secure_sram[string], IoError];

# Explicit flush & terminal introspection
$fn:"flush"() -> Result[void, IoError];
$fn:"flush_stream"(&mut Writer stream) -> Result[void, IoError];
$fn:"flush_all"() -> Result[void, IoError];
$fn:"is_tty"(i32 fd) -> bool;
$fn:"terminal_size"() -> Result[TerminalSize, IoError];
$fn:"set_buffer_mode"(&mut Writer stream, BufferMode mode, u64 cap_bytes <- 65536) -> Result[void, IoError];
$fn:"tie_stdin_to_stdout"(bool enable) -> void;
```

## 2.3 C `<cstdio>`-Parity Compile-Time-Checked `printf`, `scanf`, Char, Line & Pushback

```vetra
$struct: VaArgs { $field: *void pack_ptr; $field: u32 count; }

# C-style formatted output (format literal verified at compile time against arg arity & dtypes)
$fn:"printf"(str fmt, *args) -> i32;
$fn:"fprintf"(&mut Writer stream, str fmt, *args) -> i32;
$fn:"sprintf"(&mut $buf[u8] dst, str fmt, *args) -> Result[i32, IoError];
$fn:"snprintf"(&mut $buf[u8] dst, u64 max_bytes, str fmt, *args) -> i32;
$fn:"asprintf"(str fmt, *args) -> Result[string, IoError];
$fn:"dprintf"(i32 fd, str fmt, *args) -> i32;
$fn:"vprintf"(str fmt, VaArgs ap) -> i32;
$fn:"vfprintf"(&mut Writer stream, str fmt, VaArgs ap) -> i32;
$fn:"vsprintf"(&mut $buf[u8] dst, str fmt, VaArgs ap) -> Result[i32, IoError];
$fn:"vsnprintf"(&mut $buf[u8] dst, u64 max_bytes, str fmt, VaArgs ap) -> i32;
$fn:"vasprintf"(str fmt, VaArgs ap) -> Result[string, IoError];

# C-style bounds-safe formatted input (auto-flushes stdout for stdin/scanf; returns matched field count or ScanError)
$fn:"scanf"(str fmt, ...&mut any targets) -> Result[u32, ScanError];
$fn:"fscanf"(&mut Reader stream, str fmt, ...&mut any targets) -> Result[u32, ScanError];
$fn:"sscanf"(str src, str fmt, ...&mut any targets) -> Result[u32, ScanError];
$fn:"vscanf"(str fmt, VaArgs targets) -> Result[u32, ScanError];
$fn:"vfscanf"(&mut Reader stream, str fmt, VaArgs targets) -> Result[u32, ScanError];
$fn:"vsscanf"(str src, str fmt, VaArgs targets) -> Result[u32, ScanError];

# Unformatted character, bounded-line, pushback & errno reporting
$fn:"getchar"() -> Result[Option<char32>, IoError];
$fn:"putchar"(char32 ch) -> Result[void, IoError];
$fn:"puts"(str s) -> Result[i32, IoError];
$fn:"fputs"(str s, &mut Writer stream) -> Result[i32, IoError];
$fn:"gets_s"(&mut $buf[u8] dst) -> Result[Option<u64>, IoError];
$fn:"fgets"(&mut $buf[u8] dst, &mut Reader stream) -> Result[Option<u64>, IoError];
$fn:"ungetc_byte"(u8 b, &mut Reader stream) -> Result[void, IoError];
$fn:"getline"(&mut string out, &mut Reader stream) -> Result[u64, IoError];
$fn:"getdelim"(&mut string out, u8 delim, &mut Reader stream) -> Result[u64, IoError];
$fn:"perror"(str prefix) -> void;
```

### Usage Example:
```vetra
at $env:$path::$default <- "std.io.console" get { "print", "println", "input", "printf", "scanf", "flush", "read_line" }

$fn:"main"() -> Result[void, IoError] {
    $var: string node_id <- input(Some("System Ready. Enter node identifier: "))?;
    println("Node ID confirmed:", node_id, sep <- " -> ", flush <- true);

    $var: i32 channel <- 0;
    $var: f64 freq_ghz <- 0.0;
    printf("Enter RF channel and frequency (GHz): ");
    flush()?;
    $match (scanf("%d %lf", &mut channel, &mut freq_ghz)) {
        Ok(cnt) -> println("Scanned {} fields: ch={}, f={:.3f} GHz", cnt, channel, freq_ghz);
        Err(se) -> eprintln("Scan fault [{}]: {}", se.items_matched, se.message);
    }
    $ret Ok(());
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
    $fn:"read"(&mut $buf[u8] target_buffer) -> Result[u64, IoError];
    $fn:"read_exact"(&mut $buf[u8] target_buffer, u64 length) -> Result[void, IoError];
}

$interface: Writer {
    $fn:"write"(&$buf[u8] source_buffer) -> Result[u64, IoError];
    $fn:"write_all"(&$buf[u8] source_buffer) -> Result[void, IoError];
    $fn:"flush"() -> Result[void, IoError];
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

# 6. PYTHON `io` HIERARCHY, `mmap`, `selectors`, BUFFERED I/O & ZERO-COPY SPLICE PIPELINE (`$std::io::buffered`)

Provides ergonomic `BufReader`, `BufWriter`, full Python `io` stdlib parity (`IOBase`, `BufferedReader`, `BufferedWriter`, `BufferedRandom`, `TextIOWrapper`, `BytesIO`, `StringIO`, `SEEK_SET`/`SEEK_CUR`/`SEEK_END`), `mmap.MmapRegion`, and `selectors.DefaultSelector` layered over `AsyncIoRing`:

```vetra
$enum: SeekWhence : u8 { SEEK_SET = 0, SEEK_CUR = 1, SEEK_END = 2 }
$enum: MmapAccess : u8 { ACCESS_READ = 1, ACCESS_WRITE = 2, ACCESS_COPY = 3, ACCESS_DEFAULT = 0 }

$interface: IOBase {
    $fn:"close"() -> Result[void, IoError];
    $fn:"closed"() -> bool;
    $fn:"fileno"() -> Result[i32, IoError];
    $fn:"flush"() -> Result[void, IoError];
    $fn:"isatty"() -> bool;
    $fn:"readable"() -> bool;
    $fn:"writable"() -> bool;
    $fn:"seekable"() -> bool;
    $fn:"seek"(i64 offset, SeekWhence whence <- SeekWhence::SEEK_SET) -> Result[u64, IoError];
    $fn:"tell"() -> Result[u64, IoError];
    $fn:"truncate"(Option[u64] size <- None) -> Result[u64, IoError];
}

$class: "BytesIO" {                            # Python io.BytesIO in-memory binary stream
    $field: $buf[u8] internal_buffer;
    $fn:"new"(Option[&$buf[u8]] initial_bytes <- None) -> BytesIO;
    $fn:"getvalue"() -> &$buf[u8];
    $fn:"getbuffer"() -> &mut $buf[u8];
    $fn:"read"(i64 size <- -1) -> Result[$buf[u8], IoError];
    $fn:"write"(&$buf[u8] b) -> Result[u64, IoError];
    $fn:"seek"(i64 pos, SeekWhence whence <- SeekWhence::SEEK_SET) -> Result[u64, IoError];
    $fn:"tell"() -> u64;
}

$class: "StringIO" {                           # Python io.StringIO in-memory text stream
    $field: string internal_text;
    $field: string newline_mode;
    $fn:"new"(string initial_value <- "", string newline <- "\n") -> StringIO;
    $fn:"getvalue"() -> string;
    $fn:"read"(i64 size <- -1) -> string;
    $fn:"readline"(i64 size <- -1) -> string;
    $fn:"write"(string s) -> u64;
}

$class: "TextIOWrapper" {                      # Python io.TextIOWrapper buffered text codec layer
    $field: string encoding;
    $field: string errors;
    $fn:"wrap"(BufReader[IOBase] buffer, string encoding <- "utf-8", string errors <- "strict", Option[string] newline <- None) -> TextIOWrapper;
    $fn:"reconfigure"(Option[string] encoding, Option[string] errors, Option[string] newline) -> Result[void, IoError];
    $fn:"detach"() -> BufReader[IOBase];
    $fn:"readline"(i64 size <- -1) -> Result[string, IoError];
}

$class: "MmapRegion" {                         # Python mmap.mmap zero-copy region
    $fn:"map_fd"(i32 fileno, u64 length, MmapAccess access <- MmapAccess::ACCESS_DEFAULT, u64 offset <- 0) -> Result[MmapRegion, IoError];
    $fn:"find"(&$buf[u8] sub, u64 start <- 0) -> i64;
    $fn:"rfind"(&$buf[u8] sub, u64 start <- 0) -> i64;
    $fn:"flush"(u64 offset <- 0, u64 size <- 0) -> Result[void, IoError];
    $fn:"resize"(u64 newsize) -> Result[void, IoError];
    $fn:"close"() -> void;
}

$struct: SelectorKey { $field: i32 fd; $field: u32 events; $field: u64 user_data; }

$class: "DefaultSelector" {                    # Python selectors.DefaultSelector (epoll / kqueue / IOCP / io_uring)
    $fn:"register"(i32 fd, u32 events, u64 data) -> Result[SelectorKey, IoError];
    $fn:"unregister"(i32 fd) -> Result[SelectorKey, IoError];
    $fn:"select"(Option[f64] timeout_sec) -> Result[$list<(SelectorKey, u32)>, IoError];
    $fn:"close"() -> void;
}

$class: "BufReader"[R: Reader] {
    $field: R inner;
    $field: $buf[u8] staging_buf;
    $field: u64 pos;
    $field: u64 cap;

    $fn:"with_capacity"(u64 cap_bytes, R reader) -> BufReader[R];
    $fn:"read_until"(u8 delimiter, &mut $buf[u8] out) -> Result[u64, IoError];
    $fn:"fill_buf"() -> Result[&$buf[u8], IoError];
    $fn:"consume"(u64 amt) -> void;
}

$class: "BufWriter"[W: Writer] {
    $field: W inner;
    $field: $buf[u8] staging_buf;
    $fn:"with_capacity"(u64 cap_bytes, W writer) -> BufWriter[W];
    $fn:"write_all"(&$buf[u8] payload) -> Result[void, IoError];
    $fn:"flush"() -> Result[void, IoError];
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
    $enum: { SeekWhence, MmapAccess, BufferMode, ScanErrorKind },
    $var:  { stdin, stdout, stderr },
    $obj:  { Stdin, Stdout, Stderr, StdinLock, StdoutLock, StderrLock, AsyncIoRing, BytesIO, StringIO, TextIOWrapper, MmapRegion, DefaultSelector, BufReader, BufWriter },
    $fn:   { print, println, eprint, eprintln, dbg_print, input, read_line, read_until_delim, read_lines, read_all_stdin, read_password, flush, flush_stream, flush_all, is_tty, terminal_size, set_buffer_mode, tie_stdin_to_stdout, printf, fprintf, sprintf, snprintf, asprintf, dprintf, vprintf, vfprintf, vsprintf, vsnprintf, vasprintf, scanf, fscanf, sscanf, vscanf, vfscanf, vsscanf, getchar, putchar, puts, fputs, gets_s, fgets, ungetc_byte, getline, getdelim, perror },
    $struct: { IoError, ScanError, TerminalSize, VaArgs, AsyncRingConfig, SelectorKey, $state_io_uninit, $state_io_open, $state_io_streaming, $state_io_flushing, $state_io_closed, $state_io_fault },
    $stmac: { io_stream_lifecycle_fsm },
    $pl: { io_uring_sqpoll_pipeline }
}
```

```vetra
at $env:$path::$default <- "std.io" get { "AsyncIoRing", "AsyncRingConfig", "println" }

$fn:"submit_registered_read"(i32 fd, &mut $buf[u8] target) -> Result[u64, IoError] {
    $var: AsyncRingConfig cfg <- AsyncRingConfig { sq_entries: 256, cq_entries: 512, kernel_sqpoll: true, registered_buffers_count: 16 };
    $var: AsyncIoRing ring <- AsyncIoRing.init(cfg)?;
    ring.submit_read(fd, target, 0);
    $ret ring.wait_completion();
}
```

---

# 8. EXTENDED API REFERENCE: ERROR CODES, SAFETY, PLATFORM NOTES & PARITY (`$std::io`)

## 1. Missing `Seeker` & `BufferedRandom` Signatures

```vetra
$interface: Seeker {
    $fn:"seek"(i64 offset, SeekWhence whence <- SeekWhence::SEEK_SET) -> Result[u64, IoError];
    $fn:"stream_position"() -> Result[u64, IoError];
}

$class: "BufferedRandom"[RW: Reader + Writer + Seeker] {
    $fn:"with_capacity"(u64 cap_bytes, RW inner) -> BufferedRandom[RW];
    $fn:"read"(&mut self, &mut $buf[u8] dst) -> Result[u64, IoError];
    $fn:"write"(&mut self, &$buf[u8] src) -> Result[u64, IoError];
    $fn:"seek"(&mut self, i64 offset, SeekWhence whence <- SeekWhence::SEEK_SET) -> Result[u64, IoError];
    $fn:"flush"(&mut self) -> Result[void, IoError];
}
```

## 2. Edge Cases & Buffering Contracts

- **`EINTR` handling**: `read_exact`, `write_all`, `flush`, and `BufReader.fill_buf` automatically retry on `EINTR` (interrupted system call). Raw `Reader.read` / `Writer.write` may return short counts or `Err(EINTR)`.
- **`BufWriter.$drop` flush**: dropping a `BufWriter` flushes buffered bytes to `inner` automatically, but silently discards any flush error; callers requiring guaranteed error detection MUST call `writer.flush()?` before drop.
- **`Stdin` / `Stdout` tie**: when `stdin.tied_to_stdout == true`, reading from `stdin` flushes `stdout` before blocking on `fd 0`, preventing prompt-lost deadlocks.
- **`MmapRegion` bounds**: accessing a memory-mapped file truncated externally triggers a `SIGBUS` trap caught by Vetra's alt-stack signal bridge and translated to `ERR_IO_009`.
- **`read_password` security**: disables TTY `ECHO` via `termios` (POSIX) / `SetConsoleMode` (Windows), restores terminal flags in `$defer` even on `SIGINT`, and zeroes `$tier1_secure_sram` on `$drop`.

## 3. Error Codes (`ERR_IO_001`–`ERR_IO_012`)

| Code | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_IO_001` | `EOF_UNEXPECTED` | `read_exact` reached EOF before `length` bytes were read |
| `ERR_IO_002` | `BROKEN_PIPE` | Write attempted on pipe/socket with closed read end (`EPIPE`) |
| `ERR_IO_003` | `WOULD_BLOCK` | Non-blocking descriptor has no data/space ready (`EAGAIN` / `EWOULDBLOCK`) |
| `ERR_IO_004` | `INTERRUPTED` | Raw I/O interrupted by signal (`EINTR`) |
| `ERR_IO_005` | `INVALID_INPUT_OR_FMT` | Malformed `printf`/`scanf` format or invalid `SeekWhence` offset |
| `ERR_IO_006` | `STREAM_CLOSED` | Read/write/seek attempted after `close()` |
| `ERR_IO_007` | `NOT_SEEKABLE` | `seek()` / `tell()` called on pipe, TTY, or socket (`ESPIPE`) |
| `ERR_IO_008` | `ENCODING_DECODE_ERROR` | `TextIOWrapper` encountered invalid byte sequence under `"strict"` policy |
| `ERR_IO_009` | `MMAP_SIGBUS_TRUNCATED` | `MmapRegion` faulted due to externally truncated backing file |
| `ERR_IO_010` | `SELECTOR_FD_INVALID` | `DefaultSelector.register` given closed or duplicate file descriptor |
| `ERR_IO_011` | `ASYNC_RING_FULL` | `AsyncIoRing` submission queue full (backpressure) |
| `ERR_IO_012` | `TTY_UNAVAILABLE` | `read_password` / `terminal_size` called on non-TTY without fallback |

## 4. Thread-Safety, Platform Notes & Parity

- **Thread-safety**: global `stdin`, `stdout`, and `stderr` are `Send + Sync` (internally locked per call; acquire `stdout.lock()` for multi-line atomic output). `BufReader`, `BufWriter`, `BytesIO`, `StringIO`, and `AsyncIoRing` are `Send` only.
- **Platform notes**: `AsyncIoRing` binds to `io_uring` (Linux >= 5.10), `IOCP` (Windows), and `kqueue` (macOS/BSD). `Stdout` defaults to `LineBuffered` on a TTY and `BlockBuffered` (64 KiB) when piped/redirected.

| Feature | C | C++23 | Python | Rust | Java | Vetra (`$std::io`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Console I/O | `printf` / `scanf` | `std::print` / `cin` | `print` / `input` | `println!` / `stdin` | `System.out` / `Scanner` | `print`, `printf`, `scanf`, `input` |
| Buffered stream | `FILE*` (`setvbuf`) | `streambuf` | `BufferedReader`/`Writer` | `BufReader`/`BufWriter` | `BufferedInputStream` | `BufReader`, `BufWriter`, `BufferMode` |
| In-memory stream | `fmemopen` | `stringstream` | `BytesIO`, `StringIO` | `Cursor<Vec<u8>>` | `ByteArrayOutputStream` | `BytesIO`, `StringIO` |
| Memory-mapped I/O | `mmap` | Boost `mapped_file` | `mmap.mmap` | `memmap2` | `MappedByteBuffer` | `MmapRegion` |
| Event selector | `epoll`/`kqueue` | Boost.Asio | `selectors.DefaultSelector` | `mio` | `Selector` | `DefaultSelector`, `AsyncIoRing` |

## 5. Test & Benchmark Guidance

- **Short-read/EINTR fault injection**: wrap `BytesIO` in a mock `Reader` returning 1–3 bytes per `read()` + sporadic `EINTR` and verify `BufReader.read_until` and `read_exact` reassemble payloads identically.
- **Throughput benchmark**: measure `BufWriter` (64 KiB) vs unbuffered `Writer` on 10⁶ small writes, and `AsyncIoRing` `sq_poll_enabled=true` IOPS.
