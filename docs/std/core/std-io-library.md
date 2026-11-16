# DIRECT INPUT/OUTPUT STANDARD LIBRARY SPECIFICATION ($std::io)

- **NOTE**: This specification defines the complete architecture, types, functions, asynchronous stream protocols, and hardware kernel-bypass hooks for the Vetra Standard Direct I/O Library (`$std::io`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: this document owns *byte/character stream I/O*: the `Reader`/`Writer`/`Seeker`/`BufRead` vocabulary, console streams, buffering, in-memory streams, `mmap`, selectors and the kernel-bypass completion rings. File *paths and file-system operations* (`File`, directories, metadata, locks, NVMe) are in [`std-fs-library.md`](std-fs-library.md); C++-style `iostream` formatting objects (`ios_base`, manipulators, `streambuf`) are in [`std-streams-library.md`](std-streams-library.md); sockets and HTTP are in the net libraries. The legacy ordinals `ERR_IO_001`..`ERR_IO_012` are retired as codes: an I/O failure is the struct [`IoError`](#3-non-blocking-asynchronous-byte-streams-stdiostream) = (`Errc` OS condition, `IoCause` classification, message), see section 8.3. Signatures carry no receiver parameter (owner rule R3-1); bodies reach the instance through `$cslf`.

## Table of contents

1. Architecture & sub-namespace layout (1.1 execution classes and signature convention)
2. Console & terminal I/O (`$std::io::console`): handles, Python-parity functions, C `<cstdio>`-parity `printf`/`scanf`, terminal control
3. Non-blocking asynchronous byte streams (`$std::io::stream`): `IoError`/`IoCause`, `Reader`, `Writer`, `Seeker`, `BufRead`, positional I/O, vectored I/O, adaptors, `copy`
4. Kernel-bypass event notification (`$std::io::async`): `AsyncIoRing`, operations, completion, cancellation
5. State machine lifecycle model (`$stmac`)
6. Python `io` hierarchy, `mmap`, `selectors`, buffered I/O, C `FILE` parity, Java NIO mapping (`$std::io::buffered`)
7. Export declarations (`$export`) & worked examples
8. Extended API reference: seeker/buffered signatures (8.1), contracts (8.2), error model (8.3), thread-safety & platform notes (8.4), parity (8.5), migration (8.6), tests (8.7)
9. Freestanding (no-libc) I/O over raw system calls: layering (9.1), syscall ABI and number tables for x86-64, AArch64, RISC-V 64, x86-32, macOS, Windows (9.2), write and read paths (9.3), per-architecture call sequences (9.4), relation to libc interop (9.5)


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

## 1.1 Execution classes and signature convention

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **ASYNC** | every operation whose data lives behind a descriptor (file, pipe, socket, TTY, device): `Reader.read*`, `Writer.write*`/`flush`, `Seeker.seek`, `BufRead.fill_buf`, `AsyncIoRing.*`, `MmapRegion.flush`, `DefaultSelector.select`, `input`/`read_line`/`scanf` on `stdin` | return `$handle[Result[T, IoError]]` immediately; the routine parks on `await` (or `?` inside an `$async $fn`) and resumes from the ring's `$intr_cycle` completion; **the OS thread never blocks** |
| **COMPUTE** (synchronous, never parks) | in-memory streams (`BytesIO`, `StringIO`, `Cursor`), `BufReader`/`BufWriter` hits that do not touch the inner stream, `format`/`sprintf`/`snprintf`, `is_tty`, `BufferMode` setters, adaptor construction | pure CPU; no syscall; inserts a `$yield` every `2^20` copied bytes |
| **SYNC-GATE** | (1) `flush`/`close` of a `$durable` stream: the strict durability fence (`fsync`/`FlushFileBuffers` plus device FUA acknowledgement); (2) constant-time zeroization of the `read_password` buffer on `$drop`; (3) the top-half ISR acknowledgement inside the ring driver (not callable from user code) | exactly these; no other call in this library is a gate |

**Signature convention**: signatures in sections 2-8 are written with the *awaited* result type (`-> Result[u64, IoError]`) as in the original text; for every ASYNC row above the actual return type is `$handle[Result[u64, IoError]]` and the call is used as `$var: n <- stream.read(&mut buf).await?;` inside an `$async $fn`. A synchronous-looking call at statement level (`println(...)`, `print(...)`) *stages* its bytes into the stream buffer and returns at once (COMPUTE); the actual write is submitted to the ring by the stream's flush policy (`BufferMode`), so `println` never parks the caller, and an error surfaces at the next `flush().await` (or is delivered to `stderr`'s panic hook for `Unbuffered` streams).

## 1.2 Neighbouring libraries and ownership

| Concern | Owner |
| :--- | :--- |
| paths, open modes, metadata, directories, file locks, NVMe passthrough, atomic replace | [`std-fs-library.md`](std-fs-library.md) |
| formatting machinery (`$format`, `{}` specs) used by `println`/`printf` | [`std-strings-and-format-library.md`](std-strings-and-format-library.md) |
| raw system-call transport, libc-free write/read paths, per-OS ABI tables (section 9 here) and the libc-free `printf` engine | section 9 here; [`std-strings-and-format-library.md`](std-strings-and-format-library.md) section 9 |
| C++-style `ostream`/`istream` objects, manipulators, `streambuf` | [`std-streams-library.md`](std-streams-library.md) |
| compression/archive streams layered on `Reader`/`Writer` | [`std-compress-library.md`](std-compress-library.md) |
| sockets, TLS streams | `std/net`, `std/crypto` libraries |
| text encodings (`TextIOWrapper` codecs) | [`std-encoding-library.md`](std-encoding-library.md) |
| `Errc`, `ErrorCode`, `Exception` | [`std-exceptions-library.md`](std-exceptions-library.md) |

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
$fn:"read_lines"() -> Result[$list[string], IoError];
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
$fn:"getchar"() -> Result[Option[char32], IoError];
$fn:"putchar"(char32 ch) -> Result[void, IoError];
$fn:"puts"(str s) -> Result[i32, IoError];
$fn:"fputs"(str s, &mut Writer stream) -> Result[i32, IoError];
$fn:"gets_s"(&mut $buf[u8] dst) -> Result[Option[u64], IoError];
$fn:"fgets"(&mut $buf[u8] dst, &mut Reader stream) -> Result[Option[u64], IoError];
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
        Ok(cnt) => println("Scanned {} fields: ch={}, f={:.3f} GHz", cnt, channel, freq_ghz);
        Err(se) => eprintln("Scan fault [{}]: {}", se.items_matched, se.message);
    }
    $ret Ok(());
}
```

---

# 3. NON-BLOCKING ASYNCHRONOUS BYTE STREAMS ($std::io::stream)

Core streaming interfaces providing zero-copy transfers between memory buffers and descriptors.

```vetra
# Classification of an I/O failure (NOT a registry error enum: the registry code of the failure is the `Errc` it carries)
$enum: IoCause : u8 {
    Os               = 0,   # the Errc is the whole story (ENOENT, EACCES, ...)
    UnexpectedEof    = 1,   # read_exact / framed read hit EOF early (no errno equivalent)
    WriteZero        = 2,   # writer accepted 0 bytes for a non-empty buffer (write_all gives up)
    StreamClosed     = 3,   # operation on a closed stream (Errc::BadFileDescriptor)
    NotSeekable      = 4,   # seek/tell on pipe, TTY, socket (Errc::InvalidSeek)
    InvalidInput     = 5,   # malformed format string, invalid SeekWhence/offset (Errc::InvalidArgument)
    Decode           = 6,   # TextIOWrapper strict decode failure (Errc::IllegalByteSequence)
    MmapTruncated    = 7,   # SIGBUS on a mapping whose file was truncated (Errc::BadAddress)
    RingFull         = 8,   # AsyncIoRing submission queue full (Errc::NoBufferSpace)
    NotATty          = 9,   # TTY-only operation on a non-TTY (Errc::InappropriateIoControlOp)
    Timeout          = 10,  # deadline expired (Errc::TimedOut)
    Cancelled        = 11,  # operation cancelled (Errc::OperationCanceled)
    Interrupted      = 12   # EINTR surfaced by a raw call (Errc::Interrupted)
}

$struct: IoError {
    i32 error_code;                 # raw `Errc` discriminant (POSIX errno value); 0 only with cause != Os
    IoCause cause;
    string message;
    Option[string] path;            # filled by fs-level APIs
}
# Methods: errc() -> Option[Errc]; kind() -> IoCause; is_would_block(); is_interrupted(); is_eof(); into_error_code() -> ErrorCode; Error + Display impls.

$interface: Reader {
    $fn:"read"(&mut $buf[u8] target_buffer) -> Result[u64, IoError];                       # 0 = EOF for non-empty buffers; may return short counts
    $fn:"read_exact"(&mut $buf[u8] target_buffer, u64 length) -> Result[void, IoError];    # IoCause::UnexpectedEof on early EOF
    $fn:"read_to_end"(&mut $buf[u8] out) -> Result[u64, IoError];                          # appends; grows geometrically from 4 KiB in $tier2_dram
    $fn:"read_to_string"(&mut string out) -> Result[u64, IoError];                         # IoCause::Decode on invalid UTF-8
    $fn:"read_vectored"(&mut $list[IoSliceMut] bufs) -> Result[u64, IoError];              # readv / ReadFileScatter
    $fn:"is_read_vectored"() -> bool;
}

$interface: Writer {
    $fn:"write"(&$buf[u8] source_buffer) -> Result[u64, IoError];                          # may write fewer bytes than requested
    $fn:"write_all"(&$buf[u8] source_buffer) -> Result[void, IoError];                     # loops until done, retries EINTR, IoCause::WriteZero on a stuck writer
    $fn:"write_vectored"(&$list[IoSlice] bufs) -> Result[u64, IoError];                    # writev / WriteFileGather
    $fn:"flush"() -> Result[void, IoError];
}

