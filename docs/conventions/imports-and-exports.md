# END-TO-END IMPORTS, EXPORTS & MODULE SYSTEM SPECIFICATION

- **NOTE**: This specification defines the complete module ingestion architecture, foreign polyglot translational bridging, lazy and dynamic deferred loading, namespace encapsulation, and the exhaustive 22-category export taxonomy (`$export:$all`) of **Vetra**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

## Table of Contents
1. Architectural foundations & resolution pipeline (1.1 addressing, 1.2 MRO, 1.3 lifecycle, 1.4 resolution algorithm, caches, cross-language comparison)
2. Import conventions & syntax (2.1 `$default`, 2.2 `$installed`, 2.3 local, 2.4 `$git`/`$url`, 2.5 destructured, 2.6 wildcard, 2.7 `$import:` short form, 2.8 EBNF grammar)
3. Polyglot foreign interoperability (3.1 descriptor, 3.2 bridges, 3.3 zero-copy tensors, 3.4 caching, 3.5 property reference, 3.6 marshaling, 3.7 execution class & safety)
4. Advanced import paradigms (4.1 `$lazy`, 4.2 `$dynamic`, 4.3 `$if`, 4.4 `@namespace`, 4.5 lazy/dynamic reference)
5. Export taxonomy & `$export:$all` (5.1 principles, 5.2 22 categories, 5.3 examples, 5.4 per-category semantics & visibility levels)
6. Export declaration modalities (6.1-6.5)
7. Visibility rules & diagnostics (7.1-7.3, 7.4 diagnostic details)
8. Module lifecycle state machine (with phase-to-work mapping)
9. Memory-safety & distributed integration (9.1 `$vmem`, 9.2 distributed export)
10. Routine / pool / channel export taxonomy
11. `$default` prelude (`$std::routines`, decorators, profiler, 129-spec table, `lib-*`, module DAG pipeline)
12. Linear algebra, tensor & polynomial prelude
13. FFI boundaries, cross-language comparison, edge cases, migration table (13.1-13.3)

---

# 1. ARCHITECTURAL FOUNDATIONS & RESOLUTION PIPELINE

## 1.1 Architectural Philosophy & Universal Module Addressing
Vetra adopts a unified, hermetic, zero-cost module resolution and export architecture. Every external symbol—whether originating from the Vetra Standard Library (`$std`), a local project file, an installed package, a remote Git repository, a direct URL archive, or a foreign language ecosystem (such as Python, C/C++, Rust, or Julia)—is addressed via a single, canonical, declarative schema:

```vetra
at $env:$path[::resolution_qualifier] [<- "locator_or_path"] get [symbol_selector] [alias "AliasName"]
```

This universal addressing eliminates ad-hoc import semantics, providing deterministic resolution, compile-time link verification, and zero runtime lookup overhead through statically compiled symbol tables.

## 1.2 Module Resolution Order (MRO)
When resolving module paths, the compiler traverses a deterministic hierarchy to guarantee reproducible builds and eliminate namespace collisions:

1. **Lexical & Local Scope (`$local`)**: Relative file paths (`./`, `../`) and module-relative files evaluated against the current source directory.
2. **Workspace Member Scope (`$workspace`)**: Packages co-located within the active multi-crate workspace manifest (`registrar.pkg.yml`).
3. **Installed Package Registry (`$installed`)**: External vendor dependencies resolved deterministically via `pkg.lock` and Minimal Version Selection (MVS).
4. **Standard Library Scope (`$default` / `$std::*`)**: The native, zero-overhead standard library embedded with the compiler toolchain.
5. **Polyglot Foreign Runtime Bridge (`$lang`)**: Modules loaded from external runtimes via the translational compilation engine (`$translate: true`).

## 1.3 Compilation & Link Lifecycle
The module ingestion pipeline executes through four synchronous phases:
1. **Lexical Ingestion & AST Tree Construction**: Resolving target file paths, parsing ASTs, and extracting public export declarations.
2. **Topological Sort & Dependency DAG Analysis**: Constructing a directed acyclic graph (DAG) of all imports. Circular dependencies are detected and halted using Tarjan's strongly connected components algorithm.
3. **Type Checking & Symbol Table Binding**: Validating exported symbol types against consumer expectations at compile time.
4. **Link-Time Optimization (LTO) & Dynamic Trampoline Generation**: Direct call inlining for native modules; generation of lazy JIT trampolines for deferred and polyglot foreign imports.

## 1.4 Resolution Algorithm in Detail

The four lifecycle phases above expand into the following deterministic procedure for each `at $env:$path[::qualifier] ... get ...` (or `$import:`) statement. All of it is compile-time work performed by `vetrac` and the package manager; the **only runtime consequences** are the `$lazy` / `$dynamic` trampolines of Section 4 (execution classes stated there).

1. **Classify the qualifier**: `$default` -> embedded standard library; `$installed` -> `pkg.lock`; `$git` / `$url` -> remote source with mandatory content hash; `$lang` -> polyglot bridge; none -> local path. A bare `$import: $std::io;` is classified by its first path segment (`$std` -> `$default`; `$lib` -> `$installed`; anything else -> local/workspace).
2. **Resolve the locator** following the Module Resolution Order (Section 1.2): local path, workspace member, installed registry, standard library, foreign bridge. The first scope that contains the module wins; the same name in a later scope is *not* consulted (no silent fall-through). A path that matches both `foo.vtra` and `foo/vpi.vtra` is an ambiguity error (`ERR_PKG_VPI_FACADE_AMBIGUOUS`; the older `foo.vtra` plus `foo/mod.vtra` case is `ERR_MOD_001` with a note / `ERR_PKG_018`). A directory is resolved to its `vpi.vtra` facade and only the facade's `$export` surface is visible ([`modules-and-package-manager.md`](modules-and-package-manager.md) Section 10); a directory without `vpi.vtra` is a plain folder, `ERR_PKG_VPI_NOT_A_PACKAGE`.
3. **Verify integrity**: registry packages are checked against the content hash recorded in `pkg.lock`; `$git` pins must resolve to the recorded 40/64-hex commit; `$url` archives are verified against the declared `$checksum` (`sha256:...`, compared in constant time) *before* extraction. A mismatch is `ERR_MOD_001` (`E_IMPORT_NOT_FOUND`) with the expected/actual digests and **no** fallback to a different source.
4. **Parse the export surface only**: the compiler reads the module's `$export` blocks (and the `.vdep` interface record when the module is precompiled) without type-checking its bodies; the consumer sees the *interface*, never private items.
5. **Build the import DAG** and detect cycles with Tarjan's strongly-connected-components algorithm ($O(V + E)$); an SCC with more than one module (or a self-edge) is `ERR_MOD_003` and the diagnostic prints one shortest cycle plus every module in the SCC.
6. **Bind symbols** into the importing scope: each `get "x" alias "y"` introduces `y` (or `x`) into the lexical scope of the statement (module scope, `@namespace` block, or function body); `get .` introduces either all exports (unqualified) or one namespace binding (`alias "Ns"`).
7. **Shadowing check**: if the introduced name hides a local declaration or another import the compiler warns (`WARN_MOD_403`, `W_SHADOWED_IMPORT`); two imports introducing the same name in the same scope are an error unless one is aliased.
8. **Unused check**: names never referenced produce `WARN_MOD_402`; the import statement is elided from the object (no load, no initialisation). Vetra modules have no import-time side effects; module-level `$const`/`$static` values are computed at compile time or initialised before `$main` in dependency order.
9. **Link**: native modules link by direct call (inlinable under LTO); `$lazy` / `$dynamic` / foreign imports link through 8-byte trampoline stubs (Section 4).

Versioning and MVS are *not* part of this procedure: they run earlier in `vetra pkg sync` and are recorded in `pkg.lock` ([`modules-and-package-manager.md`](modules-and-package-manager.md)). Two different majors of one package may coexist under two aliases; the importing statement chooses by alias (`$installed <- "crypto-core2"`).

Caches (compile-time, never consulted at run time):

| Cache | Location | Key | Invalidation |
| :--- | :--- | :--- | :--- |
| Source cache for `$git` / `$url` | `.cache/sources/<hash>/` | content hash (SHA-256 of archive or git tree) | never mutated; safe to delete (re-fetched on demand) |
| Interface cache (`.vdep`) | `.cache/iface/` | module content hash + compiler version + `$edition` | any source or compiler change |
| Translation cache (`$lang` bridges) | `.cache/$translate/{hash}/` (Section 3.4) | SHA-256(source + flags + target arch + runtime version) | any key component change |
| Offline / hermetic builds | `vetra pkg sync --frozen-lockfile` with sources already in the source cache or a `$sources` mirror ([`modules-and-package-manager.md`](modules-and-package-manager.md)) | - | a missing remote artifact is `ERR_MOD_001`; the compiler itself never opens a network connection during `vetrac compile` |

