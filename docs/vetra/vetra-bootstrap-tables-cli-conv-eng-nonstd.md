# VETRA BOOTSTRAP CONVERSION TABLES: `cli`, `conventions`, `engines`, `non-std` (52 SPECIFICATIONS)

- **NOTE**: This document defines the exhaustive, 1-to-1 asynchronous bootstrap conversion mappings for **52 specifications** across [`../cli/`](../cli/vetra-cli-architecture-and-commands.md) (3), [`../conventions/`](../conventions/language-keywords-and-state-machines-reference.md) (17), [`../engines/`](../engines/compilation-engine.md) (16), and [`../non-std/`](../non-std/sys/lib-sys-cluster-library.md) (16).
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
| **16** | [`oop-and-meta-programming.md`](../conventions/oop-and-meta-programming.md) | Stage 2 | POD `$struct` + explicit self parameter | `$cls`, `$trait`, `$impl`, `$spec` generics, compile-time AST `$dec` | Monomorphized method tables & vtables | Inlined device-side function dispatch |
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
| **27** | [`memory-safety.md`](../engines/memory-safety.md) | Stage 1 | Monotonic `$sys_mmap` bump arena | 5-tier `$vmem` (free-only addresses, `E8309`), async borrow checker | Hardware MPK/PKEY memory protection keys | GPU memory isolation via virtual addressing |
| **28** | [`network-engine.md`](../engines/network-engine.md) | Stage 2 | None (offline local bootstrap) | Zero-copy DPDK/io_uring/IOCP asynchronous network stack | Kernel-bypass packet ring buffers | GPUDirect RDMA network interface |
| **29** | [`networking-and-distributed.md`](../engines/networking-and-distributed.md) | Stage 2 | Single-process bootstrap | Multi-node RDMA `$pshard`, async Raft/Paxos consensus | Zero-copy network socket descriptors | Multi-GPU NCCL/RCCL ring communication |
| **30** | [`process-and-hardware-control.md`](../engines/process-and-hardware-control.md) | Stage 0/1 | Raw `$sys_*` process exit and file operations | Multi-step lookahead `$spec_predict` MPU tile pre-arming, NUMA | Hardware performance counter configuration | Heterogeneous coprocessor affinity binding |
| **31** | [`regex-parser-engine.md`](../engines/regex-parser-engine.md) | Stage 1 | Hardcoded ASCII character loops | Non-backtracking Glushkov/Thompson SIMD DFA engine | Vectorized byte state lookup table | GPU parallel regex pattern search |
| **32** | [`security-and-cryptography.md`](../engines/security-and-cryptography.md) | Stage 1 | Minimal pure `Vetra-0` SHA-256 for self-hosting | Asynchronous crypto coprocessor offloading, AEAD, post-quantum | Hardware AES-NI and SHA extensions | GPU-accelerated cryptographic bulk hashing |
| **33** | [`tensor-engine.md`](../engines/tensor-engine.md) | Stage 2 | Deferred (no tensors in Stage 0/1 compiler) | Fused Tensor Engine (`@`, `@@`, `$diagconv`, `$einsum`, DMA) | Intel AMX / ARM SME outer-product matrix contraction | Tensor Core `mma.sync` / TPU MXU `matmult` |
| **34** | [`testing-and-benchmarking.md`](../engines/testing-and-benchmarking.md) | Stage 1 | Shell exit-code comparison harness | Asynchronous `$test` runner, property testing, PMU benchmarks | CPU cycle timers (`rdtsc` / `cntvct_el0`) | GPU kernel duration event timers |
| **35** | [`translational-engine.md`](../engines/translational-engine.md) | Stage 2 | None (pure assembly seed) | Polyglot C/C++/Rust/Python/CUDA AST translation bridge | Cross-language C-ABI function call thunks | Polyglot PTX / SPIR-V intermediate emission |
| **36** | [`weights-update-and-backpropagation-engine.md`](../engines/weights-update-and-backpropagation-engine.md) | Stage 2 | Deferred (no ML in Stage 0/1 compiler) | Weights Update & Backpropagation Engine (WUBE, `E6004`..`E6007`) | Vectorized gradient accumulation loop | Tensor Core fused backward-pass contraction |

---

# 4. EXHAUSTIVE `non-std` CONVERSION TABLE (16 SPECIFICATIONS)

