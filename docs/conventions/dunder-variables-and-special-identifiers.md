# SPECIAL ENGINE-ONLY DUNDER VARIABLES (`__xxx__`) & `$_` / `_$` CLASS ANTI-DUNDER RULES

- **NOTE**: This specification defines Vetra's authoritative rules for **Phase-0 Special Engine-Only Dunder Variables (`__xxx__`)**, **class member visibility sigils `$_` (non-inheritable prefix) and `_$` (internal non-object-callable/non-copyable suffix)** that completely prevent accidentally producing dunder methods or attributes in classes, fixed-width SIMD symbol limits (`12` / `28` / `60` inner chars), closed compiler registry enforcement, and the complete ban on legacy Python/C-style dunders (replaced directly using **`$`**).
- **NOTE**: **All `__xxx__` variables are very special Phase-0 compiler-first engine controls** executed **first** by the Compiler, Executor, Interpreter, Debugger, and `$vmem` Unified Memory controller—exclusively for **compilation updation/modification** and **Virtual Unified Memory (`$vmem`) array/table updates**, **NOT for normal program usage**.
- **NOTE**: **`__xxx__` variables have ZERO exceptions inside functions, routines, classes, structs, traits, or normal user code.** To guarantee classes can never accidentally form `__member__` dunders, Vetra replaces leading `__` with **`$_`** (forbidden to inherit) and trailing `__` with **`_$`** (forbidden on class objects & object copies), so combining both produces **`$_member_$`** instead of `__member__`.
- **NOTE**: The closed registry currently contains **70** entries (69 before `__pipeline__` was added) (128-bit, 256-bit and 512-bit tables below), including the single **required, Ring-0-only `__pipeline__`** (Section D of the registry).
- **NOTE**: Every valid `__xxx__` in the closed compiler registry represents a **strictly unique 1-to-1 singleton**—zero aliasing, zero overloading, zero duplicates, and hard compilation failure for any unregistered or oversized dunder.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. PHASE-0 ENGINE-ONLY PRECEDENCE & 6-TIER LEXICAL PARTITION

## 1. Execution Priority: Why `__xxx__` Runs First
In Vetra's compilation and runtime pipeline, top-level `__xxx__` directives are never lowered as ordinary runtime statements. Instead, **`vetrac` evaluates and applies all `__xxx__` engine mutations during Phase-0 (Pre-Frontend Bootstrap Control)**—*before* normal AST lowering of `$cls`, `$_` / `_$` class member checks, `$struct`, `$fn`, `$routine`, `$stmac`, `$main`, SSA IR generation, or `$vmem` array table emission begins:

```
Source (.vtra)
  │
  ▼  [PHASE 0 — Compiler-First Dunder Engine Pass (RUNS FIRST)]
  ├─ Scan & length-check all `__xxx__` (<=12 / <=28 / <=60 inner chars)
  ├─ Lookup in Closed Engine Registry (`Compilation`, `Execution`, `Interpreter`, `Debugger`, `$vmem`)
  ├─ Enforce ZERO-exception ban inside `$fn`, `$routine*`, `$cls`, `$obj`, `$struct`, `$trait`, `$export`
  └─ Apply Phase-0 updates to Compiler Pass Tables & `$vmem` Unified Memory Arrays
  │
  ▼  [PHASE 1+ — Standard Vetra Front-End, Borrow-Checker, SSA IR & Codegen]
  └─ Lower `$cls` (enforcing `$_` non-inheritable & `_$` non-object-callable rules), `$struct`, `$fn`, `$main`
```

## 2. Complete 6-Tier Identifier Partition

| Tier | Lexical Form | Regex Grammar | Governance & Permitted Scope |
| :-: | :--- | :--- | :--- |
| **1** | **Standard Identifier (`ident`)** | `^[a-zA-Z][a-zA-Z0-9_]*$` (no leading `_`) | General user symbols, local variables, normal methods, public exports. |
| **2** | **Module/Object-Copy Soft Private (`_xxx` / `xxx_`)** | `^_[a-zA-Z0-9_]+$` or `^[a-zA-Z][a-zA-Z0-9_]*_$` (single `_`) | Leading `_` skipped by `$all`; trailing `_` skipped on instantiated object copy unless explicitly passed. |
| **3** | **Internal Compiler Prefix (`__xxx`)** | `^__[a-zA-Z0-9_]+$` (no trailing `__`) | Internal compiler-synthesized symbols; **strictly forbidden from `$export`** (`E_FORBIDDEN_DUNDER_EXPORT` / `ERR_MOD_501`). |
| **4** | **Vetra Canonical Sigil (`$xxx`)** | `^\$[a-zA-Z_][a-zA-Z0-9_-]*$` | **All language keywords, module metadata, entry points, and OOP/operator hooks** (`$main`, `$name`, `$file`, `$module`, `$package`, `$version`, `$repr`, `$init`, `$drop`, `$call`, `$len`, etc.). |
| **5** | **Class Anti-Dunder Visibility Sigils (`$_xxx`, `xxx_$`, `$_xxx_$`)** | `^(\$_[a-zA-Z0-9_]+(\_\$)?|[a-zA-Z0-9_]+_\$)$` | Class method/attribute privacy sigils replacing legacy `__` prefix/suffix: **`$_`** = strictly non-inheritable; **`_$`** = internal & forbidden on class object/copy; **`$_..._$`** = both. Zero `__` dunder generation. |
| **6** | **Special Phase-0 Engine Dunder (`__xxx__`)** | `^__[a-z][a-z0-9_]*__$` | **Phase-0 Compiler, Executor, Interpreter, Debugger & `$vmem` array singletons ONLY.** Zero exceptions inside functions or classes; closed registry + SIMD width-bounded. |

---

# 2. HARD FIXED-WIDTH CHARACTER LIMITS (`128` / `256` / `512`-BIT FORMAT LAW)

Because Vetra packs registered Phase-0 dunder symbols directly into hardware SIMD register lanes and L1 cache-line slots for single-instruction comparison during compiler bootstrapping, every `__xxx__` identifier MUST respect strict inner character limits (**counting only the inner text `L` inside `__...__`, excluding the 4 wrapper underscores**):

$$\text{total\_bytes} = 2\text{ (leading }\texttt{\_\_}\text{)} + L + 2\text{ (trailing }\texttt{\_\_}\text{)} = L + 4$$

| Compiler Symbol Format | Hardware Slot Width | Max Total Identifier Bytes | Hard Max Inner Text Length (`L`) | Primary Engine Usage |
| :--- | :-: | :-: | :-: | :--- |
| **128-bit Format** | `16 Bytes` (`XMM` / `NEON`) | `16 B` | **`<= 12 chars`** | Fast Phase-0 compiler flags, `$vmem` tier/slab controls, executor/interpreter/debugger core switches |
| **256-bit Format** | `32 Bytes` (`YMM` AVX2) | `32 B` | **`<= 28 chars`** | Extended compiler pass schedules, IR lowering descriptors, `$vmem` 256-bit address partition arrays, `$tc` topology tables |
| **512-bit Format** | `64 Bytes` (`ZMM` / 1 Cache Line) | `64 B` | **`<= 60 chars`** | Full cache-line multi-field architecture & cross-tier NVMe/CXL descriptor tables |

