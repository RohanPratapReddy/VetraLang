# C-COMPATIBILITY STANDARD HEADERS & SAFE FFI LIBRARY ($std::clib)

- **NOTE**: This specification defines the complete C-Compatibility Standard Library (`$std::clib`, aliased as `$std::c`), providing type-safe, `$vmem`-bounded, `$borrow_checker`-verified bindings for all standard C headers exposed in C++: `<cstdint>`, `<cstddef>`, `<climits>`, `<cfloat>`, `<cstdbool>`, `<cstdarg>`, `<cstdio>`, `<cstdlib>`, `<cstring>`, `<cctype>`, `<cwchar>`, `<cuchar>`, `<ctime>`, `<cassert>`, `<cerrno>`, and `<csignal>`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form (e.g., `$bool_true_false_are_defined`, `$source_location`).
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & HEADER COVERAGE MATRIX

| Sub-Namespace | C / C++ Headers Mapped | Exposed Types, Constants & Functions | Safety & Memory Bridge |
| :--- | :--- | :--- | :--- |
| **`$std::clib::types`** | `<cstdint>`, `<cstddef>`, `<climits>`, `<cfloat>`, `<cstdbool>`, `<cstdarg>` | Fixed-width ints `int8_t..uint64_t`, `size_t`, `ptrdiff_t`, `FLT_*`/`DBL_*`, `INT_*`, `$bool_true_false_are_defined`, `*args` | Maps directly to native scalars & `bool` |
| **`$std::clib::stdio`** | `<cstdio>` | `CFileStream`, `c_stdin`/`c_stdout`/`c_stderr`, `C_EOF`, `C_IOFBF`/`C_IOLBF`/`C_IONBF`, `C_SEEK_*`, `c_fopen`/`c_freopen`/`c_fclose`, `c_printf`/`c_fprintf`/`c_sprintf`/`c_snprintf`/`c_v*printf`, `c_scanf`/`c_fscanf`/`c_sscanf`/`c_v*scanf`, `c_fgets`/`c_fputs`/`c_puts`/`c_getchar`/`c_putchar`/`c_ungetc`/`c_getline`/`c_getdelim`/`c_fseek`/`c_ftell`/`c_rewind`/`c_fflush`/`c_setvbuf`/`c_perror` | `$vmem` buffer bounds check |
| **`$std::clib::stdlib`** | `<cstdlib>` | `abort`, `exit`, `atexit`, `quick_exit`, `abs`/`llabs`, `div`/`ldiv`, `strtol`, `strtod`, `qsort`, `bsearch`, `getenv`, `c_malloc`/`c_free` | `$vmem` FFI Arena |
| **`$std::clib::string`** | `<cstring>`, `<cctype>`, `<cwchar>`, `<cuchar>` | `c_memcpy`, `c_memmove`, `c_memset`, `c_memcmp`, `c_strlen`, `c_strcmp`, `c_strchr`, `isalnum..isxdigit`, `tolower`, `toupper`, UTF-8/16/32 | Bounds-checked slices |
| **`$std::clib::time`** | `<ctime>` | `time_t`, `clock_t`, `Timespec`, `Tm`, `time`, `clock`, `difftime`, `mktime`, `gmtime`, `localtime`, `strftime` | Bridges `$std::time` / `<chrono>` |
| **`$std::clib::diag`** | `<cassert>`, `<cerrno>`, `<csignal>` | `c_assert`, `c_errno()`, `EDOM`, `ERANGE`, `EILSEQ`, `SIGINT`, `SIGILL`, `SIGABRT`, `SIGFPE`, `SIGSEGV`, `SIGTERM`, `raise`, `signal` | Maps to `$panic` & `Errc` |

---

# 2. FIXED-WIDTH TYPES, LIMITS & BOOLEAN COMPATIBILITY (`<cstdint>`, `<cstddef>`, `<climits>`, `<cfloat>`, `<cstdbool>`)

