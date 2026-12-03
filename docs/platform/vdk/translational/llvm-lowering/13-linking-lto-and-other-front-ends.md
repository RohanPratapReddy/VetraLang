# 13. Linking, LTO and other front ends

## 13.1 Translation-link

Plain VBF stores no symbol names; imports are `(module core_hash, export ordinal)` or entries of closed native namespaces ([`vbf/4`](../../../vbf/4-pools-types-and-symbol-tables.md) Section 8). Therefore symbol resolution happens **before** the module is written.

| An external symbol is satisfied by | Result |
| :--- | :--- |
| another module of the request | merged into one output module (default), following chapter 4 |
| a previously translated VBF module named in the link environment (name to `core_hash` and ordinal) | `IMPI` import |
| the pinned C library or a foreign object listed in the link environment | L0 stub: a boundary entity with `ABI_C` and an `FTYP` signature, as the C and C++ set binds libraries ([`../c-and-cpp-lowering/8-libraries-and-foreign-calls.md`](../c-and-cpp-lowering/8-libraries-and-foreign-calls.md)) |
| the closed `frt_llvm_*` table (personality support, mathematical functions) | `FRIT` import |
| nothing | `ERR_LLVM_SYMBOL_UNRESOLVED`. Names are never looked up at run time |

A symbol resolves by name **and** signature. Since IR pointers are untyped, signature equality is weak evidence: where the link environment carries a foreign type description, it is compared too.

## 13.2 LTO

| Input | Handling |
| :--- | :--- |
| full LTO bitcode | ordinary modules; the request lists them all and they merge |
| ThinLTO bitcode | same module content plus summaries; summaries are ignored, no cross module importing or promotion is performed |
| distributed ThinLTO index files | R |
| modules already merged by `llvm-link` or an LTO plugin | one input |
| internalisation | symbols not in the request's export list become non exported; this is the only whole program step |
| optimisation at link time, devirtualisation, dead stripping by type metadata | not done. VBF dead entity elimination applies |
| control flow integrity built on LTO (`llvm.type.test`, `type.checked.load`) | R |

Provider linking (`llvm-link`, LLV-P05) is an option for requests that need LLVM's exact linking behaviour; the default merge is done in Vetra, one module's declarations at a time.

## 13.3 Other front ends through LLVM

The path accepts IR from any producer, but acceptance depends on **which constructs the producer emits**. The table is by reasoning from known producer conventions; only clang was run.

| Producer | Through this path | Typical blockers | Direct path, preferred |
| :--- | :--- | :--- | :--- |
| clang C, C++ | works for the supported subset | inline assembly in system headers, target intrinsics from vectorisation | C and C++ set (`lang_id` 1, 2): keeps source semantics, `$dev` overflow traps, names, templates |
| rustc (`--emit=llvm-bc`) | cleanup unwinding and ordinary code | LLVM version skew with the pin, Rust ABI between crates (closed set needed), intrinsics, inline assembly in `std` | Rust set (`lang_id` 5, [`../rust-lowering/0-index.md`](../rust-lowering/0-index.md)), which itself rejects LLVM IR as its input |
| flang (Fortran) | numeric kernels | runtime library calls, array descriptors stay opaque | engine Fortran section (`lang_id` 18) |
| Zig (`-femit-llvm-bc`) | ordinary code | target intrinsics, assembly | engine Zig section: C back end route (`lang_id` 16) |
| Swift | little: `swiftcc`, `swifterror`, async coroutines, Objective-C runtime | most programs refused | none; Swift is an extension candidate |
| Julia | little: address spaces 10 to 13, GC transitions, non integral pointers | refused | engine Julia section (`lang_id` 17) |
| GHC | `ghccc` closed code only | tables next to code (`prefix` data) | none |
| D (LDC), Nim, Crystal, other native compilers | ordinary code | their runtimes as foreign libraries, GC statepoints | none |
| Go | Go's own compiler emits no LLVM IR; `gollvm` and TinyGo do | stacks, goroutines | Go set (`lang_id` 6) |
| MLIR based (Triton, Mojo, tensor compilers) | after lowering to LLVM IR, if CPU and free of target intrinsics | GPU targets refused in the first phase | engine GPU parts |
| OpenCL C, CUDA, HIP | GPU: sealed only | | engine GPU parts |
| JIT producers that generate IR at run time | build time only | no translation of run time generated strings | |
| WebAssembly producers | wasm is its own input | | engine wasm reader (`lang_id` 11) |

**Rule.** Where a direct language path exists, the engine never switches to this path on its own (no silent mode change, translational-engine Section 3.1). A user selects `$lang: "llvm_ir"` explicitly, and what is lost is stated: source level semantics of undefined behaviour, original names beyond symbol names, language constructs, idiom preserving emission.

## 13.4 Relation to the `bridge.bc` route of the engine

Translational-engine Section 2 builds `bridge.bc` beside native objects and mentions a bitcode lifter that imports small leaf functions into VIR. This set can be the specification of that lifter's accepted subset: integer, float, memory and call instructions with the refinement rules of chapter 6. The lifter must refuse everything this set refuses.

## 13.5 Reverse direction

Emitting LLVM IR from VBF is the compilation engine's interchange option (`--emit=llvm-ir`) and is not part of this set. A round trip IR to VBF to IR is **not** an identity: flags, metadata and target shapes are gone.