- **Enforcement Rule**:
  - Under **128-bit** symbol table mode: `inner_len > 12` **MUST fail compilation immediately** (`E_DUNDER_LENGTH_EXCEEDED`).
  - Under **256-bit** symbol table mode: `inner_len > 28` **MUST fail compilation immediately** (`E_DUNDER_LENGTH_EXCEEDED`).
  - Under **512-bit** symbol table mode (and absolute hard architectural ceiling): `inner_len > 60` **MUST fail compilation immediately** (`E_DUNDER_LENGTH_EXCEEDED`).
  - Furthermore, passing **any** syntactically sized `__xxx__` whose exact token is absent from the compiler's closed static registry triggers **`E_UNREGISTERED_DUNDER`** immediately, even if its character length is within `<= 12`, `<= 28`, or `<= 60`.

---

# 3. ZERO-EXCEPTION ENGINE-ONLY SCOPE LAW VS. CLASS `$_` / `_$` ANTI-DUNDER RULES

## 1. Zero-Exception Scope Prohibition Matrix for `__xxx__`

Dunder variables (`__xxx__`) are **engine-architecture controls** executed first in Phase-0. They are **not allowed inside functions, classes, or normal user expressions under any circumstances—with ZERO exceptions**:

| AST Construct / Program Scope | `__xxx__` Permitted? | Compiler Behavior & Diagnostic | Required Alternative |
| :--- | :-: | :--- | :--- |
| **Top-Level Phase-0 Engine Control Scope** (outside `$fn`, `$cls`, `$struct`, `$trait`) | **YES (Registered Only)** | Executed first by `vetrac` / engine runtime to mutate compilation or `$vmem` arrays | — |
| **Functions & Closures (`$fn`, lambdas)** | **FORBIDDEN (0 Exceptions)** | Hard compile error **`E_DUNDER_IN_FUNCTION` (`E0801`)** | Pass typed `$const` bound outside or use `$std::*` `$xxx` APIs |
| **Multi-Scale Routines (`$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine`)** | **FORBIDDEN (0 Exceptions)** | Hard compile error **`E_DUNDER_IN_FUNCTION` (`E0801`)** | Read `$tc` / `$env` `$xxx` runtime descriptors |
| **Classes & Objects (`$cls`, `$obj`, fields, methods, `$init`, `$drop`)** | **FORBIDDEN (0 Exceptions)** | Hard compile error **`E_DUNDER_IN_CLASS` (`E0802`)** | Use **`$_xxx`** (non-inheritable), **`xxx_$`** (internal non-object-callable), **`$_xxx_$`** (both), or **`$xxx`** hooks (`$init`, `$repr`, `$drop`) |
| **Structs & Traits (`$struct`, `$trait`)** | **FORBIDDEN (0 Exceptions)** | Hard compile error **`E_DUNDER_IN_STRUCT_OR_TRAIT` (`E0803`)** | Use `$xxx` fields/traits |
| **State Machines (`$stmac`) & Pipelines (`$pl`) Runtime Stages** | **FORBIDDEN** | Hard compile error **`E_DUNDER_NORMAL_USAGE_VIOLATION` (`E0808`)** | Configure via `$pl` / `$stmac` `$xxx` attributes |
| **Normal Application Expressions, Assignments, Captures** | **FORBIDDEN** | Hard compile error **`E_DUNDER_NORMAL_USAGE_VIOLATION` (`E0808`)** | Standard variables or `$const` |
| **Module `$export` / Re-Export Blocks** | **FORBIDDEN** | Fatal compile error **`E_FORBIDDEN_DUNDER_EXPORT` (`ERR_MOD_501`)** | Never export compiler/`__xxx__` symbols |

## 2. Why Classes Replace `__` With `$_` (Prefix) and `_$` (Suffix)

In [`struct,classes-and-functions.md`](struct,classes-and-functions.md) (`# CLASSES`), Vetra defines two distinct class encapsulation boundaries without ever allowing `__` on either end of a method or attribute name:

1. **Rule 1 — Non-Inheritable Prefix (`$_`, replacing leading `__`)**:
   - `_member` (single leading `_`): Ignored by `$iht::$all`, but **may** be explicitly included in inheritance if desired.
   - **`$_member` (leading `$_`)**: **Completely ignored by `$all`, completely forbidden to be inherited, and throws a hard compile error (`E0809` `E_FORBIDDEN_DOLLAR_UNDER_INHERIT`) if any parent `$cls` or child `$cls` attempts to include it in `$iht`.**
2. **Rule 2 — Internal Class-Object & Copy-Exclusion Suffix (`_$`, replacing trailing `__`)**:
   - `member_` (single trailing `_`): Ignored while copying an already instantiated class object, unless explicitly passed.
   - **`member_$` (trailing `_$`)**: Marks an **internal class method or attribute**. Completely ignored during instantiated object copy and **completely forbidden to be accessed or called via a class object (`obj.member_$`) or copied object (`E0810` `E_FORBIDDEN_UNDER_DOLLAR_OBJECT_CALL`)**; valid only inside internal class methods (`$cslf.member_$`).
3. **Zero Accidental Dunder Guarantee (`$_member_$`)**:
   - Because non-inheritable uses **`$_`** and internal non-object-callable uses **`_$`**, a class member that requires **both** protections simultaneously is named **`$_member_$`**—**never `__member__`**. Classes can never generate a dunder identifier by mistake!

```vetra
$cls:$name <- "SecureLedgerAccount" {
    $var: uint64 balance;
    $var: uint64 $_epoch_key;     # Rule 1 ($_): strictly non-inheritable by child classes
    $var: uint64 audit_salt_$;    # Rule 2 (_$): internal; forbidden on class objects & copies
    $var: uint64 $_root_seed_$;   # Combined ($_ + _$): NEITHER inheritable NOR object-callable, zero __ dunder!

    $mtd: $init(uint64 initial) {
        $cslf.balance <- initial;
        $cslf.$_epoch_key <- 0xAA01;
        $cslf.audit_salt_$ <- 0xFF99;
        $cslf.$_root_seed_$ <- 0x7777;
    }

    # Internal helper callable via $cslf inside class methods only (Rule 2 suffix _$):
    $mtd: $name <- "verify_salt_$"() -> bool {
        $ret ($cslf.audit_salt_$ != 0) && ($cslf.$_root_seed_$ != 0);
    }

    $mtd: $name <- "is_valid"() -> bool {
        $ret $cslf.verify_salt_$();   # VALID: internal $cslf call inside owning class
    }
}
```

---

# 4. CLOSED ENGINE REGISTRY, 1-TO-1 UNIQUENESS & `$xxx` LEGACY BAN