```vetra
# 1. Fixed-width integer aliases (<cstdint> / <cstddef>)
$type: int8_t    <- int8;
$type: int16_t   <- int16;
$type: int32_t   <- int32;
$type: int64_t   <- int64;
$type: uint8_t   <- uint8;
$type: uint16_t  <- uint16;
$type: uint32_t  <- uint32;
$type: uint64_t  <- uint64;
$type: intptr_t  <- int64;
$type: uintptr_t <- uint64;
$type: size_t    <- uint64;
$type: ptrdiff_t <- int64;
$type: byte_t    <- uint8;

# 2. Integer & Floating-Point Bounds (<climits> / <cfloat>)
$const: u32 CHAR_BIT     <- 8;
$const: i32 INT32_MIN    <- -2147483648;
$const: i32 INT32_MAX    <- 2147483647;
$const: u64 SIZE_MAX     <- 0xFFFFFFFF_FFFFFFFF;
$const: i32 FLT_RADIX    <- 2;
$const: f32 FLT_EPSILON  <- 1.19209290e-07;
$const: f64 DBL_EPSILON  <- 2.2204460492503131e-16;
$const: f64 DBL_MAX      <- 1.7976931348623157e+308;

# 3. C Boolean Compatibility (<cstdbool>)
$type: c_bool <- bool;
$const: bool $bool_true_false_are_defined <- true;
```

---

# 3. STANDARD C I/O, MEMORY, STRING, CHAR & TIME FUNCTIONS

