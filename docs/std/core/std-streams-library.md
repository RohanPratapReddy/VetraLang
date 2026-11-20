# I/O STREAMS, MANIPULATORS, SYNCSTREAMS & PRINT LIBRARY ($std::streams)

- **NOTE**: This specification defines the complete Stream Input/Output Standard Library (`$std::streams`, aliased as `$std::iostream`) providing native equivalents for `<iosfwd>`, `<ios>`, `<streambuf>`, `<istream>`, `<ostream>`, `<iostream>`, `<fstream>`, `<sstream>`, `<spanstream>`, `<iomanip>`, `<syncstream>`, and `<print>` - layered directly over zero-copy asynchronous `io_uring` / `IOCP` primitives from [`std-io-library.md`](std-io-library.md). Rust `std::io` (`Read`/`Write`/`BufRead`/`Cursor`), Python `io` (`TextIOWrapper`, `StringIO`) and Java `java.io` (`Reader`/`Writer`/`PrintStream`/`Scanner`) counterparts are mapped in section 10.3; their *byte-level* abstractions (`Reader`/`Writer` interfaces, `BufReader`/`BufWriter`, `BytesIO`) are owned by `$std::io`, while this library owns the **formatted, stateful, text-oriented stream model** on top of them.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: Vetra has no `<<`/`>>` stream operators (`<<`/`>>` are shifts, `convention operations.md`): formatted insertion/extraction use the named methods `OStream.insert[T]` / `IStream.extract[T]` and manipulators via `apply(...)`; the global-locale machinery of C++ (`imbue`, `std::locale`, facets) is not provided (section 10.3, Not provided): formatting is locale-free and deterministic. Errors are the typed `$enum` `StreamError` (section 10.2). Receivers follow the dominant implicit-receiver `$class` form of this file (gap `R2-A5-02`).

> **PENDING CONVENTION (R2-C2-03)**: the named-method insertion/extraction API (`insert`/`extract`/`apply`) replaces C++ `<<`/`>>` because those operators are shifts in Vetra; an operator spelling is left to the owner.
>
> **PENDING CONVENTION (R2-C2-04)**: device-backed streams expose the get/put *areas* synchronously and the device transfer asynchronously (`$handle`); the owner must confirm that no implicit await is wanted for C++-style `cin` extraction.

## Table of contents

1. Architecture & sub-namespace layout (execution classes)
2. Core stream flags, buffer & base classes (`$std::streams::core`)
3. File & string streams (`$std::streams::file`, `$std::streams::mem`)
4. Stream manipulators (`$std::streams::manip`) and the formatting rules they drive
5. Synchronized streams, stream iterators & C++23 fast print
6. Formal state machine: stream buffer & sync emit lifecycle (`$stmac`)
7. Export declarations (`$export`)
8. Practical stream examples
9. Stream adaptors (`TeeStream`, `LimitedStream`, `ChainStream`)
10. Extended API reference: manipulators, errors, safety & parity

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

| Sub-Namespace | C++ Header Mapping | Core Components | Memory Tier Binding |
| :--- | :--- | :--- | :--- |
| **`$std::streams::core`** | `<iosfwd>`, `<ios>`, `<streambuf>`, `<istream>`, `<ostream>`, `<iostream>` | `IosBase`, `IoStateFlags`, `OpenMode`, `SeekDir`, `BasicStreamBuf`, `IStream`, `OStream`, `IOStream`, `cin`, `cout`, `cerr`, `clog` | `$vmem.$tier2_dram` + Console Ring |
| **`$std::streams::file`** | `<fstream>` | `IFStream`, `OFStream`, `FStream`, `FileBuf` | `$vmem.$tier5_storage` (`$std::fs`) |
| **`$std::streams::mem`** | `<sstream>`, `<spanstream>` | `IStringStream`, `OStringStream`, `StringStream`, `StringBuf`, `ISpanStream`, `OSpanStream` | `$vmem.$tier2_dram` (String buffer) / caller buffer |
| **`$std::streams::manip`** | `<iomanip>` | `setw`, `setprecision`, `setfill`, `setbase`, `fixed`, `scientific`, `hexfloat`, `defaultfloat`, `hex`, `dec`, `oct`, `boolalpha`, `noboolalpha`, `showbase`, `showpos`, `showpoint`, `uppercase`, `unitbuf`, `quoted`, `left`, `right`, `internal` | Stream Format State Struct |
| **`$std::streams::sync`** | `<syncstream>` | `OSyncStream`, `OSyncStreamBuf`, `emit()` | Per-thread buffer -> atomic record append |
| **`$std::streams::print`** | `<print>` | `print`, `println`, `eprint`, `eprintln`, `vprint_unicode`, `vprint_nonunicode` | Stack 1 KB staging -> console ring |
| **`$std::streams::iter`** | `<iterator>` stream iterators | `IStreamIterator`, `OStreamIterator`, `IStreamBufIterator` | none (adaptors) |
| **`$std::streams::adapt`** | (Rust `Read::take/chain`, Unix `tee`) | `TeeStream`, `LimitedStream`, `ChainStream` | none (adaptors) |

## 1.1 Execution classes (hyper-async stream model)

A stream owns a *get area* and a *put area* (buffers). Operations on those areas are plain computation; the transfer between a buffer and a file/pipe/socket/terminal is asynchronous:

| Class | APIs | Rule |
| :-: | :--- | :--- |
| **COMPUTE** | all insertion (`insert`, `put`, `write`, `print*` into the put area), all extraction from already-buffered data (`get`, `peek`, `getline`, `read`, `extract`), state queries (`good/eof/fail/bad`), manipulators, `StringStream`/`SpanStream` entirely | never parks the caller; the put area is a ring that is drained in the background |
| **ASYNC** | buffer refill/drain against a device: `underflow_async`, `fill_async`, `flush` (submits the put area; returns `$handle[Result[void, StreamError]]`), `IFStream.open`/`close`, `read_line_async`, `read_to_end_async`, `seek_async`, `OStream.flush_async`, `OSyncStream.emit_async` over a device | return `$handle[...]`; `await h` parks only the awaiting routine; completion via `$intr_cycle`; the console `cout` put area is drained by one `io_uring` writer routine |
| **SYNC-GATE** | `FStream.fsync_gate()` / `OFStream.durable_flush()` (strict durability fence to `$tier5_storage`) and nothing else | the only strict-durability gate of the library; every other flush is merely *submitted* |

