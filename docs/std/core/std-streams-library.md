# I/O STREAMS, MANIPULATORS, SYNCSTREAMS & PRINT LIBRARY ($std::streams)

- **NOTE**: This specification defines the complete Stream Input/Output Standard Library (`$std::streams`, aliased as `$std::iostream`) providing native equivalents for `<iosfwd>`, `<ios>`, `<streambuf>`, `<istream>`, `<ostream>`, `<iostream>`, `<fstream>`, `<sstream>`, `<iomanip>`, `<syncstream>`, and `<print>` — layered directly over zero-copy asynchronous `io_uring` / `IOCP` primitives from [`std-io-library.md`](std-io-library.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Core Components | Memory Tier Binding |
| :--- | :--- | :--- | :--- |
| **`$std::streams::core`** | `<iosfwd>`, `<ios>`, `<streambuf>`, `<istream>`, `<ostream>`, `<iostream>` | `IosBase`, `IoStateFlags`, `OpenMode`, `SeekDir`, `BasicStreamBuf`, `IStream`, `OStream`, `IOStream`, `cin`, `cout`, `cerr`, `clog` | `$vmem.$tier2_dram` + Console Ring |
| **`$std::streams::file`** | `<fstream>` | `IFStream`, `OFStream`, `FStream`, `FileBuf` | `$vmem.$tier5_storage` (`$std::fs`) |
| **`$std::streams::mem`** | `<sstream>` | `IStringStream`, `OStringStream`, `StringStream`, `StringBuf` | `$vmem.$tier2_dram` (String buffer) |
| **`$std::streams::manip`** | `<iomanip>` | `setw`, `setprecision`, `setfill`, `setbase`, `fixed`, `scientific`, `hex`, `dec`, `oct`, `boolalpha`, `noboolalpha`, `quoted`, `left`, `right`, `internal` | Stream Format State Struct |
| **`$std::streams::sync`** | `<syncstream>` | `OSyncStream`, `OSyncStreamBuf`, `emit()` | Per-thread buffer -> Mutex target flush |
| **`$std::streams::print`** | `<print>` | `print`, `println`, `vprint_unicode`, `vprint_nonunicode` | Stack 1 KB staging -> OS Write |

---

# 2. CORE STREAM FLAGS, BUFFER & BASE CLASSES (`$std::streams::core`)

## 1. `<iosfwd>` & `<ios>`: State Bitmasks, Open Modes & Format State
```vetra
$enum: IoStateFlags : uint8 {
    GoodBit = 0x00,
    BadBit  = 0x01,                    # Unrecoverable read/write stream error
    EofBit  = 0x02,                    # End-of-stream reached
    FailBit = 0x04                     # Formatting / extraction failure
}

$enum: OpenMode : uint8 {
    In     = 0x01,
    Out    = 0x02,
    Binary = 0x04,
    AtEnd  = 0x08,
    App    = 0x10,
    Trunc  = 0x20,
    NoReplace = 0x40
}

$enum: SeekDir : uint8 {
    Beg = 0,
    Cur = 1,
    End = 2
}

$enum: FormatFlags : uint32 {
    Dec        = 0x0001,
    Oct        = 0x0002,
    Hex        = 0x0004,
    Left       = 0x0008,
    Right      = 0x0010,
    Internal   = 0x0020,
    Fixed      = 0x0040,
    Scientific = 0x0080,
    BoolAlpha  = 0x0100,
    ShowBase   = 0x0200,
    ShowPoint  = 0x0400,
    ShowPos    = 0x0800,
    SkipWs     = 0x1000,
    Uppercase  = 0x2000,
    UnitBuf    = 0x4000
}
```

## 2. `<streambuf>`, `<istream>`, `<ostream>` & `<iostream>`
```vetra
$class: "BasicStreamBuf" {
    $field: $buf[u8]: get_area;
    $field: $buf[u8]: put_area;

    $fn:"sgetc"() -> i32;
    $fn:"sbumpc"() -> i32;
    $fn:"sgetn"(*mut u8 s, u64 count) -> u64;
    $fn:"sputc"(u8 ch) -> i32;
    $fn:"sputn"(*const u8 s, u64 count) -> u64;
    $fn:"pubsync"() -> i32;
    $fn:"pubseekoff"(i64 off, SeekDir way, OpenMode which) -> i64;
}

$class: "IosBase" {
    $field: IoStateFlags state;
    $field: FormatFlags  fmt_flags;
    $field: u32          field_width;
    $field: i32          float_precision;
    $field: char8        fill_char;

    $fn:"good"() -> bool { $ret state == IoStateFlags::GoodBit; }
    $fn:"eof"() -> bool  { $ret (state & IoStateFlags::EofBit) != 0; }
    $fn:"fail"() -> bool { $ret (state & (IoStateFlags::FailBit | IoStateFlags::BadBit)) != 0; }
    $fn:"bad"() -> bool  { $ret (state & IoStateFlags::BadBit) != 0; }
    $fn:"clear"(IoStateFlags flags <- IoStateFlags::GoodBit) -> void;
    $fn:"rdstate"() -> IoStateFlags;
    $fn:"setstate"(IoStateFlags flags) -> void;
}

$class: "IStream" {
    $field: IosBase base;
    $field: *mut BasicStreamBuf sbuf;

    $fn:"get"() -> Result[u8, IoStateFlags];
    $fn:"peek"() -> i32;
    $fn:"getline"(u8 delim <- '\n') -> Result[String, IoStateFlags];
    $fn:"read"(*mut u8 buf, u64 n) -> &mut IStream;
    $fn:"gcount"() -> u64;
    $fn:"ignore"(u64 count <- 1, i32 delim <- -1) -> &mut IStream;
    $fn:"putback"(u8 ch) -> &mut IStream;
    $fn:"sync"() -> i32;
}

$class: "OStream" {
    $field: IosBase base;
    $field: *mut BasicStreamBuf sbuf;

    $fn:"put"(u8 ch) -> &mut OStream;
    $fn:"write"(*const u8 s, u64 count) -> &mut OStream;
    $fn:"flush"() -> &mut OStream;
    $fn:"seekp"(i64 off, SeekDir dir) -> &mut OStream;
    $fn:"tellp"() -> i64;
}

$class: "IOStream" {
    $field: IStream input_half;
    $field: OStream output_half;
}

# Standard Console Stream Singletons (<iostream>)
$var: IStream cin;
$var: OStream cout;
$var: OStream cerr;
$var: OStream clog;

$fn:"sync_with_stdio"(bool sync <- true) -> bool;
```

---

# 3. FILE & STRING STREAMS (`$std::streams::file` & `$std::streams::mem`)

## 1. `<fstream>`: `IFStream`, `OFStream`, `FStream`
```vetra
$class: "IFStream" {
    $field: IStream base_in;
    $fn:"open"(str filename, OpenMode mode <- OpenMode::In) -> Result[void, string];
    $fn:"is_open"() -> bool;
    $fn:"close"() -> void;
}

$class: "OFStream" {
    $field: OStream base_out;
    $fn:"open"(str filename, OpenMode mode <- (OpenMode::Out | OpenMode::Trunc)) -> Result[void, string];
    $fn:"is_open"() -> bool;
    $fn:"close"() -> void;
}

$class: "FStream" {
    $field: IOStream base_io;
    $fn:"open"(str filename, OpenMode mode) -> Result[void, string];
    $fn:"is_open"() -> bool;
    $fn:"close"() -> void;
}
```

## 2. `<sstream>`: `IStringStream`, `OStringStream`, `StringStream`
```vetra
$class: "StringStream" {
    $field: IOStream base_io;
    $field: String internal_buf;

    $fn:"new"(String initial <- String::new()) -> StringStream;
    $fn:"str"() -> StringView;
    $fn:"set_str"(String s) -> void;
    $fn:"view"() -> StringView;
}

$type: IStringStream <- StringStream;
$type: OStringStream <- StringStream;
```

---

# 4. STREAM MANIPULATORS (`$std::streams::manip` — `<iomanip>`)

```vetra
$fn:"setw"(u32 width) -> StreamManip;
$fn:"setprecision"(i32 n) -> StreamManip;
$fn:"setfill"(char8 ch) -> StreamManip;
$fn:"setbase"(u32 base) -> StreamManip;
$fn:"fixed"(&mut OStream os) -> &mut OStream;
$fn:"scientific"(&mut OStream os) -> &mut OStream;
$fn:"hex"(&mut OStream os) -> &mut OStream;
$fn:"dec"(&mut OStream os) -> &mut OStream;
$fn:"oct"(&mut OStream os) -> &mut OStream;
$fn:"boolalpha"(&mut OStream os) -> &mut OStream;
$fn:"noboolalpha"(&mut OStream os) -> &mut OStream;
$fn:"left"(&mut OStream os) -> &mut OStream;
$fn:"right"(&mut OStream os) -> &mut OStream;
$fn:"internal"(&mut OStream os) -> &mut OStream;
$fn:"quoted"(StringView s, char8 delim <- '"', char8 escape <- '\\') -> String;
$fn:"endl"(&mut OStream os) -> &mut OStream;
$fn:"flush"(&mut OStream os) -> &mut OStream;
$fn:"flush_manip"(&mut OStream os) -> &mut OStream;
$fn:"ends"(&mut OStream os) -> &mut OStream;
$fn:"ws"(&mut IStream is) -> &mut IStream;
$fn:"skipws"(&mut IosBase ios) -> &mut IosBase;
$fn:"noskipws"(&mut IosBase ios) -> &mut IosBase;
```

- **Stream Tie & Interop (`$std::io::console` + `$std::clib::stdio`)**: By default `cin.tie(&mut cout)` is active and `sync_with_stdio(true)` synchronizes `cout`/`cin`/`cerr` with `$std::io::console` (`print`, `println`, `input`, `printf`, `scanf`, `flush`) and `$std::clib::stdio` (`c_printf`, `c_scanf`, `c_fflush`), ensuring `cin`/`scanf`/`input` flush `cout`/`stdout` automatically without interleaving.

---

# 5. SYNCHRONIZED STREAMS & C++23 FAST PRINT (`<syncstream>`, `<print>`)

## 1. Thread-Safe Synchronized Wrapper: `OSyncStream` (`<syncstream>`)
Accumulates formatted writes in a thread-local buffer and commits atomically on `emit()` or scope destruction so concurrent `$thread` / `$routine` writes never interleave:

```vetra
$class: "OSyncStream" {
    $field: *mut BasicStreamBuf wrapped_buf;
    $field: String local_staging;
    $field: bool emit_on_sync;

    $fn:"new"(&mut OStream os) -> OSyncStream;
    $fn:"emit"() -> void;
    $fn:"set_emit_on_sync"(bool enable) -> void;
    $fn:"get_wrapped"() -> *mut BasicStreamBuf;
}
```

## 2. Zero-Lock Formatted Printing (`<print>`)
```vetra
$fn:"print"(str fmt, *args) -> void;
$fn:"println"(str fmt, *args) -> void;
$fn:"fprint_stream"(&mut OStream os, str fmt, *args) -> void;
$fn:"vprint_unicode"(StringView fmt, *args) -> void;
$fn:"vprint_nonunicode"(StringView fmt, *args) -> void;
```

---

# 6. FORMAL STATE MACHINE: STREAM BUFFER & SYNC EMIT LIFECYCLE ($stmac)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`.

```vetra
$struct: $state_strm_uninit     { $id: 0; $name: "STREAM_UNBOUND"; }
$struct: $state_strm_buffering  { $id: 1; $name: "STREAM_STAGING_BUFFER"; $bytes_queued: uint64; }
$struct: $state_strm_sync_emit  { $id: 2; $name: "STREAM_ATOMIC_EMITTING"; }
$struct: $state_strm_eof        { $id: 3; $name: "STREAM_EOF_REACHED"; }
$struct: $state_strm_fault      { $id: 4; $name: "STREAM_BAD_FAIL_STATE"; }
$struct: $state_strm_closed     { $id: 5; $name: "STREAM_DESCRIPTOR_CLOSED"; }

$stmac: ($name <- "stream_buffer_flush_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_strm_uninit;

    $transition: ($from <- &$state_strm_uninit, $to <- &$state_strm_buffering, $guard <- (stream_opened == true)) {
        $current_state <- &$state_strm_buffering;
    }
    $transition: ($from <- &$state_strm_buffering, $to <- &$state_strm_sync_emit, $guard <- (flush_or_emit == true)) {
        $current_state <- &$state_strm_sync_emit;
    }
    $transition: ($from <- &$state_strm_sync_emit, $to <- &$state_strm_buffering, $guard <- (emit_succeeded == true)) {
        $current_state <- &$state_strm_buffering;
    }
    $transition: ($from <- &$state_strm_buffering, $to <- &$state_strm_eof, $guard <- (eof_detected == true)) {
        $current_state <- &$state_strm_eof;
    }
    $transition: ($from <- &$state_strm_sync_emit, $to <- &$state_strm_fault, $guard <- (io_write_failed == true)) {
        $current_state <- &$state_strm_fault;
    }
    $transition: ($from <- &$state_strm_eof, $to <- &$state_strm_closed, $guard <- (close_called == true)) {
        $current_state <- &$state_strm_closed;
    }
}
```

---

# 7. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $enum:  { IoStateFlags, OpenMode, SeekDir, FormatFlags },
    $var:   { cin, cout, cerr, clog },
    $struct: { $state_strm_uninit, $state_strm_buffering, $state_strm_sync_emit, $state_strm_eof, $state_strm_fault, $state_strm_closed },
    $obj:   { BasicStreamBuf, IosBase, IStream, OStream, IOStream, IFStream, OFStream, FStream, StringStream, OSyncStream },
    $fn:    { sync_with_stdio, setw, setprecision, setfill, setbase, fixed, scientific, hex, dec, oct, boolalpha, noboolalpha, left, right, internal, quoted, endl, flush, flush_manip, ends, ws, skipws, noskipws, print, println, fprint_stream, vprint_unicode, vprint_nonunicode },
    $stmac: { stream_buffer_flush_fsm }
}
```

---

# 8. PRACTICAL SYNCHRONIZED STREAM & PRINT EXAMPLE

```vetra
at $env:$path::$default <- "std.streams" get { "cout", "OSyncStream", "println" }

