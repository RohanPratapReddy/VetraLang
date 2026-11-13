# C-COMPATIBILITY STANDARD HEADERS & SAFE FFI LIBRARY ($std::clib)

- **NOTE**: This specification defines the complete C-Compatibility Standard Library (`$std::clib`, aliased as `$std::c`), providing type-safe, `$vmem`-bounded, `$borrow_checker`-verified bindings for all standard C headers exposed in C++: `<cstdint>`, `<cstddef>`, `<climits>`, `<cfloat>`, `<cstdbool>`, `<cstdarg>`, `<cinttypes>`, `<cstdio>`, `<cstdlib>`, `<cstring>`, `<cctype>`, `<cwchar>`, `<cwctype>`, `<cuchar>`, `<ctime>`, `<cassert>`, `<cerrno>`, `<csignal>`, `<clocale>`, and the C23 headers `<stdckdint.h>` and `<stdbit.h>`. Headers whose subject has a first-class Vetra library (`<math.h>`, `<complex.h>`, `<fenv.h>`, `<tgmath.h>`, `<stdatomic.h>`, `<threads.h>`, `<setjmp.h>`, POSIX `<unistd.h>`/`<fcntl.h>`/`<dirent.h>`/`<pthread.h>`/`<dlfcn.h>`) are mapped in Section 1.3 instead of being re-wrapped.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form (e.g., `$bool_true_false_are_defined`, `$source_location`).
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (round 2)**: errors are the typed `$enum` `ClibErrorKind` (Section 9.2, band `E14420..E14439`, overflow range; the former ordinals `ERR_CLIB_001`..`ERR_CLIB_012` are documented aliases). Every OS-touching wrapper is an `ASYNC` call (Section 1.2): the calling `$routine` parks, never an OS thread. Pure-memory wrappers (`<cstring>`, `<cctype>`, `snprintf`, `sscanf`, `strtol`) are `COMPUTE`. There is no `SYNC-GATE` in this library.

## Table of contents

1. Architecture, execution classes & header coverage matrix
2. Fixed-width types, limits & boolean compatibility
3. Standard C I/O, memory, string, char, wide-char & time functions
4. Formal state machine: C-FFI boundary safety & errno propagation
5. Export declarations
6. Practical C-runtime FFI boundary example
7. Safe-wrapper layer, stream ownership, errors & omitted APIs
8. C23 additions: `<stdckdint.h>`, `<stdbit.h>`, `memset_explicit`, sized free
9. Extended API reference: errors, thread-safety, platform notes, parity, migration & tests

---

# 1. ARCHITECTURE & HEADER COVERAGE MATRIX

## 1.1 Sub-namespaces

| Sub-Namespace | C / C++ Headers Mapped | Exposed Types, Constants & Functions | Safety & Memory Bridge |
| :--- | :--- | :--- | :--- |
| **`$std::clib::types`** | `<cstdint>`, `<cstddef>`, `<climits>`, `<cfloat>`, `<cstdbool>`, `<cstdarg>`, `<cinttypes>` | Fixed-width ints `int8_t..uint64_t`, `int_leastN_t`, `int_fastN_t`, `intmax_t`, `size_t`, `ptrdiff_t`, `FLT_*`/`DBL_*`/`LDBL_*`, `INT_*`, `$bool_true_false_are_defined`, `*args`, `imaxabs`, `strtoimax` | Maps directly to native scalars & `bool` |
| **`$std::clib::stdio`** | `<cstdio>` | `CFileStream`, `c_stdin`/`c_stdout`/`c_stderr`, `C_EOF`, `C_IOFBF`/`C_IOLBF`/`C_IONBF`, `C_SEEK_*`, `c_fopen`/`c_freopen`/`c_fdopen`/`c_fclose`, `c_printf`/`c_fprintf`/`c_sprintf`/`c_snprintf`/`c_v*printf`, `c_scanf`/`c_fscanf`/`c_sscanf`/`c_v*scanf`, `c_fgets`/`c_fputs`/`c_puts`/`c_getchar`/`c_putchar`/`c_ungetc`/`c_getline`/`c_getdelim`/`c_fseek`/`c_ftell`/`c_rewind`/`c_fflush`/`c_setvbuf`/`c_perror`, `c_fmemopen`/`c_open_memstream`, `c_flockfile` | `$vmem` buffer bounds check |
| **`$std::clib::stdlib`** | `<cstdlib>` | `c_abort`, `c_exit`, `c_atexit`, `c_quick_exit`, `c_abs`/`c_llabs`, `c_div`/`c_ldiv`/`c_lldiv`, `c_strtol`/`c_strtoul`/`c_strtoll`/`c_strtoull`/`c_strtod`/`c_strtof`/`c_strtold`, `c_qsort`, `c_bsearch`, `c_getenv`/`c_setenv`/`c_unsetenv`, `c_malloc`/`c_calloc`/`c_realloc`/`c_aligned_alloc`/`c_free`/`c_free_sized`/`c_free_aligned_sized`, `c_mblen`/`c_mbstowcs`/`c_wcstombs` | `$vmem` FFI Arena |
| **`$std::clib::string`** | `<cstring>`, `<cctype>`, `<cwchar>`, `<cwctype>`, `<cuchar>` | `c_memcpy`, `c_memmove`, `c_memset`, `c_memset_explicit`, `c_memcmp`, `c_memchr`, `c_strlen`, `c_strnlen`, `c_strcmp`, `c_strncmp`, `c_strchr`, `c_strrchr`, `c_strstr`, `c_strspn`, `c_strcspn`, `c_strpbrk`, `c_strerror_r`, `isalnum..isxdigit` (all eleven `<ctype.h>` classes), `tolower`, `toupper`, `c_wcslen`..., `c_mbrtoc8`/`c_c8rtomb`/`c_mbrtoc16`/`c_c16rtomb`/`c_mbrtoc32`/`c_c32rtomb` | Bounds-checked slices |
| **`$std::clib::time`** | `<ctime>` | `time_t`, `clock_t`, `CTimespec`, `CTimeTm`, `c_time`, `c_clock`, `c_difftime`, `c_mktime`, `c_timegm`, `c_gmtime_r`, `c_localtime_r`, `c_strftime`, `c_timespec_get`, `c_timespec_getres`, `c_nanosleep` | Bridges `$std::time` / `<chrono>` |
| **`$std::clib::diag`** | `<cassert>`, `<cerrno>`, `<csignal>`, `<clocale>` | `c_assert`, `c_errno()`, `c_set_errno`, `EDOM`, `ERANGE`, `EILSEQ` and the POSIX `E*` table, `SIGINT`, `SIGILL`, `SIGABRT`, `SIGFPE`, `SIGSEGV`, `SIGTERM`, `raise`, `signal`, `c_setlocale`, `c_localeconv` | Maps to `$panic` & `Errc` |
| **`$std::clib::checked`** | `<stdckdint.h>`, `<stdbit.h>` | `ckd_add`, `ckd_sub`, `ckd_mul`, `stdc_leading_zeros`, `stdc_trailing_zeros`, `stdc_count_ones`, `stdc_bit_width`, `stdc_bit_floor`, `stdc_bit_ceil`, `stdc_first_leading_one`, ... | Native `Result`-returning checked ops |
| **`$std::clib::safe`** | (none: Vetra safe layer, Section 7) | slice/`Result` forms of the raw functions: `snprintf_into`, `read_into`, `write_from`, `strtol_checked`, `with_cstring` | Pointer/length paired, `errno` captured |

## 1.2 Execution classes (Hyper-Async contract)

C stdio and the OS entry points are blocking by nature. In Vetra every such call is dispatched through the translational engine's foreign-call ring ([`translational-engine.md`](../../engines/translational-engine.md)): the wrapper is an `$async $fn`, returns `$handle[T]`, and `await` parks only the calling routine.

| Class | Functions | Behaviour |
| :-: | :--- | :--- |
| **COMPUTE** | `<cstring>`, `<cctype>`, `<cwctype>`, `c_snprintf`/`c_sprintf`/`c_vsnprintf`, `c_sscanf`/`c_vsscanf`, `c_strto*`, `c_abs`/`c_div`, `c_qsort`/`c_bsearch` (comparator runs on the caller), `c_time`/`c_clock`/`c_difftime`/`c_mktime`/`c_gmtime_r`/`c_localtime_r`/`c_strftime`, `c_errno`, `c_getenv`/`c_setenv` (process-local table), `c_ungetc`, `c_feof`/`c_ferror`/`c_clearerr`/`c_fileno`, `c_setvbuf` before first I/O, `c_malloc` family, `ckd_*`, `stdc_*` | never parks; a pure instruction sequence on the caller |
| **ASYNC** | every function that performs OS I/O or may wait: `c_fopen`/`c_freopen`/`c_fdopen`/`c_fclose`/`c_fflush`/`c_remove`/`c_rename`/`c_tmpfile`, `c_fread`/`c_fwrite`/`c_fgets`/`c_fputs`/`c_fgetc`/`c_fputc`/`c_getc`/`c_putc`/`c_getchar`/`c_putchar`/`c_puts`/`c_getline`/`c_getdelim`, `c_printf`/`c_fprintf`/`c_dprintf`/`c_vprintf`/`c_vfprintf`, `c_scanf`/`c_fscanf`/`c_vscanf`/`c_vfscanf`, `c_fseek`/`c_ftell`/`c_rewind`/`c_fgetpos`/`c_fsetpos`, `c_perror`, `c_nanosleep`, `c_timespec_get` (vDSO, fast) is COMPUTE | return `$handle[T]`; the buffered fast path (data already in the `FILE` buffer) completes the handle inline without suspension, so `await` of a ready handle never parks; completion on refill/flush via `$intr_cycle` |
| **SYNC-GATE** | none | the C wrappers introduce no engine gate |
| **diverging** | `c_abort`, `c_exit`, `c_quick_exit`, `c_raise(SIGABRT/SIGFPE/...)` | never return (`!`); `c_exit` runs registered exit hooks (Section 3.2, `register_exit_hook` in [`std-hooks-library.md`](std-hooks-library.md)) then `$drop`s statics; `c_quick_exit` skips them; `c_abort` is a `$panic`-free immediate abort (`UD2`/`UDF` + minidump) |

