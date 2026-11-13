# VETRA ASSEMBLY-ROOTED SELF-HOSTING BOOTSTRAP SPECIFICATION (x86-64, ARM64, GPU, TPU, SoC)

- **NOTE**: This specification defines the complete, trust-minimized **6-step self-hosting bootstrap architecture** for Vetra, eliminating any C, Python, or Rust host-compiler dependency by writing the **Stage-0 Host Compiler directly in base x86-64 (CISC) and ARM64 / AArch64 (RISC) assembly**, then bootstrapping through `Vetra-0` (Language-0) to full self-hosting `Vetra-1` (Language-1) with bit-identical `Stage 2 == Stage 3` SHA-256 verification across **7 target hardware architectures**: x86-64, ARM64, NVIDIA GPU (PTX), AMD GPU (CDNA/RDNA), Intel GPU (Xe), Google TPU (V4/V5/V6), and Heterogeneous SoCs (Apple Silicon ANE/AMX, Qualcomm Hexagon HVX).
- **NOTE**: See [`vetra-codebase-scaffolding.md`](vetra-codebase-scaffolding.md) for the full `vetra/` workspace layout and [`compilation-engine.md`](../engines/compilation-engine.md) for the full AOT/JIT compiler pipeline.
- **NOTE**: Dedicated Architecture & Assembly Specifications:
  - x86-64 CISC Architecture: [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md)
  - ARM64 / AArch64 RISC Architecture: [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md)
  - GPU Architectures (NVIDIA PTX, AMD CDNA/RDNA, Intel Xe): [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md)
  - Google TPU & Heterogeneous SoC Architectures: [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md)
- **NOTE**: Exhaustive 1-to-1 Bootstrap Conversion Tables (All 181 Specifications across the Repository):
  - `std/core` (32) & `std/file` (12): [`vetra-bootstrap-tables-std-core-file.md`](vetra-bootstrap-tables-std-core-file.md)
  - `std/math` (17) & `std/ml-dl` (15): [`vetra-bootstrap-tables-std-math-mldl.md`](vetra-bootstrap-tables-std-math-mldl.md)
  - `std/systems` (9), `net` (4), `db` (5), `crypto` (9), `science` (7): [`vetra-bootstrap-tables-std-sys-net-db-sci.md`](vetra-bootstrap-tables-std-sys-net-db-sci.md)
  - `std/backend` (6), `devtools` (7), `graphics_flow` (3), `graphs` (3): [`vetra-bootstrap-tables-std-backend-dev-graph.md`](vetra-bootstrap-tables-std-backend-dev-graph.md)
  - `cli` (3), `conventions` (17), `engines` (16), `non-std` (16): [`vetra-bootstrap-tables-cli-conv-eng-nonstd.md`](vetra-bootstrap-tables-cli-conv-eng-nonstd.md)
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx__`) is **strictly forbidden** in `Vetra-0`, `$fn`, `$cls`, `$struct`, `$trait`, `$stmac`, `$export`, and normal expressions (`E0801`–`E0810`).
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).

---

# 1. 6-STAGE SELF-HOSTING BOOTSTRAP PIPELINE & `$BootstrapStageFSM`

```text
[Step 1] Define Vetra-0 (Language-0): minimal variables, arithmetic, loops, $struct, $fn, raw syscalls
    │
    ▼
[Step 2] Write Stage-0 Host Compiler in Base Assembly: stage0_x86_64.asm & stage0_aarch64.s
    │    (compiles Vetra-0 -> native ELF64 / PE32+ / Mach-O machine code directly)
    ▼
[Step 3] Write Stage-1 Bootstrap Compiler in Vetra-0: stage1_boot.vtra
    │    (implements full Vetra Phase-0, lexer, AST, $stmac, anti-dunder, VIR, x86_64 & aarch64 backends)
    ▼
[Step 4] Compile stage1_boot.vtra using Stage-0 ASM Host -> standalone native `stage1_vetrac`
    │
    ▼
[Step 5] Write Final Compiler in Full Vetra (Language-1): compiler/ + engines/ + std/ + non_std/
    │    (uses $cls, $trait, $stmac, $pl/$ppl, $routine*, $vmem 5-tier, $borrow_checker, $std::*)
    ▼
[Step 6] Self-Hosting Verification:
         `stage1_vetrac` compiles Final Compiler -> `stage2_vetrac`
         `stage2_vetrac` compiles Final Compiler -> `stage3_vetrac`
         Verify sha256(stage2_vetrac) == sha256(stage3_vetrac) -> Retire Stage-0 ASM Host!
```

## 1.1 `$BootstrapStageFSM` (`$stmac`)
```vetra
$struct: $state_lang0_spec { $var: grammar_frozen: bool; $var: syscall_count: uint32; }
$struct: $state_stage0_asm { $var: arch: string; $var: host_sha256: string; }
$struct: $state_stage1_boot { $var: vetra0_loc: uint32; $var: stage1_bin_sha256: string; }
$struct: $state_stage2_full { $var: stage2_bin_sha256: string; }
$struct: $state_stage3_verified { $var: stage3_bin_sha256: string; $var: bit_identical: bool; }
$struct: $state_bootstrap_failed { $var: err_code: string; $var: stage_id: uint8; }