Consequence for the C++-style synchronous entry points: on a *device-backed* input stream (`cin`, `IFStream`, sockets) the plain extraction methods read the get area only; if the area is empty they return `Err(StreamError::ERR_STRM_WOULD_BLOCK)` (status `EofBit` is **not** set) and the caller uses the `*_async` variant or `await stream.fill_async(n)` first. The convenience helpers `read_line_async`, `read_to_end_async` and the `lines()` iterator (section 3.1) do the fill loop for you. `StringStream` never returns `ERR_STRM_WOULD_BLOCK` (its get area is the whole content).

---

# 2. CORE STREAM FLAGS, BUFFER & BASE CLASSES (`$std::streams::core`)

## 2.1 `<iosfwd>` & `<ios>`: State Bitmasks, Open Modes & Format State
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
    UnitBuf    = 0x4000,
    HexFloat   = 0x8000                # Fixed | Scientific together select hexfloat; this value is the explicit alias
}
```

Masks (C++ `ios_base::basefield`, `adjustfield`, `floatfield`): `BaseField = Dec | Oct | Hex`, `AdjustField = Left | Right | Internal`, `FloatField = Fixed | Scientific`. `setf(flags, mask)` clears the mask first; `setf(flags)` only ORs. The default format state of a fresh stream is `Dec | Right | SkipWs`, `width = 0`, `precision = 6`, `fill = ' '`.

The `OpenMode` combinations map to the POSIX/Windows open flags exactly as `fopen`/`<fstream>` (C++ `ios_base::openmode` table):

| `OpenMode` | C `fopen` | POSIX `open` flags | Notes |
| :--- | :-: | :--- | :--- |
| `Out` (or `Out\|Trunc`) | `"w"` | `O_WRONLY\|O_CREAT\|O_TRUNC` | |
| `Out\|App` | `"a"` | `O_WRONLY\|O_CREAT\|O_APPEND` | every write at EOF atomically (`O_APPEND`) |
| `In` | `"r"` | `O_RDONLY` | |
| `In\|Out` | `"r+"` | `O_RDWR` | file must exist |
| `In\|Out\|Trunc` | `"w+"` | `O_RDWR\|O_CREAT\|O_TRUNC` | |
| `In\|Out\|App` | `"a+"` | `O_RDWR\|O_CREAT\|O_APPEND` | reads anywhere, writes at EOF |
| `Out\|NoReplace` | `"wx"` | `O_WRONLY\|O_CREAT\|O_EXCL` | C++23 `noreplace`; fails if the file exists (`ERR_STRM_FILE_OPEN_FAILED`) |
| `... \| Binary` | `"...b"` | same | Vetra streams never translate newlines: `Binary` only disables UTF-8 validation of text extraction |
| `... \| AtEnd` | - | open then seek to end | initial position only |

## 2.2 `<streambuf>`, `<istream>`, `<ostream>` & `<iostream>`

`BasicStreamBuf` is the buffer abstraction every stream wraps. It exposes the C++ three-pointer protocol for the get area `[eback, gptr, egptr)` and put area `[pbase, pptr, epptr)`; device-backed derived buffers override the *hooks* of `StreamBufHooks` (`underflow`, `overflow`, `seekoff`, `sync`, `xsgetn`, `xsputn`, `showmanyc`) and the base class fast paths touch only the pointers (an `sputc` on a non-full put area is a store and a compare: COMPUTE).

```vetra
$trait: StreamBufHooks {
    $fn:"underflow"() -> i32;                                       # refill get area, return next byte or -1 (EOF)
    $fn:"overflow"(i32 ch) -> i32;                                # drain put area then store ch; -1 on failure
    $fn:"pbackfail"(i32 ch) -> i32;                               # putback beyond the get area
    $fn:"seekoff"(i64 off, SeekDir way, OpenMode which) -> i64;   # -1 if unseekable
    $fn:"seekpos"(i64 pos, OpenMode which) -> i64;
    $fn:"sync"() -> i32;                                            # 0 ok, -1 error
    $fn:"showmanyc"() -> i64;                                           # bytes known to be available without refill
    $fn:"xsgetn"(*mut u8 s, u64 count) -> u64;                    # bulk read
    $fn:"xsputn"(*const u8 s, u64 count) -> u64;                  # bulk write
}

$class: "BasicStreamBuf" {
    $field: $buf[u8]: get_area;
    $field: $buf[u8]: put_area;

    # get-area interface (C++ sgetc/sbumpc/snextc/sungetc/sgetn/in_avail)
    $fn:"sgetc"() -> i32;
    $fn:"sbumpc"() -> i32;
    $fn:"snextc"() -> i32;
    $fn:"sungetc"() -> i32;
    $fn:"sputbackc"(u8 ch) -> i32;
    $fn:"in_avail"() -> i64;
    $fn:"sgetn"(*mut u8 s, u64 count) -> u64;
    # put-area interface
    $fn:"sputc"(u8 ch) -> i32;
    $fn:"sputn"(*const u8 s, u64 count) -> u64;
    # positioning / sync
    $fn:"pubsync"() -> i32;
    $fn:"pubseekoff"(i64 off, SeekDir way, OpenMode which) -> i64;
    $fn:"pubseekpos"(i64 pos, OpenMode which) -> i64;
    $fn:"pubsetbuf"(*mut u8 s, i64 n) -> *mut BasicStreamBuf;                # request a user buffer; honoured only before first I/O
}

$class: "IosBase" {
    $field: IoStateFlags state;
    $field: FormatFlags  fmt_flags;
    $field: u32          field_width;
    $field: i32          float_precision;
    $field: char8        fill_char;
    $field: IoStateFlags exception_mask;        # states that convert into $panic-free Err returns -> see below

    $fn:"good"() -> bool { $ret state == IoStateFlags::GoodBit; }
    $fn:"eof"() -> bool  { $ret (state & IoStateFlags::EofBit) != 0; }
    $fn:"fail"() -> bool { $ret (state & (IoStateFlags::FailBit | IoStateFlags::BadBit)) != 0; }
    $fn:"bad"() -> bool  { $ret (state & IoStateFlags::BadBit) != 0; }
    $fn:"clear"(IoStateFlags flags <- IoStateFlags::GoodBit) -> void;
    $fn:"rdstate"() -> IoStateFlags;
    $fn:"setstate"(IoStateFlags flags) -> void;
    $fn:"is_ok"() -> bool;                                                   # !fail(): the C++ `explicit operator bool`
    $fn:"flags"() -> FormatFlags;
    $fn:"setf"(FormatFlags flags, FormatFlags mask <- FormatFlags::Dec) -> FormatFlags;   # returns the previous flags; mask defaults to "none" when omitted by the 1-arg overload
    $fn:"unsetf"(FormatFlags flags) -> void;
    $fn:"width"(u32 w) -> u32;                                              # returns previous
    $fn:"precision"(i32 p) -> i32;
    $fn:"fill"(char8 c) -> char8;
    $fn:"exceptions"(IoStateFlags mask) -> void;                             # when set, a transition into a masked state makes the NEXT fallible call return Err(ERR_STRM_*) instead of only setting the bit
    $fn:"copyfmt"(&IosBase other) -> void;                                  # copies flags, width, precision, fill (not state, not buffer)
}

