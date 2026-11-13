# END-TO-END IMPORTS, EXPORTS & MODULE SYSTEM SPECIFICATION

- **NOTE**: This specification defines the complete module ingestion architecture, foreign polyglot translational bridging, lazy and dynamic deferred loading, namespace encapsulation, and the exhaustive 22-category export taxonomy (`$export:$all`) of **Vetra**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURAL FOUNDATIONS & RESOLUTION PIPELINE

## 1. Architectural Philosophy & Universal Module Addressing
Vetra adopts a unified, hermetic, zero-cost module resolution and export architecture. Every external symbol—whether originating from the Vetra Standard Library (`$std`), a local project file, an installed package, a remote Git repository, a direct URL archive, or a foreign language ecosystem (such as Python, C/C++, Rust, or Julia)—is addressed via a single, canonical, declarative schema:

```vetra
at $env:$path[::resolution_qualifier] [<- "locator_or_path"] get [symbol_selector] [alias "AliasName"]
```

This universal addressing eliminates ad-hoc import semantics, providing deterministic resolution, compile-time link verification, and zero runtime lookup overhead through statically compiled symbol tables.

## 2. Module Resolution Order (MRO)
When resolving module paths, the compiler traverses a deterministic hierarchy to guarantee reproducible builds and eliminate namespace collisions:

1. **Lexical & Local Scope (`$local`)**: Relative file paths (`./`, `../`) and module-relative files evaluated against the current source directory.
2. **Workspace Member Scope (`$workspace`)**: Packages co-located within the active multi-crate workspace manifest (`registrar.pkg.yml`).
3. **Installed Package Registry (`$installed`)**: External vendor dependencies resolved deterministically via `pkg.lock` and Minimal Version Selection (MVS).
4. **Standard Library Scope (`$default` / `$std::*`)**: The native, zero-overhead standard library embedded with the compiler toolchain.
5. **Polyglot Foreign Runtime Bridge (`$lang`)**: Modules loaded from external runtimes via the translational compilation engine (`$translate: true`).

## 3. Compilation & Link Lifecycle
The module ingestion pipeline executes through four synchronous phases:
1. **Lexical Ingestion & AST Tree Construction**: Resolving target file paths, parsing ASTs, and extracting public export declarations.
2. **Topological Sort & Dependency DAG Analysis**: Constructing a directed acyclic graph (DAG) of all imports. Circular dependencies are detected and halted using Tarjan's strongly connected components algorithm.
3. **Type Checking & Symbol Table Binding**: Validating exported symbol types against consumer expectations at compile time.
4. **Link-Time Optimization (LTO) & Dynamic Trampoline Generation**: Direct call inlining for native modules; generation of lazy JIT trampolines for deferred and polyglot foreign imports.

---

# 2. EXHAUSTIVE IMPORT CONVENTIONS & SYNTAX SPECIFICATIONS

## 1. Language Default Standard Library Ingestion ($default)
The `$default` qualifier addresses the native standard library modules (`$std::*`). The compiler binds directly to precompiled standard library symbols without filesystem scanning.

### a. Single Symbol Ingestion & Aliasing
```vetra
# Direct symbol ingestion from standard library
at $env:$path::$default <- "math" get "sin"

# Aliased symbol ingestion to prevent local naming conflicts
at $env:$path::$default <- "math" get "sin" alias "math_sin"
at $env:$path::$default <- "time" get "Instant" alias "HighResClock"
```

### b. Submodule Path Navigation
Deeply nested standard library packages are traversed using the dot (`.`) separator:
```vetra
# Accessing nested SIMD and crypto submodules
at $env:$path::$default <- "std.simd.f32x16" get "vector_add"
at $env:$path::$default <- "std.crypto.sha256" get "Digest" alias "Sha256Digest"
```

## 2. Installed Package Ingestion ($installed)
The `$installed` qualifier resolves dependencies managed by the package manager and pinned within `pkg.lock`.

### a. Package Symbol Extraction
```vetra
# Importing a specific class or struct from an installed package
at $env:$path::$installed <- "telemetry-matrix" get "TelemetryCollector"

# Importing with an alias
at $env:$path::$installed <- "telemetry-matrix" get "TelemetryCollector" alias "Collector"
```

### b. Feature-Gated Package Ingestion
Dependencies compiled with specific optional feature flags (configured in `registrar.pkg.yml`) are accessed transparently:
```vetra
# Ingesting symbols from package compiled with "nvme_direct" feature flag
at $env:$path::$installed <- "hardware-io" get "NvmeRingBuffer" alias "NvmeRing"
```

## 3. Local & Relative File Path Ingestion
Direct project files and custom libraries are imported using explicit file paths. The `$path` keyword directly consumes relative or absolute path strings.

### a. Relative File Ingestion
```vetra
# Ingesting from a sibling file
at $env:$path <- "./tokenizer.vtra" get "TokenStream"

# Ingesting from a parent directory module
at $env:$path <- "../parser/ast_nodes.vtra" get "AstNode" alias "SyntaxNode"
```

### b. Directory Package / Module Ingestion
When pointing to a directory, the compiler automatically loads the module root (`mod.vtra` or `index.vtra`):
```vetra
at $env:$path <- "../shared/linear_algebra" get "Matrix4x4"
```

## 4. Remote Git & Direct URL Ingestion ($git / $url)
Vetra supports first-class, decentralized remote package ingestion without intermediate registry publication. Remote imports are hermetically validated via cryptographic content hashing.

### a. Git Repository Ingestion ($git)
Modules can be retrieved directly from Git repositories, pinned to tags, branches, or exact commit SHAs:
```vetra
# Pinned to semantic release tag
at $env:$path::$git <- "https://github.com/registrar-lang/network-core.git#v2.4.0" get "QuicStream"

# Pinned to immutable commit hash for hermetic reproducibility
at $env:$path::$git <- "https://github.com/registrar-lang/crypto-primitives.git#7a8f3b2c1d" get "ChaCha20" alias "ChaChaCipher"
```

### b. Direct Archive URL Ingestion ($url)
Direct archive tarballs (`.tar.gz`, `.zip`) are downloaded, verified against a required SHA-256 hash, and extracted into the local compilation cache:
```vetra
at $env:$path::$url <- "https://pkg.registrar.org/drivers/nvme-v1.0.tar.gz" $properties{
    $checksum: "sha256:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855";
    $cache: true
} get "NvmeController"
```

## 5. Destructured Block Ingestion & Multi-Symbol Extraction
Instead of repeating import headers, multiple symbols from the same library can be extracted in a single declarative block, with optional per-symbol aliasing:

```vetra
at $env:$path::$installed <- "std.collections" get {
    "HashMap" alias "FastMap",
    "BinaryTree",
    "RingBuffer" alias "PacketRing",
    "PriorityQueue"
}

at $env:$path <- "./rendering/pipeline.vtra" get {
    "RenderPass",
    "FramebufferDescriptor" alias "FboDesc",
    "execute_raster_pass"
}
```

## 6. Complete Library Ingestion (Wildcard Ingestion & Namespace Aliasing)
To import an entire module or library, the dot (`.`) selector is used. This imports all symbols exported under `$export` in the target file.

### a. Global Unqualified Ingestion
Symbols from the target module are imported directly into the current lexical scope:
```vetra
# Ingests all exported symbols into local scope
at $env:$path::$default <- "std.math" get .
```

### b. Qualified Namespace Ingestion (Aliased Library Ingestion)
To prevent namespace pollution, the entire library can be bound to a unique qualified namespace alias. All internal symbols are then accessed via the dot operator:
```vetra
# Binds the entire library to the "Gfx" namespace
at $env:$path::$installed <- "vulkan_wrapper" get . alias "Gfx"

# Binds standard IO to "Io"
at $env:$path::$default <- "std.io" get . alias "Io"

# Usage of qualified namespace symbols:
$fn:"initialize_engine"() -> void {
    Io.println("Initializing Vulkan Context...");
    Gfx.create_device();
    Gfx.allocate_command_pool();
}
```

---

# 3. POLYGLOT FOREIGN INTEROPERABILITY ($lang:$properties & $translate: true)

Vetra provides a built-in **Translational Engine** (`$translate: true`) that enables zero-boilerplate, zero-copy interop with foreign languages.

## 1. The Translation Property Descriptor Syntax
Foreign imports are declared using the `$lang:$properties` modifier. The descriptor configures the runtime bridge, compiler backend, and caching strategies:

```vetra
at $env:$path::$lang:$properties{
    $lang: "python";
    $run: "import torch; import torchvision.models as models";
    $translate: true;
    $mode: jit_compile;              # native_transpile, jit_compile, ffi_direct, vm_bridge
    $cache: true;                    # enable persistent disk caching
    $opt: 3;                         # optimization level (0, 1, 2, 3, fast)
    $abi: cdecl;                     # calling convention
    $gil: scoped_release             # python GIL management: hold, scoped_release, disable
} <- "torch" get "Tensor" alias "PyTensor"
```

## 2. In-Depth Language Bridges

### a. Python Bridge (PyTorch, NumPy, SciPy)
The compiler embeds or links to `libpython`, intercepts module imports, and generates automatic Python object wrapping:
```vetra
at $env:$path::$lang:$properties{
    $lang: "python";
    $run: "import numpy as np";
    $translate: true
} <- "numpy" get "ndarray" alias "NpArray"

$fn:"process_matrix"(NpArray mat) -> void {
    # Call native Python methods with automatic GIL handling
    mat.reshape([1024, 768]);
}
```