## 1. The Strict Uniqueness Law ("They All Represent Unique Ones")
Every symbol inside Vetra's closed Phase-0 dunder registry obeys four invariants:
1. **Closed Registry Check (`E_UNREGISTERED_DUNDER`)**: Only compiler-registered `__xxx__` symbols exist. User-defined `__my_custom__` or unknown names fail compilation immediately—zero fallback or dynamic lookup.
2. **1-to-1 Unique Bijection (`E_DUNDER_DUPLICATE_OR_ALIAS`)**: Every registered `__xxx__` represents **one unique compiler, executor, interpreter, debugger, or `$vmem` target**. Two `__xxx__` variables can **never alias** the same subsystem knob or `$vmem` array, and one `__xxx__` can never be overloaded to serve multiple meanings.
3. **Immutable Cross-Target Isolation**: Mutating `__vmem_tiers__` updates exclusively the unified memory tier array—never compiler pass ordering; mutating `__comp_passes__` updates exclusively compiler pass configuration.
4. **Zero User Re-Declaration**: Even valid names like `__vmem_tiers__` cannot be redeclared with `$var`, shadowed in nested scopes, or re-exported via `$export`.

## 2. Canonical Registered `__xxx__` Compiler, Executor, Interpreter, Debugger & `$vmem` Registry

### A. 128-bit Format Registered Singletons (`L <= 12` inner chars, `<= 16 B` total)

| Registered Dunder (`__xxx__`) | Inner Len | Engine / Subsystem | Unique 1-to-1 Architectural Target |
| :--- | :-: | :--- | :--- |
| **`__comp_opt__`** | `8` | Compiler (`compilation-engine`) | Phase-0 optimization level & inline-budget override register |
| **`__comp_isa__`** | `8` | Compiler (`compilation-engine`) | Target CISC/RISC/SIMD ISA feature-bitmask update (`AVX-512`/`SVE2`/`AMX`) |
| **`__comp_passes__`** | `11` | Compiler (`compilation-engine`) | Active SSA mid-end pass enable/disable bitvector |
| **`__comp_gates__`** | `10` | Compiler (`compilation-engine`) | Phase-0 compile-time `$borrow_checker` / bounds gate ruleset |
| **`__par_dep__`** | `7` | Compiler / Interpreter / Debugger | Phase-0 toggle (`"on"`/`true` default vs `"off"`/`false`) for 2-worker pseudo-parallel-concurrent $\Delta$-offset forward symbol resolution allowing order-independent declarations |
| **`__dep_delta__`** | `9` | Compiler / Interpreter / Debugger | Phase-0 slight lookahead delta $\Delta$ (`"auto"` / `64u` tokens / `2ms`) separating Worker 1 (lead forward indexer) and Worker 2 (trailing resolver/executor/stepper) |
| **`__exec_sched__`** | `10` | Executor (`execution-engine`) | H-T-W-R work-stealing scheduler policy & preemption quantum (`us`) |
| **`__exec_steal__`** | `10` | Executor (`execution-engine`) | Chase-Lev SMT-first / L3-sibling steal batch topology |
| **`__pipeline__`** | `8` | Executor / Ring-0 (`execution-engine`) | **Required, privileged** Ring-0 supervisory waitlist pipeline: PB-FCFE queue, atomic slot commit (`cmpxchg16b`/`ldaxp`), top-half/bottom-half split; engine-owned, no user access (see Section D below) |
| **`__tc_rings__`** | `8` | Executor (`$tc`) | Pre-boot `$traffic_controller` priority ring (`$p0`/`$p1`/`$p2`) slot sizing |
| **`__hw_pu_map__`** | `9` | Executor / Hardware | Active `$pu` processing unit & superscalar `$rob` hardware descriptor array |
| **`__vm_tierup__`** | `9` | Interpreter (`interpreter-engine`) | Tier-1 bytecode -> Tier-2/3 JIT OSR invocation threshold table |
| **`__vm_icache__`** | `9` | Interpreter (`interpreter-engine`) | Bytecode dispatch inline-cache polymorphic width & slot count |
| **`__vm_osr_map__`** | `10` | Interpreter (`interpreter-engine`) | On-Stack Replacement (OSR) safepoint deoptimization state table |
| **`__dbg_ttd__`** | `7` | Debugger (`debug-engine`) | Time-Travel Debugging (TTD) Phase-0 trace ring capacity & stride |
| **`__dbg_dwarf__`** | `9` | Debugger (`debug-engine`) | DWARF/DAP compiler-pass metadata emission & strip policy |
| **`__dbg_watch__`** | `9` | Debugger (`debug-engine`) | Hardware debug-register watchpoint & miscompile bisection mask |
| **`__vmem_tiers__`** | `10` | `$vmem` Unified Memory | Master 6-tier `$vmem` descriptor array (`$tier0_cache`..`$tier5_storage`) |
| **`__vmem_addrs__`** | `10` | `$vmem` Unified Memory | Universal 256-bit addressing mode selector (`compact_64` / `medium_128` / `extended_256`) |
| **`__vmem_slabs__`** | `10` | `$vmem` Unified Memory | Unified page-directory & slab allocator bucket geometry array |
| **`__vmem_numa__`** | `9` | `$vmem` Unified Memory | NUMA host DDR5, HBM3 VRAM & CXL 3.0 far-memory affinity array |
| **`__vmem_dfrag__`** | `10` | `$vmem` Unified Memory | Generational `$dfrag` defragmenter & dynamic page-migrator threshold array |
| **`__stackpointer__`** | `12` | `$vmem` / Exec / VM / Dbg | Asynchronous wait-free stack/arena compaction, VPS-wide singleton `$vmem` coordination, heterogeneous `CPU + GPU + MPU` mesh & elastic tier cursor: flushes finished variables, compacts surviving objects contiguously off the critical path, spills/recalls data across CPU/GPU cache, VRAM, DRAM, CXL, ZRAM & NVMe Storage, spawns/despawns parallel mover clones on exponential bursts, cooperates with `CE`/`DUE` ECC page retirement + parity failover (`E8312`), pre-trims dead gaps for single-slot lossless hypercompressed checkpoints (`O(1)` atomic overwrite in boot-adjacent `$boot_hot_ckpt_zone`, `E8313`/`E8314`), and co-schedules/fails over compute kernels across CPU + GPU + NPU/MPU with zero copy barriers while keeping logical `$vmem` addresses 100% invariant |
| **`__vetragot__`** | `8` | `$vmem` / Sec / Exec / VM | Sealed **Vetra Global Offset Table** linking independent logical `$vmem` array indices across all `.vtra` tasks on a host/VPS to physical RAM/CPU/GPU/MPU/Storage slots—compressing identical/similar values into a single physical `Origin` (`delta = 0`) + compact `±delta` with pre-staged CoW mutation, running asynchronous double-buffered shadow CSPRNG offset rotation (`got_epoch++` EBR flip + rollback fallback) on a zero-syscall `< 1 ns` fast path, **asynchronously spawning/despawning sharded Ring-0 clones (`$got_shard_clone`)**, and guarding Ring-0 tables via **CRC32C + TMR parity against hardware bit-flips** while sealing backend-only AEAD recovery manifests for same-host or cross-hardware resume; hardware-locked (`PROT_NONE` / `PKRU=0`) & **strictly forbidden** to user/runtime reads or mutations (`E0801..E0803`, `E0808`, `E8306`) |
| **`__wube_mode__`** | `9` | Weights & Backprop (`weights-update-and-backpropagation-engine`) | Phase-0 active credit-assignment paradigm (`ckpt_vjp` / `dni_unlock` / `dfa` / `ff_dual`) |
| **`__wube_clip__`** | `9` | Weights & Backprop (`weights-update-and-backpropagation-engine`) | Phase-0 gradient clipping policy (`l2_norm` / `agc` / `value`) & AMP `GradScaler` init scale |
| **`__wube_ckpt__`** | `9` | Weights & Backprop (`weights-update-and-backpropagation-engine`) | Phase-0 selective checkpointing (`sqrt_l` / `selective` / `reversible`) & `$vmem` offload policy |
| **`__wube_dni__`** | `8` | Weights & Backprop (`weights-update-and-backpropagation-engine`) | Phase-0 Synthetic Gradient (`DNI`) critic warmup steps, EMA decay & `UpdateUnlocked` mode |
| **`__wube_ff__`** | `7` | Weights & Backprop (`weights-update-and-backpropagation-engine`) | Phase-0 Forward-Forward (`FF`) goodness threshold $\theta$, dual-pass pairing & L2 strip-norm |
| **`__wube_jit__`** | `8` | Weights & Backprop / JIT | Phase-0 Tier-2/3 JIT pre-compilation & OSR bypass for fused VJP + `@param.chg` kernels |
| **`__nete_io__`** | `7` | Network Engine (`network-engine`) | Phase-0 wait-free `io_uring` SQPOLL / `DPDK` PMD reactor backend & syscall batch threshold |
| **`__nete_slab__`** | `9` | Network Engine (`$vmem`) | Phase-0 2MB HugePage RX/TX mbuf slab ring allocation in `$vmem.$tier2_dram` |
| **`__nete_h2__`** | `7` | Network Engine (`$tier0_cache`) | Phase-0 HTTP/2 & HTTP/3 HPACK/QPACK static+dynamic Huffman table pin |
| **`__nete_tls__`** | `8` | Network Engine (`$tier1_secure_sram`) | Phase-0 kTLS AES-NI offload & `$tier1_secure_sram` session ticket/JA3 vault |
| **`__nete_jit__`** | `8` | Network Engine / JIT | Phase-0 Tier-2/3 JIT HTTP/1.1–3, CSS selector DFA & Scapy BPF dissector compile |
| **`__nete_dom__`** | `8` | Network Engine (`network-engine`) | Phase-0 compact 24-byte Structure-of-Arrays (`SoA`) DOM arena layout |
| **`__dbe_bpool__`** | `9` | Database Engine (`database-engine`) | Phase-0 lock-free `S3FifoBufferPool` HugePage allocation in `$tier2_dram` |
| **`__dbe_wal__`** | `7` | Database Engine (`$tier5_storage`) | Phase-0 NVMe `O_DIRECT` group-commit WAL ring buffer & batch sync window |
| **`__dbe_idx__`** | `7` | Database Engine (`database-engine`) | Phase-0 SIMD B+Tree + `ART` + Ribbon SSTable default index topology |
| **`__dbe_mvcc__`** | `8` | Database Engine (`database-engine`) | Phase-0 wait-free Epoch-Based Reclamation (`EBR`) MVCC snapshot & SSI policy |
| **`__dbe_jit__`** | `7` | Database Engine / JIT | Phase-0 fused 1024-row L1-resident vectorized SQL/Pony AST query JIT compiler |
| **`__dbe_uow__`** | `7` | Database Engine (`database-engine`) | Phase-0 `u64` dirty-bitset ORM slab & Kahn `O(V+E)` topological DML batch flush |
| **`__mk_jobs__`** | `7` | `.vtramk` Build (`vetra-makefile-and-build-system`) | Phase-0 `$worker_pool` build lane parallelism executed before `.vtramk` DAG load |
| **`__mk_arch__`** | `7` | `.vtramk` Build (`vetra-makefile-and-build-system`) | Phase-0 default target ISA (`x86_64` / `aarch64` / `riscv64` / `nvptx64` / `spirv64` / `vetra-mpu-v1`) |
| **`__mk_prof__`** | `7` | `.vtramk` Build (`vetra-makefile-and-build-system`) | Phase-0 active build profile (`$dev`, `$release`, `$bootstrap`, `$baremetal`) |
| **`__mk_hash__`** | `7` | `.vtramk` Build (`vetra-makefile-and-build-system`) | Phase-0 content-addressed cache algorithm (`sha256` / `blake3` / `off`) |
| **`__mk_cache__`** | `8` | `.vtramk` Build (`$vmem`) | Phase-0 build cache tier placement (`$vmem.$tier2_dram` / `$tier5_storage`) |
| **`__mk_vmem__`** | `7` | `.vtramk` Build (`$vmem`) | Phase-0 `$vmem` page reservation for parallel `.vtramk` build workers |
| **`__mk_ecc__`** | `6` | `.vtramk` Build (`vetra-makefile-and-build-system`) | Phase-0 ECC/CRC32C verification on cached `.vtramk` build artifacts |
| **`__mk_strict__`** | `9` | `.vtramk` Build (`vetra-makefile-and-build-system`) | Phase-0 hermetic env, zero-warning & automatic `vetra check` pre-gate |

