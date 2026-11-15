# C-COMPATIBILITY STANDARD HEADERS & SAFE FFI LIBRARY ($std::clib)

- **NOTE**: This specification defines the complete C-Compatibility Standard Library (`$std::clib`, aliased as `$std::c`), providing type-safe, `$vmem`-bounded, `$borrow_checker`-verified bindings for all standard C headers exposed in C++: `<cstdint>`, `<cstddef>`, `<climits>`, `<cfloat>`, `<cstdbool>`, `<cstdarg>`, `<cinttypes>`, `<cstdio>`, `<cstdlib>`, `<cstring>`, `<cctype>`, `<cwchar>`, `<cwctype>`, `<cuchar>`, `<ctime>`, `<cassert>`, `<cerrno>`, `<csignal>`, `<clocale>`, and the C23 headers `<stdckdint.h>` and `<stdbit.h>`. Headers whose subject has a first-class Vetra library (`<math.h>`, `<complex.h>`, `<fenv.h>`, `<tgmath.h>`, `<stdatomic.h>`, `<threads.h>`, `<setjmp.h>`, POSIX `<unistd.h>`/`<fcntl.h>`/`<dirent.h>`/`<pthread.h>`/`<dlfcn.h>`) are mapped in Section 1.3 instead of being re-wrapped.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form (e.g., `$bool_true_false_are_defined`, `$source_location`).
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (naming)**: C names (`CreateFileW`, `SSL_CTX_new`, `__errno_location`) keep their foreign spelling only as `@link_name("...")` strings; the Vetra-side declaration name is strict snake_case ([`../../conventions/naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md) Section 9.1, lint `foreign_name_unmapped`). Foreign-style spellings in the examples below are read as pending that mapping.
- **NOTE (round 5, decisions)**: Section 13 adds the libc surface map by header (what is bridged, mapped to a Vetra library, or deliberately absent), the interop rules for `FILE`/`_IO_FILE`, `malloc`, `setjmp`/`longjmp`, `<threads.h>` versus `<pthread.h>`, per-OS `errno`, the per-OS kernel-transition matrix, and the errata of the catalogue it was checked against. Facts marked *verified* were run on the build host (glibc 2.43, x86-64 Linux); other OS rows are marked *not verified on host* and carry `PENDING CONVENTION (R5-LIBC-nn)` ids (Section 13.9). No new error codes: `ClibErrorKind` (Section 7.2) is reused.
- **NOTE (see also)**: the safe, length-carrying forms of every `<string.h>`, Annex K `_s`, `<ctype.h>`, `<wchar.h>`/`<wctype.h>`, `<uchar.h>` and `strto*` function (with verified glibc 2.43 edge cases) are in [`std-string-methods-library.md`](std-string-methods-library.md) (`$std::strmethods`); the raw `c_*` bindings below are unchanged.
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
10. Full libc inventory: header-by-header coverage matrix (ISO C23, POSIX, glibc counts)
11. Verified struct layouts, constants and glibc facts (x86-64 Linux, glibc 2.43)
12. How the core libc services lower per OS kernel family (Linux, Darwin, BSD, NT)
13. Libc interop rules and decisions: surface status, `FILE`, `malloc`, `setjmp`, threads, `errno`, kernel-transition stability & source errata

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
| `<setjmp.h>` | N-A (decision and mapping in Section 13.4) | `setjmp`/`longjmp` skip `$drop` and break the borrow checker; use `$panic`/`$recover` (error document Section 2) |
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

> **Registry note (was R2-C6-01)**: band `E14420..E14439` (`ClibErrorKind`) is registered in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) Section 8.12.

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
| `setjmp` / `longjmp` | skips `$drop`, breaks borrow checker (full decision: Section 13.4) | `$panic` / `$recover` |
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
    $var: $list[u8] buf <- $list[u8].with_capacity(4096u);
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

---

# 10. FULL LIBC INVENTORY: HEADER-BY-HEADER COVERAGE MATRIX (ISO C23, POSIX, GLIBC COUNTS)

- **NOTE (scope and method)**: this section answers "which Vetra module covers every function family and struct of the C library". It is additive to Section 1.3 (which maps whole headers) and adds the per-function-family view. **Counts were obtained on the build host** (x86-64 Linux, glibc 2.43, gcc 15.2, clang 21.1) by compiling `#include <h.h>` with `gcc -std=c23 -fsyntax-only -aux-info` and counting the prototypes declared by that header (and its `bits/` sub-headers); macro-only interfaces (`assert`, `errno`, `va_*`, `setjmp` family macros, `fpclassify`, `atomic_*`, `<tgmath.h>`) have no prototypes and are counted as 0 functions. The counts are the glibc view of strict ISO C23; the standard text itself was not available offline, so rows marked "(C23)" were identified from the glibc headers' own C23 guards.
- **NOTE (what glibc 2.43 exposes)**: `<stdbit.h>` exists in `/usr/include` (glibc), `<stdckdint.h>` ships with gcc (`/usr/lib/gcc/x86_64-linux-gnu/15/include/stdckdint.h`), not with glibc; `ATOMIC_VAR_INIT` is removed in C23 mode (gcc's `stdatomic.h` guards it with `__STDC_VERSION__ <= 201710L`): `atomic_init` is the only initialiser a C23 program may use.

## 10.1 ISO C function families: counts and Vetra home

| Header | Functions (strict C23, glibc 2.43) | Struct / aggregate types | Vetra home (module) | Remark |
| :--- | :-: | :--- | :--- | :--- |
| `<stdio.h>` | 45 | `FILE`, `fpos_t` | `$std::clib::stdio` (Section 3.1); freestanding lowering [`std-io-library.md`](std-io-library.md) 8.8 | all 45 are in the Section 3.1 tables except `gets` (removed in C11) |
| `<stdlib.h>` | 45 ISO (glibc also declares `call_once` here: 46) | `div_t`, `ldiv_t`, `lldiv_t` | `$std::clib::stdlib` (3.2) | C23 members `strfromd/strfromf/strfroml` and `memalignment` are new: mapped below (10.2) |
| `<string.h>` | 26 | none | `$std::clib::string` (3.3) | C23: `memccpy`, `memset_explicit`, `strdup`, `strndup` |
| `<ctype.h>` | 14 | none | `$std::clib::string` | `isblank` is C99; locale-free in Vetra |
| `<wchar.h>` | 59 | `mbstate_t` | `$std::clib::string` (`<cwchar>`) | |
| `<wctype.h>` | 18 | none | `$std::clib::string` | |
| `<uchar.h>` | 6 | `mbstate_t` | `$std::clib::string` | C23 adds `mbrtoc8`/`c8rtomb` |
| `<time.h>` | 14 | `struct tm`, `struct timespec` | `$std::clib::time` (3.4), `$std::time` | C23 adds `gmtime_r`, `localtime_r`, `timegm`, `timespec_getres` |
| `<locale.h>` | 2 | `struct lconv` | `$std::clib::diag` (`"C"` only) | layout in 11.1 |
| `<inttypes.h>` | 6 | `imaxdiv_t` | `$std::clib::types` | |
| `<signal.h>` | 2 (`raise`, `signal`) | none (ISO); `sigaction`/`siginfo_t` are POSIX (10.3) | `$std::clib::diag`, [`std-interrupts-library.md`](../systems/std-interrupts-library.md) | |
| `<setjmp.h>` | 3 (`setjmp`, `_setjmp`, `longjmp`) | `jmp_buf` | N-A (Section 1.3) | `$panic`/`$recover` instead |
| `<fenv.h>` | 15 | `fenv_t`, `fexcept_t` | [`std-math-library.md`](../math/std-math-library.md) `FloatEnv` | C23 adds `fegetmode`, `fesetmode`, `fesetexcept`, `fetestexceptflag` |
| `<math.h>` | 294 declared names = **104 base stems** (suffix variants `f`, `l`, `fN`, `fNx` collapsed) | none | [`std-math-library.md`](../math/std-math-library.md), [`std-numerics-library.md`](../math/std-numerics-library.md) | 57 stems are C99-C17, **47 are C23** (list in 10.2) |
| `<complex.h>` | 66 names = 22 stems x {double, `f`, `l`} | `_Complex` types | [`std-math-library.md`](../math/std-math-library.md) | `CMPLX` is a macro |
| `<threads.h>` | 25 (`thrd_*` 8, `mtx_*` 6, `cnd_*` 6, `tss_*` 4, `call_once`) | `thrd_t`, `mtx_t`, `cnd_t`, `tss_t`, `once_flag` | [`std-concurrency-library.md`](std-concurrency-library.md) | no static initialiser for `mtx_t`/`cnd_t` in C; Vetra `Mutex`/`ConditionVariable` are `const`-constructible |
| `<stdatomic.h>` | 0 prototypes (generic macros) | `atomic_flag` | [`std-sync-library.md`](std-sync-library.md) `Atomic[T]` | `ATOMIC_VAR_INIT` removed in C23 |
| `<stdbit.h>` | 70 = 14 families x 5 types (`uc us ui ul ull`) | none | `$std::clib::checked` (Section 8) | the 14 families are exactly those of Section 8 |
| `<stdckdint.h>` | 0 (macros `ckd_add/sub/mul`) | none | Section 8 | |
| `<assert.h>`, `<errno.h>`, `<stdarg.h>`, `<stddef.h>`, `<stdint.h>`, `<limits.h>`, `<float.h>`, `<stdbool.h>`, `<stdalign.h>`, `<stdnoreturn.h>`, `<iso646.h>`, `<tgmath.h>` | 0 | `va_list`, `max_align_t` | Sections 1.3, 2 | language-level or macros |

Total ISO C23 prototypes across the rows above: 45 + 45 + 26 + 14 + 59 + 18 + 6 + 14 + 2 + 6 + 2 + 3 + 15 + 294 + 66 + 25 + 70 = **710** names (of which the math and complex rows are 360 because of type-suffix variants; the language-level distinct count is 710 - 360 + 104 + 22 = 476 families).

## 10.2 C23 additions that an older list (C99/C11 era) omits

| Header | Added in C23 | Vetra mapping |
| :--- | :--- | :--- |
| `<math.h>` (47 stems) | trig-pi: `acospi asinpi atanpi atan2pi cospi sinpi tanpi`; powers/roots: `compoundn pown powr rootn rsqrt`; exp/log: `exp10 exp2m1 exp10m1 log2p1 log10p1 logp1`; ordering: `fmaximum fmaximum_mag fmaximum_mag_num fmaximum_num fminimum fminimum_mag fminimum_mag_num fminimum_num`; misc: `roundeven fromfp fromfpx ufromfp ufromfpx nextup nextdown canonicalize llogb`; narrowing: `fadd fsub fmul fdiv ffma fsqrt` and `dadd`-style `daddl ddivl dfmal dmull dsqrtl dsubl` | `$std::math` generic functions of the same stem (name sets only; no new Vetra spelling is created here). Hidden unless `__STDC_WANT_IEC_60559_EXT__` is defined (+18 names): `totalorder totalordermag getpayload setpayload setpayloadsig iseqsig` |
| `<stdlib.h>` | `strfromd strfromf strfroml`, `memalignment`, `free_sized`, `free_aligned_sized` | `$std::clib::stdlib` (formatting a float is `$std::strings`; `memalignment` is `align_of_val`) |
| `<string.h>` | `memccpy memset_explicit strdup strndup` | Section 3.3 / 8 |
| `<time.h>` | `gmtime_r localtime_r timegm timespec_getres` | Section 3.4 |
| `<fenv.h>` | `fegetmode fesetmode fesetexcept fetestexceptflag` | `FloatEnv` (mode save/restore, set-without-trap) |
| `<stdbit.h>`, `<stdckdint.h>`, `<uchar.h>` (`mbrtoc8`, `c8rtomb`) | whole headers / pairs | Section 8 and 3.3 |

## 10.3 POSIX, Linux and BSD headers: family-by-family coverage

| Header(s) | Families and structs | Vetra module | Status |
| :--- | :--- | :--- | :--- |
| `<unistd.h>`, `<fcntl.h>`, `<sys/stat.h>`, `<dirent.h>`, `<sys/uio.h>` | `open close read write lseek dup dup2 fcntl ioctl stat fstat lstat chmod chown unlink link symlink readlink mkdir rmdir pipe opendir readdir closedir`; `struct stat`, `struct dirent`, `struct iovec`, `struct flock` | [`std-fs-library.md`](std-fs-library.md) (`File`, `FileMetadata`, `DirIterator`), [`std-io-library.md`](std-io-library.md) (`readv`/`writev`, pipes, `ioctl`, `flock`) | covered |
| `<sys/mman.h>` | `mmap munmap mprotect msync mlock munlock madvise mremap shm_open shm_unlink` | [`std-memory-ops-and-casting-library.md`](std-memory-ops-and-casting-library.md) `MmapRegion`, [`std-mem-library.md`](std-mem-library.md), [`std-process-library.md`](../systems/std-process-library.md) (`shm`) | covered |
| `brk`/`sbrk` | program break | [`std-mem-library.md`](std-mem-library.md) (allocator internals); not exposed to user code | covered, internal |
| `<sys/socket.h>`, `<netinet/in.h>`, `<netdb.h>`, `<arpa/inet.h>`, `<poll.h>`, `<sys/epoll.h>` | `socket bind listen accept connect send* recv* setsockopt getsockopt shutdown getaddrinfo getnameinfo inet_pton inet_ntop poll epoll_*`; `sockaddr`, `sockaddr_in`, `sockaddr_in6`, `sockaddr_un`, `addrinfo`, `msghdr`, `pollfd`, `epoll_event` | `$std::net` ([`std-net-library.md`](../net/std-net-library.md)), [`std-io-library.md`](std-io-library.md) `AsyncIoRing` | covered |
| `<pthread.h>`, `<semaphore.h>` | threads, mutex/cond/rwlock/spin/barrier/key/once, `sem_*` | [`std-concurrency-library.md`](std-concurrency-library.md), [`std-sync-library.md`](std-sync-library.md) | covered |
| `<signal.h>` (POSIX part), `<sys/wait.h>`, `<spawn.h>`, `<sys/resource.h>` | `sigaction sigprocmask sigpending sigsuspend kill fork vfork execve waitpid waitid getrlimit setrlimit getrusage`; `sigaction`, `siginfo_t`, `rlimit`, `rusage` | [`std-process-library.md`](../systems/std-process-library.md), [`std-interrupts-library.md`](../systems/std-interrupts-library.md), engine [`process-and-hardware-control.md`](../../engines/process-and-hardware-control.md) (1.3, 1.5, 1.6) | covered; `fork`/`vfork` deliberately absent (spawn-only) |
| `<dlfcn.h>` | `dlopen dlsym dlclose dlerror` | [`translational-engine.md`](../../engines/translational-engine.md) `ForeignLibrary` | covered |
| `<time.h>` POSIX part, `<sys/time.h>` | `clock_gettime clock_nanosleep nanosleep timer_create timerfd` | [`std-time-library.md`](std-time-library.md) | covered |
| `<sys/utsname.h>`, `sysconf`, `gethostname` | `struct utsname`, `_SC_*` queries (page size, CPU count, clock ticks) | no dedicated module found by grep (`utsname`, `sysconf` appear nowhere in `docs/std` or `docs/engines`) | **GAP**: proposed as read-only host-information accessors under `$std::process` (exact spelling **PENDING CONVENTION**); `available_parallelism()` of [`std-concurrency-library.md`](std-concurrency-library.md) already covers the CPU-count query |
| `<pwd.h>`, `<grp.h>` | `getpwnam getpwuid getgrnam getgrgid`; `struct passwd`, `struct group` | none (`/etc/passwd` appears only as a path-traversal example) | **GAP**: user/group database lookups; owner mapping is currently done through `FileMetadata` uid/gid numbers only. Proposed home `$std::process` (spelling **PENDING CONVENTION**); NSS-based lookup is a blocking foreign call (ASYNC class) |
| `<ucontext.h>` (`getcontext`, `makecontext`, `swapcontext`), `<aio.h>` | user-level context switch, POSIX AIO | not specified; user-level switching is the `$routine` scheduler's job ([`std-routines-library.md`](std-routines-library.md)), AIO is superseded by `AsyncIoRing` | not applicable (deliberate) |
| `<glob.h>`, `<fnmatch.h>`, `<regex.h>`, `<wordexp.h>`, `<getopt.h>`, `<iconv.h>`, `<syslog.h>` | pattern/option/charset/log utilities | `std-fs-library`/`std-strings-and-format-library` (`fnmatch`), `std-regex-library`, `std-devtools-cli-library` (`getopt`), `std-encoding-library` (`iconv`), `std-daemon-library` (`syslog`) | covered (`wordexp` omitted: shell expansion) |

## 10.4 Dumping the symbols of the platform libc (commands run on the host)

| Goal | Command | Result on this host |
| :--- | :--- | :--- |
| libc path | `gcc -print-file-name=libc.so.6` | `/usr/lib/x86_64-linux-gnu/libc.so.6`, glibc `2.43-2ubuntu2.7` (`ldd --version`) |
| exported function names | `nm -D --defined-only $L \| awk '$2 ~ /[TWi]/ {print $3}' \| sed 's/@.*//' \| sort -u` | **2725** unique names (2201 `T`, 692 `W`, 65 `i` ifunc entries; 3168 versioned dynamic symbols in all, of which `OBJECT`s are 206) |
| defined `FUNC` dynamic symbols | `readelf -Ws --dyn-syms $L` filtered on type `FUNC` | 2893 (versioned aliases counted separately) |
| symbol versions | `readelf -V $L` | 49 `GLIBC_*` version nodes, newest `GLIBC_2.43` |
| libm | same `nm` pipeline on `libm.so.6` | 1282 unique names |
| merged libraries | `libpthread.so.0`, `libdl.so.2`, `librt.so.1`, `libutil.so.1` | 14 KiB stubs: their code lives in `libc.so.6` since glibc 2.34; `pthread_*` symbols in libc: 230 |
| struct definitions | `gcc -E` + grep as in the source chat, or the compile-and-print method of Section 11 | `pahole` and `gdb` are **not installed** on the host (not run); layouts were printed by compiled programs instead |
| disassemble one function | `objdump -d -M intel --start-address=A --stop-address=B $L` with `A` from `nm -D` (the libc here is stripped of local symbols, so an `awk` on `<name>:` finds only exported ones) | used for `__sigsetjmp`, `ldiv`, `llabs`, `atoi` (11.3) |
| trace the kernel calls | `strace -f ./a.out` | used for Section 12 |

Other platforms (documented commands, **not run here**): Darwin `nm -gU /usr/lib/system/libsystem_c.dylib` or `dyld_info -exports`; Windows `dumpbin /exports ucrtbase.dll` and `dumpbin /exports ntdll.dll`; FreeBSD `nm -D /lib/libc.so.7`.

---

# 11. VERIFIED STRUCT LAYOUTS, CONSTANTS AND GLIBC FACTS (x86-64 LINUX, GLIBC 2.43)

- **Method**: every value below was printed by a program compiled with `gcc -std=gnu23` and run on the build host (`sizeof`, `_Alignof`, `offsetof`) unless a line says otherwise. The layouts are **LP64 x86-64 Linux ABI** values; they are not portable to Darwin, BSD, Windows or 32-bit targets, whose `struct stat`, `dirent`, `sockaddr`, `sigaction` differ. Public headers define these layouts; Vetra code reaches them only through `$extern: "C"` structs declared `$repr(C)`, whose size/offset are checked by the compiler against these values on the matching target.

## 11.1 Public structs (size / alignment; selected offsets)

| Type | size / align | Offsets |
| :--- | :-: | :--- |
| `div_t` / `ldiv_t` / `lldiv_t` / `imaxdiv_t` | 8/4, 16/8, 16/8, 16/8 | `quot` at 0, `rem` after it |
| `struct tm` | 56/8 | `tm_isdst` 32, `tm_gmtoff` 40, `tm_zone` 48 (the last two are BSD/glibc extensions, not ISO) |
| `struct timespec` / `struct timeval` | 16/8 each | `tv_nsec`/`tv_usec` at 8; `time_t` and `clock_t` are 8 bytes (`CLOCKS_PER_SEC` = 1,000,000) |
| `struct lconv` | 96/8 | `grouping` 16, `int_frac_digits` 80, `int_n_sign_posn` 93 |
| `struct stat` | 144/8 | `st_dev` 0, `st_ino` 8, `st_nlink` 16, `st_mode` 24, `st_uid` 28, `st_rdev` 40, `st_size` 48, `st_blksize` 56, `st_blocks` 64, `st_atim` 72, `st_mtim` 88, `st_ctim` 104 |
| `struct dirent` | 280/8 | `d_ino` 0, `d_off` 8, `d_reclen` 16, `d_type` 18, `d_name` 19 |
| `struct iovec` | 16/8 | `iov_len` 8 |
| `struct sockaddr` / `sockaddr_in` / `sockaddr_in6` / `sockaddr_un` / `sockaddr_storage` | 16/2, 16/4, 28/4, 110/2, 128/8 | `sin_port` 2, `sin_addr` 4; `sin6_addr` 8, `sin6_scope_id` 24 |
| `struct addrinfo` | 48/8 | `ai_addrlen` 16, `ai_addr` 24, `ai_canonname` 32, `ai_next` 40 |
| `struct msghdr` / `cmsghdr` | 56/8, 16/8 | `msg_iov` 16, `msg_control` 32, `msg_flags` 48 |
| `struct pollfd` | 8/4 | `events` 4, `revents` 6 |
| `struct epoll_event` | 12/**1** (packed on x86-64 only) | `data` 4; on every other architecture it is 16/8 (not run: header knowledge) |
| `struct sigaction` | 152/8 | `sa_mask` 8, `sa_flags` 136, `sa_restorer` 144; `sigset_t` 128 bytes (1024 bits), `siginfo_t` 128, `stack_t` 24 |
| `struct rlimit` / `struct rusage` / `struct utsname` | 16/8, 144/8, 390/1 | `utsname.nodename` 65 (six 65-byte fields) |
| `jmp_buf` / `sigjmp_buf` | **200**/8 | the 8 saved registers are 64 bytes; the rest is the saved-mask flag and a 128-byte `sigset_t` |
| `fenv_t` / `fexcept_t` / `mbstate_t` / `fpos_t` | 32/4, 2/2, 8/4, 16/8 | |
| `FILE` (`struct _IO_FILE`) | 216/8 | `_flags` 0, `_IO_read_ptr` 8, `_IO_read_end` 16, `_IO_write_ptr` 40, `_IO_buf_base` 56, `_chain` 104, `_fileno` 112, `_lock` 136, `_wide_data` 160, `_mode` 192 (the vtable pointer follows the 216 bytes, in `_IO_FILE_plus`) |
| `thrd_t`, `mtx_t`, `cnd_t`, `tss_t`, `once_flag`, `atomic_flag` | 8/8, 40/8, 48/8, 4/4, 4/4, 1/1 | `thrd_t` is `unsigned long` |
| `pthread_t`, `_mutex_t`, `_cond_t`, `_rwlock_t`, `_attr_t`, `sem_t`, `_barrier_t`, `_spinlock_t`, `_key_t`, `_once_t` | 8, 40, 48, 56, 56, 32, 32, 4, 4, 4 | |
| `va_list` (SysV x86-64) | 24/8 (an array of one 24-byte struct) | matches the `{gp_offset, fp_offset, overflow_arg_area, reg_save_area}` form of Section 7.5 |
| `struct passwd` / `struct group` / `struct flock` / `struct sysinfo` | 48/8, 32/8, 32/8, 112/8 | |
| `wchar_t`, `wint_t`, `max_align_t`, `long double` | 4, 4, 32/16, 16/16 | |

## 11.2 Constants

`BUFSIZ` 8192, `EOF` -1, `FOPEN_MAX` 16, `FILENAME_MAX` 4096, `L_tmpnam` 20, `TMP_MAX` 238328, `RAND_MAX` 2147483647, `MB_CUR_MAX` 1 in the `"C"` locale; `FE_ALL_EXCEPT` 0x3d, `FE_TONEAREST` 0, `FE_DOWNWARD` 0x400, `FE_UPWARD` 0x800, `FE_TOWARDZERO` 0xC00 (x86 MXCSR/x87 encodings); `SIGABRT` 6, `SIGFPE` 8, `SIGBUS` 7, `SIGSEGV` 11, `SIGKILL` 9, `SIGCHLD` 17, `NSIG` 65, `SIGRTMIN` 34 (glibc reserves 32-33 for NPTL), `SIGRTMAX` 64; `O_CREAT` 0x40, `O_EXCL` 0x80, `O_TRUNC` 0x200, `O_APPEND` 0x400, `O_NONBLOCK` 0x800, `O_DIRECTORY` 0x10000, `O_CLOEXEC` 0x80000, `AT_FDCWD` -100; `MAP_PRIVATE|MAP_ANONYMOUS` 0x22, `MAP_SHARED` 1, `PROT_READ|PROT_WRITE` 3. `FUTEX_WAIT` 0, `FUTEX_WAKE` 1, `FUTEX_CMP_REQUEUE` 4, `FUTEX_LOCK_PI` 6, `FUTEX_WAIT_BITSET` 9, `FUTEX_PRIVATE_FLAG` 128 (from `linux/futex.h`).

## 11.3 glibc internals checked by running or disassembling

| Claim | Result | Method |
| :--- | :--- | :--- |
| `malloc(1 MiB)` is served by `mmap`, `free` returns it with `munmap` | `munmap(addr, 1052672)` = 1 MiB + one 4096-byte page; the chunk size word is `0x100ff2` (M bit `0x2` set) | strace + reading `((size_t*)p)[-1]` |
| a small `malloc` extends the heap with `brk` | `brk(NULL)` then `brk(+0x21000)` (132 KiB + padding, tunable `glibc.malloc.top_pad` default `0x20000`) | strace, `ld.so --list-tunables` |
| chunk sizes are multiples of 16 with a 16-byte minimum | `malloc(1)` and `malloc(24)` give chunk `0x21` (32 bytes, 24 usable); `malloc(25)` gives `0x31` | run |
| per-bin tcache count, `tcache_max`, fastbin limit (`M_MXFAST`) | tunables exist (`glibc.malloc.tcache_count`, `tcache_max`, `mxfast`); **the default count (7 in older glibc) and the 160-byte `mxfast` ceiling were not reproduced** (a `mallinfo2` probe was inconclusive; `mallopt(M_MXFAST, 161)` returned success here), so a table that fixes them is documentation-only | run, inconclusive |
| `setjmp` mangles only `rbp`, `rsp`, return address | `__sigsetjmp` stores `rbx`, `r12`-`r15` plain and `rbp`, `rsp`, `rip` as `xor fs:0x30` then `rol 0x11`; with CET shadow stack it also stores `rdsspq` at offset `0x58` | `objdump -d` |
| `ldiv` | `mov rax,rdi; cqo; idiv rsi; ret` (result pair in `rax:rdx`) | `objdump -d` |
| `llabs` | `mov rax,rdi; neg rax; cmovs rax,rdi` | `objdump -d` |
| `atoi` | tail call of `__isoc23_strtol(s, NULL, 10)` (`__isoc23_strtol@GLIBC_2.38` is the C23 variant of `strtol`, which also accepts the `0b` binary prefix; the symbol version selects it when a program is compiled in C23 mode) | `objdump -d` |
| `time()`/`clock_gettime()` need no syscall | none seen in `strace`; the process maps `[vdso]`, `clock_gettime@@GLIBC_2.17` resolves to the vDSO entry | strace, `/proc/self/maps` |
| `fopen("w")` | `openat(AT_FDCWD, p, O_WRONLY|O_CREAT|O_TRUNC, 0666)` then **`fstat`** (to pick the buffer size from `st_blksize`), writes at `fclose`, then `close` | strace |

## 11.4 Instruction selection checked by compiling (clang 21, `-O2`, assemble only; x86-64 linked-and-run elsewhere)

Targets: `x86_64-linux-gnu` (`-mavx2 -mfma -mbmi -mlzcnt -mpopcnt`), `aarch64-linux-gnu` (`-march=armv8.1-a+lse`), `riscv64-linux-gnu` (`rv64gc_zbb`). The foreign objects were produced and read, **never executed**.

| Operation | x86-64 | AArch64 | RISC-V 64 (+Zbb) |
| :--- | :--- | :--- | :--- |
| `abs` | `mov; neg; cmovs` | `cmp w0,#0; cneg w0,w0,mi` | `negw; max` (without Zbb: `srai; xor; sub`) |
| `div` (int) | `cdq; idiv`, quotient and remainder **packed into `rax`** (`rem << 32 | quot`) | `sdiv; msub; orr x0,x8,x9,lsl #32` | `divw; mul; subw` + pack |
| `ldiv` (long) | `cqo; idiv` -> `rax:rdx` (clang adds a 32-bit `div` fast path) | `sdiv; msub` | `div; mul; sub` |
| `stdc_leading_zeros` / `trailing_zeros` / `count_ones` | `lzcnt` / `tzcnt` / `popcnt` | `clz` / `rbit;clz` / `fmov;cnt v.8b;addv;fmov` | `clz` / `ctz` / `cpop` |
| `stdc_has_single_bit` | `popcnt; cmp 1; sete` | `sub; tst; cset` + zero guard | `cpop; addi -1; seqz` |
| `atomic_fetch_add` | `lock xadd` | `ldaddal` (LSE) | `amoadd.d.aqrl` |
| `atomic_compare_exchange_strong` | `lock cmpxchg` | `casal` (LSE) | `lr.d.aqrl` / `sc.d.rl` loop |
| `atomic_load` seq_cst | `mov` | `ldar` | `fence rw,rw; ld; fence r,rw` |
| `atomic_store` seq_cst | `xchg` | `stlr` | `fence rw,w; sd; fence rw,rw` |
| `atomic_thread_fence(seq_cst)` | `lock or dword [rsp-64],0` (clang; gcc may use `mfence`) | `dmb ish` | `fence rw,rw` |
| `sqrt` / `fabs` / `copysign` / `fma` | `vsqrtsd` / `vandps mask` / `vandps+vandps+vorps` / `vfmadd213sd` | `fsqrt` / `fabs` / `bif` after building the mask / `fmadd` | `fsqrt.d` / `fabs.d` / `fsgnj.d` / `fmadd.d` |
| `floor` / `ceil` / `trunc` / `nearbyint` | `vroundsd` with immediate **9 / 10 / 11 / 12** (the low 2 bits select the mode, bit 3 suppresses the inexact exception) | `frintm` / `frintp` / `frintz` / `frinti` | a `fcvt.l.d`/`fcvt.d.l` pair with `rdn` / `rup` / `rtz`, guarded by a `|x| < 2^52` test |
| `fmax` | `vmaxsd` + `vcmpunordsd` + `vblendvpd` (NaN rule) | `fmaxnm` | (not captured) |

---

# 12. HOW THE CORE LIBC SERVICES LOWER PER OS KERNEL FAMILY (LINUX, DARWIN, BSD, NT)

- **NOTE (stability of the numbers)**: **Linux** syscall numbers are a stable kernel ABI (never renumbered); the values below come from `asm/unistd_64.h` and `asm-generic/unistd.h` on the host. **FreeBSD, NetBSD and OpenBSD** numbers were read from each project's `syscalls.master` (raw files fetched from the public repositories) and are stable per release, but the BSDs reserve the right to add compatibility variants (for example NetBSD versioned `nanosleep`/`_lwp_park`), so portable code links `libc`. **Darwin (XNU)** syscall numbers (BSD class `0x2000000`, Mach traps `0x1000000`) and the entire **Windows NT** system-service table (`Nt*` numbers in `ntdll`, selected through `KUSER_SHARED_DATA.SystemCall` at `0x7FFE0308`) are **not ABI-stable**: Apple and Microsoft support only `libSystem`/`libsystem_kernel` and `kernel32`/`kernelbase`/`ntdll` exports. Vetra therefore **never embeds a Darwin or NT raw number outside a documented seed experiment**; the stable layer is the import (Section 9.2 of [`std-io-library.md`](std-io-library.md), AArch64 and x86-64 architecture documents).
- **NOTE (verification status)**: Linux rows were traced with `strace` on the build host (glibc 2.43, Linux 7.0) unless marked "header". FreeBSD/NetBSD/OpenBSD/Darwin numbers were checked against the `syscalls.master` files; the Windows rows are from the Microsoft documentation of the Win32 layer plus the long-documented `ntdll` names (the native-call internals below `kernelbase` are not contractual).

## 12.1 Trap conventions

| Architecture | Linux | FreeBSD / OpenBSD / NetBSD | Darwin |
| :--- | :--- | :--- | :--- |
| x86-64 | `syscall`, number `rax`, args `rdi rsi rdx r10 r8 r9`, error = `rax` in `[-4095,-1]` | same registers; error = carry flag, `rax` = positive errno | `syscall`, `rax` = class `<<24` or number, error = carry flag |
| AArch64 | `svc #0`, number `x8`, args `x0`-`x5`, error = `x0` in `[-4095,-1]` | `svc #0`, FreeBSD number in `x8`, error = carry | `svc #0x80`, number `x16`, error = carry |
| RISC-V 64 | `ecall`, number `a7`, args `a0`-`a5`, same error rule | FreeBSD RISC-V: number `t0`, error = `t0`-based flag (documentation only) | none |
| Windows | no direct use | none | `ntdll` stub: `mov r10,rcx; mov eax,<n>; syscall` (x64), `svc #<n>` (ARM64); number build-specific |

The Linux numbers of the rows above are those of Section 9.2 of `std-io-library.md`; the cross-architecture register rows of the source chat for PowerPC64, MIPS64 and s390x were not verified (no cross toolchain sysroot) and are not adopted.

## 12.2 Service table

| Service | Linux x86-64 / AArch64 (header) | FreeBSD (`syscalls.master`) | Darwin (`syscalls.master`; BSD class `+0x2000000`) | Windows NT |
| :--- | :--- | :--- | :--- | :--- |
| process exit (all threads) | `exit_group` 231 / 94 | `exit` 1 | `exit` 1 | `NtTerminateProcess` (`ExitProcess`) |
| thread exit | `exit` 60 / 93 (glibc: `madvise(MADV_DONTNEED)` of the stack, then `exit`; observed) | `thr_exit` 431 | `bsdthread_terminate` 361 | `NtTerminateThread` |
| read / write / close | 0 / 1 / 3 and 63 / 64 / 57 | 3 / 4 / 6 | 3 / 4 / 6 | `NtReadFile` / `NtWriteFile` / `NtClose` |
| open | `openat` 257 / 56 | `openat` 499 (`open` 5) | `open` 5 | `NtCreateFile` |
| seek | `lseek` 8 / 62 | `lseek` 478 | `lseek` 199 | `NtSetInformationFile(FilePositionInformation)` |
| unlink / rename | `unlink` 87 (observed for `remove` in glibc x86-64), `unlinkat` 263 / 35, `renameat2` 316 / 276 | `unlink` 10, `rmdir` **137** (`mkdir` 136), `rename` 128 | `unlink` 10, `rename` 128 | `NtSetInformationFile(FileDispositionInformationEx / FileRenameInformationEx)` |
| anonymous memory | `mmap` 9 / 222 (`MAP_PRIVATE|MAP_ANONYMOUS` = 0x22) | `mmap` 477 | `mmap` 197; Mach `mach_vm_allocate` (a Mach trap, not stable) | `NtAllocateVirtualMemory` (`VirtualAlloc`) |
| release memory | `munmap` 11 / 215, `madvise` 28 / 233 | `munmap` 73, `madvise` 75 | `munmap` 73, `madvise` 75 | `NtFreeVirtualMemory` |
| program break | `brk` 12 / 214 | `break` 17 (jemalloc uses `mmap`) | not used | not used |
| clock read | vDSO `clock_gettime` (syscall 228 / 113 is the fallback), no trap (observed) | `clock_gettime` 232 (user-space fast path through a kernel-shared page is documentation-only, not checked) | `commpage` (`mach_absolute_time`, `gettimeofday`); no stable syscall | `KUSER_SHARED_DATA` `InterruptTime`/`SystemTime` (read-only user page), `NtQueryPerformanceCounter` |
| sleep | `clock_nanosleep` 230 / 115 (observed for `usleep`/`thrd_sleep`) | `nanosleep` 240, `clock_nanosleep` 244 | `__semwait_signal` 334 | `NtDelayExecution` |
| yield | `sched_yield` 24 / 124 | `sched_yield` 331 | Mach trap `swtch_pri` | `NtYieldExecution` |
| thread create | `mmap` stack (+ `MAP_STACK`), guard via **`madvise(MADV_GUARD_INSTALL)`** in glibc 2.43 (older glibc: `mprotect`), then `clone3` 435 (`CLONE_VM|FS|FILES|SIGHAND|THREAD|SYSVSEM|SETTLS|PARENT_SETTID|CHILD_CLEARTID`); the child runs `rseq` and `set_robust_list` (observed) | `thr_new` 455 | `bsdthread_create` 360 | `NtCreateThreadEx` |
| futex-style park | `futex` 202 / 98: `FUTEX_WAIT_PRIVATE`, `FUTEX_WAKE_PRIVATE` (mutex, observed); `FUTEX_WAIT_BITSET` with `FUTEX_CLOCK_REALTIME` (condvar, observed); non-private `FUTEX_WAIT_BITSET` on the thread-id word for join (observed); new `futex_wait`/`futex_wake`/`futex_requeue` 455 / 454 / 456 and `futex_waitv` 449 | `_umtx_op` 454 (`UMTX_OP_WAIT_UINT_PRIVATE`, `UMTX_OP_WAKE_PRIVATE`; pthread mutex/cv ops are further `_umtx_op` codes) | `ulock_wait` 515, `ulock_wake` 516, `ulock_wait2` 544 (public wrapper `os_sync_wait_on_address`); libpthread mutex/condvar use `psynch_mutexwait` 301, `psynch_mutexdrop` 302, `psynch_cvbroad` **303**, `psynch_cvsignal` **304**, `psynch_cvwait` 305 | `WaitOnAddress`/`WakeByAddressSingle`/`WakeByAddressAll` (Windows 8+, `KernelBase`, documented; **same process only**; sizes 1, 2, 4, 8 bytes) lowering to `RtlWaitOnAddress` -> `NtWaitForAlertByThreadId` / `NtAlertThreadByThreadId`; `SRWLOCK`/`CONDITION_VARIABLE` use the same park primitive |
| NetBSD / OpenBSD (park) | n/a | NetBSD: `__futex` 166, `_lwp_park` 478, `_lwp_unpark` 321, `_lwp_create` 309, `_lwp_wait` 312, `sched_yield` 350; OpenBSD: `futex` 83, `__tfork` 8, `nanosleep` 91, `sched_yield` 298, `thrkill` 119, `lseek` 166 | n/a | n/a |
| abort / raise | `gettid` + `getpid` + `tgkill` 234 / 131 with `SIGABRT` (observed, glibc 2.43) | `thr_kill` 433 / `kill` | `__pthread_kill` 328 | `RtlFailFast` / `NtTerminateProcess` (`__fastfail`: `int 0x29` x64, `brk #0xF003` ARM64) |
| signal handler install | `rt_sigaction` 13 / 134 with `SA_RESTORER` (return trampoline calls `rt_sigreturn` 15 / 139), mask via `rt_sigprocmask` 14 / 135 | `sigaction` 416 | `sigaction` 46 | no signals: SEH / vectored exception handlers (`RtlAddVectoredExceptionHandler`), console `SetConsoleCtrlHandler` |
| hardware exception to the program | `SIGSEGV`/`SIGFPE`/`SIGILL`/`SIGBUS` through `siginfo_t` | same | Mach exceptions first, converted to BSD signals | `EXCEPTION_ACCESS_VIOLATION`, `EXCEPTION_INT_DIVIDE_BY_ZERO`, ... via structured exception handling |

## 12.3 Corrections applied to the source chat (so they are not copied)

1. `jmp_buf` is **200 bytes** on x86-64 glibc, not 64 (64 is only the register area).
2. `div(int, int)` returns the 8-byte `div_t` packed in `rax`; only `ldiv`/`lldiv` use `rax:rdx`.
3. The AArch64 `fgetc` fast path in the source reloads `x0` with the character and then stores through it; the pointer register must differ.
4. `roundsd` immediates 1/2/3/4 are the rounding-control values; compilers emit 9/10/11/12 (inexact suppressed).
5. FreeBSD `rmdir` is **137** (136 is `mkdir`); Darwin `psynch_cvsignal` is 304 and `psynch_cvbroad` 303 (the source swaps them).
6. glibc 2.43 guards thread stacks with `madvise(MADV_GUARD_INSTALL)`, not `mprotect`; a thread exits with `exit` (60) and `exit_group` is only for process exit.
7. `remove()` on x86-64 glibc issues `unlink` (87), not `unlinkat` (263).
8. `ATOMIC_VAR_INIT` is not part of C23; `<math.h>`, `<stdlib.h>`, `<time.h>`, `<fenv.h>` lists of the source omit the C23 additions (10.2).
9. The fastbin range "32 to 160" and tcache "7 per bin" are version-dependent tuning defaults, not fixed ABI facts (11.3).
10. The NT `SharedUserData` offset `0x7FFE0308` is a Windows 10 x64 implementation detail; software must not rely on it.

---

# 13. LIBC INTEROP RULES & DECISIONS: SURFACE STATUS, `FILE`, `malloc`, `setjmp`, THREADS, `errno`, KERNEL-TRANSITION STABILITY & SOURCE ERRATA

- **NOTE (position)**: Sections 10-12 list *what exists* (per-family counts, verified struct layouts, per-OS lowering of the services); this section states *what Vetra does about it*: which libc functions are bridged, mapped or refused, the interop rules for `FILE`, `malloc` and `setjmp`, the `<threads.h>`/`<pthread.h>` mapping, `errno` per OS, the stability of kernel transitions, and the errors found in the source catalogue.
- **NOTE (scope)**: this section applies only when a real libc is linked through `$extern: "C"` (glibc, musl, BSD libc, `libSystem`, UCRT). The libc-free path (raw syscalls, `vt_dprintf`) is the *freestanding I/O* of [`std-io-library.md`](std-io-library.md) section 9 and [`std-strings-and-format-library.md`](std-strings-and-format-library.md) section 9 and is not repeated here.
- **NOTE (what is verified)**: every row marked *verified* was checked on the build host: a Linux x86-64 KVM guest with **glibc 2.43 (Ubuntu)**, GNU `as`, `nm`, `objdump`, `strace`, the glibc development headers under `/usr/include/x86_64-linux-gnu` and the kernel UAPI headers (`asm/unistd_64.h`, `asm-generic/unistd.h`), by reading the headers, disassembling `libc.so.6`, tracing programs, and assembling and executing the snippets of [`../../vetra/x86_64/4-std-core-file-others.md`](../../vetra/x86_64/4-std-core-file-others.md) sections 5.15-5.18 and [`../../vetra/x86_64/6-std-systems-net-db-crypto-science-backend-devtools-graphs.md`](../../vetra/x86_64/6-std-systems-net-db-crypto-science-backend-devtools-graphs.md) section 6.16. Rows for FreeBSD, OpenBSD, NetBSD, macOS, Windows and for non-x86 Linux architectures were recalled from the public kernel sources and manuals and are marked *not verified on host* (`PENDING CONVENTION (R5-LIBC-01)`, section 13.9).
- **NOTE (source)**: the facts below were cross-checked against an LLM-written catalogue (a saved chat transcript, 12 pages). Where that transcript was wrong the correction is in section 13.8; nothing was copied unchecked.

## 13.1 Libc surface map by header

*Status*: **BRIDGED** = a `c_*` wrapper exists in sections 3, 7 or 8; **MAPPED** = the header's subject is a first-class Vetra library and no wrapper exists (section 1.3); **NOT BRIDGED** = deliberately absent (reason given; see also section 7.3).

| Header | Status | Exposed (`c_*`) | Vetra-native replacement | Deliberately not bridged |
| :--- | :--- | :--- | :--- | :--- |
| `<stdio.h>` | BRIDGED (3.1) | `c_fopen` ... `c_fwrite`, formatted family, `c_getline`, `c_fmemopen`, `c_flockfile` | `$std::io` (`Reader`, `Writer`, `BufReader`), `$std::fs::File`, `$std::strings` format | `gets`; `tmpnam` (race); `%n`; wide stream I/O (`fwprintf`, `fgetwc`, `fwide`, `ungetwc`, ...); the `_unlocked` forms (use `c_flockfile`); `popen`; every `FILE` field |
| `<stdlib.h>` | BRIDGED (3.2, 8) | numeric conversion, `c_exit` family, `c_malloc` family, `c_qsort`, `c_bsearch`, environment, `mb*` | `$std::mem` allocators, `sort` of [`std-iterators-and-algorithms-library.md`](std-iterators-and-algorithms-library.md), [`$std::process`](../systems/std-process-library.md) | `rand`, `srand`, `atoi`/`atol`/`atoll`/`atof`, `system`, `strfromd`/`strfromf`/`strfroml` (use the format engine), `memalignment` (use `align_of`), `mallopt`/`malloc_usable_size` (13.3) |
| `<string.h>` | BRIDGED (3.3) | `c_mem*`, `c_str*`, `c_strerror_r` | `$std::strings` views, slices | `strcpy`, `strcat`, `strncpy`, `strncat`, `strtok`, `strcoll`, `strxfrm` (locale-free), `strerror` |
| `<ctype.h>`, `<wctype.h>` | BRIDGED, ASCII only | the eleven classes, `c_tolower`, `c_toupper`, five `isw*` | `char32` methods of `$std::strings` | `iswctype`, `wctype`, `towctrans`, `wctrans` (locale class tables) |
| `<wchar.h>`, `<uchar.h>` | partial | `c_wcslen`, `c_wcscmp`, `c_wmemcpy`, `c_mbrtoc8/16/32`, `c_c8rtomb`/`c_c16rtomb`/`c_c32rtomb` | UTF-8 `string` + `c_mbrtoc32`/`c_c32rtomb` at the edge | `wcscpy` ... `wcsftime`, `wcsto*`, `mbsrtowcs`, `wcsrtombs` (no stream orientation model) |
| `<time.h>` | BRIDGED (3.4) | `c_time`, `c_clock`, `c_gmtime_r`, `c_localtime_r`, `c_mktime`, `c_timegm`, `c_strftime`, `c_timespec_get*`, `c_nanosleep` | [`$std::time`](std-time-library.md) | `asctime`, `ctime`, `gmtime`, `localtime` (static buffers) |
| `<math.h>`, `<complex.h>`, `<tgmath.h>`, `<fenv.h>` | MAPPED | none | [`std-math-library.md`](../math/std-math-library.md): generic overloads, `FloatEnv`, `RoundingGuard` | `matherr`/`math_errhandling` side channels; `lgamma` (writes the global `signgam`) |
| `<threads.h>`, `<pthread.h>`, `<semaphore.h>` | MAPPED | none | [`std-concurrency-library.md`](std-concurrency-library.md), [`std-sync-library.md`](std-sync-library.md) (table 13.5) | `pthread_cancel`, `pthread_cleanup_push`/`pop` (asynchronous cancellation skips `$drop`), `pthread_kill` |
| `<stdatomic.h>` | MAPPED | none | `Atomic[T]`, `AtomicFlag`, `MemoryOrder` of [`std-sync-library.md`](std-sync-library.md) | `ATOMIC_VAR_INIT` (deprecated in C17, removed in C23) |
| `<setjmp.h>` | **NOT BRIDGED** | none | `$panic`/`$recover`, `Result`, `$try`/`$catch` | `setjmp`, `longjmp`, `_setjmp`, `sigsetjmp`, `siglongjmp`, `jmp_buf`, `sigjmp_buf` (decision in 13.4) |
| `<signal.h>` | BRIDGED (3.4) + MAPPED | `c_raise`, `c_signal` (async-signal-safe handlers only) | [`std-interrupts-library.md`](../systems/std-interrupts-library.md), [`std-process-library.md`](../systems/std-process-library.md) | `sigaction`/`sigprocmask`/`sigsuspend` directly; `signal`'s `SIG_DFL`/`SIG_IGN` integer sentinels |
| `<locale.h>` | BRIDGED, `"C"` only | `c_setlocale` | locale-free formatting | `localeconv`, `lconv` (no locale tables) |
| `<stdarg.h>` | BRIDGED (types) | `VaList`, `*args` | `*args` packs | `va_copy` on a foreign `va_list` |
| `<stdbit.h>`, `<stdckdint.h>` | BRIDGED (8) | `stdc_*` generic forms, `ckd_*` | `checked_add` of `$std::num` | on glibc the exported symbols are type-suffixed (`stdc_leading_zeros_uc/us/ui/ul/ull`, verified, `GLIBC_2.39`) and the generic name is a header macro, so the generic `[T]` form lowers to the suffixed call or, better, the inline `lzcnt`/`tzcnt`/`popcnt` of the target |
| `<inttypes.h>` | BRIDGED (types) | `imaxabs`, `strtoimax` | typed format engine | `PRI*`/`SCN*` macros, `imaxdiv` (use `c_lldiv`) |
| `<errno.h>`, `<assert.h>` | BRIDGED (3.4) | `c_errno`, `c_set_errno`, `c_assert` | `ErrorCode`, `Errc`, `last_os_error()` ([`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md) 5.3) | the global `errno` lvalue; per-OS capture in 13.6 |
| `<unistd.h>`, `<fcntl.h>`, `<sys/stat.h>`, `<dirent.h>` | MAPPED | none | [`std-fs-library.md`](std-fs-library.md), [`std-io-library.md`](std-io-library.md) | `fork`/`vfork` (use `Command::spawn`) |
| `<sys/mman.h>` | MAPPED | none | `MmapRegion`, `vmem_protect` | `brk`, `sbrk` (legacy, absent from POSIX.1-2008; heap growth is the allocator's business, 13.3) |
| `<sys/socket.h>`, `<netdb.h>`, `<poll.h>`, `<sys/epoll.h>` | MAPPED | none | `$std::net`; `DefaultSelector` (`epoll` on Linux, `kqueue` on BSD and macOS, IOCP on Windows) | `epoll_*` is Linux-only, not POSIX |
| `<pwd.h>`, `<grp.h>`, `<sys/utsname.h>`, `sysconf` | **NOT BRIDGED** | none | none owns host-identity queries; `$std::fs::home` and `owner` call `getpwuid_r` internally; `available_parallelism()` replaces `sysconf(_SC_NPROCESSORS_ONLN)` | `getpwnam`, `getgrnam`, `uname`, `gethostname` (`PENDING CONVENTION (R5-LIBC-06)`) |

**Availability of C23 symbols (verified on glibc 2.43)**: `free_sized`, `free_aligned_sized`, `memset_explicit` and `memalignment` are versioned `GLIBC_2.43`; `stdc_*` are `GLIBC_2.39`; `mbrtoc8`/`c8rtomb` `GLIBC_2.36`; `timespec_getres` and the C11 `thrd_*`/`mtx_*`/`cnd_*`/`tss_*`/`call_once` `GLIBC_2.34` (compat aliases `GLIBC_2.28`); `strdup`, `strndup`, `memccpy`, `timegm`, `gmtime_r` are old POSIX symbols. A binary that imports a `2.43` symbol does not load on an older glibc, so the bridge resolves the C23 additions lazily (`dlsym`, the translational engine's `ForeignLibrary::load`) and falls back to `c_free` and `secure_zero` when a symbol is absent (`PENDING CONVENTION (R5-LIBC-07)`). `gets` and `tmpnam` are still exported by this glibc although their prototypes are gone from the headers; absence of a prototype does not imply absence of the symbol, which is one reason the omission list of 7.3 is enforced in the bridge and not left to the header.

## 13.2 `FILE` and `_IO_FILE`: what matters for interop

`FILE` is **opaque** in Vetra: `CFileStream` holds an untyped handle (`raw_file_handle`), never a `struct`, and no library, example or macro may read or write a `FILE` field. The facts below explain why, and are the exact layout the rule forbids relying on.

| Fact (glibc 2.43, x86-64) | Value | Status |
| :--- | :--- | :--- |
| `sizeof(FILE)` = `sizeof(struct _IO_FILE)` | 216 (`0xD8`); `struct _IO_FILE_plus` appends the `vtable` pointer at `0xD8` | verified (`bits/types/struct_FILE.h`, compiled `offsetof`) |
| offsets of `_flags`, `_IO_read_ptr/_end/_base`, `_IO_write_base/_ptr/_end`, `_IO_buf_base/_end` | `0x00`, `0x08/0x10/0x18`, `0x20/0x28/0x30`, `0x38/0x40` | verified |
| `_chain`, `_fileno`, `_lock`, `_wide_data`, `_mode` | `0x68`, `0x70`, `0x88`, `0xA0`, `0xC0` | verified |
| `_flags` high half | `0xFBAD0000` magic; a read-only `fopen` stream shows `0xFBAD2488` after the first `getc`, `stdout` `0xFBAD2884` | verified |
| `_IO_EOF_SEEN`, `_IO_ERR_SEEN` | `0x10`, `0x20` (libio-internal macros, not in a public header) | verified by disassembling `feof_unlocked` (`movzx eax, byte [rdi]; shr al, 4`) |
| stream buffer size | the file's `st_blksize` (4096 for a regular file here), **not** `BUFSIZ`; `BUFSIZ` is 8192 and applies to `setbuf` | verified (`_IO_buf_end - _IO_buf_base` = 4096) |
| `feof`/`ferror` | take the stream lock when the process is multithreaded (reads `_lock` at `+0x88` and `__libc_single_threaded`); only `feof_unlocked` is the bare bit test | verified by disassembling `_IO_feof` |
| `fileno` of `fmemopen` / `open_memstream` | `-1` | documented glibc behaviour (not run) |
| vtable | glibc 2.24+ aborts when a `vtable` pointer lies outside the `__libc_IO_vtables` section, so a hand-built `FILE` cannot be used | documented behaviour (not run) |
| other libcs | musl, BSD (`struct __sFILE`: `_p`, `_r`, `_w`, `_flags`, `_file`, ...), Apple, UCRT (`_iobuf` is a single placeholder pointer) have unrelated layouts | recalled, not verified on host |

Rules that follow:

1. **Never cast** a `CFileStream`/`*mut CFileStream` to a libc struct and never touch `_IO_*` fields: the layout is a per-libc, per-version implementation detail (the glibc header itself says only the binary interface part is stable). `c_fileno`, `c_feof`, `c_ferror`, `c_clearerr` are the only readers.
2. **Locking is the library's**: use `c_flockfile`/`c_funlockfile` (recursive), never the `_lock` pointer.
3. **Byte orientation only**: the bridge never calls a wide stream function, so no stream becomes wide-oriented (`_mode > 0`); text crosses the boundary as UTF-8 (`c_mbrtoc32`).
4. **One owner per descriptor**: `c_fdopen` takes ownership of the descriptor; do not mix raw descriptor I/O with a buffered stream on the same descriptor without `c_fflush` first, because user-space buffered bytes would be reordered with direct writes.
5. **Buffer size is not API**: `c_setvbuf` before first use is the only way to size or disable buffering; `C_BUFSIZ` (8192) is the constant for `c_setbuf`, not a guarantee of the internal buffer length.
6. `exit` flushes every open stream through the `_IO_list_all` chain (`fflush(NULL)` is the same walk); `c_quick_exit` and `c_abort` do not, so unflushed `CFileStream` data is lost on those paths (section 3.2).

## 13.3 `malloc` interop rules

| Question | Rule | Evidence |
| :--- | :--- | :--- |
| Who frees? | memory from `c_malloc`/`c_calloc`/`c_realloc`/`c_aligned_alloc`/`c_strdup` is freed only by `c_free` of the **same libc instance**; never by a `$std::mem` allocator, never by `HeapFree`, a different CRT's `free`, or `munmap` | on Windows each module with a statically linked CRT has its own heap; the shared UCRT is one heap (recalled, not verified on host) |
| Memory from a foreign library | wrap it in an owner whose drop glue calls the library's own release function; the pointer is `*mut void` inside `$unsafe` until wrapped | section 7.4 |
| Alignment | `c_malloc` returns 16-byte alignment (`max_align_t`) on x86-64 and AArch64; more needs `c_aligned_alloc` (power-of-two alignment; glibc accepts any size) | verified: heap pointers end in `0x...10`; `aligned_alloc(64, 100)` returned a 64-aligned pointer |
| Minimum block | request 0 and 24 both yield a 24-byte usable block (32-byte chunk); 25 yields 40 (48-byte chunk) | verified (`malloc_usable_size` 24, 24, 40) |
| `malloc(0)` | glibc returns a unique non-null pointer; the bridge treats a null result for size 0 as success-with-minimum-block, not `ERR_CLIB_ALLOC_FAILED` | verified for glibc; the bridge rule is `PENDING CONVENTION (R5-LIBC-03)` |
| Heap growth | the main arena grows with `brk`: first request `brk(NULL)` then `brk(+0x21000)` (132 KiB = request + 128 KiB top pad, page rounded) | verified with `strace` |
| `mmap` threshold | requests whose chunk reaches **128 KiB** (131072) are served by `mmap` (`malloc(131008)` came from the heap, `malloc(131072)` from `mmap(NULL, 135168, ...)`; 1 MiB maps 1052672 bytes = request + one page) | verified with `strace` |
| Dynamic threshold | freeing an `mmap`ed chunk raises the threshold to that chunk's size (glibc caps it at `DEFAULT_MMAP_THRESHOLD_MAX`, 32 MiB on 64-bit), so the next block of that size comes from the heap | verified (a 1 MiB block after freeing a 1 MiB `mmap`ed block came from `brk`; the 32 MiB cap is from `malloc.c`, not run) |
| Per-thread caches | `tcache`: 64 bins, 7 entries per bin, user sizes up to 1032 bytes, no lock; fastbins: default maximum chunk 128 bytes (`mallopt(M_MXFAST)` can raise it to 160); small bins below 1024 bytes (62 bins), then 63 large bins; `fd` of a freed chunk is mangled with `(addr >> 12) ^ ptr` since glibc 2.32 | from `malloc.c` / `malloc-internal.h`, not run on host; no Vetra code may depend on it |
| `free` hazards | double free and invalid free abort in glibc (`free(): double free detected in tcache 2`); in Vetra the debug profile reports them as a `$panic` and `$release` leaves the libc behaviour | domain faults of section 7.2 |
| Zero on free | `c_free` does not clear; `c_memset_explicit`/`secure_zero` before `c_free` for secrets | section 3.3 |
| Tuning | `mallopt`, `M_MMAP_THRESHOLD`, `malloc_usable_size`, `malloc_trim` are not exposed (they would couple Vetra code to one libc); `$std::mem` allocators are the tuning surface | PENDING CONVENTION (R5-LIBC-03) covers the size-zero rule only |
| Other OSes | macOS `libsystem_malloc` (nano and scalable zones over `vm_allocate`), FreeBSD jemalloc, OpenBSD `malloc` (mmap only, guard pages, unmaps on free), Windows UCRT (process heap) never use `brk` in the modern default | recalled, not verified on host |

The raw system-call forms of heap growth (`brk` returns the new break and **never** `-errno`; a failed `brk` returns the unchanged break) are in [`4-std-core-file-others.md`](../../vetra/x86_64/4-std-core-file-others.md) section 5.17 with their native test.

## 13.4 `setjmp` / `longjmp`: decision

**Decision (normative)**: `<setjmp.h>` is **not supported** by `$std::clib`: no `c_setjmp`, `c_longjmp`, `c_sigsetjmp`, `jmp_buf` type, and no `$extern: "C"` declaration of them may be bound to Vetra code. This matches [`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md) (its "not provided" list names `setjmp`/`longjmp`; error handling is zero-`setjmp`: DWARF `.eh_frame` / Windows SEH), [`std-exceptions-library.md`](std-exceptions-library.md) and [`translational-engine.md`](../../engines/translational-engine.md) (`longjmp` out of a callback is `ERR-FFI-001`). Reasons, each checked:

| Reason | Detail |
| :--- | :--- |
| skips `$drop` | the frames between `setjmp` and `longjmp` are abandoned without running destructors; the borrow checker's state is invalid afterwards |
| returns twice | `setjmp` returning a second time cannot be expressed in single-assignment form or in the borrow model (compilers need a `returns_twice` attribute to avoid caching values in registers across it) |
| layout differs per OS and libc | glibc x86-64: `sizeof(jmp_buf)` is **200** bytes = 64-byte register array + `mask_was_saved` + a 128-byte `sigset_t` (verified); the register slots are `+0x00 rbx` (raw), `+0x08 rbp` (mangled), `+0x10..+0x28 r12-r15` (raw), `+0x30 rsp` (mangled), `+0x38 rip` (mangled), `+0x58` shadow-stack pointer when CET is enabled (verified by disassembling `__sigsetjmp`); mangling is `xor reg, fs:0x30` then `rol reg, 17`; `setjmp`/`_setjmp` are thin entries into `__sigsetjmp`, and `sigsetjmp` is only a header macro (no exported symbol, verified) |
| non-uniform semantics | Windows `longjmp` unwinds through SEH (`RtlUnwindEx`) and so runs `__finally` blocks, glibc does not; Apple arm64 signs the saved `lr` with pointer authentication; other glibc ports have other sizes (AArch64 176, RISC-V 64 208 bytes; recalled, not verified on host) |

Mapping for the three situations in which a `longjmp`-like effect is wanted:

| Situation | Vetra form |
| :--- | :--- |
| error exit from nested calls | `Result` + `?`, `$try`/`$catch`, `$panic` + `$recover` |
| stackful context switch of the runtime (`$routine`) | a private register-save primitive, **not** the C `jmp_buf`: six callee-saved registers pushed on the outgoing stack and `rsp` swapped (`vt_ctx_switch`, x86-64 document 5.16, measured 22.7 ns per round trip on the build host); whether this is exposed as a language-level `$unsafe` primitive is `PENDING CONVENTION (R5-LIBC-02)` |
| C code that uses `setjmp` internally (a parser, `libpng`, an interpreter) | allowed **only** while the jump stays inside the C callee: a `longjmp` target must be a frame of the same C call on the same carrier stack (an ASYNC foreign call runs on a 256 KiB carrier stack, section 7.5); a jump that would cross a Vetra frame or an `$await` suspension aborts with `ERR-FFI-001` |

The C `jmp_buf` register map does list the same set a routine switch must preserve on x86-64 SysV (`rbx rbp r12-r15 rsp rip`; the Windows x64 buffer also saves `rsi rdi` and `xmm6-xmm15`): see the comparison table in [`4-std-core-file-others.md`](../../vetra/x86_64/4-std-core-file-others.md) section 5.16. With CET shadow stacks enabled a manual stack switch faults at `ret` unless the shadow stack is switched too (`PENDING CONVENTION (R5-LIBC-05)`).

## 13.5 `<threads.h>` vs `<pthread.h>` mapped to Vetra

| Concept | ISO C11 `<threads.h>` | POSIX `<pthread.h>` | Vetra type / function | Note |
| :--- | :--- | :--- | :--- | :--- |
| thread handle | `thrd_t` (`__thrd_t`, 8 bytes on glibc, verified) | `pthread_t` | `Thread`, `ThreadId` | the Vetra handle is never an integer alias of the OS handle |
| entry signature | `int (*)(void *)` | `void *(*)(void *)` | closure `Fn` returning `Result` | exit status is the closure's result; a panic is `ERR_CONC_TASK_PANICKED` |
| create | `thrd_create` (no attributes) | `pthread_create(attr)` | `Thread::spawn`, `ThreadBuilder` (`with_stack_size`, `with_priority`, `with_affinity`) | failure is `ERR_CONC_THREAD_SPAWN_FAILED`; glibc issues `clone3` with `CLONE_VM\|FS\|FILES\|SIGHAND\|THREAD\|SYSVSEM\|SETTLS\|PARENT_SETTID\|CHILD_CLEARTID` (verified with `strace`; `clone3` takes the stack **base** and size, `clone` the stack **top**) |
| join / detach / exit | `thrd_join`, `thrd_detach`, `thrd_exit` | `pthread_join`, `pthread_detach`, `pthread_exit` | `Thread::join` (ASYNC), `detach`; `thrd_exit` is a normal return | `thrd_exit`/`pthread_exit` unwind without `$drop` in C; Vetra has no such call |
| sleep / yield | `thrd_sleep`, `thrd_yield` | `nanosleep`, `sched_yield` | `this_thread` sleep and yield of `$std::concurrency`, `c_nanosleep` (ASYNC) | |
| mutex | `mtx_t`, `mtx_init(mtx_plain\|mtx_timed\|mtx_recursive)`, `mtx_lock`, `mtx_trylock`, `mtx_timedlock`, `mtx_unlock`, `mtx_destroy` | `pthread_mutex_t` (+ attributes, robust, process-shared, priority inheritance) | `Mutex`, `TimedMutex`, `RecursiveMutex` (kind chosen by type, not a bitmask) | `mtx_t` is 40 bytes on glibc (verified); ISO requires `mtx_timed` for `mtx_timedlock`, glibc does not enforce it (the Vetra types make the error unrepresentable) |
| static initialiser | none (`mtx_init` at run time) | `PTHREAD_MUTEX_INITIALIZER` | no static form is defined by this section; the constructors of `Mutex` are in the concurrency library section 3 | |
| condition variable | `cnd_t`, `cnd_wait`, `cnd_timedwait` (locked to `TIME_UTC`), `cnd_signal`, `cnd_broadcast` | `pthread_cond_t` (clock selectable with `pthread_condattr_setclock`) | `ConditionVariable` (deadline-based) | `cnd_t` is 48 bytes on glibc (verified); timeouts are `Deadline` values on the monotonic clock, never wall-clock UTC |
| once | `once_flag`, `ONCE_FLAG_INIT`, `call_once` | `pthread_once_t`, `PTHREAD_ONCE_INIT`, `pthread_once` | `OnceFlag`, `Once`, `OnceCell[T]` | |
| thread-local | `tss_t`, `tss_create(dtor)`, `tss_get`, `tss_set`, `tss_delete`, `_Thread_local` | `pthread_key_t`, `pthread_key_create`, `pthread_getspecific`, `pthread_setspecific`, `pthread_key_delete` | `ThreadLocal`, `RoutineLocal`, `$tls` (`PENDING CONVENTION (R2-A1-15)` in the sync library) | routine-local storage follows the routine across carrier threads; thread-local does not |
| error reporting | five enum values (`thrd_success`, `thrd_nomem`, `thrd_timedout`, `thrd_busy`, `thrd_error`) | direct `errno`-class return codes (`EAGAIN`, `EDEADLK`, `EBUSY`, `ETIMEDOUT`, `EPERM`) | `ConcError` (`ERR_CONC_DEADLOCK_WOULD_OCCUR`, `ERR_CONC_OPERATION_TIMED_OUT`, `ERR_CONC_NOT_OWNER`, ...) and `SyncError` | the C11 mapping loses the cause (`thrd_error`); the POSIX value is the precise one |
| POSIX-only primitives | none | `pthread_rwlock_t`, `pthread_spinlock_t`, `pthread_barrier_t`, cancellation, robust and process-shared mutexes, real-time scheduling, `pthread_sigmask` | `SharedMutex`, `SpinLock`, `SyncBarrier`, `CancelToken` (cooperative); process-shared sync lives in the sync library's shared-memory forms | cancellation points and robust-mutex owner death are not bridged |

Kernel side on Linux (verified): an uncontended lock is one `lock cmpxchg` of the 32-bit lock word `0 -> 1`; a contended acquirer sets the word to `2` and sleeps with `futex(addr, FUTEX_WAIT_PRIVATE, 2, NULL)`; unlock wakes with `futex(addr, FUTEX_WAKE_PRIVATE, 1)`. `strace -f` of four threads hammering a `pthread_mutex_t` showed exactly these two calls. The corresponding native implementation is `vt_fmutex_lock`/`vt_fmutex_unlock` in the x86-64 document 5.15. The other kernels have the same two-phase shape (user-space compare-and-swap, then a kernel wait keyed by the lock address) but different calls (table 13.7), and only Linux (and OpenBSD) call it a futex.

## 13.6 `errno` per OS

Vetra code never reads a global `errno`: the foreign-call shim captures the failure channel of each foreign function **at the call edge**, inside the same OS thread, before the routine can migrate (section 3.4, [`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md) 5.3). The shim must therefore know *where* each OS keeps the value:

| OS / libc | Per-thread error location | Access | Numbering |
| :--- | :--- | :--- | :--- |
| Linux glibc, musl | thread-local `int` | `__errno_location()` returns `int *` (exported, verified) | Linux numbers (`asm-generic/errno*.h`), the canonical `Errc` numbering |
| raw Linux syscall (no libc) | none | the result register in `[-4095, -1]` is `-errno` | same numbers |
| macOS, FreeBSD | thread-local `int` | `__error()` returns `int *` | BSD numbers (`EAGAIN` 35, `ENOTEMPTY` 66, ...: table in the errors library 5.3) |
| NetBSD, OpenBSD | thread-local `int` | `__errno()` returns `int *` | BSD numbers |
| raw BSD / Darwin syscall | none | carry flag set and the result register holds the **positive** `errno` | BSD numbers |
| Windows UCRT (C functions) | CRT per-thread `errno` | `_errno()` returns `int *`, `_get_errno(&e)` | CRT numbers (a small POSIX-like set) |
| Windows Win32 | `TEB.LastErrorValue` (x64 offset `0x68`; recalled) | `GetLastError()` / `SetLastError()`; `WSAGetLastError()` reads the same slot | Win32 codes (`ERROR_FILE_NOT_FOUND` 2, ...) |
| Windows native | the return register is an `NTSTATUS` (the thread also keeps `TEB.LastStatusValue`) | `RtlNtStatusToDosError` converts to a Win32 code | `NTSTATUS` (`0xC0000022` ...) |

Three functions of one program can therefore fail through three different channels (a UCRT `fopen` through `_errno`, `CreateFileW` through `GetLastError`, `NtCreateFile` through its status). Mapping rule: the declaration of every `$extern: "C"` function names its channel; the shim reads exactly that channel, normalises the value to `Errc` through `from_errno`, `from_win32_error` or `from_ntstatus`, and stores it in the routine control block. The attribute that names the channel is not defined in `docs/conventions/` (`PENDING CONVENTION (R5-LIBC-04)`); until it is adopted, POSIX targets default to the `errno` channel and Windows targets to `GetLastError` for `kernel32` imports and `_errno` for `ucrtbase` imports.

## 13.7 Per-OS kernel-transition matrix

Everything that touches a disk, the network, physical memory or the scheduler ends in a ring-3 to ring-0 trap. The register conventions below are what libc loads before the trap. **Stability is the decisive column**: only the Linux numbers are an application interface.

| Kernel / architecture | Trap | Number in | Arguments | Result and error | Number stability |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Linux x86-64 | `syscall` | `RAX` | `RDI,RSI,RDX,R10,R8,R9` (`RCX`,`R11` clobbered) | `RAX` in `[-4095,-1]` = `-errno` | **stable** (UAPI numbers are never reused; verified in `asm/unistd_64.h`) |
| Linux AArch64, RISC-V 64 | `svc #0` / `ecall` | `X8` / `A7` | `X0-X5` / `A0-A5` | `X0`/`A0` in `[-4095,-1]` | **stable** (`asm-generic/unistd.h`, verified) |
| Linux x86-32 | `int 0x80` (or the vDSO `sysenter` entry) | `EAX` | `EBX,ECX,EDX,ESI,EDI,EBP` | `EAX` in `[-4095,-1]` | stable |
| Linux ppc64le | `sc` (or `scv 0`) | `R0` | `R3-R8` | `sc`: `CR0.SO` set and `R3` = positive `errno`; `scv`: `R3` in `[-4095,-1]` | stable (recalled) |
| Linux mips64 (n64) | `syscall` | `V0` (numbers biased by 5000) | `A0-A5` (`$4-$9`) | `A3` != 0 means error and `V0` = positive `errno` | stable (recalled) |
| Linux s390x | `svc 0` | `R1` | `R2-R7` | `R2` in `[-4095,-1]` | stable (recalled) |
| FreeBSD amd64 / arm64 | `syscall` / `svc #0` | `RAX` / `X8` | as Linux x86-64 / `X0-X5` | carry flag set, result register = positive `errno` | stable per release with compat shims; libc is the interface (16.1.2 of the bootstrap document) |
| OpenBSD, NetBSD | `syscall` / `svc #0` | `RAX` / `X8` | as FreeBSD | carry flag, positive `errno` | OpenBSD **pins** syscall call sites to libc: a raw `syscall` outside libc is killed |
| macOS x86-64 | `syscall` | `RAX` = class `<<` 24 `\|` number (class 1 Mach traps use `0x1000000 \|` the absolute trap number, class 2 BSD `0x2000000 \|`, class 3 machine-dependent) | as Linux x86-64 | carry flag, `RAX` = positive `errno` | **not a stable ABI**: only `libSystem` is supported |
| macOS arm64 | `svc #0x80` | `X16` = BSD number (no class prefix); Mach traps use negative numbers | `X0-X5` | `PSTATE.C` set, `X0` = positive `errno` | **not a stable ABI** |
| Windows x64 | `syscall` (or `int 0x2E` when bit 0 of `SharedUserData.SystemCall` at `0x7FFE0308` is set) | `EAX` = per-build service index | `R10` (copy of `RCX`), `RDX,R8,R9`, then stack from `[RSP+0x28]` at the stub | `EAX` = `NTSTATUS`, negative on failure | **no stable numbers**: change between builds; use `kernel32`/`ucrtbase`/`ntdll` imports |
| Windows ARM64 | `svc #imm` (the immediate carries the service number in `ntdll` stubs; recalled) | immediate | `X0-X7` | `W0` = `NTSTATUS` | **no stable numbers** |

Two warnings that are normative for Vetra: (1) **Windows and macOS system-call numbers are not an application ABI.** Apple documents only `libSystem` and Microsoft only the Win32/UCRT imports; a number taken from a table or a disassembly changes with an OS update. Vetra reaches those kernels through the system library imports (`libSystem`, `kernel32`/`ucrtbase`) except in the seed (bootstrap document 16.1, where macOS uses `libSystem` "in practice" and Windows uses `kernel32`). (2) The BSD error convention (carry flag, positive `errno`) differs from Linux (`-errno` in the result register): any shared assembly helper must normalise at the trap site, and the portable `-errno` form of the seed (`vt_err_*`) is the Linux one.

The per-service numbers (open, read, write, seek, memory, threads, futex-style park, sleep, abort, signal handlers) for Linux, FreeBSD, NetBSD, OpenBSD, Darwin and NT are in Section 12.2, the trap conventions in 12.1; this table adds only the argument and stability rules those sections do not state. The method for dumping the exact exported function and struct list of a local libc is Section 10.4 (this section does not repeat it).

## 13.8 Errata of the source catalogue (found and corrected)

Section 12.3 lists corrections found in parallel by the lowering check; items that appear in both lists agree. Items 1-24 below are the complete list of this section.


| # | Source statement | Finding | Evidence |
| :-: | :--- | :--- | :--- |
| 1 | `FILE`'s backing buffer is "typically 8192 bytes or page-sized" | the buffer is the file's `st_blksize` (4096); 8192 is `BUFSIZ` | compiled test |
| 2 | the `getc` fast path "is a 4-instruction sequence" and the AArch64 version is correct | the x86-64 listing has six instructions; the AArch64 listing loads the byte into `w0` (`ldrb w0, [x1], #1`) and then stores through `x0` (`str x1, [x0, #8]`), overwriting the stream pointer: the byte must go to another register | reasoning on the listing |
| 3 | `feof`/`ferror` test `_flags` directly with `shr`/`and` | true only of `feof_unlocked`; `feof` locks the stream when multithreaded | disassembly of `feof_unlocked`, `_IO_feof` |
| 4 | `div` returns `div_t` "in the `rax:rdx` register pair" via a single `idiv rsi` | `div_t` is 8 bytes: one register, `quot` in the low half of `RAX`, `rem` in the high half (`idiv esi; shl rdx, 32; or rax, rdx`); only `ldiv_t`/`lldiv_t` (16 bytes) use `RAX:RDX` | disassembly of glibc `div`; native test with 5 million random pairs |
| 5 | `abs` is `cdq; xor; sub` | valid, but glibc emits `neg eax; cmovs eax, edi` | disassembly of glibc `abs` |
| 6 | `stdc_has_single_bit` is `blsr` + `sete` (and the subtract-and-test forms for the other ISAs) | wrong for `0`: `blsr(0)` is zero and sets `ZF`, so zero would be reported a power of two; an explicit non-zero test is required | native test (`naive(0) == 1`); corrected routines in 4 section 5.18 |
| 7 | Windows x64 native arguments are `rcx, rdx, r8, r9, ...` | `syscall` overwrites `RCX`; the stub copies it to `R10` first | Intel SDM `SYSCALL`; stub shape |
| 8 | ntdll "checks bit 0 of `SharedUserData!SystemCall` and executes `syscall`" | bit set selects `int 0x2E`, bit clear selects `syscall` | recalled stub, not verified on host |
| 9 | macOS: "classes in the top 8 bits of `rax`/`x16`" | x86-64 only; on arm64 `X16` is the plain BSD number and Mach traps are negative | arm64 architecture document 2.5 |
| 10 | macOS `mach_vm_allocate` trap `0x100000F` | `0x100000A` (trap 10); 15 is `mach_vm_map_trap` | recalled `syscall_sw.h`, not verified |
| 11 | macOS `psynch_cvsignal` `0x200012F`, `psynch_cvbroad` `0x2000130` | swapped: `cvbroad` 303, `cvsignal` 304 | recalled `syscalls.master`, not verified |
| 12 | FreeBSD `rmdir` 136 | 137 (136 is `mkdir`) | recalled `syscalls.master`, not verified |
| 13 | NetBSD `_lwp_park` 478 | 478 is FreeBSD's `lseek`; NetBSD's park call is `__lwp_park60` (434) | recalled, not verified |
| 14 | `jmp_buf` is "8 x 8 = 64 bytes" on x86-64 | 64 bytes is only the register array; `jmp_buf` is 200 bytes; `rbp` and `rip` are mangled as well as `rsp`; `+0x58` holds the shadow-stack pointer under CET | `sizeof`, disassembly of `__sigsetjmp` |
| 15 | fastbins hold chunks "32 to 160 bytes" | the default maximum is 128 (160 is the `mallopt` ceiling) | from `malloc.c`, not run |
| 16 | the struct-dump one-liner `gcc -E - \| grep 'struct x {'` | finds no struct on glibc | run: 0 matches |
| 17 | glibc exports "over 2,800" functions | 2725 unique names on glibc 2.43 | `nm -D` |
| 18 | `ATOMIC_VAR_INIT` listed as current `<stdatomic.h>` | deprecated in C17, removed in C23 | language standard |
| 19 | the POSIX table lists `epoll_*` and `brk`/`sbrk` as portable POSIX | `epoll` is Linux-only, `brk`/`sbrk` were dropped from POSIX.1-2008 | standards |
| 20 | `stdc_*` are functions named `stdc_leading_zeros` ... | glibc exports `stdc_leading_zeros_uc/us/ui/ul/ull` and the generic name is a macro | `nm -D` (verified) |
| 21 | the `<stdlib.h>`/`<string.h>` lists omit C23 `strfromd`, `memalignment`, `timegm`, `<stdckdint.h>` and the C23 math additions (`exp10`, `roundeven`, `fmaximum`, ...) | present in C23; `strfromd`, `timegm` and `memalignment` are exported by this glibc | `nm -D` (the math additions are from the standard, not run) |
| 22 | an uncontended `mtx_lock` costs "about 5 ns" | measured here: 17.6 ns for a lock/unlock pair (two locked instructions plus the loop) on a shared VPS; contended (2, 8 and 32 threads): 61-65 ns per pair, and 35,425 `futex` calls for 8 million pairs on 8 threads | native stress test (document 4, 5.15) |
| 23 | "every modern OS" uses a futex for `mtx_lock` | Linux and OpenBSD do; FreeBSD uses `_umtx_op`, macOS `psynch`/`ulock`, Windows `WaitOnAddress`/keyed events: the same two-phase shape, different calls | table 13.7 |
| 24 | `remove` is `unlinkat(AT_FDCWD, path, 0)` (or `AT_REMOVEDIR`) | glibc x86-64 calls `unlink` and, on `EISDIR`, `rmdir` (a second call) | `strace` of `remove` on a file and on a directory |

## 13.9 PENDING CONVENTIONS opened by this section

| Id | Question | Proposed default |
| :--- | :--- | :--- |
| `R5-LIBC-01` | FreeBSD/OpenBSD/NetBSD/macOS/Windows numbers and non-x86 Linux rows are recalled, not run (no such host) | keep as reference rows only; promote a row when a host assembles and runs it |
| `R5-LIBC-02` | is the register-save pair of document 5.16 exposed to Vetra code (`$unsafe` `ctx_save`/`ctx_switch`) or private to `$std::routines`? | private to the runtime; no language form |
| `R5-LIBC-03` | `c_malloc(0)` result and exposure of `mallopt`/`malloc_usable_size` | non-null minimum block; no tuning functions exposed |
| `R5-LIBC-04` | attribute naming the failure channel of an `$extern: "C"` function (`errno`, `last_error`, `ntstatus`, `none`) | POSIX default `errno`; Windows `kernel32` imports `last_error`, `ucrtbase` imports `errno` |
| `R5-LIBC-05` | CET shadow-stack interplay with manual stack switching (`rdsspq`/`rstorssp`/`incsspq`) | disable SHSTK for routine stacks until the switch primitive saves and restores the shadow-stack pointer |
| `R5-LIBC-06` | owner of `uname`/`gethostname`/`getpwnam`/`getgrnam` | a `$std::process` host-identity group |
| `R5-LIBC-07` | symbol-version fallback for C23 additions on an older glibc | resolve with `dlsym`; fall back to `c_free` / `secure_zero` |