### b. C / C++ Native Header Ingestion
The translational engine parses raw C/C++ header files (`.h`, `.hpp`) via Clang LibTooling, synthesizes ABI bindings, and compiles inline implementations:
```vetra
at $env:$path::$lang:$properties{
    $lang: "c";
    $run: "#include <zlib.h>";
    $translate: true;
    $flags: ["-O3", "-march=native"]
} <- "zlib.h" get "compress" alias "c_compress"

at $env:$path::$lang:$properties{
    $lang: "cpp";
    $run: "#include <opencv2/core.hpp>";
    $translate: true
} <- "opencv2/core.hpp" get "cv::Mat" alias "CvMat"
```

### c. Rust Crate Ingestion
Rust crates are bridged via `extern "C"` ABI synthesis and borrow-checker lifetime synchronization:
```vetra
at $env:$path::$lang:$properties{
    $lang: "rust";
    $run: "use regex::Regex;";
    $translate: true;
    $edition: "2024"
} <- "regex" get "Regex" alias "RustRegex"
```

### d. Julia, Zig & WebAssembly (WASM)
```vetra
# Julia scientific computing bridge
at $env:$path::$lang:$properties{$lang: "julia"; $run: "using DifferentialEquations"; $translate: true} <- "DifferentialEquations" get "solve" alias "jl_solve"

# WebAssembly sandboxed module
at $env:$path::$lang:$properties{$lang: "wasm"; $run: "module.wasm"; $translate: true} <- "crypto.wasm" get "argon2id_hash"
```

## 3. Zero-Copy Tensor & Memory Sharing (DLPack & $vmem)
Data transfer between native arrays (`$arr`), memory buffers (`$buf`), and foreign tensors (PyTorch, NumPy, CuPy) operates with **zero copy** using the standard DLPack representation (`DLManagedTensor`):

```vetra
# Native 4D tensor allocation in Unified Virtual Memory ($vmem)
$arr[f32, [1, 3, 224, 224]]: $input_tensor;

# Passing tensor to PyTorch model with zero memory copy
$fn:"execute_inference"(PyTensor model) -> void {
    # Zero-copy conversion through DLPack pointer passing
    $reg: $dlpack_ptr <- $input_tensor.$to_dlpack();
    $reg: $py_tensor  <- model.from_dlpack($dlpack_ptr);
    model.forward($py_tensor);
}
```

## 4. Persistent Compilation Caching Architecture
To eliminate first-time compilation overhead during subsequent executions, translation artifacts are deterministically cached in `.cache/$translate/{hash}/`:
- **Cache Key**: `SHA-256(Source + Compiler Flags + Target Arch + Language Runtime Version)`.
- **Cached Artifacts**:
  - `bridge.so` / `bridge.dll`: Precompiled dynamic libraries.
  - `bridge.bc`: Optimized LLVM bitcode.
  - `symbols.map`: Precomputed symbol offsets and calling signatures.

---

# 4. ADVANCED MODERN IMPORT PARADIGMS (NEW APPROACHES)

## 1. Lazy & Deferred Module Ingestion ($lazy)
For massive dependencies (e.g. large neural network models, monolithic graphics frameworks, or large database drivers), standard imports incur startup latency. The `$lazy` qualifier defers parsing, translation, and shared-library loading until the first symbol access:

```vetra
# Defer loading until "render_scene" is first invoked
at $env:$path::$lazy <- "monolithic_engine" get "render_scene"

# Qualified lazy namespace ingestion
at $env:$path::$lazy <- "neural_network_backend" get . alias "AiBackend"

$fn:"bootstrap"() -> void {
    # Startup completes in sub-millisecond time.
    # The first call to AiBackend.infer() triggers JIT trampoline resolution.
    AiBackend.infer();
}
```

### Trampoline Resolution Mechanism:
1. Compiler replaces symbol references with a lightweight 8-byte **trampoline pointer stub**.
2. On first function call, the stub executes a runtime fault handler.
3. The fault handler resolves the shared library, maps functions, patches the call site directly with the native address, and transfers execution.
4. All subsequent calls execute at full native machine speed without dispatch overhead.

## 2. Dynamic Runtime Ingestion ($dynamic)
When the module path or symbol name is determined dynamically at runtime (such as in plugin architectures, extensible microservices, or hot-reloading systems), the `$dynamic` operator is utilized:

```vetra
$fn:"load_plugin"(string plugin_path, string entry_symbol) -> void {
    # Dynamic runtime import with runtime type validation
    $reg: $plugin_handle <- $import:$dynamic(
        $path: plugin_path,
        $symbol: entry_symbol,
        $timeout_ms: 5000
    );

    $plugin_handle.execute();
}
```

## 3. Conditional & Platform-Gated Ingestion ($if)
Imports can be gated at compile time based on target hardware architecture, operating system, SIMD capabilities, or active build profiles:

```vetra
$if ($target.arch == "x86_64") {
    at $env:$path::$default <- "std.simd.avx512" get . alias "SimdBackend"
} $elif ($target.arch == "arm64") {
    at $env:$path::$default <- "std.simd.neon" get . alias "SimdBackend"
} $else {
    at $env:$path::$default <- "std.simd.scalar_fallback" get . alias "SimdBackend"
}

$if ($profile.debug == true) {
    at $env:$path::$default <- "std.diagnostics.trace" get "enable_memory_profiler"
}
```

## 4. Lexical Scoping & Namespace Isolation (@namespace)
To prevent symbol shadowing and name collisions in complex codebases, imports can be encapsulated within lexical blocks or dedicated `@namespace` declarations:

```vetra
@namespace: ($name <- "CryptoScope") {
    at $env:$path::$installed <- "crypto-v1" get "Hasher" alias "FastHasher"

    $fn:"compute_hash"(string data) -> string {
        $ret FastHasher.digest(data);
    }
}

# "FastHasher" is completely invisible outside the CryptoScope namespace
```

---

# 5. EXHAUSTIVE EXPORT TAXONOMY & THE $export:$all ENGINE

The export system governs how modules publish their interfaces to other files, packages, and foreign runtimes. 

## 1. Export Principles & Visibility Rules
1. **Explicit Inclusion**: Only entities declared inside or matched by an `$export` directive are visible externally. All other symbols remain private to the module.
2. **Deterministic Hermeticity**: Attempting to import an unexported symbol produces a fatal compile-time error (`E_SYMBOL_NOT_EXPORTED`).
3. **The `$all` Convention**: `$all` is a declarative shorthand to export all symbols declared in the current file. `$all` strictly excludes symbols imported from external modules (preventing accidental transitive namespace pollution).
4. **Conditional Modality**: `$all` can be scoped to specific category subsets (e.g. `$export:$all{$fn, $struct}`).

## 2. The Complete 22-Category Export Taxonomy
Vetra categorizes all exportable constructs into an exhaustive 22-type taxonomy. Every category has strict semantic definition and compiler validation:

```json
{
   "$obj": "All class definitions, meta-classes, and instantiated singleton objects",
   "$fn": "All function declarations, async routines, generators, and method closures",
   "$struct": "All struct data definitions, memory-aligned records, and SIMD packed layouts",
   "$enum": "All enumerations, tagged unions, and algebraic data types",
   "$const": "All immutable constants and compile-time evaluation (comptime) literals",
   "$var": "All variables and constants (superset containing $const and mutable globals)",
   "$list": "All dynamic growable lists and vectorized collections",
   "$tuple": "All fixed-length heterogeneous tuples and anonymous records",
   "$dict": "All associative key-value dictionaries and mapping structures",
   "$set": "All mathematical sets and unique element collections",
   "$arr": "All multidimensional, contiguous, SIMD-aligned numeric arrays",
   "$buf": "All raw hardware memory buffers, ring buffers, and DMA-mapped descriptors",
   "$reg": "All virtual, hardware, and control register abstractions",
   "$stmac": "All state machine declarations and state transition graphs",
   "$ht": "All lock-free and open-addressing hash table structures",
   "$queue": "All concurrent FIFO, LIFO, priority, and ring queues",
   "$tree": "All binary search trees, B-trees, red-black trees, and radix trie containers",
   "$ll": "All singly and doubly linked list structures",
   "$pl": "All pipelined processing graphs and dataflow execution networks",
   "$cl": "All conditional logic containers, predicate sets, and decision trees",
   "$log": "All formal logic blocks, constraint solvers, and rule containers",
   "$sig": "All digital signal processing (DSP), FFT, and stream filter pipelines"
}
```

## 3. Deep Dive into Category Semantics & Concrete Export Examples

### a. Object & Class Exports ($obj)
Exports class definitions, interfaces, traits, and singleton instances:
```vetra
$class: "NetworkSocket" {
    $field: i32 fd;
    $fn: "connect"(string addr) -> bool { $ret true; }
}

$export: {
    $obj: { NetworkSocket }
}
```

### b. Function & Routine Exports ($fn)
Exports pure functions, async tasks, generators, and SIMD routines:
```vetra
$fn: "fast_fourier_transform"(f64[] samples) -> f64[] { ... }
$fn: "async_fetch"(string url) -> Promise<string> { ... }

$export: {
    $fn: { fast_fourier_transform, async_fetch }
}
```