$interface: BufRead: Reader {                                                              # Rust BufRead, Java BufferedReader, Python readline
    $fn:"fill_buf"() -> Result[&$buf[u8], IoError];
    $fn:"consume"(u64 amt) -> void;
    $fn:"read_until"(u8 delim, &mut $buf[u8] out) -> Result[u64, IoError];
    $fn:"read_line"(&mut string out) -> Result[u64, IoError];                              # includes the terminator; handles \n and \r\n
    $fn:"lines"() -> $iter[Result[string, IoError]];                                       # terminators stripped; async stream when the source is async
    $fn:"split"(u8 delim) -> $iter[Result[$buf[u8], IoError]];
    $fn:"skip_until"(u8 delim) -> Result[u64, IoError];
    $fn:"peek"(u64 n) -> Result[&$buf[u8], IoError];                                       # at most buffer capacity
}

$interface: ReadAt  { $fn:"read_at"(&mut $buf[u8] dst, u64 offset) -> Result[u64, IoError]; }      # pread / ReadFile with OVERLAPPED offset: does not move the cursor, safe for concurrent use
$interface: WriteAt { $fn:"write_at"(&$buf[u8] src, u64 offset) -> Result[u64, IoError]; }         # pwrite

$struct: IoSlice    { $field: *const u8 ptr; $field: u64 len; }                            # ABI-compatible with `struct iovec` / WSABUF
$struct: IoSliceMut { $field: *u8 ptr;       $field: u64 len; }
```

## 3.1 Stream adaptors, `copy` and utility streams (all COMPUTE to construct; ASYNC on use)

```vetra
$fn:"copy"[R: Reader, W: Writer](&mut R reader, &mut W writer) -> Result[u64, IoError];           # 64 KiB staging; uses splice/sendfile/copy_file_range/CopyFileEx when both ends are descriptors (zero user-space copy)
$fn:"copy_n"[R: Reader, W: Writer](&mut R reader, &mut W writer, u64 n) -> Result[u64, IoError];
$fn:"empty"() -> Empty;                      # Reader + BufRead that is always at EOF
$fn:"repeat"(u8 b) -> Repeat;                # infinite Reader of one byte value
$fn:"sink"() -> Sink;                        # Writer that discards everything (like /dev/null, never errors)
$fn:"pipe"() -> Result[Tuple[PipeReader, PipeWriter], IoError];       # anonymous kernel pipe (pipe2 O_CLOEXEC | O_NONBLOCK / CreatePipe), ASYNC ends

$class: "Take"[R: Reader]    { $fn:"new"(R inner, u64 limit) -> Take[R];      $fn:"limit"() -> u64; $fn:"into_inner"() -> R; }       # at most `limit` bytes then EOF (Rust Read::take)
$class: "Chain"[A: Reader, B: Reader] { $fn:"new"(A first, B second) -> Chain[A, B]; }                                                      # A then B (Rust chain, Java SequenceInputStream)
$class: "Tee"[R: Reader, W: Writer]   { $fn:"new"(R src, W side) -> Tee[R, W]; }                                                           # every byte read is also written to `side`
$class: "Bytes"[R: Reader]   { $fn:"new"(R inner) -> Bytes[R]; }                                                                           # $iter[Result[u8, IoError]]
$class: "LineWriter"[W: Writer] { $fn:"new"(W inner) -> LineWriter[W]; }                                                                  # flushes at every \n
$class: "Cursor"[T: AsRef[$buf[u8]]] {                                                                                                      # Rust io::Cursor / Python BytesIO view over any buffer
    $fn:"new"(T inner) -> Cursor[T];  $fn:"position"() -> u64;  $fn:"set_position"(u64 pos) -> void;  $fn:"into_inner"() -> T;
}
```
`Cursor`, `Take`, `Chain`, `Tee`, `Bytes`, `Empty`, `Repeat`, `Sink` implement the interfaces they logically can (`Cursor[T]` implements `Reader + BufRead + Seeker`, and `Writer + WriteAt` when `T` is mutable); a `Reader` adaptor over an async source is itself async. `copy` returns the number of bytes copied; on error the already copied prefix stays written and the error carries `bytes_copied` in its message.

---

# 4. KERNEL-BYPASS EVENT NOTIFICATION ($std::io::async)

Direct binding to modern asynchronous OS rings:
- Linux: `io_uring` submission and completion queues (>= 5.10 required; 6.0+ for multishot accept/recv and provided buffer rings; `epoll` + `eventfd` fallback driver on older kernels, same API, lower throughput).
- Windows: I/O Completion Ports (`IOCP`) with `OVERLAPPED` per operation; Registered I/O (`RIO`) for sockets.
- macOS/BSD: `kqueue` (readiness, emulated completions through a worker pool for regular files).

```vetra
$struct: AsyncRingConfig {
    u32 queue_depth;                 # SQ entries (power of two, 1..32768); CQ defaults to 2x
    u32 cq_entries;                  # 0 = 2 * queue_depth
    bool sq_poll_enabled;            # IORING_SETUP_SQPOLL: a kernel thread polls the SQ (no submit syscall)
    u32 sq_thread_idle_ms;           # SQPOLL idle before the poller sleeps (default 1000)
    u32 cpu_affinity;                # pin the SQPOLL thread (u32::MAX = none)
    u32 registered_buffers_count;    # fixed buffers pre-registered (zero-copy, no per-op page pinning)
    u32 registered_files_count;      # fixed file table slots
    bool single_issuer;              # IORING_SETUP_SINGLE_ISSUER: one submitting routine, enables coop taskrun
    bool coop_taskrun;               # completion work runs only at our enter calls (lower jitter)
}

$enum: AsyncOp : u8 {
    Nop = 0, Read = 1, Write = 2, Readv = 3, Writev = 4, Fsync = 5, Fdatasync = 6, Accept = 7, Connect = 8,
    Send = 9, Recv = 10, Openat = 11, Close = 12, Statx = 13, Splice = 14, Timeout = 15, Cancel = 16,
    PollAdd = 17, PollRemove = 18, ProvideBuffers = 19, MultishotAccept = 20, MultishotRecv = 21, LinkTimeout = 22
}

$struct: Completion {                # one CQE
    u64 user_data;                   # token returned by submit_*
    i32 result;                      # bytes transferred or -errno
    u32 flags;                       # MORE (multishot continues), BUFFER (provided-buffer id in upper 16 bits), NOTIF
}

$class: "AsyncIoRing" {
    $field: $buf[u8] submission_queue;
    $field: $buf[u8] completion_queue;

    $fn:"init"(AsyncRingConfig cfg) -> Result[AsyncIoRing, IoError];
    $fn:"submit_read"(i32 fd, &mut $buf[u8] target, u64 offset) -> u64;           # returns the user_data token; COMPUTE (queues an SQE)
    $fn:"submit_write"(i32 fd, &$buf[u8] source, u64 offset) -> u64;
    $fn:"submit_readv"(i32 fd, &mut $list[IoSliceMut] bufs, u64 offset) -> u64;
    $fn:"submit_writev"(i32 fd, &$list[IoSlice] bufs, u64 offset) -> u64;
    $fn:"submit_fsync"(i32 fd, bool datasync) -> u64;                             # the durability fence when the stream is $durable (SYNC-GATE at completion)
    $fn:"submit_accept"(i32 listen_fd, bool multishot) -> u64;
    $fn:"submit_recv"(i32 sock, &mut $buf[u8] target, bool multishot) -> u64;
    $fn:"submit_send"(i32 sock, &$buf[u8] source) -> u64;
    $fn:"submit_timeout"(u64 nanos) -> u64;
    $fn:"link"(u64 first, u64 second) -> void;                                    # IOSQE_IO_LINK: second runs only if first succeeds
    $fn:"cancel"(u64 token) -> u64;                                               # IORING_OP_ASYNC_CANCEL; the cancelled op completes with Errc::OperationCanceled
    $fn:"register_buffers"(&$list[$buf[u8]] bufs) -> Result[void, IoError];
    $fn:"poll_completion"(u32 max_events, u64 timeout_ns) -> u32;                 # drains up to max_events CQEs into the internal ring; 0 = none ready
    $fn:"wait_completion"() -> $handle[Result[Completion, IoError]];              # ASYNC: parks the awaiting routine
    $fn:"drain"(&mut $list[Completion] out) -> u32;
    $fn:"close"() -> Result[void, IoError];
}
```
**Ownership of buffers across a submission**: the buffer passed to `submit_read`/`submit_write` is *borrowed by the ring until its completion is reaped*: the borrow checker keeps the `&mut $buf[u8]` live for that span (the token carries the lifetime), so a buffer cannot be freed or aliased while the kernel may write to it. Cancelling does not end the borrow: it ends when the cancelled op's own completion (with `OperationCanceled` or a short result) is reaped.

**Back-pressure**: when the SQ is full the submission fails with `IoCause::RingFull` (`Errc::NoBufferSpace`; the `submit_*` convenience forms return the sentinel token `u64::MAX`, the `Result`-returning wrappers return the `IoError`); callers either reap completions (`poll_completion`) and retry or size `queue_depth` larger. The ring never grows and never drops a submission silently.

**Completion delivery**: the ring registers an `eventfd` (Linux) / completion port (Windows) with the `$tc` poller, so a completion becomes a `$intr_cycle` wake-up of exactly the routine awaiting that token; the top-half acknowledgement of the device interrupt is the only SYNC-GATE and belongs to the driver (see [`std-interrupts-library.md`](../systems/std-interrupts-library.md)). `DefaultSelector` (section 6) and `AsyncIoRing` share the same poller.

**Registered buffers / files**: `registered_buffers_count > 0` pins the buffers once (`$tier2_dram` pages locked, counted against the `$vmem` pin budget) so each op skips per-I/O page pinning: measured ~10-20 percent lower per-op CPU at 4 KiB; `O_DIRECT` operations require 512 B (or the device's logical block size) alignment of buffer, length and offset, otherwise `Errc::InvalidArgument`.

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

State -> API legality: `read*`/`write*`/`seek` are legal in `$state_io_open` and `$state_io_streaming`; `flush` moves `$state_io_streaming -> $state_io_flushing -> $state_io_open`; `close()` is legal in `$state_io_open` only after any in-flight flush finished (otherwise it first completes the flush; `$drop` of a `BufWriter` does this implicitly and discards the error); any operation in `$state_io_closed` is `IoCause::StreamClosed`; `$state_io_fault` is absorbing for the stream (every later call repeats the first fault so a caller cannot skip over lost data) until `reopen`.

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
    $fn:"select"(Option[f64] timeout_sec) -> Result[$list[(SelectorKey, u32)], IoError];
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

## 6.1 C `<stdio.h>` `FILE` parity (`CFile`)

`CFile` is the `FILE*` surface layered over `$std::fs::File` + `BufReader`/`BufWriter` (one stream object, one buffer, one lock). It exists for line-by-line ports of C code; new code uses `File` + `BufRead`/`Writer` directly.

```vetra
$enum: CFileMode : u8 { R, W, A, RPlus, WPlus, APlus }             # "r" "w" "a" "r+" "w+" "a+" ("b" is ignored: no text/binary distinction)