$stmac: $BootstrapStageFSM {
    $states: [
        $state_lang0_spec, $state_stage0_asm, $state_stage1_boot,
        $state_stage2_full, $state_stage3_verified, $state_bootstrap_failed
    ];
    $initial: $state_lang0_spec;
    $transitions: [
        $state_lang0_spec -> $state_stage0_asm,
        $state_stage0_asm -> $state_stage1_boot,
        $state_stage1_boot -> $state_stage2_full,
        $state_stage2_full -> $state_stage3_verified,
        $state_stage0_asm -> $state_bootstrap_failed,
        $state_stage1_boot -> $state_bootstrap_failed,
        $state_stage2_full -> $state_bootstrap_failed
    ];
}
```

---

# 2. STEP 1 — CORE LANGUAGE SUBSET `Vetra-0` (LANGUAGE-0)

`Vetra-0` is kept **extremely minimal** so a single-pass assembly host compiler can translate it directly to x86-64 and AArch64 machine code without heap garbage collection, complex type inference, or SSA optimization.

## 2.1 Allowed `Vetra-0` Constructs
| Feature Category | Exact `Vetra-0` Syntax | Lowering Guarantee |
| :--- | :--- | :--- |
| **Primitive Types** | `int64`, `uint8`, `bool`, `ptr` (64-bit address), `void` | Fits cleanly in one 64-bit GPR (`RAX..R15` / `X0..X30`) |
| **Aggregates** | `$struct: Name { $var: field: Type; ... }` (POD only, 8-byte aligned fields) | Fixed compile-time field offsets; zero vtables |
| **Byte Buffers** | `$buf: name[N]: uint8` (stack or static `.bss` byte array) | Direct `[base + idx]` addressing |
| **Variables** | `$var: x: int64 = expr;` | Stack slot `[RBP - offset]` (x86-64) or `[X29, #-offset]` (ARM64) |
| **Functions** | `$fn: name(p1: T1, ...) -> Ret { ... $ret expr; }` | Up to 6 args in SysV / 4 in Win64 / 8 in AAPCS64 |
| **Control Flow** | `$if (cond) { ... } $else { ... }`, `$while (cond) { ... }`, `$break;`, `$continue;` | Direct forward/backward 32-bit relative jump patching |
| **Operators** | `+`, `-`, `*`, `/`, `%`, `&`, `|`, `^`, `<<`, `>>`, `==`, `!=`, `<`, `<=`, `>`, `>=`, `!` | 1-to-1 ALU / `cmp` + `setcc` / `cset` |
| **Raw I/O Intrinsics** | `$sys_open`, `$sys_read`, `$sys_write`, `$sys_close`, `$sys_mmap`, `$sys_exit` | Direct `syscall` (Linux) / Win64 API thunk / `svc #0` (ARM64) |

## 2.2 Forbidden in `Vetra-0` (Deferred to `Language-1`)
- No `$cls`, `$trait`, `$stmac`, `$routine*`, `$pl`/`$ppl`, generics, closures, exceptions, `$vmem` tiering, or Phase-0 `__xxx__` tokens.
- No asynchronous dispatch, non-blocking page-fault handlers, or interrupt-driven scheduling: `Vetra-0` runs strictly synchronous, deterministic, and single-threaded.

## 2.3 Minimal `Vetra-0` Program Example
```vetra
$struct: Slice {
    $var: data: ptr;
    $var: len: int64;
}

$fn: hash_fnv1a(buf: ptr, n: int64) -> int64 {
    $var: h: int64 = -3750763034362895579;
    $var: i: int64 = 0;
    $while (i < n) {
        $var: b: int64 = load_u8(buf + i);
        $var: h = (h ^ b) * 1099511628211;
        $var: i = i + 1;
    }
    $ret h;
}
```

## 2.4 Synchronous Seed Execution vs. Hyper-Async Runtime Invariant
Stage 0 (`stage0_x86_64.asm` / `stage0_aarch64.s`) and Stage 1 (`stage1_boot.vtra`) operate strictly as **single-threaded, synchronous execution environments** with serialized instruction retirement. This synchronous foundation is an indispensable invariant for bootstrap correctness: it guarantees that initial tokenization, symbol resolution, and binary generation produce bit-identical, race-free binaries (`stage1_vetrac` and `stage2_vetrac`). Upon reaching Stage 2+, `stage1_vetrac` compiles the full **Hyper-Async Execution Engine** (`vetra/engines/execution/`), which retains **only** minimal Vetra-internal and backend-necessary synchronous gates (top-half ISR ack, atomic `__pipeline__` waitlist slot commit, TLB/page-table commits, capability traps, key zeroization, and strict checkpoint/WAL barriers) while running everything else asynchronously via `$intr`, `$intr_cycle`, `$async`, and `$handle[T]`.

---

# 3. STEP 2 — STAGE-0 HOST COMPILER IN BASE x86-64 & ARM64 ASSEMBLY

Instead of C, Python, or Rust, the **Stage-0 Host Compiler** (`stage0_x86_64.asm` and `stage0_aarch64.s`) is written directly in minimal, auditable assembly (~2,000 instructions per ISA) and assembled once into a native host binary (`stage0_host`).

## 3.1 Memory Map & Fixed Bump Arena Layout
On startup, Stage-0 allocates four contiguous virtual regions via `mmap` (Linux/macOS) or `VirtualAlloc` (Windows):
1. **Source Buffer (`4 MiB`)**: Reads input `.vtra` file linearly.
2. **Symbol & Struct Table (`2 MiB`)**: Fixed 64-byte records (`name_hash: u64`, `kind: u64`, `offset_or_addr: u64`, `size: u64`, `param_count: u64`).
3. **Codegen Buffer (`8 MiB`)**: Direct machine-code byte stream emitted left-to-right; forward call/branch fixups recorded in a 1 MiB patch table.
4. **Data / `.rodata` Buffer (`2 MiB`)**: String literals and static `$buf` tables.

## 3.2 Base x86-64 Assembly Architecture (`vetra/bootstrap/stage0/stage0_x86_64.asm`)
- **Calling Convention**: Supports both System V AMD64 (`RDI, RSI, RDX, RCX, R8, R9`) and Win64 (`RCX, RDX, R8, R9`) via assemble-time `%ifdef WIN64`.
- **Core Kernels**:
  - `lexer_next_token`: Scans UTF-8 source in `R12` (cursor), classifies `$fn`, `$var`, `$struct`, `$if`, `$else`, `$while`, `$ret`, identifiers, integers, and operators into `RAX` (token kind) and `RBX` (token value/hash).
  - `emit_prologue` / `emit_epilogue`: Emits `55 48 89 E5 48 81 EC <imm32>` (`push rbp; mov rbp, rsp; sub rsp, frame`) and `48 89 EC 5D C3` (`mov rsp, rbp; pop rbp; ret`).
  - `emit_binop`: Emits `48 01 D8` (`add rax, rbx`), `48 29 D8` (`sub rax, rbx`), `48 0F AF C3` (`imul rax, rbx`), `48 99 48 F7 FB` (`cqo; idiv rbx`), `48 39 D8` (`cmp rax, rbx`).
  - `emit_elf64_or_pe32`: Prepends deterministic 64-byte `Elf64_Ehdr` + `Elf64_Phdr` (`PT_LOAD`, `R+X` code / `R+W` data) or PE32+ DOS/NT headers, resolves all forward relocation slots, and writes the runnable output executable via `sys_write`.

```nasm
; Snippet: Stage-0 x86-64 Machine-Code Emitter Primitive (stage0_x86_64.asm)
; Inputs: R15 = codegen write pointer, AL = opcode byte / EAX = imm32
emit_u8:
    mov byte [r15], al
    inc r15
    ret

emit_rex_w_op_rax_rbx:          ; Emits 48 <op> D8 (e.g., 0x01=ADD, 0x29=SUB)
    mov byte [r15], 0x48
    mov byte [r15 + 1], al
    mov byte [r15 + 2], 0xD8
    add r15, 3
    ret
```

## 3.3 Base ARM64 / AArch64 Assembly Architecture (`vetra/bootstrap/stage0/stage0_aarch64.s`)
- **Calling Convention**: Strict **AAPCS64** (`X0–X7` args/returns, `X29` FP, `X30` LR, 16-byte stack alignment).
- **Fixed 32-bit Instruction Encoding**: Every instruction emitted into the codegen buffer (`X20`) is a single 4-byte little-endian `uint32` (`str w0, [x20], #4`):
  - `emit_prologue`: `stp x29, x30, [sp, #-16]!` (`0xA9BF7BFD`), `mov x29, sp` (`0x910003FD`), `sub sp, sp, #frame`.
  - `emit_movz_imm64`: Encodes 64-bit constants with up to 4 `movz`/`movk` (`hw = 0..3`) instructions.
  - `emit_binop`: `add x0, x1, x0` (`0x8B000020`), `sub x0, x1, x0` (`0xCB000020`), `mul x0, x1, x0` (`0x9B007C20`), `sdiv x0, x1, x0` (`0x9AC00C20`), `cmp x1, x0` (`0xEB00003F`).
  - `emit_b_cond` / `emit_bl`: Encodes PC-relative `imm19` (`b.<cond>`) and `imm26` (`bl`) branch offsets and patches forward jump tables.
  - `emit_elf64_aarch64`: Writes `EM_AARCH64` (`0xB7`) ELF64 executable or Mach-O `arm64` binary.

```gas
// Snippet: Stage-0 AArch64 32-bit Instruction Emitter Primitive (stage0_aarch64.s)
// Inputs: X20 = codegen write pointer, W0 = 32-bit encoded AArch64 instruction
emit_insn32:
    str w0, [x20], #4
    ret

emit_add_x0_x1_x0:              // 0x8B000020 = ADD X0, X1, X0
    movz w0, #0x0020
    movk w0, #0x8B00, lsl #16
    b emit_insn32
```

---

# 4. STEPS 3 & 4 — STAGE-1 BOOTSTRAP COMPILER (`stage1_boot.vtra` IN `Vetra-0`)

## 4.1 Writing `stage1_boot.vtra` Strictly in `Vetra-0`
`vetra/bootstrap/src/stage1_boot.vtra` is authored using **only** `Vetra-0` constructs (`$struct`, `$var`, `$fn`, `$while`, `$if`, `$buf`, `$ret`), yet implements the **full Vetra compilation pipeline**:
1. **Phase-0 Engine**: Closed `__xxx__` registry, `12`/`28`/`60`-char inner-length check (`E0806`), legacy dunder ban (`E0807`), and pre-AST evaluation.
2. **Full Vetra Lexer & Parser**: All `$` sigils, `@cfg`, `$cls`, `$trait`, `$stmac`, `$pl`/`$ppl`, `$routine*`, `$import`/`$export`, arbitrary-width types.
3. **Full Semantic Checker**: `$stmac` `$struct: $state_*` verification (`E4001`), anti-dunder `$_` / `_$` checks (`E0809`/`E0810`), `$export` guard (`ERR_MOD_501`), and borrow-lite `$own`/`$move` (`E0382`).
4. **SSA VIR & Dual Backends**: Lowers AST to SSA VIR and emits deterministic ELF64 / PE32+ / Mach-O binaries for both `x86_64` and `aarch64`.

## 4.2 Step 4 Execution (Compiling `stage1_boot.vtra` with Stage-0 ASM)
```text
# x86-64 host:
$ ./stage0_host_x86_64 ./vetra/bootstrap/src/stage1_boot.vtra -o ./build/stage1_vetrac

# ARM64 host:
$ ./stage0_host_aarch64 ./vetra/bootstrap/src/stage1_boot.vtra -o ./build/stage1_vetrac
```
At this point, `./build/stage1_vetrac` is a **native compiler written in Vetra, compiled by Vetra's ASM seed**, capable of compiling full `Language-1` Vetra codebases.

---

# 5. STEP 5 — FINAL COMPILER IN FULL VETRA (`Language-1`)

Using `stage1_vetrac`, Vetra compiles the complete production codebase defined in [`vetra-codebase-scaffolding.md`](vetra-codebase-scaffolding.md):
- `vetra/phase0/`, `vetra/compiler/`, `vetra/engines/` (including `$vmem`, `vetragot`, async clones, ECC/hot checkpointing, WUBE, `$borrow_checker`, `$vm`, `$dbg`), `vetra/std/` (124 packages), and `vetra/non_std/` (16 packages).
- Full `Language-1` features are now active: `$cls`, `$trait`, `$stmac`, `$routine*`, `$pl`/`$ppl`, `if $comptime`, `$spec` generics, and 5-tier `$vmem` execution.

---

# 6. STEP 6 — THE SELF-HOSTING TEST (`Stage 2 == Stage 3`) & RETIRING STAGE-0 ASM

## 6.1 Bit-Exact Self-Hosting Verification Protocol
```text
# 1. Compile the Final Full-Vetra Compiler using Stage-1 (`Vetra-0` compiler):
$ ./build/stage1_vetrac build --workspace ./vetra/registrar.pkg.yml --profile=$bootstrap -o ./build/stage2_vetrac

# 2. Recompile the exact same Final Full-Vetra Compiler source using Stage-2:
$ ./build/stage2_vetrac build --workspace ./vetra/registrar.pkg.yml --profile=$bootstrap -o ./build/stage3_vetrac

# 3. Verify bit-identical deterministic output (zero timestamps, canonical symbol/section order):
$ sha256sum ./build/stage2_vetrac ./build/stage3_vetrac
# PASS iff sha256(stage2_vetrac) == sha256(stage3_vetrac) on BOTH x86_64 and aarch64!
```

## 6.2 Retiring the Stage-0 Assembly Host Compiler
Once `sha256(stage2_vetrac) == sha256(stage3_vetrac)` passes on both `x86_64` and `aarch64` (including cross-bootstrap `x86_64 -> aarch64 -> x86_64` round-trip), Vetra is **100% self-hosting**. The Stage-0 ASM Host binaries are retired from active build dependencies; future releases bootstrap directly from the previous verified `vetrac` binary.

---

# 7. BOOTSTRAP ERROR CODES (`ERR_BOOT_001`–`ERR_BOOT_016`)

| Error Code | Stage | Condition |
| :--- | :--- | :--- |
| `ERR_BOOT_001` | Step 1 / 2 | Unsupported `Language-1` construct (`$cls`/`$stmac`/`__xxx__`) used inside `Vetra-0` source |
| `ERR_BOOT_002` | Step 2 | Stage-0 ASM arena exhaustion (`> 4 MiB` source or `> 8 MiB` codegen buffer) |
| `ERR_BOOT_004` | Step 2 | Unresolved forward symbol or branch target offset overflow in Stage-0 ASM |
| `ERR_BOOT_006` | Step 2 | Unsupported host OS/ABI target in Stage-0 ELF64 / PE32+ / Mach-O emitter |
| `ERR_BOOT_008` | Step 4 | `stage1_boot.vtra` compilation failed or produced non-executable Stage-1 binary |
| `ERR_BOOT_010` | Step 5 | Stage-1 failed to lower `Language-1` (`$cls`/`$stmac`/`$pl`/`phase0`) in `vetra/compiler/` |
| `ERR_BOOT_012` | Step 6 | **Self-Hosting Mismatch**: `sha256(stage2_vetrac) != sha256(stage3_vetrac)` (non-deterministic emission) |
| `ERR_BOOT_014` | Step 6 | Cross-architecture `x86_64 <-> aarch64` bootstrap parity mismatch |
| `ERR_BOOT_016` | Step 6 | Missing or corrupted `Stage 2` / `Stage 3` attestation seal |

---

# 8. FIRST-TIME PRE-BOOTSTRAP CONVERSION TABLE (ZERO-HOST-COMPILER SEED RULES)

Before `stage1_vetrac` exists, **only** `stage0_x86_64.asm` / `stage0_aarch64.s` and the minimal `Vetra-0` subset exist. Every high-level Vetra construct, Phase-0 token, runtime engine, and ABI primitive must convert into a **zero-dependency `Vetra-0` or raw-assembly seed form**:

| Domain | `Language-1` / High-Level Construct | First-Time Pre-Bootstrap `Vetra-0` / Stage-0 ASM Conversion | Stage-1+ Self-Hosted Target |
| :--- | :--- | :--- | :--- |
| **Phase-0 & Directives** | `__xxx__` Phase-0 tokens, `@cfg`, `$iffn`/`$ifcls` | **Stripped / hard-coded** as literal `int64` constants or `#` build-flag branches in `stage1_boot.vtra` | Full `vetra/phase0/` AST evaluator (`E0806`–`E0808`) |
| **Modules & Exports** | `$import`, `$export`, `$pkg` workspaces | **Single-file flat concatenation** (`stage1_boot.vtra`) with globally unique `$fn` / `$struct` names | `$import`/`$export` resolver + `ERR_MOD_501` |
| **Objects & Traits** | `$cls`, `$trait`, `$impl`, vtables, `$@` decorators | **POD `$struct` + explicit `$fn(self: ptr, ...)`** first-argument passing; no dynamic dispatch | Full `$cls` vtables, `$trait` monomorphization, `$dec` AST weaving |
| **State Machines** | `$stmac` with `$state_*` structs & transitions | **`int64 state_id` tag + `$while` + `$if/$else` dispatch** over POD `$struct` state payloads | Atomic `ActiveStatePointer` swap across 11 `$stmac` models (`E4001`) |
| **Containers** | `$arr`, `$list`, `$dict`, `$set`, `$queue`, `$tree`, `$graph` | **Fixed `$buf[N]: uint8`** or **POD `$struct Slice { ptr data; int64 len; }`** + open-addressed `int64` hash table over `$sys_mmap` arena | Dynamic `$std::collections`, `$std::trees`, `$std::graphs` |
| **Memory & `$vmem`** | 5-tier `$vmem`, `$borrow_checker`, `$own`/`$move`, `$dfrag` | **Static `.bss` + monotonic `$sys_mmap` bump arena** (no `free`, no GC, manual `ptr` offsets) | 5-tier `$vmem`, `__vetragot__`, NLL `$borrow_checker`, `MPK`/`PKEY` |
| **Control Flow & Loops** | `$for`, `$match`, `$try`/`$catch`, `$defer`, `$saga` | **`$while (cond)` + `$if/$else`** + explicit `int64 err_code` return values (`0` = ok, `< 0` = error) | Full CFG, Tarjan SCC, `$try`/`$catch`, LIFO `$defer` unwind |
| **Strings & Formatting** | `str` UTF-8, interpolation, `$std::strings`, `$std::regex` | **`Slice { ptr data; int64 len; }` raw byte loops** with ASCII byte comparisons (`uint8`) | SIMD UTF-8 `str`, DFA regex engine, formatters |
| **Concurrency & Async** | `$routine*`, `$chan<T>`, `$tc`, `$async_shadow_ring` | **Single-threaded sequential execution** (zero threads, zero locks, zero IRQ handlers) | H-T-W-R Chase-Lev `$tc`, Vyukov `$chan<T>`, `$async_shadow_ring` |
| **Ring-0 `__pipeline__`** | Internal Ring-0 PB-FCFE waitlist pipeline for async surges | **Sequential in-place dispatch**; all instructions retire immediately before next instruction | Ring-0 `__pipeline__` supervisor with deadlock avoidance & PB-FCFE prioritization |
| **Predictive Lookahead** | Multi-step `$spec_predict` ($K=4$), MPU pre-arming, zero-loss cache | **No branch speculation**; direct sequential evaluation of condition | Asynchronous `AsyncLookaheadEngine`, MPU tile pre-arming & near-miss retention |
| **Rate Limiter & Worker Pools** | Token-bucket rate limiter, elastic worker pools, OS giveaway | **Static single process**; no worker spawning or rate throttling | Hardware-paced token-bucket limiter, elastic worker auto-scaling & OS giveaway |
| **Free-Only `$vmem`** | Strict free-memory invariant, zero illegal host access (`E8309`) | **Fixed OS `mmap` allocation**; single monotonic bump pointer | 5-tier `$vmem` probing exclusively unallocated free physical memory |
| **Catastrophic Fallback** | Deterministic lock-step synchronous fallback mode on fatal IRQ/fault | **Already synchronous**; fatal errors immediately call `$sys_exit(1)` | Dynamic asynchronous-to-synchronous mode shift & hot checkpoint flush (`E8314`) |
| **Syscalls & I/O** | `$std::io`, `$std::fs`, `$std::process` | **6 raw intrinsics**: `$sys_open`, `$sys_read`, `$sys_write`, `$sys_close`, `$sys_mmap`, `$sys_exit` (`syscall` / `svc #0` / Win64 thunk) | Full `$std::io`, `$std::fs`, async `io_uring`/IOCP |
| **ABI & Binary Emission** | VIR SSA, register allocation, ELF64/PE32+/Mach-O | **Direct 1-pass stack-frame `[RBP-off]`/`[X29,#-off]` codegen**, fixed 32-bit `rel32` jump patching, minimal static binary header | Multi-pass VIR SSA, graph-coloring regalloc, full linker/PDB/DWARF |

---

# 9. EXHAUSTIVE CONVENTIONS CONVERSION TABLE (ALL 17 `docs/conventions/*.md`)

Every convention specification in `docs/conventions/` maps 1-to-1 from its `Language-1` semantics to its pre-bootstrap `Vetra-0` representation and Stage-1+ self-hosted lowering:

| # | Convention Document | `Language-1` Construct | Pre-Bootstrap `Vetra-0` Seed Conversion | Stage-1+ Self-Hosted Target |
| :-: | :--- | :--- | :--- | :--- |
| **1** | [`collections-and-data-structures.md`](../conventions/collections-and-data-structures.md) | `$arr`, `$list`, `$dict`, `$set`, `$tuple`, `$tree`, `$graph` | Fixed `$buf[N]: uint8` or `Slice { ptr, int64 }` + manual stride arithmetic | Full typed containers with `$vmem` backing & SIME vectorization |
| **2** | [`conditional,control-and-loops.md`](../conventions/conditional,control-and-loops.md) | `$if`/`$elif`/`$else`, `$match`, `$for`, `$while`, `$loop`, `$par_for` | `$if`/`$else` + `$while` + `$break`/`$continue` only | Full `$match` exhaustiveness, `$par_for` Chase-Lev dispatch |
| **3** | [`constants,notations-and-operators.md`](../conventions/constants,notations-and-operators.md) | `$const`, `$static`, `<-`, `->`, `\|>`, `\|\|>`, `->>`, `@` | Literal `int64` / `bool` constants + basic ALU/bitwise/cmp operators | Full operator precedence, pipe/flowchart lowering, `@` mutation |
| **4** | [`containers-and-constants.md`](../conventions/containers-and-constants.md) | `$const`, `$static`, `$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl` | Plain `$var: int64`/`ptr` + `$buf[N]: uint8` (no parametric containers) | 9-container parametric family + `$vmem` tier pinning |
| **5** | [`containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md) | `$vec`, `$mat`, `$tensor`, `$poly`, `@`, `@*`, `@@`, `*@`, `%*`, `$eigval`, `$diagconv`, `$einsum`, `$roots` | Flat `$buf[N]: uint8` + raw pointer offsets + manual scalar convolution/matmul loops | Full hardware-aligned SIMD `$vec`, systolic tile `$mat`, strided view `$tensor`, and dual-basis `$poly` |
| **6** | [`datatypes,buffers,registers-and-containers.md`](../conventions/datatypes,buffers,registers-and-containers.md) | Arbitrary-width `u1..u4096`, `f16`/`bf16`/`fp8`, `$buf[PIPO/SISO]`, `$reg` | `int64`, `uint8`, `bool`, `ptr`, `void` + raw `$buf[N]: uint8` | Arbitrary-width bit-packed types, SIMD registers, `$buf` DMA |
| **7** | [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md) | `@cfg`, `$iffn`, `$ifcls`, `$ifstruct`, `$profile` (`debug`/`release`/`bootstrap`) | Hard-coded target macro flag (`arch_id == 0` x86_64 vs `1` aarch64) | Full conditional compilation & `$bootstrap` deterministic profile |
| **8** | [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) | Phase-0 `__xxx__` (`12`/`28`/`60` char), `$xxx` runtime sigils | **Phase-0 `__xxx__` forbidden (`ERR_BOOT_001`)**; pure `$xxx` sigils only | Full Phase-0 pre-AST engine (`E0806`–`E0810` enforcement) |
| **9** | [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) | `Result[T, E]`, `?` propagation, `$try`/`$catch`, `$panic`, diagnostic codes | Explicit `int64` status return (`< 0` error) + `$sys_write(stderr)` + `$sys_exit(1)` | Structured `Result`/exceptions, DWARF unwind, rich diagnostics |
| **10** | [`imports-and-exports.md`](../conventions/imports-and-exports.md) | `at $env:$path::$default <- ... get ...`, `$import`, `$export` | Single-file `Vetra-0` source concatenation; all symbols file-local | Full namespace resolver, `ERR_MOD_501` `$export` enforcement |
| **11** | [`language-keywords-and-state-machines-reference.md`](../conventions/language-keywords-and-state-machines-reference.md) | Complete `$` keyword table & `$stmac` grammar | Restricted to `$struct`, `$buf`, `$var`, `$fn`, `$if`, `$else`, `$while`, `$break`, `$continue`, `$ret`, `$sys_*` | Full 100% Vetra keyword & 11-model `$stmac` grammar |
| **12** | [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) | `$pkg`, `registrar.pkg.yml`, workspace dependency graph | No package manager; `stage0_host` takes 1 `.vtra` entry path | Full `vetra build --workspace` topological solver & lockfile |
| **13** | [`oop-and-meta-programming.md`](../conventions/oop-and-meta-programming.md) | `$cls`, `$trait`, `$impl`, `$spec` generics, `if $comptime`, `$dec` | POD `$struct` + manual type-suffixed `$fn` helpers (no generics/vtables) | Full monomorphized generics, `$trait` vtables, `$comptime`, `$dec` |
| **14** | [`operations.md`](../conventions/operations.md) | Vector/tensor/matrix ops, SIMD lanes, atomic CAS, `@` in-place | Scalar `int64` ALU ops + byte-by-byte `$while` loops | AVX-512/SVE2/TensorCore lowering + lock-free atomics |
| **15** | [`state-machines.md`](../conventions/state-machines.md) | `$stmac`, `$struct: $state_*`, `$transition`, `clock`/`trigger` | `int64 state` integer enum + `$while` + `$if` switch table | Atomic `ActiveStatePointer` swap + `E4001` `$state_*` verifier |
| **16** | [`strings-and-encoding.md`](../conventions/strings-and-encoding.md) | UTF-8 `str`, string interpolation, UTF-16/32, Base64/Hex | `Slice { ptr data; int64 len; }` raw ASCII/UTF-8 byte buffer | SIMD UTF-8 validation, rope/SSO strings, full codecs |
| **17** | [`struct,classes-and-functions.md`](../conventions/struct,classes-and-functions.md) | `$struct` (alignment/bitfields), `$cls` (`$field`/`$mtd`), `$fn` (closures/lambdas) | 8-byte-aligned POD `$struct` + non-capturing top-level `$fn` only | Full `$cls` inheritance/methods, closures, bitfields, ABI packing |

---

# 10. EXHAUSTIVE ENGINES CONVERSION TABLE (ALL 16 `docs/engines/*.md`)

Every engine in `docs/engines/` maps across bootstrap availability, `Vetra-0` seed workaround, and Stage-2+ self-hosted compilation:

| # | Engine Document | Earliest Stage | Pre-Bootstrap `Vetra-0` Seed Equivalent | Stage-2+ Self-Hosted Lowering & Role |
| :-: | :--- | :--- | :--- | :--- |
| **1** | [`compilation-engine.md`](../engines/compilation-engine.md) | **Stage 0 (Minimal) / Stage 1 (Full)** | Stage-0 ASM single-pass AST-less synchronous emitter (`Vetra-0` -> machine code) | Full 4-stage Phase-0..3 VIR SSA compiler with asynchronous pipeline passes & non-blocking codegen |
| **2** | [`database-engine.md`](../engines/database-engine.md) | **Stage 2+** | Flat binary/TSV file read/write via `$sys_open`/`$sys_read`/`$sys_write` | Full B+Tree/LSM, SQL/MVCC/WAL engine over free-only `$vmem` with non-blocking async I/O |
| **3** | [`debug-engine.md`](../engines/debug-engine.md) | **Stage 1 (Basic) / Stage 2+ (TTD/DAP)** | `$sys_write(stderr, ...)` trace dumps + `$sys_exit(code)` | DWARF v5 / DAP, hardware `DR0..DR7`, TTD, Ring-0 `__pipeline__` inspector & async trace |
| **4** | [`execution-engine.md`](../engines/execution-engine.md) | **Stage 0 (OS) / Stage 2+ (`$tc`/`$pl`)** | Direct OS process entry `_start` -> `$fn: main` sequential synchronous execution | Hyper-Async runtime with minimal internal/backend sync gates: Ring-0 `__pipeline__` PB-FCFE waitlist, rate limiter, elastic pools, OS giveaway, sync fallback |
| **5** | [`flowchart-parser-engine.md`](../engines/flowchart-parser-engine.md) | **Stage 2+** | Manual `$if`/`$while` control flow in `stage1_boot.vtra` | SIMD Mermaid + native `$flowchart` -> `$pl`/`$ppl` async DAG execution & Sugiyama layout |
| **6** | [`interpreter-engine.md`](../engines/interpreter-engine.md) | **Stage 2+** | Not needed in bootstrap (Stage-0 & Stage-1 emit native AOT binaries) | Tier-0/1/2 bytecode VM with asynchronous dispatch, non-blocking OSR JIT & REPL |
| **7** | [`memory-safety.md`](../engines/memory-safety.md) | **Stage 1 (Borrow-lite) / Stage 2+ (`$vmem`)** | Static `.bss` + `$sys_mmap` bump arena; manual bounds checks | 5-tier `$vmem` (free-only addresses, `E8309`), `__vetragot__`, async `$borrow_checker`, ECC, `MPK`/`PKEY` |
| **8** | [`network-engine.md`](../engines/network-engine.md) | **Stage 2+** | Offline local build only (zero network syscalls in Stage 0/1) | Non-blocking `$netpoller` (`epoll`/`kqueue`/IOCP/DPDK), async QUIC/HTTP/TLS |
| **9** | [`networking-and-distributed.md`](../engines/networking-and-distributed.md) | **Stage 2+** | Single-node single-process bootstrap | Multi-node RDMA `$pshard` `AllReduce`, RPC, asynchronous Raft/Paxos consensus |
| **10** | [`process-and-hardware-control.md`](../engines/process-and-hardware-control.md) | **Stage 0 (`$sys_*`) / Stage 2+ (Full)** | Raw `$sys_open`/`$sys_read`/`$sys_write`/`$sys_close`/`$sys_mmap`/`$sys_exit` | Multi-step lookahead `$spec_predict` MPU tile pre-arming, async NUMA pinning & hardware telemetry |
| **11** | [`regex-parser-engine.md`](../engines/regex-parser-engine.md) | **Stage 1 (ASCII) / Stage 2+ (SIMD DFA)** | Hand-written byte-scanner `$fn` loops in `stage1_boot.vtra` | Non-backtracking Glushkov/Thompson SIMD DFA engine with non-blocking stream scanning |
| **12** | [`security-and-cryptography.md`](../engines/security-and-cryptography.md) | **Stage 1 (SHA-256) / Stage 2+ (Full)** | Pure `Vetra-0` `sha256` function for `Stage 2 == Stage 3` verification | Asynchronous crypto coprocessor offloading, AEAD, Ed25519, PQ ML-KEM, enclave attestation |
| **13** | [`tensor-engine.md`](../engines/tensor-engine.md) | **Stage 2+** | Deferred (no multidimensional tensor contractions during stage-0/1 compiler self-hosting) | Fused Tensor Engine (`@`, `@*`, `@@`, `*@`, `$diagconv`, `$einsum`, zero-wait streaming DMA) |
| **14** | [`testing-and-benchmarking.md`](../engines/testing-and-benchmarking.md) | **Stage 1 (`sha256` self-test) / Stage 2+** | Exit-code shell harness + deterministic `Stage 2 == Stage 3` hash check | Asynchronous `$test` runner, non-blocking fuzzing worker pools & PMU benchmark timers |
| **15** | [`translational-engine.md`](../engines/translational-engine.md) | **Stage 2+** | Zero foreign-language dependency (pure ASM + `Vetra-0` seed) | Polyglot C/Python/Rust/JS/Go FFI + `.pt`/`.safetensors`/`.onnx` stores with non-blocking async FFI |
| **16** | [`weights-update-and-backpropagation-engine.md`](../engines/weights-update-and-backpropagation-engine.md) | **Stage 2+** | Deferred (no ML/DL tensors during compiler self-hosting) | Asynchronous reverse-mode autodiff, non-blocking parameter updates, `$async_shadow_ring` gradient synchronization |

---

# 11. EXHAUSTIVE CORE STANDARD LIBRARY CONVERSION TABLE (ALL 32 `docs/std/core/*.md`)

Every library in `docs/std/core/` maps from its pre-bootstrap `Vetra-0` seed equivalent (for `stage1_boot.vtra`) to its Stage-1+ `$default` self-hosted package:

| # | `$std::core` Document & Namespace | Pre-Bootstrap `Vetra-0` Seed Equivalent | Stage-1+ Self-Hosted Target | Bootstrap Order |
| :-: | :--- | :--- | :--- | :--- |
| **1** | [`std-algo-library.md`](../std/core/std-algo-library.md) (`$std::algo`) | Scalar `$while` sort/binary-search on `int64` `ptr` arrays | Generic SIMD sort, search, DP, greedy & range algorithms | Tier 2 (Stage 2) |
| **2** | [`std-clib-library.md`](../std/core/std-clib-library.md) (`$std::clib`) | **Zero `libc` dependency** (`$sys_*` direct syscalls only) | Optional C-ABI interop (`malloc`/`qsort`/POSIX wrappers) | Tier 3 (Optional) |
| **3** | [`std-collections-abc-library.md`](../std/core/std-collections-abc-library.md) (`$std::collections::abc`) | Concrete POD `$struct` slices (no abstract traits) | `$trait` protocols (`Iterable`, `Mapping`, `Sequence`, `MutableSet`) | Tier 2 (Stage 2) |
| **4** | [`std-collections-library.md`](../std/core/std-collections-library.md) (`$std::collections`) | Fixed `$buf[N]` + bump-allocated open-addressed `int64` map | `Vec`, `HashMap`, `BTreeMap`, `VecDeque`, `BitSet` over `$vmem` | Tier 1 (Stage 1/2) |
| **5** | [`std-compress-library.md`](../std/core/std-compress-library.md) (`$std::compress`) | Uncompressed raw ELF/PE/Mach-O & raw `.vtra` source | `Zstd`, `LZ4`, `Zlib`/`Deflate`, `Brotli`, `FSE` | Tier 3 (Stage 2) |
| **6** | [`std-concepts-and-traits-library.md`](../std/core/std-concepts-and-traits-library.md) (`$std::concepts`) | Concrete monomorphic `Vetra-0` `$fn` signatures | Compile-time `$trait` bounds & concept constraints | Tier 1 (Stage 1) |
| **7** | [`std-concurrency-library.md`](../std/core/std-concurrency-library.md) (`$std::concurrency`) | Single-threaded sequential loop (no threads/mutexes) | Threads, atomics, barriers, thread pools, lock-free queues | Tier 2 (Stage 2) |
| **8** | [`std-decorators-library.md`](../std/core/std-decorators-library.md) (`$std::decorators`) | Manual inline pre/post calls inside `$fn` | Flat `$dec` compile-time AST aspect injection (`$@`) | Tier 2 (Stage 2) |
| **9** | [`std-encoding-library.md`](../std/core/std-encoding-library.md) (`$std::encoding`) | Raw hex/LEB128/ASCII byte encoders in `stage1_boot.vtra` | Base64, Hex, UTF-8/16/32, Varint, CBOR, Percent encoding | Tier 1 (Stage 1/2) |
| **10** | [`std-errors-and-exceptions-library.md`](../std/core/std-errors-and-exceptions-library.md) (`$std::errors`) | `int64` error codes + `stderr` diagnostic line printer | Rich structured error chains, source spans, `$try`/`$catch` | Tier 1 (Stage 1/2) |
| **11** | [`std-exceptions-library.md`](../std/core/std-exceptions-library.md) (`$std::exceptions`) | Early `$ret -1;` / `$sys_exit(code)` | Typed exception hierarchy & stack-trace capture | Tier 2 (Stage 2) |
| **12** | [`std-fs-library.md`](../std/core/std-fs-library.md) (`$std::fs`) | `$sys_open`, `$sys_read`, `$sys_write`, `$sys_close` | Pathbuf, directory walkers, metadata, `mmap` file views | Tier 1 (Stage 1/2) |
| **13** | [`std-functional-dataclasses-library.md`](../std/core/std-functional-dataclasses-library.md) (`$std::functional`) | Plain POD `$struct` + explicit `$fn` transformers | Algebraic dataclasses, lambdas, currying, `map`/`filter`/`fold` | Tier 2 (Stage 2) |
| **14** | [`std-future-typing-annotations-library.md`](../std/core/std-future-typing-annotations-library.md) (`$std::typing`) | Explicit `int64`/`uint8`/`bool`/`ptr` annotations | `Union`, `Optional`, `Literal`, `ParamSpec`, `TypeGuard`, `Protocol` | Tier 2 (Stage 2) |
| **15** | [`std-generics-and-templates-library.md`](../std/core/std-generics-and-templates-library.md) (`$std::generics`) | Copy-specialized POD `$struct` / `$fn` per type | Full `$spec[T]` monomorphization & variadic templates | Tier 1 (Stage 1/2) |
| **16** | [`std-hash-library.md`](../std/core/std-hash-library.md) (`$std::hash`) | `hash_fnv1a` (symbol table) + `sha256` (`Stage 2 == Stage 3`) | `BLAKE3`, `SHA-256/512`, `XXH3`, `SipHash`, `CRC32C` | Tier 1 (Stage 1) |
| **17** | [`std-hooks-library.md`](../std/core/std-hooks-library.md) (`$std::hooks`) | Manual inline callback calls (no dynamic registry) | `RemovableHandle`, `HookGuard`, PyTorch-parity + code-segment hooks | Tier 2 (Stage 2) |
| **18** | [`std-io-library.md`](../std/core/std-io-library.md) (`$std::io`) | Raw `$sys_read(fd, ptr, n)` & `$sys_write(fd, ptr, n)` | `BufReader`, `BufWriter`, `Read`/`Write`/`Seek` traits | Tier 1 (Stage 1) |
| **19** | [`std-iterators-and-algorithms-library.md`](../std/core/std-iterators-and-algorithms-library.md) (`$std::iter`) | Index-based `$while (i < n)` loops | Zero-cost `$iter` adapters (`zip`, `enumerate`, `chain`, `take`) | Tier 2 (Stage 2) |
| **20** | [`std-mem-library.md`](../std/core/std-mem-library.md) (`$std::mem`) | `$sys_mmap` bump pointer + byte-copy `$while` loop | `memcpy`/`memmove` SIMD, `size_of`/`align_of`, `$vmem` allocators | Tier 1 (Stage 1) |
| **21** | [`std-memory-ops-and-casting-library.md`](../std/core/std-memory-ops-and-casting-library.md) (`$std::memops`) | Raw `ptr` offset arithmetic + `int64` bit shifts | Checked `bit_cast`, `transmute`, pointer alignment & slice casts | Tier 1 (Stage 1/2) |
| **22** | [`std-memory-resources-library.md`](../std/core/std-memory-resources-library.md) (`$std::pmr`) | Single monotonic `$sys_mmap` arena | Polymorphic `ArenaResource`, `PoolResource`, `$vmem` tier pools | Tier 2 (Stage 2) |
| **23** | [`std-profiler-library.md`](../std/core/std-profiler-library.md) (`$std::profiler`) | `Stage 2 == Stage 3` timing via `RDTSC` / `CNTVCT_EL0` if needed | PMU counters, FLOP counter, leak detector, `HookProfilerBridge` | Tier 3 (Stage 2) |
| **24** | [`std-regex-library.md`](../std/core/std-regex-library.md) (`$std::regex`) | Manual character-class `$if` checks in `stage1_boot.vtra` lexer | Compiled DFA regex matcher & capture groups | Tier 2 (Stage 2) |
| **25** | [`std-routines-library.md`](../std/core/std-routines-library.md) (`$std::routines`) | Synchronous `$fn` call stack only | `$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine`, `$chan` | Tier 2 (Stage 2) |
| **26** | [`std-serialization-and-marshal-library.md`](../std/core/std-serialization-and-marshal-library.md) (`$std::marshal`) | Raw LE byte writes of POD `$struct` fields to `$buf` | Versioned binary marshal, endian codecs, schema validation | Tier 2 (Stage 2) |
| **27** | [`std-stl-containers-library.md`](../std/core/std-stl-containers-library.md) (`$std::stl`) | POD `$struct` arrays + bump-allocated buffers | C++-STL-parity `Vector`, `Map`, `UnorderedMap`, `PriorityQueue` | Tier 2 (Stage 2) |
| **28** | [`std-streams-library.md`](../std/core/std-streams-library.md) (`$std::streams`) | Unbuffered `$sys_read`/`$sys_write` file descriptors `0/1/2` | Async/buffered byte & object streams with backpressure | Tier 2 (Stage 2) |
| **29** | [`std-strings-and-format-library.md`](../std/core/std-strings-and-format-library.md) (`$std::strings`) | `Slice { ptr; int64 len; }` + `u64_to_dec`/`hex` byte loop | Full UTF-8 `String`, `$fmt` interpolation, split/join/trim | Tier 1 (Stage 1) |
| **30** | [`std-sync-library.md`](../std/core/std-sync-library.md) (`$std::sync`) | Single-threaded (no-op synchronization) | `Mutex`, `RwLock`, `Semaphore`, `CondVar`, `Once`, EBR RCU | Tier 2 (Stage 2) |
| **31** | [`std-time-library.md`](../std/core/std-time-library.md) (`$std::time`) | **Zero timestamps in Stage-1/2/3** (`Stage 2 == Stage 3` determinism!) | Monotonic `Instant`, `Duration`, `SystemTime`, `$tc` timers | Tier 2 (Stage 2) |
| **32** | [`std-utilities-library.md`](../std/core/std-utilities-library.md) (`$std::utilities`) | Explicit `int64` min/max/clamp/swap `$fn` helpers | `Option`, `Result`, `Pair`, `Any`, `ScopeGuard`, bit-twiddling | Tier 1 (Stage 1) |

---

# 12. HYPER-ASYNC SELF-HOSTING BOOTSTRAP, MINIMAL SYNC GATES & RING-0 `__pipeline__` INVARIANTS

The self-hosting bootstrap pipeline transitions Vetra from a minimal, auditable, synchronous assembly seed into a **Hyper-Async programming language with Minimal Internal/Backend Synchronous Gates** and zero host-compiler dependencies. Only required, necessary, and important Vetra-internal and backend-necessary tasks execute synchronously so the system never breaks; everything else executes asynchronously via interrupts (`$intr`, `$intr_cycle`) and non-blocking calls (`$async`, `$handle[T]`).

```
 [Stage 0]: Base ASM Host (x86-64 / ARM64)
     - Strictly Synchronous Single-Threaded Execution
     - Direct Syscall I/O & Monotonic Bump Allocator
     - Evaluates Minimal Vetra-0 Grammar
            │
            ▼
 [Stage 1]: stage1_boot.vtra (Vetra-0 Binary)
     - Serialized Single-Pass AST Lowering
     - In-Place Sequential Instruction Retirement
     - Synchronous Fallback Seed Engine Active
            │
            ▼
 [Stage 2]: stage2_vetrac (Full Vetra Compiler & Engines)
     - Construct Ring-0 Supervisory `__pipeline__` (PB-FCFE Queue)
     - Activate Internal Interrupt Cycles ($intr_cycle / $intr)
     - Initialize Multi-Step Lookahead ($spec_predict, K=4)
     - Spawn Hardware Token-Bucket Rate Limiter & Elastic Worker Pools
     - Enforce Strict Free-Memory Mapping for $vmem (Zero-UB, E8309)
            │
            ▼
 [Stage 3]: stage3_vetrac (Self-Hosted Verification)
     - Pure Asynchronous Recompilation of Final Vetra Codebase
     - Deterministic Bit-Identical Verification:
           sha256(stage2_vetrac) == sha256(stage3_vetrac)
     - Retire Stage-0 Assembly Seed!
```

## 12.1 The Synchronous-Seed to Asynchronous-Runtime Transition Pipeline

1. **Why Stage 0 and Stage 1 Must Be Synchronous**:
   - The Stage-0 Assembly Host Compiler (`stage0_x86_64.asm` and `stage0_aarch64.s`) is designed to be fully verifiable, audit-pure, and bug-free in under 2,000 instructions per architecture.
   - Introducing asynchronous thread schedulers, lock-free work-stealing rings, or non-blocking interrupt dispatch into Stage-0 would introduce race conditions, platform-dependent timing variations, and irreducible bootstrap complexity.
   - Therefore, `Vetra-0` guarantees **deterministic sequential execution**: every instruction executes and retires in-place before the next instruction is fetched.

2. **The Asynchronous Ignition in Stage 2**:
   - When `stage1_vetrac` compiles the full Vetra codebase, it compiles `vetra/engines/execution/` containing the full asynchronous infrastructure:
     - `ring0_pipeline.vtra`: Internal Ring-0 PB-FCFE waitlist pipeline.
     - `async_rate_limiter.vtra`: Hardware token-bucket rate limiter.
     - `async_worker_pool.vtra`: Elastic worker auto-scaler & load balancer.
     - `tc_os_giveaway.vtra`: Traffic Controller cooperative preemption & OS priority giveaway.
     - `sync_fallback_engine.vtra`: Catastrophic synchronous fallback recovery engine.
     - `vmem_boundary_guard.vtra`: Strict free-only memory validator (`E8309`).
     - `mpu_prearm_controller.vtra`: Multi-step predictive lookahead `$spec_predict`.
   - Once compiled into `stage2_vetrac`, the runtime transitions into **Hyper-Async Mode with Minimal Internal/Backend Synchronous Gates**. Only non-deferrable internal/backend invariants execute synchronously, while all subsequent userland, compiler-pass, I/O, and Stage 3 compilation tasks execute through non-blocking asynchronous dispatch and `$intr`/`$intr_cycle` completions.

| Bootstrap / Runtime Phase | Minimal Synchronous Gates (**Vetra-Internal & Backend-Necessary Only**) | Asynchronous Execution (**`$intr`/`$intr_cycle` & `$async`/`$handle[T]`**) |
| :--- | :--- | :--- |
| **Stage 0 & Stage 1** | `_start`, stack/BSS init, CPUID/feature probe, deterministic `stage1_boot.vtra` seed | None (strictly sequential seed for bit-identical `stage1_vetrac` reproducibility) |
| **Stage 2+ Runtime** | Top-half ISR ack, atomic `__pipeline__` slot commit (`cmpxchg16b`/`ldaxp`), TLB/page-table commit, capability/FFI traps, key zeroization, catastrophic freeze | Parallel Stage 2/3 AST/IR passes, multi-target codegen, `$vmem` DMA tiering, worker pools, `$spec_predict`, bottom-half `$intr` deferral |

## 12.2 Ring-0 `__pipeline__` Bootstrap Lowering & Assembly Hooks

1. **Supervisory Waitlist Construction**:
   - During Stage 2 bootstrapping, the runtime allocates the privileged Ring-0 `__pipeline__` ring buffer.
   - At the assembly level, `stage1_boot.vtra` lowers `__pipeline__` enqueue and dispatch hooks into architecture-specific primitives:
     - **x86-64**: Utilizes `cmpxchg16b` for atomic two-pointer ring head/tail updates and `int 0x2A` for kernel-level preemption interrupts.
     - **ARM64**: Utilizes `ldaxp`/`stlxp` load-acquire/store-release exclusives and `svc #0x2A` for privileged supervisor calls.
   - These instructions are restricted to the runtime engine supervisor (Ring 0) and are inaccessible to normal userland code (`E0801`–`E0810`).

2. **Deadlock-Free Topological Drain**:
   - During the self-hosting build step (`stage2_vetrac` compiling `stage3_vetrac`), thousands of AST nodes and code generation units are dispatched asynchronously into `__pipeline__`.
   - The PB-FCFE scheduler drains the pipeline using a cycle-detecting Tarjan DAG resolver, ensuring that forward dependencies (e.g., struct layout before field access lowering) are satisfied before execution.

## 12.3 Pre-Bootstrap Emulation of Asynchronous Primitives

To allow early tests and bootstrap tooling to interact with asynchronous engine signatures before Stage 2 is complete, `stage1_boot.vtra` implements **zero-overhead synchronous emulation**:
- **Async Returns (`$handle[T]`)**: In `Vetra-0`, any function signature returning an asynchronous handle evaluates synchronously and immediately packages the result in a completed handle payload.
- **Worker Pools**: Single-threaded in-place evaluation; task queues are drained sequentially within the current stack frame.
- **Predictive Staging**: Speculative `$spec_predict` hints are treated as no-ops; only nominal sequential paths are executed.
- **Rate Limiting**: Bypassed as an infinite-capacity token bucket since single-threaded instruction dispatch cannot saturate hardware memory buses.

## 12.4 `$AsyncBootstrapStageFSM` (`$stmac`)

```vetra
$struct: $state_boot_seed_sync { $var: asm_host_ready: bool; $var: vetra0_compiled: bool; }
$struct: $state_boot_stage1_active { $var: stage1_sha256: string; $var: sync_mode_enforced: bool; }
$struct: $state_boot_ring0_ignition { $var: ring0_pipeline_init: bool; $var: free_vmem_locked: bool; }
$struct: $state_boot_stage2_async { $var: stage2_sha256: string; $var: async_workers_spawned: uint32; }
$struct: $state_boot_stage3_verified { $var: stage3_sha256: string; $var: hashes_identical: bool; }
$struct: $state_boot_catastrophic_fallback { $var: fault_code: string; $var: fallback_to_sync: bool; }

$stmac: $AsyncBootstrapStageFSM {
    $states: [
        $state_boot_seed_sync, $state_boot_stage1_active, $state_boot_ring0_ignition,
        $state_boot_stage2_async, $state_boot_stage3_verified, $state_boot_catastrophic_fallback
    ];
    $initial: $state_boot_seed_sync;
    $transitions: [
        $state_boot_seed_sync -> $state_boot_stage1_active,
        $state_boot_stage1_active -> $state_boot_ring0_ignition,
        $state_boot_ring0_ignition -> $state_boot_stage2_async,
        $state_boot_stage2_async -> $state_boot_stage3_verified,
        $state_boot_stage2_async -> $state_boot_catastrophic_fallback,
        $state_boot_catastrophic_fallback -> $state_boot_stage3_verified
    ];
}
```

---

# 13. CROSS-ARCHITECTURE BOOTSTRAP MATRIX & `$MultiArchBootstrapFSM`

The Vetra self-hosting architecture enables seamless cross-compilation across CPU, GPU, TPU, and SoC targets without requiring foreign host toolchains.

```
                  ┌────────────────────────────────────────┐
                  │ Stage-0 Host Assembly Compiler         │
                  │   - x86-64 CISC (stage0_x86_64.asm)    │
                  │   - ARM64 RISC  (stage0_aarch64.s)     │
                  └───────────────────┬────────────────────┘
                                      │ Emits Vetra-0 binary
                                      ▼
                  ┌────────────────────────────────────────┐
                  │ Stage-1 Bootstrap Compiler             │
                  │       (build/stage1_vetrac)            │
                  │   - Monomorphic AST & SSA VIR Lowering │
                  │   - Dual Native Emission (x86 & ARM)   │
                  └───────────────────┬────────────────────┘
                                      │ Compiles full Vetra runtime
                                      ▼
                  ┌────────────────────────────────────────┐
                  │ Stage-2 Production Self-Hosted Compiler│
                  │       (build/stage2_vetrac)            │
                  │   - Hyper-Async Runtime + Minimal Sync │
                  │   - Ring-0 Supervisory __pipeline__    │
                  └───────┬───────────┬────────────┬───────┘
                          │           │            │
          ┌───────────────┘           │            └────────────────┐
          ▼                           ▼                             ▼
┌───────────────────┐       ┌───────────────────┐         ┌───────────────────┐
│ CPU Backends      │       │ GPU Accelerators  │         │ TPU & SoC Engines │
│ - x86-64 (AVX/AMX)│       │ - NVIDIA PTX/SASS │         │ - Google TPU MXU  │
│ - ARM64 (SVE2/SME)│       │ - AMD CDNA/RDNA   │         │ - Apple ANE / AMX │
│ - RISC-V RV64GC   │       │ - Intel Xe XMX    │         │ - Qualcomm HVX    │
└───────────────────┘       └───────────────────┘         └───────────────────┘
```

## 13.1 Cross-Architecture Bootstrapping Matrix
| Host Platform (Stage 0/1) | Target Platform (Stage 2/3) | Cross-Bootstrap Lowering Strategy | Verification Mandate |
| :--- | :--- | :--- | :--- |
| **x86-64 Linux/Win64** | **x86-64 Native** | Direct native execution; compiles using Stage-0 x86 assembly host | `sha256(stage2) == sha256(stage3)` |
| **x86-64 Linux/Win64** | **ARM64 (AArch64)** | Stage-1 emits ARM64 ELF64/Mach-O binary directly via VIR SSA | Cross-architecture roundtrip bit-identity check |
| **ARM64 macOS/Linux** | **ARM64 Native** | Direct native execution; compiles using Stage-0 ARM64 assembly host | `sha256(stage2) == sha256(stage3)` |
| **ARM64 macOS/Linux** | **x86-64 Linux/Win64** | Stage-1 emits x86-64 ELF64/PE32+ binary directly via VIR SSA | Cross-architecture roundtrip bit-identity check |
| **x86-64 / ARM64** | **NVIDIA GPU (PTX)** | Ahead-Of-Time (AOT) emission of PTX bytecode + embedded fatbinary | Device-side driver JIT verification (`cuModuleLoad`) |
| **x86-64 / ARM64** | **AMD GPU (CDNA/RDNA)** | AOT emission of GCN ISA (`gfx90a`/`gfx1100`) via HSA code objects | ROCm runtime module validation (`hsa_code_object_deserialize`) |
| **x86-64 / ARM64** | **Intel GPU (Xe)** | AOT emission of Level Zero SPIR-V bytecode with XMX descriptors | Intel Compute Runtime module validation |
| **x86-64 / ARM64** | **Google TPU** | Offline AOT compilation of MXU/VPU instructions & optical ICI DMA | Google Cloud TPU runtime descriptor verification |
| **ARM64 Apple Silicon** | **Apple ANE / AMX** | Emission of AMX coprocessor instructions & ANE MIL graph blobs | Apple Metal Performance Shaders / ANE driver validation |

## 13.2 `$MultiArchBootstrapFSM` (`$stmac`)

```vetra
$struct: $state_mab_host_seed { $var: host_arch: string; $var: seed_binary_sha256: string; }
$struct: $state_mab_target_select { $var: target_arch: string; $var: coprocessor_type: string; }
$struct: $state_mab_vir_cross_lower { $var: ir_nodes_lowered: uint64; $var: abi_convention: string; }
$struct: $state_mab_obj_emitted { $var: binary_format: string; $var: obj_bytes: uint64; }
$struct: $state_mab_cross_verified { $var: bit_identical: bool; $var: attestation_seal: string; }
$struct: $state_mab_cross_failed { $var: target_arch: string; $var: err_code: string; }

$stmac: $MultiArchBootstrapFSM {
    $states: [
        $state_mab_host_seed, $state_mab_target_select, $state_mab_vir_cross_lower,
        $state_mab_obj_emitted, $state_mab_cross_verified, $state_mab_cross_failed
    ];
    $initial: $state_mab_host_seed;
    $transitions: [
        $state_mab_host_seed -> $state_mab_target_select,
        $state_mab_target_select -> $state_mab_vir_cross_lower,
        $state_mab_vir_cross_lower -> $state_mab_obj_emitted,
        $state_mab_obj_emitted -> $state_mab_cross_verified,
        $state_mab_target_select -> $state_mab_cross_failed,
        $state_mab_vir_cross_lower -> $state_mab_cross_failed,
        $state_mab_obj_emitted -> $state_mab_cross_failed
    ];
}
```

---

# 14. REFERENCE SUPPLEMENT: BOOTSTRAP DRIVER CONTRACTS, REPRODUCIBILITY INVARIANTS, EDGE CASES & CROSS-LANGUAGE PARITY

> **Convention (`ENG-API-SIG`)**: Engine driver APIs are exported under the canonical `$std::compiler`, `$std::vmem`, `$std::runtime`, `$std::debug`, and `$std::testing` module paths defined in [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md).

## 1. Cross-Language Self-Hosting & Bootstrap Parity Matrix

| Capability | C (`gcc` / `clang`) | C++ | Python (`CPython`) | Rust (`rustc`) | Java (`javac`) | Vetra (`Stage-0 ASM -> Stage-3`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Seed root | C89 / Mes / Stage0-hex0 | C++17 host | C compiler | `mrustc` / prior `rustc` | prior JDK | Zero-external-compiler `stage0_x86_64.asm` / `stage0_aarch64.s` |
| Bootstrap dialect | C subset | C++ subset | Python + C | Rust subset | Java N-1 | Strict `Vetra-0` (`Language-0`) linear bump-arena subset |
| Bit-exact verification | `compare-debug` / Stage2==3 | same | n/a | `stage1 == stage2` | reproducible-builds | `SHA-256(stage2_vetrac) == SHA-256(stage3_vetrac)` |
| Trusting-trust defense | Diverse Double-Compiling | DDC | source audit | `mrustc` + `rustc` DDC | JDK source build | Native DDC + Stage-0 ASM byte-auditable seed |
| Cross-arch emission | `--target` | `--target` | n/a | `--target` | bytecode | Single-binary VIR SSA emitting x86-64, ARM64, PTX, CDNA, Xe, TPU |

## 2. Bootstrap Pipeline Contracts & Invariants

| Stage / Symbol | Contract & Complexity | Thread-Safety & Memory Ownership |
| :--- | :--- | :--- |
| `Stage-0 ASM` (`Vetra-0` -> `Stage-1`) | Single-pass `O(N)` lexer/codegen; deterministic bump arena (`4 MB`–`64 MB`); zero heap `free` | Single-threaded synchronous (`SISE`); exits `0` or `ERR_BOOT_001..016` |
| `Stage-1` (`Language-1` -> `Stage-2`) | Compiles full `vetrac` in `Vetra-0` dialect; `O(N log N)` register alloc | Deterministic symbol table order; zero timestamps or host-path leaks |
| `Stage-2` -> `Stage-3` | Full optimizing self-hosted compiler; must produce bit-identical ELF/PE/Mach-O | Epoch-locked arena release; `SHA-256` verified before retiring Stage-0 ASM |
| `verify_repro_sha256` | `$fn:"verify_repro_sha256"(str path_a, str path_b) -> Result[bool, BootError]` (`O(bytes)`) | Streams both binaries in 64 KB `$vmem` slabs; returns exact first-diff offset on mismatch |

## 3. Edge Cases & Failure Modes (`ERR_BOOT_001`–`ERR_BOOT_016`)

1. **Non-deterministic section ordering**: Hash-map iteration order or ASLR pointer values leaking into `.rodata`/`.symtab` causes `Stage-2 != Stage-3` (`ERR_BOOT_012`); all compiler tables MUST sort by canonical `(module_id, symbol_id)`.
2. **Bump arena exhaustion in Stage-0**: If `stage1_boot.vtra` exceeds the fixed Stage-0 bump slab, Stage-0 aborts cleanly with `ERR_BOOT_004` (`ArenaOverflow`) and prints required `--arena-mb` flag.
3. **Forbidden `Language-1` construct in `Vetra-0`**: Using `$async`, `$gc`, or `$ppl` inside `stage1_boot.vtra` triggers `ERR_BOOT_002` at Stage-0 parse time.
4. **Cross-endian / cross-ABI host-to-target**: Stage-1 targeting AArch64 from x86-64 MUST emit 16-byte stack-aligned AAPCS64 frames and little-endian ELF64 headers identically to native AArch64 Stage-1.

## 4. Pure-Vetra Worked Example: Stage-2 vs Stage-3 Hash Gate

```vetra
$struct: $state_gate_hashing {
    $var: uint64 bytes_hashed;
}

$struct: $state_gate_passed {
    $var: uint256 digest;
}

$struct: $state_gate_failed {
    $var: uint64 first_diff_byte;
}

$stmac: ($name <- "boot_hash_gate_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_gate_hashing;
    $transition: ($from <- &$state_gate_hashing, $to <- &$state_gate_passed, $guard <- (matched == true)) {
        $current_state <- &$state_gate_passed;
    }
    $transition: ($from <- &$state_gate_hashing, $to <- &$state_gate_failed, $guard <- (matched == false)) {
        $current_state <- &$state_gate_failed;
    }
}

$fn:"run_bootstrap_gate"(str stage2_bin, str stage3_bin) -> Result[bool, BootError] {
    bool identical = verify_repro_sha256(stage2_bin, stage3_bin)?;
    if (!identical) {
        $ret Err(BootError::ReproHashMismatch);
    }
    $ret Ok(true);
}
```

## 5. Performance, Platform & Test Guidance

- **Performance notes**: Stage-0 ASM compiles `stage1_boot.vtra` in `< 50 ms`; Stage-1 -> Stage-2 -> Stage-3 full self-host completes in `< 5 s` on 8 cores.
- **Platform notes**: Linux uses ELF64 (`x86_64` / `aarch64`); macOS uses Mach-O ARM64 with ad-hoc code signing (`codesign -s -`); Windows uses PE32+ `.pdata`/`.xdata` unwinding.
- **Test & benchmark guidance**: CI MUST run the full Stage-0 -> Stage-1 -> Stage-2 -> Stage-3 pipeline on both `x86_64` and `aarch64` runners on every compiler PR, plus DDC cross-verification.

## 6. Cross-Links
[`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md) · [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md) · [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md) · [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md) · [`../engines/compilation-engine.md`](../engines/compilation-engine.md)