### c. Struct Exports ($struct)
Exports memory-mapped structs, hardware registers, and state structs:
```vetra
$struct: Vector3D {
    f32 x;
    f32 y;
    f32 z;
}

$export: {
    $struct: { Vector3D }
}
```

### d. Enum & Tagged Union Exports ($enum)
Exports strongly-typed enums and algebraic tagged unions:
```vetra
@error_band("E13420..E13439", discr: "external")
$enum: HttpStatus {
    Ok <- 200,
    NotFound <- 404,
    InternalError <- 500
}

$export: {
    $enum: { HttpStatus }
}
```

### e. Constant & Variable Exports ($const / $var)
- `$const`: Immutable constants evaluated at compile time.
- `$var`: Superset containing both `$const` and mutable module globals.
```vetra
$const: f64 PI <- 3.141592653589793;
$const: u32 MAX_CONNECTIONS <- 65535;
$var: i64 g_packet_counter <- 0;

# Exporting only constants:
$export: {
    $const: { PI, MAX_CONNECTIONS }
}

# Exporting both variables and constants:
$export: {
    $var: { PI, MAX_CONNECTIONS, g_packet_counter }
}
```

### f. Collection Exports ($list, $tuple, $dict, $set)
Exports pre-allocated, immutable or shared collection schemas:
```vetra
$list[string]: DEFAULT_CIPHERS <- ["AES256-GCM", "ChaCha20-Poly1305"];
$tuple[i32, string, bool]: SYSTEM_INFO <- (1, "RegistrarNode", true);
$dict[string, i32]: CONFIG_MAP <- {"port": 8080, "threads": 16};
$set[string]: ALLOWED_HOSTS <- {"localhost", "127.0.0.1"};

$export: {
    $list: { DEFAULT_CIPHERS },
    $tuple: { SYSTEM_INFO },
    $dict: { CONFIG_MAP },
    $set: { ALLOWED_HOSTS }
}
```

### g. Hardware Memory & Numeric Exports ($arr, $buf, $reg)
Exports SIMD numeric arrays, raw memory buffers, and register maps:
```vetra
$arr[f32, [4, 4]]: IDENTITY_MATRIX <- [[1.0, 0.0, 0.0, 0.0], [0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 1.0, 0.0], [0.0, 0.0, 0.0, 1.0]];
$buf[u8, 4096]: DMA_RING_BUFFER;
$reg: CR0_CONTROL_REGISTER;

$export: {
    $arr: { IDENTITY_MATRIX },
    $buf: { DMA_RING_BUFFER },
    $reg: { CR0_CONTROL_REGISTER }
}
```

### h. State Machine Exports ($stmac)
Exports complete state machines. In strict compliance with language invariants, **every individual state MUST strictly be defined as an individual `$struct`**:
```vetra
# Definition of individual state structs
$struct: $state_disconnected {
    $id: 0;
    $name: "DISCONNECTED";
}

$struct: $state_connecting {
    $id: 1;
    $name: "CONNECTING";
}

$struct: $state_connected {
    $id: 2;
    $name: "CONNECTED";
}

# State machine declaration
$stmac: ($name <- "network_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_disconnected;

    $transition: ($from <- &$state_disconnected, $to <- &$state_connecting, $guard <- (initiate_connection == true)) {
        $current_state <- &$state_connecting;
    }

    $transition: ($from <- &$state_connecting, $to <- &$state_connected, $guard <- (handshake_complete == true)) {
        $current_state <- &$state_connected;
    }
}

$export: {
    $struct: { $state_disconnected, $state_connecting, $state_connected },
    $stmac: { network_fsm }
}
```

### i. Advanced Container & Logic Exports ($ht, $queue, $tree, $ll, $pl, $cl, $log, $sig)
```vetra
# Advanced data structures
$ht[string, u64]: SymbolTable;
$queue[Packet]: NetworkQueue;
$tree[Node]: SyntaxTree;
$ll[Frame]: UndoHistory;

# Pipelines & Logic
$pl: MatrixPipeline;
$cl: AccessControlRules;
$log: InferenceRules;
$sig: AudioDspPipeline;

$export: {
    $ht: { SymbolTable },
    $queue: { NetworkQueue },
    $tree: { SyntaxTree },
    $ll: { UndoHistory },
    $pl: { MatrixPipeline },
    $cl: { AccessControlRules },
    $log: { InferenceRules },
    $sig: { AudioDspPipeline }
}
```

---

# 6. EXPORT DECLARATION MODALITIES & PATTERNS

## 1. Global Wildcard Export ($export:$all)
Exports every declared symbol across all 22 categories, excluding imported dependencies and private identifiers:
```vetra
# Exports every locally defined entity in the current module
$export:$all
```

## 2. Category-Filtered Wildcard Export ($export:$all{...})
Restricts the wildcard export to a defined subset of categories:
```vetra
# Exports all structs, functions, and state machines, but keeps variables and classes private
$export:$all{$struct, $fn, $stmac}

# Exports only constants and enums
$export:$all{$const, $enum}
```

## 3. Explicit Categorized Block Export
Provides fine-grained, unambiguous control over individual published symbols within each category:
```vetra
$export {
    $obj: {
        TelemetryService,
        MetricsAggregator
    };
    $fn: {
        initialize_subsystem,
        shutdown_subsystem
    };
    $struct: {
        SubsystemConfig,
        TelemetryFrame
    };
    $const: {
        FRAME_VERSION,
        MAX_PAYLOAD_SIZE
    };
    $stmac: {
        subsystem_lifecycle_fsm
    }
}
```

## 4. Export Aliasing & Public Renaming
Symbols can be renamed when exported to present a cleaner public API without modifying internal implementations:
```vetra
$fn: "_internal_radix_sort_impl"(i32[] data) -> i32[] { ... }

$export: {
    $fn: {
        _internal_radix_sort_impl as "radix_sort"
    }
}
```

## 5. Transitive Re-Exports ($reexport & @export)
Modules can aggregate and re-export symbols from upstream libraries, enabling facade patterns and library bundling:
```vetra
# Ingest upstream symbols and immediately re-publish them
at $env:$path::$default <- "std.math.linear_algebra" get "Matrix4x4"
at $env:$path::$installed <- "crypto-core" get "Sha256"

# Re-exporting upstream symbols to downstream consumers
$reexport: {
    Matrix4x4,
    Sha256 as "CryptoHasher"
}
```

---

# 7. VISIBILITY RULES, ENCAPSULATION GUARDS & ERROR ENFORCEMENT

Vetra enforces strict encapsulation through identifier naming conventions.

## 1. The Single Underscore (`_`) Private Convention
- **Rule**: Any symbol whose identifier starts with a single underscore `_` (e.g., `_internal_counter`, `_compute_helper`) is considered module-private.
- **Behavior with `$all`**: `$export:$all` automatically skips all single-underscore symbols.
- **Explicit Export Behavior**: If a developer explicitly names a single-underscore symbol in an `$export` block, the compiler permits the export but emits a **weak warning**:
  `[WARN 401] W_EXPORT_PRIVATE_SYMBOL: Explicit export of private-convention symbol '_compute_helper'. Consider renaming to remove leading underscore.`

## 2. The Double Underscore (`__`) Forbidden Convention
- **Rule**: Identifiers starting with double underscores `__` (e.g., `__reserved_symbol`, `__internal_macro`) are strictly reserved for internal compiler intrinsics and are **strictly forbidden from export**.
- **Behavior with `$all`**: Ignored completely.
- **Explicit Export Behavior**: If a developer explicitly attempts to export any symbol starting with `__`, the compiler halts immediately with a fatal error:
  `[ERROR 501] E_FORBIDDEN_DUNDER_EXPORT: Fatal compilation error: Symbol '__reserved_symbol' uses forbidden double-underscore prefix and cannot be exported.`
- **Compliance Guarantee**: This rule guarantees zero dunder pollution across the public APIs of Vetra. For the complete specification governing Phase-0 engine-only `__xxx__` identifiers (`12`/`28`/`60` inner char width law, closed compiler registry, zero function/class exceptions) and class anti-dunder visibility markers (`$_` / `_$`), see [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).

## 2.1 Class Member `$_` / `_$` Anti-Dunder Visibility & Export Interaction
- Inside `$cls`, non-inheritable members start with **`$_`** (`$_member`, forbidden from `$iht` inheritance, `E0809`) and internal non-object-callable/non-copyable members end with **`_$`** (`member_$`, forbidden on object calls/copies, `E0810`)—combining as **`$_member_$`** rather than `__member__`.
- Both `$export:$all` and explicit `$export` enforce that any internal `__xxx` or Phase-0 engine `__xxx__` symbol halts immediately with **`ERR_MOD_501` (`E_FORBIDDEN_DUNDER_EXPORT`)** or **`E0805`–`E0808`**.

## 3. Comprehensive Compiler Diagnostics Matrix