$class: "IStream" {
    $field: IosBase base;
    $field: *mut BasicStreamBuf sbuf;
    $field: *mut OStream tied;                  # flushed before each extraction (cin.tie(&cout))

    $fn:"get"() -> Result[u8, StreamError];                       # EOF -> Err(ERR_STRM_STREAM_FAIL_OR_EOF) and EofBit|FailBit
    $fn:"peek"() -> i32;                                         # -1 at EOF, sets EofBit only
    $fn:"get_until"(&mut $buf[u8] dst, u8 delim <- '\n') -> Result[u64, StreamError];   # reads up to delim (not consumed); C++ istream::get(char*, n, delim)
    $fn:"getline"(u8 delim <- '\n') -> Result[String, StreamError];                    # consumes the delimiter, does not store it
    $fn:"read"(*mut u8 buf, u64 n) -> &$cslf;              # short read sets EofBit|FailBit, gcount() gives the partial count
    $fn:"readsome"(*mut u8 buf, u64 n) -> u64;                   # only what is buffered: never blocks, never sets EofBit
    $fn:"gcount"() -> u64;
    $fn:"ignore"(u64 count <- 1, i32 delim <- -1) -> &$cslf;
    $fn:"putback"(u8 ch) -> &$cslf;
    $fn:"unget"() -> &$cslf;
    $fn:"tellg"() -> i64;                                        # -1 on failure
    $fn:"seekg"(i64 off, SeekDir dir) -> &$cslf;
    $fn:"sync"() -> i32;
    $fn:"tie"(*mut OStream os) -> *mut OStream;                  # returns the previously tied stream
    $fn:"extract"[T: Extractable]() -> Result[T, StreamError];   # formatted extraction (C++ operator>>): skips whitespace if SkipWs
    $fn:"extract_into"[T: Extractable](&mut T out) -> &$cslf;   # status-style form: sets FailBit on parse failure, leaves `out` unchanged

    # ASYNC (device-backed streams): fill the get area / deliver whole records
    $fn:"fill_async"(u64 min_bytes <- 1) -> $handle[Result[u64, StreamError]];
    $fn:"read_line_async"(u8 delim <- '\n') -> $handle[Result[String, StreamError]];
    $fn:"read_to_end_async"() -> $handle[Result[String, StreamError]];
    $fn:"lines"() -> $iter[Result[String, StreamError]];                                 # generator over getline; pulls with fill loop (parks the awaiting routine only)
}

$class: "OStream" {
    $field: IosBase base;
    $field: *mut BasicStreamBuf sbuf;
    $field: *mut OStream tied;

    $fn:"put"(u8 ch) -> &$cslf;
    $fn:"write"(*const u8 s, u64 count) -> &$cslf;
    $fn:"flush"() -> $handle[Result[void, StreamError]];            # submits the put area; ASYNC; (was synchronous in C++)
    $fn:"flush_nowait"() -> &$cslf;                           # fire-and-forget submit, error surfaces in state bits
    $fn:"seekp"(i64 off, SeekDir dir) -> &$cslf;
    $fn:"tellp"() -> i64;
    $fn:"tie"(*mut OStream os) -> *mut OStream;
    $fn:"insert"[T: Insertable](T value) -> &$cslf;           # formatted insertion (C++ operator<<) honouring IosBase format state
    $fn:"insert_str"(StringView s) -> &$cslf;
    $fn:"apply"(StreamManip m) -> &$cslf;                     # apply a parameterised manipulator: os.apply(setw(8)).insert(x)
    $fn:"apply_fn"(fn(&mut OStream) -> &mut OStream m) -> &$cslf;   # function-style manipulators: os.apply_fn(hex)
}

$class: "IOStream" {
    $field: IStream input_half;
    $field: OStream output_half;
}

$trait: Insertable {                 # formatted insertion hook (C++ operator<< overload / Rust Display / Java toString)
    $fn:"insert_into"(&mut OStream os) -> void;
}
$trait: Extractable {                # formatted extraction hook (C++ operator>>)
    $fn:"extract_from"(&mut IStream is) -> Result[Self, StreamError];
}

# Standard Console Stream Singletons (<iostream>)
$var: IStream cin;
$var: OStream cout;
$var: OStream cerr;
$var: OStream clog;

$fn:"sync_with_stdio"(bool sync <- true) -> bool;
```

Built-in `Insertable`/`Extractable` types: all integer widths, `f32/f64`, `bool`, `char8`, `str`/`String`/`StringView`, raw pointers (`0x...` hex), and any type implementing the trait; unsigned extraction rejects a leading `-` (`FailBit`, value untouched; C++ wraps), integer extraction detects overflow (`FailBit`, value left unchanged; C++ sets `numeric_limits::max`), `bool` extraction accepts `0`/`1` (or `true`/`false` with `BoolAlpha`). `cin` and `cerr` are tied/`UnitBuf` as in C++: `cin.tie == &cout`, `cerr` has `UnitBuf` set and is tied to `&cout`.

`exceptions(mask)` maps the C++ exception-on-state mechanism onto Vetra's error model: no exception is thrown; fallible calls (`get`, `getline`, `extract`) return `Err` as they always do, but with `exception_mask` set the *status-style* calls (`read`, `ignore`, `extract_into`, `insert`) additionally record `ERR_STRM_*` in `base.last_error()` and `OStream.insert` returns without writing once a masked bit is set.

---

# 3. FILE & STRING STREAMS (`$std::streams::file` & `$std::streams::mem`)

## 3.1 `<fstream>`: `IFStream`, `OFStream`, `FStream`
File streams are buffered (default put/get area 64 KiB, `set_buffer(n)` before first I/O, `O_DIRECT` through `OpenMode` extension `Direct = 0x80` with 4 KiB aligned buffers). **`open` is ASYNC** (path resolution and `openat` run on the I/O ring); the stream is in the `FailBit` state until the handle completes.

```vetra
$class: "FileBuf" {
    $fn:"native_handle"() -> i64;                              # fd / HANDLE as integer (for FFI only)
    $fn:"set_buffer"(u64 bytes) -> Result[void, StreamError];
    $fn:"file_size"() -> Result[u64, StreamError];
}