```vetra
# 1. <cstdio>
$const: i32   C_EOF          <- -1;
$const: u32   C_BUFSIZ       <- 8192;
$const: u32   C_FOPEN_MAX    <- 256;
$const: u32   C_FILENAME_MAX <- 4096;
$const: u32   C_L_tmpnam     <- 256;
$const: i32   C_IOFBF        <- 0;
$const: i32   C_IOLBF        <- 1;
$const: i32   C_IONBF        <- 2;
$const: i32   C_SEEK_SET     <- 0;
$const: i32   C_SEEK_CUR     <- 1;
$const: i32   C_SEEK_END     <- 2;

$struct: CFileStream { $field: *void raw_file_handle; }
$struct: CFposT      { $field: i64   byte_offset; $field: u32 mbstate; }
$struct: VaList      { $field: *void va_ptr; $field: u32 arg_count; }

$var: *mut CFileStream c_stdin;
$var: *mut CFileStream c_stdout;
$var: *mut CFileStream c_stderr;

# File Lifecycle, Buffer Control & Error Status
$fn:"c_fopen"(str path, str mode) -> Result[*mut CFileStream, i32];
$fn:"c_freopen"(str path, str mode, *mut CFileStream fp) -> Result[*mut CFileStream, i32];
$fn:"c_fclose"(*mut CFileStream fp) -> i32;
$fn:"c_fflush"(*mut CFileStream fp) -> i32;                    # null flushes all open output streams
$fn:"c_setbuf"(*mut CFileStream fp, *mut u8 buf) -> void;
$fn:"c_setvbuf"(*mut CFileStream fp, *mut u8 buf, i32 mode, size_t size) -> i32;
$fn:"c_tmpfile"() -> Result[*mut CFileStream, i32];
$fn:"c_tmpnam_s"(*mut u8 dst, size_t max_len) -> i32;
$fn:"c_remove"(str path) -> i32;
$fn:"c_rename"(str old_path, str new_path) -> i32;
$fn:"c_fileno"(*mut CFileStream fp) -> i32;
$fn:"c_feof"(*mut CFileStream fp) -> i32;
$fn:"c_ferror"(*mut CFileStream fp) -> i32;
$fn:"c_clearerr"(*mut CFileStream fp) -> void;
$fn:"c_perror"(str msg) -> void;

# File Positioning
$fn:"c_fseek"(*mut CFileStream fp, i64 offset, i32 origin) -> i32;
$fn:"c_ftell"(*mut CFileStream fp) -> i64;
$fn:"c_rewind"(*mut CFileStream fp) -> void;
$fn:"c_fgetpos"(*mut CFileStream fp, *mut CFposT pos) -> i32;
$fn:"c_fsetpos"(*mut CFileStream fp, *const CFposT pos) -> i32;

# Formatted Print & Scan Family
$fn:"c_printf"(str fmt, *args) -> i32;
$fn:"c_fprintf"(*mut CFileStream fp, str fmt, *args) -> i32;
$fn:"c_sprintf"(*mut u8 buf, str fmt, *args) -> i32;
$fn:"c_snprintf"(*mut u8 buf, size_t buf_sz, str fmt, *args) -> i32;
$fn:"c_dprintf"(i32 fd, str fmt, *args) -> i32;
$fn:"c_vprintf"(str fmt, VaList ap) -> i32;
$fn:"c_vfprintf"(*mut CFileStream fp, str fmt, VaList ap) -> i32;
$fn:"c_vsprintf"(*mut u8 buf, str fmt, VaList ap) -> i32;
$fn:"c_vsnprintf"(*mut u8 buf, size_t buf_sz, str fmt, VaList ap) -> i32;
$fn:"c_scanf"(str fmt, *args) -> i32;
$fn:"c_fscanf"(*mut CFileStream fp, str fmt, *args) -> i32;
$fn:"c_sscanf"(str src, str fmt, *args) -> i32;
$fn:"c_vscanf"(str fmt, VaList ap) -> i32;
$fn:"c_vfscanf"(*mut CFileStream fp, str fmt, VaList ap) -> i32;
$fn:"c_vsscanf"(str src, str fmt, VaList ap) -> i32;

# Unformatted Character, Line, Pushback & Block I/O
$fn:"c_fgetc"(*mut CFileStream fp) -> i32;
$fn:"c_getc"(*mut CFileStream fp) -> i32;
$fn:"c_getchar"() -> i32;
$fn:"c_fgets"(*mut u8 buf, i32 max_count, *mut CFileStream fp) -> *mut u8;
$fn:"c_ungetc"(i32 ch, *mut CFileStream fp) -> i32;
$fn:"c_getline"(*mut *mut u8 lineptr, *mut size_t n, *mut CFileStream fp) -> i64;
$fn:"c_getdelim"(*mut *mut u8 lineptr, *mut size_t n, i32 delim, *mut CFileStream fp) -> i64;
$fn:"c_fputc"(i32 ch, *mut CFileStream fp) -> i32;
$fn:"c_putc"(i32 ch, *mut CFileStream fp) -> i32;
$fn:"c_putchar"(i32 ch) -> i32;
$fn:"c_fputs"(str s, *mut CFileStream fp) -> i32;
$fn:"c_puts"(str s) -> i32;
$fn:"c_fread"(*mut void ptr, size_t size, size_t count, *mut CFileStream fp) -> size_t;
$fn:"c_fwrite"(*const void ptr, size_t size, size_t count, *mut CFileStream fp) -> size_t;

# 2. <cstdlib>
$struct: DivT { $field: i32 quot; $field: i32 rem; }
$fn:"c_abs"(i32 n) -> i32;
$fn:"c_llabs"(i64 n) -> i64;
$fn:"c_div"(i32 num, i32 den) -> DivT;
$fn:"c_strtol"(str s, i32 base <- 10) -> Result[i64, i32];
$fn:"c_strtod"(str s) -> Result[f64, i32];
$fn:"c_getenv"(str name) -> Option<StringView>;
$fn:"c_abort"() -> void;
$fn:"c_exit"(i32 code) -> void;
$fn:"c_malloc"(size_t sz) -> *mut void;
$fn:"c_calloc"(size_t num, size_t sz) -> *mut void;
$fn:"c_free"(*mut void ptr) -> void;

# 3. <cstring> & <cctype>
$fn:"c_memcpy"(*mut void dst, *const void src, size_t n) -> *mut void;
$fn:"c_memmove"(*mut void dst, *const void src, size_t n) -> *mut void;
$fn:"c_memset"(*mut void dst, i32 ch, size_t n) -> *mut void;
$fn:"c_memcmp"(*const void lhs, *const void rhs, size_t n) -> i32;
$fn:"c_strlen"(*const u8 s) -> size_t;
$fn:"c_strcmp"(*const u8 lhs, *const u8 rhs) -> i32;
$fn:"c_isalnum"(i32 ch) -> bool;
$fn:"c_isalpha"(i32 ch) -> bool;
$fn:"c_isdigit"(i32 ch) -> bool;
$fn:"c_isspace"(i32 ch) -> bool;
$fn:"c_isxdigit"(i32 ch) -> bool;
$fn:"c_tolower"(i32 ch) -> i32;
$fn:"c_toupper"(i32 ch) -> i32;

# 4. <ctime>, <cassert>, <cerrno> & <csignal>
$struct: CTimeTm {
    $field: i32 tm_sec; $field: i32 tm_min; $field: i32 tm_hour;
    $field: i32 tm_mday; $field: i32 tm_mon; $field: i32 tm_year;
}
$struct: CTimespec { $field: i64 tv_sec; $field: i64 tv_nsec; }

$const: i32 C_EDOM    <- 33;
$const: i32 C_ERANGE  <- 34;
$const: i32 C_EILSEQ  <- 84;
$const: i32 C_SIGINT  <- 2;
$const: i32 C_SIGABRT <- 6;
$const: i32 C_SIGFPE  <- 8;
$const: i32 C_SIGSEGV <- 11;
$const: i32 C_SIGTERM <- 15;

$fn:"c_time"(*mut i64 tloc) -> i64;
$fn:"c_clock"() -> i64;
$fn:"c_difftime"(i64 t1, i64 t0) -> f64;
$fn:"c_assert"(bool cond, str msg) -> void;
$fn:"c_errno"() -> i32;
$fn:"c_raise"(i32 sig) -> i32;
```