| Diagnostic Code | Diagnostic Identifier | Severity | Trigger Condition | Compiler Recovery Action |
| :--- | :--- | :--- | :--- | :--- |
| **`E_IMPORT_NOT_FOUND`** | `ERR_MOD_001` | Fatal | Specified module path or URI cannot be resolved. | Abort compilation; emit suggestion for `pkg.lock` update. |
| **`E_SYMBOL_NOT_EXPORTED`** | `ERR_MOD_002` | Fatal | Imported symbol exists in module but is not in `$export`. | Abort compilation; print public exports of target module. |
| **`E_CIRCULAR_DEPENDENCY`**| `ERR_MOD_003` | Fatal | Import cycle detected between two or more modules. | Abort compilation; output cycle dependency trace. |
| **`E_TRANSLATE_FAILED`**   | `ERR_MOD_004` | Fatal | Foreign language compiler/JIT failed to build bindings. | Abort compilation; dump foreign compiler stderr log. |
| **`E_FORBIDDEN_DUNDER`**    | `ERR_MOD_501` | Fatal | Symbol starting with `__` explicitly included in `$export`.| Abort compilation immediately; refuse to emit binary. |
| **`W_EXPORT_PRIVATE`**     | `WARN_MOD_401`| Warning | Symbol starting with `_` explicitly exported. | Emit compilation warning; continue code generation. |
| **`W_UNUSED_IMPORT`**      | `WARN_MOD_402`| Warning | Imported symbol is never referenced in file. | Emit warning; elide symbol from compiled binary. |
| **`W_SHADOWED_IMPORT`**    | `WARN_MOD_403`| Warning | Imported symbol shadows a locally declared identifier. | Emit warning; require explicit alias to resolve ambiguity. |

---

# 8. MODULE LIFECYCLE STATE MACHINE ($stmac)

The end-to-end lifecycle of every module—from resolution, AST parsing, translational compilation, symbol validation, to export linkage—is formally governed by the **Module Ingestion Lifecycle State Machine**.

- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_unresolved {
    $id: 0;
    $name: "MODULE_UNRESOLVED";
    $desc: "Initial state; path and locator URI not yet checked";
}

$struct: $state_path_resolved {
    $id: 1;
    $name: "PATH_RESOLVED";
    $desc: "Module file, package, or remote URL verified and locked";
}

$struct: $state_ast_parsed {
    $id: 2;
    $name: "AST_PARSED";
    $desc: "Abstract syntax tree constructed; import dependencies identified";
}

$struct: $state_translated_compiled {
    $id: 3;
    $name: "TRANSLATED_COMPILED";
    $desc: "Foreign language translation or native compilation completed";
}

$struct: $state_symbols_bound {
    $id: 4;
    $name: "SYMBOLS_BOUND";
    $desc: "Exported symbol table verified and bound to consumer scope";
}

$struct: $state_module_ready {
    $id: 5;
    $name: "MODULE_READY";
    $desc: "Module fully linked, cached, and available for execution";
}

$struct: $state_lifecycle_failed {
    $id: 6;
    $name: "LIFECYCLE_FAILED";
    $desc: "Fatal error encountered during resolution or compilation";
}

# Module Ingestion Lifecycle State Machine Definition
$stmac: ($name <- "module_ingestion_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_unresolved;

    # 1. Unresolved -> Path Resolved
    $transition: ($from <- &$state_unresolved, $to <- &$state_path_resolved, $guard <- (path_verified == true)) {
        $current_state <- &$state_path_resolved;
    }

    # 2. Path Resolved -> AST Parsed
    $transition: ($from <- &$state_path_resolved, $to <- &$state_ast_parsed, $guard <- (syntax_valid == true)) {
        $current_state <- &$state_ast_parsed;
    }

    # 3. AST Parsed -> Translated/Compiled
    $transition: ($from <- &$state_ast_parsed, $to <- &$state_translated_compiled, $guard <- (compilation_success == true)) {
        $current_state <- &$state_translated_compiled;
    }

    # 4. Translated/Compiled -> Symbols Bound
    $transition: ($from <- &$state_translated_compiled, $to <- &$state_symbols_bound, $guard <- (symbol_typecheck_success == true)) {
        $current_state <- &$state_symbols_bound;
    }

    # 5. Symbols Bound -> Module Ready
    $transition: ($from <- &$state_symbols_bound, $to <- &$state_module_ready, $guard <- (link_success == true)) {
        $current_state <- &$state_module_ready;
    }

    # Error Transitions
    $transition: ($from <- &$state_unresolved, $to <- &$state_lifecycle_failed, $guard <- (path_error == true)) {
        $current_state <- &$state_lifecycle_failed;
    }
    $transition: ($from <- &$state_path_resolved, $to <- &$state_lifecycle_failed, $guard <- (syntax_error == true)) {
        $current_state <- &$state_lifecycle_failed;
    }
    $transition: ($from <- &$state_ast_parsed, $to <- &$state_lifecycle_failed, $guard <- (translation_error == true)) {
        $current_state <- &$state_lifecycle_failed;
    }
    $transition: ($from <- &$state_translated_compiled, $to <- &$state_lifecycle_failed, $guard <- (binding_error == true)) {
        $current_state <- &$state_lifecycle_failed;
    }
}
```

---

# 9. INTEGRATION WITH MEMORY SAFETY & DISTRIBUTED PLATFORMS

## 1. Unified Virtual Memory ($vmem) Integration
Imported buffers (`$buf`) and arrays (`$arr`) integrate seamlessly with the 256-bit universal addressing model defined in [`memory-safety.md`](../engines/memory-safety.md):
- When a module exports a `$buf` or `$arr`, the exported reference contains:
  1. Base 256-bit universal virtual address pointer (operating in compact 64-bit mode by default).
  2. Memory tier binding (`$tier0_cache` through `$tier5_storage`).
  3. Linear memory safety bounds and borrow-check lifetime capability tokens.
- Cross-module buffer transfers preserve memory safety invariants: borrow-checker tokens guarantee zero double-free, zero use-after-free, and race-free concurrent reading across module boundaries.

## 2. Distributed & Heterogeneous Node Export
For distributed cluster nodes and microservices, modules export remote procedure and signal pipelines (`$pl`, `$sig`) over RDMA, DPDK, and QUIC transports:
```vetra
at $env:$path::$installed <- "cluster-mesh" get "NodeChannel"