$class: "IFStream" {
    $fn:"new"() -> IFStream;
    $field: IStream base_in;
    $fn:"open"(str filename, OpenMode mode <- OpenMode::In) -> $handle[Result[void, StreamError]];
    $fn:"is_open"() -> bool;
    $fn:"close"() -> $handle[Result[void, StreamError]];       # flushes nothing (read-only); also run by $drop (fire-and-forget)
    $fn:"rdbuf"() -> *mut FileBuf;
    $fn:"seek_async"(i64 off, SeekDir dir) -> $handle[Result[u64, StreamError]];   # drops the get area, repositions
    $fn:"read_to_string_async"(str filename) -> $handle[Result[String, StreamError]];   # open+read+close convenience (Python Path.read_text)
}

$class: "OFStream" {
    $fn:"new"() -> OFStream;
    $field: OStream base_out;
    $fn:"open"(str filename, OpenMode mode <- (OpenMode::Out | OpenMode::Trunc)) -> $handle[Result[void, StreamError]];
    $fn:"is_open"() -> bool;
    $fn:"close"() -> $handle[Result[void, StreamError]];       # drains the put area first; $drop closes fire-and-forget and logs failures
    $fn:"rdbuf"() -> *mut FileBuf;
    $fn:"durable_flush"() -> Result[void, StreamError];        # SYNC-GATE: drain + fdatasync/FlushFileBuffers (strict durability fence)
}

$class: "FStream" {
    $fn:"new"() -> FStream;
    $field: IOStream base_io;
    $fn:"open"(str filename, OpenMode mode) -> $handle[Result[void, StreamError]];
    $fn:"is_open"() -> bool;
    $fn:"close"() -> $handle[Result[void, StreamError]];
    $fn:"rdbuf"() -> *mut FileBuf;
    $fn:"durable_flush"() -> Result[void, StreamError];
}
```

Behaviour: a switch between reading and writing on `FStream` requires a positioning call (`seekg`/`seekp`) or `flush` in between (C11 7.21.5.3 rule; Vetra inserts the implicit `sync` and reports `ERR_STRM_STREAM_BAD_IO` only if the underlying seek fails). `open` of an already-open stream sets `FailBit`. `$drop` of a stream with a non-empty put area submits the remaining bytes and awaits the close inside the destructor *only in non-ISR contexts*; errors during destruction are logged (`$std::log` `WARN`) and cannot be returned, so code that must observe write failure calls `close()` explicitly and awaits it (the C++ `ofstream` destructor-swallows-errors pitfall, Rust `File` drop behaviour).

## 3.2 `<sstream>`: `IStringStream`, `OStringStream`, `StringStream`
```vetra
$class: "StringStream" {
    $field: IOStream base_io;
    $field: String internal_buf;

    $fn:"new"(String initial <- String::new()) -> StringStream;
    $fn:"with_mode"(String initial, OpenMode mode) -> StringStream;      # In / Out / App / AtEnd honoured
    $fn:"str"() -> StringView;
    $fn:"str_move"() -> String;                    # C++20 str() &&: steals the buffer, stream becomes empty
    $fn:"set_str"(String s) -> void;               # replaces content, resets positions and state bits
    $fn:"view"() -> StringView;
    $fn:"rdbuf"() -> *mut BasicStreamBuf;
    $fn:"reserve"(u64 bytes) -> void;
}

$type: IStringStream <- StringStream;
$type: OStringStream <- StringStream;
```

`StringStream` is COMPUTE in every method (there is no device); `IStringStream`/`OStringStream` are aliases kept for source compatibility, with `In`-only/`Out`-only mode set at construction through `with_mode`.

## 3.3 `<spanstream>`: fixed-buffer streams without allocation (C++23)

For `$baremetal`, ISR-adjacent and hot paths that must not allocate:

```vetra
$class: "OSpanStream" {
    $field: OStream base_out;
    $fn:"new"(&mut [u8] buffer) -> OSpanStream;      # writes into the caller's buffer, never grows
    $fn:"span"() -> &[u8];                           # bytes written so far
    $fn:"overflowed"() -> bool;                      # a write did not fit: BadBit set, ERR_STRM_BUFFER_OVERFLOW surfaced
}
$class: "ISpanStream" {
    $field: IStream base_in;
    $fn:"new"(&[u8] buffer) -> ISpanStream;          # reads the caller's buffer
    $fn:"span"() -> &[u8];
}
```

Overflow is reported, never silent truncation: the write that does not fit stores *nothing* (all-or-nothing per `write`/`insert`), sets `BadBit`, and `insert` returns without effect, so a partially formatted number never appears.

---

# 4. STREAM MANIPULATORS (`$std::streams::manip` - `<iomanip>`)

```vetra
$struct: StreamManip { u32 kind; i64 arg; char8 ch; }      # parameterised manipulator value