$fn:"concurrent_worker_log"(u32 worker_id, f64 throughput_gbps) -> void {
    $var: OSyncStream sync_out <- OSyncStream.new(&mut cout);
    println("[worker={}] sustained_bw={:.2f} GB/s", worker_id, throughput_gbps);
    sync_out.emit();
}
```

---

# 9. EXTENDED API REFERENCE: MANIPULATORS, ERRORS, SAFETY & PARITY (`$std::streams`)

## 1. Manipulator Stickiness & Stream State Rules

- **Non-sticky `setw(n)`**: applies **only** to the next formatted output field and automatically resets `field_width <- 0` afterward.
- **Sticky manipulators**: `setprecision`, `setfill`, `setbase`, `hex`/`dec`/`oct`, `fixed`/`scientific`, `boolalpha`/`noboolalpha`, and `left`/`right`/`internal` persist on `IosBase` until explicitly altered.
- **`endl` vs `'\n'`**: `endl` writes `'\n'` **and** flushes the underlying `BasicStreamBuf` (`pubsync()`), incurring a syscall on every line; prefer `'\n'` or `println` in hot loops.
- **`sync_with_stdio(false)`**: decouples `cin`/`cout`/`cerr`/`clog` from `$std::clib::stdio` synchronization locks, enabling large internal `$vmem.$tier2_dram` buffering (~5×–10× higher throughput).
- **`IoStateFlags` recovery**: once `FailBit` or `EofBit` is set, subsequent reads no-op until `stream.clear()` resets `IoStateFlags::GoodBit`.

## 2. Error Codes (`ERR_STRM_001`–`ERR_STRM_006`)

| Code | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_STRM_001` | `FILE_OPEN_FAILED` | `IFStream`/`OFStream`/`FStream.open()` failed (not found, permissions, `NoReplace` exists) |
| `ERR_STRM_002` | `STREAM_FAIL_OR_EOF` | Extraction failed (`FailBit`) or EOF reached before reading (`EofBit`) |
| `ERR_STRM_003` | `STREAM_BAD_IO` | Underlying `BasicStreamBuf` write/sync returned hardware or OS I/O error (`BadBit`) |
| `ERR_STRM_004` | `INVALID_SEEK_DIR` | `seekp` / `pubseekoff` target offset < 0 or unseekable stream |
| `ERR_STRM_005` | `SYNCSTREAM_EMIT_FAILED` | `OSyncStream.emit()` failed writing to wrapped `BasicStreamBuf` |
| `ERR_STRM_006` | `INVALID_FORMAT_STRING` | Runtime format string mismatch in `vprint_unicode` / `vprint_nonunicode` |