- **Async-Signal & Hardware Interrupt Bridge**: C `<csignal>` (`c_raise`, `C_SIGINT..C_SIGTERM`) async-signal-safe handlers align with `IsrSafetyTier::HardIsrNoAlloc` (`$@ IrqNoAllocGuard`) and `IsrErrorBridge` in [`$std::interrupts`](../systems/std-interrupts-library.md).

---

# 4. FORMAL STATE MACHINE: C-FFI BOUNDARY SAFETY & ERRNO PROPAGATION ($stmac)

- **Strict Invariant**: Every individual state is defined as an individual `$struct`.

```vetra
$struct: $state_clib_ready        { $id: 0; $name: "CLIB_FFI_READY"; }
$struct: $state_clib_vmem_checked { $id: 1; $name: "CLIB_SLICE_BOUNDS_VERIFIED"; $bytes: size_t; }
$struct: $state_clib_calling_c    { $id: 2; $name: "CLIB_EXECUTING_C_ABI"; }
$struct: $state_clib_errno_trap   { $id: 3; $name: "CLIB_ERRNO_OR_ASSERT_FAULT"; $errno_val: i32; }
$struct: $state_clib_signal_caught { $id: 4; $name: "CLIB_POSIX_SIGNAL_TRAPPED"; $sig_num: i32; }
$struct: $state_clib_returned_ok   { $id: 5; $name: "CLIB_MARSHALED_RETURN_OK"; }

$stmac: ($name <- "clib_ffi_boundary_safety_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_clib_ready;

    $transition: ($from <- &$state_clib_ready, $to <- &$state_clib_vmem_checked, $guard <- (ptr_span_validated == true)) {
        $current_state <- &$state_clib_vmem_checked;
    }
    $transition: ($from <- &$state_clib_vmem_checked, $to <- &$state_clib_calling_c, $guard <- (abi_marshaled == true)) {
        $current_state <- &$state_clib_calling_c;
    }
    $transition: ($from <- &$state_clib_calling_c, $to <- &$state_clib_errno_trap, $guard <- (errno_nonzero_or_assert_fail == true)) {
        $current_state <- &$state_clib_errno_trap;
    }
    $transition: ($from <- &$state_clib_calling_c, $to <- &$state_clib_signal_caught, $guard <- (async_signal_raised == true)) {
        $current_state <- &$state_clib_signal_caught;
    }
    $transition: ($from <- &$state_clib_calling_c, $to <- &$state_clib_returned_ok, $guard <- (c_call_ok == true)) {
        $current_state <- &$state_clib_returned_ok;
    }
    $transition: ($from <- &$state_clib_returned_ok, $to <- &$state_clib_ready, $guard <- (frame_popped == true)) {
        $current_state <- &$state_clib_ready;
    }
}
```

---