## 1.3 Headers deliberately mapped to other libraries

| C header | Vetra home | Notes |
| :--- | :--- | :--- |
| `<math.h>`, `<tgmath.h>`, `<complex.h>`, `<fenv.h>` | [`std-math-library.md`](../math/std-math-library.md) | generic `sin`/`cos`/... are overloaded by type; `fenv` rounding/exception flags are the math library's `FloatEnv` |
| `<stdatomic.h>`, `<threads.h>` (C11 `thrd_*`, `mtx_*`, `cnd_*`, `tss_*`, `call_once`) | [`std-concurrency-library.md`](std-concurrency-library.md) | `thrd_create` -> `Thread::spawn`, `mtx_t` -> `Mutex`, `cnd_t` -> `ConditionVariable`, `once_flag` -> `OnceFlag`, `_Atomic T` -> `Atomic[T]` |
| `<setjmp.h>` | N-A | `setjmp`/`longjmp` skip `$drop` and break the borrow checker; use `$panic`/`$recover` (error document Section 2) |
| `<unistd.h>`, `<fcntl.h>`, `<sys/stat.h>`, `<dirent.h>` | [`std-fs-library.md`](std-fs-library.md), [`std-io-library.md`](std-io-library.md) | `open/read/write/close` -> `File`; `stat` -> `FileMetadata`; `opendir/readdir` -> `DirIterator` |
| `<sys/socket.h>`, `<netdb.h>`, `<poll.h>`, `<sys/epoll.h>` | `$std::net` (std/net) and [`std-io-library.md`](std-io-library.md) | async by construction |
| `<pthread.h>`, `<semaphore.h>` | [`std-concurrency-library.md`](std-concurrency-library.md) | `pthread_*` -> `Thread`, `Mutex`, `SharedMutex`, `ConditionVariable`, `CoordSemaphore` (`$std::sync::CountingSemaphore` for the permit-weighted form) |
| `<dlfcn.h>`, `<link.h>` | [`translational-engine.md`](../../engines/translational-engine.md) | `dlopen`/`dlsym` are the translational engine's `ForeignLibrary::load`; every call is audited (`ffi.dlopen` audit event) |
| `<sys/mman.h>` | [`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md), [`std-io-library.md`](std-io-library.md) | `mmap` -> `MmapRegion`; `mprotect` -> `vmem_protect` |
| `<signal.h>` `sigaction`, `<sys/wait.h>`, `<spawn.h>`, `system`, `popen` | [`std-process-library.md`](../systems/std-process-library.md), [`std-interrupts-library.md`](../systems/std-interrupts-library.md) | `system()` is deliberately not exported (shell injection) |
| `<locale.h>` beyond `"C"` | N-A | Vetra text and number formatting is locale-free (`$std::strings` format specs); `c_setlocale` accepts only `"C"`/`"C.UTF-8"`/`""` |
| `<stdnoreturn.h>`, `<iso646.h>`, `<stdalign.h>` | language | `!` return type with `@noreturn`; `and`/`or` are Vetra operators; `@align(N)` / `align_of` |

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
$type: intmax_t  <- int64;
$type: uintmax_t <- uint64;
$type: size_t    <- uint64;
$type: ssize_t   <- int64;           # POSIX
$type: ptrdiff_t <- int64;
$type: byte_t    <- uint8;
$type: wchar_t   <- uint32;          # 16-bit (uint16) on Windows targets; see Section 9.3
$type: char16_t  <- uint16;
$type: char32_t  <- uint32;
$type: char8_t   <- uint8;
$type: max_align_t <- uint128;       # alignment 16 on x86-64/AArch64

# least/fast families: exactly the fixed-width type of the same size on all supported targets
$type: int_least8_t  <- int8;   $type: int_least16_t <- int16;  $type: int_least32_t <- int32;  $type: int_least64_t <- int64;
$type: uint_least8_t <- uint8;  $type: uint_least16_t <- uint16; $type: uint_least32_t <- uint32; $type: uint_least64_t <- uint64;
$type: int_fast8_t   <- int8;   $type: int_fast16_t  <- int32;  $type: int_fast32_t  <- int32;  $type: int_fast64_t  <- int64;
$type: uint_fast8_t  <- uint8;  $type: uint_fast16_t <- uint32; $type: uint_fast32_t <- uint32; $type: uint_fast64_t <- uint64;

# 2. Integer & Floating-Point Bounds (<climits> / <cfloat> / <cstdint> limits)
$const: u32 CHAR_BIT     <- 8;
$const: i32 INT8_MIN     <- -128;                $const: i32 INT8_MAX    <- 127;                 $const: u32 UINT8_MAX  <- 255;
$const: i32 INT16_MIN    <- -32768;              $const: i32 INT16_MAX   <- 32767;               $const: u32 UINT16_MAX <- 65535;
$const: i32 INT32_MIN    <- -2147483648;
$const: i32 INT32_MAX    <- 2147483647;          $const: u32 UINT32_MAX  <- 4294967295;
$const: i64 INT64_MIN    <- -9223372036854775808; $const: i64 INT64_MAX  <- 9223372036854775807;
$const: u64 UINT64_MAX   <- 0xFFFFFFFF_FFFFFFFF;
$const: u64 SIZE_MAX     <- 0xFFFFFFFF_FFFFFFFF;
$const: i64 PTRDIFF_MAX  <- 9223372036854775807; $const: i64 PTRDIFF_MIN <- -9223372036854775808;
$const: i32 FLT_RADIX    <- 2;
$const: i32 FLT_MANT_DIG <- 24;                  $const: i32 DBL_MANT_DIG <- 53;                  $const: i32 LDBL_MANT_DIG <- 64;     # x86-64 extended; 113 on AArch64 Linux (binary128), 53 on Windows/Apple
$const: i32 FLT_DIG      <- 6;                   $const: i32 DBL_DIG      <- 15;
$const: i32 FLT_DECIMAL_DIG <- 9;                $const: i32 DBL_DECIMAL_DIG <- 17;
$const: i32 FLT_MIN_EXP  <- -125;                $const: i32 FLT_MAX_EXP  <- 128;
$const: i32 DBL_MIN_EXP  <- -1021;               $const: i32 DBL_MAX_EXP  <- 1024;
$const: f32 FLT_EPSILON  <- 1.19209290e-07;
$const: f32 FLT_MIN      <- 1.17549435e-38;
$const: f32 FLT_MAX      <- 3.40282347e+38;
$const: f32 FLT_TRUE_MIN <- 1.40129846e-45;      # smallest subnormal (C11)
$const: f64 DBL_EPSILON  <- 2.2204460492503131e-16;
$const: f64 DBL_MIN      <- 2.2250738585072014e-308;
$const: f64 DBL_MAX      <- 1.7976931348623157e+308;
$const: f64 DBL_TRUE_MIN <- 4.9406564584124654e-324;
$const: i32 FLT_EVAL_METHOD <- 0;                # no excess precision on x86-64 SSE2 / AArch64

# 3. C Boolean Compatibility (<cstdbool>)
$type: c_bool <- bool;
$const: bool $bool_true_false_are_defined <- true;
```

- **`char` is always 8 bits and unsigned-agnostic**: Vetra has no `char`; `c_char` below is `uint8` for byte strings and `char32_t`/`str` for text. `CHAR_BIT == 8` on every supported target.
- **`INT32_MIN` literal**: written as `-2147483648` (the unary minus applies to a constant-folded `i32` literal; no promotion warning as in C).
- **`LDBL_*`** differ per target (80-bit x87 extended on x86-64 SysV, binary128 on AArch64 Linux, binary64 on MSVC/Apple); portable code uses `f64` or `f128` of the datatypes docs.
- **Printf length macros** of `<cinttypes>` (`PRId64`, `PRIu8`, `SCNx32`, ...) are N-A: the typed format engine ([`std-strings-and-format-library.md`](std-strings-and-format-library.md)) infers the width from the argument type; `c_snprintf` accepts the C specifiers `%d %i %u %x %X %o %c %s %p %f %e %g %a %zu %zd %lld %llu %jd %ju %hhd %hd %ld %lu %Lf %%` and checks them against the typed argument pack (Section 3.1).

---

# 3. STANDARD C I/O, MEMORY, STRING, CHAR & TIME FUNCTIONS

## 3.1 `<cstdio>`

```vetra
# 1. <cstdio>
$const: i32   C_EOF          <- -1;
$const: u32   C_BUFSIZ       <- 8192;
$const: u32   C_FOPEN_MAX    <- 256;
$const: u32   C_FILENAME_MAX <- 4096;
$const: u32   C_L_tmpnam     <- 256;
$const: u32   C_TMP_MAX      <- 238328;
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

# File Lifecycle, Buffer Control & Error Status           (ASYNC unless marked COMPUTE; see Section 1.2)
$fn:"c_fopen"(str path, str mode) -> $handle[Result[*mut CFileStream, ClibError]];
$fn:"c_freopen"(str path, str mode, *mut CFileStream fp) -> $handle[Result[*mut CFileStream, ClibError]];
$fn:"c_fdopen"(i32 fd, str mode) -> Result[*mut CFileStream, ClibError];                # COMPUTE: wraps an existing descriptor
$fn:"c_fclose"(*mut CFileStream fp) -> $handle[i32];                                    # flushes, then closes; EOF on error
$fn:"c_fflush"(*mut CFileStream fp) -> $handle[i32];                                    # null flushes all open output streams
$fn:"c_setbuf"(*mut CFileStream fp, *mut u8 buf) -> void;                               # COMPUTE; only before the first I/O
$fn:"c_setvbuf"(*mut CFileStream fp, *mut u8 buf, i32 mode, size_t size) -> i32;        # COMPUTE
$fn:"c_tmpfile"() -> $handle[Result[*mut CFileStream, ClibError]];
$fn:"c_tmpnam_s"(*mut u8 dst, size_t max_len) -> i32;                                   # COMPUTE; prefer mkstemp (fs library) - races
$fn:"c_remove"(str path) -> $handle[i32];
$fn:"c_rename"(str old_path, str new_path) -> $handle[i32];
$fn:"c_fileno"(*mut CFileStream fp) -> i32;                                             # COMPUTE
$fn:"c_feof"(*mut CFileStream fp) -> i32;                                               # COMPUTE
$fn:"c_ferror"(*mut CFileStream fp) -> i32;                                             # COMPUTE
$fn:"c_clearerr"(*mut CFileStream fp) -> void;                                          # COMPUTE
$fn:"c_perror"(str msg) -> $handle[void];
$fn:"c_flockfile"(*mut CFileStream fp) -> void;                                         # recursive stream lock; paired with c_funlockfile
$fn:"c_ftrylockfile"(*mut CFileStream fp) -> i32;
$fn:"c_funlockfile"(*mut CFileStream fp) -> void;
$fn:"c_fmemopen"(*mut void buf, size_t size, str mode) -> Result[*mut CFileStream, ClibError];     # in-memory FILE over a $vmem buffer (COMPUTE)
$fn:"c_open_memstream"(*mut *mut u8 bufp, *mut size_t sizep) -> Result[*mut CFileStream, ClibError];

# File Positioning
$fn:"c_fseek"(*mut CFileStream fp, i64 offset, i32 origin) -> $handle[i32];
$fn:"c_ftell"(*mut CFileStream fp) -> i64;                                              # COMPUTE: tracked logical position
$fn:"c_rewind"(*mut CFileStream fp) -> $handle[void];
$fn:"c_fgetpos"(*mut CFileStream fp, *mut CFposT pos) -> i32;                           # COMPUTE
$fn:"c_fsetpos"(*mut CFileStream fp, *const CFposT pos) -> $handle[i32];

# Formatted Print & Scan Family
$fn:"c_printf"(str fmt, *args) -> $handle[i32];
$fn:"c_fprintf"(*mut CFileStream fp, str fmt, *args) -> $handle[i32];
$fn:"c_sprintf"(*mut u8 buf, str fmt, *args) -> i32;                                    # COMPUTE; $unsafe (no bound): omitted from the safe export, see Section 7.3
$fn:"c_snprintf"(*mut u8 buf, size_t buf_sz, str fmt, *args) -> i32;                    # COMPUTE; returns the would-be length like C99
$fn:"c_dprintf"(i32 fd, str fmt, *args) -> $handle[i32];
$fn:"c_vprintf"(str fmt, VaList ap) -> $handle[i32];
$fn:"c_vfprintf"(*mut CFileStream fp, str fmt, VaList ap) -> $handle[i32];
$fn:"c_vsprintf"(*mut u8 buf, str fmt, VaList ap) -> i32;
$fn:"c_vsnprintf"(*mut u8 buf, size_t buf_sz, str fmt, VaList ap) -> i32;               # COMPUTE
$fn:"c_scanf"(str fmt, *args) -> $handle[i32];
$fn:"c_fscanf"(*mut CFileStream fp, str fmt, *args) -> $handle[i32];
$fn:"c_sscanf"(str src, str fmt, *args) -> i32;                                         # COMPUTE; returns matched count or C_EOF
$fn:"c_vscanf"(str fmt, VaList ap) -> $handle[i32];
$fn:"c_vfscanf"(*mut CFileStream fp, str fmt, VaList ap) -> $handle[i32];
$fn:"c_vsscanf"(str src, str fmt, VaList ap) -> i32;                                    # COMPUTE

# Unformatted Character, Line, Pushback & Block I/O
$fn:"c_fgetc"(*mut CFileStream fp) -> $handle[i32];
$fn:"c_getc"(*mut CFileStream fp) -> $handle[i32];
$fn:"c_getchar"() -> $handle[i32];
$fn:"c_fgets"(*mut u8 buf, i32 max_count, *mut CFileStream fp) -> $handle[*mut u8];
$fn:"c_ungetc"(i32 ch, *mut CFileStream fp) -> i32;                                     # COMPUTE: pushback buffer, at least 1 char guaranteed
$fn:"c_getline"(*mut *mut u8 lineptr, *mut size_t n, *mut CFileStream fp) -> $handle[i64];
$fn:"c_getdelim"(*mut *mut u8 lineptr, *mut size_t n, i32 delim, *mut CFileStream fp) -> $handle[i64];
$fn:"c_fputc"(i32 ch, *mut CFileStream fp) -> $handle[i32];
$fn:"c_putc"(i32 ch, *mut CFileStream fp) -> $handle[i32];
$fn:"c_putchar"(i32 ch) -> $handle[i32];
$fn:"c_fputs"(str s, *mut CFileStream fp) -> $handle[i32];
$fn:"c_puts"(str s) -> $handle[i32];
$fn:"c_fread"(*mut void ptr, size_t size, size_t count, *mut CFileStream fp) -> $handle[size_t];
$fn:"c_fwrite"(*const void ptr, size_t size, size_t count, *mut CFileStream fp) -> $handle[size_t];
```

- **Handles resolve to C results**: `await c_fgetc(fp)` yields the `int` of C (`0..255` or `C_EOF`); the `$handle[Result[...]]` forms of `c_fopen`/`c_freopen`/`c_tmpfile` carry `Err(ClibError)` with `errno` instead of C's `NULL`+`errno` pair. The `i32` forms keep C's `0`/`C_EOF` convention and set the thread-local `errno` visible through `c_errno()` of the awaiting routine.
- **Mode strings** (`c_fopen`): `r`, `w`, `a`, `r+`, `w+`, `a+`, optional `b` (no-op, kept for portability), optional C11 `x` (exclusive create), POSIX `e` (`O_CLOEXEC`, **always on** in Vetra) and `m` (mmap hint, ignored). Anything else -> `ERR_CLIB_INVALID_MODE`. Text mode translates `\r\n` only on Windows.
- **`c_ungetc`** guarantees one pushed-back character; a second push without a read returns `C_EOF`. `c_fseek`/`c_rewind` discard the pushback buffer.
- **Interleaved read/write** on `r+`/`w+`/`a+` streams requires an intervening `c_fflush` or `c_fseek` (C11 7.21.5.3); the wrapper enforces it in the debug profile (`ERR_CLIB_STREAM_STATE`).
- **printf conversions** are checked: a literal `fmt` is verified at compile time against the typed `*args` pack; a non-literal `fmt` is verified at run time (`ERR_CLIB_FORMAT_ARGUMENT_MISMATCH`). `%n` is **rejected** (`ERR_CLIB_FORMAT_FORBIDDEN`): it is a write-what-where primitive.

## 3.2 `<cstdlib>`

```vetra
# 2. <cstdlib>
$struct: DivT   { $field: i32 quot; $field: i32 rem; }
$struct: LDivT  { $field: i64 quot; $field: i64 rem; }
$struct: LLDivT { $field: i64 quot; $field: i64 rem; }
$const: i32 C_EXIT_SUCCESS <- 0;
$const: i32 C_EXIT_FAILURE <- 1;
$const: i32 C_RAND_MAX     <- 2147483647;                  # exported only so ported code compiles; rand/srand are not provided (Section 7.3)

$fn:"c_abs"(i32 n) -> i32;                                  # c_abs(INT32_MIN) == INT32_MIN (C UB); debug profile: panic
$fn:"c_llabs"(i64 n) -> i64;
$fn:"c_div"(i32 num, i32 den) -> DivT;                       # den == 0 traps like the language's integer `//`/`%` (C UB; Vetra `/` is true division and never traps); INT32_MIN / -1 wraps in $release
$fn:"c_ldiv"(i64 num, i64 den) -> LDivT;
$fn:"c_lldiv"(i64 num, i64 den) -> LLDivT;
$fn:"c_strtol"(str s, i32 base <- 10) -> Result[i64, ClibError];
$fn:"c_strtoll"(str s, i32 base <- 10) -> Result[i64, ClibError];
$fn:"c_strtoul"(str s, i32 base <- 10) -> Result[u64, ClibError];
$fn:"c_strtoull"(str s, i32 base <- 10) -> Result[u64, ClibError];
$fn:"c_strtod"(str s) -> Result[f64, ClibError];
$fn:"c_strtof"(str s) -> Result[f32, ClibError];
$fn:"c_strtold"(str s) -> Result[f64, ClibError];            # long double narrowed to f64 on targets where LDBL == binary64; use f128 parse in the charconv library
$fn:"c_getenv"(str name) -> Option[StringView];
$fn:"c_setenv"(str name, str value, bool overwrite <- true) -> Result[void, ClibError];
$fn:"c_unsetenv"(str name) -> Result[void, ClibError];
$fn:"c_abort"() -> !;
$fn:"c_exit"(i32 code) -> !;
$fn:"c_quick_exit"(i32 code) -> !;
$fn:"c_atexit"(Fn[void()] f) -> Result[void, ClibError];    # at least 32 registrations (C11 7.22.4.2); implemented by register_exit_hook, LIFO
$fn:"c_at_quick_exit"(Fn[void()] f) -> Result[void, ClibError];
$fn:"c_malloc"(size_t sz) -> *mut void;
$fn:"c_calloc"(size_t num, size_t sz) -> *mut void;         # multiplication overflow -> null + ERR_CLIB_ALLOC_SIZE_OVERFLOW
$fn:"c_realloc"(*mut void ptr, size_t sz) -> *mut void;     # realloc(p, 0) frees and returns null (C23 makes it UB; Vetra defines it)
$fn:"c_aligned_alloc"(size_t alignment, size_t size) -> *mut void;   # C17: size need not be a multiple of alignment (C11 DR 460)
$fn:"c_free"(*mut void ptr) -> void;
$fn:"c_free_sized"(*mut void ptr, size_t size) -> void;                       # C23
$fn:"c_free_aligned_sized"(*mut void ptr, size_t alignment, size_t size) -> void;   # C23
$fn:"c_qsort"(*mut void base, size_t nmemb, size_t size, Fn[i32(*const void, *const void)] cmp) -> void;
$fn:"c_bsearch"(*const void key, *const void base, size_t nmemb, size_t size, Fn[i32(*const void, *const void)] cmp) -> *mut void;
$fn:"c_mblen"(*const u8 s, size_t n) -> i32;
$fn:"c_mbstowcs"(*mut wchar_t dst, *const u8 src, size_t n) -> i64;
$fn:"c_wcstombs"(*mut u8 dst, *const wchar_t src, size_t n) -> i64;
```

- `c_qsort` is **introsort** (quick + heap fallback + insertion for `n <= 16`), `O(n log n)` worst case, **not stable**, not `qsort` of glibc (merge). A comparator that is not a strict weak order is detected in debug builds (`ERR_CLIB_BAD_COMPARATOR`); the sorted range is then unspecified but memory-safe. Prefer `sort` from [`std-iterators-and-algorithms-library.md`](std-iterators-and-algorithms-library.md).
- `c_getenv` returns an owned copy as `StringView` into a per-call snapshot buffer valid until the next `c_setenv`/`c_unsetenv` **by any thread** (the process environment is a global table; `c_setenv` serialises with an internal `SharedMutex`; concurrent `getenv`/`setenv` is memory-safe here, unlike C).
- `c_exit` ordering: registered `c_atexit` hooks (LIFO) -> flush and close all `CFileStream`s -> `$drop` of statics -> process exit. `c_atexit` hooks registered from a hook run before older hooks. `c_quick_exit` runs only `c_at_quick_exit` hooks.
- `c_strtol` base `0` auto-detects `0x`/`0` prefixes; base must be `0` or `2..36` (`ERR_CLIB_INVALID_BASE`). Leading whitespace and sign are accepted, trailing garbage is **not** an error here but reported through the safe form (`strtol_checked` returns the end offset); the raw form requires full consumption else `ERR_CLIB_STRTOX_NO_DIGITS`.

## 3.3 `<cstring>`, `<cctype>`, `<cwchar>`, `<cuchar>`

```vetra
# 3. <cstring> & <cctype>
$fn:"c_memcpy"(*mut void dst, *const void src, size_t n) -> *mut void;       # overlapping ranges: debug-profile panic (C UB); use c_memmove
$fn:"c_memmove"(*mut void dst, *const void src, size_t n) -> *mut void;
$fn:"c_memset"(*mut void dst, i32 ch, size_t n) -> *mut void;
$fn:"c_memset_explicit"(*mut void dst, i32 ch, size_t n) -> *mut void;      # C23: never elided (secure erase); lowers to secure_zero when ch == 0
$fn:"c_memcmp"(*const void lhs, *const void rhs, size_t n) -> i32;
$fn:"c_memchr"(*const void s, i32 ch, size_t n) -> *mut void;
$fn:"c_memccpy"(*mut void dst, *const void src, i32 ch, size_t n) -> *mut void;
$fn:"c_strlen"(*const u8 s) -> size_t;
$fn:"c_strnlen"(*const u8 s, size_t maxlen) -> size_t;
$fn:"c_strcmp"(*const u8 lhs, *const u8 rhs) -> i32;
$fn:"c_strncmp"(*const u8 lhs, *const u8 rhs, size_t n) -> i32;
$fn:"c_strchr"(*const u8 s, i32 ch) -> *mut u8;
$fn:"c_strrchr"(*const u8 s, i32 ch) -> *mut u8;
$fn:"c_strstr"(*const u8 haystack, *const u8 needle) -> *mut u8;            # two-way algorithm, O(n + m), constant extra space
$fn:"c_strspn"(*const u8 s, *const u8 accept) -> size_t;
$fn:"c_strcspn"(*const u8 s, *const u8 reject) -> size_t;
$fn:"c_strpbrk"(*const u8 s, *const u8 accept) -> *mut u8;
$fn:"c_strdup"(*const u8 s) -> *mut u8;                                      # C23; caller frees with c_free
$fn:"c_strndup"(*const u8 s, size_t n) -> *mut u8;
$fn:"c_strerror_r"(i32 errnum, *mut u8 buf, size_t buflen) -> i32;           # thread-safe form only; strerror() is not exported
$fn:"c_isalnum"(i32 ch) -> bool;
$fn:"c_isalpha"(i32 ch) -> bool;
$fn:"c_isblank"(i32 ch) -> bool;
$fn:"c_iscntrl"(i32 ch) -> bool;
$fn:"c_isdigit"(i32 ch) -> bool;
$fn:"c_isgraph"(i32 ch) -> bool;
$fn:"c_islower"(i32 ch) -> bool;
$fn:"c_isprint"(i32 ch) -> bool;
$fn:"c_ispunct"(i32 ch) -> bool;
$fn:"c_isspace"(i32 ch) -> bool;
$fn:"c_isupper"(i32 ch) -> bool;
$fn:"c_isxdigit"(i32 ch) -> bool;
$fn:"c_tolower"(i32 ch) -> i32;
$fn:"c_toupper"(i32 ch) -> i32;

# <cwchar> / <cwctype> (wchar_t == uint32 except Windows)
$fn:"c_wcslen"(*const wchar_t s) -> size_t;
$fn:"c_wcscmp"(*const wchar_t a, *const wchar_t b) -> i32;
$fn:"c_wmemcpy"(*mut wchar_t d, *const wchar_t s, size_t n) -> *mut wchar_t;
$fn:"c_iswalpha"(u32 wc) -> bool;   $fn:"c_iswdigit"(u32 wc) -> bool;   $fn:"c_iswspace"(u32 wc) -> bool;
$fn:"c_towlower"(u32 wc) -> u32;    $fn:"c_towupper"(u32 wc) -> u32;

# <cuchar> (C23 adds char8_t): incremental conversion with explicit state
$struct: CMbState { $field: u32 s0; $field: u32 s1; }                        # opaque mbstate_t (zero-initialised == initial state)
$fn:"c_mbrtoc8"(*mut char8_t pc8, *const u8 s, size_t n, *mut CMbState ps) -> size_t;
$fn:"c_c8rtomb"(*mut u8 s, char8_t c8, *mut CMbState ps) -> size_t;
$fn:"c_mbrtoc16"(*mut char16_t pc16, *const u8 s, size_t n, *mut CMbState ps) -> size_t;
$fn:"c_c16rtomb"(*mut u8 s, char16_t c16, *mut CMbState ps) -> size_t;
$fn:"c_mbrtoc32"(*mut char32_t pc32, *const u8 s, size_t n, *mut CMbState ps) -> size_t;
$fn:"c_c32rtomb"(*mut u8 s, char32_t c32, *mut CMbState ps) -> size_t;
```

- **Narrow multibyte encoding is always UTF-8** (`MB_CUR_MAX == 4`, no locale tables). `c_mbrtoc32` returns `(size_t)-1` with `errno = EILSEQ` for invalid UTF-8, `(size_t)-2` for an incomplete sequence, `(size_t)-3` for the second unit of a surrogate pair (`c_mbrtoc16`). The safe layer maps them to `Err(ERR_CLIB_ILLEGAL_SEQUENCE)`/`Ok(NeedMore)`.
- **`<ctype>` is ASCII-only and locale-free**: `c_isalpha(0xE9)` is `false` (the `"C"` locale). Unicode classification lives in `$std::strings` (`char32` methods). Arguments outside `-1..255` are a debug-profile panic (C UB); `$release` returns `false`/the argument unchanged.
- **`c_memcmp` is not constant-time**; constant-time comparison is `ct_eq` in the crypto library. `c_memset` before `c_free` may be elided by the optimiser; use `c_memset_explicit` or `secure_zero`.
- **`c_strstr` with an empty needle** returns `haystack` (C semantics). All `c_str*` functions require NUL-terminated input; pointers not backed by a NUL within the allocation are caught by the `$vmem` bounds check (debug-profile panic).

## 3.4 `<ctime>`, `<cassert>`, `<cerrno>`, `<csignal>`, `<clocale>`

```vetra
# 4. <ctime>, <cassert>, <cerrno>, <csignal> & <clocale>
$struct: CTimeTm {
    $field: i32 tm_sec; $field: i32 tm_min; $field: i32 tm_hour;
    $field: i32 tm_mday; $field: i32 tm_mon; $field: i32 tm_year;
    $field: i32 tm_wday; $field: i32 tm_yday; $field: i32 tm_isdst;
    $field: i64 tm_gmtoff; $field: str tm_zone;               # POSIX/BSD extension fields
}
$struct: CTimespec { $field: i64 tv_sec; $field: i64 tv_nsec; }

$const: i32 C_TIME_UTC <- 1;                                  # timespec_get base
$const: i64 C_CLOCKS_PER_SEC <- 1000000;

$const: i32 C_EPERM   <- 1;   $const: i32 C_ENOENT  <- 2;   $const: i32 C_EINTR   <- 4;   $const: i32 C_EIO     <- 5;
$const: i32 C_EBADF   <- 9;   $const: i32 C_EAGAIN  <- 11;  $const: i32 C_ENOMEM  <- 12;  $const: i32 C_EACCES  <- 13;
$const: i32 C_EEXIST  <- 17;  $const: i32 C_ENOTDIR <- 20;  $const: i32 C_EISDIR  <- 21;  $const: i32 C_EINVAL  <- 22;
$const: i32 C_EMFILE  <- 24;  $const: i32 C_ENOSPC  <- 28;  $const: i32 C_EPIPE   <- 32;
$const: i32 C_EDOM    <- 33;
$const: i32 C_ERANGE  <- 34;
$const: i32 C_EILSEQ  <- 84;
$const: i32 C_SIGINT  <- 2;
$const: i32 C_SIGILL  <- 4;
$const: i32 C_SIGABRT <- 6;
$const: i32 C_SIGFPE  <- 8;
$const: i32 C_SIGSEGV <- 11;
$const: i32 C_SIGTERM <- 15;

$fn:"c_time"(*mut i64 tloc) -> i64;                           # COMPUTE (vDSO)
$fn:"c_clock"() -> i64;                                       # COMPUTE: process CPU time in C_CLOCKS_PER_SEC units
$fn:"c_difftime"(i64 t1, i64 t0) -> f64;
$fn:"c_mktime"(*mut CTimeTm tm) -> i64;                       # normalises tm; -1 when not representable
$fn:"c_timegm"(*mut CTimeTm tm) -> i64;                       # C23, UTC, no timezone lookup
$fn:"c_gmtime_r"(*const i64 t, *mut CTimeTm out) -> *mut CTimeTm;
$fn:"c_localtime_r"(*const i64 t, *mut CTimeTm out) -> *mut CTimeTm;
$fn:"c_strftime"(*mut u8 s, size_t max, str fmt, *const CTimeTm tm) -> size_t;   # 0 when the result would not fit (not an error)
$fn:"c_timespec_get"(*mut CTimespec ts, i32 base) -> i32;     # COMPUTE; returns base or 0
$fn:"c_timespec_getres"(*mut CTimespec ts, i32 base) -> i32;  # C23
$fn:"c_nanosleep"(*const CTimespec req, *mut CTimespec rem) -> $handle[i32];     # ASYNC: parks the routine on the $tc timer wheel; rem set when cancelled
$fn:"c_assert"(bool cond, str msg) -> void;
$fn:"c_errno"() -> i32;
$fn:"c_set_errno"(i32 value) -> void;
$fn:"c_raise"(i32 sig) -> i32;
$fn:"c_signal"(i32 sig, Fn[void(i32)] handler) -> Result[Fn[void(i32)], ClibError];
$fn:"c_setlocale"(i32 category, str locale) -> Option[str];   # accepts only "C", "C.UTF-8", "" (== "C.UTF-8"); others -> None
```

- **Async-Signal & Hardware Interrupt Bridge**: C `<csignal>` (`c_raise`, `c_signal`, `C_SIGINT..C_SIGTERM`) async-signal-safe handlers align with `IsrSafetyTier::HardIsrNoAlloc` (`$@ IrqNoAllocGuard`) and `IsrErrorBridge` in [`$std::interrupts`](../systems/std-interrupts-library.md). A handler installed via `c_signal` is restricted to the async-signal-safe subset: `volatile`/atomic stores, `c_raise`, `c_abort`, `c_quick_exit`; anything else is rejected at install time (`ERR_CLIB_HANDLER_NOT_SIGNAL_SAFE`).
- `c_asctime`/`c_ctime`/`c_gmtime`/`c_localtime` (static buffers) are not exported (Section 7.3); `c_strftime` supports the C99 conversion set plus `%F %T %s %z %Z`; `%E*`/`%O*` modifiers are accepted and ignored (`"C"` locale).
- **`c_errno` model**: `errno` is a per-routine value saved/restored across `$await` points (the wrapper stores it in the routine control block, not in OS thread-local storage), so an `await`ed C call cannot observe another routine's `errno` after the routine migrates between carrier threads. Reads between a synchronous (`COMPUTE`) call and the next suspension are exact.
- **`c_clock`** wraps `ProcessCpuClock`; `c_time` has second resolution and is not monotonic (use `Instant`).
- **`c_assert`** is a `$panic` in `debug`, compiled out under `$release` unless `$keep_asserts` (same as C `NDEBUG`).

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
$struct: $state_clib_suspended     { $id: 6; $name: "CLIB_AWAITING_FOREIGN_RING"; $ring_slot: u32; }

$stmac: ($name <- "clib_ffi_boundary_safety_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_clib_ready;

    $transition: ($from <- &$state_clib_ready, $to <- &$state_clib_vmem_checked, $guard <- (ptr_span_validated == true)) {
        $current_state <- &$state_clib_vmem_checked;
    }
    $transition: ($from <- &$state_clib_vmem_checked, $to <- &$state_clib_calling_c, $guard <- (abi_marshaled == true)) {
        $current_state <- &$state_clib_calling_c;
    }
    $transition: ($from <- &$state_clib_calling_c, $to <- &$state_clib_suspended, $guard <- (call_is_async_class == true && fast_path_missed == true)) {
        $current_state <- &$state_clib_suspended;          # routine parked on the foreign-call ring; carrier thread is free
    }
    $transition: ($from <- &$state_clib_suspended, $to <- &$state_clib_calling_c, $guard <- (ring_completion_delivered == true)) {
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
    $transition: ($from <- &$state_clib_errno_trap, $to <- &$state_clib_ready, $guard <- (error_converted_to_result == true)) {
        $current_state <- &$state_clib_ready;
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
    $const: { CHAR_BIT, INT8_MIN, INT8_MAX, UINT8_MAX, INT16_MIN, INT16_MAX, UINT16_MAX, INT32_MIN, INT32_MAX, UINT32_MAX, INT64_MIN, INT64_MAX, UINT64_MAX, SIZE_MAX, PTRDIFF_MAX, PTRDIFF_MIN, FLT_RADIX, FLT_MANT_DIG, DBL_MANT_DIG, LDBL_MANT_DIG, FLT_DIG, DBL_DIG, FLT_DECIMAL_DIG, DBL_DECIMAL_DIG, FLT_MIN_EXP, FLT_MAX_EXP, DBL_MIN_EXP, DBL_MAX_EXP, FLT_EPSILON, FLT_MIN, FLT_MAX, FLT_TRUE_MIN, DBL_EPSILON, DBL_MIN, DBL_MAX, DBL_TRUE_MIN, FLT_EVAL_METHOD, $bool_true_false_are_defined, C_EOF, C_BUFSIZ, C_FOPEN_MAX, C_FILENAME_MAX, C_L_tmpnam, C_TMP_MAX, C_IOFBF, C_IOLBF, C_IONBF, C_SEEK_SET, C_SEEK_CUR, C_SEEK_END, C_EXIT_SUCCESS, C_EXIT_FAILURE, C_RAND_MAX, C_TIME_UTC, C_CLOCKS_PER_SEC, C_EPERM, C_ENOENT, C_EINTR, C_EIO, C_EBADF, C_EAGAIN, C_ENOMEM, C_EACCES, C_EEXIST, C_ENOTDIR, C_EISDIR, C_EINVAL, C_EMFILE, C_ENOSPC, C_EPIPE, C_EDOM, C_ERANGE, C_EILSEQ, C_SIGINT, C_SIGILL, C_SIGABRT, C_SIGFPE, C_SIGSEGV, C_SIGTERM },
    $type:  { int8_t, int16_t, int32_t, int64_t, uint8_t, uint16_t, uint32_t, uint64_t, intptr_t, uintptr_t, intmax_t, uintmax_t, size_t, ssize_t, ptrdiff_t, byte_t, wchar_t, char16_t, char32_t, char8_t, max_align_t, int_least8_t, int_least16_t, int_least32_t, int_least64_t, uint_least8_t, uint_least16_t, uint_least32_t, uint_least64_t, int_fast8_t, int_fast16_t, int_fast32_t, int_fast64_t, uint_fast8_t, uint_fast16_t, uint_fast32_t, uint_fast64_t, c_bool },
    $enum:  { ClibErrorKind },
    $var:   { c_stdin, c_stdout, c_stderr },
    $struct: { CFileStream, CFposT, VaList, DivT, LDivT, LLDivT, CTimeTm, CTimespec, CMbState, ClibError, $state_clib_ready, $state_clib_vmem_checked, $state_clib_calling_c, $state_clib_errno_trap, $state_clib_signal_caught, $state_clib_returned_ok, $state_clib_suspended },
    $fn:    { c_fopen, c_freopen, c_fdopen, c_fclose, c_fread, c_fwrite, c_fflush, c_setbuf, c_setvbuf, c_tmpfile, c_tmpnam_s, c_remove, c_rename, c_fileno, c_feof, c_ferror, c_clearerr, c_perror, c_flockfile, c_ftrylockfile, c_funlockfile, c_fmemopen, c_open_memstream, c_fseek, c_ftell, c_rewind, c_fgetpos, c_fsetpos, c_printf, c_fprintf, c_sprintf, c_snprintf, c_dprintf, c_vprintf, c_vfprintf, c_vsprintf, c_vsnprintf, c_scanf, c_fscanf, c_sscanf, c_vscanf, c_vfscanf, c_vsscanf, c_fgetc, c_getc, c_getchar, c_fgets, c_ungetc, c_getline, c_getdelim, c_fputc, c_putc, c_putchar, c_fputs, c_puts, c_abs, c_llabs, c_div, c_ldiv, c_lldiv, c_strtol, c_strtoll, c_strtoul, c_strtoull, c_strtod, c_strtof, c_strtold, c_getenv, c_setenv, c_unsetenv, c_abort, c_exit, c_quick_exit, c_atexit, c_at_quick_exit, c_malloc, c_calloc, c_realloc, c_aligned_alloc, c_free, c_free_sized, c_free_aligned_sized, c_qsort, c_bsearch, c_mblen, c_mbstowcs, c_wcstombs, c_memcpy, c_memmove, c_memset, c_memset_explicit, c_memcmp, c_memchr, c_memccpy, c_strlen, c_strnlen, c_strcmp, c_strncmp, c_strchr, c_strrchr, c_strstr, c_strspn, c_strcspn, c_strpbrk, c_strdup, c_strndup, c_strerror_r, c_isalnum, c_isalpha, c_isblank, c_iscntrl, c_isdigit, c_isgraph, c_islower, c_isprint, c_ispunct, c_isspace, c_isupper, c_isxdigit, c_tolower, c_toupper, c_wcslen, c_wcscmp, c_wmemcpy, c_iswalpha, c_iswdigit, c_iswspace, c_towlower, c_towupper, c_mbrtoc8, c_c8rtomb, c_mbrtoc16, c_c16rtomb, c_mbrtoc32, c_c32rtomb, c_time, c_clock, c_difftime, c_mktime, c_timegm, c_gmtime_r, c_localtime_r, c_strftime, c_timespec_get, c_timespec_getres, c_nanosleep, c_assert, c_errno, c_set_errno, c_raise, c_signal, c_setlocale, ckd_add, ckd_sub, ckd_mul, stdc_leading_zeros, stdc_leading_ones, stdc_trailing_zeros, stdc_trailing_ones, stdc_count_zeros, stdc_count_ones, stdc_has_single_bit, stdc_bit_width, stdc_bit_floor, stdc_bit_ceil, stdc_first_leading_zero, stdc_first_leading_one, stdc_first_trailing_zero, stdc_first_trailing_one, snprintf_into, read_into, write_from, strtol_checked, with_cstring },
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

# 7. SAFE-WRAPPER LAYER, STREAM OWNERSHIP, ERRORS & OMITTED APIs (`$std::clib`)

## 7.1 Safe-Wrapper Contract

The raw `c_*` functions above are the C ABI faithfully typed (raw pointers, `$unsafe` to call). `$std::clib::safe` adds three guarantees on top, and is what normal Vetra code uses:

1. **Pointer/length pairing**: functions taking `(ptr, len)` in C take a Vetra slice `&[u8]` / `&mut [u8]`; the length cannot be forgotten.
2. **`errno` capture**: after each call the per-routine `errno` is read and converted to `Result[T, ClibError]` where the C function signals failure (`NULL`, `-1`, `EOF`, short count).
3. **Lifetime-checked handles**: `CFileStream` owns its `FILE*`; dropping it calls `c_fclose` exactly once (`$drop`), and use-after-close is a compile-time borrow error.

```vetra
$struct: ClibError {
    $field: ClibErrorKind kind;
    $field: i32 errno_value;
    $field: string function_name;
}

# safe layer ($std::clib::safe)
$fn:"snprintf_into"(&mut [u8] dst, str fmt, *args) -> Result[usize, ClibError];                 # COMPUTE; Ok(n) is the full length, Err(ERR_CLIB_BUFFER_TOO_SMALL) when truncated (dst still holds the NUL-terminated prefix)
$fn:"read_into"(&mut CFileStream fp, &mut [u8] dst) -> $handle[Result[usize, ClibError]];       # ASYNC; Ok(0) == EOF (c_fread short count with feof)
$fn:"write_from"(&mut CFileStream fp, &[u8] src) -> $handle[Result[usize, ClibError]];          # ASYNC; short write -> Err(ERR_CLIB_EOF_OR_SHORT_COUNT)
$fn:"strtol_checked"(str s, i32 base <- 10) -> Result[(i64, usize), ClibError];                 # COMPUTE; (value, bytes consumed), ERANGE -> ERR_CLIB_STRTOX_RANGE
$fn:"with_cstring"[R](str s, Fn[R(*const u8)] body) -> Result[R, ClibError];                    # NUL-terminated stack/arena copy for the duration of `body`; interior NUL -> ERR_CLIB_INTERIOR_NUL
```

`CFileStream` ownership: `c_fopen` yields a unique owner. `c_freopen` consumes and returns the stream; `c_fdopen` takes ownership of the descriptor. A `CFileStream` is `Send` but not `Sync`; concurrent use requires `c_flockfile`/`c_funlockfile` (recursive) or a `Mutex`. `c_stdin`/`c_stdout`/`c_stderr` are process singletons (never closed by `$drop`; `c_fclose(c_stdout)` is `ERR_CLIB_STREAM_STATE`).

## 7.2 Error enum `ClibErrorKind` (`E14420..E14439`)

> **PENDING CONVENTION (R2-C6-01)**: overflow band; see the note in [`std-memory-resources-library.md`](std-memory-resources-library.md) Section 9.2 (registry row requested in error document Section 8.12).

```vetra
@error_band("E14420..E14439")
$enum: ClibErrorKind : u16 {
    ERR_CLIB_NULL_RETURN             = 14420,   # C function returned NULL and set errno
    ERR_CLIB_EOF_OR_SHORT_COUNT      = 14421,   # fread/fwrite transferred fewer items than requested
    ERR_CLIB_BUFFER_TOO_SMALL        = 14422,   # c_snprintf would truncate (returned length >= capacity)
    ERR_CLIB_FORMAT_ARGUMENT_MISMATCH = 14423,  # format specifiers do not match the typed argument pack
    ERR_CLIB_STRTOX_RANGE            = 14424,   # c_strtol/c_strtod set ERANGE
    ERR_CLIB_STRTOX_NO_DIGITS        = 14425,   # no conversion performed (end == start) or trailing garbage in the raw form
    ERR_CLIB_USE_AFTER_CLOSE         = 14426,   # runtime-detected stale CFileStream (debug profile)
    ERR_CLIB_UNSAFE_STRING_API_BLOCKED = 14427, # caller used a gets-class API that is not exported
    ERR_CLIB_ALLOC_FAILED            = 14428,   # c_malloc/c_calloc/c_realloc returned NULL
    ERR_CLIB_ALLOC_SIZE_OVERFLOW     = 14429,   # c_calloc(n, size) multiplication overflow
    ERR_CLIB_ENVIRONMENT_UNSET       = 14430,   # c_getenv name absent (returns None, code only for ? conversion)
    ERR_CLIB_SIGNAL_INVALID          = 14431,   # c_raise/c_signal with unsupported signal number
    ERR_CLIB_INVALID_MODE            = 14432,   # c_fopen/c_fdopen mode string not in the accepted grammar
    ERR_CLIB_INVALID_BASE            = 14433,   # strtol-family base not 0 or 2..36
    ERR_CLIB_ILLEGAL_SEQUENCE        = 14434,   # EILSEQ from mbrtoc*/c*rtomb/mbstowcs
    ERR_CLIB_FORMAT_FORBIDDEN        = 14435,   # format string contains %n
    ERR_CLIB_STREAM_STATE            = 14436,   # read/write interleaving without flush/seek, or I/O on an error-state stream
    ERR_CLIB_HANDLER_NOT_SIGNAL_SAFE = 14437,   # c_signal handler uses non-async-signal-safe operations
    ERR_CLIB_INTERIOR_NUL            = 14438,   # with_cstring / path argument contains an interior NUL byte
    ERR_CLIB_BAD_COMPARATOR          = 14439    # qsort/bsearch comparator violated strict weak ordering (debug)
}
```

| Legacy ordinal | Variant | Trigger |
| :--- | :--- | :--- |
| `ERR_CLIB_001` | `ERR_CLIB_NULL_RETURN` | C function returned `NULL` and set `errno` |
| `ERR_CLIB_002` | `ERR_CLIB_EOF_OR_SHORT_COUNT` | `fread`/`fwrite` transferred fewer items than requested |
| `ERR_CLIB_003` | `ERR_CLIB_BUFFER_TOO_SMALL` | `c_snprintf` would truncate (returned length >= capacity) |
| `ERR_CLIB_004` | `ERR_CLIB_FORMAT_ARGUMENT_MISMATCH` | format specifiers do not match the typed argument pack |
| `ERR_CLIB_005` | `ERR_CLIB_STRTOX_RANGE` | `c_strtol`/`c_strtod` set `ERANGE` |
| `ERR_CLIB_006` | `ERR_CLIB_STRTOX_NO_DIGITS` | no conversion performed (`end == start`) |
| `ERR_CLIB_007` | `ERR_CLIB_USE_AFTER_CLOSE` | runtime-detected stale `CFileStream` (debug profile) |
| `ERR_CLIB_008` | `ERR_CLIB_UNSAFE_STRING_API_BLOCKED` | caller used `gets`-class API that is not exported (see Section 7.3) |
| `ERR_CLIB_009` | `ERR_CLIB_ALLOC_FAILED` | `c_malloc`/`c_calloc` returned `NULL` |
| `ERR_CLIB_010` | `ERR_CLIB_ALLOC_SIZE_OVERFLOW` | `c_calloc(n, size)` multiplication overflow |
| `ERR_CLIB_011` | `ERR_CLIB_ENVIRONMENT_UNSET` | `c_getenv` name absent (returns `None`, code only for `?` conversion) |
| `ERR_CLIB_012` | `ERR_CLIB_SIGNAL_INVALID` | `c_raise` with unsupported signal number |
| (new) | `ERR_CLIB_INVALID_MODE` ... `ERR_CLIB_BAD_COMPARATOR` | see enum comments |

Slots are exhausted at `E14439`; further variants require a registry extension. The `ERR_CLIB_NNN` ordinals are names only (error document Section 8.9). Domain faults that C leaves undefined (`c_div` by zero, `c_abs(INT32_MIN)`, `c_memcpy` overlap, `<ctype>` out-of-domain arguments, unterminated strings, `c_free` of a foreign pointer) carry **no registry code**: they are `$panic`s in the debug profile (division by zero follows the language integer-division trap, gap `R2-A6-09`) and have defined wrapping/clamped results in `$release`. `Errc::EDOM`/`ERANGE` of [`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md) remain the errno-mirroring codes for `c_errno()` values.

