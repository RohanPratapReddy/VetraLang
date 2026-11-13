# UNIVERSAL SOFTWARE-BASED FAULT ISOLATION (SFI) & WASM SPECIFICATION: `$lib::virt::wasm`

## Table of Contents

1. Architectural Overview & SFI Memory Sandbox
2. Core Struct Definitions
3. Wasm SFI Execution State Machine
4. Wasm Sandboxing Classes & Implementations
5. Formal Public Export Taxonomy
6. Deterministic Gas-Metered Wasm SFI Execution Examples
7. Typed Error Model & Edge Cases
8. Thread-Safety, Ownership, Execution Class & Complexity Summary
9. Equivalent Features in Other Languages / Systems
10. Performance & Platform Notes
11. Testing & Benchmark Guidance
12. Addendum: Module `$export` Surface

---

## 1. Architectural Overview & SFI Memory Sandbox
The `$lib::virt::wasm` non-standard package library implements Software-Based Fault Isolation (SFI) and WebAssembly execution sandboxing: decode + validate + compile (interpreter, baseline, optimizing/AOT) + instantiate + invoke WebAssembly modules (core spec 2.0 feature set; selected 3.0 proposals) with a WASI host. It provides memory safety without traditional virtual machine hardware overhead by allocating isolated 4 GiB 32-bit linear memory segments surrounded by unmapped virtual guard pages (`PROT_NONE`). It enforces deterministic gas cycle accounting to prevent denial-of-service, structured control-flow (Wasm's structured control flow and typed validation defeat ROP and arbitrary jumps by construction), and isolated WASI (WebAssembly System Interface) capability environments.

- **NOTE (execution model)**: Vetra is Hyper-Async. Compilation (`WasmModule.compile`), instantiation (`WasmSandbox.instantiate`, which may run the start function and initialize data/element segments), guest invocation (`invoke_export`) and every WASI call that touches files, sockets, clocks with sleeps (`poll_oneoff`) or stdio are **`ASYNC`** and return `$handle[Result[T, VirtWasmError]]`, completing via `$intr` / `$intr_cycle`. A guest runs on a Vetra `$routine` pinned to an OS thread for the duration of its time slice and **yields cooperatively** to the scheduler every `async_yield_interval` fuel units (so one guest cannot starve its neighbours even with a very large budget), and `epoch` ticks (an `$intr_cycle`-driven counter) can interrupt it at loop back-edges and function entries. Pure operations (validation, fuel arithmetic, memory size queries, struct decoding, canonical-ABI lifting of already-copied values) are **`COMPUTE`**. The `SYNC-GATE`s that this library depends on are engine/OS-owned: the **TLB/page-table commit** performed when `memory.grow` re-protects pages (`mprotect`/`VirtualProtect`; grow is `COMPUTE` from the guest's point of view but crosses this gate), the **capability trap** when a WASI import is called without the corresponding capability (`ERR_VIRT_WASM_WASI_CAPABILITY_DENIED` is its library-level report), and the **constant-time zeroization** of linear memory when a pooled instance slot is recycled. The library defines no gate of its own.
- **NOTE**: receivers keep the dominant `&self` / `&mut self` spelling (`R2-A3-09`). Wasm values are modelled by the `WasmVal` sum type (§2); host functions are objects implementing the `HostFunc` trait (the closure type is not yet fixed by conventions, `R2-D4-02`/`R2-A3-12`, so no lambda is used).

### SFI Linear Memory & Guard Page Layout
```text
+-------------------------------------------------------------------------+
| Virtual Memory Address Space (Host OS Page Table), one instance slot     |
+-------------------------------------------------------------------------+
| base - pre_guard  : [Pre-guard (PROT_NONE), optional, default 0..2 GiB]  |
| base + 0          : [Linear memory: 64 KiB pages 0..current_pages        |
|                      PROT_READ|PROT_WRITE; reserved up to 4 GiB]         |
| base + 4 GiB      : [Reserved-but-unmapped tail up to maximum_pages]     |
| base + 4 GiB      : [Post-guard (PROT_NONE) 2 GiB: covers static offsets |
|                      up to 2^31 - 1 added to a 32-bit index]             |
+-------------------------------------------------------------------------+
* A wasm32 effective address is u32(index) + u32(static offset), so it may reach 2^33 - 1.
  Reserving 4 GiB + 2 GiB guard and emitting an explicit bounds check only for static offsets
  >= 2 GiB lets every other out-of-bounds access trap in hardware (SIGSEGV/access violation),
  costing zero instructions on the fast path.
```

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::virt::wasm`, package `"lib.virt.wasm"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.virt.wasm" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
- **Cross-links**: process-level sandboxes that host a wasm runtime as one isolation level: [`lib-sys-proc-sandbox-library.md`](../sys/lib-sys-proc-sandbox-library.md), [`lib-virt-sandbox-library.md`](lib-virt-sandbox-library.md); memory tiers and guard-page `$vmem` support: [`lib-virt-memory-library.md`](lib-virt-memory-library.md); WASI file/socket backends: [`std-fs-library.md`](../../std/core/std-fs-library.md), [`std-net-library.md`](../../std/net/std-net-library.md); the ahead-of-time compiler backends that the optimizing tier mirrors: [`compilation-engine.md`](../../engines/compilation-engine.md); containers (OCI wasm shims run through `ContainerOci` + this library): [`lib-virt-container-library.md`](lib-virt-container-library.md); error registry: [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

### 1.1 Supported WebAssembly feature matrix

| Proposal / feature | Status | Notes |
| :--- | :-: | :--- |
| MVP (i32/i64/f32/f64, control flow, memory, tables, globals) | provided | structured control flow validated per spec |
| Sign-extension ops, non-trapping float-to-int, multi-value, bulk memory, reference types (`funcref`, `externref`) | provided | part of core 2.0 |
| Fixed-width SIMD (`v128`) | provided | lowered to SSE4.1/AVX2 (x86-64) or NEON (ARM64); scalar fallback on the interpreter |
| Tail calls | provided | optimizing tier only |
| Exception handling (`try_table`, `throw`) | provided (opt-in) | `EngineConfig.exceptions` |
| Threads & atomics (shared memory, `memory.atomic.wait/notify`) | provided (opt-in) | requires shared memories with a declared max; `memory.atomic.wait` is ASYNC to the host scheduler (parks the routine, not an OS thread) |
| Multi-memory, memory64 (Wasm 3.0) | provided (opt-in) | memory64 reserves no 4 GiB window; bounds checks are explicit (no guard-page trick) |
| GC (struct/array/`i31`), function references | not provided | needs a managed heap; tracked separately |
| Component Model (WIT, canonical ABI) | partial | load/link/call components whose interfaces use primitives, strings, lists, records, variants, options, results; async `stream`/`future` not provided |
| WASI preview1 | provided | see 4.5 |
| WASI preview2 (`wasi:io`, `wasi:clocks`, `wasi:random`, `wasi:filesystem`, `wasi:sockets`, `wasi:cli`, `wasi:http`) | provided over the component model | |
| Relaxed SIMD, stack switching, custom page sizes | not provided | non-deterministic or unfinished |

---

## 2. Core Struct Definitions

```vetra
$package: $lib::virt::wasm;

# Wasm value (core value types + references)
$enum: WasmVal {
    I32(i32),
    I64(i64),
    F32(f32),
    F64(f64),
    V128($buf[u8, 16]),
    FuncRef(Option[u32]),        # index into the instance's function space; None = null
    ExternRef(Option[u64])       # opaque host reference id; None = null
}

$enum: WasmValType : u8 { I32 = 0x7F, I64 = 0x7E, F32 = 0x7D, F64 = 0x7C, V128 = 0x7B, FuncRef = 0x70, ExternRef = 0x6F }   # binary-format type bytes

$struct: FuncSig {
    $list<WasmValType> params;
    $list<WasmValType> results;
}

# Linear memory limits and geometry
$struct: LinearMemoryLimits {
    u32 initial_pages;        # 1 page = 64 KiB (65,536 bytes)
    u32 maximum_pages;        # Maximum allowable pages (e.g. 65,536 for 4 GiB)
    u32 page_size_bytes;      # Fixed at 65536
    u64 guard_size_bytes;     # Post-guard reservation: 2 GiB (2^31) with the 4 GiB static reservation; 0 for explicit-bounds-check memories
    bool shared;              # threads proposal: shared memory (requires maximum_pages)
    bool memory64;            # 64-bit index type (memory64 proposal)
}

# Gas quota configuration for deterministic execution metering
$struct: GasQuotaConfig {
    u64 total_gas_limit;
    u32 gas_per_instruction;       # default 1 per Wasm operator; calls/branches/memory ops may be weighted via the cost table
    u32 gas_per_memory_grow_page;  # default 1_000 per 64 KiB page (linear in pages: memory.grow is the costly op)
    u32 gas_per_host_call;         # default 100 (charged before the host function runs)
    u64 async_yield_interval;      # yield to the scheduler every N gas units; 0 = never (default 10_000_000)
}

# Trap information returned when execution aborts
$struct: TrapInformation {
    u16 trap_code;            # 1=OutOfBoundsMemory, 2=GasExhausted, 3=StackOverflow, 4=DivideByZero, 5=Unreachable, 6=IndirectCallTypeMismatch,
                              # 7=TableOutOfBounds, 8=UninitializedElement, 9=IntegerOverflow, 10=InvalidConversionToInteger, 11=EpochDeadline,
                              # 12=HostTrap, 13=UnalignedAtomic, 14=NullReference
    u32 instruction_offset;   # byte offset in the code section (module-relative)
    u64 linear_fault_address; # faulting effective address for trap_code 1, else 0
    string trap_message;
    $list<string> backtrace;  # "module!function+0xoffset" frames (names from the name section when present)
}

# WASI File Descriptor capability mapping
$struct: WasiFdMapping {
    u32 wasi_fd;
    i32 host_fd;
    bool is_directory;
    u64 rights_base;          # WASI rights bitmask (FD_READ, FD_WRITE, etc.)
    u64 rights_inheriting;
}

# Compiled WebAssembly module descriptor
$struct: WasmModuleDescriptor {
    $buf[u8, 32] module_hash;     # SHA-256 of the binary (cache key for compiled artifacts)
    u32 code_size_bytes;
    LinearMemoryLimits memory_limits;
    u32 imported_functions_count;
    u32 exported_functions_count;
}

# Engine-wide configuration (shared by all modules/sandboxes created from the engine)
$enum: CompilerTier : u8 { Interpreter = 0, Baseline = 1, Optimizing = 2 }

$struct: EngineConfig {
    CompilerTier tier;                  # Interpreter: no JIT, no W^X pages, ~10-30x slower; Baseline: single-pass, fast compile; Optimizing: Cranelift-class AOT/JIT
    bool simd;
    bool threads;
    bool exceptions;
    bool multi_memory;
    bool memory64;
    bool tail_calls;
    bool reference_types;
    bool bulk_memory;
    bool consume_gas;                   # instrument for metering (required for gas limits)
    bool epoch_interruption;
    bool canonicalize_nans;             # deterministic NaN bit patterns (blockchain/consensus workloads)
    bool parallel_compilation;
    u64 memory_reservation_bytes;       # default 4 GiB (+ guard) per memory; 0 = explicit bounds checks
    u64 memory_guard_bytes;             # default 2 GiB
    bool spectre_index_masking;         # addr &= mask after the bounds check to stop speculative OOB loads
    u32 max_wasm_stack_bytes;           # default 512 KiB; overflow -> trap StackOverflow
    bool pooling_allocator;             # pre-reserved instance slots (see 10)
    u32 pooling_max_instances;          # default 1000
}

# Per-store resource limits (wasmtime ResourceLimiter)
$struct: ResourceLimits {
    u64 max_memory_bytes;               # per memory, default 4 GiB
    u64 max_table_elements;             # default 10_000
    u32 max_instances;                  # per store, default 10
    u32 max_memories;
    u32 max_tables;
    u64 max_total_memory_bytes;         # across all memories of the store
    bool trap_on_grow_failure;          # false = memory.grow returns -1 (spec), true = trap
}

# Description of one import / export
$struct: ImportDesc {
    string module_name;
    string field_name;
    string kind;                        # "func" | "table" | "memory" | "global" | "tag"
    Option[FuncSig] sig;
}

$struct: ExportDesc {
    string name;
    string kind;
    Option[FuncSig] sig;
}

# WASI configuration (capabilities granted to a guest)
$struct: WasiPreopen {
    string guest_path;                  # path as the guest sees it ("/data")
    string host_path;                   # canonical host directory
    bool read_only;
    u64 rights_base;
    u64 rights_inheriting;
}

$struct: WasiConfig {
    $list<string> args;
    $dict<string, string> env;
    $list<WasiPreopen> preopens;
    string stdin_source;                # "inherit" | "null" | "buffer"
    string stdout_sink;                 # "inherit" | "null" | "buffer"
    string stderr_sink;
    bool allow_network;                 # false: all sock_*/wasi:sockets calls fail with ERR_VIRT_WASM_WASI_CAPABILITY_DENIED
    $list<string> allowed_hosts;        # "host:port" allowlist for outbound connections when allow_network
    bool deterministic;                 # fixed clocks (monotonic starts at 0, realtime = fixed_unix_ns) and seeded random_get
    u64 fixed_unix_ns;
    u64 random_seed;
    bool inherit_env;
}

$struct: InstanceStats {
    u64 gas_consumed;
    u64 gas_remaining;
    u32 memory_pages;
    u64 host_calls;
    u64 yields;
    u64 peak_stack_bytes;
}
```

---

## 3. Wasm SFI Execution State Machine

Every state in the Wasm SFI execution lifecycle is modeled strictly as an individual `$struct` (`E4001`).

```vetra
$package: $lib::virt::wasm;

$struct: $state_wasm_instantiated {
    $id: 0;
    $name: "WASM_INSTANTIATED";
    $desc: "Module compiled/validated; imports linked; globals, tables and data segments initialized";
    string module_id;
    u64 code_base_ptr;
    u64 instantiation_timestamp;
}

$struct: $state_wasm_memory_bound {
    $id: 1;
    $name: "WASM_MEMORY_BOUND";
    $desc: "Linear memory reserved with guard regions; initial pages committed";
    string module_id;
    u64 linear_memory_base;
    u32 allocated_pages;
    bool guard_pages_active;
}

$struct: $state_wasm_executing {
    $id: 2;
    $name: "WASM_EXECUTING";
    $desc: "Guest running on a pinned routine; fuel and epoch armed";
    string module_id;
    u64 remaining_gas;
    u64 cycle_start;
}

$struct: $state_wasm_gas_exhausted {
    $id: 3;
    $name: "WASM_GAS_EXHAUSTED";
    $desc: "Fuel reached zero; trap raised at the next metering point";
    string module_id;
    u64 total_consumed_gas;
    u64 trap_timestamp;
}

$struct: $state_wasm_bounds_violation_trap {
    $id: 4;
    $name: "WASM_BOUNDS_VIOLATION_TRAP";
    $desc: "Hardware guard-page fault or explicit check mapped to a Wasm trap";
    string module_id;
    u64 fault_offset;
    u16 trap_type;
}

$struct: $state_wasm_host_call_trapped {
    $id: 5;
    $name: "WASM_HOST_CALL";
    $desc: "Guest called an imported host/WASI function; gas charged; guest suspended until it returns or traps";
    string module_id;
    u32 host_import_index;
    u32 gas_charged;
}

$struct: $state_wasm_destroyed {
    $id: 6;
    $name: "WASM_DESTROYED";
    $desc: "Instance dropped; memory zeroized (constant-time) and slot returned to the pool";
    string module_id;
    bool memory_zeroized;
}

$stmac: ($name <- "wasm_sfi_execution_fsm"; $model <- "wasm-sfi") {
    $current_state: &$state_wasm_instantiated;

    $transition: ($from <- &$state_wasm_instantiated, $to <- &$state_wasm_memory_bound, $guard <- (memory_ready == true)) {
        $current_state <- &$state_wasm_memory_bound;
    }
    $transition: ($from <- &$state_wasm_memory_bound, $to <- &$state_wasm_executing, $guard <- (invoke_requested == true)) {
        $current_state <- &$state_wasm_executing;
    }
    $transition: ($from <- &$state_wasm_executing, $to <- &$state_wasm_gas_exhausted, $guard <- (fuel_zero == true || epoch_expired == true)) {
        $current_state <- &$state_wasm_gas_exhausted;
    }
    $transition: ($from <- &$state_wasm_executing, $to <- &$state_wasm_bounds_violation_trap, $guard <- (trap_raised == true)) {
        $current_state <- &$state_wasm_bounds_violation_trap;
    }
    $transition: ($from <- &$state_wasm_executing, $to <- &$state_wasm_memory_bound, $guard <- (export_returned == true)) {
        $current_state <- &$state_wasm_memory_bound;
    }
    $transition: ($from <- &$state_wasm_executing, $to <- &$state_wasm_host_call_trapped, $guard <- (host_import_called == true)) {
        $current_state <- &$state_wasm_host_call_trapped;
    }
    $transition: ($from <- &$state_wasm_host_call_trapped, $to <- &$state_wasm_executing, $guard <- (host_call_returned == true)) {
        $current_state <- &$state_wasm_executing;
    }
    $transition: ($from <- &$state_wasm_host_call_trapped, $to <- &$state_wasm_bounds_violation_trap, $guard <- (host_call_trapped == true)) {
        $current_state <- &$state_wasm_bounds_violation_trap;
    }
    $transition: ($from <- &$state_wasm_gas_exhausted, $to <- &$state_wasm_memory_bound, $guard <- (refueled == true)) {
        $current_state <- &$state_wasm_memory_bound;
    }
    $transition: ($from <- &$state_wasm_gas_exhausted, $to <- &$state_wasm_destroyed, $guard <- (instance_discarded == true)) {
        $current_state <- &$state_wasm_destroyed;
    }
    $transition: ($from <- &$state_wasm_bounds_violation_trap, $to <- &$state_wasm_destroyed, $guard <- (instance_discarded == true)) {
        $current_state <- &$state_wasm_destroyed;
    }
    $transition: ($from <- &$state_wasm_memory_bound, $to <- &$state_wasm_destroyed, $guard <- (instance_discarded == true)) {
        $current_state <- &$state_wasm_destroyed;
    }
}
```

After a trap (other than a gas/epoch trap) the instance is **poisoned**: the Wasm spec leaves the store in a state where the aborted call's effects on memory/globals/tables remain but the call stack is gone, so reusing it is legal but rarely wise; the library therefore only offers `reset()` (re-instantiate from the module, §4) and `$state_wasm_bounds_violation_trap -> destroyed`. A *gas* trap is resumable only through `refuel` between calls (the aborted call cannot be resumed).

---

## 4. Wasm Sandboxing Classes & Implementations

```vetra
$package: $lib::virt::wasm;

# Compiled / validated module (immutable; share between sandboxes)
$class: "WasmModule" {
    $static $fn:"validate"(&$buf[u8] bytes) -> Result[void, VirtWasmError];                                                # COMPUTE: full spec validation (types, stack typing, constant expressions, limits); ERR_VIRT_WASM_INVALID_MAGIC_OR_VERSION, MALFORMED_MODULE, TYPE_CHECK_FAILED
    $static $fn:"compile"(&EngineConfig cfg, &$buf[u8] bytes) -> $handle[Result[WasmModule, VirtWasmError]];               # ASYNC: validate + compile (parallel when enabled); `Optimizing` ~ 5-20 MB/s of wasm, `Baseline` ~ 100+ MB/s
    $static $fn:"deserialize"(&EngineConfig cfg, &$buf[u8] artifact) -> Result[WasmModule, VirtWasmError];                 # COMPUTE: load a precompiled artifact (checked against engine config fingerprint + CRC); untrusted artifacts are rejected (artifacts are code: only load what this host produced)
    $fn:"serialize"(&self) -> Result[$buf[u8], VirtWasmError];                                                              # COMPUTE
    $fn:"imports"(&self) -> $list<ImportDesc>;                                                                              # COMPUTE
    $fn:"exports"(&self) -> $list<ExportDesc>;                                                                              # COMPUTE
    $fn:"descriptor"(&self) -> WasmModuleDescriptor;                                                                        # COMPUTE
}

# Sandboxed Linear Memory Allocator with Hardware Guard Pages
$class: "WasmLinearMemory" {
    $field: u64 base_pointer;
    $field: u32 current_pages;
    $field: u32 max_pages;

    $static $fn:"new"(u32 initial_pages, u32 max_pages) -> WasmLinearMemory {
        # mmap 4 GiB virtual space + 2 GiB guard with PROT_NONE; mprotect the initial pages PROT_READ | PROT_WRITE
        $ret WasmLinearMemory {
            base_pointer: 0x00007F0000000000u64,
            current_pages: initial_pages,
            max_pages: max_pages
        };
    }

    $static $fn:"with_limits"(LinearMemoryLimits lim) -> Result[WasmLinearMemory, VirtWasmError];                           # COMPUTE: reserves address space; ERR_VIRT_WASM_RESOURCE_LIMIT_EXCEEDED when the reservation fails
    $fn:"grow"(&mut self, u32 additional_pages) -> i32 {
        # memory.grow semantics: returns the previous size in pages, or -1 on failure (no trap)
        if ((self.current_pages as u64) + (additional_pages as u64) > (self.max_pages as u64)) {
            $ret -1;                                                       # Out of memory
        }
        $var: i32 old_pages <- self.current_pages as i32;
        self.current_pages <- self.current_pages + additional_pages;
        $ret old_pages;
    }

    $fn:"size_in_bytes"(&self) -> u64 {
        $ret (self.current_pages as u64) * 65536u64;
    }

    $fn:"read"(&self, u64 addr, &mut $buf[u8] out) -> Result[void, VirtWasmError];                                          # COMPUTE: host-side checked read (addr + len <= size); ERR_VIRT_WASM_LINEAR_MEMORY_OUT_OF_BOUNDS
    $fn:"write"(&mut self, u64 addr, &$buf[u8] data) -> Result[void, VirtWasmError];                                        # COMPUTE
    $fn:"read_cstr"(&self, u64 addr, u32 max_len) -> Result[string, VirtWasmError];                                          # COMPUTE: NUL-terminated read bounded by max_len
    $fn:"zeroize"(&mut self) -> void;                                                                                       # SYNC-GATE (constant-time zeroization): wipes committed pages before the slot is reused
}

# Gas Metering Accounting Engine
$class: "GasMeter" {
    $field: u64 gas_remaining;
    $field: u64 gas_consumed;

    $static $fn:"new"(u64 limit) -> GasMeter {
        $ret GasMeter {
            gas_remaining: limit,
            gas_consumed: 0u64
        };
    }

    $fn:"consume_gas"(&mut self, u64 amount) -> bool {
        if (self.gas_remaining < amount) {
            self.gas_consumed <- self.gas_consumed + self.gas_remaining;
            self.gas_remaining <- 0u64;
            $ret false;                                                    # Gas exhausted
        }
        self.gas_remaining <- self.gas_remaining - amount;
        self.gas_consumed <- self.gas_consumed + amount;
        $ret true;
    }

    $fn:"refuel"(&mut self, u64 amount) -> void;                                                                            # COMPUTE: adds fuel (saturating)
    $fn:"remaining"(&self) -> u64;                                                                                          # COMPUTE
}

# WASI host environment: capability table + clocks + random + stdio
$class: "WasiHostEnvironment" {
    $field: $list<WasiFdMapping> fd_table;
    $field: u32 fd_count;

    $static $fn:"new"() -> WasiHostEnvironment {
        $ret WasiHostEnvironment { fd_table: [], fd_count: 0u32 };
    }

    $static $fn:"from_config"(WasiConfig cfg) -> Result[WasiHostEnvironment, VirtWasmError];                                 # COMPUTE: canonicalizes every preopen host_path (realpath) and opens it (O_DIRECTORY|O_PATH); preopened fds start at 3 (0,1,2 are stdio)

    $fn:"preopen_dir"(&mut self, u32 wasi_fd, i32 host_fd) -> bool {
        if (self.fd_count < 32u32) {
            self.fd_table.push(WasiFdMapping(
                wasi_fd: wasi_fd,
                host_fd: host_fd,
                is_directory: true,
                rights_base: 0x00000000000000FFu64,
                rights_inheriting: 0x00000000000000FFu64
            ));
            self.fd_count <- self.fd_count + 1u32;
            $ret true;
        }
        $ret false;
    }

    $fn:"preopen"(&mut self, WasiPreopen p) -> Result[u32, VirtWasmError];                                                  # COMPUTE; returns the guest fd; ERR_VIRT_WASM_RESOURCE_LIMIT_EXCEEDED beyond 1024 descriptors
    $fn:"take_stdout"(&mut self) -> $buf[u8];                                                                                # COMPUTE: drains the in-memory stdout buffer (stdout_sink == "buffer")
    $fn:"exit_code"(&self) -> Option[i32];                                                                                   # COMPUTE: Some(code) after proc_exit
}

# WebAssembly Sandbox Execution Orchestrator
$class: "WasmSandbox" {
    $field: WasmLinearMemory memory;
    $field: GasMeter gas_meter;
    $field: WasiHostEnvironment wasi;
    $field: bool is_running;

    $static $fn:"new"(u64 gas_limit) -> WasmSandbox {
        $ret WasmSandbox {
            memory: WasmLinearMemory.new(16u32, 1024u32),
            gas_meter: GasMeter.new(gas_limit),
            wasi: WasiHostEnvironment.new(),
            is_running: false
        };
    }

    $static $fn:"instantiate"(&WasmModule module, &Linker linker, GasQuotaConfig gas, ResourceLimits lim, WasiConfig wasi) -> $handle[Result[WasmSandbox, VirtWasmError]];   # ASYNC: resolves imports (ERR_VIRT_WASM_IMPORT_UNRESOLVED), allocates memories/tables within limits, applies active data/element segments, runs the start function
    $fn:"invoke_export"(&mut self, string function_name, $list<u64> args) -> u64;                                           # original synchronous-looking form (args as raw u64 slots, 4 max in the original draft); see call
    $fn:"call"(&mut self, string function_name, $list<WasmVal> args) -> $handle[Result[$list<WasmVal>, VirtWasmError]];     # ASYNC: type-checks args against the export signature, runs with fuel/epoch armed, yields every async_yield_interval; ERR_VIRT_WASM_EXPORT_NOT_FOUND, TYPE_CHECK_FAILED, or a trap-derived error (the TrapInformation is in the diagnostic)
    $fn:"fuel_remaining"(&self) -> u64 {
        $ret self.gas_meter.remaining();
    }
    $fn:"refuel"(&mut self, u64 amount) -> void;                                                                            # COMPUTE
    $fn:"set_epoch_deadline"(&mut self, u64 ticks) -> void;                                                                 # COMPUTE: the guest traps (EpochDeadlineExceeded) when the engine epoch passes `ticks` ahead of now
    $fn:"memory"(&self, string name) -> Option[&WasmLinearMemory];                                                          # COMPUTE: exported memory by name
    $fn:"get_global"(&self, string name) -> Option[WasmVal];                                                                 # COMPUTE
    $fn:"set_global"(&mut self, string name, WasmVal v) -> Result[void, VirtWasmError];                                      # COMPUTE: only mutable globals; TYPE_CHECK_FAILED otherwise
    $fn:"stats"(&self) -> InstanceStats;                                                                                    # COMPUTE
    $fn:"reset"(&mut self) -> $handle[Result[void, VirtWasmError]];                                                         # ASYNC: zeroize + re-instantiate from the module (cheap with a pooling allocator: copy-on-write data segments)
    $fn:"destroy"(&mut self) -> $handle[Result[void, VirtWasmError]];                                                       # ASYNC: returns the instance slot to the pool after zeroization
}

# Host function linking
$trait: "HostFunc" {
    $fn:"signature"(&self) -> FuncSig;
    $fn:"call"(&mut self, &mut Caller caller, &$list<WasmVal> args) -> Result[$list<WasmVal>, VirtWasmError];               # runs on the guest's routine; MUST NOT block (use the ASYNC variant below for I/O)
}

$trait: "AsyncHostFunc" {
    $fn:"signature"(&self) -> FuncSig;
    $fn:"call"(&mut self, &mut Caller caller, &$list<WasmVal> args) -> $handle[Result[$list<WasmVal>, VirtWasmError]];     # guest is suspended (state `WASM_HOST_CALL`) until the handle completes; gas for the call is charged up front
}

$class: "Caller" {
    $fn:"memory"(&mut self, string export_name) -> Option[&mut WasmLinearMemory];                                           # COMPUTE: the calling instance's exported memory (for reading pointers/lengths)
    $fn:"fuel"(&self) -> u64;                                                                                                # COMPUTE
    $fn:"consume_fuel"(&mut self, u64 amount) -> Result[void, VirtWasmError];                                                # COMPUTE: charge for expensive host work; FUEL_EXHAUSTED if short
}

$class: "Linker" {
    $static $fn:"new"() -> Linker;                                                                                           # COMPUTE
    $fn:"define_func"(&mut self, string module_name, string field_name, HostFunc f) -> Result[void, VirtWasmError];          # COMPUTE; ERR_VIRT_WASM_IMPORT_UNRESOLVED if a duplicate shadows without `allow_shadowing`
    $fn:"define_async_func"(&mut self, string module_name, string field_name, AsyncHostFunc f) -> Result[void, VirtWasmError];   # COMPUTE
    $fn:"define_wasi_preview1"(&mut self) -> void;                                                                           # COMPUTE: registers the wasi_snapshot_preview1 import set (see 4.5)
    $fn:"define_instance"(&mut self, string module_name, &WasmSandbox instance) -> Result[void, VirtWasmError];              # COMPUTE: expose another instance's exports as imports (module linking)
}
```

### 4.5 WASI preview1 function families and their classes

| Family | Functions | Capability needed | Exec |
| :--- | :--- | :--- | :-: |
| args / environ | `args_sizes_get`, `args_get`, `environ_sizes_get`, `environ_get` | none (values come from `WasiConfig`) | COMPUTE |
| clocks | `clock_res_get`, `clock_time_get` | none; `deterministic` replaces the sources | COMPUTE |
| random | `random_get` | none; `deterministic` seeds a ChaCha20 stream | COMPUTE |
| fd | `fd_read`, `fd_write`, `fd_pread`, `fd_pwrite`, `fd_seek`, `fd_tell`, `fd_sync`, `fd_datasync`, `fd_fdstat_get/set_flags/set_rights`, `fd_filestat_get/set_size/set_times`, `fd_advise`, `fd_allocate`, `fd_close`, `fd_renumber`, `fd_readdir`, `fd_prestat_get`, `fd_prestat_dir_name` | per-fd `rights_base` (`FD_READ`, `FD_WRITE`, `FD_SEEK`, `FD_TELL`, `FD_SYNC`, ...) | ASYNC for file/pipe I/O (`io_uring`), COMPUTE for table-only calls |
| path | `path_open`, `path_create_directory`, `path_remove_directory`, `path_unlink_file`, `path_rename`, `path_symlink`, `path_readlink`, `path_link`, `path_filestat_get/set_times` | directory fd rights (`PATH_OPEN`, `PATH_CREATE_*`, ...); resolution is `RESOLVE_BENEATH` | ASYNC |
| poll | `poll_oneoff` | `FD_READ`/`FD_WRITE` on the polled fds | ASYNC (parks the guest routine; never an OS thread) |
| process | `proc_exit`, `proc_raise`, `sched_yield` | none | `proc_exit` terminates the guest with `ERR_VIRT_WASM_PROC_EXIT` carrying the code in the diagnostic; `sched_yield` = `$yield` |
| sockets (accept/recv/send/shutdown only; no connect in preview1) | `sock_accept`, `sock_recv`, `sock_send`, `sock_shutdown` | preopened listening socket fd + `allow_network` | ASYNC |

Preview2 mapping: `wasi:filesystem/types.descriptor` = `WasiFdMapping` with typed rights; `wasi:io/streams` over `$stream[T]` (`R2-F3-07`); `wasi:sockets/tcp|udp` require `allow_network` and `allowed_hosts`; `wasi:http/outgoing-handler` is implemented on [`std-net-library.md`](../../std/net/std-net-library.md) with the same allowlist; `wasi:clocks`/`wasi:random` follow `deterministic`.

---

## 5. Formal Public Export Taxonomy

```vetra
$package: $lib::virt::wasm;

$export: {
    $struct: {
        FuncSig,
        LinearMemoryLimits,
        GasQuotaConfig,
        TrapInformation,
        WasiFdMapping,
        WasmModuleDescriptor,
        EngineConfig,
        ResourceLimits,
        ImportDesc,
        ExportDesc,
        WasiPreopen,
        WasiConfig,
        InstanceStats,
        $state_wasm_instantiated,
        $state_wasm_memory_bound,
        $state_wasm_executing,
        $state_wasm_gas_exhausted,
        $state_wasm_bounds_violation_trap,
        $state_wasm_host_call_trapped,
        $state_wasm_destroyed
    },
    $enum: {
        WasmVal,
        WasmValType,
        CompilerTier
    },
    $trait: {
        HostFunc,
        AsyncHostFunc
    },
    $stmac: {
        wasm_sfi_execution_fsm
    },
    $class: {
        WasmModule,
        WasmLinearMemory,
        GasMeter,
        WasiHostEnvironment,
        WasmSandbox,
        Caller,
        Linker
    }
}
```

---

## 6. Deterministic Gas-Metered Wasm SFI Execution Examples

### 6.1 Original minimal example
```vetra
at $env:$path::$installed <- "lib.virt.wasm" get {
    "WasmSandbox"
}

$fn:"execute_metered_wasm_plugin"() -> u64 {
    $var: WasmSandbox sandbox <- WasmSandbox.new(500000u64);
    sandbox.wasi.preopen_dir(3u32, 10);
    $ret sandbox.invoke_export("handle_event", [1u64, 2u64, 0u64, 0u64]);
}
```

### 6.2 Untrusted plugin: compile once, instantiate per request with limits, deterministic WASI (ASYNC)
```vetra
at $env:$path::$installed <- "lib.virt.wasm" get {
    "WasmModule", "WasmSandbox", "Linker", "EngineConfig", "CompilerTier", "GasQuotaConfig", "ResourceLimits",
    "WasiConfig", "WasiPreopen", "WasmVal", "VirtWasmError"
}

$async $fn:"run_plugin"(&$buf[u8] wasm_bytes, i32 event_kind, i32 payload_len) -> Result[i32, VirtWasmError] {
    $var: EngineConfig cfg <- EngineConfig(
        tier: CompilerTier::Optimizing, simd: true, threads: false, exceptions: false, multi_memory: false, memory64: false,
        tail_calls: false, reference_types: true, bulk_memory: true, consume_gas: true, epoch_interruption: true,
        canonicalize_nans: true, parallel_compilation: true, memory_reservation_bytes: 4u64 << 30u64,
        memory_guard_bytes: 2u64 << 30u64, spectre_index_masking: true, max_wasm_stack_bytes: 524288u32,
        pooling_allocator: true, pooling_max_instances: 1000u32);
    $var: WasmModule m <- $await WasmModule.compile(&cfg, wasm_bytes)?;           # ASYNC; cache m by descriptor().module_hash

    $var: Linker linker <- Linker.new();
    linker.define_wasi_preview1();

    $var: WasiConfig wasi <- WasiConfig(
        args: ["plugin"], env: {}, preopens: [WasiPreopen(guest_path: "/data", host_path: "/srv/plugin-data/tenant42",
                                                           read_only: true, rights_base: 0x1FFu64, rights_inheriting: 0x1FFu64)],
        stdin_source: "null", stdout_sink: "buffer", stderr_sink: "buffer", allow_network: false, allowed_hosts: [],
        deterministic: true, fixed_unix_ns: 1700000000000000000u64, random_seed: 42u64, inherit_env: false);

    $var: WasmSandbox sbx <- $await WasmSandbox.instantiate(&m, &linker,
        GasQuotaConfig(total_gas_limit: 50000000u64, gas_per_instruction: 1u32, gas_per_memory_grow_page: 1000u32,
                       gas_per_host_call: 100u32, async_yield_interval: 10000000u64),
        ResourceLimits(max_memory_bytes: 256u64 << 20u64, max_table_elements: 10000u64, max_instances: 4u32, max_memories: 1u32,
                       max_tables: 1u32, max_total_memory_bytes: 256u64 << 20u64, trap_on_grow_failure: false), wasi)?;
    sbx.set_epoch_deadline(5u64);                                                  # 5 epoch ticks (e.g. 5 x 10 ms) wall-clock ceiling

    $var: $list<WasmVal> out <- $await sbx.call("handle_event", [WasmVal::I32(event_kind), WasmVal::I32(payload_len)])?;
    $await sbx.destroy()?;
    $match: out[0] {
        WasmVal::I32(v) => $ret Ok(v),
        _ => $ret Err(VirtWasmError::ERR_VIRT_WASM_TYPE_CHECK_FAILED)
    }
}
```

### 6.3 Host function with a bounds-checked pointer argument
```vetra
$class: "LogHost" implements "HostFunc" {
    $fn:"signature"(&self) -> FuncSig { $ret FuncSig(params: [WasmValType::I32, WasmValType::I32], results: []); }

    $fn:"call"(&mut self, &mut Caller caller, &$list<WasmVal> args) -> Result[$list<WasmVal>, VirtWasmError] {
        # (ptr, len) into the guest's linear memory: NEVER trust them
        $var: u64 ptr <- (args[0].as_i32() as u32) as u64;
        $var: u64 len <- (args[1].as_i32() as u32) as u64;
        if (len > 4096u64) { $ret Err(VirtWasmError::ERR_VIRT_WASM_HOST_FUNCTION_TRAP); }
        $var: WasmLinearMemory mem <- caller.memory("memory").ok_or(VirtWasmError::ERR_VIRT_WASM_LINEAR_MEMORY_OUT_OF_BOUNDS)?;
        $var: $buf[u8] bytes <- $buf[u8].zeroed(len as usize);
        mem.read(ptr, &mut bytes)?;                               # checked: ptr + len <= memory size, else OUT_OF_BOUNDS
        caller.consume_fuel(len)?;                                 # charge for the work proportional to the input
        $std::io::println("[guest] {$std::str::from_utf8_lossy(&bytes)}");
        $ret Ok([]);
    }
}
```

> **PENDING CONVENTION (R2-E2-04)**: `$class: "X" implements "Trait"` is reused from that gap (class implements trait); `$buf[u8].zeroed(n)`, `Option.ok_or`, and `WasmVal.as_i32()` follow dominant sibling helper naming (unverified identifiers, follow-up A5). `args[0]` list indexing and `Ok([])` empty-list literals follow `collections-and-data-structures.md`.

---

## 7. Typed Error Model & Edge Cases

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `VirtWasmError` -> `@error_band("E10960..E10979")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10960..E10979")
$enum: VirtWasmError : u16 {
    ERR_VIRT_WASM_INVALID_MAGIC_OR_VERSION     = 10960,   # not "\0asm" + version 1 (was InvalidMagicOrVersion)
    ERR_VIRT_WASM_TYPE_CHECK_FAILED            = 10961,   # validation failure, or argument/global type mismatch at call/set time (was TypeCheckFailed)
    ERR_VIRT_WASM_FUEL_EXHAUSTED               = 10962,   # (was FuelExhausted)
    ERR_VIRT_WASM_EPOCH_DEADLINE_EXCEEDED      = 10963,   # (was EpochDeadlineExceeded)
    ERR_VIRT_WASM_LINEAR_MEMORY_OUT_OF_BOUNDS  = 10964,   # trap: out of bounds memory access (was LinearMemoryOutOfBounds)
    ERR_VIRT_WASM_CALL_STACK_OVERFLOW          = 10965,   # trap: call stack exhausted (was CallStackOverflow)
    ERR_VIRT_WASM_UNREACHABLE_EXECUTED         = 10966,   # trap: unreachable (was UnreachableExecuted)
    ERR_VIRT_WASM_EXPORT_NOT_FOUND             = 10967,   # (was ExportNotFound)
    ERR_VIRT_WASM_WASI_CAPABILITY_DENIED       = 10968,   # WASI call without the required right / network not allowed (was WasiCapabilityDenied)
    ERR_VIRT_WASM_TABLE_ACCESS_FAULT           = 10969,   # trap: indirect call type mismatch, undefined/uninitialized element, table index out of bounds (was TableIndirectCallMismatch; the four spec traps are distinguished by TrapInformation.trap_code 6/7/8)
    ERR_VIRT_WASM_INTEGER_DIVIDE_BY_ZERO       = 10970,   # trap: integer divide by zero (i32/i64 div/rem)
    ERR_VIRT_WASM_INTEGER_OVERFLOW             = 10971,   # trap: integer overflow (INT_MIN / -1) or invalid conversion to integer (NaN/out-of-range float->int, non-saturating)
    ERR_VIRT_WASM_IMPORT_UNRESOLVED            = 10972,   # no definition for an import or the signature does not match
    ERR_VIRT_WASM_RESOURCE_LIMIT_EXCEEDED      = 10973,   # ResourceLimits / pool slots / address-space reservation exhausted
    ERR_VIRT_WASM_MALFORMED_MODULE             = 10974,   # decode error: truncated section, bad LEB128, section order, size limits
    ERR_VIRT_WASM_HOST_FUNCTION_TRAP           = 10975,   # a host function returned an error / refused its arguments
    ERR_VIRT_WASM_UNSUPPORTED_PROPOSAL         = 10976,   # module uses a feature disabled in EngineConfig (e.g. threads, SIMD)
    ERR_VIRT_WASM_COMPILE_FAILED               = 10977,   # backend failure (e.g. code too large, relocation overflow)
    ERR_VIRT_WASM_PROC_EXIT                    = 10978,   # guest called WASI proc_exit; exit code in the diagnostic (not an exceptional failure for the host)
    ERR_VIRT_WASM_INTERNAL                     = 10979
}

$fn:"virt_wasm_error_message"(VirtWasmError err) -> string;
$fn:"virt_wasm_error_is_trap"(VirtWasmError err) -> bool;       # true for codes that correspond to Wasm spec traps / metering traps
$fn:"virt_wasm_trap_info"(VirtWasmError err) -> Option[TrapInformation];   # decoded diagnostic payload, when the error came from a guest trap
```

All 20 codes of the band are used. The original variants were not `ERR_`-prefixed and carried a `u64` payload; they are renamed (the old spellings appear in the comments) and the payload moves to the structured diagnostic (`TrapInformation`).


> **PENDING CONVENTION (R2-H1-04)**: conventions forbid mixing explicit discriminants with payloads (`oop-and-meta-programming.md` §enum rules), so the payload-carrying variants of the original draft keep their data in a structured error diagnostic attached to the returned `Err` (documented here as the "structured diagnostic" (`TrapInformation`)); a normative `$diag` attachment API for error values is not yet defined.

### Key Edge Cases
- **Linear Memory Guard Pages**: 64-bit hosts can reserve 4 GiB + 2 GiB guard virtual address space for Wasm32 memories (`memory.grow` capped at 65,536 pages = 4 GiB), allowing bounds checks to be elided to `SIGSEGV` trap handlers; 32-bit or guardless targets (and `memory64`) must emit explicit `addr + size <= memory_len` checks. The signal handler maps a fault address inside the reservation to `ERR_VIRT_WASM_LINEAR_MEMORY_OUT_OF_BOUNDS` and must verify the faulting PC belongs to JIT code before converting it (a fault in host code is a host bug and aborts).
- **Fuel & Epoch Interruption**: Long-running guest loops trap cleanly via `VirtWasmError::ERR_VIRT_WASM_FUEL_EXHAUSTED` (instruction metering) or `VirtWasmError::ERR_VIRT_WASM_EPOCH_DEADLINE_EXCEEDED` (async epoch tick), without corrupting host state. Metering points are function entries and loop back-edges (so a loop with `N` iterations and `k` operators per iteration costs `~N*k`); straight-line code is charged in basic-block batches, so the gas at the time of the trap can exceed the limit by at most one basic block's cost. Epoch checks cost one load + compare per back-edge (`~1%`), fuel `~5-15%`.
- **WASI Path Traversal**: Preopened directory descriptors (`fd_prestat_get`) must canonicalize relative paths and enforce `O_RESOLVE_BENEATH` / `..` escape checks so guest modules cannot escape their preopen root. Absolute paths and symlinks pointing outside are refused (`ERR_VIRT_WASM_WASI_CAPABILITY_DENIED`, WASI errno `notcapable`).
- **NaN Canonicalization**: Determinism-sensitive plugins (e.g., blockchain / consensus workloads) must canonicalize quiet/signaling NaN bit patterns across x86_64 and ARM64 FPU instructions (`EngineConfig.canonicalize_nans = true`); the Wasm spec allows any NaN payload for results of arithmetic NaNs, which is why `f32.add(NaN, x)` can differ between hosts without canonicalization. Float ops also need `ties-to-even` rounding and no flush-to-zero (the library sets `MXCSR`/`FPCR` explicitly on entry).
- **`memory.grow` semantics**: returns the old page count or `-1` (not a trap) when the limit or `ResourceLimits.max_memory_bytes` would be exceeded; with `trap_on_grow_failure` the failure becomes `ERR_VIRT_WASM_RESOURCE_LIMIT_EXCEEDED`. Growing never moves the base address (the reservation is static), so pointers held by host functions stay valid across grows, but their bounds (`size_in_bytes`) must be re-read.
- **Imports are an attack surface**: every host function is a privilege boundary: it receives guest-controlled integers (never raw host pointers), must validate `ptr + len` against `memory.size`, bound allocations, and charge fuel proportional to the work (otherwise a guest can burn host CPU for free through a cheap-to-call, expensive-to-run import).
- **Compiled artifacts are code**: `deserialize` of an artifact skips validation; accepting one from an untrusted source is equivalent to running native code from that source. Artifacts carry an engine-config fingerprint and a MAC when `artifact_key` is configured (the library refuses unsigned artifacts in `$release`).
- **Spectre**: speculative out-of-bounds loads can read neighbouring sandbox memory even when architectural accesses trap; mitigations are index masking (`spectre_index_masking`), not placing mutually distrusting tenants in adjacent slots, and per-tenant processes for the highest assurance.
- **Stack overflow**: the Wasm value stack is separate from the native stack; native stack depth is bounded by `max_wasm_stack_bytes`; recursion hitting it traps with `ERR_VIRT_WASM_CALL_STACK_OVERFLOW` (never a native stack overflow of the host).
- **Threads**: shared memories require atomics support in the optimizing tier; `memory.atomic.wait32/64` on the main (non-worker) thread of a sandbox is rejected unless `allow_wait_on_main_thread`, to avoid deadlocking a cooperative scheduler.

---

## 8. Thread-Safety, Ownership, Execution Class & Complexity Summary

| Component | Thread-Safety | Ownership / Lifetime | Time Complexity | Exec |
| :--- | :--- | :--- | :--- | :-: |
| `WasmModule` | Immutable & `Send + Sync` after AOT/JIT compilation | Owns compiled machine code & read-only data | $O(N)$ compile for $N$ bytecode bytes; `validate` $O(N)$ | COMPUTE; `compile` ASYNC |
| `WasmSandbox` (Instance) | Single-threaded execution per instance (use instance pooling for concurrency) | Owns linear memory, globals, tables, fuel counter | $O(1)$ per export call setup; instantiate $O(\text{data segment bytes})$ | ASYNC |
| `WasiHostEnvironment` (a.k.a. WASI context) | Internal FD table lock if shared; usually 1-to-1 with `WasmSandbox` | Owns preopened directory FDs & env vars | $O(1)$ FD lookup | ASYNC for I/O |
| `GasMeter` (fuel meter) | Atomic or thread-local decrement per basic block | Owned by `WasmSandbox` | $O(1)$ per loop/branch backedge | COMPUTE |
| `WasmLinearMemory` | Concurrent access only for shared memories (atomics); non-shared is owned by one instance | Owns the address-space reservation | $O(1)$ access; `grow` is `mprotect` of the delta | COMPUTE (`zeroize` SYNC-GATE) |
| `Linker` | Mutable during setup, then immutable/shared | Owns host function objects | $O(I)$ for `I` imports at instantiate | COMPUTE |

(Upstream names in other runtimes: `LinearMemory` = `WasmLinearMemory`, `FuelMeter` = `GasMeter`, `WasiContext` = `WasiHostEnvironment`; the original draft's tables used these aliases.)

---

## 9. Equivalent Features in Other Languages / Systems

| Concept | Vetra (`lib::virt::wasm`) | C | C++ | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Wasm runtime | `WasmSandbox`, `WasmModule` | `wasmtime-c-api` / `wasm3` / `wasm-c-api` / WAMR | `wasmtime-cpp` / `WAVM` | `wasmtime-py` / `wasmer-python` | `wasmtime` / `wasmer` / `wasmi` | `chicory` / `wasmtime-java` / GraalWasm |
| Engine config / tiers | `EngineConfig`, `CompilerTier` | `wasm_config_t` | `wasmtime::Config` | `wasmtime.Config` | `wasmtime::Config` (`strategy`, `cranelift_opt_level`), wasmer `Singlepass/Cranelift/LLVM` | Chicory interpreter / AOT |
| Fuel metering | `GasMeter`, `GasQuotaConfig` | `wasmtime_store_set_fuel` | `Config::consume_fuel` | `Store.set_fuel` | `Store::set_fuel`, wasmer `metering` middleware | Runtime-specific |
| Epoch interruption | `set_epoch_deadline` | `wasmtime_store_epoch_deadline_*` | `Store::set_epoch_deadline` | `Store.set_epoch_deadline` | `Store::set_epoch_deadline`, `Engine::increment_epoch` | none |
| Resource limits | `ResourceLimits` | `wasmtime_store_limiter` | `ResourceLimiter` | `Store.set_limits` | `StoreLimitsBuilder` | none |
| Pooling allocator | `EngineConfig.pooling_allocator` | `wasmtime_pooling_allocation_config_*` | `PoolingAllocationConfig` | none | `PoolingAllocationConfig` | none |
| WASI preopens | `WasiConfig.preopens` | `wasi_config_preopen_dir` | `WasiCtxBuilder` | `WasiConfig.preopen_dir` | `wasmtime_wasi::WasiCtxBuilder::preopened_dir` | `chicory-wasi` |
| Host functions | `HostFunc`, `Linker.define_func` | `wasmtime_linker_define_func` | `Linker::func_wrap` | `Linker.define_func` | `Linker::func_wrap` | `HostFunction` |
| Linear memory | `WasmLinearMemory` | `wasm_memory_t` | `wasmtime::Memory` | `Memory.read/write` | `wasmtime::Memory` | `Memory` buffer |
| Component Model | partial (see 1.1) | `wasmtime_component_*` | `wasmtime::component` | `wasmtime.component` | `wasmtime::component`, `wit-bindgen` | none |
| SFI predecessors | (design basis) | Native Client (NaCl), `lfi`, Lucet | RLBox (Firefox) | none | Lucet (`wasmtime` successor) | none |

Not provided: Wasm GC and typed function references, relaxed SIMD, stack switching, a debugging adapter for DWARF-in-Wasm (the `$std::devtools` debugger covers native frames; Wasm-level stepping uses the name section only), JavaScript embedding (`WebAssembly.*` JS API) and browser engines, and `wasm-opt`-style optimization of *input* modules (outside the runtime).

---

## 10. Performance & Platform Notes
- **AOT vs Interpreter**: Cranelift/LLVM-class optimizing compilation achieves ~1.1x–1.5x native speed on compute kernels, whereas portable bytecode interpreters run ~10x–30x slower but start in microseconds with zero `WX` JIT memory requirement. The `Baseline` tier compiles at `>100 MB/s` and runs at `~2-3x` native.
- **Instance Pooling (`mmap` CoW)**: Pooling pre-allocated 4 GiB virtual-memory slots with copy-on-write data segments cuts per-request cold-start instantiation from ~500 µs to <10 µs for serverless/edge plugins. Slot memory is returned with `madvise(MADV_DONTNEED)` or re-protected; `zeroize` (constant-time) is applied when slots move between tenants. Virtual address space is the limit: `1000 instances x 6 GiB = 6 TB` (fine with 47-bit user address space = 128 TB; not on 32-bit targets, which use explicit-check memories).
- **Spectre Mitigations**: Untrusted multi-tenant Wasm on shared cores should enable index-masking (`addr &= mask`) in addition to guard pages to prevent speculative out-of-bounds loads across adjacent sandboxes.
- **Metering overhead**: fuel metering costs `5-15%` (decrement-and-branch at back-edges and calls, kept in a register); epoch interruption `~1%`; use epochs for wall-clock fairness and fuel for deterministic billing/consensus.
- **Call overhead**: host-to-guest call `~20-50 ns` (trampoline + stack switch); guest-to-host call `~10-30 ns` plus the host function; a WASI `fd_write` of a small buffer `~300 ns` + syscall.
- **SIMD**: `v128` operations map 1:1 to SSE4.1/AVX2 or NEON; the interpreter falls back to scalar loops (`~8-16x` slower per op).
- **Architectures**: x86-64 and ARM64 are tier-1 for the optimizing tier (the JIT backends mirror [`vetra-bootstrap-arch-x86-64.md`](../../vetra/vetra-bootstrap-arch-x86-64.md) / [`vetra-bootstrap-arch-aarch64.md`](../../vetra/vetra-bootstrap-arch-aarch64.md) encodings); RISC-V runs the `Baseline` tier and the interpreter only (see follow-up B4: RISC-V lowering is unspecified). On targets that forbid writable+executable pages (iOS, some consoles, hardened kernels) only `Interpreter` and AOT-precompiled artifacts are available.
- **Platforms**: guard-page memories need virtual-memory control (`mmap`/`mprotect`, `VirtualAlloc`); bare-metal targets without an MMU use explicit bounds checks and no pooling.

---

## 11. Testing & Benchmark Guidance

- Mandatory test matrix: (1) the official WebAssembly spec test suite (`.wast` scripts: `assert_trap`, `assert_invalid`, `assert_malformed`) for the enabled proposals, run against every `CompilerTier`, (2) fuel exhaustion at an exact instruction count (deterministic across tiers and architectures), (3) OOB access traps via guard page and via explicit checks give the same `TrapInformation` (`trap_code`, offset), (4) WASI path-escape attempts (`..`, absolute path, symlink) all denied, (5) NaN canonicalization produces identical bits on x86-64 and ARM64, (6) `memory.grow` boundary (`max_pages`), (7) instance pooling: no data leaks between consecutive tenants (zeroization test with a canary), (8) host function with hostile `(ptr, len)`.

```vetra
$test: "wasm_sandbox_fuel_limit" {
    $var: WasmSandbox sandbox <- WasmSandbox.new(10000u64);
    sandbox.wasi.preopen_dir(3u32, 10);
    assert(sandbox.fuel_remaining() <= 10000u64);
}

$test: "infinite_loop_is_stopped_by_fuel" {
    $var: WasmModule m <- compile_wat_for_test("(module (func (export \"spin\") (loop $l (br $l))))");
    $var: WasmSandbox s <- instantiate_for_test(&m, 100000u64);
    $var: Result[$list<WasmVal>, VirtWasmError] r <- s.call("spin", []).await_blocking_in_test();
    assert(r.unwrap_err() == VirtWasmError::ERR_VIRT_WASM_FUEL_EXHAUSTED);
    assert(s.fuel_remaining() == 0u64);
}

$test: "oob_load_traps_with_fault_address" {
    $var: WasmModule m <- compile_wat_for_test("(module (memory 1) (func (export \"rd\") (param i32) (result i32) (i32.load (local.get 0))))");
    $var: WasmSandbox s <- instantiate_for_test(&m, 1000000u64);
    $var: Result[$list<WasmVal>, VirtWasmError] r <- s.call("rd", [WasmVal::I32(65536)]).await_blocking_in_test();   # one past the single 64 KiB page
    assert(r.unwrap_err() == VirtWasmError::ERR_VIRT_WASM_LINEAR_MEMORY_OUT_OF_BOUNDS);
    assert(virt_wasm_trap_info_last(&s).linear_fault_address == 65536u64);
}

$test: "div_overflow_and_div_zero_are_distinct" {
    $var: WasmModule m <- compile_wat_for_test("(module (func (export \"d\") (param i32 i32) (result i32) (i32.div_s (local.get 0) (local.get 1))))");
    $var: WasmSandbox s <- instantiate_for_test(&m, 1000000u64);
    assert(s.call("d", [WasmVal::I32(1), WasmVal::I32(0)]).await_blocking_in_test().unwrap_err() == VirtWasmError::ERR_VIRT_WASM_INTEGER_DIVIDE_BY_ZERO);
    assert(s.call("d", [WasmVal::I32(-2147483648), WasmVal::I32(-1)]).await_blocking_in_test().unwrap_err() == VirtWasmError::ERR_VIRT_WASM_INTEGER_OVERFLOW);
}

$bench: "wasm_export_invocation"(iterations: 1000, warmup: 50) {
    black_box(sandbox_bench.call("handle_event", [WasmVal::I32(1), WasmVal::I32(0)]).await_blocking_in_test());
}
$bench: "wasm_pooled_instantiate_cold"(iterations: 10000, warmup: 100) {
    black_box(WasmSandbox.instantiate(&module_bench, &linker_bench, gas_bench(), limits_bench(), wasi_bench()).await_blocking_in_test());
}
```

> **PENDING CONVENTION (R2-C3-02)**: `h.await_blocking_in_test()` (test/bench bodies only) is the shared test-only blocking wait on a `$handle[T]`. `compile_wat_for_test`, `instantiate_for_test`, `virt_wasm_trap_info_last`, `gas_bench()` etc. are test-support helpers (text-format `.wat` assembly is test tooling only; the library consumes binary modules).

- Benchmark compile throughput (MB/s) per tier, cold-start instantiation latency (µs) with and without pooling, export-call latency (ns), guest/host call overhead (ns) and a compute kernel suite (fib, matmul, sha256) relative to native.

---

## 12. Addendum: Module `$export` Surface

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { VirtWasmError };
    $fn: { virt_wasm_error_message, virt_wasm_error_is_trap, virt_wasm_trap_info, execute_metered_wasm_plugin }
}
```