$class: "CFile" {
    $fn:"fopen"(string path, CFileMode mode) -> $handle[Result[CFile, IoError]];
    $fn:"freopen"(string path, CFileMode mode) -> $handle[Result[void, IoError]];                 # reopens in place (stdin/stdout/stderr redirection)
    $fn:"fclose"() -> $handle[Result[void, IoError]];
    $fn:"fread"(&mut $buf[u8] ptr, u64 size, u64 nmemb) -> $handle[Result[u64, IoError]];         # returns items read; short count + feof()/ferror() distinguish EOF from error
    $fn:"fwrite"(&$buf[u8] ptr, u64 size, u64 nmemb) -> $handle[Result[u64, IoError]];
    $fn:"fgetc"() -> $handle[Result[Option[u8], IoError]];   $fn:"fputc"(u8 c) -> $handle[Result[void, IoError]];
    $fn:"fgets"(&mut $buf[u8] dst) -> $handle[Result[Option[u64], IoError]];   $fn:"fputs"(str s) -> $handle[Result[void, IoError]];
    $fn:"ungetc"(u8 c) -> Result[void, IoError];                                                  # at least 1 byte of pushback guaranteed
    $fn:"fseek"(i64 offset, SeekWhence whence) -> $handle[Result[void, IoError]];   $fn:"ftell"() -> Result[u64, IoError];   $fn:"rewind"() -> $handle[Result[void, IoError]];
    $fn:"fgetpos"() -> Result[FilePos, IoError];   $fn:"fsetpos"(&FilePos pos) -> $handle[Result[void, IoError]];
    $fn:"feof"() -> bool;  $fn:"ferror"() -> bool;  $fn:"clearerr"() -> void;                     # sticky flags, as in C
    $fn:"fflush"() -> $handle[Result[void, IoError]];   $fn:"setvbuf"(BufferMode mode, u64 size) -> Result[void, IoError];
    $fn:"fileno"() -> i32;
    $fn:"flockfile"() -> void;  $fn:"ftrylockfile"() -> bool;  $fn:"funlockfile"() -> void;      # recursive stream lock (the same lock `StdoutLock` uses)
    $fn:"fgetc_unlocked"() -> $handle[Result[Option[u8], IoError]];                               # getc_unlocked family: caller holds flockfile
}
$struct: FilePos { $field: u64 offset; $field: u64 shift_state; }                               # fpos_t (UTF-8 has no shift state: always 0)
$fn:"tmpfile"() -> $handle[Result[CFile, IoError]];                                              # anonymous O_TMPFILE, deleted on close
$fn:"fmemopen"(&mut $buf[u8] buf, CFileMode mode) -> Result[CFile, IoError];                    # memory-backed stream = Cursor
$fn:"open_memstream"() -> Result[Tuple[CFile, MemStreamHandle], IoError];                       # growable memory writer; handle gives the final buffer
```
`remove`, `rename`, `tmpnam` (unsafe, **not provided**: use `tempfile` of `std-fs-library.md`), `popen`/`pclose` (see `$std::process`) are not stream operations and live elsewhere. `gets` (removed from C11) is **not provided**; `gets_s` is the bounded replacement. `feof` becomes true only *after* a read hit EOF (C semantics), never from a peek.

## 6.2 Terminal control (raw mode, ANSI, size events)

```vetra
$struct: TermMode { $field: bool raw; $field: bool echo; $field: bool canonical; $field: bool signals; $field: u8 vmin; $field: u8 vtime; }

$fn:"tty_get_mode"(i32 fd) -> Result[TermMode, IoError];
$fn:"tty_set_mode"(i32 fd, TermMode mode) -> Result[void, IoError];                             # termios tcsetattr / SetConsoleMode
$fn:"with_raw_mode"[R](Fn[() -> R] body) -> Result[R, IoError];                                 # restores the saved mode in $defer, even on panic/SIGINT
$fn:"enable_ansi"() -> Result[bool, IoError];                                                   # Windows: ENABLE_VIRTUAL_TERMINAL_PROCESSING; no-op elsewhere
$fn:"on_resize"() -> $iter[TerminalSize];                                                       # SIGWINCH / WINDOW_BUFFER_SIZE_EVENT as an async stream
$fn:"is_color_supported"() -> bool;                                                              # honours NO_COLOR, CLICOLOR, TERM, isatty
```
All of these are ASYNC where they touch the TTY (`tty_set_mode` is a short `ioctl`, treated as COMPUTE). Raw-mode state is per terminal, not per routine: `with_raw_mode` takes the terminal lock so two routines cannot interleave mode changes.

## 6.3 Python `io` completion, `selectors` constants, Java NIO mapping

```vetra
$class: "RawIOBase" impl IOBase { $fn:"readinto"(&mut $buf[u8] b) -> Result[Option[u64], IoError]; $fn:"readall"() -> Result[$buf[u8], IoError]; }   # Option::None = would block (Python None)
$class: "FileIO"    impl RawIOBase { $fn:"open"(string name, string mode <- "r", bool closefd <- true) -> $handle[Result[FileIO, IoError]]; $fn:"fileno"() -> Result[i32, IoError]; }
$class: "BufferedRWPair"[R: Reader, W: Writer] { $fn:"new"(R reader, W writer, u64 buffer_size <- 8192) -> BufferedRWPair[R, W]; }
$class: "IncrementalNewlineDecoder" { $fn:"new"(Option[string] translate <- $none) -> IncrementalNewlineDecoder; $fn:"decode"(&$buf[u8] input, bool final <- false) -> string; }
$fn:"open"(string file, string mode <- "r", i32 buffering <- -1, Option[string] encoding <- $none, Option[string] errors <- $none, Option[string] newline <- $none, bool closefd <- true) -> $handle[Result[Box[dyn IOBase], IoError]];   # builtin open(): text mode -> TextIOWrapper, "b" -> BufferedReader/Writer/Random
$const: u64 DEFAULT_BUFFER_SIZE <- 131072;        # Python 3.15 default; 64 KiB for Stdout block mode (section 2.1)
$const: u32 EVENT_READ <- 1;    $const: u32 EVENT_WRITE <- 2;      # selectors.EVENT_*
```
`BlockingIOError` is `IoError` with `is_would_block()`; `UnsupportedOperation` is `IoCause::NotSeekable`/`InvalidInput`; `open_code` is `open(path, "rb")` plus the audit hook of the security libraries.

| Java NIO / `java.io` | Vetra | Note |
| :--- | :--- | :--- |
| `InputStream` / `OutputStream` | `Reader` / `Writer` | byte streams |
| `java.io.Reader` / `Writer` (chars) | `TextIOWrapper` over a byte stream | explicit codec |
| `BufferedReader.readLine/lines` | `BufRead.read_line/lines` | |
| `DataInputStream`/`DataOutputStream` | `$std::serialize` binary primitives (`read_u32_be`, `write_f64_le`) | endianness explicit |
| `ByteBuffer` (heap/direct, position/limit/mark) | `$buf[u8]` + `Cursor`; direct = a `$tier2_dram` pinned buffer | no separate flip/clear state machine |
| `FileChannel.read/write/position/transferTo/map` | `ReadAt`/`WriteAt`, `copy` (uses `copy_file_range`/`sendfile`), `MmapRegion` | |
| `AsynchronousFileChannel` + `CompletionHandler` | `$handle[...]` + `await` | futures replace callbacks |
| `Selector`/`SelectionKey` | `DefaultSelector`/`SelectorKey` | |
| `Files.lines/readAllBytes/copy` | `std-fs-library.md` helpers over `BufRead` / `read_to_end` / `copy` | |
| `Scanner` | `scanf`/`sscanf` + `BufRead.lines` + `split_whitespace` | |
| `Console.readPassword` | `read_password` | zeroized secure region |
| `PipedInputStream/PipedOutputStream` | `pipe()` | kernel pipe, no 1024-byte buffer limit |
| `PrintStream` | `StdoutLock` + `println` | |
| `RandomAccessFile` | `File` opened `rw` + `Seeker` + `ReadAt`/`WriteAt` | |

---

# 7. EXPORT DECLARATIONS ($export) & WORKED EXAMPLE

The public API of `$std::io` is exported conforming to the 22-category taxonomy:

```vetra
$export: {
    $enum: { SeekWhence, MmapAccess, BufferMode, ScanErrorKind, IoCause, AsyncOp, CFileMode },
    $var:  { stdin, stdout, stderr },
    $obj:  { Stdin, Stdout, Stderr, StdinLock, StdoutLock, StderrLock, AsyncIoRing, BytesIO, StringIO, TextIOWrapper, MmapRegion, DefaultSelector, BufReader, BufWriter, BufferedRandom, LineWriter, Cursor, Take, Chain, Tee, Bytes, RawIOBase, FileIO, BufferedRWPair, IncrementalNewlineDecoder, CFile },
    $fn:   { print, println, eprint, eprintln, dbg_print, input, read_line, read_until_delim, read_lines, read_all_stdin, read_password, flush, flush_stream, flush_all, is_tty, terminal_size, set_buffer_mode, tie_stdin_to_stdout, printf, fprintf, sprintf, snprintf, asprintf, dprintf, vprintf, vfprintf, vsprintf, vsnprintf, vasprintf, scanf, fscanf, sscanf, vscanf, vfscanf, vsscanf, getchar, putchar, puts, fputs, gets_s, fgets, ungetc_byte, getline, getdelim, perror, copy, copy_n, empty, repeat, sink, pipe, tmpfile, fmemopen, open_memstream, tty_get_mode, tty_set_mode, with_raw_mode, enable_ansi, on_resize, is_color_supported, open },
    $struct: { IoError, ScanError, TerminalSize, VaArgs, AsyncRingConfig, Completion, SelectorKey, IoSlice, IoSliceMut, FilePos, TermMode, $state_io_uninit, $state_io_open, $state_io_streaming, $state_io_flushing, $state_io_closed, $state_io_fault },
    $stmac: { io_stream_lifecycle_fsm },
    $pl: { io_uring_sqpoll_pipeline }
}
```

```vetra
at $env:$path::$default <- "std.io" get { "AsyncIoRing", "AsyncRingConfig", "println" }