## 7.3 Deliberately Omitted C APIs

| C API | Reason | Replacement |
| :--- | :--- | :--- |
| `gets` | removed from C11; unbounded write | `c_fgets` / `c_getline` |
| `strcpy`, `strcat`, `strncpy`, `strncat`, `sprintf`, `vsprintf` | no bound / non-terminating | `c_snprintf` / `snprintf_into`, `$std::strings` owned `string` (`c_sprintf`/`c_vsprintf` stay as raw `$unsafe` FFI only) |
| `strtok` | hidden global state, not thread-safe | `$std::strings::view` split iterators (`strtok_r` is not exported either) |
| `rand`, `srand` | poor quality, global state | [`$std::math::random`](../math/std-math-library.md) generators (`C_RAND_MAX` exported for ported code only) |
| `setjmp` / `longjmp` | skips `$drop`, breaks borrow checker | `$panic` / `$recover` |
| `atoi`, `atol`, `atof` | no error reporting | `c_strtol`, `c_strtod` |
| `asctime`, `ctime`, `gmtime`, `localtime` | static buffers | `c_gmtime_r`/`c_localtime_r`, `DateTimeUtc.format` in [`$std::time`](std-time-library.md) |
| `strerror` | static buffer | `c_strerror_r` |
| `system`, `popen` | shell injection; blocking | [`$std::process`](../systems/std-process-library.md) `Command` |
| `tmpnam`, `mktemp` | race (TOCTOU) | `NamedTemporaryFile` / `mkstemp` in [`std-fs-library.md`](std-fs-library.md) |
| `alloca`, VLAs | unbounded stack growth | `$arr[T, N]` / arena |
| `signal` return `SIG_DFL`/`SIG_IGN` sentinels | integer-as-pointer | `c_signal` returns the previous handler |
| `realloc` shrinking to zero as free-or-alloc | implementation-defined | defined as free (Section 3.2) |