# 5. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $const: { CHAR_BIT, INT32_MIN, INT32_MAX, SIZE_MAX, FLT_RADIX, FLT_EPSILON, DBL_EPSILON, DBL_MAX, $bool_true_false_are_defined, C_EOF, C_BUFSIZ, C_FOPEN_MAX, C_FILENAME_MAX, C_L_tmpnam, C_IOFBF, C_IOLBF, C_IONBF, C_SEEK_SET, C_SEEK_CUR, C_SEEK_END, C_EDOM, C_ERANGE, C_EILSEQ, C_SIGINT, C_SIGABRT, C_SIGFPE, C_SIGSEGV, C_SIGTERM },
    $var:   { c_stdin, c_stdout, c_stderr },
    $struct: { CFileStream, CFposT, VaList, DivT, CTimeTm, CTimespec, $state_clib_ready, $state_clib_vmem_checked, $state_clib_calling_c, $state_clib_errno_trap, $state_clib_signal_caught, $state_clib_returned_ok },
    $fn:    { c_fopen, c_freopen, c_fclose, c_fread, c_fwrite, c_fflush, c_setbuf, c_setvbuf, c_tmpfile, c_tmpnam_s, c_remove, c_rename, c_fileno, c_feof, c_ferror, c_clearerr, c_perror, c_fseek, c_ftell, c_rewind, c_fgetpos, c_fsetpos, c_printf, c_fprintf, c_sprintf, c_snprintf, c_dprintf, c_vprintf, c_vfprintf, c_vsprintf, c_vsnprintf, c_scanf, c_fscanf, c_sscanf, c_vscanf, c_vfscanf, c_vsscanf, c_fgetc, c_getc, c_getchar, c_fgets, c_ungetc, c_getline, c_getdelim, c_fputc, c_putc, c_putchar, c_fputs, c_puts, c_abs, c_llabs, c_div, c_strtol, c_strtod, c_getenv, c_abort, c_exit, c_malloc, c_calloc, c_free, c_memcpy, c_memmove, c_memset, c_memcmp, c_strlen, c_strcmp, c_isalnum, c_isalpha, c_isdigit, c_isspace, c_isxdigit, c_tolower, c_toupper, c_time, c_clock, c_difftime, c_assert, c_errno, c_raise },
    $stmac: { clib_ffi_boundary_safety_fsm }
}
```

---

# 6. PRACTICAL C-RUNTIME FFI BOUNDARY EXAMPLE

```vetra
at $env:$path::$default <- "std.clib" get { "c_malloc", "c_memset", "c_free", "c_errno" }

$fn:"checked_c_scratch_buffer"(u64 bytes) -> Result[i32, i32] {
    $var: *mut void raw <- c_malloc(bytes);
    if (raw == null) {
        $ret Err(c_errno());
    }
    c_memset(raw, 0, bytes);
    c_free(raw);
    $ret Ok(0);
}
```

---

# 7. EXTENDED API REFERENCE: SAFETY CONTRACTS, ERRORS & PARITY (`$std::clib`)

## 1. Safe-Wrapper Contract

Every `c_*` function is a **thin, bounds-checked wrapper** over the platform C runtime. The wrapper never changes C semantics, but it adds three guarantees:

1. **Pointer/length pairing**: functions taking `(ptr, len)` in C take a Vetra slice `&[u8]` / `&mut [u8]`; the length cannot be forgotten.
2. **`errno` capture**: after each call the thread-local `errno` is read and converted to `Result[T, ClibError]` where the C function signals failure (`NULL`, `-1`, `EOF`, short count).
3. **Lifetime-checked handles**: `CFileStream` owns its `FILE*`; dropping it calls `c_fclose` exactly once (`$drop`), and use-after-close is a compile-time borrow error.

```vetra
$struct: ClibError {
    $field: i32 errno_value;
    $field: u32 code;
    $field: string error_id;
    $field: string function_name;
}
```

## 2. Error Codes (`ERR_CLIB_001`–`ERR_CLIB_012`)

| Code | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_CLIB_001` | `NULL_RETURN` | C function returned `NULL` and set `errno` |
| `ERR_CLIB_002` | `EOF_OR_SHORT_COUNT` | `fread`/`fwrite` transferred fewer items than requested |
| `ERR_CLIB_003` | `BUFFER_TOO_SMALL` | `c_snprintf` would truncate (returned length ≥ capacity) |
| `ERR_CLIB_004` | `FORMAT_ARGUMENT_MISMATCH` | format specifiers do not match the typed argument pack |
| `ERR_CLIB_005` | `STRTOX_RANGE` | `c_strtol`/`c_strtod` set `ERANGE` |
| `ERR_CLIB_006` | `STRTOX_NO_DIGITS` | no conversion performed (`end == start`) |
| `ERR_CLIB_007` | `USE_AFTER_CLOSE` | runtime-detected stale `CFileStream` (debug profile) |
| `ERR_CLIB_008` | `UNSAFE_STRING_API_BLOCKED` | caller used `gets`-class API that is not exported (see §3) |
| `ERR_CLIB_009` | `ALLOC_FAILED` | `c_malloc`/`c_calloc` returned `NULL` |
| `ERR_CLIB_010` | `ALLOC_SIZE_OVERFLOW` | `c_calloc(n, size)` multiplication overflow |
| `ERR_CLIB_011` | `ENVIRONMENT_UNSET` | `c_getenv` name absent (returns `None`, code only for `?` conversion) |
| `ERR_CLIB_012` | `SIGNAL_INVALID` | `c_raise` with unsupported signal number |

