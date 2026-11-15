# VETRA PHASE-0 x86-64 CONVERSION TABLE: `std/core`, `std/file` AND `docs/others` (GROUP C, 47 SPECIFICATIONS)

- **NOTE**: x86-64-only table for the 33 specifications in [`../../std/core/`](../../std/core/std-utilities-library.md), the 12 in [`../../std/file/`](../../std/file/std-file-text-markdown-library.md) and the 2 rule books in [`../../others/`](../../others/regex-rules.md). Each row says how the spec is brought up on x86-64 starting from the Stage-0 assembly seed. The multi-architecture predecessor is [`../vetra-bootstrap-tables-std-core-file.md`](../vetra-bootstrap-tables-std-core-file.md); its non-x86 columns are not repeated here.
- **NOTE**: stage numbers follow the master document [`../vetra-asm-self-hosting-bootstrap.md`](../vetra-asm-self-hosting-bootstrap.md): Stage 0 is the assembly host compiler (Section 3), Stage 1 is `bootstrap_compiler.vtra` in `Vetra-0` (Sections 2, 4, 15), Stage 2 is the full compiler, Stage 3 is its rebuild with the `sha256` hash gate (Section 6.1). Register roles, syscall numbers and emitters are those of [`../vetra-bootstrap-arch-x86-64.md`](../vetra-bootstrap-arch-x86-64.md); the construct-to-bytes table of the seed is [`1-seed-contract.md`](1-seed-contract.md); the folder index is [`0-index.md`](0-index.md).
- **NOTE**: pure Vetra appears only in `vetra` fences, assembly only in `asm` fences (GNU `as`, Intel syntax, assembled with `as --64` after `.intel_syntax noprefix`; no macros, labels local to each block). The assembly in Section 5 was assembled and, where the host CPU allows, executed against reference digests (Section 6).
- **NOTE**: Apache-2.0. Error identifiers are only `ERR_BOOT_001..016` and the engine enums named in each row (`MemError`, `StrError`, `UtilError`, `FsErrorKind`, `Errc`); no new code is introduced. A negative `int64` in `[-4095,-1]` is a Linux `-errno` and maps to the `Errc` band `E13000 + errno` of the errors specification, section 5.1.

## Table of Contents