$fn:"setw"(u32 width) -> StreamManip;
$fn:"setprecision"(i32 n) -> StreamManip;
$fn:"setfill"(char8 ch) -> StreamManip;
$fn:"setbase"(u32 base) -> StreamManip;                    # 8, 10 or 16 (others: FailBit)
$fn:"setiosflags"(FormatFlags flags) -> StreamManip;
$fn:"resetiosflags"(FormatFlags mask) -> StreamManip;
$fn:"fixed"(&mut OStream os) -> &mut OStream;
$fn:"scientific"(&mut OStream os) -> &mut OStream;
$fn:"hexfloat"(&mut OStream os) -> &mut OStream;
$fn:"defaultfloat"(&mut OStream os) -> &mut OStream;
$fn:"hex"(&mut OStream os) -> &mut OStream;
$fn:"dec"(&mut OStream os) -> &mut OStream;
$fn:"oct"(&mut OStream os) -> &mut OStream;
$fn:"boolalpha"(&mut OStream os) -> &mut OStream;
$fn:"noboolalpha"(&mut OStream os) -> &mut OStream;
$fn:"showbase"(&mut OStream os) -> &mut OStream;
$fn:"noshowbase"(&mut OStream os) -> &mut OStream;
$fn:"showpoint"(&mut OStream os) -> &mut OStream;
$fn:"noshowpoint"(&mut OStream os) -> &mut OStream;
$fn:"showpos"(&mut OStream os) -> &mut OStream;
$fn:"noshowpos"(&mut OStream os) -> &mut OStream;
$fn:"uppercase"(&mut OStream os) -> &mut OStream;
$fn:"nouppercase"(&mut OStream os) -> &mut OStream;
$fn:"unitbuf"(&mut OStream os) -> &mut OStream;
$fn:"nounitbuf"(&mut OStream os) -> &mut OStream;
$fn:"left"(&mut OStream os) -> &mut OStream;
$fn:"right"(&mut OStream os) -> &mut OStream;
$fn:"internal"(&mut OStream os) -> &mut OStream;
$fn:"quoted"(StringView s, char8 delim <- '"', char8 escape <- '\\') -> String;
$fn:"endl"(&mut OStream os) -> &mut OStream;               # '\n' + flush_nowait
$fn:"flush"(&mut OStream os) -> &mut OStream;              # submit put area (fire-and-forget form)
$fn:"flush_manip"(&mut OStream os) -> &mut OStream;
$fn:"ends"(&mut OStream os) -> &mut OStream;               # NUL terminator
$fn:"ws"(&mut IStream is) -> &mut IStream;
$fn:"skipws"(&mut IosBase ios) -> &mut IosBase;
$fn:"noskipws"(&mut IosBase ios) -> &mut IosBase;
$fn:"emit_on_flush"(&mut OSyncStream os) -> &mut OSyncStream;
$fn:"noemit_on_flush"(&mut OSyncStream os) -> &mut OSyncStream;
$fn:"flush_emit"(&mut OSyncStream os) -> &mut OSyncStream;
```

- **Stream Tie & Interop (`$std::io::console` + `$std::clib::stdio`)**: By default `cin.tie(&mut cout)` is active and `sync_with_stdio(true)` synchronizes `cout`/`cin`/`cerr` with `$std::io::console` (`print`, `println`, `input`, `printf`, `scanf`, `flush`) and `$std::clib::stdio` (`c_printf`, `c_scanf`, `c_fflush`), ensuring `cin`/`scanf`/`input` flush `cout`/`stdout` automatically without interleaving.

## 4.1 Formatting rules the manipulators drive (normative)

Integers: base from `BaseField` (`dec` default); `showbase` adds `0` (octal, nonzero values) / `0x` (hex; `0X` with `uppercase`); `showpos` adds `+` for non-negative decimal; hex/octal print the two's-complement bit pattern of signed values at their width (C++ `unsigned` conversion), decimal prints the sign. `width` pads to the field using `fill` per `AdjustField`: `Right` (default) pads left, `Left` pads right, `Internal` pads between the sign/base prefix and the digits. `width` then resets to `0`.

Floating point (`precision = p`, default 6):

| Float field | Format | `1234.5678`, p=3 | `0.00012`, p=3 | `1e10`, p=3 |
| :--- | :--- | :--- | :--- | :--- |
| `defaultfloat` (neither) | `%g`-like: p significant digits, trailing zeros dropped (kept with `showpoint`), switches to exponent form when exponent `< -4` or `>= p` | `1.23e+03` | `0.00012` | `1e+10` |
| `fixed` | `%f`: p digits after the point | `1234.568` | `0.000` | `10000000000.000` |
| `scientific` | `%e`: p digits after the point, exponent at least 2 digits | `1.235e+03` | `1.200e-04` | `1.000e+10` |
| `hexfloat` | `%a`: precision ignored unless set explicitly | `0x1.34a456d5cfaadp+10` | `0x1.f75104d551d69p-14` | `0x1.2a05f2p+33` |

Rounding is round-half-to-even on the exact binary value (shortest-correct digit generation is used for `defaultfloat` with no explicit precision call, matching `std::format`/`to_chars`). `NaN` prints `nan` (or `-nan`), infinities `inf`/`-inf` (`INF`/`NAN` with `uppercase`); `showpos` applies to them as to numbers. `bool` prints `0`/`1`, or `true`/`false` with `boolalpha` (fixed English names, no locale). Characters and strings honour `width`/`fill`/`Left|Right` (never `Internal`); strings are padded by Unicode scalar count (not bytes) after UTF-8 validation. Pointers print as `0x` + lowercase hex.

```vetra
$test: "manipulator_formatting_table" {
    $var: StringStream ss <- StringStream.new();
    ss.apply(setw(8)).apply(setfill('*')).insert(42).insert(' ');
    ss.apply_fn(hex).apply_fn(showbase).apply_fn(uppercase).insert(255).insert(' ');
    ss.apply_fn(fixed).apply(setprecision(3)).insert(1234.5678).insert(' ');
    ss.apply_fn(scientific).insert(0.00012);
    assert_eq(ss.str(), "******42 0XFF 1234.568 1.200E-04");      # uppercase is sticky: exponent letter is E
    assert_eq(ss.base_io.output_half.base.field_width, 0u32);       # setw is not sticky
}
```

---

# 5. SYNCHRONIZED STREAMS, STREAM ITERATORS & C++23 FAST PRINT (`<syncstream>`, `<print>`)

## 5.1 Thread-Safe Synchronized Wrapper: `OSyncStream` (`<syncstream>`)
Accumulates formatted writes in a thread-local buffer and commits atomically on `emit()` or scope destruction so concurrent `$thread` / `$routine` writes never interleave. The commit appends the staged bytes to the wrapped buffer's put area as **one record** (a single `fetch_add` on the put cursor plus a copy into the reserved range: wait-free, COMPUTE); all `OSyncStream`s wrapping the same `BasicStreamBuf` share one atomic record sequencer, so records from different threads are totally ordered and each is contiguous.

```vetra
$class: "OSyncStream" {
    $field: *mut BasicStreamBuf wrapped_buf;
    $field: String local_staging;
    $field: bool emit_on_sync;

    $fn:"new"(&OStream os) -> OSyncStream;                    # shared borrow: the commit path is internally synchronised
    $fn:"emit"() -> void;                                     # atomic record commit into the put area; COMPUTE
    $fn:"emit_async"() -> $handle[Result[void, StreamError]]; # commit + submit the put area to the device
    $fn:"set_emit_on_sync"(bool enable) -> void;
    $fn:"get_wrapped"() -> *mut BasicStreamBuf;
    $fn:"insert"[T: Insertable](T value) -> &$cslf; # stages into local_staging (same formatting rules)
    $fn:"apply"(StreamManip m) -> &$cslf;
    $fn:"apply_fn"(fn(&mut OStream) -> &mut OStream m) -> &$cslf;
}
```

An `OSyncStream` that is dropped without `emit()` emits implicitly (C++ semantics); nested `OSyncStream`s over one another merge into the outer one's staging buffer and commit once at the outermost `emit`. A record larger than the put area is committed through the wrapped buffer's `xsputn` slow path while holding the *record sequencer* (a ticket lock that parks only the committing routine), which is the only case where concurrent emitters wait.

## 5.2 Zero-Lock Formatted Printing (`<print>`)
```vetra
$fn:"print"(str fmt, *args) -> void;
$fn:"println"(str fmt, *args) -> void;
$fn:"eprint"(str fmt, *args) -> void;
$fn:"eprintln"(str fmt, *args) -> void;
$fn:"fprint_stream"(&mut OStream os, str fmt, *args) -> void;
$fn:"vprint_unicode"(StringView fmt, *args) -> void;
$fn:"vprint_nonunicode"(StringView fmt, *args) -> void;
$fn:"format_to_stream"(&mut OStream os, str fmt, *args) -> Result[u64, StreamError];   # returns bytes written; fmt errors reported
```

`print*` format into a 1 KiB stack staging buffer (larger results spill to a one-shot heap block), validate the format string against the argument list at compile time when `fmt` is a literal (mismatch = compile error; runtime `fmt` strings fail with `ERR_STRM_INVALID_FORMAT_STRING`), and append the record atomically to the console ring (each `println` is one `OSyncStream`-equivalent record, so lines from different routines never interleave mid-line). The call is COMPUTE; a full console ring (`> 1 MiB` backlog, terminal blocked) applies backpressure by parking the *printing routine only*. `vprint_unicode` transcodes to the console encoding (UTF-16 on a Windows console, UTF-8 elsewhere), and `vprint_nonunicode` writes raw bytes. The format language (`{}`, `{:>8.2f}`, `{0}`, `{name}`) is that of [`std-strings-and-format-library.md`](std-strings-and-format-library.md).

## 5.3 Stream iterators (`<iterator>`)

```vetra
$class: "IStreamIterator"[T: Extractable] {       # input iterator: each next() performs one formatted extraction
    $fn:"new"(&mut IStream is) -> IStreamIterator[T];
    $fn:"next"() -> Option[T];                    # None at EOF or on parse failure (state bits distinguish)
}
$class: "OStreamIterator"[T: Insertable] {        # output iterator: assign appends value + optional delimiter
    $fn:"new"(&mut OStream os, str delim <- "") -> OStreamIterator[T];
    $fn:"push"(T value) -> void;
}
$class: "IStreamBufIterator" {                    # raw-byte input iterator over a BasicStreamBuf (no whitespace skipping)
    $fn:"new"(*mut BasicStreamBuf sb) -> IStreamBufIterator;
    $fn:"next"() -> Option[u8];
}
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
    $enum:  { IoStateFlags, OpenMode, SeekDir, FormatFlags, StreamError },
    $var:   { cin, cout, cerr, clog },
    $struct: { StreamManip, $state_strm_uninit, $state_strm_buffering, $state_strm_sync_emit, $state_strm_eof, $state_strm_fault, $state_strm_closed },
    $obj:   { BasicStreamBuf, StreamBufHooks, IosBase, IStream, OStream, IOStream, Insertable, Extractable, FileBuf, IFStream, OFStream, FStream, StringStream, OSpanStream, ISpanStream, OSyncStream, IStreamIterator, OStreamIterator, IStreamBufIterator, TeeStream, LimitedStream, ChainStream },
    $fn:    { sync_with_stdio, setw, setprecision, setfill, setbase, setiosflags, resetiosflags, fixed, scientific, hexfloat, defaultfloat, hex, dec, oct, boolalpha, noboolalpha, showbase, noshowbase, showpoint, noshowpoint, showpos, noshowpos, uppercase, nouppercase, unitbuf, nounitbuf, left, right, internal, quoted, endl, flush, flush_manip, ends, ws, skipws, noskipws, emit_on_flush, noemit_on_flush, flush_emit, print, println, eprint, eprintln, fprint_stream, vprint_unicode, vprint_nonunicode, format_to_stream, copy_stream },
    $stmac: { stream_buffer_flush_fsm }
}
```

---

# 8. PRACTICAL STREAM EXAMPLES

## 8.1 Synchronized concurrent logging
```vetra
at $env:$path::$default <- "std.streams" get { "cout", "OSyncStream", "println" }

