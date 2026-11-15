# VBF LIBRARIES, MODULES AND LINKING

- **NOTE**: This file defines how VBF modules form libraries: what a module is, how versions and hashes identify it, how imports bind to exports at lowering time, the **VBF link** operation that merges several modules into one (for whole-program lowering and for shipping small modules together), and how VBF relates to `.vlib` metadata and the package manager. Status: **DESIGN**.
- **NOTE (sources)**: module resolution and versioning at run time: [`../vre/3-module-discovery-resolution-and-versioning.md`](../vre/3-module-discovery-resolution-and-versioning.md); package manager and `pkg.lock`: [`../../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md); imports and exports: [`../../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md); linker: [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 9.4; `.vlib` and `.vdep`: Section 3.7 of the same document.

## Table of Contents

1. [Module and Library Defined](#1-module-and-library-defined)
2. [Identity: Name, Version, Hash](#2-identity-name-version-hash)
3. [Relation to `.vlib`, `.vdep` and the Package Manager](#3-relation-to-vlib-vdep-and-the-package-manager)
4. [Binding Imports to Exports](#4-binding-imports-to-exports)
5. [Generic Code and Instantiation](#5-generic-code-and-instantiation)
6. [VBF Link: Merging Modules](#6-vbf-link-merging-modules)
7. [Initialization Order](#7-initialization-order)
8. [Cross-Compilation With Libraries](#8-cross-compilation-with-libraries)
9. [Cross-Links](#9-cross-links)

---

# 1. Module and Library Defined

| Term | Definition |
| :--- | :--- |
| module | one `.vbf` file |
| library | a set of modules published together under one package name and version; a library module has the `LIBRARY` flag (no entry function) |
| program | a module with an entry function, plus the modules it imports |
| link unit | the set of modules lowered together for one target |
| standard library | the `$std` modules, shipped as VBF in the VDK for cross-lowering and as lowered objects in the VRE ([`../vre/4-standard-library-as-shipped.md`](../vre/4-standard-library-as-shipped.md)); `$std` is never shadowed ([`../vre/3-module-discovery-resolution-and-versioning.md`](../vre/3-module-discovery-resolution-and-versioning.md) Section 4) |

A multi-module container (a `.jar` analogue) is **not** defined by the VBF set; it is **R6-VVM-04** ([`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 12). VBF modules are exchanged as separate files or inside the seal container's sections (one `VBF_MODULE` per container, [`../seal/3-container-format.md`](../seal/3-container-format.md)); a package archive of modules is a package-manager concern.

# 2. Identity: Name, Version, Hash

| Facet | Where | Use |
| :--- | :--- | :--- |
| name | `META.name` (path) | the module path used by `$import` and `IMPT.module` |
| version | `META.ver_major/minor/patch` | the semantic version of the library at build time |
| content identity | `core_hash` | pins, caches, attestation, seal binding |
| interface identity | `interface_hash` (derived, [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 5) | compatibility of a replacement module |

The package manager resolves **names and versions** (minimal version selection, `pkg.lock`) at build time; the VRE resolves modules by name at run time with its ordered search roots. VBF adds the **hash pin**: an import may record the `core_hash` of the exact module it was built against (`PINNED`). Rules:

| Situation | Behaviour |
| :--- | :--- |
| import without pin | bound by name (and version policy of the resolver) to any module whose exports satisfy the import's type |
| import with pin | bound only to a module with exactly that `core_hash`; otherwise `ERR_COMP_LINK_UNDEFINED_SYMBOL` with the pin named |
| two modules of the same name in one link unit | rejected (`ERR_COMP_LINK_DUPLICATE_SYMBOL`) unless identical hashes (then deduplicated) |
| a library updated in a patch release | its `core_hash` changes; pinned importers keep the old module available (side-by-side, [`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) Section 5) or are rebuilt |
| `$std` | importers of `$std` need the runtime's digest declaration check (VRE document); a pin on a `$std` import is allowed and then checked against the runtime's declared digest |

# 3. Relation to `.vlib`, `.vdep` and the Package Manager

| Artifact | Content | Relation to VBF |
| :--- | :--- | :--- |
| `.vlib` | metadata plus objects for `$import` (compilation engine Section 3.7) | carries the **interface** a consumer type-checks against and, for source builds, the generic templates; a VBF-only library has no consumer type checking and therefore needs the `.vlib` only for source-level consumers |
| `.vdep` | import-closure record | lists the modules of a build by name, version, `core_hash`; sufficient to reproduce a link unit |
| `registrar.pkg.yml`, `pkg.lock` | package manifest and lock | lock records per dependency the content hash; a VBF library's `core_hash` is the natural content hash for the lock of a VBF-distributed dependency (**PENDING CONVENTION (R8-VBF-25)**: the lock's hash is currently a package archive hash) |
| registry | package archives, signatures, transparency log | a package may contain `.vlib` plus `.vbf` per module; signing of archives is the registry's ([`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) Section 10) |

A VBF module is **not** a source of API documentation or type information for other languages' tools; bindings are generated from `.vlib` interface data or source.

# 4. Binding Imports to Exports

Binding happens at lowering or VBF-link time, per link unit:

| Step | Rule |
| :-: | :--- |
| 1 | collect the exports of every module in the link unit: `(module path, symbol path) -> (kind, type structure)` |
| 2 | for each import `(module, name, kind, type)` find the export with the same path and kind; structural equality of types is required (the `fn` types must be equal parameter by parameter and result by result); a mismatch is `ERR_COMP_LINK_UNDEFINED_SYMBOL` naming the type difference |
| 3 | an unresolved **weak** import (`WEAK`) binds to the null address; a call through it is a defined trap of the lowering (reason `unreachable`) |
| 4 | a native import (kind 2) binds to the host table by `(namespace, name)`; arity, result count and capability class must agree (the VVM rule, [`../vvm/8-native-interface-and-system-call-bridge.md`](../vvm/8-native-interface-and-system-call-bridge.md)) |
| 5 | a `PINNED` import also requires the matching `core_hash` |
| 6 | exports not reachable from the entry or from the link unit's declared roots may be removed by dead-code elimination in a link-time optimization (`--gc-sections` semantics at module level) |

Symbol visibility: only `EXPT` entries are visible; internal functions and globals have no names and cannot be imported.

# 5. Generic Code and Instantiation

Version 1 carries only **instantiated** (monomorphic) code. A generic function exported by a library therefore exists in the module only for the instantiations that **the library itself uses** or that were requested at library build time (for example the instantiations for the types of the standard library). A consumer that needs a new instantiation of a library generic must have the library's source or its generic `.vlib` template. Consequences: a VBF-only distribution of a generic library supports only the shipped instantiations. A generic-capable profile (MIR with unresolved type parameters, instantiated at lowering) is **PENDING CONVENTION (R8-VBF-02)**; it would require a second type-table tag family for type parameters, a constraint section, and verifier rules for generic bodies.

# 6. VBF Link: Merging Modules

`vbf link` (proposal, [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md)) merges the modules of a link unit into **one** canonical VBF module. Use cases: shipping small modules together (removes the fixed overhead of [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) Section 3), whole-program lowering with cross-module optimization (the compilation engine's link-time optimization works on merged SSA, Section 4.10), and producing the single portable payload of a sealed container.

| Step | Operation |
| :-: | :--- |
| 1 | read and verify all inputs (safe level) |
| 2 | build the combined **name** pool (union, sorted), **type** table (structural union), **constant** pool and **data** blobs (union with dedup) |
| 3 | resolve imports against exports within the set (Section 4); resolved imports become direct references to merged `FUNC`/`GLOB` entries; unresolved imports stay imports of the merged module |
| 4 | apply weak and duplicate rules: two strong exports with equal path are `ERR_COMP_LINK_DUPLICATE_SYMBOL`; a weak definition yields to a strong one; two weak ones keep the first in input order |
| 5 | merge variant sets: sets with the same function identity are unioned; predicates deduplicated |
| 6 | choose the exports of the merged module (all exports of the inputs, or those named by `--export`), the entry (the program module's entry) and the `META` (name from `-o`/`--name`, version from `--version`, the **minimum** feature set, the **strictest** specialization of the inputs; incompatible specializations are an error) |
| 7 | optionally run a link-time cleanup: dead-function removal from the roots; identical-function folding by body bytes where address identity is not observed (`--icf=safe` semantics) |
| 8 | renumber everything by the canonical traversal ([`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) Section 3), write the canonical module |

Properties:

| Property | Statement |
| :--- | :--- |
| determinism | the output depends on the input set and the options, not on file order **except** for the weak tie-break of step 4 (which is why inputs are given in a stated order and recorded in the output's provenance, not in the module) |
| hash | the merged module has its own `core_hash`; the inputs' hashes are listed by the tool in its output report (and may be recorded in a debug section or a vendor section; **not** in core) |
| debug | debug sections of the inputs are merged by function index remapping when `--keep-debug` is given |
| idempotence | linking a single canonical module yields the same module |
| associativity | linking `{A, B}` then `{AB, C}` equals linking `{A, B, C}` when no weak conflicts exist |

# 7. Initialization Order

VBF has no static initializer section. Global initializers are constants (`GLOB.init`); run-time initialization is code. The module initializer convention is **R6-VVM-12** ([`../vvm/14-versioning-and-compatibility.md`](../vvm/14-versioning-and-compatibility.md) Section 9); until it is decided, a module that needs initialization exports an ordinary function and the entry function calls the initializers of its dependencies in import-DAG order (the compiler already rejects import cycles, `ERR_COMP_DAG_CYCLE`, so no cyclic initialization exists).

# 8. Cross-Compilation With Libraries

A cross build on host `H` for target `T` imports libraries as VBF (not as host objects): the VDK lowers the merged module for `T` with `T`'s standard library, which is available as VBF in the VDK ([`../vdk/10-cross-compilation-and-target-matrices.md`](../vdk/10-cross-compilation-and-target-matrices.md) Section 6). The VBF form of the standard library is therefore a VDK installation component, and the VRE ships the lowered form; the same module bytes (`core_hash`) produce both, which is how the rebuild check `vre-verify --rebuild` ([`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) Section 10) can compare a lowered library with its VBF source of truth.

# 9. Cross-Links

[`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`14-lowering-to-backends.md`](14-lowering-to-backends.md) · [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md) · [`../vre/3-module-discovery-resolution-and-versioning.md`](../vre/3-module-discovery-resolution-and-versioning.md) · [`../vre/4-standard-library-as-shipped.md`](../vre/4-standard-library-as-shipped.md) · [`../../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) · [`../../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md)
