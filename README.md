# Vetra Programming Language

<div align="center">

**The Hyper-Async (Minimal Internal-Sync), Trust-Minimized Systems & Deep Learning Programming Language**

*Zero Host-Compiler Dependencies • Base Assembly-Rooted Self-Hosting • Ring-0 Supervisory `__pipeline__` • Unified Six-Tier Free-Only Memory (`$vmem`)*

[![License](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](#license)
[![Edition](https://img.shields.io/badge/Vetra_Edition-2026-green.svg)](docs/conventions/directives-and-build-profiles.md)
[![Bootstrap](https://img.shields.io/badge/Bootstrap-x86__64%20%7C%20ARM64%20ASM-orange.svg)](docs/vetra/vetra-asm-self-hosting-bootstrap.md)
[![Architectures](https://img.shields.io/badge/Targets-x86__64%20%7C%20ARM64%20%7C%20PTX%20%7C%20CDNA%20%7C%20Xe%20%7C%20TPU%20%7C%20SoC-purple.svg)](docs/vetra/vetra-asm-self-hosting-bootstrap.md)
[![Specs](https://img.shields.io/badge/Specifications-196%20Total%20Docs-brightgreen.svg)](docs/)

</div>

---

## Table of Contents

- [Overview](#overview)
- [Core Architectural Invariants](#core-architectural-invariants)
  - [1. Hyper-Async Paradigm with Minimal Internal/Backend Synchronous Gates](#1-hyper-async-paradigm-with-minimal-internalbackend-synchronous-gates)
  - [2. Ring-0 Supervisory Waitlist Pipeline (`__pipeline__`)](#2-ring-0-supervisory-waitlist-pipeline-__pipeline__)
  - [3. Multi-Step Lookahead Predictive Staging (`$spec_predict`)](#3-multi-step-lookahead-predictive-staging-spec_predict)
  - [4. Self-Sustaining Hardware Rate Limiter & Elastic Worker Pools](#4-self-sustaining-hardware-rate-limiter--elastic-worker-pools)
  - [5. Traffic Controller OS-Fairness Invariant ("Priority-Based Giveaway")](#5-traffic-controller-os-fairness-invariant-priority-based-giveaway)
  - [6. Strict Free-Memory Invariant for `$vmem` (Zero Illegal Access Law)](#6-strict-free-memory-invariant-for-vmem-zero-illegal-access-law)
  - [7. Catastrophic Failure Recovery & Deterministic Synchronous Fallback](#7-catastrophic-failure-recovery--deterministic-synchronous-fallback)
  - [8. Unified First-Class Containers (`$vec`, `$mat`, `$tensor`, `$poly`)](#8-unified-first-class-containers-vec-mat-tensor-poly)
  - [9. Lexical & Core Conventions at a Glance](#9-lexical--core-conventions-at-a-glance)
- [Trust-Minimized 6-Stage Assembly Bootstrap](#trust-minimized-6-stage-assembly-bootstrap)
- [Multi-Architecture Hardware Acceleration](#multi-architecture-hardware-acceleration)
- [Code Examples](#code-examples)
  - [Asynchronous Matrix Multiplication & Tile Contraction](#asynchronous-matrix-multiplication--tile-contraction)
  - [Compliant State Machine Model (`$stmac` with `E4001`)](#compliant-state-machine-model-stmac-with-e4001)
- [Vetra CLI Quickstart](#vetra-cli-quickstart)
- [Complete 196-Specification Architecture Suite](#complete-196-specification-architecture-suite)
- [License](#license)

---

## Overview

**Vetra** is a high-performance, **Hyper-Async** programming language engineered from the silicon boundary up for systems engineering, micro-architectural hardware control, high-throughput networking, and massively parallel deep learning.

Unlike conventional languages that graft async runtimes onto blocking cores—or naive all-async designs that break low-level hardware invariants—Vetra enforces **Hyper-Async with Minimal Internal/Backend Synchronous Gates**: **only** required, necessary, and important Vetra-internal runtime and backend-necessary tasks (such as hardware trap/ISR acknowledgment, page-table/TLB commits, Ring-0 capability checks, cryptographic zeroization, and strict durability/checkpoint barriers) run synchronously so the system never breaks. **Everything else**—all userland code, stdlib I/O, DMA/tier migrations, tensor/autograd engine compute, compilation passes, DB/network/file operations, and bottom-half handlers—runs **asynchronously via hardware/software interrupts (`$intr`, `$intr_cycle`) and non-blocking async calls (`$async`, `$handle[T]`)** for super hyperspeed, memory safety, and stability.

### Key Highlights
- **Zero Foreign Toolchain Dependency**: Bootstraps without C, C++, Rust, Python, LLVM, or CMake. The initial seed compiler (`Stage 0`) is authored directly in minimal, auditable base **x86-64 CISC** and **ARM64 RISC** assembly (~2,000 instructions per ISA).
- **Strict `$xxx` Syntax Standard**: Eliminates double-underscore (`__xxx__`) pollution in userland. Traditional dunders are forbidden in user code (`E0801`–`E0810`), while internal privileged supervisor constructs (like the **required**, Ring-0-only `__pipeline__`, a registered entry of the closed engine-dunder registry) are strictly isolated to the kernel boundary.
- **Unified Six-Tier Memory Subsystem (`$vmem`)**: Seamlessly bridges `$tier0_cache` (CPU/GPU caches), `$tier1_vram` (GPU HBM/GDDR), `$tier2_dram` (host RAM), `$tier3_cxl` (CXL pooled memory, also the attachment point for remote/RDMA fabric memory), `$tier4_zram` (storage-backed/compressed RAM) and `$tier5_storage` (NVMe/disk) under a zero-illegal-access physical memory model.
- **Hardware-Native ML & Autodiff**: Built-in the autograd engine, fused tensor operations (`@`, `@@`, `$einsum`, `$diagconv`), and direct systolic tile emission for modern NPUs, GPUs, and TPUs.

---

## Core Architectural Invariants

```
       ┌─────────────────────────────────────────────────────────────┐
       │             Userland Applications & High-Level AST          │
       │     ($fn, $cls, $vec, $mat, $tensor, $poly, $routine*)      │
       └──────────────────────────────┬──────────────────────────────┘
                                      │ Non-Blocking $async / $handle[T]
                                      ▼
       ┌─────────────────────────────────────────────────────────────┐
       │        Userland Execution Pipelines (Ring 3 Execution)       │
       │    $pl: Microprocessor Pipeline  │  $ppl: Autograd Pipeline │
       │       (100% Non-Blocking Calls & $intr Completions)         │
       └──────────────────────────────┬──────────────────────────────┘
                                      │ Concurrency Surge / Gate Check
                                      ▼
       ┌─────────────────────────────────────────────────────────────┐
       │     Vetra Internal Supervisory Pipeline (Ring 0 Level)      │
       │               `__pipeline__` (Internal Ring 0)               │
       │   - Minimal Sync Gates: atomic waitlist commit, capability  │
       │     checks, TLB/page-table commit, top-half ISR (<50ns)     │
       │   - Async Everything Else: PB-FCFE dequeue, DAG scheduling, │
       │     bottom-half $intr deferral, $intr_cycle dispatch        │
       └──────────────┬──────────────────────────────┬───────────────┘
                      │                              │
         Predictive Dispatch             Rate-Controlled Dispatch
                      │                              │
                      ▼                              ▼
       ┌──────────────────────────────┐┌──────────────────────────────┐
       │ Multi-Step Lookahead Staging ││ Self-Sustaining Rate Limiter │
       │       $spec_predict (K=4)    ││ Token-Bucket CPU/GPU Limiter │
       │ - Pre-arms MPU/GPU/CPU tiles ││ Elastic Worker Pools         │
       │ - Pre-fetches Cache/RAM/Disk ││ Internal Load Balancer       │
       │ - Zero-Loss Near-Miss Cache  ││ Graceful Async Termination   │
       └──────────────┬───────────────┘└──────────────┬───────────────┘
                      │                              │
                      └──────────────┬───────────────┘
                                     │
                                     ▼
       ┌─────────────────────────────────────────────────────────────┐
       │          Traffic Controller Cooperative Preemption           │
       │          "Priority-Based Giveaway / Give-Up" Invariant       │
       │  - Yields CPU/GPU time slices upon Host OS Pressure (P_os)   │
       │  - Guarantees Host OS & External Tasks Never Choke or Freeze │
       └─────────────────────────────┬───────────────────────────────┘
                                     │
                                     ▼
       ┌─────────────────────────────────────────────────────────────┐
       │             Unified Free-Only Memory ($vmem)                │
       │   - Probes & maps EXCLUSIVELY unallocated / free physical   │
       │     addresses across CPU Cache, RAM, GPU VRAM & Storage     │
       │   - Rejects any OS/external allocated spaces (Zero-UB, E8316)│
       └─────────────────────────────┬───────────────────────────────┘
                                     │
                 ┌───────────────────┴───────────────────┐
                 │                                       │
                 ▼ (Nominal Path)                        ▼ (Fatal Fault / Storm)
   ┌───────────────────────────────┐     ┌───────────────────────────────┐
   │ Internal Interrupt Cycles     │     │ Catastrophic Fallback Mode    │
   │       ($intr_cycle / $intr)   │     │ - Immediate Synchronous Freeze│
   │ - Top-Half Micro-ISR (<50ns)  │     │ - Serialized Step Execution   │
   │ - Bottom-Half Async Deferral  │     │ - Single-Slot AEAD Checkpoint │
   └───────────────────────────────┘     └───────────────────────────────┘
```

### 1. Hyper-Async Paradigm with Minimal Internal/Backend Synchronous Gates
Running literally 100% of every operation asynchronously breaks low-level system invariants (hardware trap handling, page-table/TLB commits, Ring-0 capability checks, cryptographic zeroization, and checkpoint barriers). Vetra solves this with a strict **Selective-Sync / Hyper-Async** boundary:
- **Minimal Synchronous Core (Strictly Vetra-Internal & Backend-Necessary Only):** Only critical, non-deferrable internal runtime and backend tasks execute synchronously—solely where asynchronous deferral would corrupt memory, race hardware interrupts, break ABI/FFI invariants, or destabilize recovery.
- **Everything Else Runs Asynchronously:** All userland operations, stdlib I/O, DMA/tier migrations, tensor/autograd engine compute, compilation passes, DB/network/file operations, and bottom-half interrupt handlers execute **asynchronously via interrupts (`$intr`, `$intr_cycle`) and non-blocking calls (`$async`, `$handle[T]`)** for super hyperspeed, memory safety, and stability.

| Domain | Minimal Synchronous Gates (**Vetra-Internal & Backend-Necessary Only**) | Asynchronous Execution (**`$intr`/`$intr_cycle` & `$async`/`$handle[T]`**) |
| :--- | :--- | :--- |
| **Ring-0 & Scheduler** | Top-half ISR vector ack (`<50ns`), atomic waitlist slot commit (`cmpxchg16b`/`ldaxp`), catastrophic freeze switch | Bottom-half `$intr` deferral, PB-FCFE dequeue/stealing, elastic pool scaling, `$spec_predict` ($K \in [2,8]$) |
| **Memory & `$vmem`** | Shadow stack bounds/capability trap, ECC uncorrectable trap, page-table/TLB shootdown commit, FFI borrow barrier | Six-tier (cache/VRAM/DDR5/CXL/zram/NVMe) DMA promotions & demotions, Merkle dedup/delta compression, periodic ASLR shuffling |
| **Security & Hardware** | Hardware CSPRNG entropy seed check, constant-time key zeroization on drop, Ring-0 MMIO barrier (`mfence`/`dsb sy`), AEAD `$boot_hot_ckpt_zone` (`E8314`) flush | Bulk AEAD/PQ crypto, TLS/X.509, ZK/MPC/FHE offload, GPU/TPU/NPU kernel launches, DMA ring submissions |
| **Compute, I/O & Compiler** | Kernel descriptor validation, gradient-buffer ownership lock, module DAG cycle check, strict WAL fsync barrier | Forward/backward autograd, FP8/INT4 quantization, AST/IR passes, DB/QUIC/HTTP I/O, `$test`/`$bench`/`$fuzz` |

### 2. Ring-0 Supervisory Waitlist Pipeline (`__pipeline__`)
When execution surges exceed physical hardware capacity, instructions are held in Vetra's internal privileged **`__pipeline__`**:
- **Required Registry Entry**: `__pipeline__` is a mandatory member of the closed Phase-0 engine-dunder registry ([`dunder-variables-and-special-identifiers.md`](docs/conventions/dunder-variables-and-special-identifiers.md), Section D); user code can never declare, read or write it.
- **Privilege Separation**: Resides strictly at **Ring 0** (the supervisor engine layer). It is fundamentally distinct from physical silicon CPU/GPU pipelines and userland microprocessor (`$pl`) or autograd (`$ppl`) pipelines operating at **Ring 3**.
- **PB-FCFE Discipline**: Dispatches instructions on a **Priority-Based First-Come-First-Executed** schedule with cycle-detecting Tarjan DAG dependency tracking to prevent deadlocks.

### 3. Multi-Step Lookahead Predictive Staging (`$spec_predict`)
The runtime integrates an asynchronous multi-step lookahead engine that speculatively predicts execution $K$ steps ahead ($K \in [2, 8]$, default $K=4$). It pre-fetches memory into L1/L2 caches and pre-arms Matrix Processing Unit (MPU) systolic arrays. Under the **Zero-Loss Near-Miss Locality Retention** invariant, divergent branch data remains retained in scratchpads, ensuring 0% computational loss.

### 4. Self-Sustaining Hardware Rate Limiter & Elastic Worker Pools
- **Token-Bucket Kernel Pacing**: Governed by real-time hardware telemetry (bus saturation, die temperature, cache miss rates) to protect decoders and schedulers. Excess work non-destructively diverts into `__pipeline__`.
- **Elastic Auto-Scaling**: Worker pools expand exponentially with demand ($\min(\text{Pool}_{\text{max}}, \text{Pool}_{\text{base}} \times 2^{\lceil \log_2(\text{Depth} / \theta) \rceil})$) and initiate graceful asynchronous termination when queues normalize.

### 5. Traffic Controller OS-Fairness Invariant ("Priority-Based Giveaway")
Vetra processes continuously monitor host operating system scheduler pressure ($P_{\text{os}}$). If background or external host load exceeds critical thresholds, Vetra voluntarily yields micro-quantums via cooperative preemption. Vetra applications **never starve, freeze, or choke host OS daemons or external tasks**.

### 6. Strict Free-Memory Invariant for `$vmem` (Zero Illegal Access Law)
`$vmem` maps address space across its six tiers (`$tier0_cache` CPU/GPU caches, `$tier1_vram` GPU memory, `$tier2_dram` host RAM, `$tier3_cxl` CXL pooled memory, `$tier4_zram` compressed/storage-backed RAM, `$tier5_storage` NVMe/disk) by probing **exclusively physical addresses that are unallocated and free**. Any attempt to alias or map space currently allocated to the host OS kernel or external processes triggers an immediate fatal halt (`ERR_VMEM_ALLOCATED_SPACE_VIOLATION`, `E8316`).

### 7. Catastrophic Failure Recovery & Deterministic Synchronous Fallback
Coordinated by fast internal interrupt cycles (`$intr_cycle` / `$intr`):
- **Top-Half Micro-ISR**: Captures hardware vectors in `<50` nanoseconds.
- **Deterministic Synchronous Fallback**: If fatal uncorrectable faults or interrupt storms occur, the runtime freezes asynchronous dispatch, switches to lock-step single-threaded execution, serializes state to the single-slot encrypted checkpoint in `$boot_hot_ckpt_zone` (`E8314`), and recovers gracefully without crashing.

### 8. Unified First-Class Containers (`$vec`, `$mat`, `$tensor`, `$poly`)
Hardware-accelerated mathematical containers with first-class matrix and polynomial operators: `@` (dot/matmul), `@@` (matrix power), `@*` (Hadamard product), `*@` (outer product), `%*` (Kronecker product), `$diagconv`, `$einsum`, and root finders (`$roots`).

### 9. Lexical & Core Conventions at a Glance
- **Comments**: `#` is the single-line comment; `/? ... ?/` is the multi-line (block, non-nesting) comment. `//` is only floor division, and `/*` / `*/` are only the GCF / LCM operators. The lexer applies maximal munch, so `/?` always opens a block comment outside strings (write `a / b?`, not `a /? b`); an unterminated block comment is `E0812`.
- **Docstrings**: a first-statement `'''...'''` or `"""..."""` literal in a module, `$fn`, `$mtd`, `$cls`, `$struct`, `$trait`, `$enum` or `$stmac` is exposed as `$doc` (and via `$std::reflect`), normalised like Python's `inspect.cleandoc`, and stripped in `$release` unless `$keep_docs: true`.
- **Return / yield**: `$ret` returns; `$yld` is the generator yield (Python `yield` semantics); `$yield` is the cooperative scheduler yield and is a different thing. Bare `ret`, `yld` and `yield` are ordinary identifiers, not keywords (`E0811` if used as statements).
- **Result types**: `Result[T, E]` and `Option[T]` (bracket form; the error type is mandatory). Angle brackets (`Result<T, E>`) are not valid Vetra.
- **Generics use square brackets** (R3-2): `$list[T]`, `$dict[K, V]`, `$vec[f64, 4]`, `$mat[f64, 3, 3]`, `$tensor[f32, [8, 12]]`. The same `[...]` also indexes and slices (`xs[i]`, `xs[a:b]`); type position versus expression position decides which (rules in `docs/conventions/oop-and-meta-programming.md` Section 10.4).
- **No receiver parameter** (R3-1): methods and functions never list `&self` / `&mut self` / `self`; the instance is `$cslf` inside class method bodies, `$fslf` is the original function inside `@fn` modifications (`docs/conventions/struct,classes-and-functions.md` Section 4.5).
- **Array literals** (R3-3): `[value; N]` (`[0u8; 64]`) is the canonical way to define a fixed-size array at its declaration; `[a, b, c]` is the element list (`docs/conventions/datatypes,buffers,registers-and-containers.md` Section 6.7).
- **Lambdas** (R3-4): `$lambda{$name}(*args, **kwargs)?: body`; one line without braces (statements separated by `;`); if it needs braces, define a `$fn` and bind it instead (`docs/conventions/struct,classes-and-functions.md` Section 30.1). `|x| expr` is not Vetra.
- **Memory tiers**: six `$vmem` tiers, `$tier0_cache` to `$tier5_storage`; other `$tier*` spellings are aliases of these.

---

## Trust-Minimized 6-Stage Assembly Bootstrap

Vetra eliminates compiler supply-chain vulnerabilities by bootstrapping from base assembly without external C/Rust/Python compilers:

```
[Step 1] Define Vetra-0: Minimal variables, arithmetic, loops, $struct, $fn, raw syscalls
    │
    ▼
[Step 2] Write Stage-0 Host Compiler in Base Assembly (primitive_x86_64.asm & primitive_aarch64.s)
    │    (Translates Vetra-0 directly to native ELF64 / PE32+ / Mach-O machine code)
    ▼
[Step 3] Write Stage-1 Bootstrap Compiler in Vetra-0 (bootstrap_compiler.vtra)
    │    (Implements Phase-0, Lexer, AST, $stmac, Anti-Dunder, VIR SSA, x86/ARM emitters)
    ▼
[Step 4] Compile bootstrap_compiler.vtra using Stage-0 ASM Host -> standalone native `stage1_vetrac`
    │
    ▼
[Step 5] Write Final Full Compiler in Vetra (vetra/compiler/ + engines/ + std/ + non_std/)
    │    (Activates $cls, $trait, $stmac, Hyper-Async runtime + minimal sync gates, Ring-0 __pipeline__, $vmem)
    ▼
[Step 6] Bit-Exact Self-Hosting Verification:
         `stage1_vetrac` compiles Final Compiler -> `stage2_vetrac`
         `stage2_vetrac` compiles Final Compiler -> `stage3_vetrac`
         Verify sha256(stage2_vetrac) == sha256(stage3_vetrac) -> Retire Stage-0 ASM Seed!
```

---

## Multi-Architecture Hardware Acceleration

Vetra lowers to native assembly across 7 major hardware architectures:

| Architecture | Specification | Native Assembly & Coprocessor Features |
| :--- | :--- | :--- |
| **x86-64 CISC** | [`docs/vetra/vetra-bootstrap-arch-x86-64.md`](docs/vetra/vetra-bootstrap-arch-x86-64.md) | SysV & Win64 dual-ABI, direct `syscall`, AVX-512 FMA, Intel AMX BF16 matrix tiles (`tdpbf16ps`), `cmpxchg16b` atomic queue. |
| **ARM64 RISC** | [`docs/vetra/vetra-bootstrap-arch-aarch64.md`](docs/vetra/vetra-bootstrap-arch-aarch64.md) | AAPCS64 calling convention, fixed 32-bit instructions, direct `svc #0`, SVE2 vector predicates, ARM SME outer-product matrix accumulators (`bfmopa`). |
| **NVIDIA GPU** | [`docs/vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](docs/vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md) | PTX ISA (`sm_80`..`sm_100`), Hopper TMA asynchronous bulk copy (`cp.async.bulk.tensor`), Tensor Cores (`mma.sync`). |
| **AMD GPU** | [`docs/vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](docs/vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md) | CDNA 2/3 & RDNA 3 GCN ISA (`gfx90a`/`gfx1100`), Matrix Cores (`v_mfma_f32_32x32x8_bf16`), async LDS transfers (`ds_write_b64`). |
| **Intel GPU** | [`docs/vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](docs/vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md) | Intel Xe ISA / Level Zero, XMX dot product accumulate systolic (`dpas.8.8`), Shared Local Memory (SLM) async streaming. |
| **Google TPU** | [`docs/vetra/vetra-bootstrap-arch-tpu-soc.md`](docs/vetra/vetra-bootstrap-arch-tpu-soc.md) | TPU V4/V5/V6 ISA, Matrix Multiply Unit (MXU 128x128 `matmult`), Vector Processing Unit (VPU), Optical Switch Ring-AllReduce DMA. |
| **Heterogeneous SoCs** | [`docs/vetra/vetra-bootstrap-arch-tpu-soc.md`](docs/vetra/vetra-bootstrap-arch-tpu-soc.md) | Apple Silicon AMX matrix coprocessor (`amx_fma32`) & Neural Engine (ANE); Qualcomm Hexagon HVX 1024-bit vector instructions (`vmpy`). |

---

## Code Examples

### Asynchronous Matrix Multiplication & Tile Contraction
```vetra
# High-throughput asynchronous matrix multiplication using $mat and systolic tiles
$import: $std::math::*;
$import: $std::linalg_vm::*;

$fn: async_gemm_contract(
    $var: a: $mat[float32, 1024, 1024],
    $var: b: $mat[float32, 1024, 1024]
) -> $handle[$mat[float32, 1024, 1024]] {
    # Lookahead predictive hint: pre-arms MPU/GPU tiles K=4 steps ahead
    $spec_predict: {
        $hint: "tile_systolic_contraction";
        $horizon: 4;
    }

    # First-class matrix multiplication operator '@'
    # Returns non-blocking asynchronous handle ($handle[T])
    $var: result_handle: $handle[$mat[float32, 1024, 1024]] = a @ b;
    $ret result_handle;
}
```

### Compliant State Machine Model (`$stmac` with `E4001`)
Every state machine in Vetra strictly enforces that every state must be defined as an individual `$struct: $state_*` (`E4001`):

```vetra
# Strict E4001 compliance: individual $struct per state
$struct: $state_idle { $var: queue_len: uint64; }
$struct: $state_dispatching { $var: active_workers: uint32; $var: tokens_available: uint64; }
$struct: $state_executing { $var: tile_id: uint32; $var: start_ns: uint64; }
$struct: $state_completed { $var: result_sha256: string; }
$struct: $state_faulted { $var: err_code: string; $var: diag_span: uint64; }

$stmac: $ExecutionPipelineFSM {
    $states: [
        $state_idle, $state_dispatching, $state_executing,
        $state_completed, $state_faulted
    ];
    $initial: $state_idle;
    $transitions: [
        $state_idle -> $state_dispatching,
        $state_dispatching -> $state_executing,
        $state_executing -> $state_completed,
        $state_dispatching -> $state_faulted,
        $state_executing -> $state_faulted,
        $state_completed -> $state_idle
    ];
}
```

---

## Vetra CLI Quickstart

The unified `vetra` / `vetrac` binary provides complete lifecycle management:

```bash
# Initialize a new pure-Vetra workspace
$ vetra new my_neural_app --workspace
$ cd my_neural_app

# Build with declarative .vtramk DAG solver (SHA-256 target caching)
$ vetra make -j8 --file=./build.vtramk

# Compile release binary for target architecture
$ vetrac build --profile=$release --target=x86_64
$ vetrac build --profile=$release --target=aarch64

# Run with host singleton $vmem, elastic worker pools & encrypted hot checkpointing
$ vetra run ./src/main.vtra --clones=auto --ecc=secded+crc32c --ckpt-enable --ckpt-ttl=24h

# Inspect Ring-0 supervisory __pipeline__ waitlist queue & PB-FCFE priority distribution
$ vetra inspect --ring0-pipeline --show-waitlist --pb-fcfe-stats

# Monitor Multi-Step Lookahead ($spec_predict) hit rates & zero-loss near-miss caching
$ vetra profile ./src/main.vtra --spec-lookahead --horizon=4 --near-miss-cache

# Audit Traffic Controller OS giveaway & cooperative preemption events
$ vetra inspect --tc-giveaway --os-pressure-log

# Validate Strict Free-Memory Invariant for $vmem (Zero Illegal Access Law, E8316)
$ vetra check --vmem-free-only --audit-host-boundaries

# Time-Travel Debugging (--ttd), hardware watchpoints & state machine trace
$ vetra debug ./src/main.vtra --ttd --stmac-trace --vmem-inspect

# Run full Stage 0 -> Stage 3 self-hosting bootstrap & bit-identical SHA-256 verification
$ vetra bootstrap --workspace ./registrar.pkg.yml --verify-sha256

# Run all test suites across conventions, engines, and stdlib
$ vetra test --workspace ./registrar.pkg.yml --all
```

---

## Complete 196-Specification Architecture Suite

The Vetra architecture is comprehensively defined across **196 specification documents** inside [`docs/`](docs/) (formula: 183 classic specs [conventions 17 + engines 16 + cli 3 + std 131 + non-std 16] + 11 `docs/vetra` documents + 2 `docs/others` rule books; `docs/adv-math-calc` and `docs/vetra/targets.md` are excluded; computed by `.dmp/.oth/round2/tools/spec_counts.py`):

### 1. Language & Code Conventions (`docs/conventions/` — 18 Specs)
- [`language-keywords-and-state-machines-reference.md`](docs/conventions/language-keywords-and-state-machines-reference.md) — 100% pure-Vetra keywords & state machine reference
- [`naming-and-identifiers.md`](docs/conventions/naming-and-identifiers.md) — strict snake_case, identifier grammar, reserved forms, `naming` lints, migration plan
- [`bare-metal-bypass.md`](docs/conventions/bare-metal-bypass.md) — the `# <BYPASS::...>` unsafe escape hatch (design; use with caution)
- [`sync-regions.md`](docs/conventions/sync-regions.md) — the `# <SYNC::...>` tag: part of a source file works synchronously (design)
- [`containers-vector,matrix,tensor-and-polynomials.md`](docs/conventions/containers-vector,matrix,tensor-and-polynomials.md) — First-class `$vec`, `$mat`, `$tensor`, `$poly` operations
- [`inheritance-and-composition.md`](docs/conventions/inheritance-and-composition.md) — Bounded `$cls` inheritance: per-member `$depth`/`$degrade`/`$reach`/`$state`/`$dispatch`, the `L0..L7` ladder, the flatten fallback, and the composition-first forms (`$compose`, `$delegate`)
- [`collections-and-data-structures.md`](docs/conventions/collections-and-data-structures.md) • [`conditional,control-and-loops.md`](docs/conventions/conditional,control-and-loops.md) • [`constants,notations-and-operators.md`](docs/conventions/constants,notations-and-operators.md) • [`containers-and-constants.md`](docs/conventions/containers-and-constants.md) • [`datatypes,buffers,registers-and-containers.md`](docs/conventions/datatypes,buffers,registers-and-containers.md) • [`directives-and-build-profiles.md`](docs/conventions/directives-and-build-profiles.md) • [`dunder-variables-and-special-identifiers.md`](docs/conventions/dunder-variables-and-special-identifiers.md) • [`error-handling-and-diagnostics.md`](docs/conventions/error-handling-and-diagnostics.md) • [`imports-and-exports.md`](docs/conventions/imports-and-exports.md) • [`modules-and-package-manager.md`](docs/conventions/modules-and-package-manager.md) • [`oop-and-meta-programming.md`](docs/conventions/oop-and-meta-programming.md) • [`operations.md`](docs/conventions/operations.md) • [`state-machines.md`](docs/conventions/state-machines.md) • [`strings-and-encoding.md`](docs/conventions/strings-and-encoding.md) • [`struct,classes-and-functions.md`](docs/conventions/struct,classes-and-functions.md)

### 2. Runtime, Safety & Domain Engines (`docs/engines/` — 16 Specs)
- [`execution-engine.md`](docs/engines/execution-engine.md) — Hyper-Async execution engine with minimal internal/backend sync gates, Ring-0 `__pipeline__`, rate limiter, OS giveaway, sync fallback
- [`tensor-engine.md`](docs/engines/tensor-engine.md) — Fused tensor engine, `$diagconv`, `$einsum`, systolic tile DMA
- [`memory-safety.md`](docs/engines/memory-safety.md) — six-tier `$vmem` (`$tier0_cache`..`$tier5_storage`), free-only boundary guard (`E8316`), async borrow checker
- [`compilation-engine.md`](docs/engines/compilation-engine.md) • [`database-engine.md`](docs/engines/database-engine.md) • [`debug-engine.md`](docs/engines/debug-engine.md) • [`flowchart-parser-engine.md`](docs/engines/flowchart-parser-engine.md) • [`interpreter-engine.md`](docs/engines/interpreter-engine.md) • [`network-engine.md`](docs/engines/network-engine.md) • [`networking-and-distributed.md`](docs/engines/networking-and-distributed.md) • [`process-and-hardware-control.md`](docs/engines/process-and-hardware-control.md) • [`regex-parser-engine.md`](docs/engines/regex-parser-engine.md) • [`security-and-cryptography.md`](docs/engines/security-and-cryptography.md) • [`testing-and-benchmarking.md`](docs/engines/testing-and-benchmarking.md) • [`translational-engine.md`](docs/engines/translational-engine.md) (parts 21-30: fused polyglot code, presence rule, reverse emission, 18 base languages) • [`autograd-engine.md`](docs/adv-math-calc/calculus/grad/autograd-engine.md)

### 3. Pure-Vetra CLI & Build System (`docs/cli/` — 3 Specs)
- [`vetra-cli-architecture-and-commands.md`](docs/cli/vetra-cli-architecture-and-commands.md) — Unified CLI dispatcher and subcommands
- [`vetra-makefile-and-build-system.md`](docs/cli/vetra-makefile-and-build-system.md) — `.vtramk` DAG build system & rule evaluation
- [`vetra-debug-execute-and-checkpoint-cli.md`](docs/cli/vetra-debug-execute-and-checkpoint-cli.md) — Time-Travel Debugging & encrypted checkpoint execution

### 4. Codebase Scaffolding & Multi-Architecture Bootstrap (`docs/vetra/` — 11 Specs)
- [`vetra-codebase-scaffolding.md`](docs/vetra/vetra-codebase-scaffolding.md) — Complete 100% pure-Vetra codebase scaffolding and directory layout
- [`vetra-asm-self-hosting-bootstrap.md`](docs/vetra/vetra-asm-self-hosting-bootstrap.md) — Master 6-step assembly self-hosting bootstrap specification
- **Architecture Specifications**:
  - [`vetra-bootstrap-arch-x86-64.md`](docs/vetra/vetra-bootstrap-arch-x86-64.md) — x86-64 CISC assembly (AVX-512, AMX, SysV/Win64)
  - [`vetra-bootstrap-arch-aarch64.md`](docs/vetra/vetra-bootstrap-arch-aarch64.md) — ARM64 / AArch64 RISC assembly (SVE2, SME, AAPCS64)
  - [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](docs/vetra/vetra-bootstrap-arch-gpu-ptx-cdna-xe.md) — GPU assembly (NVIDIA PTX, AMD CDNA/RDNA, Intel Xe)
  - [`vetra-bootstrap-arch-tpu-soc.md`](docs/vetra/vetra-bootstrap-arch-tpu-soc.md) — Google TPU & Heterogeneous SoCs (TPU MXU/VPU, Apple ANE/AMX, Qualcomm HVX)
- **Exhaustive Conversion Tables (All 181 Specs Mapped)**:
  - [`vetra-bootstrap-tables-std-core-file.md`](docs/vetra/vetra-bootstrap-tables-std-core-file.md) — 45 specs (`std/core` [33] & `std/file` [12])
  - [`vetra-bootstrap-tables-std-math-mldl.md`](docs/vetra/vetra-bootstrap-tables-std-math-mldl.md) — 32 specs (`std/math` [17] & `std/ml-dl` [15])
  - [`vetra-bootstrap-tables-std-sys-net-db-sci.md`](docs/vetra/vetra-bootstrap-tables-std-sys-net-db-sci.md) — 34 specs (`systems` [9], `net` [4], `db` [5], `crypto` [9], `science` [7])
  - [`vetra-bootstrap-tables-std-backend-dev-graph.md`](docs/vetra/vetra-bootstrap-tables-std-backend-dev-graph.md) — 18 specs (`backend` [6], `devtools` [7], `graphics_flow` [2], `graphs` [3])
  - [`vetra-bootstrap-tables-cli-conv-eng-nonstd.md`](docs/vetra/vetra-bootstrap-tables-cli-conv-eng-nonstd.md) — 52 specs (`cli` [3], `conventions` [17], `engines` [16], `non-std` [16])

### 5. Pure-Vetra Standard Library (`docs/std/` — 136 Specs across 13 Domains)
- **`std/core/` (38 Specs)**: `algorithms`, `algorithms_topological`, `clib`, `compress`, `data_structures`, `config_readers`, `concurrency`, `debug`, `encoding`, `errors`, `flowchart`, `fs`, `future_typing_annotations`, `generic_programming`, `hash`, `higher_order_functions`, `hooks`, `io`, `lint_analysis`, `mem`, `memory_ops_casting`, `memory_resources`, `profiler`, `profiling_inspection`, `regex`, `routines`, `serialization_marshal`, `streams`, `strings_format`, `string_methods`, `sync`, `syntax_highlighting`, `testing`, `time`, `utilities`.
- **`std/file/` (12 Specs)**: `archive_bundle`, `csv_tsv`, `excel`, `external_store_formats`, `json_jsonl`, `media_formats`, `parquet_arrow`, `pdf_docx`, `sqlite_hdf5_binary`, `text_markdown`, `xml_html`, `yaml_toml_ini`.
- **`std/crypto/` (4 Specs)**: `crypto_core`, `primitives`, `secure_transport`, `advanced_schemes`.
- **`std/net/` (4 Specs)** & **`std/db/` (5 Specs)**: `net`, `net_automation`, `http_client`, `browser_scraping`, `db_core`, `db_sqlalchemy`, `db_orm`, `db_nosql`, `dataframe`.
- **`std/math/` (17 Specs)**: `math`, `numerics`, `advanced_math`, 6 `advmath_*`, 4 `linalg_*`, `matrix_tensor`, `signals`, `transforms`, `control`.
- **`std/ml-dl/` (2 Specs)**: `deep_learning` and `machine_learning` (with the level eight modules `deep_learning_data_loading` and `machine_learning_estimator`).
- **`std/science/` (1 Spec: `physics`, `physics_float`)**, **`std/systems/` (10 Specs, including `supervisor_sync`, the ring-0 non-blocking synchronizers)**, **`std/backend/` (6 Specs)**, **`std/devtools/` (7 Specs)**, **`std/graphics_flow/` (2 Specs)**, **`std/graphs/` (3 Specs)**.

### 6. Pure-Vetra Non-Standard Library (`docs/non-std/` — 16 Specs across 3 Domains)
- **`non_std/net/` (2 Specs)**: `lib-net-edge-library.md`, `lib-net-nat-library.md`.
- **`non_std/sys/` (6 Specs)**: `lib-sys-cluster-library.md`, `lib-sys-ipc-library.md`, `lib-sys-mq-streaming-library.md`, `lib-sys-observability-security-library.md`, `lib-sys-proc-sandbox-library.md`, `lib-sys-storage-distrib-library.md`.
- **`non_std/virt/` (8 Specs)**: `lib-virt-cgroup-library.md`, `lib-virt-container-library.md`, `lib-virt-enclave-library.md`, `lib-virt-hypervisor-library.md`, `lib-virt-memory-library.md`, `lib-virt-sandbox-library.md`, `lib-virt-virtio-library.md`, `lib-virt-wasm-library.md`.

### 7. Rule Books for the Parser Engines (`docs/others/` — 2 Specs)
- [`regex-rules.md`](docs/others/regex-rules.md) — rule book consumed by the regex parser engine and `std/core` regex library
- [`flowchart-rules.md`](docs/others/flowchart-rules.md) — rule book consumed by the flowchart parser engine and `std/core` flowchart library

### 8. Platform Products and Design Sets (`docs/platform/`; not part of the 196 count above)
- [`docs/platform/0-index.md`](docs/platform/0-index.md) — index, layering, glossary and the register of pending-id series of the three products **VVM** (Vetra Virtual Machine, 15 files in `vvm/`), **VRE** (Vetra Runtime Environment, 9 files in `vre/`) and **VDK** (Vetra Development Kit, 15 files in `vdk/`); overview: [`docs/platform/1-platform-overview-and-layering.md`](docs/platform/1-platform-overview-and-layering.md)
- Design sets that belong to the platform: code sealing and the Vetra Certificate ([`docs/platform/seal/1-overview-goals-and-threat-model.md`](docs/platform/seal/1-overview-goals-and-threat-model.md), 22 files), the portable bytecode format VBF ([`docs/platform/vbf/1-overview-and-goals.md`](docs/platform/vbf/1-overview-and-goals.md), 23 files) and the recoverable bytecode format DCVBF ([`docs/platform/dcvbf/1-overview-and-goals.md`](docs/platform/dcvbf/1-overview-and-goals.md), 19 files); their commands are in [`docs/cli/vetra-seal-keys-and-vbf-cli.md`](docs/cli/vetra-seal-keys-and-vbf-cli.md)

---

## License

Vetra is open-source software licensed under the **Apache License, Version 2.0**. See [`LICENSE`](LICENSE) for the full license text and [`NOTICE`](NOTICE) for copyright and attribution notices.