## 7.4 Thread-Safety & Ownership

| API group | Thread-safety | Ownership |
| :--- | :--- | :--- |
| `c_printf` family on one `CFileStream` | locked per call (POSIX `flockfile` semantics), whole call is atomic w.r.t. other calls on the stream | caller owns the stream |
| `c_getenv` / `c_setenv` | safe (internal reader/writer lock; C is not); returns an **owned snapshot** valid until the next mutation | owned `string` |
| `c_malloc` / `c_free` | thread-safe; the pointer is **raw** and must only be used inside `$unsafe` | caller frees |
| `c_strtok`-style APIs | not exported | - |
| `c_errno` | per-routine (saved/restored across `$await`) | n/a |
| `c_gmtime_r`/`c_localtime_r` | reentrant; `c_localtime_r` reads the immutable `TzDatabase` snapshot | caller owns output |
| `c_setlocale` | process-global but only `"C"` accepted, therefore race-free | - |
| `c_signal` | handler registration serialises with an internal lock; handlers run in the interrupt bridge | handler is `'static` |

## 7.5 Platform Notes

- **`long` width**: `CLong` is 64-bit on LP64 (Linux/macOS) and 32-bit on LLP64 (Windows); always use the fixed-width aliases of Section 2 in portable code. `long double` is x87 80-bit (x86-64 SysV), binary128 (AArch64 Linux), binary64 (MSVC, Apple).
- **`wchar_t`**: 16-bit on Windows, 32-bit elsewhere; `$std::strings` uses UTF-8 and converts at the FFI boundary (`c_mbrtoc32`/`c_c32rtomb`).
- **Line endings**: text-mode `c_fopen("r")` translates CRLF on Windows only.
- **`c_clock`** wraps `ProcessCpuClock` semantics and wraps around on 32-bit `clock_t` platforms after about 72 minutes.
- **`va_list` ABI** (`VaList`): System V x86-64 passes `{gp_offset, fp_offset, overflow_arg_area, reg_save_area}`; AAPCS64 `{stack, gr_top, vr_top, gr_offs, vr_offs}`; Win64 a plain pointer; Apple arm64 a plain pointer to the stack. `VaList` hides this; `*args` packs are lowered to the platform form only when calling a *foreign* variadic function (`$extern: "C"`).
- **Stack/TLS**: wrappers run on the caller's routine stack for COMPUTE calls and on a foreign-call carrier stack (default 256 KiB) for ASYNC calls; deep C callbacks (`c_qsort` comparator) run on the caller.