1. [Seed subset and lowering order](#1-seed-subset-and-lowering-order)
2. [Conventions of the seed snippets](#2-conventions-of-the-seed-snippets)
3. [Conversion table (47 rows)](#3-conversion-table-47-rows)
4. [x86-64 facts behind the columns](#4-x86-64-facts-behind-the-columns)
5. [Exact seed snippets](#5-exact-seed-snippets)
6. [Verification record](#6-verification-record)
7. [Gap list, SDM flags and inconsistencies](#7-gap-list-sdm-flags-and-inconsistencies)
8. [Coverage check](#8-coverage-check)

---

# 1. Seed subset and lowering order

Only 11 of the 47 rows have any presence before Stage 2; everything else is Stage 2 or later and only names the first x86-64 primitive its first use needs. The seed rows lower in this topological order (a row may only use routines of earlier rows):

| Order | Row | Library | Needed by | Depends on | Routines (Section 5) |
| :-: | :-: | :--- | :--- | :--- | :--- |
| 1 | 10 | `$std::errors` (value subset) | every other seed routine, Stage 0 diagnostics (`ERR_BOOT_001..016`) | none (errors spec 5.1 `Errc`) | `vt_err_*` |
| 2 | 33 | `$std::util` (scalar helpers) | Stage 1 compiler source, hash and arena sizing | none | `vt_util_*`, `vt_cpu_has_popcnt` |
| 3 | 21 | `$std::mem` (bump arena) | Stage 0 17 MiB arena (master 3.1), Stage 1 tables | errors (`MemError`: `ERR_MEM_ALLOCATOR_OUT_OF_MEMORY`, `ERR_MEM_INVALID_ALIGNMENT`) | `vt_arena_*` |
| 4 | 22 | `$std::memops` (intrinsics only) | `load_*`/`store_*`/`addr_of` of every `Vetra-0` program | none (emitted by Stage 0, 1-seed-contract.md) | compiler-emitted, no routine |
| 5 | 30 | `$std::strings` (slices) | lexer identifiers and literals, diagnostics, digest printing | mem, errors (`StrError`: `ERR_STR_004` for parse failure) | `vt_strlen`, `vt_slice_*`, `vt_mem_*`, `vt_utoa`, `vt_parse_u64` |
| 6 | 17 | `$std::hash` (FNV-1a) | symbol table key (master 15.3, arch doc 2.2.5) | memops | `vt_fnv1a64`, `vt_fnv1a32`, `vt_sym_slot` |
| 7 | 4 | `$std::collections` (symbol table only) | Stage 0 symbol/struct table, patch table | hash, mem | slot function and probe, in the Stage-0 emitter |
| 8 | 19 | `$std::io` (raw read/write) | source read, executable write, diagnostics | errors (`IoError` = `Errc` + `IoCause`, io spec 8.3) | `vt_io_read_all`, `vt_io_write_all`, `vt_dprintf` (5.12, optional diagnostics formatter) |
| 9 | 13 | `$std::fs` (whole-file helpers) | open source, create 0755 output | io, errors (`FsErrorKind`) | `vt_fs_*` (5.5), `vt_fs_copy` (5.13, Stage 2+) |
| 10 | 9 | `$std::encoding` (hex only) | printing digests for the hash gate | strings | `vt_hex_encode` |
| 11 | 17 | `$std::hash` (SHA-256) | Stage 2 == Stage 3 gate (master 6.1, 14.4) | memops, strings, io, fs | `vt_sha256*`, `vt_cpu_has_shani` |

Rows deliberately **not** in the seed: `time`, `profiler`, `concurrency`, `sync`, `hooks`, `routines` (Stages 0-3 are single-threaded and embed no timestamps, master 2.2 and 15.4), `regex`, every `std/file` format and both rule books. Their reference first-use primitives (atomics, `rdtsc`, futex) are given in Section 5.9 so the Stage-2 rows can cite exact instructions.

# 2. Conventions of the seed snippets

| Item | Rule |
| :--- | :--- |
| Calling convention | `Vetra-0` order is System V on both x86-64 OSes: `rdi, rsi, rdx, rcx, r8, r9`, result in `rax` (arch doc 1.4). A second result, where a routine has one, is in `rdx`. |
| Preserved registers | each snippet preserves `rbx, rbp, r12-r15` unless its comment says otherwise (Stage 0 keeps its state in `r12-r15`, arch doc 1.1); `rcx`, `r11` are free because `syscall` clobbers them. |
| Result convention | an `int64`; a value in `[-4095,-1]` is `-errno` (arch doc 2.1.1); otherwise a count, pointer or hash. Pointers are never in that range on x86-64 user space. |
| Direction flag | clear on entry and exit (psABI 3.2.1); `vt_mem_move` sets and clears it internally. |
| Labels | `vt_*` for routines, `.L*` for locals; data in `.rodata`/`.bss` inside the same block. |
| Feature use | the seed uses baseline x86-64 plus `syscall`; BMI, SHA-NI and `popcnt` paths are separate routines behind a CPUID gate (1-seed-contract.md Section 4). |

# 3. Conversion table (47 rows)

| # | Spec (link) and namespace | Earliest stage and why | Phase-0 / Vetra-0 seed equivalent on x86-64 | Stage-2+ lowering on x86-64 | Execution class and gate bound | Determinism and verification check |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | [`std-algo-library.md`](../../std/core/std-algo-library.md) (`$std::algo`) | 2: needs monomorphized generics (row 16) and iterators (row 20); the first consumer is the canonical symbol/section ordering of Stage 2 output (master doc 6.1) | none as a library. Stage 0/1 order nothing: symbols are emitted in definition order (master 15.4 rule 2) and Vetra-0 uses `$while` index loops over `$buf` with `load_i64`/`store_i64` | scalar: `cmp` + `cmovcc` min/max, branchless binary search (`cmp`, `cmovb`, `lea`), LSD radix with `movzx` digit + `lea` histogram; SIMD `simd_sort`: AVX2 `vpminsd`/`vpmaxsd` (CPUID.7.0:EBX[5] and XCR0 bits 1,2), AVX-512 `vpcompressd`/`vpermt2d` (EBX[16] F, EBX[31] VL, XCR0 bits 5,6,7); SSE4.1 `pminsd` floor (CPUID.1:ECX[19]); SysV ABI, args `rdi,rsi,rdx,rcx` | COMPUTE (pure); `par_sort` leaf dispatch is ASYNC on the `$tc` pool; no gate | stable sorts give the same permutation on scalar, AVX2 and AVX-512 paths: differential test over shuffled inputs, compare `sha256` of the output arrays; equal-key ties keep arrival order (spec 1.2) |
| 2 | [`std-clib-library.md`](../../std/core/std-clib-library.md) (`$std::clib`) | 2: an optional C-ABI bridge; the bootstrap path must contain zero libc dependency (master 8) | none: Stage 0/1 use only the six `$sys_*` syscalls of arch doc 2.1.1; no `$extern` exists in Vetra-0 | SysV call thunk: integer args `rdi,rsi,rdx,rcx,r8,r9`, `al` = number of `xmm` registers for variadic callees, `rsp` 16-byte aligned before `call`, `call rax`; Win64 thunk: `rcx,rdx,r8,r9` plus 32-byte shadow space; `<cstring>` mem functions lower to `rep movsb`, `rep stosb`, `repe cmpsb`; fixed-width limits are immediates; the System V against Win64 comparison (shadow space, `movq r9, xmm3` mirror, `al`) is the table of 5.14 | COMPUTE for pure helpers; a foreign call that can block must run ASYNC on the `$tc` pool; never a SYNC-GATE | the seed chain links no libc: `readelf -d` of every stage binary shows no `DT_NEEDED`; Stage 2 == Stage 3 `sha256` ignores `$extern` because none is imported on the bootstrap path |
| 3 | [`std-collections-abc-library.md`](../../std/core/std-collections-abc-library.md) (`$std::collections`, `$std::collections::abc`) | 2: abstract `$trait` interfaces need trait dispatch, which Vetra-0 forbids (master 2.2) | none: concrete POD `$struct` slice records (`ptr` + `len`, 8-byte slots) only | vtable dispatch `mov rax, [rdi]` then `call qword ptr [rax + 8*k]`; monomorphized when the receiver type is known (no `call`); `endbr64` at indirect targets under `$release` CET (CPUID.7.0:EDX[20] IBT); container backing via the mem rows | COMPUTE; no gate | `OrderedDict`/`Counter` iteration order is specified (insertion order), so output is stable; conformance tests per abstract trait, run under the Stage-2 and Stage-3 compilers with equal `sha256` |
| 4 | [`std-collections-library.md`](../../std/core/std-collections-library.md) (`$std::collections`) | 0 for the internal symbol table (master 15.3, not the library); 2 for the library `SmallVec`, `HashMap`, `Deque` | Stage 0 symbol table: 32768 records of 64 bytes, open addressing, linear probing, FNV-1a key; exact slot function `vt_sym_slot` and hash `vt_fnv1a64` in the hash snippet below; the probe is `lea`/`and`/`cmp` over the table base held in `r13` | SwissTable-style group probe: SSE2 `pcmpeqb` + `pmovmskb` + `bsf`/`tzcnt` (baseline; `tzcnt` needs BMI1, CPUID.7.0:EBX[3]); 32-slot AVX2 `vpcmpeqb` + `vpmovmskb`; 64-slot AVX-512BW `vpcmpeqb k` (EBX[30]); SWAR 8-byte fallback; growth through `mmap` 9 / `mremap` 25 | COMPUTE; no gate | seeded `SipHasher13` is forbidden on the bootstrap path (no per-process seed, master 15.4 rule 2); iteration order is stable only with a `HashStable` hasher; test: dump the Stage-0 symbol table twice, `cmp` identical |
| 5 | [`std-compress-library.md`](../../std/core/std-compress-library.md) (`$std::compress`) | 2: needs buffers, bit I/O and the hash/CRC rows; nothing in Stages 0-3 is compressed (raw byte emission) | none: Stage 0 writes uncompressed ELF bytes with `vt_fs_write_file` | CRC-32 (reflected `0xEDB88320`) by `pclmulqdq` folding (CPUID.1:ECX[1]) with SSE4.1 (ECX[19]); CRC-32C by the `crc32` instruction (SSE4.2, CPUID.1:ECX[20]); Huffman/FSE bit extraction with BMI2 `bzhi`/`shlx`/`shrx` (CPUID.7.0:EBX[8]); LZ4/Snappy match copy: `movdqu` 16-byte overlapped copy, byte loop when distance < length; Adler-32 `psadbw` | COMPUTE kernels; whole-stream jobs ASYNC on the `$tc` pool; no gate | integer-only, so compressed output is bit-identical across scalar, SSE4.2, AVX2 and PCLMUL paths for equal level and window; test: golden vectors plus round trip plus cross-path `sha256` of output (spec 8.6) |
| 6 | [`std-concepts-and-traits-library.md`](../../std/core/std-concepts-and-traits-library.md) (`$std::traits`, `$std::concepts`) | 2: compile-time only; Vetra-0 has no traits, only concrete types (master 2.2) | none: monomorphic concrete signatures | zero runtime instructions: `size_of`/`align_of`/`offset_of` fold to immediates; layout queries use the psABI eightbyte classes (`INTEGER`, `SSE`, `MEMORY`, aggregates over 16 bytes are `MEMORY`) so `is_trivially_copyable` and by-register passing agree with the real ABI | COMPTIME (evaluated in the compiler, no runtime class); no gate | layout constants must be identical in Stage 2 and Stage 3; test: compile-time assertion suite plus `sha256` of the emitted object |
| 7 | [`std-concurrency-library.md`](../../std/core/std-concurrency-library.md) (`$std::concurrency`) | 2: Stage 0/1 are single-threaded by definition (master 2.2) | none: sequential execution, zero locks and threads; the one-instruction atomics of the sync snippet below are the first things Stage 2 needs | `clone` 56 / `clone3` 435 with `CLONE_VM|CLONE_FS|CLONE_FILES|CLONE_SIGHAND|CLONE_THREAD|CLONE_SYSVSEM|CLONE_SETTLS`; TLS base by `arch_prctl(ARCH_SET_FS = 0x1002)` 158; futex 202 (`FUTEX_WAIT_PRIVATE` 128, `FUTEX_WAKE_PRIVATE` 129); `lock cmpxchg`, `lock xadd`, `xchg`; 128-bit `lock cmpxchg16b` (CPUID.1:ECX[13]); `pause`; thread exit `exit` 60, process exit `exit_group` 231 | ASYNC for spawn/join/park; SYNC-GATE only the single locked RMW that commits a lock word (one `lock cmpxchg`, O(1), no unbounded loop: spin count is capped, then futex park) | worker count must not change output bytes: build the same input with 1 and N workers, compare `sha256` (compilation-engine 15.9 ordered commits); litmus tests under TSO; executed in 6.19 (MP and SB litmus on two `clone3` threads) and 6.20 (futex mutex versus spin lock under 4-thread contention), pool design facts in `std-concurrency-library.md` 6.1 |
| 8 | [`std-decorators-library.md`](../../std/core/std-decorators-library.md) (`$std::decorators`) | 2: needs `$@` expansion and the macro pipeline; the seed has none | none: callers write pre/post code inline by hand | compile-time AST wrapping: the decorated function becomes a direct `call rel32` to the wrapper (E8 imm32); entry/exit hooks inline; optional `rdtsc` brackets for timing decorators only outside the bootstrap profile | COMPUTE (compile-time expansion); no gate | decorator expansion order equals declaration order, so the object is bit-identical in Stage 2 and Stage 3; test: golden IR dump per decorator |
| 9 | [`std-encoding-library.md`](../../std/core/std-encoding-library.md) (`$std::encoding`) | 1 for lowercase hex of a digest (hash-gate output), library 2 | `vt_hex_encode` (hex snippet in the strings block): 2 digits per byte from the table `0123456789abcdef`; decimal output `vt_utoa` | Base64 AVX2 `vpshufb` + `vpmaddubsw` + `vpmaddwd` (CPUID.7.0:EBX[5]); AVX-512 VBMI `vpermb`/`vpmultishiftqb` (CPUID.7.0:ECX[1]); UTF-8 validation (Keiser-Lemire) with SSSE3 `pshufb` (CPUID.1:ECX[9]); JSON structural index AVX-512BW `vpcmpeqb k` (EBX[30]) or SSE2 `pcmpeqb` + `pmovmskb`; varint `bsr`/`lzcnt`; endian `bswap` or `movbe` (CPUID.1:ECX[22]) | COMPUTE (pure codecs); streaming wrappers ASYNC; no gate | every SIMD path equals the scalar table path: differential fuzz plus known-answer vectors (RFC 4648, RFC 8949); invalid input handled by `CodecErrorPolicy`, never by undefined behaviour |
| 10 | [`std-errors-and-exceptions-library.md`](../../std/core/std-errors-and-exceptions-library.md) (`$std::errors`) | 1 for the value subset (an `int64` result with `-errno`); 2 for `Result`, chains, diagnostics, unwinding | exact: result is `int64`; a value in `[-4095,-1]` is `-errno`; `vt_err_is_err`, `vt_err_errno`, `vt_err_errc_code` (registry code `E(13000 + errno)`, `Errc` offset mode, spec 5.1); `vt_err_boot_line` prints `[ERR_BOOT_0nn] message` to fd 2; `vt_err_die` exits with status 1; only `ERR_BOOT_001..016` tags are used | `Result[T,E]` of at most 16 bytes returns in `rax:rdx` (psABI INTEGER pair), larger via hidden pointer in `rdi` with `rax` returning it; `$panic` lowers to a trap (`ud2`, 0F 0B) taken as `SIGILL`; unwind tables `.eh_frame` CIE/FDE and `.eh_frame_hdr` (arch doc 7.1), Win64 `.pdata`/`.xdata`; `$noexcept` omits LSDA | seed-synchronous at Stage 0/1; COMPUTE at Stage 2; no gate | diagnostic bytes contain no address, pid or timestamp: a negative-test corpus must give identical stderr under Stage 2 and Stage 3; `.eh_frame` ordering is sorted by function address; error code to text mapping is the registry |
| 11 | [`std-exceptions-library.md`](../../std/core/std-exceptions-library.md) (`$std::except`) | 2: typed exceptions need unwinding; Stage 0/1 use early `$ret -1;` or fatal `$sys_exit(1)` | none beyond the trap stub of the seed (divide-by-zero and `INT64_MIN // -1` jump to a stub: stderr message then `exit_group` 231, master 2.1) | two-phase unwind over `.eh_frame` with an LSDA in `.gcc_except_table` and a personality routine (Itanium-style tables as emitted for Linux); signals bridged to traps: `rt_sigaction` 13 with `SA_SIGINFO|SA_ONSTACK`, `sigaltstack` 131 for stack overflow; `idiv` by zero raises `#DE` delivered as `SIGFPE`; Win64 SEH via `RtlUnwindEx` | COMPUTE (unwind walk); handlers run ASYNC-free on the faulting routine; no gate | unwinding must not change emitted code: test is a throw/catch/rethrow matrix whose observable output is identical in Stage 2 and Stage 3; `Errc` values are Linux `errno` numbers mapped by `errno_to_errc` |
| 12 | [`std-flowchart-library.md`](../../std/core/std-flowchart-library.md) (`$std::flowchart`) | 2: executable flowchart AST and Mermaid exporter; nothing in the seed | none: manual `$if`/`$else` | layered (Sugiyama) layout in integer fixed point: `imul`, `sar`, `cqo` + `idiv` with the floor fix-up of arch doc 2.2.3; crossing counts use `popcnt` when CPUID.1:ECX[23] is set (SWAR otherwise); no x87 and no SSE float in the layout path | COMPUTE (layout and export); `$pipeline` execution is ASYNC dispatch; no gate | layout coordinates and the Mermaid text are byte-identical across runs and machines (integer-only, stable tie keys); test: golden diagrams under the rule book `flowchart-rules.md` conformance suite |
| 13 | [`std-fs-library.md`](../../std/core/std-fs-library.md) (`$std::fs`) | 1: Stage 0 must read the source and write the executable; richer `Path`/directory API is Stage 2 | exact: `vt_fs_read_file` (`openat` 257 with `AT_FDCWD` -100, `read` 0 loop, EOF probe, `close` 3), `vt_fs_write_file` (`openat` flags `0x241`, mode `0x1ED`, `write` 1 loop, `fchmod` 91, `close`), `vt_fs_file_size` (`lseek` 8 `SEEK_END`/`SEEK_SET`); `-27` (EFBIG) is the capacity-exceeded signal that Stage 0 turns into `ERR_BOOT_002`; `vt_fs_copy` (5.13, Stage 2+) is the unbounded streaming copy over `openat` 257, `read` 0, `write` 1, `close` 3 with a 4096-byte buffer | `statx` 332, `getdents64` 217, `mkdirat` 258, `unlinkat` 263, `renameat2` 316 (`RENAME_NOREPLACE`), `fsync` 74, `fdatasync` 75, `ftruncate` 77, `flock` 73, `fallocate` 285, `O_CLOEXEC` 0x80000, `O_DIRECT` 0x4000; ASYNC path `io_uring_setup/enter/register` 425/426/427; NVMe kernel bypass is `$baremetal` MMIO ordered by `sfence`/`mfence` | seed-synchronous (blocking loops) at Stage 0/1; ASYNC at Stage 2; the atomic output publish (one `rename`) is the final-link SYNC-GATE of compilation-engine 15.7, O(1) | created files have mode 0755 regardless of `umask` (`fchmod`), contain no timestamp or path; test: `stat -c %a` equals 755 and write-then-read-back `cmp` equal; mode and bytes equal in Stage 2 and Stage 3 |
| 14 | [`std-functional-dataclasses-library.md`](../../std/core/std-functional-dataclasses-library.md) (`$std::dataclasses`, `$std::enum`, `$std::functools`, `$std::itertools`, `$std::contextlib`, `$std::abc`, `$std::copy`, `$std::weakref`, `$std::inspect`) | 2: closures, derive and pattern matching are Language-1 | none: plain POD `$struct` records and explicit transformation `$fn`s | closure = (code pointer, environment pointer) pair, environment passed in `rdi` as the first argument, called by `call qword ptr [rdi]`-style indirect call; derived equality is `repe cmpsb` or SIMD compare for POD fields; derived hash uses the FNV/xxh3 rows; memoization tables via the collections row; enums are `uint8`..`int64` immediates | COMPUTE; no gate | field order is declaration order, derived hash/equality are order-stable; test: derive output golden plus Stage 2 == Stage 3 `sha256` |
| 15 | [`std-future-typing-annotations-library.md`](../../std/core/std-future-typing-annotations-library.md) (`$std::future`, `$std::annotations`, `$std::typing`, `$std::types`) | 2: edition gates and annotation access are compile-time | none: explicit scalar type keywords (`int64`, `bool`, `ptr`) | zero runtime instructions; typed offsets fold to immediates in `[rbp - 8*(1+slot)]`/`[base + imm]` addressing; deferred annotations are evaluated by `$AnnotationEvalFSM` in the compiler | COMPTIME; no gate | edition-gate table sorted by name so reports are reproducible; test: sema conformance suite and equal object `sha256` |
| 16 | [`std-generics-and-templates-library.md`](../../std/core/std-generics-and-templates-library.md) (`$std::generics`) | 2: generics are forbidden in Vetra-0 (master 2.2); monomorphization is Stage 2 | none: manual duplication of `$struct` and `$fn` per scalar type | one specialization per concrete argument tuple, emitted in sorted mangled-name order; `$dyn_dispatch` uses the vtable `call [rax + 8*k]`; NTTP values become immediates; identical-code folding optional by byte hash (hash row) | COMPUTE (compile-time); no gate | instantiation order is canonical so Stage 2 == Stage 3 bit-identical; test: duplicate-instantiation count and object `sha256` |
| 17 | [`std-hash-library.md`](../../std/core/std-hash-library.md) (`$std::hash`) | 0 for FNV-1a 64 (symbol-table hash); 1 for the SHA-256 helper behind the Stage 2 == Stage 3 gate | exact: `vt_fnv1a64`, `vt_fnv1a32`, `vt_fnv1a64_update`, `vt_sym_slot`, `vt_fnv_selftest` (basis `0xCBF29CE484222325`, prime `0x100000001B3`; `"a"` gives `0xAF63DC4C8601EC8C`); `vt_sha256_compress` (portable `ror`, `lea`, `and`/`xor`) and `vt_sha256` (padding driver); BMI1/BMI2 and SHA-NI variants below | xxh3/wyhash scalar `mul`/`mulx` (BMI2, CPUID.7.0:EBX[8]); CRC-32C `crc32` (CPUID.1:ECX[20]); CRC-32/64 `pclmulqdq` (ECX[1]); SHA-256 by SHA-NI `sha256rnds2`/`sha256msg1`/`sha256msg2` gated on CPUID.7.0:EBX[29] plus SSSE3 (CPUID.1:ECX[9]) and SSE4.1 (ECX[19]); `rorx` + `andn` variant on BMI1 (EBX[3]) and BMI2 (EBX[8]) | COMPUTE (pure); computing a file digest is ASYNC I/O around a COMPUTE kernel; no gate | digest of `stage2_vetrac` must equal digest of `stage3_vetrac` (`ERR_BOOT_012` on mismatch, master 6.1); known answers: SHA-256 of empty input is `e3b0c442...b855`, of `abc` is `ba7816bf...15ad`; portable, BMI and SHA-NI paths are cross-checked bit for bit |
| 18 | [`std-hooks-library.md`](../../std/core/std-hooks-library.md) (`$std::hooks`) | 2: runtime interception; the seed calls callbacks manually | none: manual inline callback calls | hook chain = array of function pointers dispatched by `call qword ptr [rax + rcx*8]`; registration publishes a new chain head with one `lock cmpxchg` (release by TSO); code-segment probes patched in place only with the cross-modifying protocol; priorities sorted at registration, not at dispatch | COMPUTE dispatch; SYNC-GATE only the chain-head publish (one `lock cmpxchg`, O(1)); probe patching is ASYNC and verify against SDM Vol. 3A 8.1.3 before use | dispatch order is (priority, registration index), independent of timing; test: order golden under 1 and N registering threads |
| 19 | [`std-io-library.md`](../../std/core/std-io-library.md) (`$std::io`) | 1: raw read/write is how Stage 0 touches source and output | exact: `vt_io_write_all` (`write` 1, loops short writes, retries `-EINTR` -4, maps a zero return to `-5`), `vt_io_read_all` (`read` 0 loop until EOF, retries `-EINTR`, `-27` when input remains after the buffer is full); fds 0/1/2; plus `vt_dprintf` (5.12): `dprintf` signature, `%s %c %d %i %u %x %X %p %%`, `-`/`0`/width, 256-byte buffered `write` loop, returns the count or the first `-errno` | `BufReader`/`BufWriter` over arena memory with `rep movsb` copies; `readv` 19, `writev` 20, `pread64` 17, `pwrite64` 18, file `mmap` 9 (`PROT_READ` 1, `MAP_PRIVATE` 2); console `ioctl` 16 (`TCGETS` 0x5401) for echo control; ASYNC via `io_uring` 425/426/427 | seed-synchronous at Stage 0/1; ASYNC at Stage 2; no gate | bytes written equal bytes requested regardless of short writes or signals; test: 1 MiB through a pipe with a slow reader gives an identical `sha256` |
| 20 | [`std-iterators-and-algorithms-library.md`](../../std/core/std-iterators-and-algorithms-library.md) (`$std::iter`, `$std::algorithms`) | 2: lazy adaptors need closures and generics | none: explicit `$while (i < len)` index loops | fused adaptor chains compile to one counted loop (`inc`/`cmp`/`jb`) with register-resident indices; numeric scans with `vpaddq` prefix steps; execution policy `par` splits ranges over the `$tc` pool | COMPUTE; `par` fan-out ASYNC; no gate | float reductions keep a fixed association order unless `$fast_math` is set, so results are identical across SIMD widths; test: sum/scan golden on 1 and N workers |
| 21 | [`std-mem-library.md`](../../std/core/std-mem-library.md) (`$std::mem`) | 1: the bump arena is the first allocation Stage 0 performs (master 3.1) | exact: `vt_arena_init` (`mmap` 9, `PROT_READ|PROT_WRITE` 3, `MAP_PRIVATE|MAP_ANONYMOUS` 0x22, never executable), `vt_arena_alloc` (`add`, `jc`, `not`/`and` align, bound check, `-12` = ENOMEM, `-22` = bad alignment), `vt_arena_mark`, `vt_arena_rewind`, `vt_arena_used`; 17 MiB layout 4+2+8+1+2 MiB | `rep movsb` copies tuned by ERMS (CPUID.7.0:EBX[9]) and fast-short-rep-mov FSRM (CPUID.7.0:EDX[4]); `memmove` backward copy with `std`/`cld`; slab, pool, buddy, TLSF allocators; `MAP_HUGETLB` 0x40000, `madvise` 28, `munmap` 11, `mprotect` 10; non-temporal `movnti` + `sfence` above L3/2; `clflushopt`/`clwb` (EBX[23]/[24]); shared arena cursor by `lock xadd` | seed-synchronous at Stage 0/1; Stage 2 fast path COMPUTE (3-5 instructions); tier migration ASYNC; the page-table commit of `vmem.pin`/`vmem.unpin` is the only SYNC-GATE (compilation-engine, O(1)) | arena addresses never reach the output (offsets are computed from section sizes, master 3.1), so ASLR cannot change bytes; fresh pages are zero; test: run Stage 0 with ASLR on and off, `cmp` outputs; multi-thread form: lock-free CAS bump allocator 5.20, executed under a 4-thread byte-level audit in 6.18 (no overlap, no corruption, no misalignment; negative control without `lock` fails), rules in `std-mem-library.md` 3.1.1 |
| 22 | [`std-memory-ops-and-casting-library.md`](../../std/core/std-memory-ops-and-casting-library.md) (`$std::memops`) | 0 for the intrinsics `load_u8`/`store_u8`/`load_i64`/`store_i64`/`addr_of`; 2 for the checked library | one instruction each, no bounds check: `movzx eax, byte ptr [..]`, `mov byte ptr [..], dl`, `mov rax, qword ptr [..]`, `mov qword ptr [..], rcx`, `lea rax, [rbp-k]`; encodings in 1-seed-contract.md | `bit_cast` = same register or `movq xmm, r64`; bit ops `popcnt` (CPUID.1:ECX[23]), `lzcnt` (0x80000001:ECX[5]), `tzcnt`/`andn` (BMI1), `pdep`/`pext`/`rorx` (BMI2), `bswap`, `rol`/`ror`; secure zero = `rep stosb` plus a compiler barrier; protection keys `wrpkru` (CPUID.7.0:ECX[3] PKU, ECX[4] OSPKE) | COMPUTE; no gate | every cast is defined (no undefined behaviour); test: bit-cast round trip and rotate/popcount known answers on every gated path vs scalar reference |
| 23 | [`std-memory-resources-library.md`](../../std/core/std-memory-resources-library.md) (`$std::memory`) | 2: polymorphic resources and smart pointers; Stage 1 needs only the bump arena | the same `vt_arena_*` routines (monotonic arena, no free) | resource = vtable pointer + state, `call [rax + 8*k]`; thread-local bump pointer addressed `mov rax, fs:[off]` with `FS` set by `arch_prctl` 158; refcount `lock xadd [m], -1` (release) and acquire fence by TSO; `atomic<shared_ptr>` by `lock cmpxchg16b` (CPUID.1:ECX[13]) | COMPUTE (wait-free atomics); no gate | allocation addresses are not observable in output; test: stack-backed arena with deterministic spill trap (spec 8.1) gives identical results across runs |
| 24 | [`std-profiler-library.md`](../../std/core/std-profiler-library.md) (`$std::profiler`) | 2: instrumentation is never part of the bootstrap chain (Strict Determinism Law) | `vt_rdtsc` (cycle counter only; unused by Stage 0/1) | `lfence; rdtsc` or `rdtscp` (0x80000001:EDX[27]) for ordered reads; invariant-TSC check 0x80000007:EDX[8]; PMU via `perf_event_open` 298 and user `rdpmc` when `CR4.PCE` is enabled by the kernel; sampling thread ASYNC | COMPUTE counters; sampler ASYNC; no gate | profiler calls compile to nothing in the bootstrap profile; test: a build with profiler imports must give the same `sha256` as one without |
| 25 | [`std-regex-library.md`](../../std/core/std-regex-library.md) (`$std::regex`, `$std::re`) | 2: needs the DFA compiler and generics; the seed hard-codes character comparisons | none: hand-written `$if` byte compares | table-driven DFA walk (`movzx`, indexed `mov` of the next state); literal prefilter: AVX-512BW `vpcmpeqb k` (EBX[30]) 64 bytes, AVX2 `vpcmpeqb` + `vpmovmskb` (EBX[5]) 32, SSE2 `pcmpeqb` + `pmovmskb` 16; candidate offset by `tzcnt`/`bsf`; linear time, no backtracking | COMPUTE; chunked stream matching ASYNC; no gate | all ISA paths return identical spans (differential test, spec ISA-selection note); DFA tables are emitted in canonical state order; rule conformance per `regex-rules.md` |
| 26 | [`std-routines-library.md`](../../std/core/std-routines-library.md) (`$std::routines`) | 2: multi-scale routines need the scheduler and `$tc`; the seed is a synchronous call stack | none: synchronous call stack only | stackful switch: push `rbx,rbp,r12-r15`, `mov [rdi], rsp`, `mov rsp, [rsi]`, pop, `ret`; work-stealing deque (Chase-Lev) with `lock cmpxchg` and `mfence` on the steal path; `$pico_routine` lanes = AVX-512 opmask `k0-k7` (CPUID.7.0:EBX[16], XCR0 bits 5-7); CET shadow stack needs `rdsspq`/`incsspq` fix-ups | ASYNC; scheduler commits are SYNC-GATE only as one `lock cmpxchg` (O(1)); no other gate | scheduling order must not affect output bytes; test: run a pipeline on 1 and N workers, equal `sha256`; context-switch round-trip test preserves callee-saved registers |
| 27 | [`std-serialization-and-marshal-library.md`](../../std/core/std-serialization-and-marshal-library.md) (`$std::serialize`, `$std::marshal`) | 2: versioned containers need schema and hash rows | none: raw little-endian field writes to a `$buf` with `store_i64` | 64-byte aligned container header (`.balign 64` data, `mov` of u64 fields); big-endian fields by `bswap`/`movbe`; source digest field is SHA-256 from the hash row; file I/O ASYNC | COMPUTE codec; file I/O ASYNC; no gate | `.vobj`, `.vmar`, `.vzbuf` bytes are deterministic (no timestamp or pointer in the payload); test: serialize, deserialize, serialize again gives identical bytes; seal check `ERR_BOOT_016` on corruption |
| 28 | [`std-stl-containers-library.md`](../../std/core/std-stl-containers-library.md) (`$std::stl`) | 2: STL-parity containers need allocators and generics | none: fixed-size slices over static `.bss` `$buf` | `Vector` growth by `mmap` 9 / `mremap` 25 with 64-byte cache-line alignment; element addressing `lea rax, [rbx + rcx*8]`; unordered containers use the hash rows; `StaticArray[T,N]` is a pure compile-time size | COMPUTE; no gate | ordered containers iterate in key order; unordered ones only with a stable hasher; test: iteration golden under Stage 2 and Stage 3 |
| 29 | [`std-streams-library.md`](../../std/core/std-streams-library.md) (`$std::streams`) | 2: reactive streams are Language-1; the seed uses blocking fd loops | none: the blocking loops of `vt_io_read_all` / `vt_io_write_all` | SPSC ring buffer with plain `mov` plus a compiler barrier (TSO), MPMC ring with `lock xadd` on head/tail; backpressure by futex 202; `fmtflags` bit tests with `bt`/`test` | ASYNC with backpressure; no gate | stream byte order is the write order; test: producer/consumer 1 GiB round trip `sha256` equal under 1 and N threads |
| 30 | [`std-strings-and-format-library.md`](../../std/core/std-strings-and-format-library.md) (`$std::strings`, `$std::format`) | 1: raw ASCII byte slices are how Stage 0/1 handle identifiers and literals | exact: slice = (`ptr`, `len`); `vt_strlen` (`repne scasb`), `vt_slice_eq` (`repe cmpsb`), `vt_slice_find_byte`, `vt_mem_copy` (`rep movsb`), `vt_mem_move` (backward `std` copy), `vt_mem_set` (`rep stosb`), `vt_utoa`, `vt_parse_u64` (`-22` syntax, `-75` overflow, both `ERR_STR_004`); the printf-family seed engine is `vt_dprintf` (5.12): four variadic registers spilled, stack arguments from `[rbp + 16]`, `movsxd` for `%d`, `div` by 10 or 16 for digits | strlen/search by SSE2 `pcmpeqb` + `pmovmskb` + `bsf`, AVX2/AVX-512BW wider; UTF-8 boundary check by SSSE3 `pshufb`; `charconv` integer-to-text with `mul`/`div` by constants (`imul` with magic, `shr`); float formatting via integer algorithms only (no x87) | seed-synchronous at Stage 0/1; COMPUTE at Stage 2; no gate | text output is locale-free and identical on every ISA path; test: parse/format round trip over the whole `uint64` boundary set plus the `hello` slice KATs |
| 31 | [`std-sync-library.md`](../../std/core/std-sync-library.md) (`$std::sync`) | 2: Stage 0/1 are single-threaded, so synchronization is a no-op | none: no-op synchronization; reference atomics `vt_atomic_cas64`, `vt_atomic_fetch_add64`, `vt_atomic_swap64`, `vt_atomic_cas128`, `vt_spin_pause`, `vt_futex_wait`, `vt_futex_wake` in the sync snippet below | ISA table of spec 2.3: load/store plain `mov`; SeqCst store `xchg`; `fetch_add` `lock xadd`; compare-exchange `lock cmpxchg`; 128-bit `lock cmpxchg16b` (CPUID.1:ECX[13]); `fence(SeqCst)` `mfence`; spin hint `pause` (F3 90); timed waits `tpause`/`umwait` (CPUID.7.0:ECX[5] WAITPKG); parking via futex 202 | SYNC-GATE: the single locked RMW that commits a state change, O(1); everything else (waits, parks) ASYNC | litmus tests (SB, MP, IRIW) under TSO; no output may depend on interleaving; `AtomicU128` alignment 16 B enforced; the SB litmus with a plain `mov` store was observed to produce `r0 = r1 = 0` (208 to 2695 per 2,000,000 rounds) and never with `xchg` or `mfence` (6.19): the SeqCst-store lowering is verified, contract in `std-sync-library.md` 2.8 |
| 32 | [`std-time-library.md`](../../std/core/std-time-library.md) (`$std::time`) | 2: Stages 1-3 embed no time (Strict Determinism Law, master 15.4 rule 3) | none: zero timestamps; `vt_rdtsc`, `vt_rdtsc_ordered`, `vt_clock_monotonic_ns` exist only as first-use primitives | `rdtsc` (not serialising), `lfence; rdtsc`, `rdtscp`; TSC frequency from CPUID.15H, else calibrated; invariant TSC 0x80000007:EDX[8]; `clock_gettime` 228 (`CLOCK_MONOTONIC` 1) or the vDSO; `clock_nanosleep` 230; timers ASYNC on the `$tc` timer wheel; calendar math integer-only | COMPUTE reads; sleeps ASYNC; no gate | no time value reaches any emitted byte; test: diff of Stage 2 and Stage 3 outputs plus `strings`-level scan for epoch values |
| 33 | [`std-utilities-library.md`](../../std/core/std-utilities-library.md) (`$std::util`) | 1: scalar helpers are used by the Stage 1 compiler source | exact: `vt_util_min_i64`, `vt_util_max_i64`, `vt_util_clamp_i64` (`cmovcc`; `-22` for lo > hi = `ERR_UTIL_CLAMP_BOUNDS`), `vt_util_swap_i64`, `vt_util_align_up`, `vt_util_popcnt64_swar`, `vt_util_popcnt64_hw`, `vt_cpu_has_popcnt` (CPUID.1:ECX[23]) | `Optional[T]`/`Result` as (tag, value) in `rax:rdx`; `Variant` tag byte + payload; `Pair` swap family; `min`/`max` `cmovcc`; bit counts `popcnt`/`lzcnt` (0x80000001:ECX[5]); source-location constants are immediates | COMPUTE (pure); no gate | identical results for equal inputs on SWAR and `popcnt` paths (test: 2^20 random words plus edge words); clamp with lo > hi reports `ERR_UTIL_CLAMP_BOUNDS` |
| 34 | [`std-file-archive-bundle-library.md`](../../std/file/std-file-archive-bundle-library.md) (`$std:$file:archive`) | 2: needs inflate (compress row), CRC-32 and path rules | none: Stage 0 reads one flat binary file with `vt_fs_read_file` | file view by `openat` 257 + `mmap` 9 (`PROT_READ` 1, `MAP_PRIVATE` 2); CRC-32 `pclmulqdq` folding (CPUID.1:ECX[1]); ZIP64/TAR header fields little-endian `mov`; zip-slip jail compares path components with `repe cmpsb`; bomb fuse counts bytes with `add` + `jc` overflow check | ASYNC (file and decompression jobs); no gate | extraction order is central-directory order; written archives use zero mtime, zero uid/gid and sorted names so the bytes are reproducible; test: pack, unpack, `cmp` trees |
| 35 | [`std-file-csv-tsv-library.md`](../../std/file/std-file-csv-tsv-library.md) (`$std:$file:csv`) | 2: SIMD parser; the seed has only byte-by-byte scanning | none: manual byte loops with `vt_slice_find_byte` for `,` and newline when needed | `pcmpeqb`/`vpcmpeqb` for delimiter, quote and newline masks, `pmovmskb`, quote state by prefix-XOR using `pclmulqdq` against all-ones (CPUID.1:ECX[1]), set-bit walk with `blsr` and `tzcnt` (BMI1); AVX2 (EBX[5]) / AVX-512BW (EBX[30]); exact float parse with `mul` 64x64 to 128 | COMPUTE (parser); file reads ASYNC; no gate | parsed cells are identical on scalar and SIMD paths (differential fuzz); formula-injection neutralization is byte-deterministic |
| 36 | [`std-file-excel-library.md`](../../std/file/std-file-excel-library.md) (`$std:$file:excel`) | 2: XLSX is ZIP + XML; the seed fallback is TSV | none: TSV text through `vt_io_write_all` (tab 0x09, newline 0x0A) | built on the archive, xml-html and compress rows: inflate, XML pull parse, shared-string table; serial-date and number formatting in integer arithmetic; entries written with fixed DOS time/date so workbooks are reproducible | ASYNC (I/O) with COMPUTE parsers; no gate | workbook bytes identical for identical input (fixed ZIP timestamps, sorted parts); Excel hard limits enforced as typed errors; test: write, read, write, `cmp` |
| 37 | [`std-file-external-store-formats-library.md`](../../std/file/std-file-external-store-formats-library.md) (`$std:$file:stores`) | 2: model stores (GGUF, SafeTensors, ONNX, TorchScript) | none: flat binary dump via `vt_fs_write_file` | zero-copy `mmap` 9 with page-aligned offsets (4096 B), header length `mov rax, [rsi]` then bound check `cmp`/`ja`; `madvise` 28; O_DIRECT 0x4000 over `io_uring` 425-427; half-precision convert F16C `vcvtph2ps` (CPUID.1:ECX[29]) and AVX512_BF16 (CPUID.7.1:EAX[5]); dequantize loops AVX2/AVX-512 | ASYNC (map and I/O); COMPUTE (dequantize); no gate | tensor bytes read equal tensor bytes written; container limits (header size, tensor count) are checked before any allocation; test: round trip and `sha256` of mapped views |
| 38 | [`std-file-json-jsonl-library.md`](../../std/file/std-file-json-jsonl-library.md) (`$std:$file:json`) | 2: structural JSON; the seed has none | none: Stage 0 reads only `argv` and options (master 15.4 rule 3), no config parsing | simdjson-style structural index: `vpcmpeqb`, quote mask by `pclmulqdq` (CPUID.1:ECX[1]), `tzcnt`/`blsr` walk (BMI1), UTF-8 validation SSSE3; number parse `mul` + `lzcnt`; AVX2 or AVX-512BW; JSONL record split by newline mask | COMPUTE (parse); file I/O ASYNC; no gate | DOM and event stream identical on every SIMD path; number round trip exact; test: JSONTestSuite style corpus, differential vs scalar |
| 39 | [`std-file-media-formats-library.md`](../../std/file/std-file-media-formats-library.md) (`$std:$file:media`) | 2: container decoders | none: raw RGB/PCM byte dumps | PNG: CRC-32 (PCLMUL) + inflate + Paeth filter with SSE2 `psadbw`/`paddb`; JPEG: integer IDCT with `pmaddwd` (SSE2) or AVX2; WAV: little-endian PCM `mov`; colour conversion `pmulhrsw` (SSSE3, CPUID.1:ECX[9]); MP4 box sizes `bswap` | ASYNC (decode jobs on the worker pool); COMPUTE kernels; no gate | decoders are integer-exact, so output pixels equal the scalar reference on every ISA path; test: conformance images, differential vs scalar |
| 40 | [`std-file-parquet-arrow-library.md`](../../std/file/std-file-parquet-arrow-library.md) (`$std:$file:columnar`) | 2: columnar formats | none: flat TSV tabular fallback | Snappy/Zstd from the compress row; dictionary gather `vpgatherdd` or `vpermd`/`vpshufb` (AVX2, EBX[5]); bit-unpack with BMI2 `pdep`/`pext` (EBX[8]); validity bitmaps counted by `popcnt`; Arrow buffers 64-byte aligned (`.balign 64`) | ASYNC (I/O, decompression); COMPUTE (decode); no gate | decoded columns equal the scalar decoder bit for bit; Arrow IPC bytes are canonical (padding zero); test: round trip plus `sha256` of IPC output |
| 41 | [`std-file-pdf-docx-library.md`](../../std/file/std-file-pdf-docx-library.md) (`$std:$file:office`) | 2: office document parsers | none: plain ASCII text output fallback | Flate inflate via the compress row; xref numbers by `vt_parse_u64`-class parse; content-stream operators by a byte state machine; DOCX = ZIP + XML (archive and xml rows); resource limits enforced with `add`/`jc` checks | ASYNC (I/O, inflate jobs); COMPUTE (text extraction); no gate | extracted text identical across runs; hostile-document limits (object count, depth, bytes) end in typed errors; test: corpus extraction golden |
| 42 | [`std-file-sqlite-hdf5-binary-library.md`](../../std/file/std-file-sqlite-hdf5-binary-library.md) (`$std:$file:binaryfmt`) | 2: SQLite, SafeTensors, NPY/NPZ, HDF5 | none: flat TSV or raw binary record array | B-tree page decode over a mapped file: big-endian varints with `bswap`/`movbe` (CPUID.1:ECX[22]), `bsr`; WAL frame checksum integer add pairs; HDF5 filters (Fletcher-32, deflate, byte shuffle `punpck*`); durability `fsync` 74, `msync` 26, locks `flock` 73 | ASYNC (I/O); COMPUTE (page decode); no gate | database bytes written are identical for identical statements where SQLite is deterministic; page checksums verified before use; test: open/close round trip and `PRAGMA integrity_check` equivalent |
| 43 | [`std-file-text-markdown-library.md`](../../std/file/std-file-text-markdown-library.md) (`$std:$file:textdoc`) | 2: text and CommonMark | none: raw ASCII line reader (`vt_slice_find_byte(..., 10)` over a buffer) | BOM detect `EF BB BF`; newline scan `pcmpeqb`/`vpcmpeqb` + `pmovmskb` + `tzcnt`; line index as an array of offsets; CommonMark block/inline state machines; normalization tables in `.rodata` | COMPUTE; file reads ASYNC; no gate | Markdown to HTML output byte-identical across runs; newline handling lossless; test: CommonMark spec examples golden |
| 44 | [`std-file-xml-html-library.md`](../../std/file/std-file-xml-html-library.md) (`$std:$file:markup`) | 2: XML/HTML5 and SVG | none: scalar tag-stripping loop | delimiter search for `<`, `>`, `&`, quote with `pcmpeqb`/`vpcmpeqb` + mask; pull-parser FSM; external entities and DTD fetches refused (XXE lockout) so no network access exists; expansion limits by `add`/`jc` counters | COMPUTE (parser); file I/O ASYNC; no gate | event stream identical on scalar and SIMD paths; entity expansion bounded; test: XXE and billion-laughs corpus ends in typed errors |
| 45 | [`std-file-yaml-toml-ini-library.md`](../../std/file/std-file-yaml-toml-ini-library.md) (`$std:$file:config`) | 2: YAML 1.2, TOML, INI, dotenv | none: the seed has no configuration files | indentation and delimiter scanning with `pcmpeqb` masks; scalar resolution by exact integer/float parse (`mul` 64x64 to 128); alias expansion limits enforced with counters | COMPUTE (parse); file I/O ASYNC; no gate | key order preserved (insertion order); anchors/aliases bounded; test: YAML test-suite events golden |
| 46 | [`flowchart-rules.md`](../../others/flowchart-rules.md) (`FLW-*` rule book) | 2: consumed by the flowchart library and engine; not code | none | rule validation is table-driven over `.rodata`; layout coordinates are integer fixed point (flowchart row); no hardware feature gate | COMPUTE (validation and layout); no gate | conformance suite output byte-identical across runs; each `FLW-*` id has a pass and a fail fixture; test: suite run under Stage 2 and Stage 3 |
| 47 | [`regex-rules.md`](../../others/regex-rules.md) (regex rule book) | 2: normative semantics for the regex library and engine | none | compiled to DFA tables in `.rodata` (`u16`/`u32` next-state arrays); matching is linear time by construction (no backtracking, so no ReDoS); ISA prefilters as in the regex row (AVX-512BW, AVX2, SSE2 gates) | COMPUTE; no gate | identical DFA bytes and identical spans on every ISA path; conformance corpus per rule id |

# 4. x86-64 facts behind the columns

1. `std-algo-library.md`: Branchless select is `CMOVcc` (SDM Vol. 2A `CMOVcc`); the AVX2/AVX-512 min/max and compress instructions are SDM Vol. 2 entries `VPMINSD`, `VPCOMPRESSD`, `VPERMT2D`; both need the CPUID bit and the matching `XCR0` state bits (arch doc 5.1) or `#UD` follows.
2. `std-clib-library.md`: Argument classification and the `AL` convention are psABI 3.2.3; Win64 shadow space is the Microsoft x64 ABI "stack allocation" rule (arch doc 1.3). Return forms: an 8-byte aggregate such as `div_t` is one INTEGER eightbyte in `rax`, a 16-byte one (`ldiv_t`) is `rax:rdx` (psABI 3.2.3, snippet 5.18). The libc interop rules these blocks back are in the clib document, section 13: futex mutex 5.15 (13.5), register save and context switch 5.16 (13.4), `brk`/`mmap` 5.17 (13.3), per-OS transition tables 5.19 (13.7).
3. `std-collections-abc-library.md`: Indirect call through memory is SDM Vol. 2A `CALL` (FF /2); `endbr64` is SDM Vol. 2A `ENDBR64` (CET; verify the CET chapter number against SDM Vol. 1).
4. `std-collections-library.md`: Group compare is `PCMPEQB`/`PMOVMSKB`/`BSF`/`TZCNT` (SDM Vol. 2); `TZCNT` falls back to `BSF` encoding semantics on non-BMI1 parts, so the gate matters for the zero-input case (verify against SDM Vol. 2B `TZCNT`).
5. `std-compress-library.md`: `PCLMULQDQ` is SDM Vol. 2B (carry-less multiply); `CRC32` is SDM Vol. 2A and computes CRC-32C (Castagnoli) only, not IEEE CRC-32, which is why IEEE needs the folding path.
6. `std-concepts-and-traits-library.md`: Aggregate classification is psABI 3.2.3; no SDM content (pure compile-time).
7. `std-concurrency-library.md`: the mutex fast and slow paths are `lock cmpxchg` and `futex` 202 with `FUTEX_WAIT_PRIVATE` 128 / `FUTEX_WAKE_PRIVATE` 129 (snippet 5.15); `LOCK`-prefixed instructions are full barriers (SDM Vol. 3A 8.2.2); `CMPXCHG16B` needs a 16-byte-aligned operand or `#GP` (SDM Vol. 2A).
8. `std-decorators-library.md`: `CALL rel32` is SDM Vol. 2A `CALL` (E8 cd); no hardware gate.
9. `std-encoding-library.md`: SIMD paths are SDM Vol. 2 entries `VPSHUFB`, `VPMADDUBSW`, `VPERMB`, `VPMULTISHIFTQB`, `PSHUFB`; `MOVBE` is SDM Vol. 2A and is CPUID-gated (verify bit against SDM Vol. 2A CPUID table).
10. `std-errors-and-exceptions-library.md`: The `-4095` bound and `syscall` clobbers are in arch doc 2.1.1 (Linux `entry_64.S`); `UD2` is SDM Vol. 2B `UD`; CFI encodings are the DWARF/psABI 4.1 call-frame instructions.
11. `std-exceptions-library.md`: `#DE` is SDM Vol. 3A 6.15 (divide error) and `IDIV` is Vol. 2A; stack-overflow recovery needs `sigaltstack` because the faulting stack is unusable.
12. `std-flowchart-library.md`: `IDIV`/`CQO` are SDM Vol. 2A; `POPCNT` is Vol. 2B with the CPUID bit above.
13. `std-fs-library.md`: `O_CLOEXEC` 0x80000 and the `0x241` flag set are the Linux generic values; `SYSCALL` clobbers `rcx`/`r11` (SDM Vol. 2B `SYSCALL`); syscall numbers are the Linux x86-64 table (unified numbers 425-427 for later calls).
14. `std-functional-dataclasses-library.md`: Indirect call and `repe cmpsb` are SDM Vol. 2A entries `CALL` and `CMPS`; no CPUID gate.
15. `std-future-typing-annotations-library.md`: No SDM content; addressing forms are SDM Vol. 2A ModR/M (arch doc 2.2.1).
16. `std-generics-and-templates-library.md`: No SDM content; call forms as in the collections-abc row.
17. `std-hash-library.md`: `SHA256RNDS2` encodes as 0F 38 CB, `SHA256MSG1` 0F 38 CC, `SHA256MSG2` 0F 38 CD (confirmed by the assembler/disassembler round trip here); `ROR` and `LEA` are baseline; FNV `imul r64, r64` is SDM Vol. 2A `IMUL`.
18. `std-hooks-library.md`: Cross-modifying code rules are SDM Vol. 3A 8.1.3 (arch doc 6 cites the same section); `int3` is `CC`; exact patch sequence is flagged "verify against SDM Vol. 3A 8.1.3".
19. `std-io-library.md`: Short reads and writes are legal (man 2 read, 2 write); `EINTR` is -4 (Linux). The variadic rules behind `vt_dprintf` are psABI 3.5.7 (register save area, overflow area, `AL` upper bound) and, for the Windows comparison, the Microsoft x64 "varargs" rule that floats are mirrored into the integer registers (arch doc 1.3); the Linux numbers 0/1/3/9/231/257 were compared with `asm/unistd_64.h` on the host.
20. `std-iterators-and-algorithms-library.md`: Loop forms are baseline; vector forms are SDM Vol. 2 entries with the AVX2 gate (CPUID.7.0:EBX[5]).
21. `std-mem-library.md`: the raw `brk` call returns the new break and never `-errno` (snippet 5.17); `MOV` family and `REP MOVSB` semantics are SDM Vol. 2B `MOVS`; ERMS/FSRM are SDM Vol. 1 (fast string operation) with CPUID bits to verify against SDM Vol. 2A; `-4095` error range as in arch doc 2.1.
22. `std-memory-ops-and-casting-library.md`: `LZCNT` and `TZCNT` encode as F3-prefixed `BSR`/`BSF` and run as `BSR`/`BSF` on non-supporting CPUs, hence the gate (SDM Vol. 2A `LZCNT`); PKU bits flagged verify against SDM Vol. 2A CPUID table.
23. `std-memory-resources-library.md`: `FS`-relative addressing is SDM Vol. 2A segment-override prefix 64H in 64-bit mode; TLS base set via `arch_prctl` (arch doc 2.1.1).
24. `std-profiler-library.md`: `RDTSC`/`RDTSCP`/`RDPMC` are SDM Vol. 2B; architectural perfmon enumeration is CPUID leaf 0AH (verify against SDM Vol. 2A CPUID leaf 0AH and the Vol. 3B performance-monitoring chapters).
25. `std-regex-library.md`: Compare/mask forms are SDM Vol. 2 `PCMPEQB`, `PMOVMSKB`, `VPCMPEQB`; opmask result registers are `k0-k7` (arch doc 5.1).
26. `std-routines-library.md`: the stackful switch is `vt_ctx_switch` (snippet 5.16); Callee-saved set is psABI 3.2.1; shadow-stack instructions are flagged verify against SDM Vol. 2 and Vol. 1 CET chapter.
27. `std-serialization-and-marshal-library.md`: x86-64 is little-endian (SDM Vol. 1, data types and byte order), so LE fields are plain `mov`; `BSWAP` is SDM Vol. 2A.
28. `std-stl-containers-library.md`: Scaled-index addressing is SDM Vol. 2A ModR/M + SIB; cache-line size 64 B on x86-64 (std-sync 1.2).
29. `std-streams-library.md`: TSO guarantees store-store and load-load order (SDM Vol. 3A 8.2.2), so SPSC needs no fence; MPMC uses `LOCK XADD` (Vol. 2A `XADD`).
30. `std-strings-and-format-library.md`: `MOVSXD` (SDM Vol. 2A `MOVSXD`) sign-extends the low 32 bits for an unprefixed `%d`; `REPNE SCASB`, `REPE CMPSB`, `REP STOSB` are SDM Vol. 2B string instructions with `DF` clear (psABI 3.2.1); `DIV r64` can raise `#DE` for quotient overflow, impossible here because `rdx` is cleared.
31. `std-sync-library.md`: `LOCK CMPXCHG`, `XADD`, `XCHG`, `MFENCE`, `PAUSE` are SDM Vol. 2; ordering is SDM Vol. 3A 8.2; `TPAUSE`/`UMWAIT` need the WAITPKG bit (verify against SDM Vol. 2A CPUID table).
32. `std-time-library.md`: `RDTSC` cost and ordering are SDM Vol. 2B `RDTSC`/`RDTSCP` and Vol. 3B (TSC chapter); CPUID leaf 15H and 80000007H per SDM Vol. 2A.
33. `std-utilities-library.md`: `CMOVcc` is SDM Vol. 2A; `POPCNT` is SDM Vol. 2B and needs CPUID.1:ECX[23].
34. `std-file-archive-bundle-library.md`: `MMAP` flag values are Linux x86-64 (`PROT_READ` 1, `MAP_PRIVATE` 2); `PCLMULQDQ` as in the compress row.
35. `std-file-csv-tsv-library.md`: `PCLMULQDQ` with an all-ones operand yields the running XOR of the quote mask (carry-less multiply identity); `BLSR`/`TZCNT` are SDM Vol. 2A with BMI1.
36. `std-file-excel-library.md`: No SDM content beyond the rows it composes.
37. `std-file-external-store-formats-library.md`: F16C bit and BF16 leaf are flagged verify against SDM Vol. 2A CPUID table; mapping flags are Linux.
38. `std-file-json-jsonl-library.md`: As the csv row; `LZCNT` is gated by CPUID.80000001H:ECX[5].
39. `std-file-media-formats-library.md`: `PMADDWD`, `PSADBW`, `PMULHRSW` are SDM Vol. 2; hardware video engines are not x86 features.
40. `std-file-parquet-arrow-library.md`: `PDEP`/`PEXT` are SDM Vol. 2B (BMI2); both are slow on some AMD parts, which affects speed only, not results.
41. `std-file-pdf-docx-library.md`: No SDM content beyond the rows it composes.
42. `std-file-sqlite-hdf5-binary-library.md`: `BSWAP`/`MOVBE` as in the encoding row; syscall numbers are Linux x86-64.
43. `std-file-text-markdown-library.md`: Mask scan as in the regex row.
44. `std-file-xml-html-library.md`: As the regex row for mask scans.
45. `std-file-yaml-toml-ini-library.md`: As the csv row.
46. `flowchart-rules.md`: No SDM content; integer arithmetic only.
47. `regex-rules.md`: As the regex row.

Common to every row: `syscall` is legal only in 64-bit mode with `EFER.SCE = 1` and clobbers `rcx` and `r11` (SDM Vol. 2B `SYSCALL`); x86-64 is TSO (SDM Vol. 3A 8.2), so plain `mov` is acquire/release and only `SeqCst` stores and fences emit instructions (arch doc 6); a SIMD or BMI path needs both its CPUID bit and, for `ymm`/`zmm` state, the `XCR0` bits (arch doc 5.1), otherwise `#UD` follows.

# 5. Exact seed snippets

Each fence below is a complete assembly unit (`.text` plus data), validated with `as --64`. Offsets and constants are exactly those the table cites.

## 5.1 Errors: `-errno` classification, `Errc` code, `ERR_BOOT_0nn` line (rows 10, 4)

`vt_err_errc_code(-2)` returns `13002` (`Errc::NoSuchFileOrDirectory`, errors spec 5.1 / exceptions spec 4.1). `vt_err_die` ends with `exit_group` 231 and status 1, the CLI exit class of arch doc 2.1.

```asm
# Seed errors subset: a result is an int64; a value in [-4095,-1] is -errno (Linux ABI).
.text
# rdi = raw value -> eax = 1 when rdi is in [-4095,-1], else 0
vt_err_is_err:
    lea   rax, [rdi + 4095]
    cmp   rax, 4094
    setbe al
    movzx eax, al
    ret

# rdi = -errno -> rax = errno (positive), 0 when rdi is not an error value
vt_err_errno:
    call  vt_err_is_err
    test  eax, eax
    jz    .Lnot_err
    mov   rax, rdi
    neg   rax
    ret
.Lnot_err:
    xor   eax, eax
    ret

# rdi = -errno -> rax = registry code E(13000 + errno) of the shared Errc band, 0 when not an error
vt_err_errc_code:
    call  vt_err_errno
    test  rax, rax
    jz    .Lerrc_done
    add   rax, 13000
.Lerrc_done:
    ret

# edi = n (1..16), rsi = message ptr, rdx = message length (capped to 112)
# writes "[ERR_BOOT_0nn] message\n" to fd 2, retrying -EINTR and short writes
vt_err_boot_line:
    push  rbp
    mov   rbp, rsp
    sub   rsp, 160
    cmp   rdx, 112
    jbe   .Llen_ok
    mov   edx, 112
.Llen_ok:
    mov   r10d, edi
    mov   r9, rsi
    mov   r11, rdx
    mov   rdi, rsp
    lea   rsi, [rip + vt_err_prefix]
    mov   ecx, 11
    rep movsb
    mov   eax, r10d
    xor   edx, edx
    mov   ecx, 10
    div   ecx
    add   al, '0'
    add   dl, '0'
    mov   byte ptr [rdi], al
    mov   byte ptr [rdi + 1], dl
    mov   word ptr [rdi + 2], 0x205D
    add   rdi, 4
    mov   rsi, r9
    mov   rcx, r11
    rep movsb
    mov   byte ptr [rdi], 10
    inc   rdi
    mov   rsi, rsp
    mov   rdx, rdi
    sub   rdx, rsi
.Lwrite:
    test  rdx, rdx
    jz    .Lwritten
    mov   edi, 2
    mov   eax, 1
    syscall
    cmp   rax, -4
    je    .Lwrite
    cmp   rax, -4095
    jae   .Lwritten
    add   rsi, rax
    sub   rdx, rax
    jmp   .Lwrite
.Lwritten:
    leave
    ret

# same arguments as vt_err_boot_line; never returns; exit status 1 (cli exit class 1)
vt_err_die:
    call  vt_err_boot_line
    mov   edi, 1
    mov   eax, 231
    syscall

.section .rodata
vt_err_prefix:
    .ascii "[ERR_BOOT_0"
```

## 5.2 Mem: bump arena (row 21)

Stage 0 calls `vt_arena_init` once with `0x1100000` (17 MiB) and carves the five regions of master 3.1 by constant offsets; `-12` is `ERR_MEM_ALLOCATOR_OUT_OF_MEMORY`, `-22` is `ERR_MEM_INVALID_ALIGNMENT` / `ERR_MEM_INVALID_STACK_MARKER`. The mapping is never executable (W^X-safe).

```asm
# Bump arena: monotonic cursor over one anonymous private mapping (never PROT_EXEC).
.text
# rdi = length in bytes -> rax = base address, or -errno (arena state is set only on success)
vt_arena_init:
    mov   rsi, rdi
    xor   edi, edi
    mov   edx, 3
    mov   r10d, 0x22
    mov   r8, -1
    xor   r9d, r9d
    mov   eax, 9
    syscall
    cmp   rax, -4095
    jae   .Linit_fail
    mov   qword ptr [rip + vt_arena_base], rax
    mov   qword ptr [rip + vt_arena_cur], rax
    add   rsi, rax
    mov   qword ptr [rip + vt_arena_end], rsi
.Linit_fail:
    ret

# rdi = size, rsi = alignment (power of two, > 0) -> rax = pointer, -12 (ENOMEM) when exhausted or on overflow, -22 (EINVAL) for a bad alignment
vt_arena_alloc:
    test  rsi, rsi
    jz    .Lbad_align
    lea   rcx, [rsi - 1]
    test  rcx, rsi
    jnz   .Lbad_align
    mov   rax, qword ptr [rip + vt_arena_cur]
    add   rax, rcx
    jc    .Loom
    not   rcx
    and   rax, rcx
    mov   rdx, rax
    add   rdx, rdi
    jc    .Loom
    cmp   rdx, qword ptr [rip + vt_arena_end]
    ja    .Loom
    mov   qword ptr [rip + vt_arena_cur], rdx
    ret
.Loom:
    mov   rax, -12
    ret
.Lbad_align:
    mov   rax, -22
    ret

# -> rax = current cursor (a mark for vt_arena_rewind)
vt_arena_mark:
    mov   rax, qword ptr [rip + vt_arena_cur]
    ret

# rdi = mark from vt_arena_mark -> rax = 0, or -22 (EINVAL) when the mark lies outside [base, cur]
vt_arena_rewind:
    cmp   rdi, qword ptr [rip + vt_arena_base]
    jb    .Lbad_mark
    cmp   rdi, qword ptr [rip + vt_arena_cur]
    ja    .Lbad_mark
    mov   qword ptr [rip + vt_arena_cur], rdi
    xor   eax, eax
    ret
.Lbad_mark:
    mov   rax, -22
    ret

# -> rax = bytes in use
vt_arena_used:
    mov   rax, qword ptr [rip + vt_arena_cur]
    sub   rax, qword ptr [rip + vt_arena_base]
    ret

.bss
.balign 8
vt_arena_base: .skip 8
vt_arena_cur:  .skip 8
vt_arena_end:  .skip 8
```

## 5.3 Strings: slices, copy, decimal, hex (rows 30, 9)

`vt_parse_u64` reports `-22` (empty or non-digit) and `-75` (EOVERFLOW), both surfaced as `ERR_STR_004`; `mul r9` sets `OF`/`CF` when the 128-bit product needs `rdx`, which is the overflow test.

```asm
# Seed strings: a string is (ptr, len); there is no terminator contract and no UTF-8 logic in Stage 0/1.
.text
# rdi = NUL-terminated ptr -> rax = length
vt_strlen:
    xor   eax, eax
    mov   rcx, -1
    repne scasb
    not   rcx
    lea   rax, [rcx - 1]
    ret

# rdi = a, rsi = len a, rdx = b, rcx = len b -> eax = 1 when equal, else 0
vt_slice_eq:
    cmp   rsi, rcx
    jne   .Lne
    mov   rax, rsi
    mov   rsi, rdx
    mov   rcx, rax
    xor   eax, eax
    repe cmpsb
    jne   .Lne
    mov   eax, 1
    ret
.Lne:
    xor   eax, eax
    ret

# rdi = ptr, rsi = len, edx = byte -> rax = first index of byte, or -1
vt_slice_find_byte:
    xor   eax, eax
.Lscan:
    cmp   rax, rsi
    jae   .Lnone
    cmp   byte ptr [rdi + rax], dl
    je    .Lfound
    inc   rax
    jmp   .Lscan
.Lnone:
    mov   rax, -1
.Lfound:
    ret

# rdi = dst, rsi = src, rdx = n (regions must not overlap) -> rax = dst
vt_mem_copy:
    mov   rax, rdi
    mov   rcx, rdx
    rep movsb
    ret

# rdi = dst, rsi = src, rdx = n (overlap allowed) -> rax = dst; DF is cleared again before return
vt_mem_move:
    mov   rax, rdi
    mov   rcx, rdx
    cmp   rdi, rsi
    jbe   .Lfwd
    lea   r8, [rsi + rdx]
    cmp   rdi, r8
    jae   .Lfwd
    lea   rdi, [rdi + rdx - 1]
    lea   rsi, [rsi + rdx - 1]
    std
    rep movsb
    cld
    ret
.Lfwd:
    rep movsb
    ret

# rdi = dst, esi = byte, rdx = n -> rax = dst
vt_mem_set:
    mov   r8, rdi
    mov   eax, esi
    mov   rcx, rdx
    rep stosb
    mov   rax, r8
    ret

# rdi = value (unsigned), rsi = out buffer (>= 20 bytes) -> rax = digit count (decimal, no sign, no NUL)
vt_utoa:
    sub   rsp, 24
    lea   r8, [rsp + 24]
    mov   rax, rdi
    mov   ecx, 10
.Ldigit:
    xor   edx, edx
    div   rcx
    add   dl, '0'
    dec   r8
    mov   byte ptr [r8], dl
    test  rax, rax
    jnz   .Ldigit
    lea   rcx, [rsp + 24]
    sub   rcx, r8
    mov   rax, rcx
    mov   rdi, rsi
    mov   rsi, r8
    rep movsb
    add   rsp, 24
    ret

# rdi = ptr, rsi = len -> rax = value, rdx = 0 ok / -22 (EINVAL: empty or non-digit) / -75 (EOVERFLOW: > 2^64-1)
vt_parse_u64:
    xor   eax, eax
    test  rsi, rsi
    jz    .Lsyntax
    xor   ecx, ecx
.Lnext:
    movzx r8d, byte ptr [rdi + rcx]
    sub   r8d, '0'
    cmp   r8d, 9
    ja    .Lsyntax
    mov   r9, 10
    mul   r9
    jo    .Loverflow
    add   rax, r8
    jc    .Loverflow
    inc   rcx
    cmp   rcx, rsi
    jb    .Lnext
    xor   edx, edx
    ret
.Lsyntax:
    xor   eax, eax
    mov   rdx, -22
    ret
.Loverflow:
    xor   eax, eax
    mov   rdx, -75
    ret

# rdi = src bytes, rsi = n, rdx = out (2n lowercase hex digits, no NUL) -> rax = 2n
vt_hex_encode:
    lea   r8, [rip + vt_hex_digits]
    xor   ecx, ecx
.Lbyte:
    cmp   rcx, rsi
    jae   .Lhex_done
    movzx eax, byte ptr [rdi + rcx]
    mov   r9d, eax
    shr   eax, 4
    and   r9d, 15
    mov   al, byte ptr [r8 + rax]
    mov   r9b, byte ptr [r8 + r9]
    mov   byte ptr [rdx + rcx*2], al
    mov   byte ptr [rdx + rcx*2 + 1], r9b
    inc   rcx
    jmp   .Lbyte
.Lhex_done:
    lea   rax, [rsi + rsi]
    ret

.section .rodata
vt_hex_digits:
    .ascii "0123456789abcdef"
```

## 5.4 Io: read/write loops with `-EINTR` retry (row 19)

`write` of a non-zero length returning 0 is reported as `-5` (EIO) instead of looping; `vt_io_read_all` returns `-27` (EFBIG) only after a one-byte probe proves input remains past the buffer, which Stage 0 reports as `ERR_BOOT_002` (source over 4 MiB).

```asm
# Seed io: blocking raw read/write loops. Result convention: >= 0 count, or -errno.
.text
# rdi = fd, rsi = ptr, rdx = len -> rax = len (everything written) or -errno
# retries -EINTR (-4); a write that returns 0 for len > 0 is reported as -5 (EIO) so the loop cannot spin
vt_io_write_all:
    mov   r8, rdx
.Lw_loop:
    test  rdx, rdx
    jz    .Lw_done
    mov   eax, 1
    syscall
    cmp   rax, -4
    je    .Lw_loop
    cmp   rax, -4095
    jae   .Lw_ret
    test  rax, rax
    jz    .Lw_eio
    add   rsi, rax
    sub   rdx, rax
    jmp   .Lw_loop
.Lw_done:
    mov   rax, r8
.Lw_ret:
    ret
.Lw_eio:
    mov   rax, -5
    ret

# rdi = fd, rsi = buf, rdx = capacity -> rax = bytes read until EOF, -27 (EFBIG) when more input remains after
# the buffer is full (caller reports ERR_BOOT_002), or -errno; short reads and -EINTR are looped
vt_io_read_all:
    push  rbx
    push  r12
    push  r13
    mov   rbx, rdi
    mov   r12, rsi
    mov   r13, rdx
    xor   r8d, r8d
.Lr_loop:
    mov   rdx, r13
    sub   rdx, r8
    jz    .Lr_probe
    lea   rsi, [r12 + r8]
    mov   rdi, rbx
    xor   eax, eax
    syscall
    cmp   rax, -4
    je    .Lr_loop
    cmp   rax, -4095
    jae   .Lr_ret
    test  rax, rax
    jz    .Lr_eof
    add   r8, rax
    jmp   .Lr_loop
.Lr_eof:
    mov   rax, r8
    jmp   .Lr_ret
.Lr_probe:
    sub   rsp, 16
.Lr_probe_again:
    mov   rdi, rbx
    mov   rsi, rsp
    mov   edx, 1
    xor   eax, eax
    syscall
    cmp   rax, -4
    je    .Lr_probe_again
    add   rsp, 16
    cmp   rax, -4095
    jae   .Lr_ret
    test  rax, rax
    mov   rax, r8
    jz    .Lr_ret
    mov   rax, -27
.Lr_ret:
    pop   r13
    pop   r12
    pop   rbx
    ret
```

## 5.5 Fs: whole-file read, 0755 write, size (row 13)

Output creation is `openat(AT_FDCWD, path, 0x241, 0x1ED)` then `fchmod(fd, 0x1ED)` so the final mode never depends on `umask` (master 15.4 rule 4); `lseek` numbers are 8 with `SEEK_END` 2 and `SEEK_SET` 0.

```asm
# Seed fs: whole-file helpers over openat/read/write/fchmod/close/lseek. No paths are normalised.
.text
# rdi = NUL-terminated path, rsi = buf, rdx = capacity -> rax = bytes read, or -errno (-27 = file larger than capacity)
vt_fs_read_file:
    push  rbx
    push  r12
    push  r13
    push  r14
    mov   r13, rsi
    mov   r14, rdx
    mov   rsi, rdi
    mov   edi, -100
    xor   edx, edx
    xor   r10d, r10d
.Lopen:
    mov   eax, 257
    syscall
    cmp   rax, -4
    je    .Lopen
    cmp   rax, -4095
    jae   .Lout
    mov   rbx, rax
    xor   r12d, r12d
.Lread:
    mov   rdx, r14
    sub   rdx, r12
    jz    .Lprobe
    lea   rsi, [r13 + r12]
    mov   rdi, rbx
    xor   eax, eax
    syscall
    cmp   rax, -4
    je    .Lread
    cmp   rax, -4095
    jae   .Lrerr
    test  rax, rax
    jz    .Lclose
    add   r12, rax
    jmp   .Lread
.Lprobe:
    sub   rsp, 16
.Lprobe_again:
    mov   rdi, rbx
    mov   rsi, rsp
    mov   edx, 1
    xor   eax, eax
    syscall
    cmp   rax, -4
    je    .Lprobe_again
    add   rsp, 16
    cmp   rax, -4095
    jae   .Lrerr
    test  rax, rax
    jz    .Lclose
    mov   r12, -27
    jmp   .Lclose
.Lrerr:
    mov   r12, rax
.Lclose:
    mov   rdi, rbx
    mov   eax, 3
    syscall
    mov   rax, r12
.Lout:
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

# rdi = NUL-terminated path, rsi = ptr, rdx = len -> rax = 0, or -errno
# O_WRONLY|O_CREAT|O_TRUNC (0x241), mode 0755 (0x1ED), then fchmod(fd, 0755) so the mode ignores umask
vt_fs_write_file:
    push  rbx
    push  r12
    push  r13
    push  r14
    mov   r13, rsi
    mov   r14, rdx
    mov   rsi, rdi
    mov   edi, -100
    mov   edx, 0x241
    mov   r10d, 0x1ED
.Lw_open:
    mov   eax, 257
    syscall
    cmp   rax, -4
    je    .Lw_open
    cmp   rax, -4095
    jae   .Lw_out
    mov   rbx, rax
    xor   r12d, r12d
.Lw_loop:
    mov   rdx, r14
    sub   rdx, r12
    jz    .Lw_chmod
    lea   rsi, [r13 + r12]
    mov   rdi, rbx
    mov   eax, 1
    syscall
    cmp   rax, -4
    je    .Lw_loop
    cmp   rax, -4095
    jae   .Lw_err
    test  rax, rax
    jz    .Lw_eio
    add   r12, rax
    jmp   .Lw_loop
.Lw_eio:
    mov   rax, -5
.Lw_err:
    mov   r12, rax
    jmp   .Lw_close
.Lw_chmod:
    mov   rdi, rbx
    mov   esi, 0x1ED
    mov   eax, 91
    syscall
    xor   r12d, r12d
    cmp   rax, -4095
    jb    .Lw_close
    mov   r12, rax
.Lw_close:
    mov   rdi, rbx
    mov   eax, 3
    syscall
    mov   rax, r12
.Lw_out:
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

# rdi = open fd -> rax = file size via lseek(fd,0,SEEK_END) then lseek(fd,0,SEEK_SET), or -errno
vt_fs_file_size:
    mov   r8, rdi
    xor   esi, esi
    mov   edx, 2
    mov   eax, 8
    syscall
    cmp   rax, -4095
    jae   .Lsize_ret
    mov   r9, rax
    mov   rdi, r8
    xor   esi, esi
    xor   edx, edx
    mov   eax, 8
    syscall
    cmp   rax, -4095
    jae   .Lsize_ret
    mov   rax, r9
.Lsize_ret:
    ret
```

## 5.6 Hash: FNV-1a 64/32, symbol slot, self-test (row 17)

Known answers: empty input gives `0xCBF29CE484222325`, `"a"` gives `0xAF63DC4C8601EC8C` (64-bit) and `0xE40C292C` (32-bit). The slot function folds the high 32 bits into the low bits because FNV-1a has weak low-bit avalanche (hash spec 3.4); any fixed function is allowed because symbols are emitted in definition order (master 15.4 rule 2).

```asm
# FNV-1a: h = (h xor byte) * prime, byte at a time. 64-bit: basis 0xCBF29CE484222325, prime 0x100000001B3.
.text
# rdi = ptr, rsi = len -> rax = FNV-1a 64 (clobbers rdx, r8)
vt_fnv1a64:
    mov   rax, 0xCBF29CE484222325
    mov   r8, 0x100000001B3
.Lloop64:
    test  rsi, rsi
    jz    .Ldone64
    movzx edx, byte ptr [rdi]
    xor   rax, rdx
    imul  rax, r8
    inc   rdi
    dec   rsi
    jmp   .Lloop64
.Ldone64:
    ret

# rdi = ptr, rsi = len -> eax = FNV-1a 32 (basis 0x811C9DC5, prime 0x01000193)
vt_fnv1a32:
    mov   eax, 0x811C9DC5
.Lloop32:
    test  rsi, rsi
    jz    .Ldone32
    movzx edx, byte ptr [rdi]
    xor   eax, edx
    imul  eax, eax, 0x01000193
    inc   rdi
    dec   rsi
    jmp   .Lloop32
.Ldone32:
    ret

# rdi = running hash, rsi = ptr, rdx = len -> rax = updated hash (streaming form, same arithmetic)
vt_fnv1a64_update:
    mov   rax, rdi
    mov   r8, 0x100000001B3
.Lloopu:
    test  rdx, rdx
    jz    .Ldoneu
    movzx edi, byte ptr [rsi]
    xor   rax, rdi
    imul  rax, r8
    inc   rsi
    dec   rdx
    jmp   .Lloopu
.Ldoneu:
    ret

# rdi = 64-bit hash -> eax = slot in a 32768-record symbol table (fold the high half in: low bits of FNV are weak)
vt_sym_slot:
    mov   rax, rdi
    shr   rax, 32
    xor   rax, rdi
    and   eax, 0x7FFF
    ret

# known-answer self-test (spec std-hash 3.4 / arch doc 2.2.5) -> eax = 0 pass, 1 = empty-input mismatch, 2 = "a" 64-bit, 3 = "a" 32-bit
vt_fnv_selftest:
    xor   esi, esi
    lea   rdi, [rip + vt_fnv_a]
    call  vt_fnv1a64
    mov   rcx, 0xCBF29CE484222325
    cmp   rax, rcx
    jne   .Lfail1
    lea   rdi, [rip + vt_fnv_a]
    mov   esi, 1
    call  vt_fnv1a64
    mov   rcx, 0xAF63DC4C8601EC8C
    cmp   rax, rcx
    jne   .Lfail2
    lea   rdi, [rip + vt_fnv_a]
    mov   esi, 1
    call  vt_fnv1a32
    cmp   eax, 0xE40C292C
    jne   .Lfail3
    xor   eax, eax
    ret
.Lfail1:
    mov   eax, 1
    ret
.Lfail2:
    mov   eax, 2
    ret
.Lfail3:
    mov   eax, 3
    ret

.section .rodata
vt_fnv_a:
    .ascii "a"
```

## 5.7 Hash: SHA-256 portable (rows 17, 9)

Round: `T1 = h + S1(e) + Ch(e,f,g) + K[t] + W[t]`, `Ch = ((f xor g) and e) xor g` (no `andn` needed), `Maj = ((a or b) and c) or (a and b)`, `e = d + T1` and `a = T1 + T2` by `lea`. The driver pads with `0x80`, zeros and the 64-bit big-endian bit length, one or two tail blocks.

```asm
# SHA-256 (FIPS 180-4), portable baseline x86-64: ror, lea, and/or/xor only (no BMI, no SHA-NI).
# vt_sha256_compress: rdi = state (8 x u32, host order), rsi = 64-byte block. Preserves rbx, rbp, r12-r15.
.text
vt_sha256_compress:
    push  rbx
    push  rbp
    push  r12
    push  r13
    push  r14
    push  r15
    sub   rsp, 256
    xor   ecx, ecx
.Lload:
    mov   eax, dword ptr [rsi + rcx*4]
    bswap eax
    mov   dword ptr [rsp + rcx*4], eax
    inc   ecx
    cmp   ecx, 16
    jb    .Lload
.Lsched:
    mov   eax, dword ptr [rsp + rcx*4 - 8]
    mov   edx, eax
    ror   eax, 17
    mov   r8d, edx
    ror   r8d, 19
    xor   eax, r8d
    shr   edx, 10
    xor   eax, edx
    mov   r9d, dword ptr [rsp + rcx*4 - 60]
    mov   edx, r9d
    ror   r9d, 7
    mov   r8d, edx
    ror   r8d, 18
    xor   r9d, r8d
    shr   edx, 3
    xor   r9d, edx
    add   eax, r9d
    add   eax, dword ptr [rsp + rcx*4 - 28]
    add   eax, dword ptr [rsp + rcx*4 - 64]
    mov   dword ptr [rsp + rcx*4], eax
    inc   ecx
    cmp   ecx, 64
    jb    .Lsched
    mov   r8d, dword ptr [rdi]
    mov   r9d, dword ptr [rdi + 4]
    mov   r10d, dword ptr [rdi + 8]
    mov   r11d, dword ptr [rdi + 12]
    mov   r12d, dword ptr [rdi + 16]
    mov   r13d, dword ptr [rdi + 20]
    mov   r14d, dword ptr [rdi + 24]
    mov   r15d, dword ptr [rdi + 28]
    lea   rsi, [rip + vt_sha256_k]
    xor   ecx, ecx
.Lround:
    mov   eax, r12d
    ror   eax, 6
    mov   edx, r12d
    ror   edx, 11
    xor   eax, edx
    mov   edx, r12d
    ror   edx, 25
    xor   eax, edx
    mov   edx, r13d
    xor   edx, r14d
    and   edx, r12d
    xor   edx, r14d
    add   eax, edx
    add   eax, r15d
    add   eax, dword ptr [rsi + rcx*4]
    add   eax, dword ptr [rsp + rcx*4]
    mov   edx, r8d
    ror   edx, 2
    mov   ebp, r8d
    ror   ebp, 13
    xor   edx, ebp
    mov   ebp, r8d
    ror   ebp, 22
    xor   edx, ebp
    mov   ebp, r8d
    or    ebp, r9d
    and   ebp, r10d
    mov   ebx, r8d
    and   ebx, r9d
    or    ebp, ebx
    add   edx, ebp
    mov   r15d, r14d
    mov   r14d, r13d
    mov   r13d, r12d
    lea   r12d, [r11 + rax]
    mov   r11d, r10d
    mov   r10d, r9d
    mov   r9d, r8d
    lea   r8d, [rax + rdx]
    inc   ecx
    cmp   ecx, 64
    jb    .Lround
    add   dword ptr [rdi], r8d
    add   dword ptr [rdi + 4], r9d
    add   dword ptr [rdi + 8], r10d
    add   dword ptr [rdi + 12], r11d
    add   dword ptr [rdi + 16], r12d
    add   dword ptr [rdi + 20], r13d
    add   dword ptr [rdi + 24], r14d
    add   dword ptr [rdi + 28], r15d
    add   rsp, 256
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbp
    pop   rbx
    ret

# vt_sha256: rdi = message, rsi = length (bytes), rdx = 32-byte output (big-endian digest) -> rax = 0
vt_sha256:
    push  rbx
    push  r12
    push  r13
    push  r14
    sub   rsp, 176
    mov   r12, rdi
    mov   r13, rsi
    mov   r14, rdx
    mov   rdi, rsp
    lea   rsi, [rip + vt_sha256_iv]
    mov   ecx, 32
    rep movsb
    mov   rbx, r13
    shr   rbx, 6
.Lblocks:
    test  rbx, rbx
    jz    .Ltail
    mov   rdi, rsp
    mov   rsi, r12
    call  vt_sha256_compress
    add   r12, 64
    dec   rbx
    jmp   .Lblocks
.Ltail:
    mov   ecx, r13d
    and   ecx, 63
    mov   edx, ecx
    lea   rdi, [rsp + 32]
    mov   rsi, r12
    rep movsb
    mov   byte ptr [rdi], 0x80
    inc   rdi
    mov   ebx, 64
    cmp   edx, 56
    jb    .Lpadlen
    mov   ebx, 128
.Lpadlen:
    lea   rax, [rsp + 32]
    add   rax, rbx
    sub   rax, 8
    mov   rcx, rax
    sub   rcx, rdi
    mov   r8, rax
    xor   eax, eax
    rep stosb
    lea   rdx, [r13*8]
    bswap rdx
    mov   qword ptr [r8], rdx
    mov   rdi, rsp
    lea   rsi, [rsp + 32]
    call  vt_sha256_compress
    cmp   ebx, 128
    jne   .Lemit
    mov   rdi, rsp
    lea   rsi, [rsp + 96]
    call  vt_sha256_compress
.Lemit:
    xor   ecx, ecx
.Lout:
    mov   eax, dword ptr [rsp + rcx*4]
    bswap eax
    mov   dword ptr [r14 + rcx*4], eax
    inc   ecx
    cmp   ecx, 8
    jb    .Lout
    xor   eax, eax
    add   rsp, 176
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    ret

.section .rodata
.balign 16
vt_sha256_k:
    .long 0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5
    .long 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5
    .long 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3
    .long 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174
    .long 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc
    .long 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da
    .long 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7
    .long 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967
    .long 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13
    .long 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85
    .long 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3
    .long 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070
    .long 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5
    .long 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3
    .long 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208
    .long 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
.balign 16
vt_sha256_iv:
    .long 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a
    .long 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
```

## 5.8 Hash: SHA-256 with BMI1/BMI2 and with SHA-NI (row 17)

Gate: CPUID.(EAX=7,ECX=0):EBX[3] (BMI1, `andn`) and EBX[8] (BMI2, `rorx`). `andn edx, r8d, [rsp+24]` is `not(e) and g`, so `Ch = (e and f) xor andn(e,g)`.

```asm
# SHA-256 compress for CPUs with BMI1 + BMI2 (CPUID leaf 7 sub 0, EBX bits 3 and 8): andn, rorx, lea.
# rdi = state (8 x u32), rsi = 64-byte block. The round keeps a..h in a 32-byte stack frame and rotates the names in memory.
.text
vt_sha256_compress_bmi:
    push  rbx
    push  rbp
    push  r12
    push  r13
    sub   rsp, 296
    xor   ecx, ecx
.Lload:
    mov   eax, dword ptr [rsi + rcx*4]
    bswap eax
    mov   dword ptr [rsp + 32 + rcx*4], eax
    inc   ecx
    cmp   ecx, 16
    jb    .Lload
.Lsched:
    mov   eax, dword ptr [rsp + 32 + rcx*4 - 8]
    rorx  edx, eax, 19
    rorx  r8d, eax, 17
    xor   edx, r8d
    shr   eax, 10
    xor   eax, edx
    mov   r9d, dword ptr [rsp + 32 + rcx*4 - 60]
    rorx  edx, r9d, 18
    rorx  r8d, r9d, 7
    xor   edx, r8d
    shr   r9d, 3
    xor   r9d, edx
    add   eax, r9d
    add   eax, dword ptr [rsp + 32 + rcx*4 - 28]
    add   eax, dword ptr [rsp + 32 + rcx*4 - 64]
    mov   dword ptr [rsp + 32 + rcx*4], eax
    inc   ecx
    cmp   ecx, 64
    jb    .Lsched
    mov   rax, qword ptr [rdi]
    mov   qword ptr [rsp], rax
    mov   rax, qword ptr [rdi + 8]
    mov   qword ptr [rsp + 8], rax
    mov   rax, qword ptr [rdi + 16]
    mov   qword ptr [rsp + 16], rax
    mov   rax, qword ptr [rdi + 24]
    mov   qword ptr [rsp + 24], rax
    lea   rbx, [rip + vt_sha256_k]
    xor   ecx, ecx
.Lround:
    mov   r8d, dword ptr [rsp + 16]
    rorx  eax, r8d, 6
    rorx  edx, r8d, 11
    xor   eax, edx
    rorx  edx, r8d, 25
    xor   eax, edx
    andn  edx, r8d, dword ptr [rsp + 24]
    mov   ebp, r8d
    and   ebp, dword ptr [rsp + 20]
    xor   edx, ebp
    add   eax, edx
    add   eax, dword ptr [rsp + 28]
    add   eax, dword ptr [rbx + rcx*4]
    add   eax, dword ptr [rsp + 32 + rcx*4]
    mov   r9d, dword ptr [rsp]
    rorx  edx, r9d, 2
    rorx  ebp, r9d, 13
    xor   edx, ebp
    rorx  ebp, r9d, 22
    xor   edx, ebp
    mov   ebp, dword ptr [rsp + 4]
    mov   r10d, r9d
    or    r10d, ebp
    and   r10d, dword ptr [rsp + 8]
    mov   r11d, r9d
    and   r11d, ebp
    or    r10d, r11d
    add   edx, r10d
    mov   r12d, dword ptr [rsp + 24]
    mov   dword ptr [rsp + 28], r12d
    mov   r12d, dword ptr [rsp + 20]
    mov   dword ptr [rsp + 24], r12d
    mov   dword ptr [rsp + 20], r8d
    mov   r12d, dword ptr [rsp + 12]
    add   r12d, eax
    mov   dword ptr [rsp + 16], r12d
    mov   r12d, dword ptr [rsp + 8]
    mov   dword ptr [rsp + 12], r12d
    mov   dword ptr [rsp + 8], ebp
    mov   dword ptr [rsp + 4], r9d
    lea   r12d, [rax + rdx]
    mov   dword ptr [rsp], r12d
    inc   ecx
    cmp   ecx, 64
    jb    .Lround
    xor   ecx, ecx
.Lfold:
    mov   eax, dword ptr [rsp + rcx*4]
    add   dword ptr [rdi + rcx*4], eax
    inc   ecx
    cmp   ecx, 8
    jb    .Lfold
    add   rsp, 296
    pop   r13
    pop   r12
    pop   rbp
    pop   rbx
    ret

.section .rodata
.balign 16
vt_sha256_k:
    .long 0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5
    .long 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5
    .long 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3
    .long 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174
    .long 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc
    .long 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da
    .long 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7
    .long 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967
    .long 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13
    .long 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85
    .long 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3
    .long 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070
    .long 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5
    .long 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3
    .long 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208
    .long 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
.balign 16
vt_sha256_iv:
    .long 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a
    .long 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
```

## 5.8b SHA-NI compression and CPUID gate

Gate: CPUID.(EAX=7,ECX=0):EBX[29] plus CPUID.1:ECX[9] and ECX[19]; `cpuid` clobbers `ebx`, hence the push/pop. State registers hold `ABEF` and `CDGH` as the instructions require; `xmm0` is the implicit constant+message operand of `sha256rnds2`. Dispatch: call `vt_cpu_has_shani` once, store the choice, use `vt_sha256_compress_shani` or the portable routine; both are bit-identical.

```asm
# SHA-256 block compression with the SHA extensions (sha256rnds2, sha256msg1, sha256msg2).
# Gate: CPUID.(EAX=7,ECX=0):EBX[29] (SHA) and CPUID.1:ECX[9] (SSSE3, pshufb/palignr) and CPUID.1:ECX[19] (SSE4.1, pblendw).
.text
# -> eax = 1 when the SHA-NI path may be used, else 0
vt_cpu_has_shani:
    push  rbx
    xor   eax, eax
    cpuid
    cmp   eax, 7
    jb    .Lno
    mov   eax, 1
    cpuid
    mov   r8d, ecx
    mov   eax, 7
    xor   ecx, ecx
    cpuid
    bt    ebx, 29
    jnc   .Lno
    bt    r8d, 9
    jnc   .Lno
    bt    r8d, 19
    jnc   .Lno
    mov   eax, 1
    pop   rbx
    ret
.Lno:
    xor   eax, eax
    pop   rbx
    ret

# rdi = state (8 x u32, host order a..h), rsi = 64-byte block; xmm0-xmm10 are clobbered (volatile in the SysV ABI)
# xmm1 = ABEF, xmm2 = CDGH, xmm0 = implicit message+constant operand, xmm3/xmm4/xmm5/xmm10 = message words, xmm6 = byte-swap mask
vt_sha256_compress_shani:
    movdqu xmm1, xmmword ptr [rdi]
    movdqu xmm2, xmmword ptr [rdi + 16]
    pshufd xmm1, xmm1, 0xB1
    pshufd xmm2, xmm2, 0x1B
    movdqa xmm7, xmm1
    palignr xmm1, xmm2, 8
    pblendw xmm2, xmm7, 0xF0
    movdqa xmm8, xmm1
    movdqa xmm9, xmm2
    movdqa xmm6, xmmword ptr [rip + vt_sha256_bswap_mask]
    lea   rax, [rip + vt_sha256_k]
    movdqu xmm3, xmmword ptr [rsi + 0]
    pshufb xmm3, xmm6
    movdqa xmm0, xmm3
    paddd xmm0, xmmword ptr [rax + 0]
    sha256rnds2 xmm2, xmm1, xmm0
    pshufd xmm0, xmm0, 0x0E
    sha256rnds2 xmm1, xmm2, xmm0
    movdqu xmm4, xmmword ptr [rsi + 16]
    pshufb xmm4, xmm6
    movdqa xmm0, xmm4
    paddd xmm0, xmmword ptr [rax + 16]
    sha256rnds2 xmm2, xmm1, xmm0
    pshufd xmm0, xmm0, 0x0E
    sha256rnds2 xmm1, xmm2, xmm0
    sha256msg1 xmm3, xmm4
    movdqu xmm5, xmmword ptr [rsi + 32]
    pshufb xmm5, xmm6
    movdqa xmm0, xmm5
    paddd xmm0, xmmword ptr [rax + 32]
    sha256rnds2 xmm2, xmm1, xmm0
    pshufd xmm0, xmm0, 0x0E
    sha256rnds2 xmm1, xmm2, xmm0
    sha256msg1 xmm4, xmm5
    movdqu xmm10, xmmword ptr [rsi + 48]
    pshufb xmm10, xmm6
    movdqa xmm0, xmm10
    paddd xmm0, xmmword ptr [rax + 48]
    sha256rnds2 xmm2, xmm1, xmm0
    movdqa xmm7, xmm10
    palignr xmm7, xmm5, 4
    paddd xmm3, xmm7
    sha256msg2 xmm3, xmm10
    pshufd xmm0, xmm0, 0x0E
    sha256rnds2 xmm1, xmm2, xmm0
    sha256msg1 xmm5, xmm10
    movdqa xmm0, xmm3
    paddd xmm0, xmmword ptr [rax + 64]
    sha256rnds2 xmm2, xmm1, xmm0
    movdqa xmm7, xmm3
    palignr xmm7, xmm10, 4
    paddd xmm4, xmm7
    sha256msg2 xmm4, xmm3
    pshufd xmm0, xmm0, 0x0E
    sha256rnds2 xmm1, xmm2, xmm0
    sha256msg1 xmm10, xmm3
    movdqa xmm0, xmm4
    paddd xmm0, xmmword ptr [rax + 80]
    sha256rnds2 xmm2, xmm1, xmm0
    movdqa xmm7, xmm4
    palignr xmm7, xmm3, 4
    paddd xmm5, xmm7
    sha256msg2 xmm5, xmm4
    pshufd xmm0, xmm0, 0x0E
    sha256rnds2 xmm1, xmm2, xmm0
    sha256msg1 xmm3, xmm4
    movdqa xmm0, xmm5
    paddd xmm0, xmmword ptr [rax + 96]
    sha256rnds2 xmm2, xmm1, xmm0
    movdqa xmm7, xmm5
    palignr xmm7, xmm4, 4
    paddd xmm10, xmm7
    sha256msg2 xmm10, xmm5
    pshufd xmm0, xmm0, 0x0E
    sha256rnds2 xmm1, xmm2, xmm0
    sha256msg1 xmm4, xmm5
    movdqa xmm0, xmm10
    paddd xmm0, xmmword ptr [rax + 112]
    sha256rnds2 xmm2, xmm1, xmm0
    movdqa xmm7, xmm10
    palignr xmm7, xmm5, 4
    paddd xmm3, xmm7
    sha256msg2 xmm3, xmm10
    pshufd xmm0, xmm0, 0x0E
    sha256rnds2 xmm1, xmm2, xmm0
    sha256msg1 xmm5, xmm10
    movdqa xmm0, xmm3
    paddd xmm0, xmmword ptr [rax + 128]
    sha256rnds2 xmm2, xmm1, xmm0
    movdqa xmm7, xmm3
    palignr xmm7, xmm10, 4
    paddd xmm4, xmm7
    sha256msg2 xmm4, xmm3
    pshufd xmm0, xmm0, 0x0E
    sha256rnds2 xmm1, xmm2, xmm0
    sha256msg1 xmm10, xmm3
    movdqa xmm0, xmm4
    paddd xmm0, xmmword ptr [rax + 144]
    sha256rnds2 xmm2, xmm1, xmm0
    movdqa xmm7, xmm4
    palignr xmm7, xmm3, 4
    paddd xmm5, xmm7
    sha256msg2 xmm5, xmm4
    pshufd xmm0, xmm0, 0x0E
    sha256rnds2 xmm1, xmm2, xmm0
    sha256msg1 xmm3, xmm4
    movdqa xmm0, xmm5
    paddd xmm0, xmmword ptr [rax + 160]
    sha256rnds2 xmm2, xmm1, xmm0
    movdqa xmm7, xmm5
    palignr xmm7, xmm4, 4
    paddd xmm10, xmm7
    sha256msg2 xmm10, xmm5
    pshufd xmm0, xmm0, 0x0E
    sha256rnds2 xmm1, xmm2, xmm0
    sha256msg1 xmm4, xmm5
    movdqa xmm0, xmm10
    paddd xmm0, xmmword ptr [rax + 176]
    sha256rnds2 xmm2, xmm1, xmm0
    movdqa xmm7, xmm10
    palignr xmm7, xmm5, 4
    paddd xmm3, xmm7
    sha256msg2 xmm3, xmm10
    pshufd xmm0, xmm0, 0x0E
    sha256rnds2 xmm1, xmm2, xmm0
    sha256msg1 xmm5, xmm10
    movdqa xmm0, xmm3
    paddd xmm0, xmmword ptr [rax + 192]
    sha256rnds2 xmm2, xmm1, xmm0
    movdqa xmm7, xmm3
    palignr xmm7, xmm10, 4
    paddd xmm4, xmm7
    sha256msg2 xmm4, xmm3
    pshufd xmm0, xmm0, 0x0E
    sha256rnds2 xmm1, xmm2, xmm0
    sha256msg1 xmm10, xmm3
    movdqa xmm0, xmm4
    paddd xmm0, xmmword ptr [rax + 208]
    sha256rnds2 xmm2, xmm1, xmm0
    movdqa xmm7, xmm4
    palignr xmm7, xmm3, 4
    paddd xmm5, xmm7
    sha256msg2 xmm5, xmm4
    pshufd xmm0, xmm0, 0x0E
    sha256rnds2 xmm1, xmm2, xmm0
    movdqa xmm0, xmm5
    paddd xmm0, xmmword ptr [rax + 224]
    sha256rnds2 xmm2, xmm1, xmm0
    movdqa xmm7, xmm5
    palignr xmm7, xmm4, 4
    paddd xmm10, xmm7
    sha256msg2 xmm10, xmm5
    pshufd xmm0, xmm0, 0x0E
    sha256rnds2 xmm1, xmm2, xmm0
    movdqa xmm0, xmm10
    paddd xmm0, xmmword ptr [rax + 240]
    sha256rnds2 xmm2, xmm1, xmm0
    pshufd xmm0, xmm0, 0x0E
    sha256rnds2 xmm1, xmm2, xmm0
    paddd xmm1, xmm8
    paddd xmm2, xmm9
    pshufd xmm7, xmm1, 0x1B
    pshufd xmm2, xmm2, 0xB1
    movdqa xmm1, xmm7
    pblendw xmm1, xmm2, 0xF0
    palignr xmm2, xmm7, 8
    movdqu xmmword ptr [rdi], xmm1
    movdqu xmmword ptr [rdi + 16], xmm2
    ret

.section .rodata
.balign 16
vt_sha256_bswap_mask:
    .byte 3, 2, 1, 0, 7, 6, 5, 4, 11, 10, 9, 8, 15, 14, 13, 12
.section .rodata
.balign 16
vt_sha256_k:
    .long 0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5
    .long 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5
    .long 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3
    .long 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174
    .long 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc
    .long 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da
    .long 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7
    .long 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967
    .long 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13
    .long 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85
    .long 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3
    .long 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070
    .long 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5
    .long 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3
    .long 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208
    .long 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
.balign 16
vt_sha256_iv:
    .long 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a
    .long 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19
```

## 5.9 Utilities and the first-use primitives of the Stage-2 libraries (rows 33, 7, 31, 32, 24)

`cmovg`/`cmovl` give branchless min/max/clamp; `popcnt` is used only when `vt_cpu_has_popcnt` returned 1 (CPUID.1:ECX[23]).

```asm
# Seed utilities: scalar min/max/clamp/swap/align, popcount (SWAR baseline, hardware popcnt gated by CPUID.1:ECX[23]).
.text
# rdi = a, rsi = b (signed) -> rax = min
vt_util_min_i64:
    mov   rax, rdi
    cmp   rdi, rsi
    cmovg rax, rsi
    ret

# rdi = a, rsi = b (signed) -> rax = max
vt_util_max_i64:
    mov   rax, rdi
    cmp   rdi, rsi
    cmovl rax, rsi
    ret

# rdi = x, rsi = lo, rdx = hi (signed) -> rax = clamped value, rdx = 0 ok / -22 (EINVAL) when lo > hi (ERR_UTIL_CLAMP_BOUNDS)
vt_util_clamp_i64:
    cmp   rsi, rdx
    jg    .Lbounds
    mov   rax, rdi
    cmp   rax, rsi
    cmovl rax, rsi
    cmp   rax, rdx
    cmovg rax, rdx
    xor   edx, edx
    ret
.Lbounds:
    mov   rax, rdi
    mov   rdx, -22
    ret

# rdi = &a, rsi = &b (8-byte cells) -> exchanges the two values
vt_util_swap_i64:
    mov   rax, qword ptr [rdi]
    mov   rdx, qword ptr [rsi]
    mov   qword ptr [rdi], rdx
    mov   qword ptr [rsi], rax
    ret

# rdi = x, rsi = alignment (power of two) -> rax = x rounded up to a multiple of alignment
vt_util_align_up:
    lea   rax, [rdi + rsi - 1]
    neg   rsi
    and   rax, rsi
    ret

# rdi = x -> rax = number of set bits (baseline x86-64, no popcnt)
vt_util_popcnt64_swar:
    mov   rax, rdi
    mov   rcx, 0x5555555555555555
    mov   rdx, rax
    shr   rdx, 1
    and   rdx, rcx
    sub   rax, rdx
    mov   rcx, 0x3333333333333333
    mov   rdx, rax
    and   rax, rcx
    shr   rdx, 2
    and   rdx, rcx
    add   rax, rdx
    mov   rdx, rax
    shr   rdx, 4
    add   rax, rdx
    mov   rcx, 0x0F0F0F0F0F0F0F0F
    and   rax, rcx
    mov   rcx, 0x0101010101010101
    imul  rax, rcx
    shr   rax, 56
    ret

# rdi = x -> rax = number of set bits; only call after vt_cpu_has_popcnt returned 1
vt_util_popcnt64_hw:
    popcnt rax, rdi
    ret

# -> eax = 1 when CPUID.1:ECX[23] (POPCNT) is set
vt_cpu_has_popcnt:
    push  rbx
    mov   eax, 1
    cpuid
    mov   eax, ecx
    shr   eax, 23
    and   eax, 1
    pop   rbx
    ret
```

## 5.10 Atomics, futex, rdtsc, clock (rows 7, 31, 32, 24)

Stage 0/1 never call these. Stage 2 uses them as the minimal first-use instructions: `lock cmpxchg`, `lock xadd`, `xchg`, `lock cmpxchg16b` (CPUID.1:ECX[13], 16-byte aligned operand), `pause`, `lfence; rdtsc`, futex 202 (`128` wait, `129` wake), `clock_gettime` 228.

```asm
# First-use x86-64 primitives of the Stage-2 libraries: atomics (sync, concurrency), futex (sync),
# pause/rdtsc/clock_gettime (time, profiler). TSO: plain mov is acquire/release; locked ops and xchg are full barriers.
.text
# rdi = address, rsi = expected, rdx = desired -> rax = value observed (== expected on success)
vt_atomic_cas64:
    mov   rax, rsi
    lock cmpxchg qword ptr [rdi], rdx
    ret

# rdi = address, rsi = addend -> rax = previous value
vt_atomic_fetch_add64:
    mov   rax, rsi
    lock xadd qword ptr [rdi], rax
    ret

# rdi = address, rsi = new value -> rax = previous value (also the SeqCst store: xchg carries an implicit lock)
vt_atomic_swap64:
    mov   rax, rsi
    xchg  qword ptr [rdi], rax
    ret

# rdi = 16-byte aligned address, rsi = ptr to 16-byte expected (updated on failure), rdx = desired low, rcx = desired high -> eax = 1 on success
# requires CPUID.1:ECX[13] (CX16)
vt_atomic_cas128:
    push  rbx
    mov   rbx, rdx
    mov   r8, rsi
    mov   rax, qword ptr [r8]
    mov   rdx, qword ptr [r8 + 8]
    lock cmpxchg16b xmmword ptr [rdi]
    sete  r9b
    mov   qword ptr [r8], rax
    mov   qword ptr [r8 + 8], rdx
    movzx eax, r9b
    pop   rbx
    ret

# spin-wait hint (F3 90)
vt_spin_pause:
    pause
    ret

# -> rax = TSC (not serialised, ~18-25 cycles)
vt_rdtsc:
    rdtsc
    shl   rdx, 32
    or    rax, rdx
    ret

# -> rax = TSC read after earlier instructions complete locally (lfence;rdtsc, benchmarking form)
vt_rdtsc_ordered:
    lfence
    rdtsc
    shl   rdx, 32
    or    rax, rdx
    ret

# rdi = address of a u32, esi = expected value -> rax = 0 / -errno (-11 EAGAIN when *addr != expected, -4 EINTR on a signal)
# futex(addr, FUTEX_WAIT_PRIVATE = 0|128, val, timeout = NULL)
vt_futex_wait:
    mov   edx, esi
    mov   esi, 128
    xor   r10d, r10d
    xor   r8d, r8d
    xor   r9d, r9d
    mov   eax, 202
    syscall
    ret

# rdi = address of a u32, esi = waiters to wake -> rax = number woken or -errno; futex(addr, FUTEX_WAKE_PRIVATE = 1|128, n)
vt_futex_wake:
    mov   edx, esi
    mov   esi, 129
    xor   r10d, r10d
    xor   r8d, r8d
    xor   r9d, r9d
    mov   eax, 202
    syscall
    ret

# -> rax = CLOCK_MONOTONIC in nanoseconds via clock_gettime (228), or -errno
vt_clock_monotonic_ns:
    sub   rsp, 24
    mov   edi, 1
    mov   rsi, rsp
    mov   eax, 228
    syscall
    cmp   rax, -4095
    jae   .Lclock_fail
    mov   rax, qword ptr [rsp]
    imul  rax, rax, 1000000000
    add   rax, qword ptr [rsp + 8]
.Lclock_fail:
    add   rsp, 24
    ret
```

## 5.11 Vetra-0 reference of the SHA-256 round helpers (row 17)

Vetra-0 has no `uint32` type, so a 32-bit rotate keeps its value in the low 32 bits of a `uint64` and masks after the shift (shift counts are masked to 6 bits by the hardware, master 2.1). Stage 1 uses these helpers when it computes the gate digest itself instead of calling the assembly routine.

```vetra
$fn:"ror32"(uint64 x, uint64 n) -> uint64 {
    $ret ((x >&s n) | (x <&s (32 - n))) & 0xFFFFFFFF;
}

$fn:"sha_ch"(uint64 e, uint64 f, uint64 g) -> uint64 {
    $ret ((f ^ g) & e) ^ g;
}

$fn:"sha_maj"(uint64 a, uint64 b, uint64 c) -> uint64 {
    $ret ((a | b) & c) | (a & b);
}

$fn:"sha_big_sigma1"(uint64 e) -> uint64 {
    $ret ror32(e, 6) ^ ror32(e, 11) ^ ror32(e, 25);
}

$fn:"sha_big_sigma0"(uint64 a) -> uint64 {
    $ret ror32(a, 2) ^ ror32(a, 13) ^ ror32(a, 22);
}
```

## 5.12 Io and strings: freestanding formatted output, `vt_dprintf` (rows 19, 30, 2)

`vt_dprintf(fd, fmt, ...)` is the POSIX `dprintf` signature implemented with no libc, as the seed engine of the printf family (strings spec section 9, io spec section 9). It uses the System V variadic ABI exactly as a C caller would: `rdx, rcx, r8, r9` carry the first four variadic values and the rest are on the stack, so the routine spills the four registers into a local array and switches to `[rbp + 16]` at the fifth value. The `al` register (vector register count) is ignored because no floating-point conversion exists in the seed subset. Output goes through a 256-byte stack buffer and a `write` loop that retries `-EINTR` and short writes; the first failure is latched and later output is dropped. Result: bytes produced (the C return value), the first `-errno`, or `-22` for a malformed or unsupported specification (output before it is still written). Supported: `%s %c %d %i %u %x %X %p %%`, flags `-` and `0`, width, precision on `%s`, length classes `l ll z j t` (64 bit; none = 32-bit `int`).

The architecture document carries an earlier diagnostics-oriented form, `mini_printf` ([`../vetra-bootstrap-arch-x86-64.md`](../vetra-bootstrap-arch-x86-64.md) section 2.1.3: fixed descriptor 1, `%s %d %u %x %ld %lu %lx %c %%`, unknown conversions skipped, returns 0). `vt_dprintf` supersedes it as the printf-family seed engine: it takes the descriptor, returns the count or the first `-errno`, adds width, `-`, `0`, `%s` precision, `%X`, `%p` and the 64-bit length classes `z j t`, and rejects what it does not support with `-22` instead of skipping it. The earlier form was written in a separate pass and was not re-run here; only `vt_dprintf` has the differential record of section 6.

```asm
# vt_dprintf(fd, fmt, ...): freestanding formatted output, System V variadic ABI, no libc.
# Conversions: %s %c %d %i %u %x %X %p %%; flags '-' and '0'; width; precision on %s only; length l ll z j t = 64-bit (none = 32-bit int).
# rdi = fd, rsi = NUL-terminated format, rdx/rcx/r8/r9 = first four variadic values, further values on the stack (psABI order)
# -> rax = bytes produced (C printf return value), or -errno of the first failed write, or -22 (EINVAL) for a malformed or
#    unsupported specifier (output produced before the specifier is still written). Output is buffered in a 256-byte stack buffer.
# Frame (rbp-relative): -8..-40 saved rbx r12-r15 | -72..-48 spilled rdx rcx r8 r9 | -80 flags | -88 width | -96 precision (-1 = none)
# -104 first error | -112 length class | -120 prefix length | -144..-121 digit buffer | -400..-145 output buffer
# Registers: rbx = format cursor, r12 = fd, r13 = next variadic index, r14 = bytes in buffer, r15 = bytes produced
.text
vt_dprintf:
    push  rbp
    mov   rbp, rsp
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    sub   rsp, 360
    mov   qword ptr [rbp - 72], rdx
    mov   qword ptr [rbp - 64], rcx
    mov   qword ptr [rbp - 56], r8
    mov   qword ptr [rbp - 48], r9
    mov   r12, rdi
    mov   rbx, rsi
    xor   r13d, r13d
    xor   r14d, r14d
    xor   r15d, r15d
    mov   qword ptr [rbp - 104], 0
.Lloop:
    movzx eax, byte ptr [rbx]
    test  eax, eax
    jz    .Ldone
    inc   rbx
    cmp   al, '%'
    je    .Lspec
    call  .Lput
    jmp   .Lloop
.Lspec:
    mov   qword ptr [rbp - 80], 0
    mov   qword ptr [rbp - 88], 0
    mov   qword ptr [rbp - 96], -1
    mov   qword ptr [rbp - 112], 0
.Lflags:
    movzx eax, byte ptr [rbx]
    cmp   al, '-'
    je    .Lf_left
    cmp   al, '0'
    je    .Lf_zero
    jmp   .Lwidth
.Lf_left:
    or    qword ptr [rbp - 80], 1
    inc   rbx
    jmp   .Lflags
.Lf_zero:
    or    qword ptr [rbp - 80], 2
    inc   rbx
    jmp   .Lflags
.Lwidth:
    movzx eax, byte ptr [rbx]
    lea   ecx, [rax - 48]
    cmp   ecx, 9
    ja    .Lprec
    mov   rdx, qword ptr [rbp - 88]
    imul  rdx, rdx, 10
    add   rdx, rcx
    cmp   rdx, 65535
    ja    .Lbad
    mov   qword ptr [rbp - 88], rdx
    inc   rbx
    jmp   .Lwidth
.Lprec:
    cmp   al, '.'
    jne   .Llen
    inc   rbx
    mov   qword ptr [rbp - 96], 0
.Lprec_d:
    movzx eax, byte ptr [rbx]
    lea   ecx, [rax - 48]
    cmp   ecx, 9
    ja    .Llen
    mov   rdx, qword ptr [rbp - 96]
    imul  rdx, rdx, 10
    add   rdx, rcx
    cmp   rdx, 65535
    ja    .Lbad
    mov   qword ptr [rbp - 96], rdx
    inc   rbx
    jmp   .Lprec_d
.Llen:
    movzx eax, byte ptr [rbx]
    cmp   al, 'l'
    je    .Llen64
    cmp   al, 'z'
    je    .Llen64
    cmp   al, 'j'
    je    .Llen64
    cmp   al, 't'
    je    .Llen64
    jmp   .Lconv
.Llen64:
    mov   qword ptr [rbp - 112], 1
    inc   rbx
    jmp   .Llen
.Lconv:
    movzx eax, byte ptr [rbx]
    test  eax, eax
    jz    .Lbad
    inc   rbx
    cmp   al, '%'
    je    .Lpct
    cmp   al, 'c'
    je    .Lchar
    cmp   al, 's'
    je    .Lstr
    cmp   al, 'd'
    je    .Lint
    cmp   al, 'i'
    je    .Lint
    cmp   al, 'u'
    je    .Lint
    cmp   al, 'x'
    je    .Lint
    cmp   al, 'X'
    je    .Lint
    cmp   al, 'p'
    je    .Lint
    jmp   .Lbad
.Lpct:
    mov   al, '%'
    call  .Lput
    jmp   .Lloop
.Lchar:
    call  .Lnextarg
    mov   byte ptr [rbp - 144], al
    lea   rsi, [rbp - 144]
    mov   edx, 1
    jmp   .Ltext_out
.Lstr:
    call  .Lnextarg
    mov   rsi, rax
    mov   rcx, qword ptr [rbp - 96]
    test  rsi, rsi
    jnz   .Lslen
    lea   rsi, [rip + .Lnull_s]
    cmp   rcx, 6
    jb    .Lsempty
.Lslen:
    xor   edx, edx
.Lsl:
    cmp   rdx, rcx
    jae   .Ltext_out
    cmp   byte ptr [rsi + rdx], 0
    je    .Ltext_out
    inc   rdx
    jmp   .Lsl
.Lsempty:
    xor   edx, edx
.Ltext_out:
    and   qword ptr [rbp - 80], -3
    mov   qword ptr [rbp - 120], 0
    call  .Lemit
    jmp   .Lloop
.Lint:
    cmp   qword ptr [rbp - 96], -1
    jne   .Lbad
    mov   r9d, eax
    call  .Lnextarg
    mov   rcx, qword ptr [rbp - 112]
    xor   r10d, r10d
    mov   r11d, 87
    cmp   r9b, 'p'
    je    .Lptr
    cmp   r9b, 'd'
    je    .Lsigned
    cmp   r9b, 'i'
    je    .Lsigned
    test  rcx, rcx
    jnz   .Lu64
    mov   eax, eax
.Lu64:
    mov   ecx, 10
    cmp   r9b, 'u'
    je    .Lgen
    mov   ecx, 16
    cmp   r9b, 'X'
    jne   .Lgen
    mov   r11d, 55
    jmp   .Lgen
.Lsigned:
    test  rcx, rcx
    jnz   .Ls64
    movsxd rax, eax
.Ls64:
    mov   ecx, 10
    test  rax, rax
    jns   .Lgen
    neg   rax
    mov   r10d, 1
    jmp   .Lgen
.Lptr:
    test  rax, rax
    jz    .Lnil
    mov   ecx, 16
    mov   r10d, 2
    jmp   .Lgen
.Lnil:
    lea   rsi, [rip + .Lnil_s]
    mov   edx, 5
    jmp   .Ltext_out
.Lgen:
    lea   rdi, [rbp - 120]
.Ldig:
    xor   edx, edx
    div   rcx
    cmp   edx, 10
    jb    .Ld09
    add   edx, r11d
    jmp   .Lstd
.Ld09:
    add   edx, 48
.Lstd:
    dec   rdi
    mov   byte ptr [rdi], dl
    test  rax, rax
    jnz   .Ldig
    mov   qword ptr [rbp - 120], 0
    cmp   r10d, 1
    jne   .Lpx2
    dec   rdi
    mov   byte ptr [rdi], '-'
    mov   qword ptr [rbp - 120], 1
    jmp   .Lfin
.Lpx2:
    cmp   r10d, 2
    jne   .Lfin
    dec   rdi
    mov   byte ptr [rdi], 'x'
    dec   rdi
    mov   byte ptr [rdi], '0'
    mov   qword ptr [rbp - 120], 2
.Lfin:
    mov   rsi, rdi
    lea   rdx, [rbp - 120]
    sub   rdx, rsi
    call  .Lemit
    jmp   .Lloop
.Lbad:
    call  .Lflush
    cmp   qword ptr [rbp - 104], 0
    jne   .Lret
    mov   qword ptr [rbp - 104], -22
    jmp   .Lret
.Ldone:
    call  .Lflush
.Lret:
    mov   rax, qword ptr [rbp - 104]
    test  rax, rax
    jnz   .Lout
    mov   rax, r15
.Lout:
    add   rsp, 360
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    pop   rbp
    ret

# rax <- next variadic value: indices 0..3 come from the spill area, index 4 onward from the caller's stack at [rbp + 16]
.Lnextarg:
    cmp   r13, 4
    jae   .Lna_stack
    mov   rax, qword ptr [rbp + r13*8 - 72]
    inc   r13
    ret
.Lna_stack:
    mov   rax, qword ptr [rbp + r13*8 - 16]
    inc   r13
    ret

# al <- byte to append (preserves every register); flushes first when the 256-byte buffer is full
.Lput:
    cmp   r14, 256
    jb    .Lput_st
    push  rax
    push  rcx
    push  rdx
    push  rsi
    push  rdi
    push  r11
    call  .Lflush
    pop   r11
    pop   rdi
    pop   rsi
    pop   rdx
    pop   rcx
    pop   rax
.Lput_st:
    mov   byte ptr [rbp + r14 - 400], al
    inc   r14
    inc   r15
    ret

# write the buffer to fd r12, looping short writes and -EINTR; the first failure is latched in [rbp - 104] and later output is dropped
.Lflush:
    cmp   qword ptr [rbp - 104], 0
    jne   .Lfl_drop
    lea   rsi, [rbp - 400]
    mov   rdx, r14
.Lfl_loop:
    test  rdx, rdx
    jz    .Lfl_drop
    mov   rdi, r12
    mov   eax, 1
    syscall
    cmp   rax, -4
    je    .Lfl_loop
    cmp   rax, -4095
    jae   .Lfl_err
    test  rax, rax
    jz    .Lfl_zero
    add   rsi, rax
    sub   rdx, rax
    jmp   .Lfl_loop
.Lfl_zero:
    mov   rax, -5
.Lfl_err:
    mov   qword ptr [rbp - 104], rax
.Lfl_drop:
    xor   r14d, r14d
    ret

# rsi = bytes, rdx = length, [rbp - 120] = prefix length (sign or 0x) that zero padding must follow; applies width, '-' and '0'
.Lemit:
    mov   r8, qword ptr [rbp - 88]
    sub   r8, rdx
    xor   ecx, ecx
    test  r8, r8
    cmovs r8, rcx
    mov   rax, qword ptr [rbp - 80]
    test  al, 1
    jnz   .Lem_left
    test  al, 2
    jnz   .Lem_zero
    mov   al, ' '
    call  .Lpadn
    jmp   .Lbytes
.Lem_zero:
    mov   rcx, qword ptr [rbp - 120]
.Lem_pfx:
    test  rcx, rcx
    jz    .Lem_zp
    mov   al, byte ptr [rsi]
    inc   rsi
    dec   rdx
    call  .Lput
    dec   rcx
    jmp   .Lem_pfx
.Lem_zp:
    mov   al, '0'
    call  .Lpadn
    jmp   .Lbytes
.Lem_left:
    call  .Lbytes
    mov   al, ' '
    jmp   .Lpadn
.Lpadn:
    test  r8, r8
    jz    .Lpadn_end
    call  .Lput
    dec   r8
    jmp   .Lpadn
.Lpadn_end:
    ret
.Lbytes:
    test  rdx, rdx
    jz    .Lbytes_end
    mov   al, byte ptr [rsi]
    inc   rsi
    call  .Lput
    dec   rdx
    jmp   .Lbytes
.Lbytes_end:
    ret

.section .rodata
.Lnull_s: .asciz "(null)"
.Lnil_s:  .asciz "(nil)"
```

The driver below is the whole test harness (no C code, no libc): `fmtdemo FORMAT t:value ...` converts each argument (`n` signed decimal, `s` string, `c` first byte, `z` null pointer), passes up to eight values (four in registers, four on the stack) and prints the returned count to stderr by calling `vt_dprintf` again.

```asm
# Differential-test driver: fmtdemo FORMAT [t:value ...] with t = n (signed decimal), s (string), c (first byte), z (NULL pointer);
# up to eight values are passed as variadic arguments (four in registers, four on the stack); the returned count goes to stderr.
.globl _start
.text
_start:
    mov   r12, qword ptr [rsp]
    lea   r13, [rsp + 8]
    cmp   r12, 2
    jb    .Lusage
    mov   rbx, qword ptr [r13 + 8]
    sub   rsp, 64
    xor   eax, eax
    mov   ecx, 8
    mov   rdi, rsp
    rep stosq
    mov   r14d, 2
    xor   r15d, r15d
.Larg:
    cmp   r14, r12
    jae   .Lcall
    cmp   r15, 8
    jae   .Lcall
    mov   rsi, qword ptr [r13 + r14*8]
    movzx eax, byte ptr [rsi]
    cmp   byte ptr [rsi + 1], ':'
    jne   .Lusage
    add   rsi, 2
    cmp   al, 's'
    je    .Lstore_ptr
    cmp   al, 'z'
    je    .Lstore_zero
    cmp   al, 'c'
    je    .Lstore_chr
    cmp   al, 'n'
    jne   .Lusage
    xor   eax, eax
    xor   ecx, ecx
    cmp   byte ptr [rsi], '-'
    jne   .Lnum
    inc   rsi
    mov   ecx, 1
.Lnum:
    movzx edx, byte ptr [rsi]
    sub   edx, 48
    cmp   edx, 9
    ja    .Lnum_end
    imul  rax, rax, 10
    add   rax, rdx
    inc   rsi
    jmp   .Lnum
.Lnum_end:
    test  ecx, ecx
    jz    .Lstore
    neg   rax
    jmp   .Lstore
.Lstore_ptr:
    mov   rax, rsi
    jmp   .Lstore
.Lstore_zero:
    xor   eax, eax
    jmp   .Lstore
.Lstore_chr:
    movzx eax, byte ptr [rsi]
.Lstore:
    mov   qword ptr [rsp + r15*8], rax
    inc   r15
    inc   r14
    jmp   .Larg
.Lcall:
    push  qword ptr [rsp + 56]
    push  qword ptr [rsp + 56]
    push  qword ptr [rsp + 56]
    push  qword ptr [rsp + 56]
    mov   edi, 1
    mov   rsi, rbx
    mov   rdx, qword ptr [rsp + 32]
    mov   rcx, qword ptr [rsp + 40]
    mov   r8, qword ptr [rsp + 48]
    mov   r9, qword ptr [rsp + 56]
    call  vt_dprintf
    add   rsp, 32
    mov   rdx, rax
    mov   edi, 2
    lea   rsi, [rip + .Lrc_fmt]
    call  vt_dprintf
    xor   edi, edi
    mov   eax, 231
    syscall
.Lusage:
    mov   edi, 64
    mov   eax, 231
    syscall
.section .rodata
.Lrc_fmt: .asciz "%ld\n"
```

Corrections applied to the common textbook mini-printf that this routine replaces (each was checked by assembling and running the textbook form on the host):

| Textbook form | Defect | Here |
| :--- | :--- | :--- |
| one `write` per output byte | 44 system calls for a 48-character line | one `write` per 256 bytes (1 call for the same line; 16 calls for a 4000-column field) |
| spills only `rsi, rdx, rcx, r8, r9` and walks that array | the sixth value onward reads the saved `r12` and the stack frame (no stack-argument walk) | indices 4 and up come from `[rbp + 16]`; tested with eight values |
| `%d` always reads 64 bits | wrong for a negative `int` held in a register whose upper half is undefined | `movsxd` of the low 32 bits unless `l ll z j t` is given; `%u %x` zero-extend |
| unknown specifier silently skipped | output diverges from the caller's intent without a signal | `-22` (`Errc::InvalidArgument`), earlier output kept |
| no return value, write errors ignored | cannot implement `printf` parity or detect `ENOSPC`/`EPIPE` | count, or the first `-errno` (tested `-28` on `/dev/full`, `-9` on a closed fd) |
| `%s %d %%` only, no width or flags | no `%u %x %X %c %p`, no padding | all of them, `-`/`0`/width, `%s` precision, `(null)` and `(nil)` as glibc prints them |
| `int` division by `div` of a 64-bit dividend after `xor edx, edx` | correct, kept | kept (`div rcx` with `rdx = 0` cannot raise `#DE`) |

> **PENDING CONVENTION (R4-IO-02)**: the specifications the seed engine omits (`%o`, `+`/space/`#`, integer precision, `*`, floats) are listed in strings spec section 9.2 with the open question of whether an unsupported literal is a compile error; this routine returns `-22` at run time.

## 5.13 Fs: streaming file copy over `openat`/`read`/`write`/`close` (row 13)

`vt_fs_copy(src, dst)` copies without a size limit (4096-byte stack buffer), unlike `vt_fs_read_file`, which is bounded by its capacity argument (row 13 uses `-27`). Flags: source `O_RDONLY|O_CLOEXEC` (`0x80000`), destination `O_WRONLY|O_CREAT|O_TRUNC|O_CLOEXEC` (`0x80241`) with mode `0644` (`0x1A4`, filtered by `umask`, unlike the compiler output rule of 5.5). `close` is not retried after `-EINTR` (Linux always releases the descriptor); a `close` error on the destination is reported because deferred write errors can surface there. Same-file copies truncate the source first; the caller must reject them.

```asm
# vt_fs_copy(src, dst): streaming file copy over openat/read/write/close with a 4096-byte stack buffer, no libc, no size limit.
# rdi = NUL-terminated source path, rsi = NUL-terminated destination path
# -> rax = bytes copied, or -errno of the first failing call. dst is created with O_WRONLY|O_CREAT|O_TRUNC|O_CLOEXEC (0x80241), mode 0644 (0x1A4, subject to umask);
#    on failure dst is left as written so far (the caller removes it); passing the same file twice truncates it before the first read.
.text
vt_fs_copy:
    push  rbp
    mov   rbp, rsp
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    sub   rsp, 4104
    mov   r15, rsi
    mov   rsi, rdi
    mov   edi, -100
    mov   edx, 0x80000
    xor   r10d, r10d
    mov   eax, 257
    syscall
    cmp   rax, -4095
    jae   .Lret
    mov   rbx, rax
    mov   edi, -100
    mov   rsi, r15
    mov   edx, 0x80241
    mov   r10d, 0x1A4
    mov   eax, 257
    syscall
    cmp   rax, -4095
    jae   .Lsrc_only
    mov   r12, rax
    xor   r13d, r13d
.Lread:
    mov   rdi, rbx
    mov   rsi, rsp
    mov   edx, 4096
    xor   eax, eax
    syscall
    cmp   rax, -4
    je    .Lread
    cmp   rax, -4095
    jae   .Lfail
    test  rax, rax
    jz    .Leof
    add   r13, rax
    mov   r14, rax
    mov   rsi, rsp
.Lwrite:
    mov   rdi, r12
    mov   rdx, r14
    mov   eax, 1
    syscall
    cmp   rax, -4
    je    .Lwrite
    cmp   rax, -4095
    jae   .Lfail
    test  rax, rax
    jz    .Lfail_io
    add   rsi, rax
    sub   r14, rax
    jnz   .Lwrite
    jmp   .Lread
.Leof:
    mov   rdi, r12
    mov   eax, 3
    syscall
    mov   r14, rax
    mov   rdi, rbx
    mov   eax, 3
    syscall
    mov   rax, r13
    cmp   r14, -4095
    jb    .Lret
    mov   rax, r14
    jmp   .Lret
.Lfail_io:
    mov   rax, -5
.Lfail:
    mov   r14, rax
    mov   rdi, r12
    mov   eax, 3
    syscall
    mov   rax, r14
.Lsrc_only:
    mov   r14, rax
    mov   rdi, rbx
    mov   eax, 3
    syscall
    mov   rax, r14
.Lret:
    add   rsp, 4104
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    pop   rbp
    ret
```

```asm
# Test driver: fscopy SRC DST -> prints "copied N bytes" (exit 0) or "copy failed: errno E" (exit 1); needs vt_dprintf and vt_fs_copy.
.globl _start
.text
_start:
    cmp   qword ptr [rsp], 3
    jb    .Lusage
    mov   rdi, qword ptr [rsp + 16]
    mov   rsi, qword ptr [rsp + 24]
    call  vt_fs_copy
    test  rax, rax
    js    .Lerr
    mov   rdx, rax
    mov   edi, 1
    lea   rsi, [rip + .Lok_fmt]
    call  vt_dprintf
    xor   edi, edi
    mov   eax, 231
    syscall
.Lerr:
    neg   rax
    mov   rdx, rax
    mov   edi, 2
    lea   rsi, [rip + .Lerr_fmt]
    call  vt_dprintf
    mov   edi, 1
    mov   eax, 231
    syscall
.Lusage:
    mov   edi, 64
    mov   eax, 231
    syscall
.section .rodata
.Lok_fmt:  .asciz "copied %ld bytes\n"
.Lerr_fmt: .asciz "copy failed: errno %ld\n"
```

## 5.14 Windows x64 counterpart and the System V comparison (rows 2, 19)

Windows has no direct-syscall path (arch document 1.3), so the write primitive is a `kernel32` call sequence. The block below was assembled only (as a Linux object with the two imports left undefined); it was never run because the host is Linux.

```asm
# Windows x64 (Microsoft ABI) counterpart of the Linux write: assembled only, never run (no Windows host); Linux ELF object, the imports stay undefined.
# rcx = buffer, rdx = length (< 2^32) -> rax = bytes written, 0 on failure (GetLastError holds the cause)
.text
vt_win_write_stdout:
    mov   qword ptr [rsp + 8], rcx
    mov   qword ptr [rsp + 16], rdx
    sub   rsp, 56
    mov   ecx, -11
    call  qword ptr [rip + __imp_GetStdHandle]
    cmp   rax, -1
    je    .Lfail
    test  rax, rax
    jz    .Lfail
    mov   rcx, rax
    mov   rdx, qword ptr [rsp + 64]
    mov   r8d, dword ptr [rsp + 72]
    lea   r9, [rsp + 48]
    mov   qword ptr [rsp + 32], 0
    call  qword ptr [rip + __imp_WriteFile]
    test  eax, eax
    jz    .Lfail
    mov   eax, dword ptr [rsp + 48]
    add   rsp, 56
    ret
.Lfail:
    xor   eax, eax
    add   rsp, 56
    ret
```

| Feature | System V AMD64 (Linux, macOS, BSD) | Microsoft x64 (Windows) |
| :--- | :--- | :--- |
| Integer or pointer arguments | `rdi, rsi, rdx, rcx, r8, r9` | `rcx, rdx, r8, r9` |
| Further arguments | stack, right to left, 8-byte slots | stack above the 32-byte shadow space |
| Floating-point arguments | `xmm0`-`xmm7`, independent of the integer slot | `xmm0`-`xmm3`, **same position** as the integer slot |
| Shadow space | none | 32 bytes reserved by the caller before every `call` |
| Red zone | 128 bytes below `rsp` for leaf functions | none |
| Variadic call | `al` = number of `xmm` registers used (upper bound `<= 8`) | each double is **also** copied to the integer register of its slot (`movq r9, xmm3`); no count register |
| `va_list` | struct with a register save area and an overflow area (two walks) | one pointer: the callee spills `rcx rdx r8 r9` into the home space, contiguous with the stack arguments |
| Callee-saved | `rbx, rbp, r12-r15` | `rbx, rbp, rdi, rsi, r12-r15, xmm6-xmm15` |
| Stack alignment | `rsp % 16 == 0` at the `call` (8 on entry) | same; frames above 4 KiB probe through `__chkstk` |
| Result | `rax` / `xmm0`; `rdx` for the second half | `rax` / `xmm0`; larger than 8 bytes through a hidden pointer in `rcx` |
| Process exit / write | `syscall` 231 / 1 | `ExitProcess` / `GetStdHandle(-11)` + `WriteFile` (5 arguments, fifth at `[rsp + 32]`) |

A 32-bit legacy sequence is not an x86-64 target and is not an `asm` fence (the checker uses `as --64`): `mov eax, 4 ; mov ebx, 1 ; lea ecx, [msg] ; mov edx, n ; int 0x80` writes, `mov eax, 252 ; xor ebx, ebx ; int 0x80` exits the process; both were assembled with `as --32`, linked with `ld -m elf_i386` and executed on the host (the kernel keeps the IA-32 emulation entry). Its number table is io spec section 9.2 and the architecture document records it in section 2.1.4.

## 5.15 Futex mutex: the `mtx_lock`/`pthread_mutex_lock` two-phase protocol (rows 2, 7, 31)

[`std-clib-library.md`](../../std/core/std-clib-library.md) section 13.5 maps `<threads.h>`/`<pthread.h>` to the Vetra mutex types; this block is the native lowering of the *uncontended and contended paths* that the C libraries share on Linux. The lock word has three states: `0` unlocked, `1` locked with no waiter, `2` locked with a possible waiter (Drepper, "Futexes Are Tricky", mutex 2). Lock: one `lock cmpxchg 0 -> 1`; on failure force the word to `2` with `xchg` and sleep in `futex(FUTEX_WAIT_PRIVATE, 2)` until the `xchg` returns `0`. Unlock: `lock xadd -1`; if the old value was not `1`, store `0` and `futex(FUTEX_WAKE_PRIVATE, 1)`. This is the same call pattern that `strace -f` showed for glibc's own `pthread_mutex_lock` (`FUTEX_WAIT_PRIVATE` with value `2`, `FUTEX_WAKE_PRIVATE` with count `1`; the numbers `128|0` and `128|1` are the private wait and wake). The block never calls anything but the futex syscall (202), so it needs no libc.

```asm
# vt_fmutex_lock(rdi = u32 lock word) -> void; word: 0 unlocked, 1 locked no waiters, 2 locked with (possible) waiters
# The uncontended path is one lock cmpxchg and no syscall.
.text
vt_fmutex_lock:
    xor   eax, eax
    mov   ecx, 1
    lock cmpxchg dword ptr [rdi], ecx
    jz    .Lacquired
    cmp   eax, 2
    je    .Lsleep
    mov   eax, 2
    xchg  dword ptr [rdi], eax
    test  eax, eax
    jz    .Lacquired
.Lsleep:
    mov   esi, 128
    mov   edx, 2
    xor   r10d, r10d
    mov   eax, 202
    syscall
    mov   eax, 2
    xchg  dword ptr [rdi], eax
    test  eax, eax
    jnz   .Lsleep
.Lacquired:
    ret

# vt_fmutex_unlock(rdi = u32 lock word) -> void; one syscall only when the word was 2 (a waiter may sleep)
vt_fmutex_unlock:
    mov   eax, -1
    lock xadd dword ptr [rdi], eax
    cmp   eax, 1
    je    .Lreleased
    mov   dword ptr [rdi], 0
    mov   esi, 129
    mov   edx, 1
    mov   eax, 202
    syscall
.Lreleased:
    ret
```

Notes: the result of the `FUTEX_WAIT` call is ignored on purpose (`-EAGAIN` when the word changed, `-EINTR` after a signal): both lead to the re-check by `xchg`, which is the only source of truth. The `syscall` clobbers `rcx` and `r11`, not `rdi`, so the lock address survives the sleep. A 32-bit word is required by the futex ABI (`cmpxchg dword`, never `qword`). Process-shared locks use the same code with the non-private operations (`0`/`1`).

## 5.16 Register save and restore, and the stack-switching context switch (rows 2, 26)

The C `setjmp`/`longjmp` pair is **not** bridged to Vetra (clib section 13.4); the runtime still needs the same primitive for stackful `$routine` switches. Two forms are given and both were executed: `vt_ctx_save`/`vt_ctx_restore` (setjmp-like, returns twice, abandons the frames in between: for tests and for the runtime's panic unwinder only) and `vt_ctx_switch` (the form a scheduler uses: push the six callee-saved registers, swap `rsp`, pop, `ret`). Neither saves the signal mask, the x87/MXCSR control words or `xmm` state (none is callee-saved in System V), and neither mangles pointers (the seed has no TLS cookie).

```asm
# vt_ctx_save(rdi = ctx*) -> eax = 0 on the direct return, the value given to vt_ctx_restore on the second return
# ctx layout (64 bytes, no signal mask, no pointer mangling): +0 rbx, +8 rbp, +16 r12, +24 r13, +32 r14, +40 r15, +48 rsp after return, +56 return rip
.text
vt_ctx_save:
    mov   qword ptr [rdi], rbx
    mov   qword ptr [rdi + 8], rbp
    mov   qword ptr [rdi + 16], r12
    mov   qword ptr [rdi + 24], r13
    mov   qword ptr [rdi + 32], r14
    mov   qword ptr [rdi + 40], r15
    lea   rdx, [rsp + 8]
    mov   qword ptr [rdi + 48], rdx
    mov   rdx, qword ptr [rsp]
    mov   qword ptr [rdi + 56], rdx
    xor   eax, eax
    ret

# vt_ctx_restore(rdi = ctx*, esi = value) -> does not return; vt_ctx_save returns again with eax = value (1 when value is 0, as longjmp)
vt_ctx_restore:
    mov   eax, esi
    test  eax, eax
    jnz   .Lnonzero
    mov   eax, 1
.Lnonzero:
    mov   rbx, qword ptr [rdi]
    mov   rbp, qword ptr [rdi + 8]
    mov   r12, qword ptr [rdi + 16]
    mov   r13, qword ptr [rdi + 24]
    mov   r14, qword ptr [rdi + 32]
    mov   r15, qword ptr [rdi + 40]
    mov   rsp, qword ptr [rdi + 48]
    jmp   qword ptr [rdi + 56]

# vt_ctx_switch(rdi = &save_sp, rsi = new_sp): push the six callee-saved registers, store rsp in *rdi, load rsp from rsi, pop, ret
# a fresh context is built by the caller as six zero slots followed by the entry address (rsp % 16 == 8 after the final ret, the SysV entry state)
vt_ctx_switch:
    push  rbp
    push  rbx
    push  r12
    push  r13
    push  r14
    push  r15
    mov   qword ptr [rdi], rsp
    mov   rsp, rsi
    pop   r15
    pop   r14
    pop   r13
    pop   r12
    pop   rbx
    pop   rbp
    ret
```

Comparison with the C `jmp_buf` (what the register set must contain):

| Target | Saved by `setjmp` | Status |
| :--- | :--- | :--- |
| glibc x86-64 | `+0x00 rbx`, `+0x08 rbp` (mangled), `+0x10..+0x28 r12-r15`, `+0x30 rsp` (mangled), `+0x38 rip` (mangled), `+0x58` shadow-stack pointer under CET; `sizeof(jmp_buf)` = 200 (64-byte array + flag + 128-byte `sigset_t`); mangling is `xor reg, fs:0x30` then `rol reg, 17` | verified (compiled `sizeof`, disassembly of `__sigsetjmp`) |
| Windows x64 `_JUMP_BUFFER` | the same set plus `rsi`, `rdi` (callee-saved in the Microsoft ABI), `MxCsr`, the x87 control word, `xmm6-xmm15`, and a frame pointer for SEH unwinding (`longjmp` unwinds through `RtlUnwindEx`) | recalled, not verified on host |
| glibc AArch64 / RISC-V 64 | 176 / 208 bytes (`x19-x30`, `sp`, `d8-d15` / `ra`, `sp`, `s0-s11`, `fs0-fs11`) | recalled, not verified on host |

The shadow-stack hazard: with CET user shadow stacks enabled, a manual `ret` into a stack the CPU did not push a return address for raises `#CP`; glibc's `__sigsetjmp` therefore stores `rdsspq` and `longjmp` repairs it with `incsspq`. `vt_ctx_switch` does not, and is only valid with SHSTK off (`PENDING CONVENTION (R5-LIBC-05)`).

## 5.17 Heap growth: `brk` and anonymous `mmap` (rows 2, 21)

The two kernel entry points under every `malloc`. Facts that the routine encodes: the raw `brk` syscall returns the **new break** and never `-errno` (a failed `brk` returns the unchanged old break, so the caller compares); `mmap` returns `-errno` in `[-4095,-1]`; `mmap` regions are zero-filled and page aligned; `munmap` of an unmapped range succeeds.

```asm
# vt_brk(rdi = requested break, or 0 to query) -> rax = the break after the call
# The raw brk syscall has no -errno: on failure it returns the unchanged old break, so the caller compares the result with the request.
.text
vt_brk:
    mov   eax, 12
    syscall
    ret

# vt_heap_grow(rdi = delta bytes, may be negative) -> rax = previous break, or -12 (ENOMEM) when the break did not move to old + delta
vt_heap_grow:
    mov   rsi, rdi
    xor   edi, edi
    mov   eax, 12
    syscall
    mov   r8, rax
    lea   rdi, [r8 + rsi]
    mov   eax, 12
    syscall
    lea   r9, [r8 + rsi]
    cmp   rax, r9
    jne   .Lgrow_fail
    mov   rax, r8
    ret
.Lgrow_fail:
    mov   rax, -12
    ret

# vt_mmap_anon(rdi = length) -> rax = page-aligned base, or -errno; PROT_READ|PROT_WRITE (3), MAP_PRIVATE|MAP_ANONYMOUS (0x22), fd -1
vt_mmap_anon:
    mov   rsi, rdi
    xor   edi, edi
    mov   edx, 3
    mov   r10d, 0x22
    mov   r8, -1
    xor   r9d, r9d
    mov   eax, 9
    syscall
    ret

# vt_munmap(rdi = base, rsi = length) -> rax = 0 or -errno
vt_munmap:
    mov   eax, 11
    syscall
    ret
```

Native probe results (a harness that calls these four routines and prints only after the last call, because `printf` itself allocates and would move the break): `vt_heap_grow(0x21000)` returned the old break and the break moved by exactly `0x21000`; writing the whole range succeeded; a second grow of `0x1000` was contiguous; `vt_heap_grow(-0x22000)` restored the original break; `vt_heap_grow(1 << 46)` returned `-12` and left the break unchanged; the raw `brk(old + 64 TiB)` returned the old break, not an error; two anonymous 1 MiB mappings were page aligned, zero-filled, the second at a lower address (top-down mmap layout); `munmap` twice on the same range returned `0` both times; `mmap` of length 0 returned `-22`. The glibc policy built on these calls (first `brk(+0x21000)`, `mmap` threshold 128 KiB and its adaptive growth) is in the clib document, section 13.3, measured with `strace`.

## 5.18 C-ABI result forms: `div_t`, `ldiv_t`, `abs`, `stdc_has_single_bit` (rows 2, 22, 33)

Four routines that check how libc returns its aggregates and where the textbook sequences go wrong; each was compared against glibc over millions of inputs. `div_t` is 8 bytes (one INTEGER eightbyte): it travels **in `rax` alone**, quotient in the low half and remainder in the high half; only the 16-byte `ldiv_t`/`lldiv_t` use `rax:rdx` (psABI 3.2.3, confirmed by the glibc `div` disassembly `idiv esi; shl rdx, 32; or rax, rdx`).

```asm
# vt_c_div(edi = numerator, esi = denominator) -> rax = div_t as the C ABI returns it: quot in eax, rem in the high half of rax
# denominator 0 and INT_MIN / -1 raise #DE as the C undefined behaviour does on x86; callers pre-test (arch doc 2.2.3)
.text
vt_c_div:
    mov   eax, edi
    cdq
    idiv  esi
    shl   rdx, 32
    or    rax, rdx
    ret

# vt_c_ldiv(rdi = numerator, rsi = denominator) -> rax = quot, rdx = rem (ldiv_t is 16 bytes: two INTEGER eightbytes in rax:rdx)
vt_c_ldiv:
    mov   rax, rdi
    cqo
    idiv  rsi
    ret

# vt_c_abs(edi = x) -> eax = |x|; abs(INT_MIN) stays INT_MIN (undefined in C, wrapping here); the sequence glibc uses
vt_c_abs:
    mov   eax, edi
    neg   eax
    cmovs eax, edi
    ret

# vt_c_has_single_bit(rdi = x) -> eax = 1 when x is a power of two, 0 for x == 0 (stdc_has_single_bit), no popcnt
# blsr alone is wrong: blsr(0) = 0 sets ZF and would report a power of two, so the zero test is explicit
vt_c_has_single_bit:
    xor   eax, eax
    test  rdi, rdi
    jz    .Lnot_single
    lea   rdx, [rdi - 1]
    test  rdx, rdi
    sete  al
.Lnot_single:
    ret

# vt_c_has_single_bit_blsr(rdi = x) -> eax = 1 when x is a power of two (needs BMI1, CPUID.7.0:EBX[3]); the nonzero test makes blsr safe
vt_c_has_single_bit_blsr:
    xor   eax, eax
    blsr  rdx, rdi
    setz  al
    test  rdi, rdi
    setnz cl
    and   al, cl
    ret
```

## 5.19 Per-OS kernel-transition conventions (tables only; no assembly)

The syscall error and number conventions below are reference tables, not code: only the Linux column is executed on the host (all of 5.10 and 5.12-5.18). The other columns are listed so that any helper written for one OS is not reused on another without normalising its result.

| Aspect | Linux x86-64 (executed) | FreeBSD amd64 (not run) | macOS x86-64 (not run) | Windows x64 native (not run) |
| :--- | :--- | :--- | :--- | :--- |
| number register and encoding | `rax` = plain number | `rax` = plain number | `rax` = `0x2000000 \| BSD number` (Mach traps `0x1000000 \|`) | `eax` = per-build service index |
| arguments | `rdi rsi rdx r10 r8 r9` | same | same | `r10` (copy of `rcx`), `rdx r8 r9`, then `[rsp+0x28]...` |
| failure signal | `rax` in `[-4095,-1]` | carry flag set | carry flag set | `eax` negative (`NTSTATUS`) |
| error value | `-errno` in `rax` | positive `errno` in `rax` | positive `errno` in `rax` | `NTSTATUS`; `RtlNtStatusToDosError` for a Win32 code |
| normalising to the seed's `-errno` | none needed | `jnc ok; neg rax` | `jnc ok; neg rax` (BSD errno numbers differ from Linux: map them, clib 13.6) | `test eax, eax; jns ok`; map the status |
| number stability | stable forever | stable per release (compat entries) | **not stable** (use `libSystem`) | **not stable** (use `kernel32`/`ntdll` imports) |
| write / exit used by the seed | 1 / 231 | 4 / 1 | `0x2000004` / `0x2000001` | `WriteFile` / `ExitProcess` (5.14) |

The full cross-OS matrix with stability warnings is in the bootstrap document 16.1.2 and the clib document 13.7; BSD-versus-Linux `errno` numbers are in the errors library 5.3. Every non-Linux cell is `PENDING CONVENTION (R5-LIBC-01)` until a host of that OS assembles and runs it.

## 5.20 Lock-free bump allocator: CAS on one offset word, with the rules that make it correct (rows 21, 7, 31)

Spec row 21 (`std-mem-library.md` 3.1) gives the single-writer bump arena of 5.2; this block is the multi-thread form named in the same section (`ArenaAllocator::new_shared`, see the section 3.1.1 added there). One 64-bit offset word is advanced with `lock cmpxchg`; the chunk is `base + aligned_offset`. The block is a library: its stress driver is 6.18 of the group-E file, which spawns `clone3` threads (6.2) and audits every byte.

```asm
# Lock-free bump allocator over one region: arena_cas_* (ArenaCas, 128 bytes, 64-byte aligned)
#   +0 base (read-mostly)  +8 capacity (read-mostly)  +64 offset (the only hot word, alone on its cache line)
# The offset only ever grows between resets, so a plain lock cmpxchg loop is ABA-free; the order is Relaxed (x86: lock cmpxchg is a full barrier anyway).
.globl arena_cas_init, arena_cas_alloc, arena_cas_used, arena_cas_reset, arena_cas_release_top
.text
# rdi = arena*, rsi = base, rdx = capacity -> rax = 0
arena_cas_init:
    mov   qword ptr [rdi], rsi
    mov   qword ptr [rdi + 8], rdx
    mov   qword ptr [rdi + 64], 0
    xor   eax, eax
    ret

# rdi = arena*, rsi = size, rdx = alignment (power of two, > 0, relative to the ADDRESS, so base must be at least that aligned or the
# padding is computed from the real address as done here) -> rax = pointer | -12 (ENOMEM: exhausted, size > capacity, or any overflow) | -22 (EINVAL: bad alignment)
arena_cas_alloc:
    test  rdx, rdx
    jz    .Lbad_align
    lea   r11, [rdx - 1]
    test  r11, rdx
    jnz   .Lbad_align
    mov   rcx, r11
    not   rcx                          # rcx = ~(align - 1)
    mov   r8, qword ptr [rdi]          # base
    mov   r9, qword ptr [rdi + 8]      # capacity
    cmp   rsi, r9
    ja    .Loom                        # size > capacity: also keeps every sum below inside 2^64
    mov   rax, qword ptr [rdi + 64]    # cur = load(offset, Relaxed)
.Lretry:
    lea   r10, [r8 + rax]
    add   r10, r11
    jc    .Loom                        # align - 1 pushed the address past 2^64
    and   r10, rcx                     # aligned address
    sub   r10, r8                      # aligned offset
    add   r10, rsi                     # new offset = aligned offset + size
    jc    .Loom
    cmp   r10, r9
    ja    .Loom                        # no state is changed when the request does not fit
    lock cmpxchg qword ptr [rdi + 64], r10   # rax == cur ? offset = new : rax = offset
    jne   .Lretry                      # lost the race: rax already holds the fresh offset
    sub   r10, rsi
    lea   rax, [r8 + r10]              # aligned start of the chunk
    ret
.Loom:
    mov   rax, -12
    ret
.Lbad_align:
    mov   rax, -22
    ret

# rdi = arena* -> rax = bytes consumed (Relaxed load; a snapshot only while other threads allocate)
arena_cas_used:
    mov   rax, qword ptr [rdi + 64]
    ret

# rdi = arena* -> rax = 0. ONLY legal when no other thread can be inside arena_cas_alloc or still use a chunk (quiescent point, e.g. after a join):
# a plain store is enough there; a concurrent reset is the one way to break the ABA-freedom argument.
arena_cas_reset:
    mov   qword ptr [rdi + 64], 0
    xor   eax, eax
    ret

# rdi = arena*, rsi = end offset of MY last chunk (the value the allocation produced), rdx = offset to restore (my mark) -> rax = 1 released | 0 someone allocated after me
# Concurrent stack-discipline rewind: succeeds only while my chunk is still the top, so it never frees another thread's memory.
arena_cas_release_top:
    mov   rax, rsi
    lock cmpxchg qword ptr [rdi + 64], rdx
    sete  al
    movzx eax, al
    ret
```

Rules, each checked by the driver 6.18 or by a manual (the conversation this block was reviewed against got most of them wrong or left them out):

| Rule | Why | How it is checked |
| :--- | :--- | :--- |
| Alignment is of the **address**, padding is computed from `base + offset` | rounding the *size* up to 16 (as the reviewed source did) only keeps chunks 16-aligned if `base` is 16-aligned and every request is 16-aligned; a request for 64 bytes of alignment is simply not honoured. `mmap` memory is page-aligned, so any power of two up to 4096 needs no base adjustment | driver: alignments 1, 8, 16, 64, `misaligned=0` |
| `alignment` must be a power of two, `> 0` (`-22`) | `~(align - 1)` is only a mask for powers of two; `0` would underflow to all ones | edge cases at the top of 6.18: alignment 3 returns `-22` |
| Reject `size > capacity` **before** any addition, then test the carry of every sum (`jc`) and compare `new_offset > capacity` (never compare a pointer with the end) | `base + off + size` can wrap for hostile sizes (`size = 2^64 - 8` plus a small offset is a valid-looking small number); comparing offsets, not pointers, keeps all arithmetic below `2^64` | driver: size 100 on capacity 64 returns `-12`; alignment `2^63` returns `-12` (offset beyond capacity) |
| No state change on failure | the OOM exits happen before the `cmpxchg`; a failed request must not eat the remaining space or the next, smaller request would fail for no reason | driver: later smaller requests keep succeeding after `-12` (ok_allocs 120 7xx of 240 000 with a deliberately too small arena) |
| Memory order **Relaxed** is enough for the allocation itself; the *contents* need their own edge | two threads can never receive overlapping ranges because the RMW is atomic on one location; nothing about the chunk's bytes is published by it. Whoever hands the pointer to another thread must use a Release store / Acquire load (or a channel). On x86-64 `lock cmpxchg` is a full barrier, so the x86 driver cannot tell Relaxed from SeqCst; on AArch64 the compiler emits a plain `ldxr`/`stxr` loop (or `cas`) for Relaxed (compiled output in the AArch64 document 3.6) | AArch64 listing is clang output, assembled-only |
| **ABA**: the offset only grows between resets, so a value read by the loop can reappear only after `reset` or a rewind. A concurrent `reset` is therefore **forbidden**: call it only at a quiescent point (after the join). Concurrent release is allowed only in stack form, `arena_cas_release_top(end, mark)`: it succeeds iff the releasing thread's chunk is still the top, so it can never free another thread's memory, and a recurring value then means a recurring (identical) arena state | by construction; `arena_cas_release_top` returns `0` when someone allocated after the caller |
| Lock-free, **not** wait-free | a thread can lose the race forever in theory; the reviewed source called the loop "wait-free under low contention", which is not a progress class | measured below: per-thread cost grows with contenders |
| `ENOMEM` for every overflow, never wrap | all offsets stay `<= capacity`; no pointer is formed for a rejected request | driver tail check: no byte beyond the final cursor is ever written |

Measured on the host (Intel Xeon Gold 6230R VM, 6 vCPUs, 64-byte lines; foreign-language micro-benchmarks, 16-byte requests, 4,000,000 per thread, best of 1 run, so only ratios matter): a CAS bump costs 11.7 ns per allocation with one thread, 94 ns with two and 367 ns with four (the contended line bounces between cores and a failed `cmpxchg` repeats the work); a `fetch_add` bump (fixed alignment, no exact-fit test) costs 6.9 ns, 29 ns and 69 ns; a per-thread arena without atomics costs 1.1 ns at every thread count. Putting the offset on its own cache line away from `base`/`capacity` did **not** help (12.1 / 98.8 / 407 ns versus 11.7 / 94.2 / 367 ns for the shared line), because every allocating thread writes that line anyway: the padding rule that matters is between *different arenas' headers* and between per-thread data (next entry), not inside one shared header; the layout above still isolates the offset so that threads that only read `base`/`capacity` while others allocate do not take its invalidations (not measured separately). Consequence for the design: use per-thread arenas (no atomics) for hot paths, the shared CAS arena for cold or irregular producers, and a `fetch_add` arena only for fixed-alignment, fixed-size streams; the section 3.1.1 of `std-mem-library.md` states the choice.

Per-thread arenas and false sharing (same host, 4 threads, 24-byte headers adjacent in an array versus each header padded to 64 bytes, relaxed atomic cursor update each allocation): 17.3 ns versus 2.7 ns per allocation, a 6.4x loss from false sharing alone; with 2 threads 9.3 ns versus 2.5 ns. The same effect for plain counters (`lock xadd` on 8-byte slots at strides 8, 16, 32, 64, 128 and 256 bytes): 4 threads cost 67.1, 68.2, 48.8, 6.4, 6.5 and 6.5 ns per operation, so on this CPU a 64-byte stride already removes the penalty and 128 bytes buys nothing (the "128 on Intel servers" figure of `std-sync-library.md` 1.2 is a precaution for adjacent-line prefetch, not a measured need here; Apple M-series, POWER and A64FX have longer lines, see the table in 1.2 of that document).

Rewind and mark: `vt_arena_mark`/`vt_arena_rewind` of 5.2 are single-writer. For the shared arena the only safe concurrent forms are the stack-form `arena_cas_release_top` above and a quiescent `arena_cas_reset`; a generation counter in the marker (`ArenaMarker.generation` of the spec) is what lets a stale marker be rejected after a `reset`.

# 6. Verification record

| Check | Result |
| :--- | :--- |
| Every `asm` fence assembles with `as --64` after `.intel_syntax noprefix` | pass (`check_x86.py`, Section 8) |
| FNV known answers (`vt_fnv_selftest`) | pass: empty, `"a"` 64-bit, `"a"` 32-bit |
| `vt_sha256` (portable) against a reference SHA-256 | pass on lengths 0..199 and 4096, 65536, 1000003, 3000000 random bytes (padding boundaries 55/56/63/64 included) |
| `vt_sha256_compress_bmi` against the same reference | pass on lengths 0..199, 4096, 1000003 (host CPU has BMI1/BMI2) |
| `vt_sha256_compress_shani` | the host CPU has no SHA extensions, so the routine was not executed on hardware; its instruction sequence was executed by an interpreter built from the SDM pseudocode of `SHA256RNDS2`, `SHA256MSG1`, `SHA256MSG2`, `PSHUFB`, `PALIGNR`, `PBLENDW` and matched the portable compression on 50 random states and blocks. Run the same differential test on SHA-NI hardware before relying on it. |
| Arena, strings, util, atomics, futex, clock, `vt_err_*` | exercised by a native harness (alignment, overflow, rewind, overlap move, 64-bit parse boundary, `cmpxchg16b` success and failure, futex `-11` on value mismatch) |
| `vt_fs_*`, `vt_io_read_all` | pass: round trip, mode `100755` regardless of `umask`, `-27` when the file or pipe input exceeds the buffer, `-2` for a missing path, split pipe writes |
| `arena_cas_*` (5.20) with 4 `clone3` threads x 60000 requests, shadow-map audit (driver 6.18) | pass in 3 of 3 runs: 0 overlapping bytes, 0 corrupted bytes, 0 misaligned chunks, nothing written past the cursor, padding at most 63 bytes per request; the same driver with the `lock` prefix removed reports 4.4 to 6.0 million overlapping bytes (the audit detects lost updates); edge cases alignment 3 -> `-22`, size > capacity -> `-12`, alignment `2^63` -> `-12` |
| Memory-ordering litmus (6.19), futex mutex and spin lock under contention (6.20) | MP 0 violations in 20,000,000 rounds; SB with plain `mov` store `r0 = r1 = 0` in 4 of 4 runs, with `xchg` or `mov` + `mfence` 0 in 8,000,000 rounds; mutex counter exact (4,000,000) in 4 of 4 runs, the lock-less control loses 68 to 72 percent of the increments |
| `-EINTR` retry branches | present in every loop; not provoked in the harness (no signal injected) |
| `vt_dprintf` against the coreutils `printf` command | pass: more than 25000 random formats (seeds 1, 3, 7, 11, 12, 13; 0-8 conversions of `%s %c %d %ld %u %x %X %%` with flags `-` `0`, widths 1..40, `%s` precisions, boundary values `INT_MIN`, `INT_MAX`, `i64::MIN`, `i64::MAX`, `u32::MAX`), output byte-identical and the count printed on stderr equal to the byte length of the reference output (coreutils compares at `intmax_t` width, so the 32-bit conversions were fed only values in range and 64-bit ones use `l`) |
| `vt_dprintf` against the C library `snprintf` (called through a foreign-function interface from the test driver, not linked into the routine) | pass: 20 edge cases: null `%s` with no precision, `.3`, `.6` and a width (`(null)` / empty / `(null)` / padded), `%p` with value, null, `-` and width, `%lld`, `%zu`, `%jx`, `%d` of `2^32` (low 32 bits), `%u` and `%x` of `-1`, `%05s` (spaces), `%-05d` (`0` ignored), three `%c`, eight `%d` (four register and four stack values) |
| `vt_dprintf` buffer boundaries | pass: field widths 255, 256, 257, 300, 511, 512, 513, 1000, 4000 around the 256-byte buffer; 16 `write` calls for the 4000-column field (strace) |
| `vt_dprintf` error semantics | `%y`, a trailing `%`, `%.3d` and `%+d` return `-22` with the earlier bytes written (`ab` for `ab%y cd`); `> /dev/full` returns `-28`; closed stdout returns `-9` |
| `vt_fs_copy` | pass: `cmp` equal for 0, 1, 4095, 4096, 4097, 8192, 1048576 and 10000019 random bytes; `/dev/null` source gives 0 bytes; missing source `-2`; missing destination directory `-2`; destination a directory `-21`; `/dev/full` destination `-28`; mode `644` under `umask 0` (filter off); 3 `read` and 3 `write` calls for 4097 bytes (strace) |
| `vt_win_write_stdout` | assembled only (the host is Linux); frame checked by hand: `rsp % 16 == 0` at both calls (entry 8, `sub 56`), fifth argument at `[rsp + 32]`, caller home space reused for the spills |
| Textbook mini-printf, libc `printf`/`scanf` and `fopen` examples, raw read/write and raw `openat` sequences | assembled and run on the host to find the defects listed in 5.12 (the `fread` example prints correctly only because `.bss` is zero: its buffer is not terminated after a short read) |
| x86-32 `int 0x80` write and `exit_group` 252 | assembled with `as --32`, linked with `ld -m elf_i386`, executed (prints `ok`, status 0); the 32-bit libc example assembles but could not be linked (no 32-bit C runtime on the host) |
| `vt_fmutex_lock`/`vt_fmutex_unlock` (5.15) native stress test | pass: 1, 2, 8 and 32 threads, 1,000,000 lock/increment/unlock rounds each on a plain (non-atomic) shared counter: the counter equalled threads x 1,000,000 and the lock word ended at `0` every time. Cost on the build host (a 6-vCPU VM): 17.6-17.8 ns per lock+unlock pair with one thread (two locked instructions plus the loop), 61-65 ns per pair with 2, 8 and 32 threads; `strace -f -c` on 8 threads counted 35,425 `futex` calls (13,439 of them `-EAGAIN`) for 8,000,000 pairs, so about 99.6 % of the operations took the no-syscall path. glibc's own `pthread_mutex_lock` under `strace -f` used `FUTEX_WAIT_PRIVATE` with value 2 and `FUTEX_WAKE_PRIVATE` with count 1, the protocol implemented here |
| `vt_ctx_save`/`vt_ctx_restore`/`vt_ctx_switch` (5.16) | pass: save, 1000-frame deep recursion, restore returned `42` into the saving frame with callee-saved registers intact; `restore(0)` returned `1`; a coroutine ping-pong of 5,000,000 `vt_ctx_switch` round trips completed with the counter exactly 5,000,000 at 22.7-23.7 ns per round trip (two switches); entry stack was built so `rsp % 16 == 8` after the first `ret`. Not run: CET shadow-stack mode |
| `vt_brk`/`vt_heap_grow`/`vt_mmap_anon`/`vt_munmap` (5.17) | pass: grow, contiguous second grow, shrink to the original break, `-12` on a 64 TiB request with the break unchanged, raw `brk` returning the old break instead of `-errno`, aligned zero-filled mapping, double `munmap` success, `mmap(0)` gives `-22` (also under `setarch -R`, address layout fixed) |
| `vt_c_div`/`vt_c_ldiv`/`vt_c_abs`/`vt_c_has_single_bit`(`_blsr`) (5.18) | pass: 5,000,000 random pairs against libc `div`, `ldiv`, `abs` (including `INT_MAX` and `INT_MIN + 1` numerators and `INT_MIN` for `abs`), all 64 powers of two and 5,000,000 random 64-bit values against a reference for both `has_single_bit` forms; the naive `blsr`+`setz` form was assembled and returned `1` for `0` (wrong), which is why the zero test exists |
| glibc 2.43 facts used by 5.15-5.19 | `sizeof(FILE)` 216 and all `_IO_FILE` offsets, `sizeof(jmp_buf)` 200, disassembly of `__sigsetjmp`, `div`, `abs`, `feof_unlocked`, `_IO_feof`, `strace` of `malloc` (128 KiB `mmap` threshold, `brk(+0x21000)`), `remove` (`unlink`, then `rmdir`), `pthread_create` (`clone3`): recorded in the clib document, section 13 |
| Test build of the routine-plus-driver pairs | each fence is assembled to its own object with `.globl <routine>` prepended (labels are local to the object, so the driver and the routine may reuse `.Lret`, `.Lusage`) and linked with `ld` |

# 7. Gap list, SDM flags and inconsistencies

Cells flagged "verify against SDM Vol.2" (no encoding was guessed; every instruction that appears in a fence was assembled by `as`):

- CPUID bit positions less common than the ones in arch doc 5.1: `FSRM` (CPUID.7.0:EDX[4]), `ERMS` (EBX[9]), `WAITPKG` (ECX[5]), `PKU`/`OSPKE` (ECX[3], ECX[4]), `CLFLUSHOPT`/`CLWB` (EBX[23], EBX[24]), `F16C` (CPUID.1:ECX[29]), `MOVBE` (CPUID.1:ECX[22]), AVX-512 VBMI (CPUID.7.0:ECX[1]), `AVX512_BF16` (CPUID.7.1:EAX[5]). Rows 4, 9, 21, 22, 31, 37, 42.
- Cross-modifying code patch sequence for hook probes (row 18): SDM Vol. 3A 8.1.3.
- CET shadow-stack fix-ups `rdsspq`/`incsspq` for stackful routine switches (row 26) and the CET chapter number (row 3).
- `rdpmc` availability and CPUID leaf 0AH architectural perfmon fields (row 24).
- `TZCNT`/`LZCNT` zero-input behaviour on non-gated parts (rows 4, 22).
- AArch64 and RISC-V 64 rows of the I/O and variadic tables are not in this x86-64 folder; their rows and unassembled sequences live in `vetra-bootstrap-arch-aarch64.md` section 2.5 and the master matrix 16.1 (RISC-V is an extra target, not in `targets.md`).
- The Darwin, FreeBSD and Windows cells of 5.19, the Windows `_JUMP_BUFFER` row and the AArch64/RISC-V `jmp_buf` sizes of 5.16 are recalled, not run (no such host): `PENDING CONVENTION (R5-LIBC-01)`; `vt_ctx_switch` is valid only with CET shadow stacks off: `PENDING CONVENTION (R5-LIBC-05)`; whether the register-save pair is a language-level primitive is `PENDING CONVENTION (R5-LIBC-02)` (clib document 13.9).
- `vt_win_write_stdout` is assembled but never executed; the Windows x64 comparison in 5.14 is taken from the Microsoft x64 ABI document and arch doc 1.3.

Memory, atomics and threading additions (5.20, 6.17 to 6.21; owner: the sync, concurrency and mem specs):

- Not executed anywhere: the AArch64 and RISC-V sequences (`vetra-bootstrap-arch-aarch64.md` 3.6 is clang output, assembled only), and every non-Linux wait-on-address call (6.21 table). The missing positive control is an AArch64 or RISC-V run of a Relaxed message-passing test that shows violations; TSO cannot produce it.
- `PENDING CONVENTION (R5-MEM-01)`: API names for the fixed-alignment shared arena and the stack-form concurrent release (`std-mem-library.md` 3.1.1); `R5-MEM-02`: per-target cache-line sizes are not in `targets.md`; `R5-MEM-03`: RISC-V `SeqCst` mapping choice (`std-sync-library.md` 2.8); `R5-MEM-04`: blocking back-pressure policy for a full executor queue; `R5-MEM-05`: calibrated minimum grain constant of `parallel_for`; `R5-MEM-06`: canonical `$threading` key and the `SISE/SIME/MISE/MIME` glosses (`std-routines-library.md` 1.5).
- Findings against the reviewed source text: arena alignment rounded sizes instead of addresses; "wait-free" CAS loop; SeqCst loads and stores shown with a full fence on AArch64; `consume` listed as distinct; mutex lock listed without its unlock; futex numbers and `clone3` flags presented as fixed per OS (the Windows service index in particular changes per build); MISE defined as a systolic array; the pool destroyed while producers may still be inside `submit`. Each is corrected in the section named above.

Inconsistencies between spec documents and the x86-64 document, or among the master documents:

1. The master document (6.1, 14.4) and the multi-architecture table (row 16) place SHA-256 under `$std::hash`, but `std-hash-library.md` states that every `$std::hash` function is non-cryptographic and that SHA-2 lives in `$std::crypto::hash` (`std/crypto/std-crypto-hash-kdf-library.md`). This table keeps the seed SHA-256 under row 17 as the bootstrap helper and records the namespace conflict for the owner.
2. The arch document fences use NASM (`%ifdef`, `[mem]` without `ptr`); the phase-0 check here requires GNU `as` Intel syntax, so these snippets use `qword ptr`, `.ascii`, `.balign`; the instruction sequences are equivalent.
3. The multi-architecture table puts `$std::collections` and `$std::encoding` at "Stage 1/2". The Stage-0 symbol table (master 15.3) is a Stage 0 object, and only hex output is needed at Stage 1; this table says so row by row.
4. Master 3.1 defines `ERR_BOOT_002` for source over 4 MiB or codegen over 8 MiB; the `-27` (EFBIG) signal of `vt_io_read_all` / `vt_fs_read_file` is only the carrier of that condition, no new tag is created.
5. `std-mem-library.md` `ArenaAllocator::new` commits lazily and returns `Result[ArenaAllocator, MemError]`, while the seed arena maps eagerly and returns `-errno`; both obey the same bump rule (`align_up`, bound check, advance).
6. `std-io-library.md` section 2.3 declares `printf -> i32` and `fprintf -> i32` with no failure channel while `snprintf` in the strings library returns `Result[u64, StrError]`; `vt_dprintf` uses the C carrier (`-errno`) and the question is logged as `PENDING CONVENTION (R4-IO-01)` in the strings spec section 9.4.
7. `std-io-library.md` 8.3 says `WriteZero` has `error_code = 0`, while the seed write loop reports a zero-length write as `-5` (`Errc::IoError`); the two meet at the Stage-2 boundary (io 9.3), not unified here.

# 8. Coverage check

Group C covers 47 specifications: 33 in `docs/std/core/`, 12 in `docs/std/file/`, 2 in `docs/others/` (rows 1-33, 34-45, 46-47), computed by `python3 .dmp/.oth/round3/x86/tools/inventory.py` (`std/core` 33, `std/file` 12, `others` 2, total 47). Table rows: 47. `asm` fences: 21 (11 earlier + `vt_dprintf`, its driver, `vt_fs_copy`, its driver, `vt_win_write_stdout`, then `vt_fmutex_*` (5.15), `vt_ctx_*` (5.16), `vt_brk`/`vt_heap_grow`/`vt_mmap_anon`/`vt_munmap` (5.17), `vt_c_div` and its siblings (5.18), then the lock-free CAS arena `arena_cas_*` (5.20)). `vetra` fences: 1.