$fn:"concurrent_worker_log"(u32 worker_id, f64 throughput_gbps) -> void {
    $var: OSyncStream sync_out <- OSyncStream.new(&cout);
    sync_out.insert("[worker=").insert(worker_id).insert("] sustained_bw=");
    sync_out.apply_fn(fixed).insert(throughput_gbps).insert(" GB/s\n");
    sync_out.emit();                      # one atomic record: no interleaving with other workers
}
```

## 8.2 Reading a text file line by line (ASYNC refill, bounded memory)
```vetra
at $env:$path::$default <- "std.streams" get { "IFStream", "OpenMode", "StreamError" }

$async $fn:"count_nonblank_lines"(str path) -> Result[u64, StreamError] {
    $var: IFStream f <- IFStream.new();
    await f.open(path, OpenMode::In)?;
    $var: u64 n <- 0u64;
    for (line in f.base_in.lines()) {          # generator: refills the 64 KiB get area on demand, parking only this routine
        if (line?.trim().len() > 0u64) { n += 1u64; }
    }
    await f.close()?;                         # observe close errors explicitly
    $ret Ok(n);
}
```

## 8.3 Parsing with `extract` and status-style recovery
```vetra
$test: "extract_parse_and_recovery" {
    $var: StringStream in <- StringStream.new("12 -7 abc 3.5");
    assert_eq(in.base_io.input_half.extract[i32](), Ok(12));
    assert_eq(in.base_io.input_half.extract[i32](), Ok(-7));
    assert_eq(in.base_io.input_half.extract[i32]().unwrap_err(), StreamError::ERR_STRM_FORMAT_PARSE);   # "abc": FailBit, token not consumed beyond the sign scan
    in.base_io.input_half.base.clear();
    in.base_io.input_half.ignore(4u64, ' ' as i32);                                   # skip "abc "
    assert_eq(in.base_io.input_half.extract[f64](), Ok(3.5));
    assert_eq(in.base_io.input_half.extract[i32]().unwrap_err(), StreamError::ERR_STRM_STREAM_FAIL_OR_EOF);
}
```

## 8.4 Allocation-free formatting into a fixed buffer
```vetra
$fn:"format_header"(&mut [u8] buf, u32 seq, u64 len) -> Result[u64, StreamError] {
    $var: OSpanStream os <- OSpanStream.new(buf);
    os.insert("SEQ=").apply(setw(6)).apply(setfill('0')).insert(seq).insert(" LEN=").insert(len).insert('\n');
    if (os.overflowed()) { $ret Err(StreamError::ERR_STRM_BUFFER_OVERFLOW); }
    $ret Ok(os.span().len() as u64);
}
```

---

# 9. STREAM ADAPTORS (`$std::streams::adapt`)

```vetra
$class: "TeeStream" {                      # duplicates every write to two streams (Unix tee); errors of either side surface
    $fn:"new"(&mut OStream a, &mut OStream b) -> TeeStream;
    $fn:"as_ostream"() -> &mut OStream;
}
$class: "LimitedStream" {                  # Rust Read::take: at most n bytes can be extracted
    $fn:"new"(&mut IStream inner, u64 limit) -> LimitedStream;
    $fn:"remaining"() -> u64;
}
$class: "ChainStream" {                    # Rust Read::chain: first `a` to EOF, then `b`
    $fn:"new"(&mut IStream a, &mut IStream b) -> ChainStream;
}
$fn:"copy_stream"(&mut IStream src, &mut OStream dst, u64 buf_bytes <- 65536) -> $handle[Result[u64, StreamError]];   # ASYNC; splice/sendfile fast path when both ends are files/sockets
```

`copy_stream` uses the zero-copy splice pipeline of [`std-io-library.md`](std-io-library.md) (`sendfile`/`copy_file_range`/`TransmitFile`) when both ends allow it, else a double-buffered read/write loop, and returns the number of bytes copied.

---

# 10. EXTENDED API REFERENCE: MANIPULATORS, ERRORS, SAFETY & PARITY (`$std::streams`)

## 10.1 Manipulator Stickiness & Stream State Rules

- **Non-sticky `setw(n)`**: applies **only** to the next formatted output field and automatically resets `field_width <- 0` afterward.
- **Sticky manipulators**: `setprecision`, `setfill`, `setbase`, `hex`/`dec`/`oct`, `fixed`/`scientific`/`hexfloat`/`defaultfloat`, `boolalpha`/`noboolalpha`, `showbase`, `showpos`, `showpoint`, `uppercase`, `unitbuf`, and `left`/`right`/`internal` persist on `IosBase` until explicitly altered; `quoted` is a pure value transformation (no state).
- **`endl` vs `'\n'`**: `endl` writes `'\n'` **and** submits the underlying put area (`flush_nowait`), costing an `io_uring` submission on every line; prefer `'\n'` or `println` in hot loops.
- **`sync_with_stdio(false)`**: decouples `cin`/`cout`/`cerr`/`clog` from `$std::clib::stdio` synchronization locks, enabling large internal `$vmem.$tier2_dram` buffering (~5x-10x higher throughput); it must be called before the first I/O (afterwards it returns `false` and has no effect).
- **`IoStateFlags` recovery**: once `FailBit` or `EofBit` is set, subsequent reads no-op until `stream.clear()` resets `IoStateFlags::GoodBit`. `peek` at EOF sets only `EofBit`; a failed `get`/`getline`/`extract` sets `EofBit|FailBit` at EOF and `FailBit` on a parse error.
- **Position semantics**: `tellg`/`tellp` return the logical position after buffered I/O; `seekg`/`seekp` clear `EofBit` (C++11) and discard the opposite buffer; seeking an unseekable device (pipe, tty) sets `FailBit` and returns `ERR_STRM_NOT_SEEKABLE` from the Result-returning forms.
- **Text mode**: streams are byte streams with UTF-8 text semantics; there is **no newline translation** (`"\r\n"` is two characters) and **no wide streams** (`wcin`/`wcout`/`wofstream` are not provided): convert with `$std::encoding`. `getline` on `Binary`-mode streams does not validate UTF-8; on text streams invalid UTF-8 returns `ERR_STRM_ENCODING` and sets `FailBit` after consuming the offending line.
- **Default buffering**: `cout` is line-buffered when attached to a TTY and block-buffered (64 KiB) otherwise; `cerr` is `UnitBuf`; `clog` is block-buffered on `cerr`'s descriptor.

## 10.2 Error enum `StreamError` (`E14220..E14239`)

> **Registry note (was R2-C2-01)**: band `E14220..E14239` (`StreamError`) is registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12.

```vetra
@error_band("E14220..E14239")
$enum: StreamError : u16 {
    ERR_STRM_FILE_OPEN_FAILED = 14220,
    ERR_STRM_STREAM_FAIL_OR_EOF = 14221,
    ERR_STRM_STREAM_BAD_IO = 14222,
    ERR_STRM_INVALID_SEEK_DIR = 14223,
    ERR_STRM_SYNCSTREAM_EMIT_FAILED = 14224,
    ERR_STRM_INVALID_FORMAT_STRING = 14225,
    ERR_STRM_WOULD_BLOCK = 14226,
    ERR_STRM_FORMAT_PARSE = 14227,
    ERR_STRM_BUFFER_OVERFLOW = 14228,
    ERR_STRM_ENCODING = 14229
}
```

| Legacy ordinal | Variant | Trigger |
| :--- | :--- | :--- |
| `ERR_STRM_001` | `ERR_STRM_FILE_OPEN_FAILED` | `IFStream`/`OFStream`/`FStream.open()` failed (not found, permissions, `NoReplace` exists, already open) |
| `ERR_STRM_002` | `ERR_STRM_STREAM_FAIL_OR_EOF` | Extraction failed (`FailBit`) or EOF reached before reading (`EofBit`) |
| `ERR_STRM_003` | `ERR_STRM_STREAM_BAD_IO` | Underlying `BasicStreamBuf` write/sync returned hardware or OS I/O error (`BadBit`) |
| `ERR_STRM_004` | `ERR_STRM_INVALID_SEEK_DIR` | `seekp` / `pubseekoff` target offset < 0, invalid `SeekDir`, or unseekable stream |
| `ERR_STRM_005` | `ERR_STRM_SYNCSTREAM_EMIT_FAILED` | `OSyncStream.emit()` failed writing to wrapped `BasicStreamBuf` |
| `ERR_STRM_006` | `ERR_STRM_INVALID_FORMAT_STRING` | Runtime format string mismatch in `print*` / `vprint_unicode` / `vprint_nonunicode` / `format_to_stream` |
| (new) | `ERR_STRM_WOULD_BLOCK` | device-backed get area empty for a synchronous extraction; use `fill_async` |
| (new) | `ERR_STRM_FORMAT_PARSE` | `extract[T]` could not parse a `T` (e.g. `abc` as integer) or the value overflowed `T` |
| (new) | `ERR_STRM_BUFFER_OVERFLOW` | `OSpanStream` / fixed-capacity buffer cannot hold the write (nothing written) |
| (new) | `ERR_STRM_ENCODING` | invalid UTF-8 in a text-mode stream |

`ERR_STRM_INVALID_SEEK_DIR` also serves as the "not seekable" outcome (the former `ERR_STRM_004` text covered both). The ordinals are names only (error document section 8.9).

## 10.3 Thread-Safety, Parity, Migration & Test Guidance

- **Thread-safety**: concurrent writes to `cout`/`cerr` without `OSyncStream` are data-race-free at the character/call level when `sync_with_stdio(true)` (every `insert`/`write` call appends atomically as one run), but may interleave across calls; `OSyncStream` buffers per-thread in `local_staging` and emits atomically on `emit()` or `$drop`. `IFStream`, `OFStream`, `FStream`, `StringStream`, `OSpanStream` are `Send` only (not `Sync`); `cin` extraction from several routines needs external synchronisation (one record = one `getline` is atomic, one formatted `extract` is not).
- **Ownership**: a stream owns its buffers and (for file streams) its descriptor; `rdbuf()` returns a borrowed pointer valid for the stream's lifetime. Substituting a stream's buffer (`rdbuf(new)`) is not provided (use the adaptors of section 9).

| Feature | C++23 | Python | Rust | Java | Vetra (`$std::streams`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Standard streams | `cin`, `cout`, `cerr`, `clog` | `sys.stdin`/`stdout`/`stderr` | `std::io::stdin`/`stdout` | `System.in`/`out`/`err` | `cin`, `cout`, `cerr`, `clog` |
| File / String streams | `<fstream>`, `<sstream>` | `open()`, `io.StringIO` | `BufReader<File>`, `Cursor` | `FileReader`, `StringWriter` | `IFStream`, `OFStream`, `StringStream` |
| Fixed-buffer streams | `<spanstream>` | `memoryview` + `io.BytesIO` | `Cursor<&mut [u8]>` | `ByteArrayOutputStream` | `OSpanStream`, `ISpanStream` |
| Atomic thread stream | `std::osyncstream` | - | `Stdout::lock()` | `PrintStream` (synchronized) | `OSyncStream` |
| Fast print | `<print>` (`std::println`) | `print()` | `println!` | `PrintStream.printf` | `print`, `println`, `vprint_unicode` |
| Formatting manipulators | `<iomanip>` | `format()` mini-language | `format!` specs | `String.format` | `setw`, `setprecision`, `hexfloat`, ... + `std::format` |
| Line reading | `std::getline` | `for line in f` | `BufRead::lines` | `BufferedReader.lines` | `IStream.lines()` |
| Stream iterators | `istream_iterator` | - | `lines()`/`bytes()` | `Scanner` | `IStreamIterator`, `IStreamBufIterator` |
| Tee / take / chain | - | - | `Read::take/chain` | `SequenceInputStream` | `TeeStream`, `LimitedStream`, `ChainStream` |
| Durable flush | `fsync` via `<unistd.h>` | `os.fsync` | `File::sync_all` | `FileChannel.force` | `OFStream.durable_flush` (SYNC-GATE) |

**Migration (equivalent -> Vetra):** `std::cout << x << '\n'` -> `cout.insert(x).put('\n')` or `println("{}", x)`; `std::cin >> n` -> `cin.extract[i32]()` (after `await cin.fill_async(1)` on a terminal); `std::getline(std::cin, s)` -> `await cin.read_line_async()`; `std::ifstream f("a.txt")` -> `await f.open("a.txt")`; `std::ostringstream os; os << std::hex << x; os.str()` -> `StringStream` + `apply_fn(hex).insert(x)` + `str()`; `std::setw(8) << x` -> `apply(setw(8)).insert(x)`; Python `f.readlines()` -> `lines()` collected; Rust `writeln!(out, ...)` -> `out.insert(...)` / `format_to_stream`; Java `PrintWriter.printf` -> `format_to_stream`; C `fprintf(stderr, ...)` -> `eprintln`; `fflush(stdout)` -> `await cout.flush()`.

**Not provided (N-A):** `std::locale`/`imbue`/facets/`std::use_facet` (locale-free formatting), `std::wcin`/`wcout`/`wfstream`/`wstringstream` and `codecvt` (use `$std::encoding`), `ios_base::xalloc`/`iword`/`pword` (use a user `$struct` side table), `std::strstream` (removed in C++26 track; use `OSpanStream`), `std::money_get/put`, `std::time_get/put` (use `$std::time` + `$std::format`), `std::filebuf::open` direct buffer substitution, newline translation (`\r\n` <-> `\n`) of text-mode streams, Python's `io.TextIOWrapper` newline modes (use `$std::io::TextIOWrapper`).

- **Test guidance**: spawn 16 threads writing 1,000 multi-part lines via `OSyncStream` to a shared `StringStream` and assert zero interleaved lines; test `setw` non-stickiness vs `setprecision` stickiness; exhaustive float formatting differential against `std::format`/`to_chars` for 10^6 random `f64`; `StringStream` round-trip `insert`/`extract` for every integer width at `MIN`/`MAX`/overflow; `OSpanStream` boundary (`len == capacity`, `capacity - 1`); `IFStream` with 1-byte, 4095, 4096, 4097-byte files and `\n`-less last line; `seek`/`tell` on pipes.

```vetra
$test: "osyncstream_records_never_interleave" {
    $var: StringStream sink <- StringStream.new();
    $var: $list[$handle[void]] ws <- $list::new();
    for (t in 0..16) {
        ws.push(~> $routine:"emit_lines"(&sink.base_io.output_half, t as u32));
    }
    for (h in ws) { await h; }
    for (line in sink.str().lines()) {
        assert(line.starts_with("T") && line.ends_with("END"));     # no torn lines
    }
    assert_eq(sink.str().lines().count(), 16000u64);
}

