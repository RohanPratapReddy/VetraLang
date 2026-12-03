# 8. Libraries and foreign calls

## 8.1 Four ways a library function is satisfied

| Way | When | Form |
| :--- | :--- | :--- |
| **operation** | the function is a primitive (`memcpy`, `fabs`, `__builtin_popcount`) | VBF operation (chapter 9) |
| **mapped** | the Vetra standard library implements the same contract | import of the standard-library module (`IMPI` by `core_hash`) |
| **translated** | library source is part of the request (header-only templates, own helpers) | ordinary lowering |
| **bridged** (L0) | the function stays in the foreign library | boundary stub; `ABI_C`; `ASYNC` unless declared non-blocking |

A function with none of the four is refused. Standard-library objects are never mixed: a `FILE*`, a `std::string` or an exception object belongs to one implementation, chosen per request (all bridged or all mapped for a given family).

## 8.2 C library

The family mapping follows [`std-clib-library.md`](../../../../std/core/std-clib-library.md) Section 13.1.

| Header family | Default | Notes |
| :--- | :--- | :--- |
| `<string.h>` | operations for `memcpy`, `memmove`, `memset`; mapped for the pure routines | `strcpy`, `strcat`, `strtok` are not mapped: bridged with the destination's bounds when known, else refused |
| `<math.h>`, `<complex.h>`, `<tgmath.h>` | operations (`fsqrt`, `fabs`, `fma`) and mapped math | accuracy tolerance in testing |
| `<stdlib.h>` | allocator as `$vmem` tier 2; `strtol` family, `qsort`, `bsearch` mapped | `atoi`, `rand` family bridged; `system` forbidden; `getenv` needs the environment capability |
| `<stdio.h>` | bridged (L0) | `gets`, `tmpnam` forbidden; `%n` refused in literal formats and trapped in dynamic ones; `FILE` is opaque and never accessed |
| `<ctype.h>`, `<locale.h>` | mapped, ASCII and the "C" locale only | other locales bridged or refused |
| `<errno.h>` | per-thread value, snapshot by `frt_c_errno_snapshot` right after each call that declares it | |
| `<time.h>` | mapped or bridged | |
| `<threads.h>`, `<pthread.h>`, `<stdatomic.h>` | mapped (chapter 7) | `pthread_cancel`, `fork` not bridged |
| `<setjmp.h>` | not bridged (chapter 6) | |
| `<signal.h>` | restricted (chapter 7) | |
| `<fenv.h>` | refused | |
| `<stdarg.h>` | chapter 2.6 | |
| `<stddef.h>`, `<stdint.h>`, `<limits.h>`, `<float.h>`, `<iso646.h>`, `<stdbool.h>`, `<stdalign.h>`, `<stdnoreturn.h>` | provider only | |
| `<assert.h>` | failing `assert` calls the diagnostic path then traps | |
| POSIX and Linux headers | bridged per function; raw system calls become native entities (namespace 1) only through a declared mapping | capability classes |
| `<windows.h>` | bridged on Windows targets only | |

## 8.3 C++ library

| Family | Default |
| :--- | :--- |
| utilities, containers, iterators, algorithms, ranges, `optional`, `variant`, `tuple`, `span`, `string_view`, `chrono` arithmetic, `<bit>`, `<numeric>` | **translated** from the pinned library headers (libstdc++ or libc++), because they are templates; this requires the library's own constructs (some `__builtin_*`, EH, atomics) to lower |
| non-template library parts (`libstdc++.so` symbols: iostream state, locale, exception classes, `std::string` explicit instantiations) | bridged L0, or translated from library sources where pinned and permitted by licence |
| opaque handles (L2) | `std::string` and containers that cross a block boundary (`frt_cpp_string_adopt`, class C copy) |
| iostream | bridged |
| `<thread>`, `<mutex>`, `<atomic>` | chapter 7 |
| `<filesystem>`, sockets | bridged with capabilities |
| `<regex>`, `<random>`, `<format>`, `<print>` | translated or bridged; results of distributions are library-specific and follow the pinned library |
| `std::cout` and static stream initialisation | needs initialisation order: bridged, so the foreign library initialises itself |

libstdc++ and libc++ differ in layout and ABI; the choice is part of the pin and cache key, and objects of one never reach the other.

## 8.4 Ledger analysis

Counts taken by script from `docs/std/ledger/` on 2026-12-03 (read only; another agent was working on these files, so figures are a snapshot).

| File | Rows | Units | Row kinds (largest) | Status |
| :--- | --: | --: | :--- | :--- |
| `c.tsv` | 14950 | 169 | constant 6406, function 2912, macro 1972, variable 1656, enumerator 811, typedef 321, struct 300, asm sequence 139, header 138, syscall 102, ABI rule 96 | unmapped 14517, built 187, subset 122, out of scope 63, blocked 61 |
| `cpp.tsv` | 10339 | 227 | method 3105, function 1822, operator 1812, type 919 | unmapped 10050, built 203, blocked 71, subset 8, out of scope 7 |
| `c_libraries.tsv` | 5 | | Cephes, TCC, glibc, `arm_neon.h`, `windows.h` | all unmapped |
| `cpp_libraries.tsv` | 138 | | | all unmapped |

Reading: about 3% of C rows and 2% of C++ rows have a Vetra counterpart (built or subset). Consequences: (1) "mapped" can be the default only per row that is `built` or `subset` with a passing test; every other row is translated, bridged or refused; (2) the mapping table of the lowering is **generated from the ledger** (`id`, `name`, `signature`, `vetra_module`, `vetra_name`, `status`, `test`), never maintained by hand, and its hash is part of the cache key; (3) constants, enumerators, typedefs and macros (most rows) need no run-time mapping because the provider folds them; (4) `asm_sequence` and `syscall` rows follow chapter 7 and the capability rule.

A row of status `subset` is used only for arguments inside the documented subset; otherwise the call is bridged.

## 8.5 Foreign calls

| Step | Rule |
| :--- | :--- |
| symbol | named in the binding; plain VBF stores no names, so the link environment (with `RNAM`/`RFNM`) supplies them (limit CCL-L11). A native is an `IMPI` native row; its word is `0x83` with `KIND` 5, `BIND` 4, `SEC` 0 |
| signature | from the header through the provider; checked against the definition where visible |
| marshaling | translational-engine 26.1.5 and 26.2.5 with classes Z (zero copy), V (view), C (copy), H (handle), X (refused) |
| execution class | `ASYNC` on the foreign-call ring unless declared non-blocking; `errno` snapshot before leaving |
| domain | runtime-support domains are bracketed by `frt.enter`/`frt.leave` on every path |
| callbacks | function pointer to a translated function with `ABI_C`; foreign threads attach first |
| unwinding | none across the boundary unless imported as `unwind` |
| ownership | stated per parameter by the binding; memory is released by its allocator |
| variadic | `fnvar` type, `ABI_C`; default argument promotions applied by the provider |
| capability | each import row carries one; the session must grant it |

**Current state**: the compiler records `$extern` functions and `$asm` blocks as records in global data (link name up to 63 bytes, at most six integer or pointer arguments, x86-64) and the back end writes the stub. This is not `ABI_C` import entities and not portable; the translational engine MUST NOT emit it.