### B. 256-bit Format Registered Singletons (`L <= 28` inner chars, `<= 32 B` total)

| Registered Dunder (`__xxx__`) | Inner Len | Engine / Subsystem | Unique 1-to-1 Architectural Target |
| :--- | :-: | :--- | :--- |
| **`__comp_pass_schedule__`** | `18` | Compiler | Full ordered Phase-1..3 SSA/MIR optimization pass pipeline vector |
| **`__comp_ir_lowering_flags__`** | `22` | Compiler | Granular AST-to-SSA-IR vectorization, modulo pipelining & tail-call flags |
| **`__vmem_addr_partition_map__`** | `23` | `$vmem` | Exact bit-range split across Bits `[255:0]` Fabric / Node / Arena / Offset partitions |
| **`__addr_trans_table__`** | `16` | `$vmem` / Exec / VM / Dbg | Live Address Translation Table (`invariant_logical_vaddr -> phys_tier + compute_node + coherence_domain + phys_ptr + size + epoch_gen`) enabling barrier-free cross-fetch (`GPU↔CPU RAM`, `CPU↔GPU VRAM`, `MPU↔DRAM/VRAM`) and coherent compaction across all devices |
| **`__addr_ref_table__`** | `14` | `$vmem` / Exec / VM / Dbg | Live Address Reference Table (`ref_slot -> logical_vaddr, owner_scope, compute_affinity, coherence_domain, epoch_gen, valid_bit`) keeping concurrent CPU+GPU+MPU cross-references synchronized lock-step & trapping stale/illegal accesses |
| **`__tc_ring_topology_table__`** | `22` | Executor (`$tc`) | Multi-socket H-T-W-R worker affinity & watermark throttle table |
| **`__wube_preg_slot_map__`** | `18` | Weights & Backprop (`$vmem`) | Pre-partitioned `$vmem` HBM3/DRAM/CXL `$preg` gradient, moment & checkpoint arena map |
| **`__wube_jit_kernel_table__`** | `21` | Weights & Backprop (`interpreter-engine`) | Startup Tier-2/3 JIT-compiled fused VJP backward + `@param.chg` update kernel dispatch table |
| **`__nete_vmem_ring_map__`** | `18` | Network Engine (`$vmem`) | Pre-partitioned NUMA SPSC/MPSC NIC RX/TX descriptor & Cuckoo/SwissTable `$vmem` arena map |
| **`__nete_jit_parser_table__`** | `21` | Network Engine (`interpreter-engine`) | Startup Tier-2/3 JIT HTTP/HPACK/CSS-DFA/Scapy/TextFSM parser dispatch table |
| **`__dbe_vmem_tier_layout__`** | `20` | Database Engine (`$vmem`) | Multi-tier `$tier0_cache`/`$tier2_dram`/`$tier3_cxl`/`$tier4_zram`/`$tier5_storage` DB page placement map |
| **`__dbe_jit_plan_cache__`** | `18` | Database Engine (`interpreter-engine`) | Startup Tier-2/3 JIT prepared SQL, Pony AST, CSR Cypher & BSON filter plan cache |
| **`__mk_default_target__`** | `17` | `.vtramk` Build (`vetra-makefile-and-build-system`) | Phase-0 default `.vtramk` target when `vetra make` is invoked with no target arg |
| **`__mk_shell_sandbox__`** | `16` | `.vtramk` Build (`vetra-makefile-and-build-system`) | Phase-0 hermetic sandbox policy blocking ambient `$PATH`/network during `$mk_rule` |
| **`__mk_artifact_dir__`** | `15` | `.vtramk` Build (`vetra-makefile-and-build-system`) | Phase-0 canonical output directory (`./build`) resolved before `$mk_target` graph |
| **`__mk_phase0_pass_env__`** | `18` | `.vtramk` Build (`vetra-makefile-and-build-system`) | Phase-0 forwarding of `__comp_*__` / `__vmem_*__` compiler flags to `vetrac` |