## 3. Deliberately Omitted C APIs

| C API | Reason | Replacement |
| :--- | :--- | :--- |
| `gets` | removed from C11; unbounded write | `c_fgets` / `c_getline` |
| `strcpy`, `strcat`, `sprintf` | no bounds | `c_snprintf`, `$std::strings` owned `string` |
| `strtok` | hidden global state, not thread-safe | `$std::strings::view` split iterators |
| `rand`, `srand` | poor quality, global state | [`$std::math::random`](../math/) generators |
| `setjmp` / `longjmp` | skips `$drop`, breaks borrow checker | `$panic` / `$recover` |
| `atoi`, `atof` | no error reporting | `c_strtol`, `c_strtod` |
| `asctime`, `ctime` | static buffers | `DateTimeUtc.format` in [`$std::time`](std-time-library.md) |

## 4. Thread-Safety & Ownership

| API group | Thread-safety | Ownership |
| :--- | :--- | :--- |
| `c_printf` family on one `CFileStream` | locked per call (POSIX `flockfile` semantics) | caller owns the stream |
| `c_getenv` | safe unless another thread calls `setenv`; returns an **owned copy** | owned `string` |
| `c_malloc` / `c_free` | thread-safe; the pointer is **raw** and must only be used inside `$unsafe` | caller frees |
| `c_strtok`-style APIs | not exported | – |
| `c_errno` | thread-local | n/a |

## 5. Platform Notes

- **`long` width**: `CLong` is 64-bit on LP64 (Linux/macOS) and 32-bit on LLP64 (Windows); always use the fixed-width aliases of §2 in portable code.
- **`wchar_t`**: 16-bit on Windows, 32-bit elsewhere; `$std::strings` uses UTF-8 and converts at the FFI boundary.
- **Line endings**: text-mode `c_fopen("r")` translates CRLF on Windows only.
- **`c_clock`** wraps `ProcessCpuClock` semantics and wraps around on 32-bit `clock_t` platforms after ≈ 72 minutes.

## 6. Cross-Language Mapping

| Task | C | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Open file | `fopen` | `std::fopen` / `fstream` | `open` | `File::open` | `FileInputStream` | `c_fopen` → `CFileStream` |
| Bounded format | `snprintf` | `std::format_to_n` | `str.format` | `format!` | `String.format` | `c_snprintf` |
| Parse integer | `strtol` | `std::from_chars` | `int()` | `str::parse` | `Integer.parseInt` | `c_strtol` |
| Raw alloc | `malloc` | `operator new` | – | `alloc::alloc` | – | `c_malloc` (`$unsafe`) |

## 7. Test Guidance

- Run every wrapper under AddressSanitizer-equivalent `$std::mem` guard pages in `debug` profile.
- Fuzz `c_snprintf` and `c_sscanf` with random format strings; the typed-argument pack must reject mismatches at compile time when the format is a literal and at runtime (`ERR_CLIB_004`) otherwise.
- Round-trip test: `c_strtod(c_snprintf("%.17g", x)) == x` for 10⁷ random finite doubles.

```vetra
at $env:$path::$default <- "std.clib" get { "c_fopen", "c_fgets", "c_fclose" }

$fn:"count_lines"(string path) -> Result[u64, ClibError] {
    $var: CFileStream f <- c_fopen(path, "r")?;
    $var: u64 lines <- 0u;
    $var: $list<u8> buf <- $list<u8>.with_capacity(4096u);
    while (c_fgets(&mut buf, &f).is_some()) { lines <- lines + 1u; }
    $ret Ok(lines);          # f is closed by $drop here
}
```