$routine:"emit_lines"(&OStream out, u32 id) -> void {
    for (i in 0..1000) {
        $var: OSyncStream s <- OSyncStream.new(out);
        s.insert("T").insert(id).insert(":").insert(i).insert(" END\n");
        s.emit();
    }
}

$bench: "println_hot_loop_1m"(iterations: 5, warmup: 1) {
    $var: StringStream sink <- StringStream.new();
    for (i in 0..1000000) { fprint_stream(&mut sink.base_io.output_half, "{}\n", i); }
    black_box(sink.str().len());
}
```

## Container adapters

Records of this module that cross a process, node or storage boundary are encoded as unified value container values (`docs/conventions/unified-value-container-format.md`, section 15): one sequential struct per record, never an in memory dump. Part `container` of the module; statuses are the `ERR_VALUE_CONTAINER_*` band; seal and encrypt with the crypto facing `seal_value` and `encrypt_value` of `std/crypto/secure_transport` before transfer.

| Functions | Record | Layout |
| :--- | :--- | :--- |
| `streams_container_stream_frame_encode` / `_decode` | record `stream_frame` | schema text `stream_frame`, version 1, then the fields in parameter order |
| `streams_container_stream_state_encode` / `_decode` | record `stream_state` | schema text `stream_state`, version 1, then the fields in parameter order |