### C. 512-bit Format Registered Singletons (`L <= 60` inner chars, `<= 64 B` total)

| Registered Dunder (`__xxx__`) | Inner Len | Engine / Subsystem | Unique 1-to-1 Architectural Target |
| :--- | :-: | :--- | :--- |
| **`__comp_target_isa_vector_extension_override__`** | `41` | Compiler | Full multi-target CISC/RISC/PTX vector lane predicate & ABI alignment descriptor |
| **`__vmem_tier5_nvme_direct_io_partition_table__`** | `41` | `$vmem` | Direct NVMe kernel-bypass storage array partition & DMA queue-depth map |
| **`__mk_vmem_build_tier_policy_descriptor__`** | `36` | `.vtramk` Build (`$vmem`) | Phase-0 full `$vmem` Tier 0..5 build-cache, hugepage & NVMe spill policy |
| **`__mk_cross_target_toolchain_matrix_map__`** | `38` | `.vtramk` Build (`vetra-makefile-and-build-system`) | Phase-0 multi-arch (`x86_64` / `aarch64` / `gpu` / `mpu`) cross-compile matrix |

### D. Required Privileged Engine Dunder: `__pipeline__` (Ring-0 Supervisory Waitlist)

`__pipeline__` is the one registered dunder that is **mandatory** rather than optional: every conforming execution engine image MUST instantiate exactly one (the core of the Hyper-Async design; scheduler stability depends on it). A Phase-0 bootstrap that finds the registry entry unbound fails with `E0814` (`E_MISSING_REQUIRED_ENGINE_DUNDER`).

| Property | Specification |
| :--- | :--- |
| Registry class | 128-bit format. Inner text `pipeline` is `8` chars (`<= 12`), total `12 B` of the `16 B` slot. |
| Owner / privilege | **Ring-0, engine-level only.** Created, mutated and drained exclusively by the execution engine/supervisor. User code (any ring-3 module, `$fn`, `$cls`, `$struct`, `$trait`, `$routine*`, `$export`) can never declare, redeclare, alias, read, write, capture or take the address of it. |
| Diagnostics | Inside `$fn`/routine: `E0801`; inside `$cls`/`$obj`: `E0802`; inside `$struct`/`$trait`: `E0803`; second binding or alias: `E0804`; any read/write/use in user expressions or application I/O: `E0808`; in `$export`: `ERR_MOD_501`. It is registered, so `E0805` never applies to it; it is not a legacy Python/C dunder, so `E0807` does not apply. |
| Waitlist | When submitted work exceeds physical decode/issue capacity, instructions are parked in the `__pipeline__` waitlist (never dropped; non-destructive diversion by the token-bucket rate limiter). |
| Discipline | **PB-FCFE** (Priority-Based First-Come-First-Executed) dequeue with Tarjan cycle-detecting DAG dependency tracking. |
| Slot commit | **Atomic** waitlist-slot commit (`cmpxchg16b` on x86-64, `ldaxp`/`stlxp` on aarch64); the commit is one of the few synchronous gates. |
| Top half / bottom half | **Top half** (synchronous, Ring-0, `< 50 ns`): interrupt-vector acknowledgement and atomic slot commit. **Bottom half** (asynchronous via `$intr` / `$intr_cycle`): PB-FCFE dequeue, work stealing, elastic pool scaling and `$spec_predict` staging. |
| Engine-visible interface | Engines (execution, interpreter, debugger, `$vmem`) see only the sealed supervisor interface: `enqueue(slot, priority)`, `commit(slot)`, `dequeue_next()`, `depth()`, `freeze()`. These are engine-internal entry points, not user-callable API. |
| Relation to `$pl` / `$ppl` | `$pl` (microprocessor-style user pipelines) and `$ppl` / `$parampipeline` (differentiable pipelines) are **ring-3 userland** constructs built from `\|>` / `\|\|>` stages. They are unrelated to the silicon CPU/GPU pipeline and are not instances of `__pipeline__`; their stage work reaches the hardware only by being submitted through (and ordered by) the supervisory `__pipeline__`. |

```vetra
# User code can never touch the waitlist directly:
$fn:"bad"() {
    $var: u64 d <- __pipeline__.depth();       # [HARD ERROR E0801 E_DUNDER_IN_FUNCTION]
}

__pipeline__ <- { };                           # [HARD ERROR E0808 E_DUNDER_NORMAL_USAGE_VIOLATION] user module
```

## 3. Strictly Forbidden Python / C-Style Dunders (Always Use `$` Instead)

Legacy dunder variables for program entry, file metadata, or OOP object methods are **NOT valid at all in Vetra** and throw **`E_FORBIDDEN_LEGACY_DUNDER` (`E0807`)**. **Instead, Vetra uses `$` directly (`$main`, `$repr`, `$file`, etc.):**