| # | Spec Document & Namespace | Earliest Stage | Pre-Bootstrap `Vetra-0` Seed Equivalent | Stage-2+ Self-Hosted Lowering & Role | Assembly Lowering (x86-64 / ARM64) | Coprocessor Lowering (GPU / TPU / SoC) |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| **37** | [`lib-net-edge-library.md`](../non-std/net/lib-net-edge-library.md) (`$non_std::net_edge`) | Stage 2 | None | Edge routing, Anycast DNS, edge caching, CDN middleware | High-speed eBPF packet inspection | Edge GPU tensor inference cache |
| **38** | [`lib-net-nat-library.md`](../non-std/net/lib-net-nat-library.md) (`$non_std::net_nat`) | Stage 2 | None | STUN, TURN, ICE, NAT traversal protocols | Fast UDP packet header manipulation | Distributed cluster node mesh connection |
| **39** | [`lib-sys-cluster-library.md`](../non-std/sys/lib-sys-cluster-library.md) (`$non_std::sys_cluster`) | Stage 2 | None | Cluster membership, gossip protocol, distributed failure detector | Non-blocking UDP heartbeat broadcast | Multi-node GPU cluster synchronization |
| **40** | [`lib-sys-ipc-library.md`](../non-std/sys/lib-sys-ipc-library.md) (`$non_std::sys_ipc`) | Stage 2 | None | Shared memory POSIX shm, Unix Domain Sockets, Windows Named Pipes | `shm_open` + `mmap` / Win32 `CreateFileMappingW` | GPUDirect peer-to-peer IPC memory sharing |
| **41** | [`lib-sys-mq-streaming-library.md`](../non-std/sys/lib-sys-mq-streaming-library.md) (`$non_std::sys_mq`) | Stage 2 | None | Kafka/RabbitMQ client, streaming event bus, zero-copy commit | Asynchronous socket polling with batch commit | Direct streaming ingestion into GPU tensors |
| **42** | [`lib-sys-observability-security-library.md`](../non-std/sys/lib-sys-observability-security-library.md) (`$non_std::observability`) | Stage 2 | Stderr print | OpenTelemetry tracing, distributed metrics, audit log | Low-overhead thread-local trace buffers | GPU hardware performance counter trace |
| **43** | [`lib-sys-proc-sandbox-library.md`](../non-std/sys/lib-sys-proc-sandbox-library.md) (`$non_std::sandbox`) | Stage 2 | None | Linux seccomp-bpf, Landlock, Windows AppContainer sandbox | Direct BPF bytecode program load via `sys_prctl` | Isolated GPU compute context sandbox |
| **44** | [`lib-sys-storage-distrib-library.md`](../non-std/sys/lib-sys-storage-distrib-library.md) (`$non_std::distrib_storage`) | Stage 2 | None | Distributed object store (S3 API), erasure coding, consistent hash | SIMD Reed-Solomon erasure coding (`galois_mul`) | GPU-accelerated erasure coding computation |
| **45** | [`lib-virt-cgroup-library.md`](../non-std/virt/lib-virt-cgroup-library.md) (`$non_std::cgroup`) | Stage 2 | None | Linux cgroups v2 resource controller (CPU, Memory, I/O limits) | Virtual filesystem writes to `/sys/fs/cgroup` | GPU compute slice allocation limits |
| **46** | [`lib-virt-container-library.md`](../non-std/virt/lib-virt-container-library.md) (`$non_std::container`) | Stage 2 | None | OCI runtime container engine, namespace isolation (clone flags) | Linux `clone(CLONE_NEWPID \| CLONE_NEWNS)` | Multi-Instance GPU (MIG) container partition |
| **47** | [`lib-virt-enclave-library.md`](../non-std/virt/lib-virt-enclave-library.md) (`$non_std::enclave`) | Stage 2 | None | Intel SGX, AMD SEV, ARM TrustZone hardware secure enclaves | Hardware enclave entry instructions (`encls`) | Confidential GPU computing (Hopper CC) |
| **48** | [`lib-virt-hypervisor-library.md`](../non-std/virt/lib-virt-hypervisor-library.md) (`$non_std::hypervisor`) | Stage 2 | None | KVM / Apple Hypervisor framework virtualization driver | Intel VMX (`vmxoff`/`vmresume`) / ARM EL2 | GPU PCIe SR-IOV device passthrough |
| **49** | [`lib-virt-memory-library.md`](../non-std/virt/lib-virt-memory-library.md) (`$non_std::virt_mem`) | Stage 2 | Monotonic `$sys_mmap` | Virtual memory page table manager, hugepages (2M/1G), swapping | Direct CR3 / TTBR page table walk | GPU Unified Virtual Address space allocation |
| **50** | [`lib-virt-sandbox-library.md`](../non-std/virt/lib-virt-sandbox-library.md) (`$non_std::virt_sandbox`) | Stage 2 | None | MicroVM isolation, Firecracker / Cloud-Hypervisor wrapper | Minimal virtio device configuration | GPU paravirtualization (virtio-gpu) |
| **51** | [`lib-virt-virtio-library.md`](../non-std/virt/lib-virt-virtio-library.md) (`$non_std::virtio`) | Stage 2 | None | Virtqueue ring buffers (virtio-net, virtio-blk, virtio-fs) | Split/Packed virtqueue descriptor ring updates | GPU direct memory DMA to virtio queues |
| **52** | [`lib-virt-wasm-library.md`](../non-std/virt/lib-virt-wasm-library.md) (`$non_std::wasm`) | Stage 2 | None | WebAssembly (WASM/WASI) AOT/JIT runtime engine | Linear memory bounds check (`cmp` + `jb`) | WebGPU compilation target bridge |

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

Across `cli`, `conventions`, `engines`, and `non-std`, **only** required Vetra-internal and backend-necessary tasks execute synchronously—Phase-0 dunder/`E4001` validation, `$stmac` atomic `ActiveStatePointer` swaps, Ring-0 `__pipeline__` slot commits, capability/FFI barriers, strict WAL fsync, and hardware `DR0–DR7` breakpoint arming. **Everything else** (CLI DAG builds, parallel compiler passes, DB/network/virtio I/O, tensor/WUBE compute, and bottom-half handlers) executes asynchronously via `$intr`/`$intr_cycle` and `$async`/`$handle[T]`.

## 4. Verification & Cross-Links
- **Verification**: Validate every table row against `docs/conventions/`, `docs/engines/`, `docs/cli/`, and `docs/non-std/` on each bootstrap CI run; assert zero broken links and `Stage 2 == Stage 3`.
- **Cross-Links**: [`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md) · [`vetra-codebase-scaffolding.md`](vetra-codebase-scaffolding.md) · [`../engines/compilation-engine.md`](../engines/compilation-engine.md)