---

# 8. C23 ADDITIONS: `<stdckdint.h>`, `<stdbit.h>`, `memset_explicit`, SIZED FREE

```vetra
# <stdckdint.h>: three-address checked arithmetic. Returns true when the mathematically exact result does NOT fit the result type (C23 7.20.1).
$fn:"ckd_add"[R, A, B](*mut R result, A a, B b) -> bool;
$fn:"ckd_sub"[R, A, B](*mut R result, A a, B b) -> bool;
$fn:"ckd_mul"[R, A, B](*mut R result, A a, B b) -> bool;

# <stdbit.h>: type-generic over unsigned integer types (u8..u64, u128); return u32 (count) or the argument type (floor/ceil).
$fn:"stdc_leading_zeros"[T](T v) -> u32;          $fn:"stdc_leading_ones"[T](T v) -> u32;
$fn:"stdc_trailing_zeros"[T](T v) -> u32;         $fn:"stdc_trailing_ones"[T](T v) -> u32;
$fn:"stdc_count_zeros"[T](T v) -> u32;            $fn:"stdc_count_ones"[T](T v) -> u32;
$fn:"stdc_has_single_bit"[T](T v) -> bool;        $fn:"stdc_bit_width"[T](T v) -> u32;
$fn:"stdc_bit_floor"[T](T v) -> T;                $fn:"stdc_bit_ceil"[T](T v) -> T;                # overflow of bit_ceil: wraps to 0 in C; Vetra: debug panic, release 0
$fn:"stdc_first_leading_zero"[T](T v) -> u32;     $fn:"stdc_first_leading_one"[T](T v) -> u32;     # 1-based index, 0 if none
$fn:"stdc_first_trailing_zero"[T](T v) -> u32;    $fn:"stdc_first_trailing_one"[T](T v) -> u32;
```

