# VETRA ASSEMBLY-ROOTED SELF-HOSTING BOOTSTRAP SPECIFICATION (x86-64 & ARM64 / AArch64)

- **NOTE**: This specification defines the complete, trust-minimized **6-step self-hosting bootstrap architecture** for Vetra, eliminating any C, Python, or Rust host-compiler dependency by writing the **Stage-0 Host Compiler directly in base x86-64 (CISC) and ARM64 / AArch64 (RISC) assembly**, then bootstrapping through `Vetra-0` (Language-0) to full self-hosting `Vetra-1` (Language-1) with bit-identical `Stage 2 == Stage 3` SHA-256 verification.
- **NOTE**: See [`vetra-codebase-scaffolding.md`](vetra-codebase-scaffolding.md) for the full `vetra/` workspace layout and [`compilation-engine.md`](../engines/compilation-engine.md) for the full AOT/JIT compiler pipeline.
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