| Forbidden Legacy Dunder | Status in Vetra | Required `$`-Prefixed Vetra Form |
| :--- | :-: | :--- |
| `__main__` | **INVALID / FORBIDDEN** | **`$main`** (`$main { ... }`) |
| `__name__` | **INVALID / FORBIDDEN** | **`$name`** (`$name` / `$cls: ($name <- "...")`) |
| `__module__` | **INVALID / FORBIDDEN** | **`$module`** |
| `__package__` | **INVALID / FORBIDDEN** | **`$package`** |
| `__file__` / `__FILE__` | **INVALID / FORBIDDEN** | **`$file`** |
| `__line__` / `__LINE__` | **INVALID / FORBIDDEN** | **`$line`** |
| `__version__` | **INVALID / FORBIDDEN** | **`$version`** |
| `__doc__`, `__dict__`, `__all__` | **INVALID / FORBIDDEN** | **`$doc`**, **`$dict`**, **`$all`** (`$export:$all`) |
| `__init__`, `__del__` | **INVALID / FORBIDDEN** | **`$init`**, **`$drop`** |
| `__repr__`, `__str__` | **INVALID / FORBIDDEN** | **`$repr`**, **`$str`** |
| `__call__`, `__len__` | **INVALID / FORBIDDEN** | **`$call`**, **`$len`** |
| `__matmul__`, `__rmatmul__` | **INVALID / FORBIDDEN** | **`@`** or **`$matmul`** (see [`tensor-engine.md`](../engines/tensor-engine.md)) |
| `__mul__`, `__rmul__` | **INVALID / FORBIDDEN** | **`@*`**, **`*`**, or **`$elemul`** |
| `__einsum__` | **INVALID / FORBIDDEN** | **`$einsum`** (parsed via [`regex-parser-engine.md`](../engines/regex-parser-engine.md)) |
| `__diag__`, `__diag_embed__` | **INVALID / FORBIDDEN** | **`$diagconv`** (virtual zero-memory strided diagonal view) |
| `__eig__, __eigvals__` | **INVALID / FORBIDDEN** | **`$eigval`**, **`$eigvec`** |
| `__vec__, __mat__, __tensor__` | **INVALID / FORBIDDEN** | **`$vec`**, **`$mat`**, **`$tensor`** (native first-class containers; see [`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)) |
| `__poly__` | **INVALID / FORBIDDEN** | **`$poly`** (native polynomial container; see [`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)) |
| `__cross__` | **INVALID / FORBIDDEN** | **`%*`** or **`$cross`** (vector cross product) |
| `__det__, __inv__, __trace__` | **INVALID / FORBIDDEN** | **`$det`**, **`$inv`**, **`$trace`** (linear algebra matrix intrinsics) |
| `__deriv__, __integ__, __roots__` | **INVALID / FORBIDDEN** | **`$deriv`**, **`$integ`**, **`$roots`** (polynomial calculus and root solvers) |

---

# 5. PHASE-0 ENFORCEMENT PIPELINE (`$pl`) & HARD COMPILATION DIAGNOSTICS

## 1. Phase-0 Compiler Verification Pipeline (`$pl`)
```vetra
$pl: ($name <- "dunder_phase0_enforcement_pipeline"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "compiler_phase0_tc";
    $stage: "IF"  <- $nano_routine:"scan_dunder_token_bytes"()        |> $latch[IF_ID];
    $stage: "ID"  <- $nano_routine:"check_simd_width_12_28_60"()      |> $latch[ID_EX];
    $stage: "EX"  <- $micro_routine:"lookup_closed_engine_registry"() |> $latch[EX_MEM];
    $stage: "MEM" <- $micro_routine:"audit_zero_fn_cls_and_anti_du"() |> $latch[MEM_WB];
    $stage: "WB"  <- $micro_routine:"commit_phase0_comp_vmem_arrays"();
}
```

## 2. Hard Compilation Error Matrix

| Error Code | Diagnostic Identifier | Severity | Trigger Condition |
| :--- | :--- | :-: | :--- |
| **`E0801`** | `E_DUNDER_IN_FUNCTION` | **Fatal** | Any `__xxx__` declared, referenced, or captured inside `$fn`, lambda, `$routine`, `$micro_routine`, `$nano_routine`, or `$pico_routine`. |
| **`E0802`** | `E_DUNDER_IN_CLASS` | **Fatal** | Any `__xxx__` placed inside `$cls` or `$obj` (zero class exceptions; use `$_xxx` for non-inheritable, `xxx_$` for internal non-object-callable, or `$_xxx_$` for both). |
| **`E0803`** | `E_DUNDER_IN_STRUCT_OR_TRAIT` | **Fatal** | Any `__xxx__` placed inside `$struct` or `$trait` declarations/fields. |
| **`E0804`** | `E_DUNDER_DUPLICATE_OR_ALIAS` | **Fatal** | Attempt to alias, overload, shadow, or bind two `__xxx__` variables to the same semantic role. |
| **`E0805`** | `E_UNREGISTERED_DUNDER` | **Fatal** | Passing or referencing any `__xxx__` absent from the compiler's closed Phase-0 engine registry. |
| **`E0806`** | `E_DUNDER_LENGTH_EXCEEDED` | **Fatal** | Inner text exceeds `12` chars (128-bit mode), `28` chars (256-bit mode), or `60` chars (512-bit / global hard limit). |
| **`E0807`** | `E_FORBIDDEN_LEGACY_DUNDER` | **Fatal** | Use of banned Python/C dunders (`__main__`, `__name__`, `__file__`, `__repr__`, `__init__`, etc.); compiler suggests `$main`, `$name`, `$file`, `$repr`, `$init`. |
| **`E0808`** | `E_DUNDER_NORMAL_USAGE_VIOLATION` | **Fatal** | Using a valid engine `__xxx__` in normal runtime arithmetic, user expressions, or application I/O instead of Phase-0 compilation/`$vmem` reconfiguration. |
| **`E0809`** | `E_FORBIDDEN_DOLLAR_UNDER_INHERIT` | **Fatal** | Attempting to inherit or include any `$cls` method or attribute starting with **`$_`** (or `$_..._$`) inside `$iht` or child class override. |
| **`E0810`** | `E_FORBIDDEN_UNDER_DOLLAR_OBJECT_CALL` | **Fatal** | Attempting to call, access, or copy any internal `$cls` method or attribute ending with **`_$`** (or `$_..._$`) through a class object (`obj.foo_$`) or copied instance. |
| **`ERR_MOD_501`** | `E_FORBIDDEN_DUNDER_EXPORT` | **Fatal** | Attempt to include any `__xxx__` or `__xxx` symbol inside `$export` (defined in [`imports-and-exports.md`](imports-and-exports.md)). |

---

# 6. PHASE-0 DUNDER & `$_` / `_$` VERIFICATION STATE MACHINE (`$stmac`)

- **Strict Invariant**: Every state below is strictly modeled as an individual `$struct: $state_*`.