$export: {
    $pl: { RemoteComputePipeline },
    $sig: { TelemetryStreamProcessor }
}
```
All published symbols are serialized into deterministic binary symbol maps, ensuring versioned, binary-compatible remote invocations.

---

# 9. MULTI-SCALE ROUTINE, WORKER POOL & CHANNEL EXPORT TAXONOMY

Within the 22-category `$export` specification, multi-scale concurrency primitives, pipelines, and `$tc` governors publish cleanly under canonical module keys without introducing fragmented export namespaces:

| Language Construct | Canonical `$export` Category | Export Example |
| :--- | :--- | :--- |
| **`$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine`** | **`$fn`** | `$export: { $fn: { "session_orchestrator": true, "decode_hdr": true }; }` |
| **Pipelined DAGs (`$pl`), `$pipelining: serial / parallel`** | **`$pl`** | `$export: { $pl: { "bulk_pkt_superscalar": true }; }` |
| **`$worker_pool`, `$traffic_controller` (`$tc`), `$rob`** | **`$obj`** / **`$struct`** | `$export: { $obj: { "packet_fabric_pool": true, "bulk_fabric_tc": true }; }` |
| **Typed `$chan<T>`, `$deque[work_steal]`, `$chan_ring<T>`** | **`$queue`** | `$export: { $queue: { "ingress_ch": true, "worker_local_dq": true }; }` |

```vetra
$export: {
    $fn: {
        "session_orchestrator": true,   # $routine
        "parse_stream_item": true,      # $micro_routine
        "decode_hdr": true              # $nano_routine
    },
    $pl: {
        "bulk_pkt_superscalar": true    # Parallel ROB-governed $pl
    },
    $queue: {
        "ingress_ch": true,             # $chan[PacketFrame]
        "egress_ch": true
    },
    $obj: {
        "packet_fabric_pool": true,     # $worker_pool
        "bulk_fabric_tc": true          # $tc governor
    }
}
```

---

# 10. `$default` PRELUDE FOR `$std::routines` & `$@` DECORATOR SYMBOL RESOLUTION

The Standard Multi-Scale Routines, Pipelines & Traffic-Controller Library (`std.routines` / `$std::routines`, defined in [`std-routines-library.md`](../std/core/std-routines-library.md)) is embedded directly into Vetra's **`$default`** standard library scope:

- **Explicit Wildcard / Selective Ingestion**:
  ```vetra
  at $env:$path::$default <- "std.routines" get .
  at $env:$path::$default <- "std.routines.pipeline" get "ParallelSuperscalarPipeline" alias "SupPipe"
  ```
- **Implicit `$@` Prelude Resolution**: Any identifier placed after the `$@` Python-style decorator operator (e.g., `$@ TrafficControllerGovernor(...)`, `$@ pl_parallel_superscalar_rob_8w`, `$@ async_routine(...)`) resolves in local scope first and then automatically against `$default` (`$std::routines::*`).
### `$std::decorators` in `$default` Standard Library
- [`std-decorators-library.md`](../std/core/std-decorators-library.md) (`std.decorators` / `$std::decorators`) is also embedded directly inside Vetra's **`$default`** standard library prelude:
  ```vetra
  at $env:$path::$default <- "std.decorators" get .
  at $env:$path::$default <- "std.decorators.builders" get { "dec_from_fn", "dec_from_struct", "dec_from_stmac", "dec_from_pipeline" }
  ```
- Unqualified custom decorator combinators and builders (`$dec`, `dec_from_*`, `dec_compose`, `Retry`, `Timed`, `Memoize`, `AuditTransitions`) resolve automatically in `$@` chains from `$default`.
### `$std::profiler` in `$default` Standard Library
- [`std-profiler-library.md`](../std/core/std-profiler-library.md) (`std.profiler` / `$std::profiler`) is embedded inside Vetra's **`$default`** standard library prelude:
  ```vetra
  at $env:$path::$default <- "std.profiler" get .
  at $env:$path::$default <- "std.profiler.complexity" get { "TimeAndSpaceComplexityEstimator", "estimate_complexity", "extrapolate_cost" }
  ```
- Profiler `$@` decorators (`$@ Profile`, `$@ Bench`, `$@ LeakCheck`, `$@ EstimateComplexity`, `$@ GpuTrace`, `$@ EfficiencyAudit`) resolve automatically from `$default`.
### Core Standard Library Coverage (`std-*-library.md` / `$std::*` / `$std:$file:*` / `$default` — 120 specs)
- All 120 compiler-embedded standard library specifications live in `$default` (`std-advanced-math`, `std-advmath-calculus-limits`, `std-advmath-combinatorics-prob`, `std-advmath-diffeq`, `std-advmath-geometry-fields`, `std-advmath-roots-optimize`, `std-advmath-series-approx`, `std-algo`, `std-backend`, `std-backend-api`, `std-backend-desktop`, `std-backend-fullstack`, `std-backend-orm-auth`, `std-backend-workers`, `std-browser-scraping`, `std-bus`, `std-clib`, `std-collections`, `std-compress`, `std-concepts-and-traits`, `std-concurrency`, `std-control`, `std-crypto`, `std-crypto-dh-ecc`, `std-crypto-hash-kdf`, `std-crypto-math-rng`, `std-crypto-pq-protocols`, `std-crypto-symmetric`, `std-crypto-x509-pki`, `std-crypto-zk-mpc-fhe`, `std-daemon`, `std-dataframe`, `std-db`, `std-db-nosql`, `std-db-orm`, `std-db-sqlalchemy`, `std-decorators`, `std-devtools`, `std-devtools-cli`, `std-devtools-firmware`, `std-devtools-gui`, `std-devtools-sysdev`, `std-devtools-tui`, `std-devtools-webui`, `std-disp`, `std-dl`, `std-dl-data-amp-distributions`, `std-dl-distributed-compiler-deploy`, `std-dl-domains-vision-text-audio`, `std-dl-layers-functional`, `std-dl-optimizers-schedules`, `std-driver`, `std-encoding`, `std-engine`, `std-errors-and-exceptions`, `std-exceptions`, `std-file-archive-bundle`, `std-file-csv-tsv`, `std-file-excel`, `std-file-external-store-formats`, `std-file-json-jsonl`, `std-file-media-formats`, `std-file-parquet-arrow`, `std-file-pdf-docx`, `std-file-sqlite-hdf5-binary`, `std-file-text-markdown`, `std-file-xml-html`, `std-file-yaml-toml-ini`, `std-firmware`, `std-flowchart`, `std-fs`, `std-generics-and-templates`, `std-graph-tree`, `std-graphics`, `std-graphs-algorithms`, `std-hash`, `std-hooks`, `std-http-client`, `std-interrupts`, `std-io`, `std-iterators-and-algorithms`, `std-kernel`, `std-linalg-decompositions-solvers`, `std-linalg-polynomials`, `std-linalg-tensors`, `std-linalg-vectors-matrices`, `std-math`, `std-matrix-tensor`, `std-mem`, `std-memory-ops-and-casting`, `std-memory-resources`, `std-ml`, `std-ml-eval-pipelines-datasets`, `std-ml-linear-svm-neighbors`, `std-ml-preprocessing-features`, `std-ml-trees-ensembles`, `std-ml-unsupervised-manifold`, `std-net`, `std-net-automation`, `std-numerics`, `std-process`, `std-profiler`, `std-quantization-compression`, `std-regex`, `std-routines`, `std-science`, `std-science-electrical-powersystems`, `std-science-electrodynamics`, `std-science-mechanics-kinematics`, `std-science-optics`, `std-science-quantum`, `std-science-thermodynamics`, `std-serialization-and-marshal`, `std-signals`, `std-simd`, `std-ssl-tls`, `std-stl-containers`, `std-streams`, `std-strings-and-format`, `std-sync`, `std-time`, `std-transforms`, `std-trees-containers`, `std-utilities`), including the native [Tensor Engine](../engines/tensor-engine.md) (`tensor-engine.md` with prelude operators `@`, `@*`, `@@`, `*@`, `$matmul`, `$elemul`, `$tprod`, `$dotprod`, `$eigval`, `$eigvec`, `$diagconv`, and `$einsum` parsed via the [Regex Parser Engine](../engines/regex-parser-engine.md)), `$std::dataframe` (`$std::pandas`), the 3-file **`std-graph-tree`** (`$std::graph` / `$std::tree` / `$std::graph::io` / `$std::tree::io`, plus aliases `$std::networkx` / `$std::igraph` / `$std::graphs`: `Graph`, `DiGraph`, `MultiGraph`, `MultiDiGraph`, `DAG`, `BipartiteGraph`, `HyperGraph`, `PropertyGraph`, `StaticCsrGraph`, `PackedMemoryGraph`, `DenseAdjMatrixGraph`, `BitPackedAdjGraph`, `.vgr`/Parquet/GraphML/GEXF/GML/DOT/Pajek/LEDA/DIMACS/MTX/Newick/NEXUS/PhyloXML/Merkle CBOR, `AVL`/`RB`/`Splay`/`Treap`/`B+`/`vEB`/`Wavelet`/`SuffixTree`/`FibonacciHeap`/`LinkCutTree`/`EulerTour`/`HLD`/`Centroid`/`PersistentSegmentTree`/`KD`/`Ball`/`VP`/`Quad`/`Octree`/`BVH`/`Merkle`/`Verkle`/`MPT`/`Rope`/`FingerTree`/`DisjointSetForest`, Dijkstra/A*/0-1/Yen/CH/ALT/Kruskal/Prim/Chu-Liu/Tarjan/SPQR/Stoer-Wagner/Gomory-Hu/Dinic/HLPP/Edmonds Blossom/Hungarian/PageRank/Brandes/Louvain/Leiden/Boyer-Myrvold Planarity/VF2/Bliss/Bron-Kerbosch/TSP/Hierholzer + graph generators), the 4-file `$std::db` (`pkg: std-db`: PEP 249 DB-API 2.0 `Psycopg2/3`/`asyncpg`/`PyMySQL`/`mysqlclient`/`mysql-connector-python`/`python-oracledb`/`pyodbc`, `SQLAlchemy` Core+ORM+`Alembic`, `Peewee`/`Tortoise`/`Pony`/`SQLObject` + expanded Django ORM in `std-backend-orm-auth`, and `PyMongo`/`MongoEngine`/`redis-py`/`cassandra-driver`/`neo4j` alongside `$std::sqlite`/`$std::shelve`/`$std::dbm`), the 6-file `$std::dl` (`pkg: std-dl` / `$std::tf` / `$std::keras` — backed by [`weights-update-and-backpropagation-engine.md`](../engines/weights-update-and-backpropagation-engine.md) and built strictly on Vetra's 9 parametric training containers `$param`/`$pbuf`/`$preg`/`$plist`/`$pdict`/`$pshard`/`$pslice`/`$parray`/`$ppl` [`$parampipeline`] without duplicating `$std::linalg` tensor ops, forcing non-parametric captures inside `$ppl` to `$static` so LLM/Transformer/MoE gradients never sever: `Module`/`Sequential`/`ParamPipelineContainer`/`GradientTape`/`KerasModel`/`GradientFlowAuditor`/`ReversibleResidualBlock`/`SyntheticGradientCritic`/`FeedbackAlignmentBridge`/`ForwardForwardTrainer`/`DlTrainingLifecycleStateMachine`, `layers`/`nn.functional`/`GroupedQueryAttention`/`MixtureOfExpertsLayer`/`losses`/`NNInit`/`NNUtils`, `optim`/`SAMOptimizer`/`SophiaG`/`AdaptiveGradClipper`/`lr_scheduler`/`swa_utils`/`callbacks`/`metrics`, `DataLoader`/`TfDataset`/`AutocastGuard`/`GradScaler`/`SelectiveCheckpointPlan`/37 `TorchDistribution`s/19 `Transform`s, `DDP`/`FSDP`/`DTensor`/`Schedule1F1B`/`ScheduleZBVZeroBubble`/`torch.compile`/`FxTracer`/`AoQuantization`/`TFLiteConverter`, `HybridMixtureOfExpertsLayer`/`HybridMoETransformerLM`/`HybridMlDlPipeline` [non-colliding `ml::*` / `dl::*` / `bridge::*` `$ppl` lanes], `VisionOps`/`AudioDlTransforms`/`DecoderOnlyLLM`/`MoETransformerLM`/`DlTrainer`), the 6-file `$std::ml` (`pkg: std-ml` / `$std::sklearn`) package (`base`/`utils`/`config`/`exceptions`/`MlEstimatorLifecycleStateMachine`, `preprocessing`/`impute`/`feature_extraction`/`feature_selection`, `linear_model`/`isotonic`/`svm`/`kernel_ridge`/`kernel_approximation`/`neighbors`/`naive_bayes`/`discriminant_analysis`/`gaussian_process`/`cross_decomposition`, `tree`/`ensemble`/`multiclass`/`multioutput`/`semi_supervised`/`dummy`/`neural_network`, `cluster`/`mixture`/`covariance`/`decomposition`/`manifold`/`random_projection`, `pipeline`/`compose`/`frozen`/`model_selection`/`metrics`/`calibration`/`inspection`/`datasets`), the `$std::control` (`pkg: std-control`) package (`TransferFunction`/`ZeroPoleGain`/`FRD`/`MasonGainEngine`/`LaplaceStateSpaceEngine`/`routh_hurwitz`/`bode`/`nyquist`/`rlocus`/`PidController`/`Pid2DofController`/`place_kn`/`lqr`/`lqi`/`LuenbergerObserver`/`ReducedOrderObserver`/`DisturbanceObserver`/`KalmanFilterSS`/`lqg_ltr`/`balred`/`hinfsyn`/`MPC`/`CLF-CBF-QP`/`N4SID`), the 7-file `$std::advmath` SciPy-parity package (`limits`/`integrate`/`diff`/`spatial`/`diff_eq`/`roots`/`optimize`/`odr`/`series`/`interpolate`/`special`/`stats`/`cluster`), the 5-file `$std::linalg` (`$std::numpy` / `$std::torch`) package (`NDArray`/`UFunc`/`RandomGenerator`/`TorchTensor`/`UntypedStorage`/`TensorDevice`/`AcceleratorStream`/`TensorAutograd`/`Matrix`/`TorchMatrixOps`/`SparseMat`/`TorchSparseTensorOps`/`CSGraph`/`Decompositions`/`TorchLinAlg`/`Tensor`/`NdImage`/`TorchTensorOps`/`NestedTensor`/`MaskedTensor`/`NamedTensor`/`Polynomial`), the 7-file `$std::science` package (Mechanics/EM/Thermo/EE-Power/Optics/Quantum), the 7-file `$std::devtools` package (WebUI/TUI/CLI/Firmware/SysDev/GUI), the 6-file `$std::backend` package (HTTP/Full-Stack RSC+AppRouter/FastAPI+OpenAPI+GraphQL+gRPC/Django ORM+Auth+Admin/Workers/Desktop IPC), the 8-file `$std::crypto` package (Math/CSPRNG/`Secrets`, SHA/BLAKE/`Hashlib`/`MAC`/`HOTP`/`TOTP`/KDF, `Fernet`/Cipher/Modes/AEAD/Padding/KeyWrap, DH/ECC/Edwards/BLS/BN254/MuSig2, RSA/DSA/ML-KEM/ML-DSA/FN-DSA/Noise/TLS 1.3, X.509/PKI/CRL/CSR/OCSP/PKCS#12/PKCS#7/Serialization, and ZK/MPC/FHE) paired with `$std::ssl` (`$std::openssl` / `$std::net::tls` / `$std::certifi` in `std-ssl-tls-library.md`), `$std::http` (`std-http-client-library.md`: `Requests`/`HTTPX`/`urllib3`/`curl_cffi`), `$std::browser` (`std-browser-scraping-library.md`: `Playwright`/`Selenium`/`Scrapy`/`Crawlee`), `$std::net` (`std-net-library.md`: `socket`/`socketserver`/`Twisted`/`Scapy`/TLS/QUIC/DPDK), `$std::net::automation` (`std-net-automation-library.md`: `Paramiko`/`Netmiko`/`NAPALM`/`Nornir`/`ncclient`/`Scrapli`/`TextFSM`/`IpNetwork`), `$std::errors`, `$std::flowchart`, `$std::graphics`, `$std::transforms`, `$std::signals`, `$std::memops`/`$std::cast`, `$std::generics`/`$std::templates`, the 11 C++-aligned standard library specifications (`$std::stl`, `$std::iter`/`$std::algorithms`, `$std::strings`/`$std::format`, `$std::streams`, `$std::numerics`, `$std::concurrency`, `$std::memory`, `$std::except`, `$std::util`, `$std::traits`/`$std::concepts`, and `$std::clib`), and the 11 Python-parity `$std:$file:*` format-handling libraries (`std.file.csv` [`csv`/`DictReader`/`Sniffer`], `std.file.json` [`json`/`ijson`/`jsonlines`/`json5`/`jsonschema`], `std.file.excel` [`openpyxl`/`xlsxwriter`/`xlrd`], `std.file.textdoc` [`difflib`/`fileinput`/`linecache`/`markdown`], `std.file.config` [`PyYAML`/`ruamel.yaml`/`tomllib`/`tomlkit`/`configparser`/`dotenv`], `std.file.markup` [`ElementTree`/`defusedxml`/`lxml`/`HTMLParser`/`BeautifulSoup4`/`Selectolax`/`Trafilatura`/`plistlib`], `std.file.columnar` [`pyarrow`/`parquet`/`feather`/`orc`/`dataset`], `std.file.office` [`pypdf`/`pdfplumber`/`python-docx`/`python-pptx`], `std.file.archive` [`zipfile`/`tarfile`/`shutil`], `std.file.binaryfmt` [`sqlite3`/`dbm`/`shelve`/`struct`/`pickle`/`RestrictedUnpickler`/`h5py`/`safetensors`/`.npy`], `std.file.media` [`Pillow`/`wave`/`mutagen`/MP4]) alongside `$std::compress` (`zlib`/`gzip`/`bz2`/`lzma`/`zstd`), `$std::encoding` (`base64`/`binascii`/`quopri`/`codecs`/`cbor`), `$std::fs` (`pathlib`/`glob`/`shutil`/`tempfile`/`FileLock`), and `$std::io` (`IOBase`/`BytesIO`/`StringIO`/`mmap`/`DefaultSelector`):
  ```vetra
  at $env:$path::$default <- "std.generics" get .
  at $env:$path::$default <- "std.generics.variadics" get { "IndexSequence", "MakeIndexSequence", "apply_tuple" }
  at $env:$path::$default <- "std.memops" get .
  at $env:$path::$default <- "std.memops.dyn_cast" get { "Pod", "cast_slice", "dyn_cast" }
  at $env:$path::$default <- "std.memops.lowlevel_cast" get { "bit_cast", "ptr_cast", "freeze_mut" }
  at $env:$path::$default <- "std.errors" get .
  at $env:$path::$default <- "std.errors.custom" get { "CustomErrorBuilder", "CustomErrorCategory", "DeriveError" }
  at $env:$path::$default <- "std.stl.vector" get "Vector"
  at $env:$path::$default <- "std.algorithms" get { "sort", "reduce", "par_unseq" }
  at $env:$path::$default <- "std.strings.format" get "format"
  at $env:$path::$default <- "std.io.console" get { "print", "println", "eprint", "eprintln", "input", "flush", "flush_all", "printf", "fprintf", "sprintf", "snprintf", "scanf", "fscanf", "sscanf", "getchar", "putchar", "puts", "fgets", "getline", "read_password", "stdin", "stdout", "stderr" }
  at $env:$path::$default <- "std.streams.print" get { "print", "println" }
  at $env:$path::$default <- "std.numerics.random" get "MersenneTwister64"
  at $env:$path::$default <- "std.concurrency" get { "JThread", "Atomic", "Latch", "Barrier" }
  at $env:$path::$default <- "std.memory.pmr" get "MonotonicBufferResource"
  at $env:$path::$default <- "std.except" get { "RuntimeError", "ErrorCode" }
  at $env:$path::$default <- "std.util.expected" get { "Expected", "Optional", "Variant" }
  at $env:$path::$default <- "std.concepts" get { "Integral", "Invocable" }
  at $env:$path::$default <- "std.clib.cstdint" get { "Int32", "UInt64" }
  at $env:$path::$default <- "std.dataframe" get { "DataFrame", "Series", "merge_asof" }
  at $env:$path::$default <- "std.db" get { "PsycopgConnection", "AsyncpgPool", "PyMySqlConnection", "MySqlDbConnection", "MySqlConnectorPool", "OracleConnection", "OdbcConnection" }
  at $env:$path::$default <- "std.sqlalchemy" get { "SaEngine", "AsyncSaEngine", "SaMetaData", "SaTable", "DeclarativeBase", "SaSession", "AsyncSaSession", "sa_select" }
  at $env:$path::$default <- "std.orm" get { "PeeweeModel", "Tortoise", "TortoiseModel", "PonyDatabase", "SQLObject" }
  at $env:$path::$default <- "std.nosql" get { "MongoClient", "MongoEngineDocument", "Redis", "AsyncRedis", "CassandraCluster", "GraphDatabase" }
  at $env:$path::$default <- "std.control" get { "TransferFunction", "StateSpaceSystem", "PidController", "StateFeedbackDesigner", "MpcController" }
  at $env:$path::$default <- "std.ml" get { "Pipeline", "ColumnTransformer", "StandardScaler", "RandomForestClassifier", "HistGradientBoostingRegressor", "GridSearchCV", "KMeans", "PCA", "cross_val_score" }
  at $env:$path::$default <- "std.dl" get { "Module", "Sequential", "ParamPipelineContainer", "Linear", "Conv2d", "BatchNorm2d", "MultiheadAttention", "GroupedQueryAttention", "MixtureOfExpertsLayer", "HybridMixtureOfExpertsLayer", "AdamW", "OneCycleLR", "DataLoader", "GradScaler", "DistributedDataParallel", "Schedule1F1B", "DecoderOnlyLLM", "HybridMoETransformerLM", "DlTrainer" }
  at $env:$path::$default <- "std.data" get { "Dataset", "IterableDataset", "TensorDataset", "NamedTensorDataset", "ConcatDataset", "Subset", "DataLoader", "DistributedSampler", "DistributedDynamicBatchSampler", "EpochResumeSampler", "TfDataset", "MemoryMappedTensorStore", "TokenizedMemmapDataset", "ParquetTensorDataset", "WebDatasetTarStream", "default_collate", "packed_llm_sequence_collate", "random_split" }
  at $env:$path::$default <- "std.model" get { "save_vts", "load_vts", "mmap_vts", "save_vtm", "load_vtm", "save_vml", "load_vml", "export_vtg", "load_vtg", "save_vckpt", "load_vckpt", "save_vtd", "apply_vtd", "save_pipeline", "load_pipeline", "mmap_pipeline", "save_graph", "load_graph", "mmap_graph", "save_tree", "load_tree", "save_stmac", "load_stmac", "transfer_artifact", "verify_model_integrity", "ModelShardWriter", "ModelShardReader" }
  at $env:$path::$default <- "std.tf" get { "TfVariable", "GradientTape", "TfFunction", "TfDataset", "MirroredStrategy", "SavedModelExporter", "TFLiteConverter" }
  at $env:$path::$default <- "std.keras" get { "KerasModel", "KerasSequential", "KerasLayer", "Dense", "KerasAdamW", "EarlyStopping", "ModelCheckpoint" }
  at $env:$path::$default <- "std.crypto" get { "ConstantTime", "Secrets", "Fernet", "MultiFernet", "AESGCM", "ChaCha20Poly1305", "TOTP", "Ed25519PrivateKey" }
  at $env:$path::$default <- "std.crypto.x509" get { "CertificateBuilder", "CertificateSigningRequestBuilder", "PolicyBuilder", "ServerVerifier", "load_pem_x509_certificate" }
  at $env:$path::$default <- "std.ssl" get { "SSLContext", "SSLSocket", "SSLObject", "MemoryBIO", "create_default_context", "match_hostname", "Certifi" }
  at $env:$path::$default <- "std.openssl" get { "OpenSslContext", "OpenSslConnection", "OpenSslX509", "OpenSslPKey", "OpenSslX509Store", "OpenSslRand" }
  at $env:$path::$default <- "std.http" get { "Session", "HttpxClient", "AsyncClient", "PoolManager", "Retry", "CurlCffiSession", "CurlCffiAsyncSession" }
  at $env:$path::$default <- "std.browser" get { "sync_playwright", "async_playwright", "WebDriver", "Spider", "CrawlerProcess", "PlaywrightCrawler", "BeautifulSoupCrawler" }
  at $env:$path::$default <- "std.net" get { "Socket", "TCPServer", "Reactor", "Deferred", "Packet", "AsyncSniffer", "scapy_sr", "scapy_sniff" }
  at $env:$path::$default <- "std.net.automation" get { "SSHClient", "SFTPClient", "ConnectHandler", "get_network_driver", "NornirRunner", "NcclientManager", "ScrapliDriver" }
  at $env:$path::$default <- "std.graph" get { "Graph", "DiGraph", "MultiGraph", "DAG", "PropertyGraph", "StaticCsrGraph", "PackedMemoryGraph", "dinic_max_flow", "pagerank", "leiden_communities" }
  at $env:$path::$default <- "std.future" get { "FutureFeature", "enable_future_feature", "annotations", "deferred_annotations", "division", "generators", "with_statement", "print_function", "all_feature_names" }
  at $env:$path::$default <- "std.annotations" get { "AnnotationFormat", "ForwardRef", "get_annotations", "call_annotate_function", "call_evaluate_function", "type_repr" }
  at $env:$path::$default <- "std.typing" get { "TypeVar", "ParamSpec", "TypeVarTuple", "Unpack", "Concatenate", "Any", "Union", "Optional", "Literal", "Annotated", "Final", "ClassVar", "Self", "Never", "NoReturn", "Generic", "Protocol", "runtime_checkable", "TypedDict", "NamedTuple", "NewType", "TypeAliasType", "TypeGuard", "TypeIs", "Required", "NotRequired", "ReadOnly", "overload", "final", "override", "dataclass_transform", "cast", "assert_type", "assert_never", "get_type_hints", "get_origin", "get_args" }
  at $env:$path::$default <- "std.types" get { "SimpleNamespace", "MappingProxyType", "GenericAlias", "UnionType", "new_class", "prepare_class" }
  at $env:$path::$default <- "std.collections" get { "Counter", "OrderedDict", "defaultdict", "ChainMap", "namedtuple", "BoundedDeque", "UserDict", "UserList", "UserString" }
  at $env:$path::$default <- "std.collections.abc" get { "Container", "Hashable", "Iterable", "Iterator", "Reversible", "Generator", "Sized", "Callable", "Collection", "Sequence", "MutableSequence", "ByteString", "Buffer", "Set", "MutableSet", "Mapping", "MutableMapping", "MappingView", "KeysView", "ItemsView", "ValuesView", "Awaitable", "Coroutine", "AsyncIterable", "AsyncIterator", "AsyncGenerator" }
  at $env:$path::$default <- "std.dataclasses" get { "dataclass", "field", "fields", "asdict", "astuple", "make_dataclass", "replace", "is_dataclass", "InitVar", "KW_ONLY", "MISSING" }
  at $env:$path::$default <- "std.enum" get { "Enum", "IntEnum", "StrEnum", "Flag", "IntFlag", "ReprEnum", "auto", "unique", "verify" }
  at $env:$path::$default <- "std.functools" get { "partial", "partialmethod", "lru_cache", "cache", "cached_property", "singledispatch", "singledispatchmethod", "wraps", "update_wrapper", "reduce", "cmp_to_key", "total_ordering" }
  at $env:$path::$default <- "std.itertools" get { "count", "cycle", "repeat", "accumulate", "batched", "chain", "compress", "dropwhile", "filterfalse", "groupby", "islice", "pairwise", "starmap", "takewhile", "tee", "zip_longest", "product", "permutations", "combinations", "combinations_with_replacement" }
  at $env:$path::$default <- "std.contextlib" get { "AbstractContextManager", "AbstractAsyncContextManager", "contextmanager", "asynccontextmanager", "closing", "aclosing", "nullcontext", "suppress", "redirect_stdout", "redirect_stderr", "ExitStack", "AsyncExitStack" }
  at $env:$path::$default <- "std.abc" get { "ABC", "ABCMeta", "abstractmethod", "get_cache_token", "update_abstractmethods" }
  at $env:$path::$default <- "std.copy" get { "copy", "deepcopy", "replace" }
  at $env:$path::$default <- "std.weakref" get { "WeakRef", "proxy", "WeakKeyDictionary", "WeakValueDictionary", "WeakSet", "WeakMethod", "finalize" }
  at $env:$path::$default <- "std.inspect" get { "Signature", "Parameter", "BoundArguments", "signature", "getmembers", "isfunction", "isclass", "iscoroutinefunction", "isawaitable", "isabstract" }
  at $env:$path::$default <- "std.graph.io" get { "GraphIo", "TreeIo" }
  at $env:$path::$default <- "std.tree" get { "AVLTree", "RedBlackTree", "BPlusTree", "VanEmdeBoasTree", "WaveletTree", "SuffixTree", "FibonacciHeap", "LinkCutTree", "PersistentSegmentTree", "MerkleTree", "DisjointSetForest" }
  at $env:$path::$default <- "std.graph.gen" get { "erdos_renyi_gnp", "barabasi_albert_graph", "karate_club_graph", "random_labeled_tree" }
  at $env:$path::$default <- "std.interrupts" get { "CustomInterruptBuilder", "InterruptDisableGuard", "IdtBuilder", "LocalApic", "GicV3Controller", "RiscvPlic", "ArmNvic", "IsrErrorBridge", "InterruptSimulator" }
  ```
### Non-Standard Package Libraries (`lib-*-library.md` / `$lib::*` / `$installed`)
- Server-derived networking, distributed systems, and virtualization infrastructure libraries (`lib-net-edge`, `lib-net-nat`, `lib-sys-*`, `lib-virt-*` — 16 specs) live outside the compiler-embedded `$default` standard library (while `std-bus`, `std-daemon`, `std-driver`, `std-engine`, `std-firmware`, and `std-kernel` remain inside `$default` `$std::*`) and are ingested cleanly via **`$installed`**:
  ```vetra
  at $env:$path::$installed <- "lib.sys.cluster" get "ConsistentHashRing"
  at $env:$path::$installed <- "lib.virt.hypervisor" get .
  ```

### Deterministic Module DAG Resolution & Capability Attestation Pipeline (`$pl`)

```vetra
$pl: ($name <- "module_dag_loader_pipeline"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $tc: "module_loader_tc";
    $stage: "IF"  <- $micro_routine:"read_vmod_manifest"()       |> $latch[IF_ID];
    $stage: "ID"  <- $micro_routine:"verify_ed25519_sig"()       |> $latch[ID_EX];
    $stage: "EX"  <- $nano_routine:"check_abi_layout_hash"()     |> $latch[EX_MEM];
    $stage: "MEM" <- $micro_routine:"bind_plt_got_symbols"()     |> $latch[MEM_WB];
    $stage: "WB"  <- $nano_routine:"mark_module_linked"();
}
```


---

# 10. LINEAR ALGEBRA, TENSOR & POLYNOMIAL PRELUDE AUTO-IMPORTS & EXPORTS

The native mathematical containers and algebraic operators ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)) are registered directly in the language prelude and automatically available across all modules:

| Symbol / Construct | Prelude Status | Module Export Capability | Semantic Action |
| :--- | :--- | :--- | :--- |
| **`$vec`**, **`$mat`**, **`$tensor`** | Auto-imported in `$default` | Re-exportable via `$export: [$vec, $mat, $tensor]` | First-class vector, matrix, and multidimensional tensor containers. |
| **`$poly`** | Auto-imported in `$default` | Re-exportable via `$export: [$poly]` | Dual-basis algebraic polynomial container with Euclidean and FFT operations. |
| **`@`, `@*`, `@@`, `*@`, `%*`** | Universal Prelude Operators | Inherent compiler grammar | Matrix product, Hadamard, Kronecker, inner/dot, and vector cross product. |
| **`$eigval`, `$eigvec`, `$diagconv`, `$einsum`** | Universal Prelude Keywords | Re-exportable via `$export` | Intrinsic spectral eigensolvers, virtual diagonal view, and Einstein summation. |
| **`$deriv`, `$integ`, `$roots`** | Universal Prelude Keywords | Re-exportable via `$export` | Formal polynomial calculus and companion matrix root solvers. |

```vetra
# Consuming and re-exporting linear algebra and polynomial pipelines
$module: quantum_simulation_pipeline

