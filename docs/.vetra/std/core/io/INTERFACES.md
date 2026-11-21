# Io module: interfaces and conventions

Facade `../io.vtra`, parts in this folder. Import `$import: $stdlib::io;` (compile with `--root stdlib=<vetra>/std/core`, the root name of the memory modules; the spelling `$std::io` is rejected by the bootstrap compiler, see the compiler request table). Every part also imports on its own, for example `$import: $stdlib::io::buffered;`. Language level 1c (`$lang: 1;`). The only operating system access is the six intrinsics `$sys_open`, `$sys_read`, `$sys_write`, `$sys_close`, `$sys_mmap`, `$sys_exit`.

## Spelling of the document surface

| Document spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, IoError]` | `int64` status: a count (or 0) on success, the negated errno on failure (`IO_E_*`); `IO_E_UNEXPECTED_EOF` (`0 - 1001`) is the one cause with no errno; values through out parameters | payload enums and generics: the status functions stay as thin wrappers |
| `IoError { error_code, cause, message, path }` | `IoError { status, errno_value, cause }` built by `IoError_from_status`; `message` and `path` need `string` and `Option` | `Option` and owned strings |
| `$interface Reader`, `Writer` | records of function pointers over a state pointer: `Reader { ctx, read }`, `Writer { ctx, write, flush }`; every stream type supplies `Reader_of_X(&X, &Reader)` and `Writer_of_X(&X, &Writer)` | traits (rung 5a) |
| `$class X` with methods `m` | `$struct:X` and functions `X_m(&X self, ...)` (the convention of the memory modules) | classes (rung 5b) |
| `&mut $buf[u8]`, `&$buf[u8]`, `str` arguments | `&[uint8]` and `str` (one type: a string literal converts to a byte slice) | none |
| `$handle[...]`, `await`, ASYNC execution class | the call is synchronous and returns the status; there is no scheduler or ring | async rung (G8) |
| generic adaptors `Take[R]`, `Chain[A, B]`, `copy[R, W]` | records over `Reader` and `Writer` | generics (rung 3a) |
| `BufReader[R]`, `BufWriter[W]` with an owned heap buffer | the caller supplies the storage slice; the record holds a copy of the `Reader` or `Writer` | allocator-backed owned buffers |
| variadic `printf`, `println` | the typed argument pack of `strings_format`: `io_printf(str format, &[FmtArg] args)`; `io_print`, `io_println` take one `str` | variadics |
| `BytesIO`, `StringIO`, `Cursor[T]` | one record `Cursor` over caller storage with a fixed capacity | generics, allocator |
| `u32 EVENT_READ` ... constants | `uint64` / `int64` constants | none |

Free functions of the document keep a module prefix because the language has one global name space: `print` is `io_print`, `println` is `io_println`, `flush` is `io_flush`, `input` is `io_input`, `read_line` is `io_read_line`, `printf` is `io_printf`, `copy` is `io_copy`, and so on (the full mapping is in `GAPS.md`).

## Status values (errors.vtra)

| Value | Meaning |
| :--- | :--- |
| `n >= 0` | success: a byte count, or 0 |
| `0 - errno` | the Linux error: `IO_E_NOENT` (`0 - 2`), `IO_E_INTR`, `IO_E_BADF`, `IO_E_NOSPC`, `IO_E_SPIPE`, `IO_E_NOSYS`, ... |
| `IO_E_WRITE_ZERO` (`0 - 5`) | a writer that accepts nothing for a non-empty buffer (the seed carrier of section 9.3) |
| `IO_E_FBIG` (`0 - 27`) | input remains after a full buffer (`io_read_to_end`, `Reader_read_to_end`) |
| `IO_E_UNEXPECTED_EOF` (`0 - 1001`) | `read_exact` reached the end first |
| `IO_E_NOBUFS` (`0 - 105`) | the output slice of a line reader filled before the delimiter |
| `IO_E_NOSYS` (`0 - 38`) | the operation needs a system call the compiler has no intrinsic for |

`IoError_cause_of(status)` gives the `IoCause` (section 8.3 table), `IoError_errc_code(errno)` the registry code `E13000 + errno`.

## Parts

| Part | Content | Prefix |
| :--- | :--- | :--- |
| `errors` | `IoCause`, `SeekWhence`, `BufferMode`, `MmapAccess`, `CFileMode`, `IO_E_*`, `IoError` | `IoError_`, `IO_E_` |
| `raw` | L0 to L2: `io_open`, `io_read`, `io_write`, `io_write_all`, `io_read_exact`, `io_read_to_end`, `io_skip`, `io_alloc`, `IO_O_*` flags | `io_` |
| `stream` | `Reader`, `Writer`, `IoFile` over lseek, fstat, ftruncate, pread64, pwrite64 | `Reader_`, `Writer_`, `IoFile_` |
| `console` | stdin, stdout, stderr, buffering modes, print family, line readers, printf family | `io_` |
| `memory` | `Cursor` (BytesIO, StringIO), `Reader_empty`, `Reader_repeat`, `Writer_sink` | `Cursor_` |
| `buffered` | `BufReader`, `BufWriter`, `LineWriter` | `BufReader_`, `BufWriter_` |
| `adaptors` | `Take`, `Chain`, `Tee`, `Bytes_next`, `io_copy`, `io_copy_n` | `Take_`, `Chain_`, `Tee_` |
| `cfile` | `CFile`, `FilePos` | `CFile_` |
| `mapping` | `MmapRegion` over mmap, msync, mremap, munmap and ftruncate (`MAP_SHARED` for write regions, `MAP_PRIVATE` for copy regions) | `MmapRegion_` |
| `terminal` | termios over ioctl (`tty_get_mode`, `tty_set_mode`, raw enter and leave, password read, colour support), ANSI escape sequences | `tty_`, `ansi_` |

Dependencies: `strings_format/printf`, `strings_format/braceformat`, `strings_format/charconv` (console only). Parameters are never named `in`; `uint8` locals cannot have their address taken, so out parameters are `uint64`; slices of structs by value are used for argument packs.

## Behaviour callers can observe

* **Seek, position, length, truncation** are the kernel calls (lseek, fstat, ftruncate): a position past the end is accepted, reads there return 0 and a write there leaves a hole; a pipe, socket or terminal answers `IO_E_SPIPE`; `IoFile_stream_len` is the fstat size of a regular file (`IO_E_SPIPE` for other kinds). `IoFile_truncate_zero` is `IoFile_set_len(0)` and a seek to 0; `IoFile_set_len` does not move the position.
* **Positional I/O** (`IoFile_read_at`, `IoFile_write_at`) is pread64 and pwrite64: the position of the descriptor is neither used nor changed.
* **Append handles**: `IoFile_stream_position` asks the kernel (lseek to the current offset), so the jump of an `O_APPEND` write is seen; the counted position is the fallback for descriptors that cannot seek.
* **`io_is_tty`, `io_terminal_size`, `tty_get_mode`, `tty_set_mode`** use ioctl (TCGETS, TIOCGWINSZ, TCSETSW) and answer `IO_E_NOTTY` off a terminal; stdout is line buffered on a terminal.
* **`MmapRegion`** is a real mapping: `ACCESS_WRITE` regions are `MAP_SHARED` (a store is in the file at once, `flush` is msync), `ACCESS_COPY` is `MAP_PRIVATE`, `resize` is ftruncate plus mremap (the address may move), `close` unmaps.
* **A line writer** (`LineWriter`, a `CFile` in line mode) sends everything up to the last line feed of a write through and keeps the tail, like Rust and glibc.