- `ckd_*` are `COMPUTE` and lower to `add`/`jo` (x86-64), `adds`/`b.vs` (AArch64) or `mul`+`seto`/`umulh`; `R` may be any integer type (including a narrower one than the operands). They are the C-name view of the checked arithmetic of `$std::num` (`checked_add` returning `Option`); mixed-signedness operands are exact (no promotion).
- `stdc_*` lower to `lzcnt`/`tzcnt`/`popcnt` (x86-64 BMI/ABM; `bsr`/`bsf` fallback) or `clz`/`rbit`+`clz`/`cnt` (AArch64 `cnt` via NEON); the `Result`-less forms never fail.
- `c_memset_explicit` (C23) cannot be removed by dead-store elimination; `c_free_sized`/`c_free_aligned_sized` pass the original size (and alignment) so size-class allocators skip the header lookup, and the debug profile verifies the size.
- `typeof`/`typeof_unqual`, `constexpr`, `nullptr`, `[[nodiscard]]`, `_BitInt(N)`, `#embed`, digit separators and binary literals of C23 are language-level features; their Vetra counterparts are defined in the conventions documents (`$const`/`$comptime`, `null`, wide-integer datatypes, numeric literal forms) and have no `$std::clib` surface.

---

# 9. EXTENDED API REFERENCE: ERRORS, THREAD-SAFETY, PLATFORM NOTES, PARITY, MIGRATION & TESTS