$import: $std::linalg
$import: $std::tensor

$fn: "hamiltonian_evolution"($mat<cmplx-f64, 4, 4> H, $vec<cmplx-f64, 4> psi0, f64 dt) -> $vec<cmplx-f64, 4> {
    $var: U <- $expm(H * (-1.0 * $complex::I * dt)) # Unitary time evolution operator
    $var: psi_t <- U @ psi0                         # Matrix-vector propagation
    $ret psi_t
}

$export: [
    hamiltonian_evolution,
    $vec,
    $mat,
    $tensor,
    $poly
]
```


---

# 11. SUPPLEMENTAL REFERENCE: FFI BOUNDARIES, CROSS-LANGUAGE COMPARISON & EDGE CASES

## 1. Cross-Language Module Import/Export Comparison

| Feature | Vetra | C | C++ (C++20) | Python | Rust | Java (JPMS) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Standard import | `$import: $std::io;` / `at $env:$path::$default` | `#include <stdio.h>` | `import std;` | `import sys` | `use std::io;` | `import java.io.*;` |
| Aliased import | `$import: ... as Alias;` | None (`typedef`) | namespace alias | `import x as y` | `use x as y;` | None (FQCN) |
| Selective / glob export | `$export: { ... }` / `$export:$all` | non-`static` symbols | `export { ... }` | `__all__ = [...]` | `pub` / `pub use` | `exports pkg;` |
| Re-export | `$reexport` / `@export` | transitive `#include` | `export import` | `from .a import X` | `pub use a::X;` | `requires transitive` |
| Lazy / dynamic loading | `$lazy`, `$dynamic` | `dlopen` / `dlsym` | `dlopen` / `LoadLibrary` | `importlib.import_module` | `libloading` | `Class.forName` / `ServiceLoader` |
| Foreign interop | `$lang:$properties` + `$translate: true`, `$extern: "C"` + `$unsafe` | native ABI | `extern "C"` | `ctypes` / `cffi` | `extern "C"` + `unsafe` | JNI / Foreign Function & Memory API |