### Cross-language module-system comparison
| Aspect | Vetra | Python | Java (JPMS) | Rust | C | C++20 | Go | Node ESM |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Unit of import | symbol(s) or whole namespace | module / submodule / symbol | package / class (`requires`, `import`) | crate, module, item (`use`) | header (textual) + linker symbol | named module, header unit | package | file (`import`) |
| Resolution order | local -> workspace -> installed -> std -> foreign | `sys.path` order, `sys.modules` cache | module path, then class path | `extern crate`, `use` paths, prelude | `-I` include path order | BMI search paths | module cache / vendor | `node_modules` walk |
| Lock / hash | `pkg.lock` + content hashes, MVS | `requirements.txt` hashes (optional) | none built-in | `Cargo.lock` | none | none | `go.sum` | `package-lock.json` |
| Cycles | rejected (`ERR_MOD_003`) | allowed (partial init) | allowed within a module | allowed within a crate | n/a | forbidden between modules | forbidden | allowed (live bindings) |
| Initialisation | no import-time side effects | executes module body | class init on first use | none (items are static) | static init order undefined | module initialisation order | `init()` per package | module body evaluated once |
| Private by default | yes (only `$export` is visible) | no (`_x` convention) | no (`opens`/`exports` needed) | yes (`pub`) | no (`static` hides) | yes (`export`) | yes (capitalisation) | yes (`export`) |
| Lazy loading | `$lazy` | `importlib.import_module` | `ServiceLoader`, `Class.forName` | `libloading` | `dlopen` | `dlopen` | `plugin` | `import()` |
| Foreign code | `$lang:$properties` bridge | `ctypes`, `cffi` | JNI / FFM API | `extern "C"` | n/a | `extern "C"` | `cgo` | N-API / WASM |

---

# 2. EXHAUSTIVE IMPORT CONVENTIONS & SYNTAX SPECIFICATIONS

## 2.1 Language Default Standard Library Ingestion ($default)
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

## 2.2 Installed Package Ingestion ($installed)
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

## 2.3 Local & Relative File Path Ingestion
Direct project files and custom libraries are imported using explicit file paths. The `$path` keyword directly consumes relative or absolute path strings.

### a. Relative File Ingestion
```vetra
# Ingesting from a sibling file
at $env:$path <- "./tokenizer.vtra" get "TokenStream"

# Ingesting from a parent directory module
at $env:$path <- "../parser/ast_nodes.vtra" get "AstNode" alias "SyntaxNode"
```

### b. Directory Package / Module Ingestion
When pointing to a directory, the compiler loads the directory package's facade **`vpi.vtra`** (the `__init__.py` / `mod.rs` role; [`modules-and-package-manager.md`](modules-and-package-manager.md) Section 10). `mod.vtra` and `index.vtra` are the deprecated transitional spellings (`WARN_PKG_VPI_LEGACY_FACADE`); a directory with no `vpi.vtra` is a plain folder and not importable (`ERR_PKG_VPI_NOT_A_PACKAGE`):
```vetra
at $env:$path <- "../shared/linear_algebra" get "Matrix4x4"
```

## 2.4 Remote Git & Direct URL Ingestion ($git / $url)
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

## 2.5 Destructured Block Ingestion & Multi-Symbol Extraction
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

## 2.6 Complete Library Ingestion (Wildcard Ingestion & Namespace Aliasing)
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

## 2.7 The `$import:` Short Form & Equivalence Table

The standard-library and package docs write imports in a compact `$import:` spelling. It is **pure sugar** for the canonical `at $env:$path...` statement; both lower to the same AST node, produce identical diagnostics, and may be mixed in one file.

| Short form | Canonical form | Meaning |
| :--- | :--- | :--- |
| `$import: $std::io;` | `at $env:$path::$default <- "std.io" get .  alias "io"` | namespace binding named after the last path segment |
| `$import: $std::io as Io;` | `at $env:$path::$default <- "std.io" get . alias "Io"` | namespace binding with explicit alias |
| `$import: $std::math::{sin, cos};` | `at $env:$path::$default <- "std.math" get { "sin", "cos" }` | selective ingestion |
| `$import: $std::math::{sin as math_sin};` | `... get { "sin" alias "math_sin" }` | selective with alias |
| `$import: { $std::numerics::fenv; $std::testing; }` | two statements | block of several imports |
| `$import: $lib::sys::cluster::ConsistentHashRing;` | `at $env:$path::$installed <- "lib.sys.cluster" get "ConsistentHashRing"` | package import (`$lib` -> `$installed`) |
| `$import: ./tokenizer::TokenStream;` | `at $env:$path <- "./tokenizer.vtra" get "TokenStream"` | local relative import (`.vtra` extension implied) |

Rules:
1. `::` in the short form maps to `.` inside the quoted locator (`$std::math::matrix` <-> `"std.math.matrix"`); the last `::` segment before `{...}` or the final identifier selects what is imported.
2. A short-form path that names a *namespace* (module) imports the namespace; one that names a *symbol* imports the symbol. Ambiguity (a module and a symbol with the same name) is resolved in favour of the module; write `$import: a::b::{b}` to take the symbol.
3. Qualifiers (`$lazy`, `$git`, `$url`, `$lang:$properties{...}`, `$dynamic`) exist **only** in the canonical form; they have no short spelling.
4. Directory packages: `$import: ./dir::X` and `$import: pkg::dir::X` resolve `dir.vtra` or `dir/vpi.vtra` (both present is `ERR_PKG_VPI_FACADE_AMBIGUOUS`); `.` names the facade of the current directory and `..` that of the parent; the importer sees only the facade's exports ([`modules-and-package-manager.md`](modules-and-package-manager.md) Section 10).
5. The exact desugaring in this table is *derived* from the usage in the conventions and std documents, not stated by them: **PENDING CONVENTION (R2-A4-16)**; see `gaps/A4.md`.

## 2.8 Formal Grammar (EBNF)

The grammar below is the union of every import/export spelling used in the conventions and the standard-library documents; it is the contract the parser implements. Terminals in quotes; `[ ]` optional; `{ }` zero or more; `|` alternative.

```ebnf
import_stmt     = canonical_import | short_import ;

canonical_import = "at" "$env:$path" [ "::" qualifier ] [ "<-" locator ] [ props ]
                   "get" selector [ "alias" string ] ;
qualifier        = "$default" | "$installed" | "$workspace" | "$git" | "$url" | "$lazy"
                 | "$lang:$properties" ;
props            = "$properties" "{" { prop ";" } [ prop ] "}"
                 | "{" { prop ";" } [ prop ] "}"                    (* after "$lang:$properties" *) ;
prop             = key ":" value ;
locator          = string ;
selector         = "." | string | "{" selector_item { "," selector_item } [ "," ] "}" ;
selector_item    = string [ "alias" string ] ;

short_import     = "$import" ":" ( import_path [ "as" ident ] | "{" import_path_list "}" ) ";" ;
import_path_list = import_path [ "as" ident ] ";" { import_path [ "as" ident ] ";" } ;
import_path      = ( "$std" | "$lib" | ident | "." | ".." ) { "::" path_seg } ;
path_seg         = ident | "{" name_item { "," name_item } "}" ;
name_item        = ident [ "as" ident ] ;

dynamic_import   = "$import" ":" "$dynamic" "(" dyn_arg { "," dyn_arg } ")" ;
dyn_arg          = ( "$path" | "$symbol" | "$timeout_ms" ) ":" expr ;

export_stmt      = "$export" [ ":" ] export_body
                 | "$export" ":" "$all" [ "{" category_list "}" ]
                 | "$reexport" ":" "{" reexport_item { "," reexport_item } "}" ;
export_body      = "{" ( category_block { ";" category_block } [ ";" ]
                       | flat_item { "," flat_item } [ "," ] ) "}"
                 | "[" flat_item { "," flat_item } [ "," ] "]" ;
category_block   = category ":" "{" cat_item { "," cat_item } [ "," ] "}" ;
cat_item         = ident [ "as" string ] | string ":" "true" ;
flat_item        = ident [ "as" string ] ;
category         = "$obj" | "$fn" | "$struct" | "$enum" | "$const" | "$var" | "$list" | "$tuple"
                 | "$dict" | "$set" | "$arr" | "$buf" | "$reg" | "$stmac" | "$ht" | "$queue"
                 | "$tree" | "$ll" | "$pl" | "$cl" | "$log" | "$sig" ;
category_list    = category { "," category } ;
reexport_item    = ident [ "as" string ] ;
```