```vetra
$struct: $state_p0_dunder_scanned      { $id: 0; $inner_len: uint16; $bit_mode: uint16; }
$struct: $state_p0_width_verified       { $id: 1; $slot_bytes: uint8; $simd_fit_ok: bool; }
$struct: $state_p0_registry_matched     { $id: 2; $engine_id: uint8; $unique_slot_idx: uint16; }
$struct: $state_p0_scope_audited        { $id: 3; $is_phase0_top: bool; $in_fn_or_cls: bool; }
$struct: $state_p0_cls_anti_du_audited  { $id: 4; $inherit_$__blocked: bool; $obj_$_callout_blocked: bool; }
$struct: $state_p0_engine_vmem_applied  { $id: 5; $comp_updated: bool; $vmem_arrays_updated: bool; }
$struct: $state_p0_compile_error_halted { $id: 6; $error_code: uint16; $aborted: bool; }

$stmac: ($name <- "dunder_phase0_registry_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_p0_dunder_scanned;

    $transition: ($from <- &$state_p0_dunder_scanned, $to <- &$state_p0_width_verified, $guard <- (inner_len <= max_for_mode)) {
        $current_state <- &$state_p0_width_verified;
    }
    $transition: ($from <- &$state_p0_dunder_scanned, $to <- &$state_p0_compile_error_halted, $guard <- (inner_len > max_for_mode)) {
        $current_state <- &$state_p0_compile_error_halted;
    }
    $transition: ($from <- &$state_p0_width_verified, $to <- &$state_p0_registry_matched, $guard <- (in_closed_registry == true)) {
        $current_state <- &$state_p0_registry_matched;
    }
    $transition: ($from <- &$state_p0_width_verified, $to <- &$state_p0_compile_error_halted, $guard <- (in_closed_registry == false)) {
        $current_state <- &$state_p0_compile_error_halted;
    }
    $transition: ($from <- &$state_p0_registry_matched, $to <- &$state_p0_scope_audited, $guard <- (in_fn == false && in_cls == false)) {
        $current_state <- &$state_p0_scope_audited;
    }
    $transition: ($from <- &$state_p0_registry_matched, $to <- &$state_p0_compile_error_halted, $guard <- (in_fn == true || in_cls == true)) {
        $current_state <- &$state_p0_compile_error_halted;
    }
    $transition: ($from <- &$state_p0_scope_audited, $to <- &$state_p0_engine_vmem_applied, $guard <- (phase0_mutated_ok == true)) {
        $current_state <- &$state_p0_engine_vmem_applied;
    }
    $transition: ($from <- &$state_p0_cls_anti_du_audited, $to <- &$state_p0_compile_error_halted, $guard <- (inherit_$__attempted == true || obj_callout_$__attempted == true)) {
        $current_state <- &$state_p0_compile_error_halted;
    }
}
```

---

# 7. END-TO-END VALID VS. COMPILER-REJECTED `.vtra` EXAMPLES

## 1. VALID: Top-Level Phase-0 Engine Modifications & Safe `$_` / `_$` Class Privacy
```vetra
# ==============================================================================
# PHASE-0 ENGINE CONTROL BLOCK (Evaluated FIRST by vetrac before compilation)
# ==============================================================================

# 1. Compilation modification / updation (128-bit & 256-bit registered dunders)
__comp_opt__           <- { $level: "O3"; $inline_budget: 256; };
__comp_isa__           <- { $target: "x86_64"; $enable_avx512: true; };
__comp_pass_schedule__ <- [ "sroa", "licm", "modulo_pipeline", "lsra_vec" ];
__par_dep__            <- "on";    # Enable 2-worker pseudo-parallel-concurrent Delta order-independence across compiler/VM/dbg
__dep_delta__          <- 64u;     # Worker 1 leads Worker 2 by Delta = 64 tokens (on-demand full lookahead on forward hit)

# 2. Virtual Unified Memory ($vmem) unified arrays modification
__vmem_addrs__         <- "extended_256";
__vmem_tiers__[$tier1_vram] <- { $capacity: "64 GB"; $coherence: "NVLink5"; };
__vmem_slabs__         <- { $page_bytes: 2097152; $guard_pages: true; $zero_on_free: true; };
__vmem_numa__          <- [ (node: 0, tier: $tier2_dram, weight: 80), (node: 1, tier: $tier3_cxl, weight: 20) ];
__stackpointer__       <- { $compact_on_scope_flush: true; $contiguity_policy: "sliding_zero_gap"; $anti_oom_watermark: 0.85; $anti_cpufull_watermark: 0.85; $anti_gpufull_watermark: 0.85; $elastic_compute_route: "cpu_gpu_auto"; $coexec_units: ["cpu", "gpu", "mpu", "npu"]; $cross_fetch_barrier_free: true; $anti_oom_emergency_tier: $tier5_storage; $keep_vmem_logical_invariant: true; $async_shadow_ring: true; $bg_bw_cap_pct: 15; $anti_thrash_cooldown_us: 250; $catastrophic_fallback_wal: true; $host_vmem_singleton: true; $task_namespace_isolation: true; $clone_scale_mode: "async_exponential"; $clone_spawn_high_wm: 0.75; $clone_despawn_solo_wm: 0.25; $clone_despawn_cooldown_ms: 500; $ecc_mode: "chipkill_crc_parity"; $ecc_scrub_interval_ms: 100; $ecc_retire_ce_threshold: 8; $ckpt_enable: true; $ckpt_interval_ms: 250; $ckpt_single_atomic_overwrite: true; $ckpt_lossless_hypercompress: true; $ckpt_boot_adjacent_hot_zone: true; $ckpt_delete_on_success: true; $ckpt_fault_retention_sec: 86400; $ckpt_auto_reap_expired: true; $catastrophic_shutdown_flush: true; };
__vetragot__           <- { $periodic_rotate: true; $rekey_interval_ms: 50; $csprng_jitter_us: 500; $lock_mpk_ring0: true; $forbid_phys_addr: true; $forbid_user_access: true; $dedup_canonical_origin: true; $delta_encode_similar: true; $delta_threshold_ratio: 0.25; $cow_reanchor_on_write: true; $zero_stw_ebr: true; $hw_fastpath_no_syscall: true; $shadow_cow_prestage: true; $shadow_rollback_on_abort: true; $clone_warm_pool_min: 1; $clone_max_per_host: 64; $clone_scale_mode: "async_exponential"; $clone_despawn_cooldown_ms: 500; $tmr_control_tables: true; $ckpt_aead_backend_only: true; $ckpt_portable_isa_neutral: true; };
__addr_trans_table__   <- { $slots: 65536; $epoch_barrier: "ebr_lockfree"; $tlb_sync: true; $batched_ipi_coalesce: true; $track_compute_node: true; $coherence_fabric: "cxl3_nvlink_c2c_uvm"; };
__addr_ref_table__     <- { $slots: 131072; $trap_stale_ref: true; $backpatch_mode: "atomic_lockstep"; $sync_on_compute_offload: true; $allow_cross_device_ref: true; };

# 3. Executor ($tc), Interpreter, Debugger & Weights-Update Phase-0 fabric updates
__tc_rings__           <- { $p0_slots: 4096; $p1_slots: 16384; $p2_slots: 65536; };
__vm_tierup__          <- { $t1_to_t2: 1000; $t2_to_t3_osr: 10000; };
__dbg_ttd__            <- { $enable_reverse_step: true; $trace_ring_mb: 512; };
__wube_mode__          <- { $paradigm: "ckpt_vjp"; $locking: "LockedSequential"; };
__wube_clip__          <- { $policy: "agc"; $lambda: 0.01; $init_scale: 65536.0; };
__wube_ckpt__          <- { $strategy: "selective"; $sqrt_segments: true; $offload_tier: $tier2_dram; };
__wube_jit__           <- { $precompile_step0: true; $tier: 3; $osr_bypass: true; };
__wube_preg_slot_map__ <- [ ($slot: "grad", $tier: $tier1_vram), ($slot: "adam_m_v", $tier: $tier2_dram) ];
__wube_jit_kernel_table__ <- [ "fused_rms_vjp", "fused_swiglu_vjp", "fused_adamw_param_chg" ];

# Normal application entry uses `$` (`$main`, `$file`), NEVER `__main__` or `__file__`
$main {
    log("Compiled and running from file:", $file);
}
```

