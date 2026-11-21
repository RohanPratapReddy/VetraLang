# VETRA BOOTSTRAP CONVERSION TABLES: `cli`, `conventions`, `engines`, `non-std` (52 SPECIFICATIONS)

- **NOTE**: This document defines the exhaustive, 1-to-1 asynchronous bootstrap conversion mappings for **52 specifications** across [`../cli/`](../cli/vetra-cli-architecture-and-commands.md) (3), [`../conventions/`](../conventions/language-keywords-and-state-machines-reference.md) (17), [`../engines/`](../engines/compilation-engine.md) (16), and [`../non-std/`](../non-std/sys/lib-sys-cluster-library.md) (16).
- **NOTE**: Row counts are **computed from the tree**, not hand-maintained (Section 6). This document maps `cli` (3), `conventions` (17), `engines` (16) and `non-std` (16: `net` 2, `sys` 6, `virt` 8) = 52 documents of the 181 specification documents outside `docs/vetra/`. `docs/adv-math-calc/` (owner-managed, locked) is intentionally **not mapped yet** (Section 6). The bootstrap is assembly-rooted and LLVM-free: the `Assembly Lowering` column names real ISA instructions of the targets in [`targets.md`](targets.md); Section 7 gives the instruction/ABI/syscall facts behind each row.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard ([`../conventions/dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md)). The `__pipeline__` symbol is privileged strictly to internal Ring-0 supervisor execution.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE**: Related specifications:
  - Master Bootstrap Spec: [`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md)
  - Core & File Tables: [`vetra-bootstrap-tables-std-core-file.md`](vetra-bootstrap-tables-std-core-file.md)
  - Math & ML/DL Tables: [`vetra-bootstrap-tables-std-math-mldl.md`](vetra-bootstrap-tables-std-math-mldl.md)
  - Systems, Net, DB, Sci Tables: [`vetra-bootstrap-tables-std-sys-net-db-sci.md`](vetra-bootstrap-tables-std-sys-net-db-sci.md)
  - Backend, Dev, Graph Tables: [`vetra-bootstrap-tables-std-backend-dev-graph.md`](vetra-bootstrap-tables-std-backend-dev-graph.md)

---

# 1. EXHAUSTIVE `cli` CONVERSION TABLE (3 SPECIFICATIONS)

| # | Spec Document & Namespace | Earliest Stage | Pre-Bootstrap `Vetra-0` Seed Equivalent | Stage-2+ Self-Hosted Lowering & Role | Assembly Lowering (x86-64 / ARM64) | Coprocessor Lowering (GPU / TPU / SoC) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| **1** | [`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md) | Stage 1 | Single-purpose Stage-0 ASM compiler entry (`stage0_host <src> -o <out>`) | Unified `vetra` & `vetrac` binary dispatcher with `$CliDispatchFSM` | Command-line hashing + fast dispatch table | Asynchronous GPU kernel execution dispatch |
| **2** | [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md) | Stage 1 | Hardcoded compilation order in shell script | Declarative `.vtramk` DAG build solver, SHA-256 target caching | Multi-threaded task spawning via thread pool | Parallel GPU shader compilation pipeline |
| **3** | [`vetra-debug-execute-and-checkpoint-cli.md`](../cli/vetra-debug-execute-and-checkpoint-cli.md) | Stage 2 | None | `vetra run`, `vetra debug --ttd`, `vetra load_from checkpoint` | Dynamic checkpoint payload restoration | Hardware state reload into GPU VRAM / TPU HBM |

---

# 2. EXHAUSTIVE `conventions` CONVERSION TABLE (17 SPECIFICATIONS)

| # | Spec Document & Namespace | Earliest Stage | Pre-Bootstrap `Vetra-0` Seed Equivalent | Stage-2+ Self-Hosted Lowering & Role | Assembly Lowering (x86-64 / ARM64) | Coprocessor Lowering (GPU / TPU / SoC) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| **4** | [`collections-and-data-structures.md`](../conventions/collections-and-data-structures.md) | Stage 1 | Fixed `$buf[N]` + raw byte slice arithmetic | Dynamic `$arr`, `$list`, `$dict`, `$set`, `$tree`, `$graph` over `$vmem` | SIMD-aligned contiguous memory allocation | GPU coalesced memory array structures |
| **5** | [`conditional,control-and-loops.md`](../conventions/conditional,control-and-loops.md) | Stage 0/1 | Basic `$if`/`$else` + `$while` jumps | `$match`, `$for`, `$loop`, `$par_for` Chase-Lev dispatch | Direct relative jump patching (`jmp` / `b`) | Predicated execution (`@p0` in PTX / mask in GCN) |
| **6** | [`constants,notations-and-operators.md`](../conventions/constants,notations-and-operators.md) | Stage 0/1 | Literal `int64` constants and basic ALU ops | Custom operators, pipeline pipes (`\|>`, `\|\|>`), mutation `@` | Inlined ALU instructions (`add`, `sub`, `imul`) | Direct mapping to PTX ALU instructions |
| **7** | [`containers-and-constants.md`](../conventions/containers-and-constants.md) | Stage 1 | Plain `$var` + `$buf` POD buffers | 9 parametric containers (`$param`, `$pbuf`, `$preg`, `$ppl`) | Cache-line aligned struct layout | Direct mapping to GPU constant / shared memory |
| **8** | [`containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md) | Stage 2 | Flat 1D memory array with manual stride multiplication | First-class `$vec`, `$mat`, `$tensor`, `$poly` with `@`, `@@`, `$einsum` | Intel AMX / ARM SME outer-product matrix contraction | Tensor Core `mma.sync` / TPU MXU `matmult` |
| **9** | [`datatypes,buffers,registers-and-containers.md`](../conventions/datatypes,buffers,registers-and-containers.md) | Stage 0/1 | `int64`, `uint8`, `bool`, `ptr`, `void` | Arbitrary-width `int4`..`int8k`, `fp8`..`fp16k`, `$buf[PIPO/SISO]` | Bit-packed multi-word arithmetic chaining | Sub-byte packing in GPU shared memory |
| **10** | [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md) | Stage 1 | Hardcoded compile-time macro flags | `@cfg(target_arch)`, `$iffn`, `$ifcls`, `$profile` profiles | Dead-code elimination of non-target AST branches | Target-specific PTX/SPIR-V profile generation |
| **11** | [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) | Stage 1 | No dunders (`E0801`–`E0810`); pure `$xxx` sigils | Closed Phase-0 `__xxx__` registry; `__pipeline__` on Ring 0 | Privilege ring verification in compiler sema | Ring-0 privileged GPU kernel launch |
| **12** | [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) | Stage 1 | `int64` return code + stderr message | `Result[T, E]`, `?` operator, `$try`/`$catch`, DWARF trace | Zero-cost landing pad exception tables | GPU kernel error status register inspection |
| **13** | [`imports-and-exports.md`](../conventions/imports-and-exports.md) | Stage 1 | Flat single-file source concatenation | `$import`, `$export`, `at $env:$path::$default`, `ERR_MOD_501` | Symbol name mangling with module hierarchy | Exported PTX entry function symbols |
| **14** | [`language-keywords-and-state-machines-reference.md`](../conventions/language-keywords-and-state-machines-reference.md) | Stage 1 | Minimal `Vetra-0` keyword subset | Full 100% pure-Vetra keyword grammar & 11 `$stmac` models | Lexer token classification array lookup | GPU thread dispatch state machine |
| **15** | [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) | Stage 2 | Single `.vtra` file entry | `registrar.pkg.yml` dependency solver, lockfile verification | Static archive linking (`.a` / `.lib`) | Packaged GPU fatbinary bundling |
| **16** | [`oop-and-meta-programming.md`](../conventions/oop-and-meta-programming.md) | Stage 2 | POD `$struct` + explicit instance-pointer first argument | `$cls`, `$trait`, `$impl`, `$spec` generics, compile-time AST `$dec` | Monomorphized method tables & vtables | Inlined device-side function dispatch |
| **17** | [`operations.md`](../conventions/operations.md) | Stage 1 | Basic scalar arithmetic and comparisons | Vector/matrix operations, atomic CAS, `@` in-place mutate | Vectorized AVX-512 / SVE2 instructions | Tensor Core fused matrix multiply-accumulate |
| **18** | [`state-machines.md`](../conventions/state-machines.md) | Stage 1 | Integer `state_id` enum + `$while` switch table | `$stmac`, atomic `ActiveStatePointer` swap, `E4001` verification | Atomic compare-and-swap pointer transition | Warp-synchronized state machine transition |
| **19** | [`strings-and-encoding.md`](../conventions/strings-and-encoding.md) | Stage 1 | ASCII byte slice (`ptr` + `len`) | Full UTF-8 `str`, interpolation, SSO optimization | SIMD UTF-8 validation (`vpalignr`) | Parallel string parsing in GPU shared memory |
| **20** | [`struct,classes-and-functions.md`](../conventions/struct,classes-and-functions.md) | Stage 1 | 8-byte aligned POD `$struct` + static `$fn` | Full `$cls` inheritance, closures, methods, bitfields | System V / Win64 / AAPCS64 stack frame layout | GPU thread block parameter block layout |

---

# 3. EXHAUSTIVE `engines` CONVERSION TABLE (16 SPECIFICATIONS)

| # | Spec Document & Namespace | Earliest Stage | Pre-Bootstrap `Vetra-0` Seed Equivalent | Stage-2+ Self-Hosted Lowering & Role | Assembly Lowering (x86-64 / ARM64) | Coprocessor Lowering (GPU / TPU / SoC) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| **21** | [`compilation-engine.md`](../engines/compilation-engine.md) | Stage 0/1 | Single-pass AST-less Stage-0 ASM machine-code emitter | 4-stage Phase-0..3 VIR SSA compiler with async pipeline | Direct binary emission into ELF64/PE32+/Mach-O | Native PTX / SPIR-V bytecode emitter |
| **22** | [`database-engine.md`](../engines/database-engine.md) | Stage 2 | Flat TSV file I/O via direct syscalls | B+Tree/LSM storage engine, async MVCC transactions | Memory-mapped page cache over unallocated `$vmem` | GPU parallel query filter offload |
| **23** | [`debug-engine.md`](../engines/debug-engine.md) | Stage 1 | Stderr trace dumps + exit status | Time-Travel Debugging (TTD), Ring-0 `__pipeline__` inspector | Hardware debug registers (`DR0..DR7` / `DBGBVR`) | GPU warp debugger & instruction trace |
| **24** | [`execution-engine.md`](../engines/execution-engine.md) | Stage 0/1 | Direct OS `_start` sequential execution | Hyper-Async runtime with minimal internal/backend sync gates: Ring-0 waitlist, rate limiter, fallback | Lock-free PB-FCFE `cmpxchg16b` / `ldaxp` waitlist | Multi-stream non-blocking GPU queue |
| **25** | [`flowchart-parser-engine.md`](../engines/flowchart-parser-engine.md) | Stage 2 | Manual `$if`/`$else` control flow | SIMD Mermaid DSL parser, async DAG routing, Sugiyama solver | Fast topological sort over adjacency matrix | GPU parallel graph layout physics simulation |
| **26** | [`interpreter-engine.md`](../engines/interpreter-engine.md) | Stage 2 | Not needed (AOT compilation used for bootstrap) | Tier-0/1/2 bytecode VM with non-blocking OSR JIT | Direct threaded-code indirect dispatch (`jmp [rax]`) | Device-side bytecode execution kernel |
| **27** | [`memory-safety.md`](../engines/memory-safety.md) | Stage 1 | Monotonic `$sys_mmap` bump arena | six-tier `$vmem` (`$tier0_cache`..`$tier5_storage`, free-only addresses, `E8316`), async borrow checker | Hardware MPK/PKEY memory protection keys | GPU memory isolation via virtual addressing |
| **28** | [`network-engine.md`](../engines/network-engine.md) | Stage 2 | None (offline local bootstrap) | Zero-copy DPDK/io_uring/IOCP asynchronous network stack | Kernel-bypass packet ring buffers | GPUDirect RDMA network interface |
| **29** | [`networking-and-distributed.md`](../engines/networking-and-distributed.md) | Stage 2 | Single-process bootstrap | Multi-node RDMA `$pshard`, async Raft/Paxos consensus | Zero-copy network socket descriptors | Multi-GPU NCCL/RCCL ring communication |
| **30** | [`process-and-hardware-control.md`](../engines/process-and-hardware-control.md) | Stage 0/1 | Raw `$sys_*` process exit and file operations | Multi-step lookahead `$spec_predict` MPU tile pre-arming, NUMA | Hardware performance counter configuration | Heterogeneous coprocessor affinity binding |
| **31** | [`regex-parser-engine.md`](../engines/regex-parser-engine.md) | Stage 1 | Hardcoded ASCII character loops | Non-backtracking Glushkov/Thompson SIMD DFA engine | Vectorized byte state lookup table | GPU parallel regex pattern search |
| **32** | [`security-and-cryptography.md`](../engines/security-and-cryptography.md) | Stage 1 | Minimal pure `Vetra-0` SHA-256 for self-hosting | Asynchronous crypto coprocessor offloading, AEAD, post-quantum | Hardware AES-NI and SHA extensions | GPU-accelerated cryptographic bulk hashing |
| **33** | [`tensor-engine.md`](../engines/tensor-engine.md) | Stage 2 | Deferred (no tensors in Stage 0/1 compiler) | Fused Tensor Engine (`@`, `@@`, `$diagconv`, `$einsum`, DMA) | Intel AMX / ARM SME outer-product matrix contraction | Tensor Core `mma.sync` / TPU MXU `matmult` |
| **34** | [`testing-and-benchmarking.md`](../engines/testing-and-benchmarking.md) | Stage 1 | Shell exit-code comparison harness | Asynchronous `$test` runner, property testing, PMU benchmarks | CPU cycle timers (`rdtsc` / `cntvct_el0`) | GPU kernel duration event timers |
| **35** | [`translational-engine.md`](../engines/translational-engine.md) | Stage 2 | None (pure assembly seed) | Polyglot C/C++/Rust/Python/CUDA AST translation bridge | Cross-language C-ABI function call thunks | Polyglot PTX / SPIR-V intermediate emission |
| **36** | [`autograd-engine.md`](../adv-math-calc/calculus/grad/autograd-engine.md) | Stage 2 | Deferred (no ML in Stage 0/1 compiler) | Weights Update & Backpropagation Engine (autograd engine, `E6004`..`E6007`) | Vectorized gradient accumulation loop | Tensor Core fused backward-pass contraction |

---

# 4. EXHAUSTIVE `non-std` CONVERSION TABLE (16 SPECIFICATIONS)

| # | Spec Document & Namespace | Earliest Stage | Pre-Bootstrap `Vetra-0` Seed Equivalent | Stage-2+ Self-Hosted Lowering & Role | Assembly Lowering (x86-64 / ARM64) | Coprocessor Lowering (GPU / TPU / SoC) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| **37** | [`lib-net-edge-library.md`](../non-std/net/lib-net-edge-library.md) (`$lib::net::edge`) | Stage 2 | None | Edge routing, Anycast DNS, edge caching, CDN middleware | High-speed eBPF packet inspection | Edge GPU tensor inference cache |
| **38** | [`lib-net-nat-library.md`](../non-std/net/lib-net-nat-library.md) (`$lib::net::nat`) | Stage 2 | None | STUN, TURN, ICE, NAT traversal protocols | Fast UDP packet header manipulation | Distributed cluster node mesh connection |
| **39** | [`lib-sys-cluster-library.md`](../non-std/sys/lib-sys-cluster-library.md) (`$lib::sys::cluster`) | Stage 2 | None | Cluster membership, gossip protocol, distributed failure detector | Non-blocking UDP heartbeat broadcast | Multi-node GPU cluster synchronization |
| **40** | [`lib-sys-ipc-library.md`](../non-std/sys/lib-sys-ipc-library.md) (`$lib::sys::ipc`) | Stage 2 | None | Shared memory POSIX shm, Unix Domain Sockets, Windows Named Pipes | `shm_open` + `mmap` / Win32 `CreateFileMappingW` | GPUDirect peer-to-peer IPC memory sharing |
| **41** | [`lib-sys-mq-streaming-library.md`](../non-std/sys/lib-sys-mq-streaming-library.md) (`$lib::sys::mq`) | Stage 2 | None | Kafka/RabbitMQ client, streaming event bus, zero-copy commit | Asynchronous socket polling with batch commit | Direct streaming ingestion into GPU tensors |
| **42** | [`lib-sys-observability-security-library.md`](../non-std/sys/lib-sys-observability-security-library.md) (`$lib::sys::sec`) | Stage 2 | Stderr print | OpenTelemetry tracing, distributed metrics, audit log | Low-overhead thread-local trace buffers | GPU hardware performance counter trace |
| **43** | [`lib-sys-proc-sandbox-library.md`](../non-std/sys/lib-sys-proc-sandbox-library.md) (`$lib::sys::proc`) | Stage 2 | None | Linux seccomp-bpf, Landlock, Windows AppContainer sandbox | `prctl(PR_SET_NO_NEW_PRIVS)` then `seccomp(SECCOMP_SET_MODE_FILTER)` loading a classic-BPF program (Landlock: `landlock_create_ruleset/add_rule/restrict_self`) | Isolated GPU compute context sandbox |
| **44** | [`lib-sys-storage-distrib-library.md`](../non-std/sys/lib-sys-storage-distrib-library.md) (`$lib::sys::store`) | Stage 2 | None | Distributed object store (S3 API), erasure coding, consistent hash | SIMD Reed-Solomon erasure coding (`galois_mul`) | GPU-accelerated erasure coding computation |
| **45** | [`lib-virt-cgroup-library.md`](../non-std/virt/lib-virt-cgroup-library.md) (`$lib::virt::cgroup`) | Stage 2 | None | Linux cgroups v2 resource controller (CPU, Memory, I/O limits) | Virtual filesystem writes to `/sys/fs/cgroup` | GPU compute slice allocation limits |
| **46** | [`lib-virt-container-library.md`](../non-std/virt/lib-virt-container-library.md) (`$lib::virt::container`) | Stage 2 | None | OCI runtime container engine, namespace isolation (clone flags) | Linux `clone(CLONE_NEWPID \| CLONE_NEWNS)` | Multi-Instance GPU (MIG) container partition |
| **47** | [`lib-virt-enclave-library.md`](../non-std/virt/lib-virt-enclave-library.md) (`$lib::virt::enclave`) | Stage 2 | None | Intel SGX, AMD SEV, ARM TrustZone hardware secure enclaves | SGX user-mode `ENCLU[EENTER/ERESUME/EEXIT]` (enclave build uses privileged `ENCLS` in the kernel driver); SEV-SNP `VMGEXIT`; TrustZone `smc #0`; TDX `TDCALL` | Confidential GPU computing (Hopper CC) |
| **48** | [`lib-virt-hypervisor-library.md`](../non-std/virt/lib-virt-hypervisor-library.md) (`$lib::virt::hypervisor`) | Stage 2 | None | KVM / Apple Hypervisor framework virtualization driver | Intel VMX (`vmlaunch`/`vmresume`/`vmxoff`), AMD SVM (`vmrun`), ARM EL2 (`hvc`/`eret`) via the host kernel's KVM `ioctl` interface | GPU PCIe SR-IOV device passthrough |
| **49** | [`lib-virt-memory-library.md`](../non-std/virt/lib-virt-memory-library.md) (`$lib::virt::mmu`) | Stage 2 | Monotonic `$sys_mmap` | Virtual memory page table manager, hugepages (2M/1G), swapping | Direct CR3 / TTBR page table walk | GPU Unified Virtual Address space allocation |
| **50** | [`lib-virt-sandbox-library.md`](../non-std/virt/lib-virt-sandbox-library.md) (`$lib::virt::sandbox`) | Stage 2 | None | MicroVM isolation, Firecracker / Cloud-Hypervisor wrapper | Minimal virtio device configuration | GPU paravirtualization (virtio-gpu) |
| **51** | [`lib-virt-virtio-library.md`](../non-std/virt/lib-virt-virtio-library.md) (`$lib::virt::virtio`) | Stage 2 | None | Virtqueue ring buffers (virtio-net, virtio-blk, virtio-fs) | Split/Packed virtqueue descriptor ring updates | GPU direct memory DMA to virtio queues |
| **52** | [`lib-virt-wasm-library.md`](../non-std/virt/lib-virt-wasm-library.md) (`$lib::virt::wasm`) | Stage 2 | None | WebAssembly (WASM/WASI) AOT/JIT runtime engine | Linear memory bounds check (`cmp` + `jb`) | WebGPU compilation target bridge |

---

# 5. `$CliConvEngNonstdBootstrapFSM` (`$stmac`)

```vetra
$struct: $state_ccen_seed_init { $var: cli_conv_loaded: uint32; $var: eng_nonstd_loaded: uint32; }
$struct: $state_ccen_conventions_lowered { $var: syntax_rules_compiled: uint32; $var: dunder_guards_active: bool; }
$struct: $state_ccen_engines_lowered { $var: engines_online: uint32; $var: ring0_pipeline_active: bool; }
$struct: $state_ccen_nonstd_lowered { $var: virtualization_ready: uint32; $var: sandboxing_active: bool; }
$struct: $state_ccen_bootstrap_complete { $var: all_52_specs_ready: bool; }
$struct: $state_ccen_bootstrap_fault { $var: spec_id: uint32; $var: error_code: string; }

$stmac: $CliConvEngNonstdBootstrapFSM {
    $states: [
        $state_ccen_seed_init, $state_ccen_conventions_lowered, $state_ccen_engines_lowered,
        $state_ccen_nonstd_lowered, $state_ccen_bootstrap_complete, $state_ccen_bootstrap_fault
    ];
    $initial: $state_ccen_seed_init;
    $transitions: [
        $state_ccen_seed_init -> $state_ccen_conventions_lowered,
        $state_ccen_conventions_lowered -> $state_ccen_engines_lowered,
        $state_ccen_engines_lowered -> $state_ccen_nonstd_lowered,
        $state_ccen_nonstd_lowered -> $state_ccen_bootstrap_complete,
        $state_ccen_seed_init -> $state_ccen_bootstrap_fault,
        $state_ccen_conventions_lowered -> $state_ccen_bootstrap_fault,
        $state_ccen_engines_lowered -> $state_ccen_bootstrap_fault
    ];
}
```

---

# REFERENCE SUPPLEMENT: LOWERING ORDER CONTRACT, CYCLE GUARDS, EDGE CASES & VERIFICATION

## 1. Topological Lowering Order Contract
- **Phase A (Conventions & Phase-0 Dunders)**: `dunder-variables-and-special-identifiers.md` and `error-handling-and-diagnostics.md` lower first so `E0801..E0810` and `E4001` (`$struct: $state_*`) are enforced before any engine or CLI module compiles.
- **Phase B (Core Engines)**: `memory-safety.md` (`$vmem`) -> `execution-engine.md` (`$tc`) -> `compilation-engine.md` (`vetrac`) -> domain engines (`tensor-engine.md`, `network-engine.md`, `database-engine.md`, `debug-engine.md`).
- **Phase C (CLI & Non-Standard Suites)**: Compiled in Stage-2+ once all 16 engines and `$std::core` are bit-identical (`Stage 2 == Stage 3`).

## 2. Edge Cases & Circular Dependency Guards
1. **Mutual dependency between `compilation-engine` and `execution-engine`**: Broken strictly by `Vetra-0` header/interface separation (`Stage-1` uses synchronous `SISE` stub before `Stage-2` enables `$tc` work-stealing).
2. **Unregistered `__xxx__` in non-std modules**: Rejected in Phase-0 (`E_UNREGISTERED_DUNDER`) before Stage-1 AST lowering.
3. **Missing CLI subcommand target**: Emits exit code `2` with nearest-match suggestion.

## 3. Pure-Vetra Lowering Gate Example

```vetra
$fn:"verify_ccen_lowering_order"(bool conv_ok, bool eng_ok, bool cli_ok) -> Result[bool, str] {
    if (!conv_ok) { $ret Err("conventions_must_lower_before_engines"); }
    if (!eng_ok)  { $ret Err("engines_must_lower_before_cli"); }
    $ret Ok(cli_ok);
}
```

## 3.1 Hyper-Async vs. Minimal Synchronous Gates

Across `cli`, `conventions`, `engines`, and `non-std`, **only** required Vetra-internal and backend-necessary tasks execute synchronously—Phase-0 dunder/`E4001` validation, `$stmac` atomic `ActiveStatePointer` swaps, Ring-0 `__pipeline__` slot commits, capability/FFI barriers, strict WAL fsync, and hardware `DR0–DR7` breakpoint arming. **Everything else** (CLI DAG builds, parallel compiler passes, DB/network/virtio I/O, tensor/autograd engine compute, and bottom-half handlers) executes asynchronously via `$intr`/`$intr_cycle` and `$async`/`$handle[T]`.

# 6. SPEC-SET COVERAGE CHECK (COMPUTED)

Counts are derived by script over `docs/**/*.md` excluding `docs/adv-math-calc/` and `docs/vetra/targets.md`: 194 documents = 181 classic specification documents (everything outside `docs/vetra/` and `docs/others/`) + 11 `docs/vetra/` documents (bootstrap, architecture, tables, scaffolding) + 2 `docs/others/` rule books (mapped as group O in [`vetra-bootstrap-tables-std-core-file.md`](vetra-bootstrap-tables-std-core-file.md) Section 7). The tables of this folder map the 181; the 11 are the mapping itself. Recompute with the commands in [`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md) Section 20; the check fails when a spec file name has no table row or a row names a missing file. This document's subset is verified by: `ls docs/cli | wc -l` = 3, `docs/conventions` = 17, `docs/engines` = 16, `find docs/non-std -name '*.md' | wc -l` = 16.

> **Not yet mapped (intentional)**: `docs/adv-math-calc/` (owner-managed, locked) has no rows here; it is mapped together with `std/math` when the owner unlocks it.

# 7. ISA / ABI / SYSCALL FACTS BEHIND THE LOWERING COLUMNS

Syscall numbers are Linux `x86-64 / AArch64` unless stated; AArch64 uses the `asm-generic` table (no `open`, `fork`, `epoll_create`, ...). Register conventions and the six seed intrinsics are in the master doc ([`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md) Section 16.1).

## 7.1 `cli` rows 1-3
| Row | Facts |
| :-: | :--- |
| 1 | Process entry: `[rsp] = argc`, `[rsp+8..] = argv[]`, `NULL`, `envp[]`, `NULL`, then the ELF auxiliary vector (`AT_PAGESZ 6`, `AT_HWCAP 16`, `AT_HWCAP2 26`, `AT_RANDOM 25`, `AT_SYSINFO_EHDR 33`). AArch64 identical layout at `SP`; `AT_HWCAP`/`AT_HWCAP2` are how AArch64 detects `ASIMD`, `SVE` (`HWCAP_SVE`), `SVE2`, `SME` (`HWCAP2_SME`) - x86-64 uses `CPUID`. Windows: `GetCommandLineW` + manual tokenization. Command dispatch hashes the subcommand with FNV-1a 64 into a perfect-hash table (no allocations before dispatch). |
| 2 | `.vtramk` DAG scheduling uses `futex` (`202`/`98`) for worker parking and `io_uring` (`425-427`) or `epoll_pwait` (`281`/`22`) for async process/file completion; `posix_spawn` semantics = `clone(CLONE_VM\|CLONE_VFORK)` + `execve` (`59`/`221`); `wait4` `61`/`260`; `pidfd_open` `434` gives pollable child handles. |
| 3 | Checkpoint restore: `mmap` with `MAP_FIXED_NOREPLACE` (`0x100000`) to recreate address layout; `madvise(MADV_POPULATE_WRITE)`; TTD uses `ptrace` (`101`/`117`) single-step (`PTRACE_SINGLESTEP`) and hardware watchpoints (Section 7.3). |

## 7.2 `conventions` rows 4-20
| Row | Facts |
| :-: | :--- |
| 4 collections | Open-addressed tables probe 16/32/64 control bytes at once: x86 `pcmpeqb` + `pmovmskb` + `tzcnt` (SSE2/AVX2/AVX-512 `vpcmpeqb k`), AArch64 `cmeq` + `shrn #4` (narrowing trick, no `movemask`) + `rbit/clz`. Slabs >= 2 MiB use 2 MiB-aligned `mmap` (+ `MADV_HUGEPAGE`). |
| 5 control | `$match` over dense integers: x86 `cmp/ja default; jmp [rip-rel table + idx*8]`; AArch64 `adr x1, table; ldrsw x2, [x1, x0, lsl #2]; add x1, x1, x2; br x1` with 32-bit relative offsets. `$par_for`: Chase-Lev deque uses `lock cmpxchg` on `top` / `ldaxr+stlxr` (or LSE `casal`). Predication: PTX `@p0`, GCN `s_cbranch_execz`/`exec` mask, AVX-512 opmask `k1..k7`, SVE predicates `p0..p15`. |
| 6 operators | Pipes lower to straight-line calls; `<&s/>&s/<&r/>&r` -> `shl/shr/sar/rol/ror` and `lslv/lsrv/asrv/rorv` (count masked mod 64); floor `//`: `idiv` + fix-up (x86) or `sdiv`+`msub` fix-up (AArch64); `%` floored; `<=>` -> `cmp` + `setcc`/`cset`. |
| 7 containers | `$param` families carry cache-line alignment (`64 B` x86; `64/128 B` Apple M-series L2 line is 128 B); `$pbuf` DMA staging buffers 4 KiB-aligned; GPU constant memory 64 KiB (PTX `.const`). |
| 8 vec/mat/tensor | x86: AVX-512 `vfmadd231ps`, `vdpbf16ps`, AMX `ldtilecfg/tileloadd/tdpbf16ps/tilestored/tilerelease`; AArch64: SVE2 `fmla`, `bfdot`, SME `smstart/fmopa/smstop`; GPU: PTX `mma.sync.aligned.m16n8k16`, `wgmma`; TPU MXU via StableHLO `dot_general`. |
| 9 datatypes | Arbitrary width ints: multi-limb add with carry: x86 `adc`/`sbb` (`ADX`: `adcx/adox` with `mulx` for two parallel carry chains), AArch64 `adds/adcs/subs/sbcs` + `umulh`; bit ops `popcnt/lzcnt/tzcnt` (x86), `cnt` (NEON) / `clz`/`rbit`; byte swap `bswap`/`rev`; `bf16`: `vcvtneps2bf16` / `bfcvt`; `fp16`: F16C `vcvtph2ps` / native `fcvt`; `fp8` E4M3/E5M2: Hopper `cvt.rn.satfinite.e4m3x2.f32` (PTX), CPU emulation otherwise. |
| 10 directives | `@cfg(target_arch)` eliminates non-target AST branches before codegen; `@simd_align(N)` -> allocator alignment `16..4096`; `$profile` selects `-O` level and `$bootstrap` determinism flags. |
| 11 dunders | Registered Ring-0 dunders (`__pipeline__`, `__stackpointer__`, ...) are rejected outside engine modules by sema (`E0801`); no ISA content. `__stackpointer__` maps to `RSP` / `SP`. |
| 12 errors | Zero-cost EH: x86-64/AArch64 `.eh_frame` CFI + LSDA tables; Win64 `.pdata/.xdata`; `?` lowers to a test of the discriminant + early return; GPU error status read from a device-side sticky register/atomic flag. |
| 13 imports | Symbol mangling `_V` + module path hash; ELF symbol visibility `STV_DEFAULT/HIDDEN`; PTX `.visible .entry`. |
| 14 keywords | Lexer class table: 256-entry byte class array (`movzx eax, byte [tbl+rax]` / `ldrb w0, [x1, x0]`). |
| 15 modules | `registrar.pkg.yml` lockfile entries carry `sha256`; static archives (`.vlib`) are `ar`-compatible containers of `.vobj` members (no ELF `ar` tool needed). |
| 16 OOP | vtable call: x86 `mov rax,[obj]; call [rax+8*slot]`; AArch64 `ldr x16,[x0]; ldr x16,[x16,#8*slot]; blr x16`; CET: targets begin with `endbr64` (x86), BTI `bti c` (AArch64 `-mbranch-protection`) in `$release`. |
| 17 operations | Atomic CAS: x86 `lock cmpxchg`, AArch64 `ldaxr/stlxr` loop or LSE `cas/casal`; `@` in-place ops fuse load-op-store. See x86-64 doc Section 6 for the full order table. |
| 18 state machines | `ActiveStatePointer` swap: x86 `xchg [m], r` (implicit lock) / AArch64 LSE `swpal` or `ldaxr/stlxr`. |
| 19 strings | UTF-8 validation (simdjson-style): x86 `vpshufb` nibble lookups + `vpalignr` (AVX2) / `vpermb` (AVX-512 VBMI); AArch64 `tbl`/`tbx` + `ext`. Stage 0 treats strings as `(ptr,len)` bytes. |
| 20 structs | System V classification per eightbyte (struct <= 16 B in registers), Win64 by-value only for 1/2/4/8 B, AAPCS64 HFA/HVA in `V0-V7` and >16 B by hidden pointer in `X8`; bitfields lower to shift/mask (`bfi/ubfx` on AArch64, `pext/pdep` BMI2 on x86). |

## 7.3 `engines` rows 21-36
| Row | Facts |
| :-: | :--- |
| 21 compilation | Direct image emission: ELF64 (`EM_X86_64 0x3E`, `EM_AARCH64 0xB7`), PE32+ (`0x8664`), Mach-O (`0xFEEDFACF`); byte layouts in the master doc Section 16. PTX/SPIR-V are emitted as text/binary containers. |
| 22 database | WAL durability: `fdatasync` (`75`/`83`), `fsync` (`74`/`82`), `pwrite64` (`18`/`68`), `O_DIRECT` = `0x4000` on x86-64 but `0x10000` on AArch64 (differs by architecture!), `sync_file_range` (`277`/`84`). `mmap` page cache with `MAP_SHARED`. |
| 23 debug | x86 debug registers `DR0-DR3` (addresses) and `DR7` (`L0..L3` bits 0,2,4,6; `RW` bits 16-17: `00` exec, `01` write, `11` read/write; `LEN` bits 18-19: `00` 1 B, `01` 2 B, `11` 4 B, `10` 8 B); AArch64 `DBGBVR<n>_EL1/DBGBCR<n>_EL1` (breakpoints), `DBGWVR<n>_EL1/DBGWCR<n>_EL1` (watchpoints), `MDSCR_EL1.SS` for single-step; `ptrace` register sets: x86-64 `user_regs_struct` = 27 x 8 B, AArch64 `user_pt_regs` = 34 x 8 B (`x0-x30`, `sp`, `pc`, `pstate`). Breakpoint insertion: x86 `int3` (`0xCC`), AArch64 `brk #0` (`0xD4200000`). |
| 24 execution | PB-FCFE slot commit: `lock cmpxchg16b` (16-byte aligned, `CX16`) / `ldaxp+stlxp` or LSE `casp`; futex parking; per-worker TLS via `FS`/`TPIDR_EL0`. |
| 25 flowchart | Topological sort over CSR adjacency; SIMD scan for `-->` using `pcmpeqb` on `-`. |
| 26 interpreter | Threaded dispatch: x86 `jmp [rax]`/`jmp qword [table+rcx*8]`; AArch64 `ldr x1,[x2,x0,lsl #3]; br x1`; JIT/OSR buffer: `mmap` RW -> write -> `mprotect(PROT_READ\|PROT_EXEC)`; **AArch64 requires `dc cvau`, `dsb ish`, `ic ivau`, `dsb ish`, `isb`** after writing code (x86 needs none). Apple Silicon additionally needs `MAP_JIT` + `pthread_jit_write_protect_np`. |
| 27 memory-safety | Intel MPK: `wrpkru` (`0F 01 EF`, `EAX`=PKRU, `ECX=EDX=0`) / `rdpkru` (`0F 01 EE`), 2 bits (AD, WD) per key x 16 keys; Linux `pkey_alloc/pkey_mprotect` (`330/329` x86-64, `289/288` generic). AArch64: MTE (4-bit tags in pointer bits 59:56, 16-byte granules, `irg/stg/ldg`), POE (`POR_EL0`, ARMv9.4) as the PKU analogue. |
| 28 network-engine | `io_uring` SQE 64 B / CQE 16 B; opcodes `IORING_OP_ACCEPT/RECV/SEND/SEND_ZC`; kernel bypass: DPDK poll-mode drivers (`rte_rx_burst`), `AF_XDP`. Socket numbers: x86-64 `socket 41`, `connect 42`, `bind 49`, `listen 50`, `accept4 288`, `sendmsg 46`; AArch64 `198`, `203`, `200`, `201`, `242`, `211`. |
| 29 distributed | RDMA verbs `ibv_post_send` (user-space doorbell write, no syscall on the fast path); collectives NCCL/RCCL ring. |
| 30 process-hw | PMU: `perf_event_open` (`298`/`241`), user-space `rdpmc` (x86, `CR4.PCE`), AArch64 `PMEVCNTR<n>_EL0` via `mrs`; NUMA: `mbind` (`237`/`235`), `set_mempolicy`, `sched_setaffinity` (`203`/`122`). |
| 31 regex | DFA table lookup: `movzx` + `mov r, [tbl + state*256 + byte]` per byte; SIMD prefilter `vpcmpeqb` / `tbl`; `vpermb` byte-LUT classes. |
| 32 security | AES-NI (`aesenc` `66 0F 38 DC`), PCLMULQDQ (`66 0F 3A 44`), SHA-NI (`sha256rnds2/msg1/msg2`), ARM `aese/aesmc/pmull/sha256h/sha256su0`; RNG `rdrand` (`0F C7 /6`, CF=1 valid) / `rdseed` (`/7`) / AArch64 `mrs x0, rndr` (`S3_3_C2_C4_0`, `NZCV.Z=0` valid). Constant-time: `cmov`/`csel`; AArch64 `PSTATE.DIT` (`msr dit, #1`). |
| 33 tensor | Same as row 8; tile loads need `arch_prctl(0x1023, 18)` on Linux for AMX. |
| 34 testing | Cycle timers: x86 `rdtscp` (+ `lfence`) with invariant-TSC check (`CPUID.80000007H:EDX[8]`); AArch64 `mrs x0, cntvct_el0` + `cntfrq_el0` (usually 24-1000 MHz, not the core clock). |
| 35 translational | C-ABI thunks follow SysV/Win64/AAPCS64 classification; struct return via hidden pointer. |
| 36 autograd engine | gradient accumulation `vfmadd231ps` loops; reductions use pairwise summation for determinism. |

## 7.4 `non-std` rows 37-52
| Row | Facts |
| :-: | :--- |
| 37 net-edge | eBPF: `bpf` syscall (`321`/`280`), XDP programs return `XDP_PASS/DROP/TX/REDIRECT`; map types hash/array/LPM. |
| 38 NAT | STUN message header 20 B: type u16, length u16, magic cookie `0x2112A442`, 96-bit transaction id; UDP via `sendto/recvfrom` (`44/45`; `206/207`); `recvmmsg` `299`/`243` batches. |
| 39 cluster | SWIM/gossip over UDP; heartbeat timers on `CLOCK_MONOTONIC` (`clock_gettime` via vDSO, no syscall). |
| 40 IPC | `shm_open` = `openat("/dev/shm/...")`; `memfd_create` (`319`/`279`); Unix sockets `SCM_RIGHTS` fd passing; Windows `CreateFileMappingW`/`MapViewOfFile`, named pipes `\\.\pipe\name`. |
| 41 MQ | Kafka wire protocol framing (int32 length prefix); batch commit via `io_uring` linked SQEs. |
| 42 observability | OTLP/protobuf varint encode (`LEB128`: `pdep`/`pext` or loop); per-thread ring buffers; `perf_event_open` for PMU spans. |
| 43 sandbox | `prctl(PR_SET_NO_NEW_PRIVS=38)` (`157`/`167`), `seccomp` (`317`/`277`) with classic-BPF (`BPF_LD\|BPF_W\|BPF_ABS` on `seccomp_data.nr`; the filter MUST also check `seccomp_data.arch` = `AUDIT_ARCH_X86_64 0xC000003E` / `AUDIT_ARCH_AARCH64 0xC00000B7`); Landlock `444/445/446` (same on both arches). |
| 44 distributed storage | Reed-Solomon over GF(2^8): x86 `vgf2p8affineqb`/`vgf2p8mulb` (GFNI) or `pshufb` nibble tables; AArch64 `tbl`/`pmull`. |
| 45 cgroup | cgroup v2 is a filesystem: `mount("none","/sys/fs/cgroup","cgroup2")` (`165`/`40`) then `openat`/`write` of `cpu.max`, `memory.max`, `io.max`, `pids.max`; `cgroup.procs` migration. |
| 46 container | `unshare` (`272`/`97`), `setns` (`308`/`268`), `clone3` (`435`, both), flags `CLONE_NEWPID 0x20000000`, `CLONE_NEWNS 0x00020000`, `CLONE_NEWNET 0x40000000`, `CLONE_NEWUSER 0x10000000`, `CLONE_NEWUTS 0x04000000`, `CLONE_NEWIPC 0x08000000`, `CLONE_NEWCGROUP 0x02000000`; `pivot_root` (`155`/`41`). |
| 47 enclave | SGX: leaves `ENCLU[EREPORT=0, EGETKEY=1, EENTER=2, ERESUME=3, EEXIT=4]`; SEV-SNP guest: `PVALIDATE`, `VMGEXIT` (GHCB); TDX: `TDCALL`; TrustZone: `smc #0` with SMCCC function ids. |
| 48 hypervisor | KVM ioctls on `/dev/kvm`: `KVM_GET_API_VERSION 0xAE00`, `KVM_CREATE_VM 0xAE01`, `KVM_CREATE_VCPU 0xAE41`, `KVM_RUN 0xAE80`; guest page tables via EPT (x86) / stage-2 (AArch64). Apple: Hypervisor.framework `hv_vm_create`. |
| 49 virt-memory | x86-64 4-level paging (48-bit VA; `CR4.LA57` for 57-bit), huge pages 2 MiB (`PS` bit) / 1 GiB; AArch64 `TCR_EL1` granule 4/16/64 KiB, `TTBR0/1_EL1`; TLB maintenance `invlpg`/`invpcid` vs `tlbi vae1is; dsb ish; isb`. |
| 50 virt-sandbox | Firecracker MMIO virtio transport (`virtio-mmio` v2: magic `0x74726976`, `QueueNotify`), 5 devices. |
| 51 virtio | Split virtqueue: descriptor 16 B `{u64 addr; u32 len; u16 flags; u16 next}`, avail ring, used ring; packed virtqueue: 16 B descriptor `{addr, len, id, flags}` with `AVAIL (bit 7)`/`USED (bit 15)` wrap-counter flags; barriers: x86 compiler barrier (TSO) + `mfence` only for notify-after-store of non-WB memory, AArch64 `dmb ish` / `dmb oshst` for device-visible stores. |
| 52 WASM | Linear memory bounds: 64-bit hosts reserve 4 GiB + guard (8 GiB) so 32-bit indices need **no** explicit check (`mov rax,[base+idx]` faults into the guard page -> trap); the portable path is `cmp idx, limit; jae trap`; AArch64 same scheme (guard + signal handler). |

## 8. Verification & Cross-Links
- **Verification**: Validate every table row against `docs/conventions/`, `docs/engines/`, `docs/cli/`, and `docs/non-std/` on each bootstrap CI run; assert zero broken links and `Stage 2 == Stage 3`.
- **Cross-Links**: [`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md) · [`vetra-codebase-scaffolding.md`](vetra-codebase-scaffolding.md) · [`../engines/compilation-engine.md`](../engines/compilation-engine.md)