Semantic constraints not expressible in the grammar: the `$properties` keys are validated against the bridge named by `$lang` (Section 3.5); `$checksum` is mandatory for `$url`; a `selector` of `.` requires either an `alias` (namespace form) or the absence of any name clash (unqualified form); `$reexport` items must have been introduced by an import in the same module. In a `vpi.vtra`, `$module: x;` declarations (existing statement) list the children and `$export` / `$reexport` define the package surface; the grammar is unchanged ([`modules-and-package-manager.md`](modules-and-package-manager.md) Section 10.1).

> **PENDING CONVENTION (R2-A4-14)**: five `$export` spellings occur in the documents (`$export { $cat: { a; b }; }`, `$export: { $cat: { a, b } }`, `$export: { a, b }`, `$export: [ a, b ]`, `$export: { "name": true }`). The grammar above accepts all of them; which one is canonical for `vetra fmt` and whether kind inference for flat lists (`$export: { a, b }`) is permitted for symbols whose kind is ambiguous is not decided. Proposed: canonical = categorized block, flat lists infer the kind from the declaration and are an error when a name is declared in more than one category. See `gaps/A4.md`.

---

# 3. POLYGLOT FOREIGN INTEROPERABILITY ($lang:$properties & $translate: true)

Vetra provides a built-in **Translational Engine** (`$translate: true`) that enables zero-boilerplate, zero-copy interop with foreign languages.

## 3.1 The Translation Property Descriptor Syntax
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

## 3.2 In-Depth Language Bridges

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

## 3.3 Zero-Copy Tensor & Memory Sharing (DLPack & $vmem)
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

## 3.4 Persistent Compilation Caching Architecture
To eliminate first-time compilation overhead during subsequent executions, translation artifacts are deterministically cached in `.cache/$translate/{hash}/`:
- **Cache Key**: `SHA-256(Source + Compiler Flags + Target Arch + Language Runtime Version)`.
- **Cached Artifacts**:
  - `bridge.so` / `bridge.dll`: Precompiled dynamic libraries.
  - `bridge.bc`: Optimized LLVM bitcode.
  - `symbols.map`: Precomputed symbol offsets and calling signatures.

## 3.5 Bridge Property Reference

Every `$lang:$properties{ ... }` descriptor is validated by the Translational Engine ([`translational-engine.md`](../engines/translational-engine.md)). Unknown keys for the selected `$lang` are `ERR_MOD_004` (`E_TRANSLATE_FAILED`) at descriptor-validation time, never silently ignored.

| Property | Applies to | Values (default) | Meaning |
| :--- | :--- | :--- | :--- |
| `$lang` | all | `"python"`, `"c"`, `"cpp"`, `"rust"`, `"julia"`, `"wasm"` (+ `"zig"` through the C ABI) | selects the bridge |
| `$run` | python, c, cpp, rust, julia | string | bootstrap statement(s) evaluated/compiled once per cache key (`import torch`, `#include <zlib.h>`, `use regex::Regex;`, `using Pkg`) or, for `wasm`, the module file |
| `$translate` | all | `true` / `false` (`true` required for bridges) | enables the translational engine; `false` means "load as an opaque native library" and requires an explicit `$extern` declaration |
| `$mode` | all | `native_transpile`, `jit_compile`, `ffi_direct`, `vm_bridge` (`jit_compile`) | execution strategy, see the table below |
| `$cache` | all | `true` / `false` (`true`) | persistent translation cache (Section 3.4) |
| `$opt` | c, cpp, rust, julia, wasm | `0`, `1`, `2`, `3`, `fast` (`2`) | optimisation level of the generated bridge |
| `$abi` | c, cpp, rust | `cdecl`, `stdcall`, `sysv64`, `win64`, `aapcs64` (target default) | calling convention of the generated stubs (matches `@abi(...)` on `$extern`) |
| `$gil` | python | `hold`, `scoped_release`, `disable` (`scoped_release`) | GIL management: `hold` keeps it for the whole call; `scoped_release` drops it around pure-native sections and re-acquires on callbacks into Python; `disable` requires a free-threaded CPython build (3.13t+) |
| `$flags` | c, cpp, rust | list of strings | extra compiler flags (`-O3`, `-march=native`, `-I/path`); part of the cache key |
| `$edition` | rust | `"2021"`, `"2024"` | Rust edition of the bridge crate |
| `$checksum` | `$url` source | `"sha256:<64 hex>"` (required) | archive integrity |

| `$mode` | Mechanism | Speed | Isolation | When to use |
| :--- | :--- | :--- | :--- | :--- |
| `ffi_direct` | stubs call the foreign symbol directly through its C ABI | native | none (shares address space) | C libraries, Rust `extern "C"` crates, hot paths |
| `native_transpile` | foreign source is translated to Vetra IR and compiled with the module | native + cross-language inlining | as Vetra | small, pure foreign kernels (C/Julia numerics) |
| `jit_compile` | foreign code compiled on first use, patched in through a trampoline | native after warm-up | none | large foreign dependencies where startup cost matters |
| `vm_bridge` | the foreign runtime (CPython, Julia, wasmtime) runs in-process; values are marshalled | runtime-dependent | VM sandbox (wasm: capability-based) | Python packages, WASM sandboxes, untrusted code |

## 3.6 Type Marshaling, Ownership & Error Mapping Across the Boundary

| Vetra type | C / C++ | Rust | Python | Julia | WASM (component model) | Copy? |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `i8`..`i64`, `u8`..`u64`, `f32`, `f64`, `bool` | `int8_t`..`uint64_t`, `float`, `double`, `_Bool` | same names | `int`, `float`, `bool` (range-checked into `Result`) | `Int8`..`UInt64`, `Float32/64`, `Bool` | `s8`..`u64`, `f32`, `f64`, `bool` | by value |
| `str` | `const char*` + length (`std::string_view`) | `&str` | `str` (UTF-8 validated, copy) | `String` | `string` | borrowed view (C/Rust), copy (Python/Julia/WASM) |
| `c"..."` (`&CStr`) | `const char*` NUL-terminated | `&CStr` | `bytes` | `Cstring` | n/a | borrowed |
| `[T]` / `Slice[T]` | `T*, size_t` / `std::span<T>` | `&[T]` | `memoryview` / `array` | `Vector{T}` view | `list<T>` | zero-copy where layout-compatible |
| `Arr[T:N]`, `$vec`, `$mat`, `$tensor` | `T[N]`, strided pointer + shape | `ndarray`/slice | NumPy / PyTorch (DLPack) | `Array{T,N}` | `list<T>` (copy) | **zero-copy** via DLPack for the tensor types (Section 3.3) |
| `Option[T]` | nullable pointer / `std::optional` | `Option<T>` | `None` / value | `Union{Nothing,T}` | `option<T>` | by value |
| `Result[T, E]` | out-parameter + status code | `Result<T, E>` | exception <-> `Err` | exception <-> `Err` | `result<T, E>` | by value |
| `$struct` with `@repr(C)` | `struct` | `#[repr(C)] struct` | `ctypes.Structure` | `struct` (isbits) | `record` | zero-copy for POD |
| `$handle[T]` (ASYNC result) | callback/future | `Future` | `asyncio.Future` | `Task` | `future<T>` / `stream<T>` | by reference |

Rules:
1. **Ownership**: a value passed *into* foreign code is borrowed for the duration of the call unless the descriptor declares a `$gil`/bridge-specific `$move`; a value returned from foreign code is owned by a Vetra `$vmem` allocation (tier `$tier2_dram` by default) and freed by Vetra, or is an *opaque foreign handle* whose finalizer (`__del__`, `Drop`, `free`) runs when the Vetra wrapper is dropped.
2. **Errors become values**: Python exceptions, Rust `Err`, C `errno`/negative returns and WASM traps are mapped to `Err(e)` of the bridge's error type; a foreign **panic/abort/segfault** inside `ffi_direct` code is undefined unless the call runs in a sandboxed `vm_bridge`; foreign panics that unwind across the stub abort the process (Rust `panic = abort` at the boundary), never unwind into Vetra frames.
3. **Threading**: foreign code may only call back into Vetra from threads attached through the bridge; a Python callback runs with the GIL held (`scoped_release` re-acquires).
4. **Lifetimes**: Rust references returned through the bridge carry a Vetra borrow-check token tied to the owning wrapper (borrow-checker lifetime synchronisation, [`memory-safety.md`](../engines/memory-safety.md)).