## 2. REJECTED: Hard Compilation Errors Caught in Phase-0 & Front-End Audits
```vetra
# [HARD ERROR E0805 E_UNREGISTERED_DUNDER] Not inside compiler registry:
__my_custom_hook__ <- true;

# [HARD ERROR E0806 E_DUNDER_LENGTH_EXCEEDED] >12 inner chars under 128-bit mode (or >60 always):
__this_identifier_is_definitely_far_too_long_for_any_512_bit_register_slot__ <- 1;

# [HARD ERROR E0807 E_FORBIDDEN_LEGACY_DUNDER] Python/C dunders banned; MUST use `$` instead:
# Use `$name`, `$main`, `$file`, `$init`, `$repr`, `$drop` — NEVER `__name__`/`__main__`/`__init__`:
# if (__name__ == __main__) { }   <-- FATAL ERROR E0807

$fn:"bad_function"() {
    # [HARD ERROR E0801 E_DUNDER_IN_FUNCTION] Zero exceptions inside functions:
    __vmem_tiers__[$tier0_cache] <- { $flush: true; };
}

$cls:$name <- "ChildInvalid" inherits "SecureLedgerAccount" {
    if $chcls {
        # [HARD ERROR E0809 E_FORBIDDEN_DOLLAR_UNDER_INHERIT] Cannot inherit `$_*` member:
        $iht:$attr { $_epoch_key; $_root_seed_$; };
    }
}

$main {
    $var: SecureLedgerAccount acc <- SecureLedgerAccount(500);
    # [HARD ERROR E0810 E_FORBIDDEN_UNDER_DOLLAR_OBJECT_CALL] Cannot call/read `*_$`:
    $var: bool leaked <- acc.verify_salt_$();
}
```


---

# 8. SUPPLEMENTAL REFERENCE: CROSS-LANGUAGE COMPARISON, EDGE CASES & TESTING

## 1. Cross-Language Special Identifier & Dunder Comparison

| Concept | Vetra | C (C23) | C++ (C++20/23) | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Entry point | `$main { ... }` | `int main(...)` | `int main(...)` | `if __name__ == "__main__":` | `fn main()` | `public static void main` |
| Source file / line | `$file`, `$line` | `__FILE__`, `__LINE__` | `std::source_location` / `__FILE__` | `__file__`, `inspect` | `file!()`, `line!()` | `StackWalker` / stack trace |
| Constructor / destructor | `$init`, `$drop` | manual | `T()`, `~T()` | `__init__`, `__del__` | `new()`, `Drop::drop` | `T()`, `AutoCloseable` |
| Class private / non-inheritable | `$_member`, `member_$`, `$_member_$` | `static` (file) | `private:` | `_x`, `__x` (name-mangled) | private by default (`pub`) | `private` |
| Reserved `__xxx__` scope | Phase-0 engine-only (closed registry) | Reserved to implementation (UB if user-defined) | Reserved to implementation (UB) | User-extensible protocol dunders | None | None |
| Raw identifier escape | `r#ident` (strips `r#` at FFI/ABI) | None | None | None | `r#ident` | None |

### Phase-0 `__xxx__` Precedence Across Package & Modules (`DUND-MOD-001` / `GAP-CONV-07`)

1. **Package-Root-Only Global Singletons**:
   - Process-wide memory, security, and runtime fabric dunders — `__vmem_*__`, `__stackpointer__`, `__vetragot__`, `__addr_trans_table__`, `__addr_ref_table__`, `__tc_rings__`, `__vm_tierup__`, `__dbg_ttd__`, and `__wube_*__` — are **only permitted in the package root entry file** (`src/main.vtra` or `src/lib.vtra`).
   - Declaring or mutating any global singleton dunder in a non-root submodule raises a Phase-0 compile error (`E0804` `E_DUNDER_DUPLICATE_OR_ALIAS`).
2. **Module-Local Compiler Directives**:
   - Translation-unit optimization dunders (`__comp_opt__`, `__comp_isa__`, `__comp_pass_schedule__`, `__par_dep__`, `__dep_delta__`) MAY be declared in any `.vtra` module and apply **strictly to that module**, overriding the package-root default without affecting sibling or dependent modules.
3. **Same-Scope Duplicate Ban**: Declaring the same `__xxx__` token more than once in the same file/scope raises `E0804`.

### Raw Identifier Syntax (`r#ident`) (`DUND-RAW-002` / `GAP-CONV-07`)

1. **Purpose & Lexing**: `r#<ident>` escapes a Vetra keyword (e.g., `r#type`, `r#match`, `r#in`, `r#async`) so it can be used as a `$struct` field name, `$fn` parameter, or `$extern: "C"` FFI symbol. The `r#` prefix is stripped in ABI symbol names and serialization keys (`r#type` -> `"type"`).
2. **Forbidden Forms**:
   - `r#self`, `r#Self`, `r#super`, and `r#_` are rejected by the lexer (`E0001`–`E0999`).
   - `r#` cannot prefix `$`-sigils (`r#$fn`) or bypass dunder bans (`r#__init__` still triggers `E0805`/`E0807`).

```vetra
# File: src/net/fast_path.vtra (module-local __comp_opt__ is valid; __vmem_tiers__ here would raise E0804)
__comp_opt__ <- { $level: "O3"; $inline_budget: 512; };

$struct: CEventHeader {
    $field: r#type: uint16;      # Escapes keyword `type`; C ABI field name is `type`
    $field: r#match: uint32;     # Escapes keyword `match`
}

$fn: "classify"(hdr: &CEventHeader) -> uint16 {
    $ret hdr.r#type;
}
```

## 2. Edge Cases & Registry Rules
1. **Strict Lowercase ASCII**: Registered `__xxx__` tokens match `^__[a-z][a-z0-9_]*__$`. Uppercase letters, hyphens, or non-ASCII characters fail Phase-0 scanning (`E0805`).
2. **Exact Byte-Width Checking**: Length is measured in UTF-8 bytes excluding the 4 wrapper underscores (`__` + `__`), checked *before* registry lookup so oversized tokens fail with `E0806` in $O(1)$ SIMD register width.
3. **Triple-Underscore Rejection**: `___foo___` is not a valid Tier-6 dunder and is rejected by the lexer.
4. **Anti-Dunder Composition**: On `$cls`, `$_foo` blocks inheritance (`E0809`), `foo_$` blocks external object access and copying (`E0810`), and `$_foo_$` enforces both without ever forming `__foo__`.

## 3. Performance, Platform & Testing Guidance
- **SIMD Registry Lookup**: Because `L <= 12`, `28`, or `60`, each registered dunder fits in a single `XMM` (16B), `YMM` (32B), or `ZMM` (64B) register, enabling branchless single-instruction equality checks during Phase-0 scanning on `x86_64` and `NEON`/`SVE` on `aarch64`.
- **Testing**: Golden-test every error code `E0801`–`E0810` and `ERR_MOD_501` with `vetra check --strict-phase0 --json`, including boundary lengths `12` vs `13`, `28` vs `29`, and `60` vs `61`.

## 4. Cross-Links
- `.vtramk` Phase-0 `__mk_*__` dunders: [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md)
- Diagnostic catalog: [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md)
- Class visibility rules (`$_` / `_$`): [`struct,classes-and-functions.md`](struct,classes-and-functions.md)