$async $fn:"submit_registered_read"(i32 fd, &mut $buf[u8] target) -> Result[u64, IoError] {
    $var: AsyncRingConfig cfg <- AsyncRingConfig { queue_depth: 256, cq_entries: 512, sq_poll_enabled: true, sq_thread_idle_ms: 1000, cpu_affinity: 0xFFFFFFFF, registered_buffers_count: 16, registered_files_count: 0, single_issuer: true, coop_taskrun: true };
    $var: AsyncIoRing ring <- AsyncIoRing.init(cfg)?;
    $var: u64 token <- ring.submit_read(fd, &mut target, 0);          # borrows `target` until the completion is reaped
    $var: Completion cqe <- ring.wait_completion().await?;            # ASYNC: parks this routine only
    if (cqe.user_data != token) { $ret Err(IoError { error_code: 22, cause: IoCause::InvalidInput, message: "foreign completion", path: $none }); }
    if (cqe.result < 0) { $ret Err(IoError { error_code: -cqe.result, cause: IoCause::Os, message: "read failed", path: $none }); }
    $ret Ok(cqe.result as u64);
}
```

---

# 8. EXTENDED API REFERENCE: ERROR MODEL, SAFETY, PLATFORM NOTES & PARITY (`$std::io`)

## 8.1 `Seeker`, `BufferedRandom` and per-method contract table

```vetra
$interface: Seeker {
    $fn:"seek"(i64 offset, SeekWhence whence <- SeekWhence::SEEK_SET) -> Result[u64, IoError];
    $fn:"stream_position"() -> Result[u64, IoError];
    $fn:"rewind"() -> Result[void, IoError];
    $fn:"stream_len"() -> Result[u64, IoError];                                    # seek(End,0) then restore
}