## 3.7 Execution Class & Safety of Foreign Calls

| Call kind | Execution class | Notes |
| :--- | :--- | :--- |
| `ffi_direct` call to a short, non-blocking C function | synchronous compute inside the calling routine (no scheduler interaction) | must be annotated `@nonblocking` (**PENDING R2-A4-17**) or the call is treated as potentially blocking |
| any foreign call not known to be non-blocking | `ASYNC`: executed on a dedicated `$tc` foreign-call ring (`$p1`), returns `$handle[T]`; the calling routine parks, the OS thread is *not* held | prevents a blocking C call (`read`, `sleep`, `pthread_join`) from stalling the Vetra worker |
| Python call with `$gil: hold` | `ASYNC` on the single GIL-holder ring | serialises all Python work; other routines continue |
| `vm_bridge` WASM call | `ASYNC` with fuel/epoch interruption: the VM yields back to the scheduler at epoch boundaries | bounded latency |
| first call of a `$lazy` / `$dynamic` foreign symbol | `ASYNC` (loading) + one `SYNC-GATE` (atomic publication of the patched call-site pointer) | see Section 4.5 |

Calling any foreign function outside an `$unsafe` boundary is allowed only for functions declared by a *translated* bridge whose signature was synthesised from checked headers/types; hand-written `$extern` declarations always require `$unsafe` (see "Unsafe Blocks & Raw C ABI FFI Declarations" below).

> **PENDING CONVENTION (R2-A4-17)**: the conventions do not say how a foreign function declares that it never blocks. Proposed `@nonblocking` (C: `__attribute__((leaf))` analogue; Rust: `#[ffi_const]`-like; Java JNI critical natives) and the default of `ASYNC` for unannotated foreign calls. See `gaps/A4.md`.

```vetra
at $env:$path::$lang:$properties{
    $lang: "c";
    $run: "#include <zlib.h>";
    $translate: true;
    $mode: ffi_direct;
    $abi: cdecl
} <- "zlib.h" get { "crc32" alias "c_crc32", "adler32" alias "c_adler32" }

$fn:"checksum_pair"(Slice[uint8] data) -> (uint32, uint32) {
    '''Both checksums through zlib; each foreign call is an ASYNC step on the foreign-call ring.'''
    $var: uint32 crc <- $await c_crc32(0, data.as_ptr(), data.len() as uint32);
    $var: uint32 adl <- $await c_adler32(1, data.as_ptr(), data.len() as uint32);
    $ret (crc, adl);
}

$test: "zlib_known_answers" {
    $std::testing::assert_eq(checksum_pair(b"123456789").0, 0xCBF4_3926);   # CRC-32 check value
    $std::testing::assert_eq(checksum_pair(b"123456789").1, 0x091E_01DE);   # Adler-32 of the same input
}
```

---

# 4. ADVANCED MODERN IMPORT PARADIGMS (NEW APPROACHES)

## 4.1 Lazy & Deferred Module Ingestion ($lazy)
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

## 4.2 Dynamic Runtime Ingestion ($dynamic)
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

## 4.3 Conditional & Platform-Gated Ingestion ($if)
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

## 4.4 Lexical Scoping & Namespace Isolation (@namespace)
To prevent symbol shadowing and name collisions in complex codebases, imports can be encapsulated within lexical blocks or dedicated `@namespace` declarations:

```vetra fragment
@namespace: ($name <- "CryptoScope") {
    at $env:$path::$installed <- "crypto-v1" get "Hasher" alias "FastHasher"

    $fn:"compute_hash"(string data) -> string {
        $ret FastHasher.digest(data);
    }
}

# "FastHasher" is completely invisible outside the CryptoScope namespace
```

## 4.5 `$lazy` / `$dynamic` Reference: Execution Class, Errors, ABI Check & Lifetime

| Property | `$lazy` (static, deferred) | `$dynamic` (runtime-selected) |
| :--- | :--- | :--- |
| Path / symbol known at | compile time (type-checked against the module interface) | run time (type validated against the embedded ABI layout hash) |
| Type of the binding | the module's declared symbol type | `Result[$handle[Module], DynImportError]` (unknown symbol type: accessed through the checked `Symbol[T]` returned by `module.get[T]("name")`) |
| Execution class | **`ASYNC`** load: the first use suspends the *routine* (not the OS thread) while a loader `$micro_routine` on the `$tc` `$p1` ring maps and relocates the library; the final publication of the patched call-site pointer is a **`SYNC-GATE`** (single atomic pointer store with release ordering, same class as a TLB/page-table commit) | **`ASYNC`**: `$import:$dynamic(...)` returns a `$handle` immediately; completion through `$intr`; `$timeout_ms` bounds the wait (default `5000`) |
| Concurrent first use | one loader wins (atomic once-initialisation, `OnceLock` semantics); all other routines park on the same load and observe the same result; no double load, no half-initialised view | each call is an independent load unless the path+hash is already resident (resident modules are reference counted) |
| Failure | `ERR_MOD_001` / `ERR_MOD_004` surfaced as `Err` of the first access (a `$lazy` symbol of a function type returns `Result` on first call only when the loader failed; otherwise the call is transparent) | `Err(DynImportError)` with kinds `NotFound` (`ERR_MOD_001`), `AbiMismatch`, `SymbolMissing` (`ERR_MOD_002`), `Timeout`, `TranslateFailed` (`ERR_MOD_004`) |
| ABI check | interface hash recorded at compile time must equal the loaded module's hash, otherwise `AbiMismatch` | `vetra_obj` layout hash compared before any symbol is bound; mismatch returns an `Err`, never undefined behaviour |
| Unload | when the last reference is dropped (reference counted, never while a routine is executing inside it) | explicit `module.close()` (`ASYNC`; refuses while references exist) |
| Security | content-hash / signature verification identical to eager imports | `$dynamic` additionally requires a capability token for the target path (`security-and-cryptography.md`); unsigned plugin loading is refused in `$release` unless the profile permits it |

Trampoline lifecycle (extends the four steps above): *unresolved* (stub points to the resolver) -> *loading* (resolver parked behind the once-gate) -> *patched* (call sites rewritten to the native address; the stub remains as the cold fallback) -> *unloaded* (stub re-armed to the resolver, call sites re-patched through the same gate). Stub memory is `$tier0_cache`-resident `.text.unlikely` code, 8 bytes per symbol on x86-64 and AArch64.

Upstream parity: Python `importlib.import_module` / `lazy` imports (PEP 690), Java `ServiceLoader` / `Class.forName` / `ModuleLayer`, C `dlopen` + `dlsym` (+ `RTLD_LAZY`), Windows `LoadLibrary` / delay-load imports, Rust `libloading`, Node `import()` -> Vetra `$lazy` (static) and `$dynamic` (runtime).

```vetra
$fn:"load_codec_plugin"(str plugin_path) -> Result[uint32, DynImportError] {
    '''Plugin loading with explicit failure handling; the routine parks (never blocks the thread) during load.'''
    $var: Module m <- $await $import:$dynamic(
        $path: plugin_path,
        $symbol: "vetra_codec_entry",
        $timeout_ms: 2000
    )?;
    $var: Symbol[CodecEntry] entry <- m.get[CodecEntry]("vetra_codec_entry")?;   # CodecEntry: function type fixed by the host's plugin ABI
    $ret Ok(entry(b"probe"));
}
```

> **PENDING CONVENTION (R2-A4-18)**: `DynImportError`, `Module`, `Symbol[T]`, `module.get`, and `module.close()` are not named in the conventions (only the `$import:$dynamic(...)` call and its three arguments are). Proposed API and error kinds as above. See `gaps/A4.md`.

---

# 5. EXHAUSTIVE EXPORT TAXONOMY & THE $export:$all ENGINE

The export system governs how modules publish their interfaces to other files, packages, and foreign runtimes. 