## 9.1 Cross-Language Mapping

| Task | C | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Open file | `fopen` | `std::fopen` / `fstream` | `open` | `File::open` | `FileInputStream` | `c_fopen` -> `CFileStream` |
| Bounded format | `snprintf` | `std::format_to_n` | `str.format` | `format!` | `String.format` | `c_snprintf` / `snprintf_into` |
| Parse integer | `strtol` | `std::from_chars` | `int()` | `str::parse` | `Integer.parseInt` | `c_strtol` / `strtol_checked` |
| Raw alloc | `malloc` | `operator new` | - | `alloc::alloc` | - | `c_malloc` (`$unsafe`) |
| Checked add | `ckd_add` (C23) | `std::add_sat` (C++26) | (bigint) | `checked_add` | `Math.addExact` | `ckd_add` / `checked_add` |
| Count bits | `stdc_count_ones` | `std::popcount` | `int.bit_count` | `count_ones` | `Integer.bitCount` | `stdc_count_ones` |
| Sleep | `nanosleep` | `std::this_thread::sleep_for` | `time.sleep` | `thread::sleep` | `Thread.sleep` | `c_nanosleep` (ASYNC) / `sleep` of `$std::time` |
| Environment | `getenv` | `std::getenv` | `os.environ` | `env::var` | `System.getenv` | `c_getenv` |
| Exit hook | `atexit` | `std::atexit` | `atexit.register` | - | `addShutdownHook` | `c_atexit` -> `register_exit_hook` |
| Sort | `qsort` | `std::qsort` / `std::sort` | `sorted` | `sort_unstable_by` | `Arrays.sort` | `c_qsort` (introsort) |
| Not provided | `gets`, `strtok`, `rand`, `setjmp`, `system` | same | - | - | - | N-A (Section 7.3) |