$class: "BufferedRandom"[RW: Reader + Writer + Seeker] {
    $fn:"with_capacity"(u64 cap_bytes, RW inner) -> BufferedRandom[RW];
    $fn:"read"(&mut $buf[u8] dst) -> Result[u64, IoError];
    $fn:"write"(&$buf[u8] src) -> Result[u64, IoError];
    $fn:"seek"(i64 offset, SeekWhence whence <- SeekWhence::SEEK_SET) -> Result[u64, IoError];
    $fn:"flush"() -> Result[void, IoError];
}
```

| API | Class | Completes when | Errors (`Errc` / `IoCause`) |
| :--- | :-: | :--- | :--- |
| `Reader.read` | ASYNC (COMPUTE on memory) | >= 1 byte or EOF (`0`) | `Errc::*`, `Interrupted` retried internally by `read_exact`/`BufRead`, surfaced by raw `read` |
| `Reader.read_exact` | ASYNC | `length` bytes read | `UnexpectedEof` |
| `Writer.write_all` | ASYNC | all bytes accepted by the kernel | `WriteZero`, `BrokenPipe`, `NoSpaceOnDevice` |
| `Writer.flush` | ASYNC; SYNC-GATE only if `$durable` | buffers handed to kernel (and device-acknowledged when `$durable`) | `Os` |
| `Seeker.seek` | COMPUTE for memory, ASYNC for files (lseek is cheap but kept uniform) | position set | `NotSeekable`, `InvalidInput` (negative result) |
| `AsyncIoRing.submit_*` | COMPUTE (queues an SQE) | token returned | `RingFull` |
| `AsyncIoRing.wait_completion` | ASYNC | one CQE available | `Os` (from `-errno`), `Cancelled` |
| `MmapRegion.flush` | ASYNC (msync) | pages written | `Os` |
| `MmapRegion` element access | COMPUTE; may page-fault | resident | SIGBUS -> `MmapTruncated` |
| `DefaultSelector.select` | ASYNC | an event or the timeout | `Os` |
| `read_password` | ASYNC + SYNC-GATE (zeroize on drop) | newline read | `NotATty` |

## 8.2 Edge Cases & Buffering Contracts

- **`EINTR` handling**: `read_exact`, `write_all`, `flush`, and `BufReader.fill_buf` automatically retry on `EINTR` (interrupted system call). Raw `Reader.read` / `Writer.write` may return short counts or `Err(IoCause::Interrupted)`. Because the runtime installs signal handlers with `SA_RESTART` and handles signals on a dedicated alt-stack path, `EINTR` is rare in practice; ring-based I/O never sees it.
- **`BufWriter.$drop` flush**: dropping a `BufWriter` flushes buffered bytes to `inner` automatically, but silently discards any flush error; callers requiring guaranteed error detection MUST call `writer.flush().await?` before drop (the `$drop` flush is best-effort COMPUTE-staged and cannot await).
- **`Stdin` / `Stdout` tie**: when `stdin.tied_to_stdout == true`, reading from `stdin` flushes `stdout` before blocking on `fd 0`, preventing prompt-lost deadlocks.
- **`MmapRegion` bounds**: accessing a memory-mapped file truncated externally triggers a `SIGBUS` trap caught by Vetra's alt-stack signal bridge and translated to `IoError { cause: MmapTruncated, error_code: 14 }` (the access that faulted returns `Err`; the region is poisoned and further access fails fast).
- **`read_password` security**: disables TTY `ECHO` via `termios` (POSIX) / `SetConsoleMode` (Windows), restores terminal flags in `$defer` even on `SIGINT`, and zeroes the secure region (`$tier1_secure_sram`, canonical tier `$tier1_vram` secure partition; see the alias table in `containers-and-constants.md`) on `$drop` with a constant-time wipe.
- **Short writes and `write_all`**: a writer that returns `Ok(0)` for a non-empty buffer is stuck; `write_all` fails with `IoCause::WriteZero` instead of spinning.
- **Reading and writing the same file**: `BufferedRandom` flushes the write buffer before any read that would cross it and discards the read buffer on `seek` (so a `seek(Current(0))` is a flush + discard, not a no-op, as in C `fseek`).
- **Newline translation**: none by default (no text/binary distinction); `TextIOWrapper(newline: Some("\r\n"))` translates explicitly.
- **Line terminators in `BufRead.read_line`**: `\n` and `\r\n` end a line; a lone `\r` does not (use `TextIOWrapper` universal-newline mode for that).
- **EOF is sticky only per call**: a terminal or socket may deliver data after `Ok(0)` (Ctrl-D then more input); `Reader` implementations must not cache EOF unless documented (`BytesIO`/files do not either).
- **Large transfers**: a single `write_all` of > 2 GiB is split into <= `0x7FFFF000`-byte kernel calls (Linux limit) transparently.
- **Standard stream locks**: `stdout.lock()` is held across `await` points only if the guard type is `Send`; the guard is `!Send` by default so a `println` block cannot hold the lock across a suspension (use a local `String` and one `write_all`).

## 8.3 Error model: `IoError` = `Errc` + `IoCause`

I/O does not add a new registry band. The *registry code* of an I/O failure is the `Errc` condition it carries (`E13000 + errno`, band `E13000..E13199`, [`std-exceptions-library.md`](std-exceptions-library.md) section 4.1); `ScanErrorKind` (`E13220..E13239`) remains the only I/O-specific registered enum (formatted-input parse failures). `IoCause` (section 3) is a non-error classification (variants are not `ERR_*` and carry no registry code) used for the failures that have no errno or that callers want to match on without a platform-specific errno. Mapping of the 12 legacy ordinals:

| Legacy ordinal | `IoCause` | `Errc` carried | Trigger |
| :--- | :--- | :--- | :--- |
| `ERR_IO_001` `EOF_UNEXPECTED` | `UnexpectedEof` | (none: `error_code = 0`) | `read_exact` reached EOF before `length` bytes were read |
| `ERR_IO_002` `BROKEN_PIPE` | `Os` | `BrokenPipe` | Write attempted on pipe/socket with closed read end (`EPIPE`) |
| `ERR_IO_003` `WOULD_BLOCK` | `Os` | `ResourceUnavailableTryAgain` | Non-blocking descriptor has no data/space ready (`EAGAIN` / `EWOULDBLOCK`) |
| `ERR_IO_004` `INTERRUPTED` | `Interrupted` | `Interrupted` | Raw I/O interrupted by signal (`EINTR`) |
| `ERR_IO_005` `INVALID_INPUT_OR_FMT` | `InvalidInput` | `InvalidArgument` | Malformed `printf`/`scanf` format or invalid `SeekWhence` offset |
| `ERR_IO_006` `STREAM_CLOSED` | `StreamClosed` | `BadFileDescriptor` | Read/write/seek attempted after `close()` |
| `ERR_IO_007` `NOT_SEEKABLE` | `NotSeekable` | `InvalidSeek` | `seek()` / `tell()` called on pipe, TTY, or socket (`ESPIPE`) |
| `ERR_IO_008` `ENCODING_DECODE_ERROR` | `Decode` | `IllegalByteSequence` | `TextIOWrapper` encountered invalid byte sequence under `"strict"` policy |
| `ERR_IO_009` `MMAP_SIGBUS_TRUNCATED` | `MmapTruncated` | `BadAddress` | `MmapRegion` faulted due to externally truncated backing file |
| `ERR_IO_010` `SELECTOR_FD_INVALID` | `Os` | `BadFileDescriptor` (closed fd) / `FileExists` (duplicate registration) | `DefaultSelector.register` given closed or duplicate file descriptor |
| `ERR_IO_011` `ASYNC_RING_FULL` | `RingFull` | `NoBufferSpace` | `AsyncIoRing` submission queue full (backpressure) |
| `ERR_IO_012` `TTY_UNAVAILABLE` | `NotATty` | `InappropriateIoControlOp` | `read_password` / `terminal_size` called on non-TTY without fallback |

The ordinals are names only (error document section 8.9): they never appear as numeric codes. Matching idiom: `$match err.cause { UnexpectedEof -> ..., Os -> $match err.errc() { Some(Errc::TimedOut) -> ..., _ -> ... }, _ -> ... }`. An `IoError` converts into `ErrorCode` (`system_category`) and into the exception `IoFailure` (a `SystemError`) without loss; `ScanError` is separate (its `ScanErrorKind` is registered, `E13220..E13239`).

## 8.4 Thread-Safety, Platform Notes & `$vmem` tiers

- **Thread-safety**: global `stdin`, `stdout`, and `stderr` are `Send + Sync` (internally locked per call; acquire `stdout.lock()` for multi-line atomic output). `BufReader`, `BufWriter`, `BytesIO`, `StringIO`, and `AsyncIoRing` are `Send` only; `ReadAt`/`WriteAt` implementations on files are `Sync` (positional, cursor-free).
- **Platform notes**: `AsyncIoRing` binds to `io_uring` (Linux >= 5.10), `IOCP` (Windows), and `kqueue` (macOS/BSD). `Stdout` defaults to `LineBuffered` on a TTY and `BlockBuffered` (64 KiB) when piped/redirected.
- **Tiers**: stream buffers (`BufReader`/`BufWriter`, line buffers) live in `$vmem.$tier2_dram`, 64-byte aligned; `AsyncIoRing` SQ/CQ memory is a shared kernel mapping (not in a `$vmem` tier); registered buffers and DMA staging buffers are pinned `$tier2_dram` pages counted against the `$vmem` pin budget; `read_password` uses the secure region alias; `$tier5_storage` mapped files (`MmapRegion`) are page-cache backed and accessed through `O_DIRECT` ASYNC I/O when requested.
- **Windows**: text handles use UTF-8 end-to-end (`SetConsoleCP(65001)` / `WriteConsoleW` transcoding), `\r\n` is *not* injected; `IOCP` handles are opened `FILE_FLAG_OVERLAPPED`; named pipes and sockets share the same `Reader`/`Writer` implementation.
- **macOS/BSD**: regular-file completions are emulated by a small worker pool (kqueue has no file completion); `F_NOCACHE` replaces `O_DIRECT`; `F_FULLFSYNC` is used for `$durable` flushes.
- **ARM64 vs x86-64**: no behavioural difference; page size 16 KiB on Apple silicon changes the `O_DIRECT`/mmap alignment helpers (`page_size()`), never the API.
- **Signals**: `SIGPIPE` is ignored process-wide at startup (writes fail with `BrokenPipe` instead of killing the process); `SIGWINCH` feeds `on_resize()`.

## 8.5 Parity with other standard libraries

| Feature | C | C++23 | Python | Rust | Java | Vetra (`$std::io`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Console I/O | `printf` / `scanf` | `std::print` / `cin` | `print` / `input` | `println!` / `stdin` | `System.out` / `Scanner` | `print`, `printf`, `scanf`, `input` |
| Buffered stream | `FILE*` (`setvbuf`) | `streambuf` | `BufferedReader`/`Writer` | `BufReader`/`BufWriter` | `BufferedInputStream` | `BufReader`, `BufWriter`, `BufferMode` |
| Stream traits | – | `istream`/`ostream` | `RawIOBase`, `BufferedIOBase` | `Read`/`Write`/`Seek`/`BufRead` | `InputStream`/`OutputStream` | `Reader`/`Writer`/`Seeker`/`BufRead` |
| In-memory stream | `fmemopen` | `stringstream` | `BytesIO`, `StringIO` | `Cursor<Vec<u8>>` | `ByteArrayOutputStream` | `BytesIO`, `StringIO`, `Cursor` |
| Memory-mapped I/O | `mmap` | Boost `mapped_file` | `mmap.mmap` | `memmap2` | `MappedByteBuffer` | `MmapRegion` |
| Event selector | `epoll`/`kqueue` | Boost.Asio | `selectors.DefaultSelector` | `mio` | `Selector` | `DefaultSelector`, `AsyncIoRing` |
| Completion rings | `liburing` | Asio `io_uring` backend | `asyncio` (selector loop) | `tokio-uring`, `monoio` | NIO.2 async channels | `AsyncIoRing` |
| Vectored / positional I/O | `readv`/`pread` | – | `os.readv`/`os.pread` | `read_vectored`, `FileExt::read_at` | `FileChannel.read(ByteBuffer[])` | `read_vectored`, `ReadAt`/`WriteAt` |
| Pipes / tee / chain / take | `pipe` | – | `os.pipe` | `os_pipe`, `Chain`, `Take` | `SequenceInputStream`, `PipedStreams` | `pipe`, `Chain`, `Take`, `Tee` |
| Not provided | `gets`, `tmpnam` (unsafe) | locale-dependent formatting here (see streams doc) | `io.text_encoding` warnings, file-descriptor inheritance by default | `std::io::stdio` `set_output_capture` | `System.setOut` global redirection (use `freopen` / explicit stream arguments) | – |

## 8.6 Migration table (C / C++ / Java / Python / Rust -> Vetra)

| Source | Idiom | Vetra |
| :--- | :--- | :--- |
| C | `FILE *f = fopen(p, "rb"); fread(buf, 1, n, f);` | `CFile.fopen(p, CFileMode::R).await?` + `fread(...)`, or `File.open` + `read` |
| C | `fgets(buf, n, stdin)` | `fgets(&mut buf, &mut stdin)` / `stdin.lock().read_line(&mut s)` |
| C | `scanf("%d", &x)` | `scanf("%d", &mut x)` (returns `Result[u32, ScanError]`) |
| C | `write(fd, buf, n)` loop | `Writer.write_all(buf)` |
| C | `readv/writev/pread/pwrite`, `sendfile` | `read_vectored/write_vectored`, `ReadAt/WriteAt`, `copy` |
| C++ | `std::getline(std::cin, s)` | `stdin.lock().read_line(&mut s)` |
| C++ | `std::ifstream f(p); f.read(...)` | `File.open(p).await?` + `Reader.read` |
| Java | `Files.newBufferedReader(p).lines()` | `BufReader::new(File.open(p).await?).lines()` |
| Java | `new Scanner(System.in).nextInt()` | `scanf("%d", &mut x)` |
| Python | `open(p, "rb").read()` | `read_to_end` on `File` / `open(p, "rb")` |
| Python | `for line in f:` | `for await (line in reader.lines())` |
| Python | `sys.stdout.write(s); sys.stdout.flush()` | `stdout.write_str(s); stdout.flush().await?` |
| Python | `io.BytesIO(b)` / `shutil.copyfileobj` | `BytesIO.new(Some(&b))` / `copy(&mut r, &mut w)` |
| Rust | `BufReader::new(File::open(p)?).lines()` | same shape |
| Rust | `io::copy(&mut r, &mut w)?` | `copy(&mut r, &mut w).await?` |

## 8.7 Test & Benchmark Guidance

- **Short-read/EINTR fault injection**: wrap `BytesIO` in a mock `Reader` returning 1–3 bytes per `read()` + sporadic `EINTR` and verify `BufReader.read_until` and `read_exact` reassemble payloads identically.
- **Throughput benchmark**: measure `BufWriter` (64 KiB) vs unbuffered `Writer` on 10⁶ small writes, and `AsyncIoRing` `sq_poll_enabled=true` IOPS.
- **Error-classification tests**: for each row of 8.3 provoke the condition with a real fd (closed pipe -> `BrokenPipe`, truncated mmap -> `MmapTruncated`, `seek` on a pipe -> `NotSeekable`, full SQ -> `RingFull`) and assert both `cause` and `errc()`.
- **Cancellation**: submit a 1 s `Timeout` op, `cancel` it after 1 ms, assert the completion arrives with `Errc::OperationCanceled` within 5 ms and the buffer borrow ends only then.
- **Zero-copy**: `copy(file, socket)` on Linux must issue `sendfile`/`splice` (verify with the syscall tracer: no `read`/`write` of the payload) and reach >= 90 percent of `sendfile` throughput.
- **Durability**: a `$durable` flush followed by a simulated power cut (`fsync` fault-injection layer) never loses acknowledged bytes; a non-durable flush may.
- **Console**: `println` from 8 routines never interleaves within one call; 10⁶ `println` calls <= 2.5 s to `/dev/null` in `BlockBuffered` mode on the reference core.

```vetra
$test: "read_exact_unexpected_eof_and_cause" {
    $var: BytesIO src <- BytesIO.new(Some(b"abc"));
    $var: $buf[u8] dst <- $buf[u8].new(8u);
    $var: IoError e <- src.read_exact(&mut dst, 8u).unwrap_err();
    assert_eq(e.cause, IoCause::UnexpectedEof);
    assert_eq(e.errc(), $none);
}