## 5.1 Export Principles & Visibility Rules
1. **Explicit Inclusion**: Only entities declared inside or matched by an `$export` directive are visible externally. All other symbols remain private to the module.
2. **Deterministic Hermeticity**: Attempting to import an unexported symbol produces a fatal compile-time error (`E_SYMBOL_NOT_EXPORTED`).
3. **The `$all` Convention**: `$all` is a declarative shorthand to export all symbols declared in the current file. `$all` strictly excludes symbols imported from external modules (preventing accidental transitive namespace pollution).
4. **Conditional Modality**: `$all` can be scoped to specific category subsets (e.g. `$export:$all{$fn, $struct}`).

## 5.2 The Complete 22-Category Export Taxonomy
Vetra categorizes all exportable constructs into an exhaustive 22-type taxonomy. Every category has strict semantic definition and compiler validation:

```json
{
   "$obj": "All class definitions, meta-classes, and instantiated singleton objects",
   "$fn": "All function declarations, async routines, generators, and method lambdas",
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

## 5.3 Deep Dive into Category Semantics & Concrete Export Examples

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
$fn: "fast_fourier_transform"([f64] samples) -> [f64] { ... }
$async $fn: "async_fetch"(string url) -> $handle[string] { ... }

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

A module that needs an enum owned by another module imports it and, when it is part of its public surface, re-publishes it with `$reexport` (Section 6.5); it does not declare a duplicate. Example reusing the standard `HttpStatus` (`$std::backend`, variants `Ok = 200`, `NotFound = 404`, `InternalServerError = 500`, ...):
```vetra
at $env:$path::$default <- "std.backend" get "HttpStatus"

$reexport: {
    HttpStatus
}
```

Exporting a *locally declared* enum uses the `$enum` key (for example `$export: { $enum: { Mode } }` for `$enum: Mode { Fast, Safe }`).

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

## 5.4 What Importers Receive: Per-Category Export Semantics

The 22 categories differ in *what crosses the module boundary*. "ABI-visible" means a layout/ABI hash participates in the compatibility check of Section 4.5 and in `vetra pkg` semver checking.

| Category | Importer sees | Mutability across the boundary | ABI-visible parts | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `$obj` | class/object type, its public members and traits; singleton instances as shared references | per member visibility; methods follow the receiver convention of `struct,classes-and-functions.md` | vtable layout of exported classes, member order for `@repr(C)` | non-inheritable `$_member` and non-callable `member_$` anti-dunder members are never visible |
| `$fn` | callable symbol with full signature (generics instantiated in the importer) | n/a | calling convention (`@abi`), parameter and return types, generic parameter list | exported `$routine` / `$micro_routine` / `$nano_routine` / `$pico_routine` keep their tier; the call site decides sync vs `ASYNC` use |
| `$struct` | field names, types, layout | fields per `$pub` modifiers | size, alignment, field offsets (`@repr`) | adding a field is a breaking change for `@repr(C)` structs |
| `$enum` | variants and discriminants; error enums also publish `@error_band` | immutable | discriminant values and underlying width (`: u16`) | renumbering variants is breaking; the registry rules of `error-handling-and-diagnostics.md` Section 8 apply |
| `$const` | compile-time value inlined in the importer | immutable | none (value is part of the interface) | changing the value is a semantic break; use `$static` for a link-time constant |
| `$var` | read access through a reference to the module's global; writes only if declared mutable and the importer has a capability | shared mutable global: synchronised via `$atomic`/`$sync` types, never torn | type, alignment, symbol name | exporting a mutable global is discouraged; prefer `$const` or an accessor `$fn` |
| `$list` `$tuple` `$dict` `$set` | the container instance (usually `$static` / immutable) | immutable unless exported through a `$sync` wrapper | element types, layout of the header | pre-allocated in `$tier2_dram`; importers share, never copy |
| `$arr` `$buf` `$reg` | typed view with bounds, tier tag and capability token | per capability (read-only / read-write) | element type, length, alignment, tier | cross-module transfer preserves borrow tokens (Section 9.1) |
| `$stmac` | state machine definition; instances are created by the importer | transitions are internal | the set of `$state_*` structs and their layout | every state is its own `$struct` (`E4001`); exporting a `$stmac` requires its state structs to be exported or `$pub(pkg)` (**PENDING R2-A4-13**) |
| `$ht` `$queue` `$tree` `$ll` | the container instance | concurrent containers are internally synchronised | node layout for `$ll`/`$tree` handles | exported `$queue` is also the carrier for `$chan` / `$deque` (Section 10) |
| `$pl` | pipeline definition (stages, latch layout, `$rob` size) | stage bodies are opaque | stage signatures, data-layout of latches | remote pipelines are serialised into binary symbol maps (Section 9.2) |
| `$cl`, `$log` | rule tables / logic programs | immutable once exported | rule encoding version | |
| `$sig` | DSP/stream pipeline definition | internal state private | sample type, block size, rate | |

Constructs that exist in the language but are **not named** in the 22-category taxonomy, and the category the documents place them in (all **PENDING R2-A4-13** because the taxonomy table does not list them):

| Construct | Placed under | Evidence |
| :--- | :--- | :--- |
| `$trait` | `$obj` ("interfaces, traits" in the `$obj` description) | Section 5.3.a text |
| `$cls` / `$class` | `$obj` | taxonomy |
| `$union` (untagged) | `$struct` | layout rules in `datatypes,buffers,registers-and-containers.md` |
| routines (`$routine` family) | `$fn` | Section 10 table |
| `$worker_pool`, `$tc`, `$rob` | `$obj` / `$struct` | Section 10 table |
| `$chan`, `$deque`, `$chan_ring` | `$queue` | Section 10 table |
| `$dec` decorators | `$obj` (decorator specs are objects) | `$@` resolution in Section 11 |
| `$ppl`, parametric `$param*` containers | `$pl` (for `$ppl`) / `$var` + container category for `$param*` | `containers-and-constants.md` |
| `$namespace` blocks | not exportable; export their contents | Section 4.4 |
| type aliases | `$const`-like compile-time symbols (category `$const`) | proposed |

> **PENDING CONVENTION (R2-A4-13)**: the 22-category taxonomy has no entry for `$trait`, `$union`, `$dec`, `$ppl`, `$param*` containers, type aliases or `$worker_pool`/`$tc`/`$rob`; the placement in the table above is inferred from the surrounding prose. Proposed: add `$trait`, `$union`, `$type`, `$dec`, `$ppl` as explicit categories (making the taxonomy 27 categories) or document the mapping normatively; and require exported `$stmac` state structs to be exported or `$pub(pkg)`. See `gaps/A4.md`.

Visibility modifiers beyond `$export`:

| Level | Spelling | Visible to | Rust | Java | C++ | Python | C |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| module-private | default (or leading `_` by convention) | the declaring module | private | `private` / package-private by file | unnamed namespace | `_x` (convention) | `static` |
| super-visible | `$pub(super)` | parent module only | `pub(super)` | n/a | n/a | n/a | n/a |
| package-visible | `$pub(pkg)` | every module of the same package | `pub(crate)` | package-private | non-exported | `_x` within the package | non-`static` in a private header |
| public | `$export` (the only way across a package boundary) | other packages | `pub` | `public` + `exports` | `export` | `__all__` | non-`static` + public header |

A `$pub(pkg)` or `$pub(super)` symbol that is re-exported through a public `$export` block is `ERR_MOD_501`-class visibility-leak (see the modules document, Section 6.2).

---

# 6. EXPORT DECLARATION MODALITIES & PATTERNS

## 6.1 Global Wildcard Export ($export:$all)
Exports every declared symbol across all 22 categories, excluding imported dependencies and private identifiers:
```vetra eol
# Exports every locally defined entity in the current module
$export:$all
```

## 6.2 Category-Filtered Wildcard Export ($export:$all{...})
Restricts the wildcard export to a defined subset of categories:
```vetra
# Exports all structs, functions, and state machines, but keeps variables and classes private
$export:$all{$struct, $fn, $stmac}

# Exports only constants and enums
$export:$all{$const, $enum}
```

## 6.3 Explicit Categorized Block Export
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

## 6.4 Export Aliasing & Public Renaming
Symbols can be renamed when exported to present a cleaner public API without modifying internal implementations:
```vetra
$fn: "_internal_radix_sort_impl"([i32] data) -> [i32] { ... }