## 3. Thread-Safety, Parity & Test Guidance

- **Thread-safety**: concurrent writes to `cout`/`cerr` without `OSyncStream` are data-race-free at the character/call level when `sync_with_stdio(true)`, but may interleave across calls; `OSyncStream` buffers per-thread in `local_staging` and emits atomically on `emit()` or `$drop`. `IFStream`, `OFStream`, `FStream`, and `StringStream` are `Send` only.

| Feature | C++23 | Python | Rust | Java | Vetra (`$std::streams`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Standard streams | `cin`, `cout`, `cerr`, `clog` | `sys.stdin`/`stdout`/`stderr` | `std::io::stdin`/`stdout` | `System.in`/`out`/`err` | `cin`, `cout`, `cerr`, `clog` |
| File / String streams | `<fstream>`, `<sstream>` | `open()`, `io.StringIO` | `BufReader<File>`, `Cursor` | `FileReader`, `StringWriter` | `IFStream`, `OFStream`, `StringStream` |
| Atomic thread stream | `std::osyncstream` | – | – | – | `OSyncStream` |
| Fast print | `<print>` (`std::println`) | `print()` | `println!` | `PrintStream.printf` | `print`, `println`, `vprint_unicode` |

- **Test guidance**: spawn 16 threads writing 1,000 multi-part lines via `OSyncStream` to a shared `StringStream` and assert zero interleaved lines; test `setw` non-stickiness vs `setprecision` stickiness.