$test: "seek_on_pipe_is_not_seekable" {
    $var: Tuple[PipeReader, PipeWriter] p <- pipe().unwrap();
    $var: IoError e <- p.0.seek(0, SeekWhence::SEEK_SET).unwrap_err();
    assert_eq(e.cause, IoCause::NotSeekable);
    assert_eq(e.errc(), Some(Errc::InvalidSeek));
}

$async $fn:"copy_file_to_stdout"(string path) -> Result[u64, IoError] {
    $var: File f <- File.open(path, "rb").await?;
    $var: u64 n <- copy(&mut f, &mut stdout).await?;     # sendfile/splice when stdout is a pipe/file
    stdout.flush().await?;
    $ret Ok(n);
}

$bench: "bufwriter_1m_small_writes"(iterations: 5, warmup: 1) {
    $var: BufWriter[Sink] w <- BufWriter.with_capacity(65536u, sink());
    for (i in 0..1_000_000u64) { w.write_all(b"x\n"); }
    black_box(w.flush());
}
```


## 8.8 C `<stdio.h>` lowering onto raw syscalls (freestanding mapping)

This table states what each C stdio function becomes when the `$std::io` layer runs without libc (the Stage-0/1 seed and `$bootstrap` profile forbid libc symbols), and what a hosted C library does for the same call, so the two can be compared with `strace`. Syscall numbers are Linux x86-64 / Linux AArch64 and RISC-V 64 (generic table); both were checked against `asm/unistd_64.h` and `asm-generic/unistd.h`. Per-architecture register conventions: [`../../vetra/vetra-bootstrap-arch-x86-64.md`](../../vetra/vetra-bootstrap-arch-x86-64.md) Sections 1.3.1 and 2.1.1-2.1.3 and [`../../vetra/vetra-bootstrap-arch-aarch64.md`](../../vetra/vetra-bootstrap-arch-aarch64.md) Section 2.1.1.

| C function | Vetra stream operation | Syscall(s) at the bottom | Notes |
| :--- | :--- | :--- | :--- |
| `printf`, `fprintf`, `dprintf` | format into the stream buffer (COMPUTE), flush by `BufferMode` | `write` (`1` / `64`) on the stream's fd | `dprintf(fd, ...)` bypasses the stream buffer (one `write` per call). A freestanding formatter that buffers (`mini_printf` in the x86-64 doc, Section 2.1.3) issues one `write` per flush, not one per character. `%d` is 32-bit, `%ld` 64-bit. |
| `puts`, `putchar`, `fputc`, `fputs` | append bytes (`puts` adds `\n`) | `write` at flush | `stderr` is `Unbuffered`: one `write(2, ...)` per call. |
| `scanf`, `fscanf`, `getchar`, `fgetc`, `fgets`, `getline` | refill the read buffer, then scan or copy | `read` (`0` / `63`) of up to the buffer size | `read` returns `0` at end of input (sets the EOF flag) and `-errno` on failure (sets the error flag); a short read is legal, so `fgets` loops until a newline or the destination is full. Reading from a tied `stdin` flushes `stdout` first. |
| `fopen(path, mode)` | `File.open` then wrap in `CFile` | `openat` (`257` / `56`) with `AT_FDCWD = -100`, flags below, mode `0666` | See the mode table below. A hosted glibc `fopen("t.txt","w")` was observed under `strace` as `openat(AT_FDCWD, "t.txt", O_WRONLY\|O_CREAT\|O_TRUNC, 0666)`; the file mode is `0666` masked by `umask`, not `0644`. |
| `fwrite(ptr, size, n, fp)` | copy `size*n` bytes into the write buffer | `write` at flush or `fclose` | Argument order is `(ptr, size, nmemb, stream)` = `RDI, RSI, RDX, RCX` on System V. Observed: a 29-byte `fwrite` produced a single `write(3, ..., 29)` at `fclose`. Returns the number of items, not bytes. |
| `fread(ptr, size, n, fp)` | copy from the read buffer, refilling as needed | `read` | Observed: a 29-byte `fread` issued one `read(3, ..., 4096)` (glibc reads a whole block); the Vetra buffer size is `BufReader`'s capacity. |
| `fflush` | drain the write buffer | `write` (loop on short writes, retry `-EINTR`) | |
| `fclose` | flush, then release the fd | `write` (if dirty), `close` (`3` / `57`) | Observed order: `write` then `close`. |
| `fseek`, `ftell`, `rewind` | flush (or discard the read buffer), then reposition | `lseek` (`8` / `62`) | `ftell` accounts for buffered but unread bytes. |
| `fileno` | returns the fd | none | |
| `remove` (file) | `$std::fs` removal, not a stream operation | `unlinkat` (`263` / `35`) with `AT_FDCWD` | AArch64 and RISC-V have no `unlink`. |
| `exit` | flush every open stream, then terminate | `write` ..., then `exit_group` (`231` / `94`) | `exit` (`60` / `93`) ends only the calling thread. |

`CFileMode` to `openat` flags (Linux generic values, identical on x86-64, AArch64 and RISC-V 64; checked against `asm-generic/fcntl.h`: `O_WRONLY 1`, `O_RDWR 2`, `O_CREAT 0x40`, `O_EXCL 0x80`, `O_TRUNC 0x200`, `O_APPEND 0x400`):

| Mode | Flags | Value |
| :--- | :--- | :-: |
| `"r"` | `O_RDONLY` | `0x000` |
| `"w"` | `O_WRONLY\|O_CREAT\|O_TRUNC` | `0x241` |
| `"a"` | `O_WRONLY\|O_CREAT\|O_APPEND` | `0x441` |
| `"r+"` | `O_RDWR` | `0x002` |
| `"w+"` | `O_RDWR\|O_CREAT\|O_TRUNC` | `0x242` |
| `"a+"` | `O_RDWR\|O_CREAT\|O_APPEND` | `0x442` |
| `"wx"` / `"w+x"` (C11 exclusive) | the `"w"` / `"w+"` flags plus `O_EXCL` | `0x2C1` / `0x2C2` |

Other Linux ports (MIPS, Alpha, SPARC, PA-RISC) use different numeric values for some of these bits, so the lowering looks the flags up in a per-target table. Buffer defaults of this specification (64 KiB when redirected, line-buffered on a TTY, `stderr` unbuffered; Section 2.1) differ from glibc's block size (the `st_blksize` of the file, typically 4096), so a trace comparison must set the buffer size explicitly.

---

# 9. FREESTANDING (NO-LIBC) I/O OVER RAW SYSTEM CALLS (`$std::io` BOTTOM LAYER)

- **NOTE**: this section specifies how the stream layer of this library bottoms out with **no C library**: the `$bootstrap` profile (Stage 0/1, where `vetra check` forbids libc symbols), static executables and any program that links no `$extern` C runtime. The same API (`Writer`, `Reader`, `BufWriter`, `printf`, `println`) sits on top; only the transport differs. The formatted-output engine that feeds it is specified in [`std-strings-and-format-library.md`](std-strings-and-format-library.md) section 9; the C-ABI bridge for the opposite case (calling a real `printf`) is [`std-clib-library.md`](std-clib-library.md) (sections 7.5 and 9) and is summarised in 9.5.
- **NOTE**: no new error code is introduced. A raw failure is the `Errc` carried by `IoError` (section 8.3); the seed carrier is a negative `int64` (`-errno`, `Errc` band `E13000 + errno`); every code named here (`Errc::Interrupted` 4, `IoError` 5, `BadFileDescriptor` 9, `IsADirectory` 21, `InvalidArgument` 22, `FileTooLarge` 27, `NoSpaceOnDevice` 28, `BrokenPipe` 32, `ValueTooLarge` 75) already exists in [`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md) section 4.1.
- **NOTE (verification status)**: the Linux x86-64, x86-32 and `asm-generic` numbers below were compared with the kernel UAPI headers on the build host (`asm/unistd_64.h`, `asm/unistd_32.h`, `asm-generic/unistd.h`); the x86-64 sequences and the x86-32 `int 0x80` write-and-exit sequence were assembled and executed there (tested snippets: [`../../vetra/x86_64/4-std-core-file-others.md`](../../vetra/x86_64/4-std-core-file-others.md) sections 5.4, 5.5, 5.12, 5.13). AArch64, RISC-V 64, macOS and Windows rows were **not assembled on the host** (no cross assembler, no such OS): they are taken from the kernel/ABI documents and cross-checked against each other, and the AArch64/RISC-V encodings are in [`../../vetra/vetra-bootstrap-arch-aarch64.md`](../../vetra/vetra-bootstrap-arch-aarch64.md) section 2.5. RISC-V 64 is an extra target of the manifest, **not in `targets.md`**; its lowering stays under `PENDING CONVENTION (R2-I1-03)` of the scaffolding document.

## 9.1 Layering of the freestanding stack

| Layer | Contract | Freestanding realisation |
| :-: | :--- | :--- |
| L0 | one kernel call, no retry, no buffer | `$sys_read`/`$sys_write`/`$sys_open`/`$sys_close`/`$sys_mmap`/`$sys_exit` (master document 16.1); result is a count or `-errno` |
| L1 | `Reader.read`/`Writer.write`: short counts allowed, `EINTR` surfaces as `IoCause::Interrupted` | L0 plus translation of `-errno` into `IoError` |
| L2 | `read_exact`, `write_all`, `read_to_end`: retry `EINTR`, loop short counts, `IoCause::WriteZero` when a non-empty write returns 0 | the loops of 9.3 |
| L3 | `BufWriter`/`BufReader` with `BufferMode` | one fixed buffer (seed: 256 bytes on the stack; Stage 2: 64 KiB in `$vmem.$tier2_dram`) |
| L4 | formatted output: spill variadics, walk the format, convert, pad | engine of the format library section 9, rendering into an L3 writer or an in-memory sink |
| L5 | C-parity names: `printf`, `fprintf`, `dprintf`, `puts`, `putchar`, `CFile` | thin wrappers; `dprintf(fd, ...)` is the natural seed entry because it needs no `FILE` object |