$export: {
    $fn: {
        _internal_radix_sort_impl as "radix_sort"
    }
}
```

## 6.5 Transitive Re-Exports ($reexport & @export)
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

> **Note (naming rules)**: the spelling of identifiers (strict snake_case, ASCII only, at most 255 symbols, reserved `__` and `_Capital` forms) is defined in [`naming-and-identifiers.md`](naming-and-identifiers.md). The underscore visibility rules below are unchanged; a leading underscore keeps meaning only module-private.

## 7.1 The Single Underscore (`_`) Private Convention
- **Rule**: Any symbol whose identifier starts with a single underscore `_` (e.g., `_internal_counter`, `_compute_helper`) is considered module-private.
- **Behavior with `$all`**: `$export:$all` automatically skips all single-underscore symbols.
- **Explicit Export Behavior**: If a developer explicitly names a single-underscore symbol in an `$export` block, the compiler permits the export but emits a **weak warning**:
  `[WARN 401] W_EXPORT_PRIVATE_SYMBOL: Explicit export of private-convention symbol '_compute_helper'. Consider renaming to remove leading underscore.`

## 7.2 The Double Underscore (`__`) Forbidden Convention
- **Rule**: Identifiers starting with double underscores `__` (e.g., `__reserved_symbol`, `__internal_macro`) are strictly reserved for internal compiler intrinsics and are **strictly forbidden from export**.
- **Behavior with `$all`**: Ignored completely.
- **Explicit Export Behavior**: If a developer explicitly attempts to export any symbol starting with `__`, the compiler halts immediately with a fatal error:
  `[ERROR 501] E_FORBIDDEN_DUNDER_EXPORT: Fatal compilation error: Symbol '__reserved_symbol' uses forbidden double-underscore prefix and cannot be exported.`
- **Compliance Guarantee**: This rule guarantees zero dunder pollution across the public APIs of Vetra. For the complete specification governing Phase-0 engine-only `__xxx__` identifiers (`12`/`28`/`60` inner char width law, closed compiler registry, zero function/class exceptions) and class anti-dunder visibility markers (`$_` / `_$`), see [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).

## 7.2.1 Class Member `$_` / `_$` Anti-Dunder Visibility & Export Interaction
- Inside `$cls`, non-inheritable members start with **`$_`** (`$_member`, forbidden from `$iht` inheritance, `E0809`) and internal non-object-callable/non-copyable members end with **`_$`** (`member_$`, forbidden on object calls/copies, `E0810`)—combining as **`$_member_$`** rather than `__member__`.
- Both `$export:$all` and explicit `$export` enforce that any internal `__xxx` or Phase-0 engine `__xxx__` symbol halts immediately with **`ERR_MOD_501` (`E_FORBIDDEN_DUNDER_EXPORT`)** or **`E0805`–`E0808`**.

## 7.3 Comprehensive Compiler Diagnostics Matrix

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

## 7.4 Diagnostic Details, Symbolic-ID Rules & Fix-Its

The identifiers `ERR_MOD_001`..`ERR_MOD_501` and `WARN_MOD_401`..`WARN_MOD_403` are **symbolic ordinal ids** in the sense of [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) Section 8.9: they are names, not registry numbers, never appear as `@error_band` variants and never occupy `E####` numbers. The `E_...` / `W_...` identifiers in the first column are the stable diagnostic names shown in `--error-format=json`.

| Id | Typical message (abridged) | Primary span | Fix-it / note |
| :--- | :--- | :--- | :--- |
| `ERR_MOD_001` | `cannot resolve module "../parser/ast_nodes.vtra" (searched: local, workspace, installed, std)` | the locator string | lists each scope searched, nearest existing path, and `vetra pkg add` / `pkg.lock` hints; for hash mismatch prints expected vs actual digest |
| `ERR_MOD_002` | `symbol "Hasher" is not exported by "crypto-v1"; exported: Sha256, Blake3` | the `get` selector item | prints the module's exports, Levenshtein-nearest candidates, and whether the symbol exists but is `$pub(pkg)` or `_private` |
| `ERR_MOD_003` | `import cycle: a -> b -> c -> a` | the closing import | prints one shortest cycle; suggests extracting the shared symbols into a third module |
| `ERR_MOD_004` | `translation of "numpy" (python) failed` | the `$lang:$properties` descriptor | echoes the foreign compiler's stderr (truncated at 64 KiB), the cache key, and the failing phase (`$run`, header parse, link) |
| `ERR_MOD_501` | `cannot export "__reserved_symbol": names starting with "__" are compiler-reserved` | the export item | also raised for a duplicate export of one name (Additive `$export` section) and for a visibility leak of `$pub(pkg)` / `$pub(super)` symbols |
| `WARN_MOD_401` | `explicit export of private-convention symbol "_compute_helper"` | the export item | rename (drop the `_`) or remove from `$export` |
| `WARN_MOD_402` | `unused import "Sha256"` | the import statement | remove, or use `@warn.allow(unused_imports)` |
| `WARN_MOD_403` | `import "Matrix4x4" shadows local declaration` | the later of the two bindings | add `alias "..."` |

Severity control uses the lint machinery (`@warn.allow(...)`, `@error.deny(...)`, `--deny`, `--cap-lints`; Section 3.3 of the diagnostics document): warnings from dependency code are capped at `warn` (`--cap-lints`).

Machine-readable output (`--error-format=json`) contains, in illustrative shape, `{ "id": "ERR_MOD_002", "name": "E_SYMBOL_NOT_EXPORTED", "severity": "fatal", "span": {...}, "candidates": [...] }`; the numeric registry code field is absent for these symbolic ids by design.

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

### Phase-to-Work Mapping, Execution Class & Failure Semantics

| Transition | Work performed | Execution class | On failure (`$state_lifecycle_failed`) |
| :--- | :--- | :--- | :--- |
| `unresolved -> path_resolved` | scope search, integrity hash verification, remote fetch for `$git` / `$url` | **ASYNC**: file and network I/O run on the compiler's I/O ring (`io_uring`/IOCP); independent modules resolve in parallel | `ERR_MOD_001` |
| `path_resolved -> ast_parsed` | lex (comments `#`, `/? ?/`), parse, export-surface extraction, dependency discovery | CPU, parallel per module (no ordering constraint except DAG edges) | syntax error band `E0600`-`E0800`, lexical `E0001`-`E0299` incl. `E0812`/`E0813` |
| `ast_parsed -> translated_compiled` | native compile or foreign translation (`$lang` bridges) | native: CPU; bridges: **ASYNC** (external compiler/runtime subprocess) | `ERR_MOD_004` |
| `translated_compiled -> symbols_bound` | type-check exports against consumer expectations, bind names, shadowing/unused analysis | CPU | `ERR_MOD_002`, warnings `WARN_MOD_402`/`403` |
| `symbols_bound -> module_ready` | link, LTO, trampoline generation, cache write (`.vdep`, bridge artifacts) | CPU + **ASYNC** background cache writes (never blocks codegen) | link error (toolchain band `E9200`-range) |

Invariants: (1) a module is in exactly one state per build; (2) a module never reaches `module_ready` before every module in its import closure is `module_ready` (the DAG order), except `$lazy`/`$dynamic` edges which are deferred to run time; (3) `lifecycle_failed` is terminal and propagates: all modules that import a failed module are marked failed with a "dependency failed" note rather than compiled; (4) the FSM is deterministic: the same inputs yield the same transition sequence regardless of parallel scheduling because state changes are committed in topological order.

---

# 9. INTEGRATION WITH MEMORY SAFETY & DISTRIBUTED PLATFORMS

## 9.1 Unified Virtual Memory ($vmem) Integration
Imported buffers (`$buf`) and arrays (`$arr`) integrate seamlessly with the 256-bit universal addressing model defined in [`memory-safety.md`](../engines/memory-safety.md):
- When a module exports a `$buf` or `$arr`, the exported reference contains:
  1. Base 256-bit universal virtual address pointer (operating in compact 64-bit mode by default).
  2. Memory tier binding (`$tier0_cache` through `$tier5_storage`).
  3. Linear memory safety bounds and borrow-check lifetime capability tokens.
- Cross-module buffer transfers preserve memory safety invariants: borrow-checker tokens guarantee zero double-free, zero use-after-free, and race-free concurrent reading across module boundaries.

## 9.2 Distributed & Heterogeneous Node Export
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

# 10. MULTI-SCALE ROUTINE, WORKER POOL & CHANNEL EXPORT TAXONOMY

Within the 22-category `$export` specification, multi-scale concurrency primitives, pipelines, and `$tc` governors publish cleanly under canonical module keys without introducing fragmented export namespaces:

| Language Construct | Canonical `$export` Category | Export Example |
| :--- | :--- | :--- |
| **`$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine`** | **`$fn`** | `$export: { $fn: { "session_orchestrator": true, "decode_hdr": true }; }` |
| **Pipelined DAGs (`$pl`), `$pipelining: serial / parallel`** | **`$pl`** | `$export: { $pl: { "bulk_pkt_superscalar": true }; }` |
| **`$worker_pool`, `$traffic_controller` (`$tc`), `$rob`** | **`$obj`** / **`$struct`** | `$export: { $obj: { "packet_fabric_pool": true, "bulk_fabric_tc": true }; }` |
| **Typed `$chan[T]`, `$deque[work_steal]`, `$chan_ring[T]`** | **`$queue`** | `$export: { $queue: { "ingress_ch": true, "worker_local_dq": true }; }` |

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

# 11. `$default` PRELUDE FOR `$std::routines` & `$@` DECORATOR SYMBOL RESOLUTION

The Standard Multi-Scale Routines, Pipelines & Traffic-Controller Library (`std.routines` / `$std::routines`, defined in [`std-routines-library.md`](../std/core/std-routines-library.md)) is embedded directly into Vetra's **`$default`** standard library scope:

- **Explicit Wildcard / Selective Ingestion**:
  ```vetra
  at $env:$path::$default <- "std.routines" get .
  at $env:$path::$default <- "std.routines.pipeline" get "ParallelSuperscalarPipeline" alias "SupPipe"
  ```
- **Implicit `$@` Prelude Resolution**: Any identifier placed after the `$@` Python-style decorator operator (e.g., `$@ TrafficControllerGovernor(...)`, `$@ pl_parallel_superscalar_rob_8w`, `$@ async_routine(...)`) resolves in local scope first and then automatically against `$default` (`$std::routines::*`).
### `$std::decorators` in `$default` Standard Library
- [`std-higher-order-functions-library.md`](../std/core/std-higher-order-functions-library.md) (`std.decorators` / `$std::decorators`) is also embedded directly inside Vetra's **`$default`** standard library prelude:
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
### Core Standard Library Coverage (`std-*-library.md` / `$std::*` / `$std:$file:*` / `$default` — 129 specs in 13 folders)

All compiler-embedded standard library specifications live under `docs/std/<group>/` and are ingested from `$default`. The table lists, per group, every spec (file stem without `-library.md`) and the public module names and aliases the specs register. The long per-package API inventories formerly repeated here are owned by the individual specs; only the module/alias names relevant to import resolution are kept.

| Group (`docs/std/...`) | Specs | Module names / aliases resolved from `$default` |
| :--- | :--- | :--- |
| `core` (33) | `std-algo`, `std-clib`, `std-collections`, `std-collections`, `std-compress`, `std-concepts-and-traits`, `std-concurrency`, `std-decorators`, `std-encoding`, `std-errors-and-exceptions`, `std-exceptions`, `std-flowchart`, `std-fs`, `std-functional-dataclasses`, `std-future-typing-annotations`, `std-generics-and-templates`, `std-hash`, `std-hooks`, `std-io`, `std-iterators-and-algorithms`, `std-mem`, `std-memory-ops-and-casting`, `std-memory-resources`, `std-profiler`, `std-regex`, `std-routines`, `std-serialization-and-marshal`, `std-stl-containers`, `std-streams`, `std-strings-and-format`, `std-sync`, `std-time`, `std-utilities` | `$std::algorithms` / `$std::iter`, `$std::clib`, `$std::collections` (+ `::abc`), `$std::compress` (`zlib`/`gzip`/`bz2`/`lzma`/`zstd`), `$std::concepts` / `$std::traits`, `$std::concurrency`, `$std::decorators`, `$std::encoding` (`base64`/`binascii`/`codecs`/`cbor`), `$std::errors`, `$std::except`, `$std::fs` (`pathlib`/`glob`/`shutil`/`tempfile`/`FileLock`), `$std::dataclasses` / `$std::functools` / `$std::itertools` / `$std::contextlib` / `$std::abc` / `$std::copy` / `$std::weakref` / `$std::inspect` / `$std::enum`, `$std::future` / `$std::typing` / `$std::annotations` / `$std::types`, `$std::generics` / `$std::templates`, `$std::hash`, `$std::hooks`, `$std::io` (`IOBase`/`BytesIO`/`StringIO`/`mmap`/`DefaultSelector`), `$std::mem`, `$std::memops` / `$std::cast`, `$std::memory` (`pmr`), `$std::profiler`, `$std::regex`, `$std::routines`, `$std::serialization` / `marshal`, `$std::stl`, `$std::streams`, `$std::strings` / `$std::format`, `$std::sync`, `$std::time`, `$std::util` |
| `math` (17) | `std-advanced-math`, `std-advmath-calculus-limits`, `std-advmath-combinatorics-prob`, `std-advmath-diffeq`, `std-advmath-geometry-fields`, `std-advmath-roots-optimize`, `std-advmath-series-approx`, `std-control`, `std-linalg-decompositions-solvers`, `std-linalg-polynomials`, `std-linalg-tensors`, `std-linalg-vectors-matrices`, `std-math`, `std-matrix-tensor`, `std-numerics`, `std-signals`, `std-transforms` | `$std::math`, `$std::numerics`, `$std::advmath` (SciPy parity: `limits`/`integrate`/`diff`/`spatial`/`diff_eq`/`roots`/`optimize`/`odr`/`series`/`interpolate`/`special`/`stats`/`cluster`), `$std::linalg` (aliases `$std::numpy` / `$std::torch`), `$std::tensor`, `$std::control`, `$std::signals`, `$std::transforms` |
| `ml-dl` (15) | `std-dataloader-and-tensordata`, `std-dl-data-amp-distributions`, `std-dl-distributed-compiler-deploy`, `std-dl-domains-vision-text-audio`, `std-dl-layers-functional`, `std-dl`, `std-dl-optimizers-schedules`, `std-ml-eval-pipelines-datasets`, `std-ml`, `std-ml-linear-svm-neighbors`, `std-ml-preprocessing-features`, `std-ml-trees-ensembles`, `std-ml-unsupervised-manifold`, `std-model-format-and-serialization`, `std-quantization-compression` | `$std::dl` (aliases `$std::tf`, `$std::keras`; built on the 9 parametric containers and `$ppl`), `$std::ml` (alias `$std::sklearn`), `$std::data`, `$std::model` (`save_vts`, `load_vtm`, ...), quantization |
| `db` (5) | `std-dataframe`, `std-db`, `std-db-nosql`, `std-db-orm`, `std-db-sqlalchemy` | `$std::dataframe` (alias `$std::pandas`), `$std::db` (DB-API 2.0 drivers), `$std::sqlalchemy`, `$std::orm`, `$std::nosql`, `$std::sqlite` / `$std::shelve` / `$std::dbm` |
| `file` (12) | `std-file-archive-bundle`, `std-file-csv-tsv`, `std-file-excel`, `std-file-external-store-formats`, `std-file-json-jsonl`, `std-file-media-formats`, `std-file-parquet-arrow`, `std-file-pdf-docx`, `std-file-sqlite-hdf5-binary`, `std-file-text-markdown`, `std-file-xml-html`, `std-file-yaml-toml-ini` | `$std:$file:csv`, `json`, `excel`, `textdoc`, `config`, `markup`, `columnar`, `office`, `archive`, `binaryfmt`, `media`, `stores` |
| `crypto` (9) | `std-crypto`, `std-crypto-dh-ecc`, `std-crypto-hash-kdf`, `std-crypto-math-rng`, `std-crypto-pq-protocols`, `std-crypto-symmetric`, `std-crypto-x509-pki`, `std-crypto-zk-mpc-fhe`, `std-ssl-tls` | `$std::crypto` (+ `::x509`), `$std::ssl` (aliases `$std::openssl`, `$std::net::tls`, `$std::certifi`) |
| `net` (4) | `std-browser-scraping`, `std-http-client`, `std-net-automation`, `std-net` | `$std::net`, `$std::net::automation`, `$std::http` (`Requests`/`HTTPX`/`urllib3`), `$std::browser` (`Playwright`/`Selenium`/`Scrapy`) |
| `graphs` (3) | `std-graph-tree`, `std-graphs-algorithms`, `std-trees-containers` | `$std::graph` (aliases `$std::networkx` / `$std::igraph` / `$std::graphs`, `::io`, `::gen`), `$std::tree` |
| `graphics-flow` (2) | `std-disp`, `std-graphics` | `$std::disp`, `$std::graphics` |
| `science` (7) | `std-science` and six domain specs (`mechanics-kinematics`, `electrodynamics`, `thermodynamics`, `electrical-powersystems`, `optics`, `quantum`) | `$std::science` |
| `systems` (9) | `std-bus`, `std-daemon`, `std-driver`, `std-engine`, `std-firmware`, `std-interrupts`, `std-kernel`, `std-process`, `std-simd` | `$std::bus`, `$std::daemon`, `$std::driver`, `$std::engine`, `$std::firmware`, `$std::interrupts`, `$std::kernel`, `$std::process`, `$std::simd` |
| `backend` (6) | `std-backend`, `std-backend-api`, `std-backend-desktop`, `std-backend-fullstack`, `std-backend-orm-auth`, `std-backend-workers` | `$std::backend` |
| `devtools` (7) | `std-devtools`, `std-devtools-cli`, `std-devtools-firmware`, `std-devtools-gui`, `std-devtools-sysdev`, `std-devtools-tui`, `std-devtools-webui` | `$std::devtools` |

