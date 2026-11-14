# VETRA PHASE-0 x86-64 SEED CONTRACT: CONSTRUCT-TO-BYTES CONVERSION TABLE

- **NOTE**: This file is the language-level half of the x86-64 phase-0 conversion tables ([`00-index.md`](00-index.md)). It maps every construct that the phase-0 seed and the first self-hosted stages emit to the exact x86-64 instruction and its encoded bytes. The per-spec tables (files `10`..`50`) refer to these rows by section letter (A, B, C).
- **NOTE (computed, not typed)**: the "Encoded bytes" column was produced by assembling each instruction with GNU `as --64` (Intel syntax) and reading the bytes back with `objdump -d`; the generator is `.dmp/.oth/round3/x86/tools/gen_seed_table.py`. A construct whose encoding differs from the assembler output is a defect in this file, not in the assembler. Immediates, displacements and relative offsets shown are examples (for `rel32` forms the displacement is a placeholder that the fix-up of [`vetra-bootstrap-arch-x86-64.md`](../vetra-bootstrap-arch-x86-64.md) Section 2.2.4 patches).
- **NOTE (phase 0)**: "phase 0" is the Stage-0 assembly host compiler ([`vetra-asm-self-hosting-bootstrap.md`](../vetra-asm-self-hosting-bootstrap.md) Section 3) plus the `Vetra-0` subset it compiles (Section 2, Section 15). Sections A and B are the *complete* phase-0 emission set. Section C lists the x86-64 primitives that Stage 2 and later use for the rest of the language and the standard library; they are not emitted by the seed.
- **NOTE (execution class)**: Stage 0 and Stage 1 are seed-synchronous. In Stage 2 and later the only synchronous gates are the bounded commits of the Non-Blocking Contract ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 15.8, [`../../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Section 18.8): among the rows below these are `lock cmpxchg16b` (the `__pipeline__` slot commit), the `lock cmpxchg` publish of epochs, and `mfence`/`sfence` ordering points.

## Table of Contents
- [1. Register and frame contract](#1-register-and-frame-contract)
- [2. The conversion tables (A, B, C)](#2-the-conversion-tables-a-b-c)
- [3. Constructs with no direct seed encoding](#3-constructs-with-no-direct-seed-encoding)
- [4. Feature gating](#4-feature-gating)
- [5. Verification](#5-verification)

# 1. Register and frame contract

Full role table: [`vetra-bootstrap-arch-x86-64.md`](../vetra-bootstrap-arch-x86-64.md) Section 1.1. The rows below only restate what the encodings in Section 2 assume.

| Role | Register | Used by the rows |
| :--- | :--- | :--- |
| accumulator / left operand / return value | `RAX` | all of A |
| right operand / hash / symbol id | `RBX` | A operators |
| shift count, loop counter | `RCX` (`CL`) | A shifts, `load_u8(p + i)` index |
| divide high half, second argument | `RDX` | A divide, store source `DL` |
| SysV argument registers | `RDI, RSI, RDX, RCX, R8, R9` | A spill, B syscalls (4th syscall argument is `R10`, never `RCX`) |
| source buffer, symbol table, patch table, code write pointer | `R12, R13, R14, R15` | Stage-0 compiler state; the generated program uses `R13` only through `$buf` base arithmetic |
| frame pointer | `RBP` | all locals at `[rbp - 8*(1+slot)]`, parameters spilled at entry |
| `syscall` clobbers | `RCX`, `R11` | Section B |

Frames: no register-resident locals in the seed; every local, parameter and spilled temporary is a stack slot of 8 bytes. `RSP` is 16-byte aligned at every `call`.

# 2. The conversion tables (A, B, C)

### A. Vetra-0 operator set (master doc 2.1, arch doc 2.2.2)

| Construct / operation | Where it comes from | Intel-syntax instruction(s) | Encoded bytes (computed with GNU `as` + `objdump`) |
| :--- | :--- | :--- | :--- |
| load imm64 | `$var: int64 x <- 0x1122334455667788;` | `mov rax, 0x1122334455667788` | `48 B8 88 77 66 55 44 33 22 11` |
| load imm32 zero-extended | literal 0..2^32-1 | `mov eax, 0x12345678` | `B8 78 56 34 12` |
| load imm32 sign-extended | negative literal in int32 range | `mov rax, -5` | `48 C7 C0 FB FF FF FF` |
| `a + b` | `+` | `add rax, rbx` | `48 01 D8` |
| `a - b` | `-` | `sub rax, rbx` | `48 29 D8` |
| `a * b` | `*` | `imul rax, rbx` | `48 0F AF C3` |
| `a & b` | `&` | `and rax, rbx` | `48 21 D8` |
| `a | b` | `|` | `or rax, rbx` | `48 09 D8` |
| `a ^ b` | `^` | `xor rax, rbx` | `48 31 D8` |
| `a <&s n` | scalar shift left, count in CL | `shl rax, cl` | `48 D3 E0` |
| `a >&s n` logical | `uint64`/`uint8` | `shr rax, cl` | `48 D3 E8` |
| `a >&s n` arithmetic | `int64` | `sar rax, cl` | `48 D3 F8` |
| `-a` | unary minus | `neg rax` | `48 F7 D8` |
| `~a` | bitwise not | `not rax` | `48 F7 D0` |
| compare | `==` `!=` `<` ... (cmp, then setcc) | `cmp rax, rbx` | `48 39 D8` |
| `==` result | setcc + zero-extend | `sete al; movzx eax, al` | `0F 94 C0 0F B6 C0` |
| `!=` result |  | `setne al; movzx eax, al` | `0F 95 C0 0F B6 C0` |
| `<` signed |  | `setl al; movzx eax, al` | `0F 9C C0 0F B6 C0` |
| `<=` signed |  | `setle al; movzx eax, al` | `0F 9E C0 0F B6 C0` |
| `>` signed |  | `setg al; movzx eax, al` | `0F 9F C0 0F B6 C0` |
| `>=` signed |  | `setge al; movzx eax, al` | `0F 9D C0 0F B6 C0` |
| `<` unsigned | uint64 operands | `setb al; movzx eax, al` | `0F 92 C0 0F B6 C0` |
| `>=` unsigned | uint64 operands | `setae al; movzx eax, al` | `0F 93 C0 0F B6 C0` |
| `!a` | logical not | `test rax, rax; sete al; movzx eax, al` | `48 85 C0 0F 94 C0 0F B6 C0` |
| `&&` / `||` short-circuit test | test then branch | `test rax, rax` | `48 85 C0` |
| signed divide prelude | `//` and `%` (floor fix-up follows, arch doc 2.2.3) | `cqo; idiv rbx` | `48 99 48 F7 FB` |
| floor fix-up: sign test | (rem ^ divisor) < 0 | `test rdx, rdx; mov rcx, rdx; xor rcx, rbx` | `48 85 D2 48 89 D1 48 31 D9` |
| floor fix-up: adjust | quotient -= 1; rem += divisor | `dec rax; add rdx, rbx` | `48 FF C8 48 01 DA` |
| `load_u8(p + i)` | memory intrinsic | `movzx eax, byte ptr [rax+rcx]` | `0F B6 04 08` |
| `store_u8(p + i, v)` | memory intrinsic | `mov byte ptr [rax+rcx], dl` | `88 14 08` |
| `load_i64(p)` | memory intrinsic | `mov rax, qword ptr [rax]` | `48 8B 00` |
| `store_i64(p, v)` | memory intrinsic | `mov qword ptr [rax], rdx` | `48 89 10` |
| `addr_of(local)` | local address, disp8 | `lea rax, [rbp-16]` | `48 8D 45 F0` |
| local load, disp8 | `x` read | `mov rax, qword ptr [rbp-8]` | `48 8B 45 F8` |
| local store, disp8 | `x <- e;` | `mov qword ptr [rbp-8], rax` | `48 89 45 F8` |
| local load, disp32 | frames larger than 128 B | `mov rax, qword ptr [rbp-200]` | `48 8B 85 38 FF FF FF` |
| `$buf` element address | `name[i]`, base in R12-relative or absolute | `lea rax, [r13+rcx]` | `49 8D 44 0D 00` |
| `$struct` field | `s.f`, offset = 8 x index | `mov rax, qword ptr [rax+24]` | `48 8B 40 18` |
| function prologue | `$fn` entry | `push rbp; mov rbp, rsp; sub rsp, 64` | `55 48 89 E5 48 83 EC 40` |
| function epilogue / `$ret` |  | `leave; ret` | `C9 C3` |
| argument spill (SysV order) | parameters to frame slots | `mov qword ptr [rbp-8], rdi; mov qword ptr [rbp-16], rsi; mov qword ptr [rbp-24], rdx` | `48 89 7D F8 48 89 75 F0 48 89 55 E8` |
| push/pop temp | binary-operator temporaries | `push rax; pop rcx` | `50 59` |
| `call` (rel32) | `$fn` call (forward target, rel32 field patched later) | `call 1f` | `E8 2C 01 00 00` |
| `jmp` (rel32) | `$else`/`$break`/`$continue` (forced near form) | `jmp 1f` | `E9 2C 01 00 00` |
| `jcc` (rel32) | `$if`/`$while` condition false (forced near form) | `jz 1f` | `0F 84 2C 01 00 00` |

### B. Raw seed intrinsics (Linux x86-64; numbers in arch doc 2.1.1)

| Construct / operation | Where it comes from | Intel-syntax instruction(s) | Encoded bytes (computed with GNU `as` + `objdump`) |
| :--- | :--- | :--- | :--- |
| `$sys_read` | `read` = 0 | `mov eax, 0; syscall` | `B8 00 00 00 00 0F 05` |
| `$sys_write` | `write` = 1 | `mov eax, 1; syscall` | `B8 01 00 00 00 0F 05` |
| `$sys_close` | `close` = 3 | `mov eax, 3; syscall` | `B8 03 00 00 00 0F 05` |
| `$sys_mmap` | `mmap` = 9, flags in R10, fd -1 in R8, offset 0 in R9 | `mov eax, 9; xor edi, edi; mov edx, 3; mov r10d, 0x22; mov r8, -1; xor r9d, r9d; syscall` | `B8 09 00 00 00 31 FF BA 03 00 00 00 41 BA 22 00 00 00 49 C7 C0 FF FF FF FF 45 31 C9 0F 05` |
| `$sys_open` | `openat` = 257, RDI = AT_FDCWD (-100) | `mov rdi, -100; mov eax, 257; syscall` | `48 C7 C7 9C FF FF FF B8 01 01 00 00 0F 05` |
| `$sys_exit` | `exit_group` = 231 | `mov eax, 231; syscall` | `B8 E7 00 00 00 0F 05` |
| EINTR retry test | result in `[-4095,-1]` is -errno | `cmp rax, -4; je .+2` | `48 83 F8 FC 74 00` |

### C. Language-1 construct lowering primitives used from Stage 2 (SDM Vol. 2)

| Construct / operation | Where it comes from | Intel-syntax instruction(s) | Encoded bytes (computed with GNU `as` + `objdump`) |
| :--- | :--- | :--- | :--- |
| atomic fetch-add | `$atomic` add | `lock xadd qword ptr [rdi], rax` | `F0 48 0F C1 07` |
| atomic compare-exchange | `$atomic` CAS (compare in RAX) | `lock cmpxchg qword ptr [rdi], rdx` | `F0 48 0F B1 17` |
| atomic swap | exchange (implicitly locked) | `xchg qword ptr [rdi], rax` | `48 87 07` |
| 128-bit CAS (Ring-0 `__pipeline__` slot) | requires 16-byte alignment, CPUID.01H:ECX.CX16 | `lock cmpxchg16b xmmword ptr [rdi]` | `F0 48 0F C7 0F` |
| seq-cst fence | full barrier | `mfence` | `0F AE F0` |
| store fence / load fence | non-temporal ordering / speculation barrier | `sfence; lfence` | `0F AE F8 0F AE E8` |
| spin hint | `routine.yield` spin | `pause` | `F3 90` |
| cycle counter | `$measure` cycles (serialize with lfence first) | `lfence; rdtsc` | `0F AE E8 0F 31` |
| CPUID feature probe | leaf in EAX, subleaf in ECX | `cpuid` | `0F A2` |
| XCR0 read (OSXSAVE gate) | AVX/AVX-512/AMX state enabled? | `xgetbv` | `0F 01 D0` |
| population count / leading zeros / trailing zeros | needs POPCNT / LZCNT / BMI1 | `popcnt rax, rbx; lzcnt rax, rbx; tzcnt rax, rbx` | `F3 48 0F B8 C3 F3 48 0F BD C3 F3 48 0F BC C3` |
| bit scan (baseline) | no feature gate, undefined for 0 | `bsr rax, rbx; bsf rax, rbx` | `48 0F BD C3 48 0F BC C3` |
| byte swap | endian conversion | `bswap rax` | `48 0F C8` |
| branchless select | `$select` / min / max | `cmovl rax, rbx` | `48 0F 4C C3` |
| bulk copy / fill | `$mem` copy, zero (fast-string; ERMS) | `rep movsb; rep stosb` | `F3 A4 F3 AA` |
| secure wipe tail | `$secure_zero` is a loop of stores plus a compiler barrier | `mov qword ptr [rdi], 0; add rdi, 8` | `48 C7 07 00 00 00 00 48 83 C7 08` |
| CRC32C | SSE4.2 | `crc32 rax, rbx` | `F2 48 0F 38 F1 C3` |
| carry-less multiply | PCLMULQDQ (GHASH, CRC) | `pclmulqdq xmm0, xmm1, 0x11` | `66 0F 3A 44 C1 11` |
| AES round | AES-NI | `aesenc xmm0, xmm1` | `66 0F 38 DC C1` |
| SHA-256 rounds | SHA-NI | `sha256rnds2 xmm1, xmm2, xmm0` | `0F 38 CB CA` |
| wide multiply | BMI2 `mulx` (no flags) and ADX `adcx`/`adox` | `mulx rdx, rax, rbx; adcx rax, rbx; adox rcx, rdx` | `C4 E2 FB F6 D3 66 48 0F 38 F6 C3 F3 48 0F 38 F6 CA` |
| fused multiply-add | FMA3 | `vfmadd231ps ymm0, ymm1, ymm2` | `C4 E2 75 B8 C2` |
| AVX-512 masked add | AVX512F (opmask k1) | `vaddps zmm0{k1}{z}, zmm1, zmm2` | `62 F1 74 C9 58 C2` |
| clear upper YMM before legacy-SSE / calls | avoid transition penalty | `vzeroupper` | `C5 F8 77` |
| MXCSR control | default 0x1F80; never set FTZ/DAZ in deterministic code | `ldmxcsr dword ptr [rsp]; stmxcsr dword ptr [rsp]` | `0F AE 14 24 0F AE 1C 24` |
| CET landing pad | `$hardened` indirect-branch target | `endbr64` | `F3 0F 1E FA` |
| trap / debug break | `$breakpoint`, unreachable | `int3; ud2` | `CC 0F 0B` |
| indirect call / jump | vtable and `$match` jump tables | `call rax; jmp rax` | `FF D0 FF E0` |
| tail call | guaranteed tail position | `jmp rax` | `FF E0` |
| persistent-memory flush | `$vmem` durable store (CLWB then sfence) | `clwb byte ptr [rdi]` | `66 0F AE 37` |
| RDRAND / RDSEED | entropy (CF=1 means success) | `rdrand rax; rdseed rax` | `48 0F C7 F0 48 0F C7 F8` |
| PRNG-free timestamp-aux | RDTSCP returns core id in ECX | `rdtscp` | `0F 01 F9` |
| AMX tile config / zero (permission via arch_prctl 0x1023 first) | AMX | `ldtilecfg [rdi]; tilezero tmm0` | `C4 E2 78 49 07 C4 E2 7B 49 C0` |


# 3. Constructs with no direct seed encoding

These constructs appear in the specifications but are not part of `Vetra-0`; the seed rejects them (`ERR_BOOT_001`..`ERR_BOOT_016`, master doc Section 7) and Stage 2 lowers them with the primitives of Section C.

| Construct (spec) | Why it is not in the seed | Stage-2 x86-64 lowering (primitives of Section C) |
| :--- | :--- | :--- |
| `$async` / `$handle[T]` / `await` (conventions, engines) | needs a scheduler and a heap | fibers + `lock cmpxchg` completion flag; `futex` (syscall 202) only for parking; no thread ever blocks on a join (NB-03) |
| `$stmac` state machines | needs structs-as-values and enums | active-state pointer replaced by `lock cmpxchg` (one commit); transitions are indirect `jmp` through a table |
| generics `$list[T]`, traits, closures `$lambda` | monomorphization needs the full type pass | one specialised copy per instantiation (call/jmp rel32 to the copy); closures are a `{code, env}` pair and `call rax` |
| `$match` / `$switch` | needs pattern compilation | compare chain or a jump table (`jmp [table + rax*8]`, bounds check first) |
| `$try` / errors as `Result[T, E]` | needs enum layout | tag in `RDX`, payload in `RAX` for two-word returns; no unwinding tables in the seed |
| floats `f32`/`f64` | seed has integers only | SSE2 scalar (`addss/addsd`, `mulss/mulsd`), AVX FMA when `CPUID.07H` says FMA; MXCSR default `0x1F80` |
| SIMD, tensors, matrices | no vector types in the seed | AVX2/AVX-512, AMX; gated by Section 4 |
| `$vmem` tiers | needs the memory engine | `mmap` (9) / `mprotect` (10) / `madvise`; durable tier uses `clwb` + `sfence` |
| inline assembly, `$extern "C"` | needs the foreign-call thunk | SysV thunk: `RDI,RSI,RDX,RCX,R8,R9`, `AL` = vector-register count for variadics, 16-byte alignment, `call rax` |

# 4. Feature gating

Every Section C row that needs more than baseline x86-64 (SSE2) is emitted behind a runtime or build-time gate. The gate is a `cpuid` probe in the output program's start-up (Stage 2) or a `--mcpu` build flag; the seed itself uses only baseline x86-64 plus `syscall`.

| Needs | CPUID leaf / bit | OS state gate (`xgetbv`, `XCR0`) |
| :--- | :--- | :--- |
| `cmpxchg16b` | leaf 1, ECX bit 13 | none |
| `popcnt` | leaf 1, ECX bit 23 | none |
| SSE4.2 `crc32` | leaf 1, ECX bit 20 | none |
| AES-NI, `pclmulqdq` | leaf 1, ECX bits 25, 1 | none |
| AVX, FMA | leaf 1, ECX bits 28, 12 | `XCR0` bits 1 and 2 |
| BMI1, AVX2, BMI2, ADX | leaf 7 subleaf 0, EBX bits 3, 5, 8, 19 | AVX2 needs `XCR0` bits 1 and 2 |
| SHA-NI | leaf 7 subleaf 0, EBX bit 29 | none |
| AVX-512F | leaf 7 subleaf 0, EBX bit 16 | `XCR0` bits 5, 6, 7 |
| RDSEED | leaf 7 subleaf 0, EBX bit 18 | none |
| CLWB | leaf 7 subleaf 0, EBX bit 24 | none |
| CET (`endbr64`) | leaf 7 subleaf 0, EDX bit 20 (IBT) | OS enables it |
| AMX | leaf 7 subleaf 0, EDX bits 22, 24, 25 | `XCR0` bits 17, 18 and `arch_prctl(0x1023)` permission |
| `lzcnt` | leaf 0x80000001, ECX bit 5 | none |
| RDRAND | leaf 1, ECX bit 30 | none |

Bit positions are the manual's (SDM Vol. 2A, `CPUID`); a bit that is wrong would be a defect to fix here, and the encodings above do not depend on them.

# 5. Verification

- Re-run `python3 .dmp/.oth/round3/x86/tools/gen_seed_table.py` and diff its output against Section 2: they must be identical.
- Run `python3 .dmp/.oth/round3/x86/tools/check_x86.py`: every ```asm fence in this folder must assemble, and every document under `docs/` must have a row in one of the group tables.
- Golden-table check of the master doc (two independent assemblers and disassemblers) remains the normative check for the emitted byte sequences ([`vetra-bootstrap-arch-x86-64.md`](../vetra-bootstrap-arch-x86-64.md) Section 10).