The seed implements L0-L2 and a one-buffer L3/L4 fused (the tested x86-64 `vt_dprintf`); `AsyncIoRing` (section 4) replaces L0 from Stage 2 without changing L1-L5 (ASYNC class, section 1.1).

## 9.2 Raw system-call ABI and number tables

| Target | Number in | Arguments | Instruction | Result | Error convention | Registers destroyed |
| :--- | :-: | :--- | :-: | :-: | :--- | :--- |
| Linux x86-64 | `rax` | `rdi, rsi, rdx, r10, r8, r9` | `syscall` | `rax` | `rax` in `[-4095,-1]` is `-errno` | `rcx`, `r11` (and `rax`) |
| Linux AArch64 | `x8` | `x0`-`x5` | `svc #0` | `x0` | `x0` in `[-4095,-1]` is `-errno` | `x0` only |
| Linux RISC-V 64 (extra target) | `a7` | `a0`-`a5` | `ecall` | `a0` | `a0` in `[-4095,-1]` is `-errno` | `a0` only |
| Linux x86 32-bit (legacy, not a Vetra target) | `eax` | `ebx, ecx, edx, esi, edi, ebp` | `int 0x80` | `eax` | `eax` in `[-4095,-1]` is `-errno` | `eax` only |
| macOS x86-64 | `rax` = `0x2000000` or BSD number | `rdi, rsi, rdx, r10, r8, r9` | `syscall` | `rax` | carry flag set, `rax` = positive `errno` | `rcx`, `r11` |
| macOS arm64 | `x16` = BSD number (no class prefix) | `x0`-`x5` | `svc #0x80` | `x0` | carry flag set, `x0` = positive `errno` | `x0`, `x1` |
| Windows x64 | none (numbers change per build) | `kernel32` imports, Microsoft x64 ABI | `call [__imp_...]` | `rax` | zero/`INVALID_HANDLE_VALUE`, cause from `GetLastError` | volatile set `rax, rcx, rdx, r8-r11`, `xmm0-5` |

| Service | Linux x86-64 | Linux AArch64 and RISC-V 64 | Linux x86-32 | macOS x86-64 (add `0x2000000`) | macOS arm64 | Windows x64 |
| :--- | :-: | :-: | :-: | :-: | :-: | :--- |
| `read` | 0 | 63 | 3 | 3 | 3 | `ReadFile` |
| `write` | 1 | 64 | 4 | 4 | 4 | `WriteFile` |
| open | `openat` 257 (`open` 2 exists) | `openat` 56 (no `open`) | `openat` 295 (`open` 5) | `open` 5 | `open` 5 | `CreateFileW` |
| `close` | 3 | 57 | 6 | 6 | 6 | `CloseHandle` |
| `lseek` | 8 | 62 | 19 (`_llseek` 140 for 64-bit offsets) | 199 | 199 | `SetFilePointerEx` |
| `mmap` | 9 | 222 | `mmap2` 192 (offset in 4096-byte pages; old `mmap` 90 takes a struct pointer) | 197 | 197 | `VirtualAlloc` |
| `munmap` | 11 | 215 | 91 | 73 | 73 | `VirtualFree` |
| `exit` (calling thread only) | 60 | 93 | 1 | 1 | 1 | n/a |
| `exit_group` / process exit | 231 | 94 | 252 | `exit` 1 (no thread-group call) | `exit` 1 | `ExitProcess` |
| `writev` | 20 | 66 | 146 | 121 | 121 | `WriteFileGather` |

- **Flag and constant values** (`openat`): `O_RDONLY 0`, `O_WRONLY 1`, `O_RDWR 2`; Linux `O_CREAT 0x40`, `O_EXCL 0x80`, `O_TRUNC 0x200`, `O_APPEND 0x400`, `O_CLOEXEC 0x80000` and `AT_FDCWD = -100` are identical on x86-64, x86-32, AArch64 and RISC-V; macOS has `O_CREAT 0x200`, `O_TRUNC 0x400`, `O_EXCL 0x800`, `O_CLOEXEC 0x1000000` and `AT_FDCWD = -2`. Anonymous mappings: Linux `MAP_PRIVATE|MAP_ANONYMOUS = 0x22`, macOS `MAP_PRIVATE|MAP_ANON = 0x1002`, with `PROT_READ|PROT_WRITE = 3` everywhere. A file created with `0x241` (`O_WRONLY|O_CREAT|O_TRUNC`) and mode `0644` is `0x1A4`.
- **Windows calls** (each call reserves the 32-byte shadow space): `GetStdHandle(-10 / -11 / -12)` for stdin/stdout/stderr; `WriteFile(h, buf, n32, &written, NULL)` and `ReadFile(h, buf, n32, &read, NULL)` have five arguments, the fifth at `[rsp+32]`; `CreateFileW(path16, access, share, NULL, disposition, attributes, NULL)` has seven, arguments 5-7 at `[rsp+32]`, `[rsp+40]`, `[rsp+48]`; the count is a 32-bit `DWORD` (a 64-bit length is split like the `0x7FFFF000` rule of section 8.2); the `W` entry points need UTF-16 (`MultiByteToWideChar` with `CP_UTF8` 65001), so paths are transcoded at the boundary and never injected with `\r\n`.
- **Standard handles**: fds 0, 1, 2 on every POSIX target; on Windows the `HANDLE` is obtained once and cached; a console handle needs `WriteConsoleW` (UTF-16) while a redirected handle accepts `WriteFile` bytes (section 8.4).
- **macOS** raw numbers are stable in practice but not guaranteed; the Stage-1+ default for anything beyond the six intrinsics is the `libSystem` import (arch document of AArch64, section 2.1).

## 9.3 Write and read paths

| Rule | Behaviour | Error mapping |
| :--- | :--- | :--- |
| Short write | loop with the advanced pointer until the requested count is written | none |
| `EINTR` | retry the same call (the count did not advance) | `Errc::Interrupted` only from a raw `Writer.write` |
| Zero return for a non-empty buffer | stop, do not spin | `IoCause::WriteZero`; the seed carrier is `-5` (`Errc::IoError`) |
| Other `-errno` | stop; keep the first error, drop later bytes (sticky) | `IoError { cause: Os, errc }`; surfaced at the next `flush` (section 1.1) |
| `EPIPE` | `SIGPIPE` is ignored (section 8.4), the call fails | `Errc::BrokenPipe` |
| Count above `0x7FFFF000` | split into chunks (Linux limit) | none |
| Read | loop until `0` (EOF); a short read is not EOF | `IoCause::UnexpectedEof` only from `read_exact`; seed `-27` (`Errc::FileTooLarge`) when input remains after a full buffer |
| Default buffering | `Stdout` `BlockBuffered` (no `isatty` in the seed: `ioctl(TCGETS = 0x5401)` is Stage 2), `Stderr` `Unbuffered` | none |

```vetra
# Vetra-0 dialect (master document 2.1): L2 write_all over the L0 intrinsic. Result: bytes written, or -errno.
$fn:"write_all"(int64 fd, ptr data, int64 len) -> int64 {
    $var: int64 left <- len;
    $var: ptr cur <- data;
    $while (left > 0) {
        $var: int64 n <- $sys_write(fd, cur, left);
        $if (n == -4) { $continue; }                    # Errc::Interrupted: retry unchanged
        $if (n < 0) { $ret n; }                         # any other -errno ends the loop
        $if (n == 0) { $ret -5; }                       # stuck writer: IoCause::WriteZero (carrier Errc::IoError)
        cur <- cur + n;
        left <- left - n;
    }
    $ret len;
}
```

```vetra
# Language-1 form of the same rule on top of the L1 interface (section 3); `BufWriter` owns the buffer of L3.
$async $fn:"write_line_stderr"(&mut Writer err, str text) -> Result[void, IoError] {
    err.write_all(text.as_bytes()).await?;               # loops short writes, retries EINTR, WriteZero on a stuck writer
    err.write_all(b"\n").await?;
    $ret Ok(());
}
```

## 9.4 What each architecture needs around the call

| Item | x86-64 (tested) | AArch64 | RISC-V 64 (extra target) |
| :--- | :--- | :--- | :--- |
| entry stack | `rsp` -> `argc`; no `ret` address | `sp` -> `argc` | `sp` -> `argc` |
| stack alignment at an internal call | 16 bytes before `call` | 16 bytes always (`sp` is checked by hardware) | 16 bytes |
| string address | `lea rsi, [rip + sym]` | `adrp x1, sym` + `add x1, x1, :lo12:sym` | `la a1, sym` (auipc + addi pair) |
| write of `n` bytes at `p` to fd | `mov eax,1 ; syscall` | `mov x8,#64 ; svc #0` | `li a7,64 ; ecall` |
| process exit | `mov eax,231 ; syscall` | `mov x8,#94 ; svc #0` | `li a7,94 ; ecall` |
| register that survives the call | all but `rax`, `rcx`, `r11` | all but `x0` | all but `a0` |

The AArch64 and RISC-V rows are **not assembled on the host**; the unassembled sequences are in the AArch64 architecture document section 2.5.

## 9.5 Relation to libc interop (`$extern: "C"`)

A program that links the C runtime can reach a real `printf`; the freestanding stack above does not call it. The two worlds meet only at an `$extern` thunk (clib section 7.5), whose rules are summarised here so that the thunk and the freestanding engine agree on variadic arguments:

| Rule | System V (Linux, macOS x86-64) | Win64 | AAPCS64 Linux | Apple arm64 | RISC-V LP64D |
| :--- | :--- | :--- | :--- | :--- | :--- |
| integer argument registers | `rdi rsi rdx rcx r8 r9` | `rcx rdx r8 r9` | `x0`-`x7` | `x0`-`x7` (named only) | `a0`-`a7` |
| variadic value registers | integers as above, doubles in `xmm0`-`xmm7`, **`al` = number of vector registers used** (an upper bound `<= 8`) | doubles must be **duplicated** into the integer register of the same position; no count register | same registers as a non-variadic call | **all variadic values on the stack** (8-byte slots) | integers and doubles both in `a0`-`a7` (floats travel in integer registers) |
| stack at the `call` | 16-byte aligned (`rsp % 16 == 8` on entry) | 16-byte aligned, **32-byte shadow space** always reserved | 16-byte aligned | 16-byte aligned | 16-byte aligned |
| `va_list` shape | struct `{gp_offset, fp_offset, overflow_arg_area, reg_save_area}`: two areas | `char *` into one contiguous array (home space + stack) | 5-field struct (`stack, gr_top, vr_top, gr_offs, vr_offs`) | `char *` into the stack | `void *` into one contiguous array |
| callee spill | prologue stores `rdi`-`r9` and (when `al != 0`) `xmm0`-`xmm7` into the 176-byte register save area | stores `rcx rdx r8 r9` into the home space, which makes arguments contiguous with the stack | stores `x0`-`x7` and `q0`-`q7` | none (already on the stack) | stores `a0`-`a7` below the stack arguments, contiguous |

Consequence for the freestanding engine: on Win64, Apple arm64 and RISC-V the fixed-index walk is one contiguous array; on System V and AAPCS64 it is a register save area followed by an overflow area, so the tested x86-64 engine switches from the spill slot to `[rbp + 16]` at the fifth variadic value. A thunk that calls a foreign variadic function sets `al` (System V) or mirrors the double (Win64) itself; Vetra code never writes these registers. `Errc` mapping of a foreign `errno` follows clib section 9; no code is added here.

---

## 8.6 Additional Python-parity names (add-only: `errno`, `selectors`, `select`)

### 8.6.1 `errno`

```vetra
$var:   $map[i32, str] errorcode;                       # errno.errorcode: errno number -> symbolic name ("ENOENT"); built from the `Errc` table, platform numbering
$fn:"errno_name"(i32 code) -> Option[str];              # COMPUTE: lookup in errorcode
$fn:"errno_code"(str name) -> Option[i32];              # COMPUTE: inverse ("EAGAIN" -> 11 on Linux)
```
Every `errno.E<NAME>` constant maps to the same-named `Errc` member (`ENOENT` -> `Errc::NoSuchFileOrDirectory`, registry code `E13000 + errno`, see [`std-exceptions-library.md`](std-exceptions-library.md) Section 4.1); constants the target lacks are absent from `errorcode`. Aliases with equal numbers (`EAGAIN`/`EWOULDBLOCK`, `EDEADLK`/`EDEADLOCK`, `ENOTSUP`/`EOPNOTSUPP` on Linux) resolve in `errorcode` to the canonical first name. `errno.errorcode` is read-only. Windows adds the `WSA*` aliases through the same table.

### 8.6.2 `selectors`

```vetra
$class: "BaseSelector" {                                # abstract; trait `Selector`
    $fn:"register"(i32 fd, u32 events, u64 data <- 0u) -> Result[SelectorKey, IoError];
    $fn:"unregister"(i32 fd) -> Result[SelectorKey, IoError];
    $fn:"modify"(i32 fd, u32 events, u64 data <- 0u) -> Result[SelectorKey, IoError];
    $fn:"select"(Option[u64] timeout_ns <- $none) -> $handle[Result[$list[(SelectorKey, u32)], IoError]];     # ASYNC; ns primary; `select(Option[f64] timeout_sec)` stays behind the float gate
    $fn:"close"() -> void;
    $fn:"get_key"(i32 fd) -> Result[SelectorKey, IoError];
    $fn:"get_map"() -> $map[i32, SelectorKey];
}
$class: "SelectSelector"  impl BaseSelector;            # select(2) / Winsock select; fd limit FD_SETSIZE
$class: "PollSelector"    impl BaseSelector;            # poll(2); absent on Windows
$class: "EpollSelector"   impl BaseSelector { $fn:"fileno"() -> i32; }          # Linux epoll
$class: "DevpollSelector" impl BaseSelector { $fn:"fileno"() -> i32; }          # Solaris /dev/poll
$class: "KqueueSelector"  impl BaseSelector { $fn:"fileno"() -> i32; }          # BSD / macOS kqueue
# DefaultSelector (section 6.3) = the most efficient present: Epoll > Kqueue > Devpoll > Poll > Select
$const: u32 EVENT_READ <- 1;  $const: u32 EVENT_WRITE <- 2;                     # already declared in Section 6.3
```
`SelectorKey` (existing) gains the attributes `fileobj` (the registered handle) and `data` as `user_data`; `events` is the registered mask.

### 8.6.3 `select`

```vetra
$fn:"select"(&$list[i32] rlist, &$list[i32] wlist, &$list[i32] xlist, Option[u64] timeout_ns <- $none) -> $handle[Result[($list[i32], $list[i32], $list[i32]), IoError]];
$class: "Poll" { $fn:"register"(i32 fd, u16 eventmask <- POLLIN | POLLPRI | POLLOUT) -> Result[$void, IoError]; $fn:"modify"(i32 fd, u16 eventmask) -> Result[$void, IoError]; $fn:"unregister"(i32 fd) -> Result[$void, IoError]; $fn:"poll"(Option[i64] timeout_ms <- $none) -> $handle[Result[$list[(i32, u16)], IoError]]; }     # select.poll()
$class: "Epoll" { $fn:"new"(i32 sizehint <- -1, i32 flags <- 0) -> Result[Epoll, IoError]; $fn:"close"() -> void; $fn:"closed"() -> bool; $fn:"fileno"() -> i32; $fn:"fromfd"(i32 fd) -> Epoll; $fn:"register"(i32 fd, u32 eventmask <- EPOLLIN | EPOLLPRI | EPOLLOUT) -> Result[$void, IoError]; $fn:"modify"(i32 fd, u32 eventmask) -> Result[$void, IoError]; $fn:"unregister"(i32 fd) -> Result[$void, IoError]; $fn:"poll"(Option[u64] timeout_ns <- $none, i32 maxevents <- -1) -> $handle[Result[$list[(i32, u32)], IoError]]; }
$class: "Devpoll" { same surface as Poll plus close/closed/fileno }                # Solaris only
$class: "Kqueue" { $fn:"new"() -> Result[Kqueue, IoError]; $fn:"close"() -> void; $fn:"closed"() -> bool; $fn:"fileno"() -> i32; $fn:"fromfd"(i32 fd) -> Kqueue; $fn:"control"(&$list[Kevent] changelist, i32 max_events, Option[u64] timeout_ns <- $none) -> $handle[Result[$list[Kevent], IoError]]; }
$struct: Kevent { u64 ident; i16 filter; u16 flags; u32 fflags; i64 data; u64 udata; }
$alias: error <- IoError;                                # select.error
```
Constants (`u32`/`i16`, absent = `0`): `POLLIN POLLPRI POLLOUT POLLERR POLLHUP POLLNVAL POLLRDNORM POLLRDBAND POLLWRNORM POLLWRBAND POLLMSG POLLRDHUP`; `EPOLLIN EPOLLOUT EPOLLPRI EPOLLERR EPOLLHUP EPOLLET EPOLLONESHOT EPOLLEXCLUSIVE EPOLLRDHUP EPOLLRDNORM EPOLLRDBAND EPOLLWRNORM EPOLLWRBAND EPOLLMSG EPOLL_CLOEXEC`; `KQ_FILTER_READ KQ_FILTER_WRITE KQ_FILTER_AIO KQ_FILTER_VNODE KQ_FILTER_PROC KQ_FILTER_SIGNAL KQ_FILTER_TIMER`; `KQ_EV_ADD KQ_EV_DELETE KQ_EV_ENABLE KQ_EV_DISABLE KQ_EV_ONESHOT KQ_EV_CLEAR KQ_EV_SYSFLAGS KQ_EV_FLAG1 KQ_EV_EOF KQ_EV_ERROR`; `KQ_NOTE_DELETE KQ_NOTE_WRITE KQ_NOTE_EXTEND KQ_NOTE_ATTRIB KQ_NOTE_LINK KQ_NOTE_RENAME KQ_NOTE_REVOKE KQ_NOTE_EXIT KQ_NOTE_FORK KQ_NOTE_EXEC KQ_NOTE_PCTRLMASK KQ_NOTE_PDATAMASK KQ_NOTE_TRACK KQ_NOTE_CHILD KQ_NOTE_TRACKERR KQ_NOTE_LOWAT`; `PIPE_BUF`. Platform decision: `Epoll` Linux, `Kqueue`/`Kevent` BSD and macOS, `Devpoll` Solaris/illumos, `Poll` POSIX, `select` everywhere; an absent class is a registered not-implemented error `ERR_IO_UNSUPPORTED_PLATFORM` (PENDING number; carried as `IoCause::Unsupported`, `Errc::OperationNotSupported`). On the Vetra runtime these classes are thin wrappers; the async ring (`AsyncIoRing`) remains the preferred readiness path.

Tests: `errorcode` round trip on every `Errc`; alias canonicalisation; selector register/modify/unregister/select on a pipe pair with each available implementation; `DefaultSelector` choice matches the priority list; `Poll` and `Epoll` `POLLIN` readiness and `EPOLLET` edge behaviour; `select` timeout expiry with empty lists; `Kqueue::control` add/delete on BSD/macOS (SKIP elsewhere).
