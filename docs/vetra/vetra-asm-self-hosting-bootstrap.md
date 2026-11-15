# VETRA ASSEMBLY-ROOTED SELF-HOSTING BOOTSTRAP SPECIFICATION (x86-64, ARM64, GPU, TPU, SoC)

- **NOTE**: This specification defines the complete, trust-minimized **6-step self-hosting bootstrap architecture** for Vetra, eliminating any C, Python, or Rust host-compiler dependency by writing the **Stage-0 Host Compiler directly in base x86-64 (CISC) and ARM64 / AArch64 (RISC) assembly**, then bootstrapping through `Vetra-0` (Language-0) to full self-hosting `Vetra-1` (Language-1) with bit-identical `Stage 2 == Stage 3` SHA-256 verification. The CPU hosts of the fixed point are x86-64 and AArch64; accelerator back ends (NVIDIA PTX, AMD CDNA/RDNA, Intel Xe, Google TPU, AWS NeuronCore, Apple AMX/SME/ANE, Qualcomm Hexagon HVX) are Stage-2+ *outputs* of the full 10-target matrix in [`targets.md`](targets.md), never inputs of the fixed point.
- **NOTE**: **LLVM-free, assembly-rooted lineage.** No LLVM IR, C, Rust or Python seed exists anywhere in the lineage. The trust root is hand-written assembly (optionally anchored one level lower by an annotated `hex0` rendering, Section 18.2); every later compiler stage is Vetra source compiled by the previous stage. External tools (`nasm`, `as`, `objdump`, `readelf`, `sha256sum`) appear only in the *verification* path as observers (Section 19), never as producers of lineage bytes.
- **NOTE**: See [`vetra-codebase-scaffolding.md`](vetra-codebase-scaffolding.md) for the full `vetra/` workspace layout and [`compilation-engine.md`](../engines/compilation-engine.md) for the full AOT/JIT compiler pipeline.
- **NOTE**: Dedicated Architecture & Assembly Specifications:
  - x86-64 CISC Architecture: [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md)
  - ARM64 / AArch64 RISC Architecture: [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md)
  - GPU Architectures (NVIDIA PTX, AMD CDNA/RDNA, Intel Xe): [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md)
  - Google TPU & Heterogeneous SoC Architectures: [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md)
- **NOTE**: Exhaustive 1-to-1 Bootstrap Conversion Tables for **every specification document outside `docs/vetra/`** (181 classic documents in the current tree, plus 11 in `docs/vetra/` and 2 rule books in `docs/others/` = 194; the count is *computed*, not hand-maintained - see Section 20 for the recomputation command). `docs/adv-math-calc/` (owner-managed, locked) is **provisionally mapped only (not part of the 194)**:
  - `std/core` (33) & `std/file` (12): [`vetra-bootstrap-tables-std-core-file.md`](vetra-bootstrap-tables-std-core-file.md)
  - `std/math` (17) & `std/ml-dl` (15): [`vetra-bootstrap-tables-std-math-mldl.md`](vetra-bootstrap-tables-std-math-mldl.md)
  - `std/systems` (9), `net` (4), `db` (5), `crypto` (9), `science` (7): [`vetra-bootstrap-tables-std-sys-net-db-sci.md`](vetra-bootstrap-tables-std-sys-net-db-sci.md)
  - `std/backend` (6), `devtools` (7), `graphics_flow` (2), `graphs` (3): [`vetra-bootstrap-tables-std-backend-dev-graph.md`](vetra-bootstrap-tables-std-backend-dev-graph.md)
  - `cli` (3), `conventions` (17), `engines` (16), `non-std` (16): [`vetra-bootstrap-tables-cli-conv-eng-nonstd.md`](vetra-bootstrap-tables-cli-conv-eng-nonstd.md)
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax (`__xxx__`) is **strictly forbidden** in `Vetra-0`, `$fn`, `$cls`, `$struct`, `$trait`, `$stmac`, `$export`, and normal expressions (`E0801`–`E0810`).
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).

---

# 1. 6-STAGE SELF-HOSTING BOOTSTRAP PIPELINE & `$BootstrapStageFSM`

```text
[Step 1] Define Vetra-0 (Language-0): minimal variables, arithmetic, loops, $struct, $fn, raw syscalls
    │
    ▼
[Step 2] Write Stage-0 Host Compiler in Base Assembly: primitive_x86_64.asm & primitive_aarch64.s
    │    (compiles Vetra-0 -> native ELF64 / PE32+ / Mach-O machine code directly)
    ▼
[Step 3] Write Stage-1 Bootstrap Compiler in Vetra-0: bootstrap_compiler.vtra
    │    (implements full Vetra Phase-0, lexer, AST, $stmac, anti-dunder, VIR, x86_64 & aarch64 backends)
    ▼
[Step 4] Compile bootstrap_compiler.vtra using Stage-0 ASM Host -> standalone native `stage1_vetrac`
    │
    ▼
[Step 5] Write Final Compiler in Full Vetra (Language-1): compiler/ + engines/ + std/ + non_std/
    │    (uses $cls, $trait, $stmac, $pl/$ppl, $routine*, $vmem six-tier, $borrow_checker, $std::*)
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
$struct: $state_bootstrap_compiler { $var: vetra0_loc: uint32; $var: stage1_bin_sha256: string; }
$struct: $state_stage2_full { $var: stage2_bin_sha256: string; }
$struct: $state_stage3_verified { $var: stage3_bin_sha256: string; $var: bit_identical: bool; }
$struct: $state_bootstrap_failed { $var: err_code: string; $var: stage_id: uint8; }

$stmac: $BootstrapStageFSM {
    $states: [
        $state_lang0_spec, $state_stage0_asm, $state_bootstrap_compiler,
        $state_stage2_full, $state_stage3_verified, $state_bootstrap_failed
    ];
    $initial: $state_lang0_spec;
    $transitions: [
        $state_lang0_spec -> $state_stage0_asm,
        $state_stage0_asm -> $state_bootstrap_compiler,
        $state_bootstrap_compiler -> $state_stage2_full,
        $state_stage2_full -> $state_stage3_verified,
        $state_stage0_asm -> $state_bootstrap_failed,
        $state_bootstrap_compiler -> $state_bootstrap_failed,
        $state_stage2_full -> $state_bootstrap_failed
    ];
}
```

---

# 2. STEP 1 — CORE LANGUAGE SUBSET `Vetra-0` (LANGUAGE-0)

`Vetra-0` is kept **extremely minimal** so a single-pass assembly host compiler can translate it directly to x86-64 and AArch64 machine code without heap garbage collection, complex type inference, or SSA optimization.

## 2.1 Allowed `Vetra-0` Constructs

`Vetra-0` is a **strict syntactic and semantic subset of Language-1**: every `Vetra-0` program is also a valid Language-1 program with identical meaning (except the six seed intrinsics, which Language-1 provides as `$std::sys` wrappers). The declaration, assignment and function forms are therefore the canonical forms of [`../conventions/`](../conventions/language-keywords-and-state-machines-reference.md): `$fn:"name"(T arg, ...) -> R`, `$var: T name <- expr;`, `name <- expr;` for assignment, `$ret`, `#` comments.