### Unsafe Blocks & Raw C ABI FFI Declarations (`GAP-CONV-13`)

While `$lang:$properties` + `$translate: true` handles high-level polyglot ingestion, low-level systems and FFI interop use explicit `$unsafe` boundaries and `$extern` ABI blocks:

1. **`$unsafe { ... }` Block & `$unsafe $fn`**:
   - An `$unsafe { ... }` block (or `$unsafe $fn` body) is **required** for:
     - Dereferencing raw pointers (`*const T`, `*mut T`) or performing pointer offset arithmetic.
     - Calling any `$extern` foreign function or `$unsafe $fn`.
     - Invoking `$transmute[Src, Dst](val)` or reading an untagged `$union` field.
     - Executing inline assembly (`$asm { ... }`) or accessing `$static $mut` globals.
   - Attempting any of these operations outside an `$unsafe` context is rejected at compile time (`E2000`-range safety violation).
2. **`$extern: "C" { ... }` & `@abi(...)` Declarations**:
   - `$extern: "<abi>" { ... }` (defaulting to `"C"`) declares foreign symbols linked via `@link(name = "<lib>")`.
   - `@abi("C" | "stdcall" | "sysv64")` overrides the calling convention on individual `$extern` or exported Vetra `$fn` declarations (`@abi("C")` is the default when omitted).
   - C variadic functions are declared with trailing `...` (e.g., `$fn: "snprintf"(buf: *mut char8, n: uint64, fmt: *const char8, ...) -> int32;`).
   - **Edge Cases**: Passing a Vetra `str` directly to `*const char8` fails type checking (`E1000`-range) because `str` is length-prefixed, not NUL-terminated; use `c"..."` (`&CStr`) with `.as_ptr()`.