## 9.2 Error enum

See Section 7.2 (`ClibErrorKind`, `E14420..E14439`).

## 9.3 Migration: C idioms -> Vetra

| C idiom | Vetra equivalent |
| :--- | :--- |
| `FILE *f = fopen(p, "rb"); if (!f) { perror(p); return -1; }` | `$var: CFileStream f <- c_fopen(p, "rb").await?;` |
| `n = fread(buf, 1, sizeof buf, f);` | `$var: usize n <- read_into(&mut f, &mut buf).await?;` |
| `snprintf(buf, sizeof buf, "%d:%s", a, s);` | `snprintf_into(&mut buf, "%d:%s", a, s)?` |
| `long v = strtol(s, &end, 10); if (end == s) ...` | `$var: (i64, usize) r <- strtol_checked(s, 10)?;` |
| `qsort(a, n, sizeof *a, cmp);` | `c_qsort(a, n, size_of[T](), cmp)` or `sort(a)` |
| `if (__builtin_add_overflow(a, b, &r))` | `if (ckd_add(&r, a, b))` |
| `__builtin_popcountll(x)` | `stdc_count_ones(x)` |
| `atexit(cleanup);` | `c_atexit(cleanup)?;` |
| `getenv("HOME")` | `c_getenv("HOME")` (returns `Option[StringView]`) |
| `signal(SIGINT, h);` | `c_signal(C_SIGINT, h)?;` (handler must be async-signal-safe) |
| `strdup(s)` / `free(p)` | `c_strdup(s)` / `c_free(p)` (prefer owned `string`) |

## 9.4 Test Guidance

- Run every wrapper under AddressSanitizer-equivalent `$std::mem` guard pages in `debug` profile.
- Fuzz `c_snprintf` and `c_sscanf` with random format strings; the typed-argument pack must reject mismatches at compile time when the format is a literal and at runtime (`ERR_CLIB_FORMAT_ARGUMENT_MISMATCH`) otherwise; `%n` must always be rejected.
- Round-trip test: `c_strtod(c_snprintf("%.17g", x)) == x` for 10^7 random finite doubles.
- Differential test against glibc/musl/MSVC UCRT: `c_strftime` for all C99 conversions over a year of timestamps; `c_strtol` boundary values per base.
- `errno` isolation test: two routines interleave `await c_fopen` of a missing file and `c_getenv`; each must observe its own `errno` across migrations between carrier threads.

```vetra
at $env:$path::$default <- "std.clib" get { "c_fopen", "c_fgets", "c_fclose" }

$async $fn:"count_lines"(string path) -> Result[u64, ClibError] {
    $var: CFileStream f <- await c_fopen(path, "r")?;
    $var: u64 lines <- 0u;
    $var: $list<u8> buf <- $list<u8>.with_capacity(4096u);
    while ((await c_fgets(&mut buf, &f)).is_some()) { lines <- lines + 1u; }
    $ret Ok(lines);          # f is closed by $drop here
}

$async $fn:"copy_with_checked_arith"(string src, string dst) -> Result[u64, ClibError] {
    $var: CFileStream in_f  <- await c_fopen(src, "rb")?;
    $var: CFileStream out_f <- await c_fopen(dst, "wb")?;
    $var: $arr[u8, 8192] chunk;
    $var: u64 total <- 0u;
    while ($true) {
        $var: usize n <- await read_into(&mut in_f, &mut chunk)?;
        if (n == 0u) { break; }
        $var: u64 next <- 0u;
        if (ckd_add(&next, total, n as u64)) { $ret Err(ClibError { kind: ClibErrorKind::ERR_CLIB_ALLOC_SIZE_OVERFLOW, errno_value: C_ERANGE, function_name: "copy_with_checked_arith" }); }
        await write_from(&mut out_f, &chunk[0..n])?;
        total <- next;
    }
    $ret Ok(total);
}

$test: "strtol_boundaries_and_errors" {
    assert_eq(strtol_checked("9223372036854775807", 10).unwrap().0, INT64_MAX);
    assert_eq(strtol_checked("9223372036854775808", 10).unwrap_err().kind, ClibErrorKind::ERR_CLIB_STRTOX_RANGE);
    assert_eq(strtol_checked("0x7f", 0).unwrap().0, 127i64);
    assert_eq(strtol_checked("zz", 36).unwrap().0, 1295i64);
    assert_eq(strtol_checked("12", 1).unwrap_err().kind, ClibErrorKind::ERR_CLIB_INVALID_BASE);
}

$test: "snprintf_truncation_is_reported_but_terminated" {
    $var: $arr[u8, 6] buf;
    $var: Result[usize, ClibError] r <- snprintf_into(&mut buf, "%s", "abcdefghij");
    assert_eq(r.unwrap_err().kind, ClibErrorKind::ERR_CLIB_BUFFER_TOO_SMALL);
    assert_eq(c_strlen(&buf[0]), 5u);                       # "abcde" + NUL
}

$test: "ckd_add_detects_overflow" {
    $var: u8 r <- 0u8;
    assert_eq(ckd_add(&r, 200u8, 55u8), false);   assert_eq(r, 255u8);
    assert_eq(ckd_add(&r, 200u8, 56u8), true);                # r holds the wrapped result per C23
}

$bench: "snprintf_int_into_stack_buffer"(iterations: 500, warmup: 50) {
    $var: $arr[u8, 32] b;
    for (i in 0..100000) { black_box(snprintf_into(&mut b, "%d", i)); }
}
```