| Feature Category | Exact `Vetra-0` Syntax | Lowering Guarantee |
| :--- | :--- | :--- |
| **Primitive Types** | `int64`, `uint64`, `uint8`, `bool`, `ptr` (64-bit address), `void` | Fits cleanly in one 64-bit GPR (`RAX..R15` / `X0..X30`) |
| **Aggregates** | `$struct: Name { T field; ... }` (POD only; every field occupies one 8-byte slot, offset = 8 x field index) | Fixed compile-time field offsets; zero vtables; passed by pointer only |
| **Byte Buffers** | `$buf[uint8:N] name;` at file scope (static `.bss` byte array, flat random-access topology) | Direct `[base + idx]` addressing |
| **Variables** | `$var: int64 x <- expr;`, later `x <- expr;` | Stack slot `[RBP - offset]` (x86-64) or `[X29, #-offset]` (ARM64) |
| **Functions** | `$fn:"name"(T1 p1, T2 p2) -> Ret { ... $ret expr; }` | Up to 6 args in SysV / 4 in Win64 / 8 in AAPCS64 register order; Vetra-0 internal convention is SysV order on both x86-64 OSes ([`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md) Section 1.4) |
| **Control Flow** | `$if (cond) { ... } $else { ... }`, `$while (cond) { ... }`, `$break;`, `$continue;` | Direct forward/backward 32-bit relative jump patching |
| **Operators** | `+`, `-`, `*`, `//` (floor), `%` (floored), `&`, `\|`, `^`, `~`, `<&s`, `>&s` (scalar bit shifts), `==`, `!=`, `<`, `<=`, `>`, `>=`, `&&`, `\|\|`, `!`, unary `-` | 1-to-1 ALU / `cmp` + `setcc` / `cset`; `//` and `%` carry the floor fix-up sequences of the arch docs |
| **Memory intrinsics** | `load_u8(ptr)`, `store_u8(ptr, v)`, `load_i64(ptr)`, `store_i64(ptr, v)`, `addr_of(local)` | one `movzx`/`mov`/`ldrb`/`ldr` (no bounds check in the seed) |
| **Raw I/O Intrinsics** | `$sys_open`, `$sys_read`, `$sys_write`, `$sys_close`, `$sys_mmap`, `$sys_exit` | Direct `syscall` (Linux) / kernel32 import call (Win64) / `svc #0` (ARM64 Linux) / libSystem call (macOS); full table in Section 16.1 |

> **PENDING CONVENTION (R2-I2-01)**: the six `$sys_*` intrinsics, `load_*`/`store_*`/`addr_of`, the `ptr`/`uint64` seed types and the `$buf[uint8:N]` flat-array form are defined **only here**; the conventions have no seed-intrinsic namespace (`$sys_*` is not in the keyword registry; `$buf` topologies are specified for streaming buffers in `datatypes,buffers,registers-and-containers.md` Section 5). Proposed form: reserve the `$sys_` prefix and `load_/store_/addr_of` for `$bootstrap` profile only (`E0811`-family error elsewhere). See `gaps/I2.md`.

> **PENDING CONVENTION (R2-I2-02)**: integer `/` is not accepted in `Vetra-0` (R2-A6-09: the conventions disagree whether integer `/` is true division or a trapping division). Use `//`. Likewise `<<`/`>>` are *not* shifts in Vetra (they are magnitude comparisons, `constants,notations-and-operators.md` Section 3.2); shifts are `<&s`/`>&s`.

**Semantics fixed by the seed dialect**: `int64`/`uint64` arithmetic wraps (two's complement); `>&s` on `int64` is an arithmetic shift, on `uint64`/`uint8` logical; shift counts are masked to 6 bits (hardware behaviour, identical on both ISAs: x86 masks to 6 bits for 64-bit operands; AArch64 `LSLV/LSRV/ASRV` use the count modulo 64); `bool` is `0`/`1` and `&&`/`||` short-circuit; `//` and `%` by zero, and `INT64_MIN // -1`, hit the output program's trap stub (stderr message, `$sys_exit(1)`); there is no undefined behaviour in `Vetra-0` - every operation is defined.

## 2.2 Forbidden in `Vetra-0` (Deferred to `Language-1`)
- No `$cls`, `$trait`, `$stmac`, `$routine*`, `$pl`/`$ppl`, generics, closures, exceptions, `$vmem` tiering, `$async`, `$gc`, or Phase-0 `__xxx__` tokens (`ERR_BOOT_001`).
- No asynchronous dispatch, non-blocking page-fault handlers, or interrupt-driven scheduling: `Vetra-0` runs strictly synchronous, deterministic, and single-threaded.
- No floating point (`float32/64`, SSE/NEON scalar FP), no strings as a type (string literals exist only as arguments of `$sys_write`/`$sys_open` and denote `(ptr, len)` in `.rodata`), no recursion limit (recursion is allowed; the stack is the OS stack).
- No arrays other than `$buf`, no pointer arithmetic beyond `ptr + int64` / `ptr - ptr`, no casts (there is one value representation: a 64-bit machine word).

## 2.3 Minimal `Vetra-0` Program Example
```vetra
$struct: Slice {
    ptr data;
    int64 len;
}

# FNV-1a 64-bit (offset basis 0xCBF29CE484222325 = -3750763034362895579 as int64)
$fn:"hash_fnv1a"(ptr buf, int64 n) -> int64 {
    $var: int64 h <- -3750763034362895579;
    $var: int64 i <- 0;
    $while (i < n) {
        $var: int64 b <- load_u8(buf + i);
        h <- (h ^ b) * 1099511628211;
        i <- i + 1;
    }
    $ret h;
}

$fn:"main"() -> int64 {
    $var: int64 h <- hash_fnv1a("a", 1);
    $if (h == -5808556873153909620) {     # 0xAF63DC4C8601EC8C as int64
        $ret 0;
    }
    $ret 1;
}
```

## 2.4 Synchronous Seed Execution vs. Hyper-Async Runtime Invariant
Stage 0 (`primitive_x86_64.asm` / `primitive_aarch64.s`) and Stage 1 (`bootstrap_compiler.vtra`) operate strictly as **single-threaded, synchronous execution environments** with serialized instruction retirement. This synchronous foundation is an indispensable invariant for bootstrap correctness: it guarantees that initial tokenization, symbol resolution, and binary generation produce bit-identical, race-free binaries (`stage1_vetrac` and `stage2_vetrac`). Upon reaching Stage 2+, `stage1_vetrac` compiles the full **Hyper-Async Execution Engine** (`vetra/engines/execution/`), which retains **only** minimal Vetra-internal and backend-necessary synchronous gates (top-half ISR ack, atomic `__pipeline__` waitlist slot commit, TLB/page-table commits, capability traps, key zeroization, and strict checkpoint/WAL barriers) while running everything else asynchronously via `$intr`, `$intr_cycle`, `$async`, and `$handle[T]`.

---

# 3. STEP 2 — STAGE-0 HOST COMPILER IN BASE x86-64 & ARM64 ASSEMBLY

Instead of C, Python, or Rust, the **Stage-0 Host Compiler** (`primitive_x86_64.asm` and `primitive_aarch64.s`) is written directly in minimal, auditable assembly (~2,000 instructions per ISA) and assembled once into a native host binary (`stage0_host`).

## 3.1 Memory Map & Fixed Bump Arena Layout
On startup, Stage-0 allocates **one** contiguous 17 MiB read/write virtual region via a single `mmap` (Linux/macOS) or `VirtualAlloc` (Windows) call and carves it into five fixed regions (the arena is never executable: Stage 0 writes machine code to a file, it does not run it, so no `PROT_EXEC`/`PAGE_EXECUTE_*` is requested - this keeps Stage 0 runnable under W^X-enforcing systems):

| # | Region | Offset | Size | Contents |
| :-: | :--- | :--- | :--- | :--- |
| 1 | **Source Buffer** | `+0` | `4 MiB` | Input `.vtra` file, read linearly with a `$sys_read` loop |
| 2 | **Symbol & Struct Table** | `+4 MiB` | `2 MiB` | 32,768 fixed 64-byte records (Section 15.3), open-addressed at <= 50% load (16,384 live symbols maximum) |
| 3 | **Codegen Buffer** | `+6 MiB` | `8 MiB` | Direct machine-code byte stream emitted left-to-right |
| 4 | **Patch Table** | `+14 MiB` | `1 MiB` | 65,536 sixteen-byte forward call/branch fix-up records |
| 5 | **Data / `.rodata` Buffer** | `+15 MiB` | `2 MiB` | String literals, symbol names, static `$buf` initializers |

`--arena-mb N` (`N >= 17`, `N <= 64`) scales every region proportionally; exceeding any region is `ERR_BOOT_002` and the diagnostic prints the flag value that would have sufficed. Because addresses inside the arena never reach the output (all emitted addresses are file/virtual offsets computed from section sizes), arena placement (ASLR) cannot influence output bytes.

## 3.2 Base x86-64 Assembly Architecture (`vetra/bootstrap/primitive/primitive_x86_64.asm`)
- **Calling Convention**: Supports both System V AMD64 (`RDI, RSI, RDX, RCX, R8, R9`) and Win64 (`RCX, RDX, R8, R9`) via assemble-time `%ifdef WIN64`.
- **Core Kernels**:
  - `lexer_next_token`: Scans UTF-8 source in `R12` (cursor), classifies `$fn`, `$var`, `$struct`, `$if`, `$else`, `$while`, `$ret`, identifiers, integers, and operators into `RAX` (token kind) and `RBX` (token value/hash).
  - `emit_prologue` / `emit_epilogue`: Emits `55 48 89 E5 48 81 EC <imm32>` (`push rbp; mov rbp, rsp; sub rsp, frame`) and `48 89 EC 5D C3` (`mov rsp, rbp; pop rbp; ret`).
  - `emit_binop`: Emits `48 01 D8` (`add rax, rbx`), `48 29 D8` (`sub rax, rbx`), `48 0F AF C3` (`imul rax, rbx`), `48 99 48 F7 FB` (`cqo; idiv rbx`), `48 39 D8` (`cmp rax, rbx`).
  - `emit_elf64_or_pe32`: Prepends deterministic 64-byte `Elf64_Ehdr` + `Elf64_Phdr` (`PT_LOAD`, `R+X` code / `R+W` data) or PE32+ DOS/NT headers, resolves all forward relocation slots, and writes the runnable output executable via `sys_write`.

```nasm
; Snippet: Stage-0 x86-64 Machine-Code Emitter Primitive (primitive_x86_64.asm)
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

## 3.3 Base ARM64 / AArch64 Assembly Architecture (`vetra/bootstrap/primitive/primitive_aarch64.s`)
- **Calling Convention**: Strict **AAPCS64** (`X0–X7` args/returns, `X29` FP, `X30` LR, 16-byte stack alignment).
- **Fixed 32-bit Instruction Encoding**: Every instruction emitted into the codegen buffer (`X20`) is a single 4-byte little-endian `uint32` (`str w0, [x20], #4`):
  - `emit_prologue`: `stp x29, x30, [sp, #-16]!` (`0xA9BF7BFD`), `mov x29, sp` (`0x910003FD`), `sub sp, sp, #frame`.
  - `emit_movz_imm64`: Encodes 64-bit constants with up to 4 `movz`/`movk` (`hw = 0..3`) instructions.
  - `emit_binop`: `add x0, x1, x0` (`0x8B000020`), `sub x0, x1, x0` (`0xCB000020`), `mul x0, x1, x0` (`0x9B007C20`), `sdiv x0, x1, x0` (`0x9AC00C20`), `cmp x1, x0` (`0xEB00003F`).
  - `emit_b_cond` / `emit_bl`: Encodes PC-relative `imm19` (`b.<cond>`) and `imm26` (`bl`) branch offsets and patches forward jump tables.
  - `emit_elf64_aarch64`: Writes `EM_AARCH64` (`0xB7`) ELF64 executable or Mach-O `arm64` binary.

```gas
// Snippet: Stage-0 AArch64 32-bit Instruction Emitter Primitive (primitive_aarch64.s)
// Inputs: X20 = codegen write pointer, W0 = 32-bit encoded AArch64 instruction
emit_insn32:
    str w0, [x20], #4
    ret

emit_add_x0_x1_x0:              // 0x8B000020 = ADD X0, X1, X0
    movz w0, #0x0020
    movk w0, #0x8B00, lsl #16
    b emit_insn32
```

## 3.4 Stage-0 Code Generation Strategy (single pass, no AST, no register allocation)

Stage 0 is a **one-pass recursive-descent compiler that emits as it parses**: it never builds an AST or IR. Every expression follows the classic accumulator + stack discipline: the value of any sub-expression ends in the accumulator (`RAX` / `X0`); a binary operator evaluates the left operand, saves it, evaluates the right operand into the accumulator, moves it to the second register, restores the left operand and applies the ALU instruction. Locals and parameters live at fixed negative offsets from the frame pointer; there is no register allocation, no instruction scheduling and no constant folding beyond literal parsing. Emitting `x <- (a + b) * 3;` for locals `a=[rbp-8]`, `b=[rbp-16]`, `x=[rbp-24]`:

```nasm
; x86-64 (Stage-0 output)                      ; AArch64 (Stage-0 output)
mov  rax, [rbp-8]        ; a                   ;   ldur x0, [x29, #-8]
push rax                                       ;   str  x0, [sp, #-16]!       (keeps SP 16-byte aligned)
mov  rax, [rbp-16]       ; b                   ;   ldur x0, [x29, #-16]
mov  rbx, rax                                  ;   mov  x1, x0
pop  rax                                       ;   ldr  x0, [sp], #16
add  rax, rbx                                  ;   add  x0, x0, x1
push rax                                       ;   str  x0, [sp, #-16]!
mov  rax, 3                                    ;   mov  x0, #3
mov  rbx, rax                                  ;   mov  x1, x0
pop  rax                                       ;   ldr  x0, [sp], #16
imul rax, rbx                                  ;   mul  x0, x0, x1
mov  [rbp-24], rax       ; x <- ...            ;   stur x0, [x29, #-24]
```

Function calls evaluate arguments left-to-right (source order, which is the only order a one-pass compiler can emit) onto the stack, then pop them in reverse into the argument registers (`RDI, RSI, RDX, RCX, R8, R9` / `X0..X7`), `call`/`bl`, and the result is already in the accumulator. Frame size is not known until the function body ends, so the `sub rsp, imm32` / `sub sp, sp, #imm12` in the prologue is emitted with a placeholder and patched at the closing brace (one fix-up per function). The resulting code is slow and large (roughly 3-6x a naive `-O0` C compiler), which is acceptable: Stage 0 only has to compile `bootstrap_compiler.vtra` once; Stage 1 (full Vetra, VIR-based) produces the optimized code.

---

# 4. STEPS 3 & 4 — STAGE-1 BOOTSTRAP COMPILER (`bootstrap_compiler.vtra` IN `Vetra-0`)

## 4.1 Writing `bootstrap_compiler.vtra` Strictly in `Vetra-0`
`vetra/bootstrap/src/bootstrap_compiler.vtra` is authored using **only** `Vetra-0` constructs (`$struct`, `$var`, `$fn`, `$while`, `$if`, `$buf`, `$ret`), yet implements the **full Vetra compilation pipeline**:
1. **Phase-0 Engine**: Closed `__xxx__` registry, `12`/`28`/`60`-char inner-length check (`E0806`), legacy dunder ban (`E0807`), and pre-AST evaluation.
2. **Full Vetra Lexer & Parser**: All `$` sigils, `@cfg`, `$cls`, `$trait`, `$stmac`, `$pl`/`$ppl`, `$routine*`, `$import`/`$export`, arbitrary-width types.
3. **Full Semantic Checker**: `$stmac` `$struct: $state_*` verification (`E4001`), anti-dunder `$_` / `_$` checks (`E0809`/`E0810`), `$export` guard (`ERR_MOD_501`), and borrow-lite `$own`/`$move` (`E0382`).
4. **SSA VIR & Dual Backends**: Lowers AST to SSA VIR and emits deterministic ELF64 / PE32+ / Mach-O binaries for both `x86_64` and `aarch64`.

## 4.2 Step 4 Execution (Compiling `bootstrap_compiler.vtra` with Stage-0 ASM)
```text
# x86-64 host:
$ ./stage0_host_x86_64 ./vetra/bootstrap/src/bootstrap_compiler.vtra -o ./build/stage1_vetrac

# ARM64 host:
$ ./stage0_host_aarch64 ./vetra/bootstrap/src/bootstrap_compiler.vtra -o ./build/stage1_vetrac
```
At this point, `./build/stage1_vetrac` is a **native compiler written in Vetra, compiled by Vetra's ASM seed**, capable of compiling full `Language-1` Vetra codebases.

---

# 5. STEP 5 — FINAL COMPILER IN FULL VETRA (`Language-1`)

Using `stage1_vetrac`, Vetra compiles the complete production codebase defined in [`vetra-codebase-scaffolding.md`](vetra-codebase-scaffolding.md):
- `vetra/engine_controls/`, `vetra/compiler/`, `vetra/engines/` (including `$vmem`, `vetragot`, async clones, ECC/hot checkpointing, WUBE, `$borrow_checker`, `$vm`, `$dbg`), `vetra/std/` (one package per `docs/std` spec document, 129 documents), and `vetra/non_std/` (one package per `docs/non-std` document, 16).
- Full `Language-1` features are now active: `$cls`, `$trait`, `$stmac`, `$routine*`, `$pl`/`$ppl`, `if $comptime`, `$spec` generics, and six-tier `$vmem` execution.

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

`ERR_BOOT_nnn` are **tool-level string tags** printed as `[ERR_BOOT_012] message` (CLI doc `R2-A1-01`: no numeric registry band is allocated; the proposed `E9230..E9269` tag band in `band-claims.txt` is a CLI-doc proposal). Numbers not listed below (003, 005, 007, 009, 011, 013, 015) are **reserved and never reused** for a different meaning. Stage 0 itself exits with status `1` on any `ERR_BOOT_001..006`; the `vetra bootstrap` driver translates a Step-6 mismatch into exit status `7` ([`../cli/vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md) Section 1.2).

| Error Code | Stage | Condition |
| :--- | :--- | :--- |
| `ERR_BOOT_001` | Step 1 / 2 | Unsupported `Language-1` construct (`$cls`/`$stmac`/`__xxx__`) used inside `Vetra-0` source |
| `ERR_BOOT_002` | Step 2 | Stage-0 ASM arena exhaustion (`> 4 MiB` source or `> 8 MiB` codegen buffer) |
| `ERR_BOOT_004` | Step 2 | Unresolved forward symbol or branch target offset overflow in Stage-0 ASM |
| `ERR_BOOT_006` | Step 2 | Unsupported host OS/ABI target in Stage-0 ELF64 / PE32+ / Mach-O emitter |
| `ERR_BOOT_008` | Step 4 | `bootstrap_compiler.vtra` compilation failed or produced non-executable Stage-1 binary |
| `ERR_BOOT_010` | Step 5 | Stage-1 failed to lower `Language-1` (`$cls`/`$stmac`/`$pl`/`phase0`) in `vetra/compiler/` |
| `ERR_BOOT_012` | Step 6 | **Self-Hosting Mismatch**: `sha256(stage2_vetrac) != sha256(stage3_vetrac)` (non-deterministic emission) |
| `ERR_BOOT_014` | Step 6 | Cross-architecture `x86_64 <-> aarch64` bootstrap parity mismatch |
| `ERR_BOOT_016` | Step 6 | Missing or corrupted `Stage 2` / `Stage 3` attestation seal |

---

# 8. FIRST-TIME PRE-BOOTSTRAP CONVERSION TABLE (ZERO-HOST-COMPILER SEED RULES)

Before `stage1_vetrac` exists, **only** `primitive_x86_64.asm` / `primitive_aarch64.s` and the minimal `Vetra-0` subset exist. Every high-level Vetra construct, Phase-0 token, runtime engine, and ABI primitive must convert into a **zero-dependency `Vetra-0` or raw-assembly seed form**:

| Domain | `Language-1` / High-Level Construct | First-Time Pre-Bootstrap `Vetra-0` / Stage-0 ASM Conversion | Stage-1+ Self-Hosted Target |
| :--- | :--- | :--- | :--- |
| **Phase-0 & Directives** | `__xxx__` Phase-0 tokens, `@cfg`, `$iffn`/`$ifcls` | **Stripped / hard-coded** as literal `int64` constants or `#` build-flag branches in `bootstrap_compiler.vtra` | Full `vetra/engine_controls/` AST evaluator (`E0806`–`E0808`) |
| **Modules & Exports** | `$import`, `$export`, `$pkg` workspaces | **Single-file flat concatenation** (`bootstrap_compiler.vtra`) with globally unique `$fn` / `$struct` names | `$import`/`$export` resolver + `ERR_MOD_501` |
| **Objects & Traits** | `$cls`, `$trait`, `$impl`, vtables, `$@` decorators | **POD `$struct` + explicit `$fn:"name"(ptr obj, ...)`** first-argument passing; no dynamic dispatch | Full `$cls` vtables, `$trait` monomorphization, `$dec` AST weaving |
| **State Machines** | `$stmac` with `$state_*` structs & transitions | **`int64 state_id` tag + `$while` + `$if/$else` dispatch** over POD `$struct` state payloads | Atomic `ActiveStatePointer` swap across 11 `$stmac` models (`E4001`) |
| **Containers** | `$arr`, `$list`, `$dict`, `$set`, `$queue`, `$tree`, `$graph` | **Fixed `$buf[N]: uint8`** or **POD `$struct Slice { ptr data; int64 len; }`** + open-addressed `int64` hash table over `$sys_mmap` arena | Dynamic `$std::collections`, `$std::trees`, `$std::graphs` |
| **Memory & `$vmem`** | six-tier `$vmem`, `$borrow_checker`, `$own`/`$move`, `$dfrag` | **Static `.bss` + monotonic `$sys_mmap` bump arena** (no `free`, no GC, manual `ptr` offsets) | six-tier `$vmem`, `__vetragot__`, NLL `$borrow_checker`, `MPK`/`PKEY` |
| **Control Flow & Loops** | `$for`, `$match`, `$try`/`$catch`, `$defer`, `$saga` | **`$while (cond)` + `$if/$else`** + explicit `int64 err_code` return values (`0` = ok, `< 0` = error) | Full CFG, Tarjan SCC, `$try`/`$catch`, LIFO `$defer` unwind |
| **Strings & Formatting** | `str` UTF-8, interpolation, `$std::strings`, `$std::regex` | **`Slice { ptr data; int64 len; }` raw byte loops** with ASCII byte comparisons (`uint8`) | SIMD UTF-8 `str`, DFA regex engine, formatters |
| **Concurrency & Async** | `$routine*`, `$chan`, `$tc`, `$async_shadow_ring` | **Single-threaded sequential execution** (zero threads, zero locks, zero IRQ handlers) | H-T-W-R Chase-Lev `$tc`, Vyukov `$chan`, `$async_shadow_ring` |
| **Ring-0 `__pipeline__`** | Internal Ring-0 PB-FCFE waitlist pipeline for async surges | **Sequential in-place dispatch**; all instructions retire immediately before next instruction | Ring-0 `__pipeline__` supervisor with deadlock avoidance & PB-FCFE prioritization |
| **Predictive Lookahead** | Multi-step `$spec_predict` ($K=4$), MPU pre-arming, zero-loss cache | **No branch speculation**; direct sequential evaluation of condition | Asynchronous `AsyncLookaheadEngine`, MPU tile pre-arming & near-miss retention |
| **Rate Limiter & Worker Pools** | Token-bucket rate limiter, elastic worker pools, OS giveaway | **Static single process**; no worker spawning or rate throttling | Hardware-paced token-bucket limiter, elastic worker auto-scaling & OS giveaway |
| **Free-Only `$vmem`** | Strict free-memory invariant, zero illegal host access (`E8316`) | **Fixed OS `mmap` allocation**; single monotonic bump pointer | six-tier `$vmem` probing exclusively unallocated free physical memory |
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
| **7** | [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md) | `@cfg`, `$iffn`, `$ifcls`, `$ifstruct`, `$profile` (`dev`/`release`/`realtime`/`size_opt`, plus `.vtramk` `$bootstrap`/`$baremetal`) | Hard-coded target macro flag (`arch_id == 0` x86_64 vs `1` aarch64) | Full conditional compilation & `$bootstrap` deterministic profile |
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
| **5** | [`flowchart-parser-engine.md`](../engines/flowchart-parser-engine.md) | **Stage 2+** | Manual `$if`/`$while` control flow in `bootstrap_compiler.vtra` | SIMD Mermaid + native `$flowchart` -> `$pl`/`$ppl` async DAG execution & Sugiyama layout |
| **6** | [`interpreter-engine.md`](../engines/interpreter-engine.md) | **Stage 2+** | Not needed in bootstrap (Stage-0 & Stage-1 emit native AOT binaries) | Tier-0/1/2 bytecode VM with asynchronous dispatch, non-blocking OSR JIT & REPL |
| **7** | [`memory-safety.md`](../engines/memory-safety.md) | **Stage 1 (Borrow-lite) / Stage 2+ (`$vmem`)** | Static `.bss` + `$sys_mmap` bump arena; manual bounds checks | six-tier `$vmem` (free-only addresses, `E8316`), `__vetragot__`, async `$borrow_checker`, ECC, `MPK`/`PKEY` |
| **8** | [`network-engine.md`](../engines/network-engine.md) | **Stage 2+** | Offline local build only (zero network syscalls in Stage 0/1) | Non-blocking `$netpoller` (`epoll`/`kqueue`/IOCP/DPDK), async QUIC/HTTP/TLS |
| **9** | [`networking-and-distributed.md`](../engines/networking-and-distributed.md) | **Stage 2+** | Single-node single-process bootstrap | Multi-node RDMA `$pshard` `AllReduce`, RPC, asynchronous Raft/Paxos consensus |
| **10** | [`process-and-hardware-control.md`](../engines/process-and-hardware-control.md) | **Stage 0 (`$sys_*`) / Stage 2+ (Full)** | Raw `$sys_open`/`$sys_read`/`$sys_write`/`$sys_close`/`$sys_mmap`/`$sys_exit` | Multi-step lookahead `$spec_predict` MPU tile pre-arming, async NUMA pinning & hardware telemetry |
| **11** | [`regex-parser-engine.md`](../engines/regex-parser-engine.md) | **Stage 1 (ASCII) / Stage 2+ (SIMD DFA)** | Hand-written byte-scanner `$fn` loops in `bootstrap_compiler.vtra` | Non-backtracking Glushkov/Thompson SIMD DFA engine with non-blocking stream scanning |
| **12** | [`security-and-cryptography.md`](../engines/security-and-cryptography.md) | **Stage 1 (SHA-256) / Stage 2+ (Full)** | Pure `Vetra-0` `sha256` function for `Stage 2 == Stage 3` verification | Asynchronous crypto coprocessor offloading, AEAD, Ed25519, PQ ML-KEM, enclave attestation |
| **13** | [`tensor-engine.md`](../engines/tensor-engine.md) | **Stage 2+** | Deferred (no multidimensional tensor contractions during stage-0/1 compiler self-hosting) | Fused Tensor Engine (`@`, `@*`, `@@`, `*@`, `$diagconv`, `$einsum`, zero-wait streaming DMA) |
| **14** | [`testing-and-benchmarking.md`](../engines/testing-and-benchmarking.md) | **Stage 1 (`sha256` self-test) / Stage 2+** | Exit-code shell harness + deterministic `Stage 2 == Stage 3` hash check | Asynchronous `$test` runner, non-blocking fuzzing worker pools & PMU benchmark timers |
| **15** | [`translational-engine.md`](../engines/translational-engine.md) | **Stage 2+** | Zero foreign-language dependency (pure ASM + `Vetra-0` seed) | Polyglot C/Python/Rust/JS/Go FFI + `.pt`/`.safetensors`/`.onnx` stores with non-blocking async FFI |
| **16** | [`weights-update-and-backpropagation-engine.md`](../engines/weights-update-and-backpropagation-engine.md) | **Stage 2+** | Deferred (no ML/DL tensors during compiler self-hosting) | Asynchronous reverse-mode autodiff, non-blocking parameter updates, `$async_shadow_ring` gradient synchronization |

---

# 11. EXHAUSTIVE CORE STANDARD LIBRARY CONVERSION TABLE (ALL 33 `docs/std/core/*.md`)

Every library in `docs/std/core/` maps from its pre-bootstrap `Vetra-0` seed equivalent (for `bootstrap_compiler.vtra`) to its Stage-1+ `$default` self-hosted package:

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
| **9** | [`std-encoding-library.md`](../std/core/std-encoding-library.md) (`$std::encoding`) | Raw hex/LEB128/ASCII byte encoders in `bootstrap_compiler.vtra` | Base64, Hex, UTF-8/16/32, Varint, CBOR, Percent encoding | Tier 1 (Stage 1/2) |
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
| **24** | [`std-regex-library.md`](../std/core/std-regex-library.md) (`$std::regex`) | Manual character-class `$if` checks in `bootstrap_compiler.vtra` lexer | Compiled DFA regex matcher & capture groups | Tier 2 (Stage 2) |
| **25** | [`std-routines-library.md`](../std/core/std-routines-library.md) (`$std::routines`) | Synchronous `$fn` call stack only | `$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine`, `$chan` | Tier 2 (Stage 2) |
| **26** | [`std-serialization-and-marshal-library.md`](../std/core/std-serialization-and-marshal-library.md) (`$std::marshal`) | Raw LE byte writes of POD `$struct` fields to `$buf` | Versioned binary marshal, endian codecs, schema validation | Tier 2 (Stage 2) |
| **27** | [`std-stl-containers-library.md`](../std/core/std-stl-containers-library.md) (`$std::stl`) | POD `$struct` arrays + bump-allocated buffers | C++-STL-parity `Vector`, `Map`, `UnorderedMap`, `PriorityQueue` | Tier 2 (Stage 2) |
| **28** | [`std-streams-library.md`](../std/core/std-streams-library.md) (`$std::streams`) | Unbuffered `$sys_read`/`$sys_write` file descriptors `0/1/2` | Async/buffered byte & object streams with backpressure | Tier 2 (Stage 2) |
| **29** | [`std-strings-and-format-library.md`](../std/core/std-strings-and-format-library.md) (`$std::strings`) | `Slice { ptr; int64 len; }` + `u64_to_dec`/`hex` byte loop | Full UTF-8 `String`, `$fmt` interpolation, split/join/trim | Tier 1 (Stage 1) |
| **30** | [`std-sync-library.md`](../std/core/std-sync-library.md) (`$std::sync`) | Single-threaded (no-op synchronization) | `Mutex`, `RwLock`, `Semaphore`, `CondVar`, `Once`, EBR RCU | Tier 2 (Stage 2) |
| **31** | [`std-time-library.md`](../std/core/std-time-library.md) (`$std::time`) | **Zero timestamps in Stage-1/2/3** (`Stage 2 == Stage 3` determinism!) | Monotonic `Instant`, `Duration`, `SystemTime`, `$tc` timers | Tier 2 (Stage 2) |
| **32** | [`std-utilities-library.md`](../std/core/std-utilities-library.md) (`$std::utilities`) | Explicit `int64` min/max/clamp/swap `$fn` helpers | `Option`, `Result`, `Pair`, `Any`, `ScopeGuard`, bit-twiddling | Tier 1 (Stage 1) |
| **33** | [`std-flowchart-library.md`](../std/core/std-flowchart-library.md) (`$std::flowchart`) | Manual `$if`/`$else` control flow | Executable flowchart AST, node layout, Mermaid exporter (core package set; rules in [`../others/flowchart-rules.md`](../others/flowchart-rules.md)) | Stage 2 |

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
 [Stage 1]: bootstrap_compiler.vtra (Vetra-0 Binary)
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
     - Enforce Strict Free-Memory Mapping for $vmem (Zero-UB, E8316)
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
   - The Stage-0 Assembly Host Compiler (`primitive_x86_64.asm` and `primitive_aarch64.s`) is designed to be fully verifiable, audit-pure, and bug-free in under 2,000 instructions per architecture.
   - Introducing asynchronous thread schedulers, lock-free work-stealing rings, or non-blocking interrupt dispatch into Stage-0 would introduce race conditions, platform-dependent timing variations, and irreducible bootstrap complexity.
   - Therefore, `Vetra-0` guarantees **deterministic sequential execution**: every instruction executes and retires in-place before the next instruction is fetched.

2. **The Asynchronous Ignition in Stage 2**:
   - When `stage1_vetrac` compiles the full Vetra codebase, it compiles `vetra/engines/execution/` containing the full asynchronous infrastructure:
     - `ring0_pipeline.vtra`: Internal Ring-0 PB-FCFE waitlist pipeline.
     - `async_rate_limiter.vtra`: Hardware token-bucket rate limiter.
     - `async_worker_pool.vtra`: Elastic worker auto-scaler & load balancer.
     - `tc_os_giveaway.vtra`: Traffic Controller cooperative preemption & OS priority giveaway.
     - `sync_fallback_engine.vtra`: Catastrophic synchronous fallback recovery engine.
     - `vmem_boundary_guard.vtra`: Strict free-only memory validator (`E8316`).
     - `mpu_prearm_controller.vtra`: Multi-step predictive lookahead `$spec_predict`.
   - Once compiled into `stage2_vetrac`, the runtime transitions into **Hyper-Async Mode with Minimal Internal/Backend Synchronous Gates**. Only non-deferrable internal/backend invariants execute synchronously, while all subsequent userland, compiler-pass, I/O, and Stage 3 compilation tasks execute through non-blocking asynchronous dispatch and `$intr`/`$intr_cycle` completions.

| Bootstrap / Runtime Phase | Minimal Synchronous Gates (**Vetra-Internal & Backend-Necessary Only**) | Asynchronous Execution (**`$intr`/`$intr_cycle` & `$async`/`$handle[T]`**) |
| :--- | :--- | :--- |
| **Stage 0 & Stage 1** | `_start`, stack/BSS init, CPUID/feature probe, deterministic `bootstrap_compiler.vtra` seed | None (strictly sequential seed for bit-identical `stage1_vetrac` reproducibility) |
| **Stage 2+ Runtime** | Top-half ISR ack, atomic `__pipeline__` slot commit (`cmpxchg16b`/`ldaxp`), TLB/page-table commit, capability/FFI traps, key zeroization, catastrophic freeze | Parallel Stage 2/3 AST/IR passes, multi-target codegen, `$vmem` DMA tiering, worker pools, `$spec_predict`, bottom-half `$intr` deferral |

## 12.2 Ring-0 `__pipeline__` Bootstrap Lowering & Assembly Hooks

1. **Supervisory Waitlist Construction**:
   - During Stage 2 bootstrapping, the runtime allocates the privileged Ring-0 `__pipeline__` ring buffer.
   - At the assembly level, `bootstrap_compiler.vtra` lowers `__pipeline__` enqueue and dispatch hooks into architecture-specific primitives:
     - **x86-64**: Utilizes `cmpxchg16b` for atomic two-pointer ring head/tail updates and `int 0x2A` for kernel-level preemption interrupts.
     - **ARM64**: Utilizes `ldaxp`/`stlxp` load-acquire/store-release exclusives and `svc #0x2A` for privileged supervisor calls.
   - These instructions are restricted to the runtime engine supervisor (Ring 0) and are inaccessible to normal userland code (`E0801`–`E0810`).

2. **Deadlock-Free Topological Drain**:
   - During the self-hosting build step (`stage2_vetrac` compiling `stage3_vetrac`), thousands of AST nodes and code generation units are dispatched asynchronously into `__pipeline__`.
   - The PB-FCFE scheduler drains the pipeline using a cycle-detecting Tarjan DAG resolver, ensuring that forward dependencies (e.g., struct layout before field access lowering) are satisfied before execution.

## 12.3 Pre-Bootstrap Emulation of Asynchronous Primitives

To allow early tests and bootstrap tooling to interact with asynchronous engine signatures before Stage 2 is complete, `bootstrap_compiler.vtra` implements **zero-overhead synchronous emulation**:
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
                  │   - x86-64 CISC (primitive_x86_64.asm)    │
                  │   - ARM64 RISC  (primitive_aarch64.s)     │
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
│ - RISC-V PENDING  │       │ - Intel Xe XMX    │         │ - Qualcomm HVX    │
└───────────────────┘       └───────────────────┘         └───────────────────┘
```

## 13.1 Cross-Architecture Bootstrapping Matrix
| Host Platform (Stage 0/1) | Target Platform (Stage 2/3) | Cross-Bootstrap Lowering Strategy | Verification Mandate |
| :--- | :--- | :--- | :--- |
| **x86-64 Linux/Win64** | **x86-64 Native** | Direct native execution; compiles using Stage-0 x86 assembly host | `sha256(stage2) == sha256(stage3)` |
| **x86-64 Linux/Win64** | **ARM64 (AArch64)** | Stage-1 emits ARM64 ELF64/Mach-O binary directly via VIR SSA | Cross-architecture roundtrip bit-identity check |
| **ARM64 macOS/Linux** | **ARM64 Native** | Direct native execution; compiles using Stage-0 ARM64 assembly host | `sha256(stage2) == sha256(stage3)` |
| **ARM64 macOS/Linux** | **x86-64 Linux/Win64** | Stage-1 emits x86-64 ELF64/PE32+ binary directly via VIR SSA | Cross-architecture roundtrip bit-identity check |
| **x86-64 / ARM64** | **NVIDIA GPU (PTX)** | Ahead-Of-Time (AOT) emission of PTX bytecode + embedded fatbinary | Device-side driver JIT verification (`cuModuleLoadData` / `cuLibraryLoadData` with the PTX or fatbinary image; JIT errors surface as `CUDA_ERROR_INVALID_PTX`) |
| **x86-64 / ARM64** | **AMD GPU (CDNA/RDNA)** | AOT emission of GCN ISA (`gfx90a`/`gfx1100`) via HSA code objects | ROCm/HSA validation (`hsa_code_object_reader_create_from_memory` + `hsa_executable_load_agent_code_object`; legacy `hsa_code_object_deserialize` is HSA code-object v2 only) |
| **x86-64 / ARM64** | **Intel GPU (Xe)** | AOT emission of Level Zero SPIR-V bytecode with XMX descriptors | Intel Compute Runtime validation (`zeModuleCreate` with `ZE_MODULE_FORMAT_IL_SPIRV`; build log via `zeModuleBuildLogGetString`) |
| **x86-64 / ARM64** | **Google TPU** | StableHLO emission, compiled by the PJRT `libtpu` plugin at load time (no public TPU ISA; see TPU doc Section 1.2) | `PJRT_Client_Compile` success + topology key match |
| **ARM64 Apple Silicon** | **Apple SME / AMX / ANE / AGX** | SME streaming kernels (M4+, public ISA); AMX words only behind the unsupported flag; ANE through Core ML MIL packages; AGX through run-time-compiled MSL | Metal / Core ML load validation; AMX/ANE paths are `PENDING` (R2-I2-04, see [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md)) |
| **x86-64 / ARM64** | **AWS Trainium / Inferentia** | StableHLO module -> `neuronx-cc` -> NEFF (outside the lineage); native NKI emission `PENDING` (R2-I2-05) | Neuron runtime (`nrt_load`) validation |
| **x86-64 / ARM64** | **Qualcomm Hexagon (HVX/HMX)** | Hexagon assembly -> `EM_QDSP6` shared object, FastRPC skel/stub pair | DSP-side loader signature check (unsigned PD for dev) |
| **x86-64 macOS / ARM64 macOS** | **Mach-O host** | Dynamically linked Mach-O against `libSystem` with ad-hoc code signature (Section 16.3) | `codesign --verify` equivalent: Vetra's own CodeDirectory check |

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

## 14.1 Cross-Language Self-Hosting & Bootstrap Parity Matrix

| Capability | C (`gcc` / `clang`) | C++ | Python (`CPython`) | Rust (`rustc`) | Java (`javac`) | Vetra (`Stage-0 ASM -> Stage-3`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Seed root | C89 / Mes / Stage0-hex0 | C++17 host | C compiler | `mrustc` / prior `rustc` | prior JDK | Zero-external-compiler `primitive_x86_64.asm` / `primitive_aarch64.s` |
| Bootstrap dialect | C subset | C++ subset | Python + C | Rust subset | Java N-1 | Strict `Vetra-0` (`Language-0`) linear bump-arena subset |
| Bit-exact verification | `compare-debug` / Stage2==3 | same | n/a | `stage1 == stage2` | reproducible-builds | `SHA-256(stage2_vetrac) == SHA-256(stage3_vetrac)` |
| Trusting-trust defense | Diverse Double-Compiling | DDC | source audit | `mrustc` + `rustc` DDC | JDK source build | Native DDC + Stage-0 ASM byte-auditable seed |
| Cross-arch emission | `--target` | `--target` | n/a | `--target` | bytecode | Single-binary VIR SSA emitting x86-64, ARM64, PTX, CDNA, Xe, TPU |

Precedent-by-precedent analysis is in Section 18.

## 14.2 Bootstrap Pipeline Contracts & Invariants

| Stage / Symbol | Contract & Complexity | Thread-Safety & Memory Ownership |
| :--- | :--- | :--- |
| `Stage-0 ASM` (`Vetra-0` -> `Stage-1`) | Single-pass `O(N)` lexer/codegen; deterministic bump arena (17 MiB default, `--arena-mb` up to 64 MiB); zero heap `free` | Single-threaded synchronous (`SISE`); exits `0` or `1` with an `ERR_BOOT_001..006` tag |
| `Stage-1` (`Language-1` -> `Stage-2`) | Compiles full `vetrac` in `Vetra-0` dialect; `O(N log N)` register alloc (linear scan) | Deterministic symbol table order; zero timestamps or host-path leaks |
| `Stage-2` -> `Stage-3` | Full optimizing self-hosted compiler; must produce bit-identical ELF/PE/Mach-O | Epoch-locked arena release; `SHA-256` verified before retiring Stage-0 ASM |
| `verify_repro_sha256` | `$fn:"verify_repro_sha256"(str path_a, str path_b) -> Result[bool, str]` (`O(bytes)`; error tag `ERR_BOOT_012`/`ERR_BOOT_016`) | Streams both binaries in 64 KB `$vmem` slabs; returns exact first-diff offset on mismatch |

## 14.3 Edge Cases & Failure Modes (`ERR_BOOT_001`-`ERR_BOOT_016`)

1. **Non-deterministic section ordering**: Hash-map iteration order or ASLR pointer values leaking into `.rodata`/`.symtab` causes `Stage-2 != Stage-3` (`ERR_BOOT_012`); all compiler tables MUST sort by canonical `(module_id, symbol_id)`.
2. **Bump arena exhaustion in Stage-0**: If `bootstrap_compiler.vtra` exceeds the fixed Stage-0 regions (4 MiB source, 8 MiB codegen, 16,384 symbols, 65,536 fix-ups), Stage-0 aborts cleanly with `ERR_BOOT_002` and prints the required `--arena-mb` value; an unresolved forward symbol or branch displacement overflow is `ERR_BOOT_004`.
3. **Forbidden `Language-1` construct in `Vetra-0`**: Using `$async`, `$gc`, `$cls`, `$stmac`, any `__xxx__`, or integer `/` inside `bootstrap_compiler.vtra` triggers `ERR_BOOT_001` at Stage-0 parse time.
4. **Cross-endian / cross-ABI host-to-target**: Stage-1 targeting AArch64 from x86-64 MUST emit 16-byte stack-aligned AAPCS64 frames and little-endian ELF64 headers identically to native AArch64 Stage-1.
5. **Host-dependent bytes**: a Stage-1 that embeds `argv[0]`, the working directory, environment strings, `uname` output, a build-id or a wall-clock value diverges between runs (`ERR_BOOT_012`); the writer zeroes ELF/PE/Mach-O timestamps, omits `.note.gnu.build-id`, and derives Mach-O `LC_UUID` from the content hash of the other load commands plus segments.
6. **Different ISA, same source**: x86-64 and AArch64 outputs *differ* by construction; `Stage 2 == Stage 3` is compared **per architecture** (and, for the cross check, `x86_64 -> aarch64 -> x86_64` yields the same x86-64 bytes as the native build, `ERR_BOOT_014` otherwise).
7. **Attestation seal** missing/corrupt: `ERR_BOOT_016` (the seal binds `sha256(cA)`, `X1`, `X2` and the arch matrix per the DDC protocol in [`../engines/compilation-engine.md`](../engines/compilation-engine.md) Section 11.4).

## 14.4 Pure-Vetra Worked Example: Stage-2 vs Stage-3 Hash Gate

```vetra
$struct: $state_gate_hashing { uint64 bytes_hashed; }
$struct: $state_gate_passed { uint64 total_bytes; }
$struct: $state_gate_failed { uint64 first_diff_byte; }

$stmac: $BootHashGateFSM {
    $states: [ $state_gate_hashing, $state_gate_passed, $state_gate_failed ];
    $initial: $state_gate_hashing;
    $transitions: [
        $state_gate_hashing -> $state_gate_passed,
        $state_gate_hashing -> $state_gate_failed
    ];
}

# Compare the SHA-256 hex digests produced by `sha256sum` / the in-tree `$std::hash::sha256`
# for the two self-compiled binaries.  Execution class: COMPUTE (pure); producing the digests is ASYNC I/O.
$fn:"run_bootstrap_gate"(str stage2_sha256, str stage3_sha256) -> Result[bool, str] {
    if (stage2_sha256.len() != 64 || stage3_sha256.len() != 64) {
        $ret Err("ERR_BOOT_016");               # malformed / missing digest or seal
    }
    if (stage2_sha256 != stage3_sha256) {
        $ret Err("ERR_BOOT_012");               # self-hosting mismatch -> driver exit status 7
    }
    $ret Ok(true);
}

$test: "gate_detects_mismatch" {
    $var: str a <- "0000000000000000000000000000000000000000000000000000000000000000";
    $var: str b <- "0000000000000000000000000000000000000000000000000000000000000001";
    assert_eq(run_bootstrap_gate(a, a)?, true);
    assert_eq(run_bootstrap_gate(a, b), Err("ERR_BOOT_012"));
    assert_eq(run_bootstrap_gate(a, "short"), Err("ERR_BOOT_016"));
}
```

## 14.5 Performance, Platform & Test Guidance

- **Performance notes**: Stage-0 ASM compiles `bootstrap_compiler.vtra` in `< 50 ms` (single pass, no optimization; dominated by file I/O); Stage-1 -> Stage-2 -> Stage-3 full self-host completes in `< 5 s` on 8 cores for the target source size. These are design budgets, validated by the bootstrap CI benchmark (`$bench: "bootstrap_end_to_end"`).
- **Platform notes**: Linux uses ELF64 (`x86_64` / `aarch64`); macOS uses Mach-O (`x86_64` / `arm64`) with ad-hoc code signing; Windows uses PE32+ with `.pdata`/`.xdata` unwinding. Per-format byte-level layouts: Section 16.
- **Test & benchmark guidance**: CI MUST run the full Stage-0 -> Stage-1 -> Stage-2 -> Stage-3 pipeline on both `x86_64` and `aarch64` runners on every compiler PR, plus DDC cross-verification; macOS and Windows runners are required for the Mach-O/PE emitters because those formats cannot be validated by the Linux kernel loader.

## 14.6 Cross-Links
[`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md) · [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md) · [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md) · [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md) · [`targets.md`](targets.md) · [`../engines/compilation-engine.md`](../engines/compilation-engine.md)

---

# 15. `Vetra-0` FORMAL DEFINITION & STAGE-0 DATA STRUCTURES

## 15.1 Lexical structure

| Class | Rule |
| :--- | :--- |
| Source encoding | UTF-8; Stage 0 accepts bytes `>= 0x80` only inside string literals and comments (identifiers are ASCII) |
| Whitespace | space, `\t`, `\n`, `\r` (the output is identical for LF/CRLF sources); no significant indentation |
| Comments | `#` to end of line; `/? ... ?/` block (does not nest; unterminated is `E0812`, handled by Stage 1+ - Stage 0 reports `ERR_BOOT_001`) |
| Identifier | `[A-Za-z_][A-Za-z0-9_]*`, length `<= 60`; any identifier of the form `__x__` is `ERR_BOOT_001` (no dunders in the seed) |
| Keyword | `$struct $fn $var $buf $if $else $while $break $continue $ret` and intrinsic names `$sys_open $sys_read $sys_write $sys_close $sys_mmap $sys_exit` |
| Integer literal | decimal `[0-9]+`, hexadecimal `0x[0-9A-Fa-f]+`, binary `0b[01]+`; `_` digit separators allowed; value must fit 64 bits (two's complement wrap for values `>= 2^63`) |
| String literal | `"..."` with escapes `\n \t \r \\ \" \0 \xHH`; lowers to a `(ptr, len)` pair into `.rodata` |
| Operators | the set in Section 2.1; `<-` assignment; `->` return-type arrow |

## 15.2 Grammar (EBNF)

```text
program     = { struct_decl | buf_decl | fn_decl } ;
struct_decl = "$struct:" IDENT "{" { type IDENT ";" } "}" ;
buf_decl    = "$buf[uint8:" INT "]" IDENT ";" ;
fn_decl     = "$fn:" STRING "(" [ param { "," param } ] ")" [ "->" type ] block ;
param       = type IDENT ;
type        = "int64" | "uint64" | "uint8" | "bool" | "ptr" | "void" | IDENT ;   (* IDENT = struct name, by pointer *)
block       = "{" { stmt } "}" ;
stmt        = "$var:" type IDENT "<-" expr ";"
            | lvalue "<-" expr ";"
            | "$if" "(" expr ")" block [ "$else" ( block | "$if" "(" expr ")" block ... ) ]
            | "$while" "(" expr ")" block
            | "$break" ";" | "$continue" ";"
            | "$ret" [ expr ] ";"
            | expr ";" ;
lvalue      = IDENT | IDENT "." IDENT ;
expr        = or_e ;                                       (* precedence, lowest to highest: *)
or_e        = and_e { "||" and_e } ;
and_e       = bor_e { "&&" bor_e } ;
bor_e       = bxor_e { "|" bxor_e } ;   bxor_e = band_e { "^" band_e } ;   band_e = eq_e { "&" eq_e } ;
eq_e        = rel_e { ( "==" | "!=" ) rel_e } ;
rel_e       = sh_e  { ( "<" | "<=" | ">" | ">=" ) sh_e } ;   (* non-associative: a < b < c is rejected *)
sh_e        = add_e { ( "<&s" | ">&s" ) add_e } ;
add_e       = mul_e { ( "+" | "-" ) mul_e } ;
mul_e       = un_e  { ( "*" | "//" | "%" ) un_e } ;
un_e        = ( "-" | "!" | "~" ) un_e | primary ;
primary     = INT | STRING | "true" | "false" | IDENT | IDENT "." IDENT
            | IDENT "(" [ expr { "," expr } ] ")" | "(" expr ")" ;
```

Calls to the intrinsics use the same call syntax (`$sys_write(2, msg, 12)`). The grammar is LL(1) except the `$if/$else $if` chain; Stage 0 therefore needs one token of lookahead.

## 15.3 Stage-0 table layouts

| Structure | Layout (little-endian, 8-byte fields) | Notes |
| :--- | :--- | :--- |
| Token (16 B) | `u32 kind; u32 line; u64 value` | `value` = integer value / name hash / string `.rodata` offset; kinds: `EOF=0, IDENT=1, INT=2, STR=3, KW_*=16.., OP_*=64..` |
| Symbol record (64 B) | `u64 name_hash; u64 kind; u64 offset_or_addr; u64 size; u64 param_count; u64 name_off; u64 name_len; u64 type_ref` | kinds: `1 fn, 2 struct, 3 buf, 4 local, 5 param, 6 field`; `name_off/name_len` index `.rodata` for collision checks |
| Fix-up (16 B) | `u64 site_ptr; u64 label_id` | one per forward `call/jmp/jcc/bl/b/b.cond/cbz`; patched when the label/function is defined |
| Frame slot | `[rbp - 8*(1+slot)]` / `[x29, #-8*(1+slot)]` | parameters are spilled to slots at function entry; no register-resident locals |
| Output sections | code, `.rodata`, `.data/.bss` sizes tracked as `u64` | headers are written last when sizes are final |

Hashing is FNV-1a 64 (Section 15.4); the symbol table is open-addressed with linear probing and never deletes (scopes are handled by a symbol-stack watermark: leaving a function truncates its locals).

## 15.4 Determinism rules of the seed

1. No uninitialised reads: all five arena regions are zero-filled by the kernel (`MAP_ANONYMOUS` / `VirtualAlloc` guarantee zero pages).
2. Hash function is fixed (no per-process seed); probe order is deterministic; symbols are emitted in definition order.
3. No timestamps, no pids, no paths, no environment access: Stage 0 reads only `argv[1]` (source), `argv[3]` (output) and options.
4. Output creation uses `O_CREAT|O_TRUNC` then `fchmod(0755)`, so the final file mode does not depend on `umask`.
5. The generated binary does not embed any address of Stage 0's own arena.

---

# 16. ISA, SYSCALL ABI & BINARY-FORMAT REFERENCE FOR THE SEED

## 16.1 `$sys_*` lowering matrix

| Intrinsic | Linux x86-64 (`syscall`; `RAX`=nr; args `RDI,RSI,RDX,R10,R8,R9`) | Linux AArch64 (`svc #0`; `X8`=nr; args `X0-X5`) | macOS arm64 (`svc #0x80`; `X16`=nr) | Windows x64 (kernel32) | Linux RISC-V 64 (extra target, not in `targets.md`; not assembled on the host) | Linux x86-32 (legacy, not a target) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `$sys_open(path, flags, mode)` | `openat` 257 (`AT_FDCWD=-100`) | `openat` 56 (`AT_FDCWD=-100`) | `open` 5 (libSystem `_open` in practice) | `CreateFileA` (`GENERIC_READ 0x80000000` / `GENERIC_WRITE 0x40000000`, `OPEN_EXISTING 3` / `CREATE_ALWAYS 2`, `FILE_ATTRIBUTE_NORMAL 0x80`) | `openat` 56 (`ecall`, `a7`=nr, `AT_FDCWD=-100`) | `openat` 295 (`int 0x80`, `eax`=nr; args `ebx,ecx,edx,esi`; `open` 5 also exists) |
| `$sys_read(fd, p, n)` | `read` 0 | `read` 63 | `read` 3 | `ReadFile` | `read` 63 | `read` 3 |
| `$sys_write(fd, p, n)` | `write` 1 | `write` 64 | `write` 4 | `WriteFile` (stdout/stderr from `GetStdHandle(-11/-12)`) | `write` 64 | `write` 4 |
| `$sys_close(fd)` | `close` 3 | `close` 57 | `close` 6 | `CloseHandle` | `close` 57 | `close` 6 |
| `$sys_mmap(len)` | `mmap` 9 (`PROT_READ|PROT_WRITE`=3, `MAP_PRIVATE|MAP_ANONYMOUS`=`0x22`) | `mmap` 222 (same flag values) | `mmap` 197 (`MAP_ANON=0x1000`, so flags `0x1002`) | `VirtualAlloc(NULL, len, 0x3000, 0x04)` | `mmap` 222 (same flag values) | `mmap2` 192 (6 args in `ebx,ecx,edx,esi,edi,ebp`, offset in 4096-byte pages; `mmap` 90 takes a struct pointer) |
| `$sys_exit(code)` | `exit_group` 231 | `exit_group` 94 | `exit` 1 | `ExitProcess` | `exit_group` 94 | `exit_group` 252 |
| error convention | `RAX` in `[-4095,-1]` = `-errno` | `X0` in `[-4095,-1]` = `-errno` | carry flag set, `X0` = errno | `0`/`INVALID_HANDLE_VALUE`, `GetLastError` (not used by Stage 0) | `a0` in `[-4095,-1]` = `-errno` | `eax` in `[-4095,-1]` = `-errno` |

The two added columns were checked against the kernel UAPI headers on the build host (`asm/unistd_32.h`, `asm-generic/unistd.h`, which RISC-V 64 shares with AArch64); the RISC-V 64 column is **not assembled on the host** (no cross assembler), and RISC-V stays an extra manifest target whose lowering is `PENDING CONVENTION (R2-I1-03)` in the scaffolding document. Register, instruction and variadic-argument tables per architecture are in [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md) section 2.5 and, for the libc-free `printf`, [`../std/core/std-io-library.md`](../std/core/std-io-library.md) section 9 and [`../std/core/std-strings-and-format-library.md`](../std/core/std-strings-and-format-library.md) section 9.

Linux open flags (identical values on x86-64, AArch64, RISC-V 64 and x86-32): `O_WRONLY 0x1`, `O_CREAT 0x40`, `O_EXCL 0x80`, `O_TRUNC 0x200`. AArch64 Linux has **no** `open`, `fork`, `dup2`-class legacy calls (only the `asm-generic` set), which is why `$sys_open` is defined as `openat(AT_FDCWD, ...)` everywhere. Additional numbers used after Stage 0: x86-64 `fchmod 91`, `munmap 11`, `mprotect 10`, `clone 56`, `futex 202`, `getrandom 318`; AArch64 `fchmod 52`, `munmap 215`, `mprotect 226`, `clone 220`, `futex 98`, `getrandom 278`; both `io_uring_setup/enter/register = 425/426/427` (unified numbering for syscalls added after 2019).

### 16.1.1 AArch64 operator lowering used by Stage 0 (A64 encodings, verified against the Arm ARM)

| `Vetra-0` operation | AArch64 | Encoding (accumulator `x0`, second operand `x1`) |
| :--- | :--- | :--- |
| `a + b`, `a - b` | `add x0, x1, x0` / `sub x0, x1, x0` (operands swapped by the emit order) | `0x8B000020` / `0xCB000020` |
| `a * b` | `mul x0, x1, x0` (= `madd x0,x1,x0,xzr`) | `0x9B007C20` |
| signed divide | `sdiv x0, x1, x0` | `0x9AC00C20` |
| `a & b`, `a \| b`, `a ^ b` | `and/orr/eor x0, x1, x0` | `0x8A000020` / `0xAA000020` / `0xCA000020` |
| `a <&s n`, `>&s` logical, `>&s` arithmetic | `lslv/lsrv/asrv x0, x1, x0` | `0x9AC02020` / `0x9AC02420` / `0x9AC02820` |
| `-a`, `~a` | `sub x0, xzr, x0` / `orn x0, xzr, x0` | `0xCB0003E0` / `0xAA2003E0` |
| compare | `cmp x1, x0` (= `subs xzr, x1, x0`) | `0xEB00003F` |
| `==` -> value | `cset x0, eq` / `ne` | `0x9A9F17E0` / `0x9A9F07E0` |
| load byte `load_u8(p+i)` | `ldrb w0, [x0, x1]` | `0x38616800` |
| store byte | `strb w2, [x0, x1]` | `0x38216802` |
| prologue | `stp x29, x30, [sp, #-16]!` ; `mov x29, sp` | `0xA9BF7BFD` ; `0x910003FD` |
| return | `ldp x29, x30, [sp], #16` ; `ret` | `0xA8C17BFD` ; `0xD65F03C0` |
| `bl label` / `b label` | `imm26` PC-relative (+-128 MiB) | `0x94000000 \| imm26` / `0x14000000 \| imm26` |
| `b.cond` / `cbz` | `imm19` PC-relative (+-1 MiB) | `0x54000000 \| (imm19<<5) \| cond` / `0xB4000000 \| (imm19<<5) \| Rt` |
| `svc #0` | Linux syscall | `0xD4000001` |

AArch64 hardware divide **does not trap**: `sdiv`/`udiv` by zero returns `0` and `INT64_MIN / -1` returns `INT64_MIN` (Arm ARM `SDIV`), so the seed emits the explicit zero/overflow test before every `//`/`%` to give both ISAs the same behaviour (the trap stub). Floored division/remainder, `x0 = a`, `x1 = b`: `sdiv x2,x0,x1` ; `msub x3,x2,x1,x0` (r = a - q*b) ; `cbz x3, done` ; `eor x4,x3,x1` ; `tbz x4,#63,done` ; `sub x2,x2,#1` ; `add x3,x3,x1`. Branch ranges matter on AArch64: a conditional branch reaches only +-1 MiB, so Stage 0 emits `b.<inverse cond> skip; b target` pairs (the 26-bit `b` reaches +-128 MiB, enough for the 8 MiB codegen buffer) instead of relying on `b.cond` to far targets.

### 16.1.2 BSD (FreeBSD) and Windows NT transition rows, with stability caveats

FreeBSD and the native Windows NT interface are **not** targets of [`targets.md`](targets.md) (the Windows target uses the kernel32 column above, macOS the macOS column). The rows below are a reference so that the `$sys_*` matrix and the libc interop rules of [`../std/core/std-clib-library.md`](../std/core/std-clib-library.md) section 13.7 agree on what each OS kernel boundary is. **No Stage-0 or Stage-1 code lowers to these rows.** Numbers were recalled from the FreeBSD `syscalls.master` and are *not verifiable on the build host* (a Linux guest): they are flagged `PENDING CONVENTION (R5-LIBC-01)` until a FreeBSD host assembles and runs them.

| Item | FreeBSD amd64 | FreeBSD arm64 | Windows x64 native (`ntdll`) |
| :--- | :--- | :--- | :--- |
| trap instruction | `syscall` | `svc #0` | `syscall` (the stub tests bit 0 of `SharedUserData.SystemCall` at `0x7FFE0308`: set selects `int 0x2E`, clear selects `syscall`) |
| number register | `RAX` | `X8` | `EAX` (a per-build index into the SSDT, **not stable**) |
| argument registers | `RDI,RSI,RDX,R10,R8,R9` | `X0-X5` | `R10` (a copy of `RCX`, because `syscall` overwrites `RCX`), `RDX,R8,R9`, then the stack from `[RSP+0x28]` at the stub entry |
| result and error | `RAX`; error = carry flag `CF=1` and `RAX` = positive `errno` | `X0`; error = `PSTATE.C=1` and `X0` = positive `errno` | `EAX` = `NTSTATUS`; failure when the high bit is set (`NT_SUCCESS(s)` is `s >= 0`) |
| `open` / `openat` | `openat` 499 (`AT_FDCWD=-100`; `O_WRONLY 1`, `O_CREAT 0x200`, `O_EXCL 0x800`, `O_TRUNC 0x400`) | same numbers (shared `syscalls.master`) | `NtCreateFile` |
| `read` / `write` / `close` | 3 / 4 / 6 | 3 / 4 / 6 | `NtReadFile` / `NtWriteFile` / `NtClose` |
| `mmap` (anonymous) | `mmap` 477 (`MAP_PRIVATE 2`, `MAP_ANON 0x1000`, so flags `0x1002`) | 477 | `NtAllocateVirtualMemory(MEM_RESERVE\|MEM_COMMIT, PAGE_READWRITE)` |
| `exit` | `exit` 1 | 1 | `NtTerminateProcess` |
| stability | the number table is stable *per release* and old numbers are kept behind compat entries (`mmap` moved from 197 to 477 in FreeBSD 11); libc is the supported interface | same | **no stable ABI**: numbers change between builds and service packs; only the `ntdll`/`kernel32`/`ucrtbase` imports are supported (hence the kernel32 column of 16.1) |

Two cautions apply to every non-Linux column of 16.1 and to the rows above. First, the macOS and Windows kernel boundaries are **not** a supported interface for applications: Apple documents only `libSystem` and Microsoft only the Win32/UCRT imports, so a syscall number copied from a table can change with an OS update; the macOS column is "libSystem in practice" for the same reason. Second, OpenBSD pins the call sites of syscalls to libc (`pinsyscalls`, `msyscall`), so a raw `syscall` instruction in a program image is killed by the kernel there; the BSD family is reached through libc, never through raw numbers, outside a documented bootstrap. The macOS x86-64 class prefix (`0x2000000 | BSD number`) is *not* used on macOS arm64 (see the arm64 architecture document, section 2.5).

## 16.2 ELF64 for both Linux architectures

The Stage-0 ELF writer for x86-64 is specified byte-for-byte in [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md) Section 3.1. The AArch64 variant differs in: `e_machine = 0xB7` (`EM_AARCH64`), `p_align = 0x10000` (64 KiB so the same binary runs on kernels with 4/16/64 KiB pages; the `p_offset % p_align == p_vaddr % p_align` rule then forces the data segment to a 64 KiB boundary), `e_flags = 0`, load base `0x400000`, entry `= base + 64 + 2*56`. Stage 1+ emits `ET_DYN` static-PIE: `PT_LOAD` x2-3, `PT_DYNAMIC`, `PT_GNU_STACK` (no exec), `PT_GNU_RELRO` optional; the dynamic section carries only `DT_RELA/DT_RELASZ/DT_RELAENT`, `DT_FLAGS_1 = DF_1_PIE` and `DT_NULL` (no `DT_NEEDED`, no `PT_INTERP`). Relocation vocabulary of the Vetra linker `vlink` ([`../engines/compilation-engine.md`](../engines/compilation-engine.md) Section 9.4):

| Meaning | x86-64 (`Elf64_Rela`, type) | AArch64 (type) |
| :--- | :--- | :--- |
| absolute 64-bit data pointer | `R_X86_64_64` = 1 | `R_AARCH64_ABS64` = 257 |
| load-time base fix-up (static-PIE) | `R_X86_64_RELATIVE` = 8 | `R_AARCH64_RELATIVE` = 1027 |
| call/jump | `R_X86_64_PLT32` = 4 (`PC32` = 2 for data) | `R_AARCH64_CALL26` = 283 / `JUMP26` = 282 |
| PC-relative address of data | `R_X86_64_PC32` = 2 / `GOTPCREL` = 9 | `ADR_PREL_PG_HI21` = 275 + `ADD_ABS_LO12_NC` = 277 (page + low 12 bits) |
| 64-bit load through low 12 bits | n/a | `LDST64_ABS_LO12_NC` = 286 |
| GOT access | `R_X86_64_GOTPCREL` = 9 | `ADR_GOT_PAGE` = 311 + `LD64_GOT_LO12_NC` = 312 |
| thread-local, local-exec | `R_X86_64_TPOFF32` = 23 | `TLSLE_ADD_TPREL_HI12/LO12_NC` (549/551) |

`Elf64_Rela` is `{ u64 r_offset; u64 r_info (sym<<32 | type); i64 r_addend }` (24 bytes). A libc-free static-PIE applies its own `RELATIVE` relocations at entry:

```nasm
; x86-64: RDI = load bias (runtime base - link-time base), RSI = &rela_start, RDX = &rela_end
; The bias is computed in _start from a `lea rax,[rel _start]` minus the link-time constant of _start.
vetra_apply_relative:
.next:
    cmp  rsi, rdx
    jae  .done
    cmp  dword [rsi + 8], 8              ; r_info low 32 bits = R_X86_64_RELATIVE
    jne  .skip                           ; static-PIE contains only RELATIVE entries (vlink guarantees)
    mov  rcx, [rsi]                      ; r_offset
    mov  rax, [rsi + 16]                 ; r_addend
    add  rax, rdi                        ; value = bias + addend
    mov  [rdi + rcx], rax
.skip:
    add  rsi, 24
    jmp  .next
.done:
    ret
```

The AArch64 version is identical in structure (`R_AARCH64_RELATIVE = 1027`, `ldp/stp`-free scalar loop using `adrp x0, _DYNAMIC` for the bias). TLS in static-PIE uses the local-exec model with the thread pointer in `FS` (x86-64) / `TPIDR_EL0` (AArch64).

## 16.3 Mach-O (macOS, Apple Silicon and Intel)

`mach_header_64` (32 bytes): `magic 0xFEEDFACF`, `cputype` (`0x01000007` x86-64 / `0x0100000C` arm64), `cpusubtype` (`3` / `0`), `filetype 2` (`MH_EXECUTE`), `ncmds`, `sizeofcmds`, `flags` (`MH_NOUNDEFS 0x1 | MH_DYLDLINK 0x4 | MH_TWOLEVEL 0x80 | MH_PIE 0x200000`), `reserved`. Load commands emitted: `LC_SEGMENT_64` (`0x19`) for `__PAGEZERO` (4 GiB unmapped guard), `__TEXT` (R-X; contains the header and load commands), `__DATA` (RW-), `__LINKEDIT`; `LC_MAIN` (`0x80000028`, entry offset + stack size); `LC_LOAD_DYLINKER` (`0xE`, `/usr/lib/dyld`); `LC_LOAD_DYLIB` (`0xC`) for `/usr/lib/libSystem.B.dylib`; `LC_SYMTAB` (`0x2`) + `LC_DYSYMTAB` (`0xB`); `LC_UUID` (`0x1B`, derived from the content hash); `LC_BUILD_VERSION` (`0x32`); `LC_DYLD_CHAINED_FIXUPS` (`0x80000034`) + `LC_DYLD_EXPORTS_TRIE` (`0x80000033`); `LC_CODE_SIGNATURE` (`0x1D`).

Three facts drive the macOS design:
1. **No static executables.** Apple's syscall ABI is private and current macOS refuses images without `libSystem`; the macOS Stage-0 emitter therefore produces a *dynamically linked* image whose `$sys_*` intrinsics are calls through GOT slots bound to `_open/_read/_write/_close/_mmap/_exit`. Binding uses the bind-opcode stream (`BIND_OPCODE_SET_DYLIB_ORDINAL_IMM`, `SET_SYMBOL_TRAILING_FLAGS_IMM`, `SET_TYPE_IMM`, `SET_SEGMENT_AND_OFFSET_ULEB`, `DO_BIND`, `DONE`) or chained fixups. *PENDING (R2-I2-06)*: current linkers emit chained fixups; classic `LC_DYLD_INFO_ONLY` bind opcodes are still accepted by dyld but must be validated by a macOS CI runner before the choice is frozen.
2. **Code signature is mandatory on arm64.** An ad-hoc signature (`CodeDirectory` with SHA-256 page hashes over 16 KiB pages on arm64, 4 KiB on x86-64, flags `adhoc 0x2`, no timestamp) must be present or the kernel kills the process; it needs only SHA-256 (already in the seed for the Step-6 gate) and is a pure function of the image, so determinism holds.
3. **Page size is 16 KiB on Apple Silicon**: segment `vmaddr`/`fileoff`/sizes align to `0x4000`.

## 16.4 PE32+ (Windows)

Header values and the import/`.pdata` layout are given in [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md) Sections 3.2 and 7.2. Notes shared by all PE outputs: `TimeDateStamp = 0`; no Rich header; `CheckSum = 0` for EXEs; `ImageBase 0x140000000`; Stage 1+ adds `.reloc` (`IMAGE_REL_BASED_DIR64` = 10 entries in 4 KiB page blocks) and sets `DYNAMIC_BASE`; ARM64 Windows (`IMAGE_FILE_MACHINE_ARM64 = 0xAA64`) is out of the 10-target matrix.

## 16.5 Debug-info and symbol formats

| Platform | Format | Written by | Notes |
| :--- | :--- | :--- | :--- |
| ELF / Mach-O | DWARF v5 (`.debug_info/.debug_abbrev/.debug_line/.debug_str_offsets/.debug_rnglists/.debug_loclists`) + `.eh_frame` CFI | Stage 1+ `vlink` | Stage 0 emits none (`readelf -S` shows no sections); DWARF register numbering per psABI (x86-64) and AAPCS64 DWARF (AArch64: `X0-X30 = 0-30`, `SP = 31`, `V0-V31 = 64-95`) |
| PE | CodeView (`.debug$S`/`.debug$T`) + PDB, or DWARF-in-PE (`.debug_*` sections) | optional Stage 2+ tool | not needed for `Stage 2 == Stage 3` |
| All | Vetra source maps (`--remap-path-prefix`) | Stage 1+ | absolute paths never enter the image in `$bootstrap` |

Debuggers and disassemblers interpret these formats (Section 19); the debug engine ([`../engines/debug-engine.md`](../engines/debug-engine.md)) is the Vetra consumer.

## 16.6 Tool-semantics map (`as` / `ld` / `objdump` / `readelf` -> Vetra)

| GNU tool | What it does | Vetra component | Seed-time status |
| :--- | :--- | :--- | :--- |
| `as` (assembler) | text -> relocatable object with relocations | Stage-0 emitters (no object stage) / Stage-1 direct emission + `.vobj` | not used by the lineage; `nasm`/`as` are verification observers |
| `ld` (linker) | symbol resolution, section merging, relocation, layout, GC of sections | `vlink` (compilation-engine Section 9.4); Stage 0 has no linker | Stage 0: layout is fixed by construction |
| `objdump -d` | decode bytes -> instructions | Stage-1 decoder in the debug engine | verification only |
| `readelf -h -l -S -r -d` | dump ELF structure | `vetra inspect`-class tooling in devtools (`std-devtools-sysdev-library.md`) | verification only |
| `strip`, `objcopy` | drop/transform sections | `vlink --strip` | n/a in Stage 0 |
| `sha256sum` | content digest | `$std::hash::sha256` (the one hash algorithm in the seed) | required |

---

# 17. STAGE-1 / STAGE-2 INTERNAL PIPELINE AS SEEN FROM THE SEED

Stage 1 is the first compiler with an IR: source -> tokens -> AST -> VIR (SSA, [`../engines/compilation-engine.md`](../engines/compilation-engine.md) Section 5-7) -> instruction selection -> linear-scan register allocation (`O(N log N)`) -> machine-code encoder -> `vlink` -> image. The encoders are the *same byte tables* as Stage 0 (Sections 2.2.2 of the x86-64 doc and 16.1.1 above) extended to the full integer ISA subset, SSE2/NEON scalar FP, and later AVX-512/AMX/SVE2/SME. Passes enabled in Stage 1 are deliberately cheap (`-O0/-O1`: local CSE, dead-code elimination, simple inlining, linear-scan RA) so the Stage-1 *compiler binary* is small to audit; Stage 2 turns on the full optimizer, but because **Stage 3 is produced by Stage 2 from the same source**, the optimizer's presence cannot break the fixed point unless it is non-deterministic - the property the gate tests.

Frame layout and calling conventions per target at Stage 1+: x86-64 SysV/Win64 (arch doc Sections 1.2-1.3), AAPCS64 (`X0-X7`, `X29/X30`, 16-byte `SP`, `X18` platform register reserved on Apple/Windows, `X16/X17` intra-procedure scratch for veneers and PLT), `LR` saved by `stp x29, x30`. Unwinding: DWARF CFI (ELF/Mach-O), `.pdata/.xdata` (PE). Atomics, memory ordering and fences per target: x86-64 arch doc Section 6 and the AArch64 doc (`ldaxr/stlxr`, LSE `ldadd/cas/swp` with acquire/release variants, `dmb ish/ishld/ishst`, `isb`, `dc cvau`/`ic ivau` for JIT).

---

# 18. BOOTSTRAP PRECEDENTS & TRUST ANALYSIS

## 18.1 What other self-hosting toolchains do

| Project | Seed / root of trust | Stages and fixed-point check | Lessons applied to Vetra |
| :--- | :--- | :--- | :--- |
| **GCC** | A pre-existing C++ host compiler (`cc`) | `make bootstrap`: stage1 built by the host `cc`; stage2 by stage1; stage3 by stage2; `make compare` requires stage2 and stage3 object files to be identical (`-fcompare-debug` family hardens it); `--disable-bootstrap` skips | Same numbering/fixed point as Vetra's Step 6; Vetra additionally removes the host-compiler dependency |
| **Rust (`rustc`)** | Previous release (`beta`) downloaded as binary (stage0); alternative source path via `mrustc` (C++ reimplementation) | stage1 = built by stage0 (uses the *old* compiler semantics), stage2 = built by stage1 (the shippable compiler), optional stage3 = rebuild to check reproducibility | A binary-seed chain of unbounded length is exactly what Vetra avoids; keep an independent second implementation (DDC) |
| **OCaml** | Checked-in **bytecode** seed `boot/ocamlc` + `boot/ocamlrun` | `make bootstrap`: rebuild `boot/` from source and verify fixed point | Bytecode blob is a binary trust root that humans cannot review; Vetra's root is *source assembly* |
| **Go** | Go <= 1.19: Go 1.4 (C toolchain). Go >= 1.20: a previous Go release (`GOROOT_BOOTSTRAP`, N-2..N-4) | `cmd/dist` builds toolchain1 (bootstrap Go) -> toolchain2 -> toolchain3 and checks the result is consistent | Each language eventually trusts its predecessor; Vetra pins one assembly seed and keeps verified binaries as a convenience only |
| **Zig** | `zig1.wasm` checked-in blob + a small C/`wasm2c` path (since 0.11), previously a C++ stage1 | stage1 (blob) -> stage2 -> stage3, compare | Shows the cost of blob seeds (review difficulty); contrast with auditable assembly |
| **Bootstrappable builds / `stage0-posix` / GNU Mes / Guix & `live-bootstrap`** | A few-hundred-byte `hex0` binary | `hex0 -> hex1 -> hex2 -> catm -> M0 -> cc_x86/cc_amd64 -> M2-Planet -> GNU Mes (Scheme + MesCC) -> tinycc -> early gcc -> ...` (full-source bootstrap) | Vetra's optional `hex0` anchor (Section 18.2) follows this; the chain is *short* because Stage 1 is a real Vetra compiler |
| **Forth / Scheme seeds** (`jonesforth`, `sectorforth` (512 B), `Ur-Scheme`, `Lisp 1.5` historical) | An interpreter written in assembly (a few KiB) | The interpreter loads a larger self-hosting compiler | Validates the "tiny assembly kernel -> self-hosting compiler" shape; Vetra compiles to native code instead of interpreting, so the seed is a compiler, not an interpreter |
| **Wirth Pascal-P / Oberon** | Portable P-code interpreter | Compiler written in the language it compiles, delivered as P-code | Early evidence that a subset dialect (`Vetra-0`) bootstraps the full language |
| **Thompson, "Reflections on Trusting Trust"; Wheeler DDC** | n/a | DDC: compile with an independent trusted compiler and compare bit-for-bit | Vetra implements DDC natively (Section 14.1 and compilation-engine Section 11.4) |

## 18.2 Optional `hex0` anchor (reducing the trusted binary)

The shortest honest root is a *program that turns annotated hexadecimal text into bytes* (`hex0`: skip comments introduced by `#`/`;`, pair hex digits into bytes). For each ISA the repository ships `stage0_<arch>.hex0` - the annotated machine-code listing of Stage 0 - next to the `.asm`/`.s` source. CI proves `hex0(stage0_<arch>.hex0) == nasm/as(stage0_<arch>.asm/.s)` byte-for-byte; a skeptical user can therefore start from a hand-typed `hex0` binary of a few hundred bytes, or from either assembler, and obtain the same Stage 0. This keeps the lineage independent of any compiler: the only "program" one must trust is a few hundred bytes that a human can disassemble.

## 18.3 Vetra's choices

| Decision | Choice | Rationale |
| :--- | :--- | :--- |
| Seed language | hand-written assembly (x86-64, AArch64) | auditable; no compiler in the trust path; no LLVM/C/Rust |
| Seed size budget | ~2,000 instructions per ISA (`lexer ~300`, `parser+codegen ~900`, `symbol table ~150`, `ELF/PE/Mach-O writers ~250`, `syscall/imports ~60`, `error/trap path ~100`, `option parsing ~100`) | design budget; actual counts are checked by CI and fail the build above 3,000 |
| Seed semantics | `Vetra-0`: 64-bit words, no heap, no floats, no generics | the smallest language that can write a real compiler |
| First self-host | Stage 1 in `Vetra-0` compiled by Stage 0 | the only step that crosses from assembly to Vetra source |
| Fixed point | per-architecture `sha256(stage2) == sha256(stage3)` | same criterion as GCC/Go; requires deterministic output |
| Independent check | DDC against the Stage-0 lineage rebuilt on a different host/arch + two assemblers | defeats a self-propagating backdoor (Thompson) |
| Seed binaries in repo | forbidden; previous `vetrac` binaries are caches verified against the source lineage | avoids Rust/Go/OCaml-style binary trust chains |

---

# 19. VERIFICATION TOOLING & PROCEDURES

| Check | Procedure |
| :--- | :--- |
| Assembler agreement | `nasm -f bin primitive_x86_64.asm` and the GNU-`as` rendering of the same listing produce identical bytes; `primitive_aarch64.s` is assembled with GNU `as` and cross-checked with a second independent assembler |
| Disassembly sanity | `objdump -d`, `ndisasm -b 64`, Stage-1 decoder: every emitted instruction decodes to the intended mnemonic/length |
| Format conformance | `readelf -h -l`, kernel `execve`, `wine`/Windows loader, `codesign`-equivalent verification, `otool -l`-style load-command dump |
| Emulation of unavailable ISAs | `qemu-aarch64` user mode on x86-64 hosts; Intel SDE for AVX-512/AMX; no hardware accelerator is needed for Stage 0-3 |
| Determinism | build twice with different cwd, time, `ASLR`, env; compare `sha256sum` of every artifact |
| Fixed point | Section 6.1 on both ISAs; cross-bootstrap round trip |
| DDC | compilation-engine Section 11.4; attestation seal (`ERR_BOOT_016`) |

> The observers (`objdump`, `readelf`, `qemu`, SDE, `wine`) read bytes and report; their output never feeds back into the lineage, which preserves the "no external compiler" property.

---

# 20. SPEC-SET COVERAGE CHECK (COMPUTED COUNTS)

The conversion tables in this folder must cover **every** specification document outside `docs/vetra/`, and `docs/adv-math-calc/` is excluded on purpose. The counts are *derived*, never maintained by hand:

```text
# specification documents mapped by the tables (everything except docs/vetra/, docs/others/ and the locked adv-math-calc/):
find docs -name '*.md' -not -path 'docs/adv-math-calc/*' -not -path 'docs/vetra/*' -not -path 'docs/others/*' | wc -l          # 181 in the current tree
# vetra documents (excluding targets.md): bootstrap, arch, tables, scaffolding
find docs/vetra -name '*.md' -not -name targets.md | wc -l                                            # 11
# docs/others rule books (regex-rules.md, flowchart-rules.md)
find docs/others -name '*.md' | wc -l                                                                 # 2
# total = classic + docs/vetra + docs/others, excluding targets.md and the locked folder
find docs -name '*.md' -not -path 'docs/adv-math-calc/*' -not -path 'docs/vetra/targets.md' | wc -l   # 194
# every mapped spec's file name must appear in at least one vetra-bootstrap-tables-*.md (or Sections 9-11 above)
```

Per-folder counts in the current tree: `cli` 3, `conventions` 17, `engines` 16, `non-std` 16 (`net` 2, `sys` 6, `virt` 8), `std/core` 33, `std/file` 12, `std/math` 17, `std/ml-dl` 15, `std/systems` 9, `std/net` 4, `std/db` 5, `std/crypto` 9, `std/science` 7, `std/backend` 6, `std/devtools` 7, `std/graphics-flow` 2, `std/graphs` 3 (sum 181), plus `others` 2 and `vetra` 11 (total 194 = 181 + 11 + 2). The tables files state their own subset sizes; CI recomputes all of these and fails when a spec document has no table row or a table row points at a missing document.

> **Not yet mapped (intentional)**: `docs/adv-math-calc/` (46 files: owner-authored catalogs and `*-tree-container.md` specs) is owner-managed and locked; it is **not included in the 194 counted specs**. Provisional line: docs/adv-math-calc (owner-managed, locked while another session expands it): 23 tree-container specs + 23 catalogs, mapped provisionally in the math/ml-dl table (`vetra-bootstrap-tables-std-math-mldl.md`) Section 3, NOT included in the 194. When it is unlocked it is finalised like `std/math` (Stage 2+, `$std::tree::*` frozen rule trees lowered by the tensor/math engines).