```vetra
@link(name = "c")
$extern: "C" {
    $fn: "strlen"(s: *const char8) -> uint64;
    $fn: "printf"(fmt: *const char8, ...) -> int32;
}

@abi("sysv64")
$extern: "sysv64" {
    $fn: "fast_crc32c"(ptr: *const uint8, len: uint64) -> uint32;
}

$fn: "log_c_length"(msg: &CStr) -> uint64 {
    $var: uint64 n <- 0u;
    $unsafe {
        n <- strlen(msg.as_ptr());
        printf(c"len=%llu\n".as_ptr(), n);
    }
    $ret n;
}
```

## 2. Edge Cases & Resolution Guarantees
1. **Circular Imports**: Inter-module circular `$import` graphs are rejected at compile time (unlike `__par_dep__`, which only resolves forward declarations *within* a single module).
2. **`$export:$all` Filtering**: `$export:$all` exports all top-level user symbols except `_single_underscore` private symbols, `__xxx` internal compiler prefixes, and `__xxx__` Phase-0 engine dunders (attempting to explicitly export `__xxx__` raises `ERR_MOD_501`).
3. **`$lazy` Thread-Safety**: First invocation of a `$lazy` trampoline uses lock-free atomic once-initialization (`OnceLock` semantics) so concurrent `$routine`s never double-load or observe half-initialized module state.
4. **ABI & Signature Mismatch on `$dynamic`**: Dynamic module loading verifies the embedded `vetra_obj` ABI layout hash before binding symbols, returning a structured `Result` error rather than UB on mismatch.

### Additive `$export` Blocks per Module (`GAP-CONV-06` / `GAP-EXPORT-002`)

1. **Additive Semantics**: A single `.vtra` module MAY declare multiple top-level `$export: { ... }` (or `$export: [ ... ]`) blocks. The effective export surface of the module is the **union** of all `$export` blocks in that file.
2. **Duplicate Export Rejection (`ERR_MOD_501`)**: Exporting the same symbol name more than once across multiple `$export` blocks (or twice within one block, or combining `$export:$all` with an explicit `$export` of an already-exported symbol) is a compile-time error **`ERR_MOD_501`** unless given a distinct alias (`$reexport: sym as Alias`).
3. **Uniform Visibility & Dunder Filtering**: Every additive `$export` block is subject to the dunder/anti-dunder ban (`__xxx__`, `__xxx`, `_private`) and `$pub(pkg)`/`$pub(super)` leak checks (`ERR_MOD_501`).

```vetra
$module: telemetry_hub;

$fn: "emit_metric"(name: &str, val: f64) -> void { }
$struct: MetricSample { $field: ts_ns: uint64; $field: value: f64; }

# Primary export block
$export: {
    emit_metric,
    MetricSample
}

# Additive addendum export block at end of module (valid; disjoint symbol set)
$fn: "flush_metrics"() -> void { }
$export: {
    flush_metrics
}
# Re-exporting `emit_metric` again here would raise ERR_MOD_501.
```

## 3. Testing & Cross-Links
- **Testing**: Test `ERR_MOD_501` on `__xxx__` export, `$export:$all` exclusion of `_private`, cyclic import rejection, and `$lazy` concurrent first-call initialization.
- **Cross-Links**:
  - Package manager & `registrar.pkg.yml`: [`modules-and-package-manager.md`](modules-and-package-manager.md)
  - Dunder & anti-dunder export rules: [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)
  - Translational polyglot engine: [`translational-engine.md`](../engines/translational-engine.md)