The native [Tensor Engine](../engines/tensor-engine.md) contributes the prelude operators `@`, `@*`, `@@`, `*@`, `$matmul`, `$elemul`, `$tprod`, `$dotprod`, `$eigval`, `$eigvec`, `$diagconv`, `$einsum` (equations parsed through the [Regex Parser Engine](../engines/regex-parser-engine.md)) without an explicit import. The 16 non-standard `lib-*` specs (`docs/non-std/net`, `sys`, `virt`) are **not** in `$default`; see the next subsection.

Representative ingestion statements (one per area; every spec above is addressable the same way):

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

# 12. LINEAR ALGEBRA, TENSOR & POLYNOMIAL PRELUDE AUTO-IMPORTS & EXPORTS

The native mathematical containers and algebraic operators ([`containers-vector,matrix,tensor-and-polynomials.md`](containers-vector,matrix,tensor-and-polynomials.md)) are registered directly in the language prelude and automatically available across all modules:

| Symbol / Construct | Prelude Status | Module Export Capability | Semantic Action |
| :--- | :--- | :--- | :--- |
| **`$vec`**, **`$mat`**, **`$tensor`** | Auto-imported in `$default` | Re-exportable via `$export: [$vec, $mat, $tensor]` | First-class vector, matrix, and multidimensional tensor containers. |
| **`$poly`** | Auto-imported in `$default` | Re-exportable via `$export: [$poly]` | Dual-basis algebraic polynomial container with Euclidean and FFT operations. |
| **`@`, `@*`, `@@`, `*@`, `%*`** | Universal Prelude Operators | Inherent compiler grammar | Matrix product, Hadamard, Kronecker, inner/dot, and vector cross product. |
| **`$eigval`, `$eigvec`, `$diagconv`, `$einsum`** | Universal Prelude Keywords | Re-exportable via `$export` | Intrinsic spectral eigensolvers, virtual diagonal view, and Einstein summation. |
| **`$deriv`, `$integ`, `$roots`** | Universal Prelude Keywords | Re-exportable via `$export` | Formal polynomial calculus and companion matrix root solvers. |

```vetra eol
# Consuming and re-exporting linear algebra and polynomial pipelines
$module: quantum_simulation_pipeline

$import: $std::linalg
$import: $std::tensor

$fn: "hamiltonian_evolution"($mat[cmplx-f64, 4, 4] H, $vec[cmplx-f64, 4] psi0, f64 dt) -> $vec[cmplx-f64, 4] {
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

# 13. FFI BOUNDARIES, CROSS-LANGUAGE COMPARISON & EDGE CASES

## 13.1 Cross-Language Module Import/Export Comparison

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

## 13.2 Edge Cases & Resolution Guarantees
1. **Circular Imports**: Inter-module circular `$import` graphs are rejected at compile time (unlike `__par_dep__`, which only resolves forward declarations *within* a single module).
2. **`$export:$all` Filtering**: `$export:$all` exports all top-level user symbols except `_single_underscore` private symbols, `__xxx` internal compiler prefixes, and `__xxx__` Phase-0 engine dunders (attempting to explicitly export `__xxx__` raises `ERR_MOD_501`).
3. **`$lazy` Thread-Safety**: First invocation of a `$lazy` trampoline uses lock-free atomic once-initialization (`OnceLock` semantics) so concurrent `$routine`s never double-load or observe half-initialized module state.
4. **ABI & Signature Mismatch on `$dynamic`**: Dynamic module loading verifies the embedded `vetra_obj` ABI layout hash before binding symbols, returning a structured `Result` error rather than UB on mismatch.

5. **Diamond imports**: if `a` and `b` both import `c`, `c` is parsed, compiled and initialised exactly once; both see the same symbols and the same `$static` data (one instance per package version; two majors coexist as two instances).
6. **Re-exported private dependency types**: if an exported `$fn` signature mentions a type from a dependency that is not itself re-exported, the compiler emits `ERR_PKG_029`-class "private dependency in public API" (modules document) unless the dependency is declared `public: true`.
7. **Name collisions on glob import**: `get .` (unqualified) of two modules exporting the same name is an error at the *use site* (ambiguity), not at the import, so unused collisions are harmless; qualified namespace ingestion never collides.
8. **Conditional imports and unused warnings**: an import inside an untaken `$if` is not analysed, so it produces neither `WARN_MOD_402` nor resolution errors; the module is not loaded.
9. **Case sensitivity**: locators are compared byte-wise (case-sensitive, NFC-normalised); on case-insensitive filesystems two paths differing only in case are rejected as ambiguous (`ERR_MOD_001`).
10. **Symlinks and path escapes**: a local import whose real path leaves the package root is rejected unless the target is a declared `$workspace` member or `$patch` path (prevents `../../etc/passwd`-style capture of arbitrary files).
11. **Determinism**: the order in which `$export` symbols appear in binary symbol maps is lexicographic by mangled name, so exported-interface hashes are stable across builds.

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

### Migration Table: Import/Export Idioms -> Vetra
| Source idiom | Language | Vetra |
| :--- | :--- | :--- |
| `#include <stdio.h>` | C | `$import: $std::clib::stdio;` (or `$std::io`) |
| `#include "mylib.h"` + link `-lmylib` | C/C++ | `at $env:$path::$lang:$properties{ $lang: "c"; $run: "#include \"mylib.h\""; $translate: true } <- "mylib.h" get .` |
| `import std;`, `export module m;` | C++20 | `$import: $std::...;`, `$export { ... }` |
| `import java.util.List;` / `module-info.java: exports pkg;` | Java | `$import: $std::collections::{List};` / `$export` |
| `import numpy as np` | Python | `$import: $std::linalg as np;` (alias `$std::numpy`) |
| `from x import y as z` | Python | `$import: x::{y as z};` |
| `__all__ = ["f", "g"]` | Python | `$export { $fn: { f, g }; }` |
| `importlib.import_module(name)` | Python | `$import:$dynamic($path: name, $symbol: ...)` |
| `use crate::a::{b, c};` | Rust | `$import: a::{b, c};` |
| `pub use a::B;` | Rust | `$reexport: { B }` |
| `pub(crate)` | Rust | `$pub(pkg)` |
| `extern crate foo;` / `Cargo.toml [dependencies]` | Rust | `$installed` + `registrar.pkg.yml` |
| `mod foo;` (file module) | Rust | `$module: foo;` + `src/foo.vtra` ([`modules-and-package-manager.md`](modules-and-package-manager.md)) |
| `extern "C" { fn f(); }` | Rust/C++ | `$extern: "C" { $fn: "f"() -> ...; }` inside `$unsafe` use |
| `dlopen` / `dlsym` | C | `$import:$dynamic(...)` |
| `require`, `import()` | Node | `$lazy`, `$dynamic` |

## 13.3 Testing & Cross-Links
- **Testing**: Test `ERR_MOD_501` on `__xxx__` export, `$export:$all` exclusion of `_private`, cyclic import rejection, and `$lazy` concurrent first-call initialization.
- **Cross-Links**:
  - Package manager & `registrar.pkg.yml`: [`modules-and-package-manager.md`](modules-and-package-manager.md)
  - Dunder & anti-dunder export rules: [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md)
  - Translational polyglot engine: [`translational-engine.md`](../engines/translational-engine.md)
- Directory packages (`vpi.vtra` facade, resolution, visibility, init order): [`modules-and-package-manager.md`](modules-and-package-manager.md) Section 10
