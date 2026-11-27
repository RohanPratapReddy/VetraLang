# VBF LIBRARIES, MODULES AND LINKING

- **NOTE**: This file defines how VBF 2.0 modules form libraries: what a module is, how versions and hashes identify it, the **closed world** (a module is meaningful only with the exact imports named in its import identity table `IMPI`), how uids are **assigned from the code and its imports**, how imports bind to exports at load, lowering or link time, the **VBF link** operation that merges several modules into one, how plugins differ, how VBF relates to `.vlib` metadata and the package manager, and the one rule for compile-time type identity values (`$typeid`). Status: **DESIGN**. Normative source: `.dmp/.oth/round4/vbf-v2-format-contract.md` Sections 2.3, 2.4 and 2.10.
- **NOTE (no names)**: a VBF module holds **no names**: no module name, no export names, no import names. A module is identified by its `core_hash`; an import is identified by the `core_hash` of the imported module plus the ordinals of the used exports. Names exist for the programmer in the source, in the package manager and in DCVBF.
- **NOTE (sources)**: module resolution and versioning at run time: [`../vre/3-module-discovery-resolution-and-versioning.md`](../vre/3-module-discovery-resolution-and-versioning.md); package manager and `pkg.lock`: [`../../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md); imports and exports: [`../../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md); linker: [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 9.4; `.vlib` and `.vdep`: Section 3.7 of the same document.

## Table of Contents

1. [Module and Library Defined](#1-module-and-library-defined)
2. [Identity: Version, Hash, Imports (No Name)](#2-identity-version-hash-imports-no-name)
3. [Relation to `.vlib`, `.vdep` and the Package Manager](#3-relation-to-vlib-vdep-and-the-package-manager)
4. [Binding Imports to Exports: the Import Identity Table](#4-binding-imports-to-exports-the-import-identity-table)
5. [Generic Code and Instantiation](#5-generic-code-and-instantiation)
6. [VBF Link: Merging Modules](#6-vbf-link-merging-modules)
7. [Type Identity Values (`$typeid`) Carry No Name](#7-type-identity-values-typeid-carry-no-name)
8. [Initialization Order](#8-initialization-order)
9. [Cross-Compilation With Libraries](#9-cross-compilation-with-libraries)
10. [Unified 64-Bit Dynamic Linking (`0x04`, `0x82`–`0x84`), UVCF, and `adv-math-calc` (Additive)](#10-unified-64-bit-dynamic-linking-0x04-0x82-0x84-uvcf-and-adv-math-calc-additive)
11. [Cross-Links](#11-cross-links)

---

# 1. Module and Library Defined

| Term | Definition |
| :--- | :--- |
| module | one `.vbf` file |
| library | a set of modules published together under one package name and version; a library module has the `LIBRARY` flag (`META.entry` is 0) |
| program | a module with an entry function, plus the modules it imports |
| link unit | the set of modules lowered together for one target |
| closure | a module together with the modules named (by `core_hash`) in its `IMPI`, recursively; uids are meaningful only inside one closure |
| standard library | the `$std` modules, shipped as VBF in the VDK for cross-lowering and as lowered objects in the VRE ([`../vre/4-standard-library-as-shipped.md`](../vre/4-standard-library-as-shipped.md)); `$std` is never shadowed ([`../vre/3-module-discovery-resolution-and-versioning.md`](../vre/3-module-discovery-resolution-and-versioning.md) Section 4) |

A multi-module container (a `.jar` analogue) is **not** defined by the VBF set; it is **R6-VVM-04** ([`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 12). VBF modules are exchanged as separate files or inside the seal container's sections (one `VBF_MODULE` per container, [`../seal/3-container-format.md`](../seal/3-container-format.md)); a package archive of modules is a package-manager concern.

# 2. Identity: Version, Hash, Imports (No Name)

| Facet | Where | Use |
| :--- | :--- | :--- |
| version | `META.ver_major/minor/patch` | the semantic version of the library at build time; the module has no name |
| content identity | `core_hash` | pins, caches, attestation, seal binding, and **the identity by which other modules import this one** |
| import closure | the `IMPI` leaf inside `core_hash` | the `core_hash` of every imported module is part of the importer's identity ([`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md)) |
| interface identity | `interface_hash` (derived, [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) Section 5) | compatibility check of a replacement build: exported uids and type structure, no names |

Because there is no module name, **two modules with equal code and equal imports are the same module** whatever their file names. The package manager resolves **names and versions** (minimal version selection, `pkg.lock`) at build time and records, per dependency, the `core_hash` it resolved to; the VRE finds modules by `core_hash` in its module store at run time. The mapping from a source-level module path to a `core_hash` is therefore a **build-time and package-manager fact** (the `.vdep` closure record and the lock), never a field of the module. The `$import` name a programmer writes stays in the source and in DCVBF (`RIMP`).

| Situation | Behaviour |
| :--- | :--- |
| import | always identified by the imported module's `core_hash` (every import is pinned; the first-draft `PINNED` flag and the name binding do not exist) |
| a library updated in a patch release | its `core_hash` changes, so every importer's `IMPI` is stale: the importer must be rebuilt, or the old library stays available side by side ([`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) Section 5) and the old importer keeps running against it |
| two entries of one `IMPI` with equal identity | rejected (entries are sorted and unique, check `V4.01`) |
| `$std` | the `IMPI` identity of a `$std` import is the `core_hash` of the `$std` module; importers need the runtime's digest declaration check (VRE document) and the runtime's declared digest must equal it |

# 3. Relation to `.vlib`, `.vdep` and the Package Manager

| Artifact | Content | Relation to VBF |
| :--- | :--- | :--- |
| `.vlib` | metadata plus objects for `$import` (compilation engine Section 3.7) | carries the **interface** a consumer type-checks against (with names, since a source-level consumer needs them) and, for source builds, the generic templates; a VBF-only library has no consumer type checking and therefore needs the `.vlib` only for source-level consumers |
| `.vdep` | import-closure record | lists the modules of a build by path, version and `core_hash`; sufficient to reproduce a link unit. A **dependency-only** `IMPI` entry (`DEP_ONLY`) is the VBF-side trace of a dependency whose constants or types were folded at compile time and of which no entity is referenced: the module records that it was built against that `core_hash` so a changed dependency is visible in identity (finding F16; cost 35 bytes per folded module) |
| `registrar.pkg.yml`, `pkg.lock` | package manifest and lock | lock records per dependency the content hash; a VBF library's `core_hash` is the natural content hash for the lock of a VBF-distributed dependency (**PENDING CONVENTION (R8-VBF-25)**: the lock's hash is currently a package archive hash) |
| registry | package archives, signatures, transparency log | a package may contain `.vlib` plus `.vbf` per module; signing of archives is the registry's ([`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) Section 10) |

The identity of a `DEP_ONLY` entry whose imported source has **no version 2 module yet** is a stand-in the encoder prints and flags; the real value is the imported module's `core_hash` (**PENDING CONVENTION R14-VBF2-04**).

A VBF module is **not** a source of API documentation or type information for other languages' tools; bindings are generated from `.vlib` interface data or source.

# 4. Binding Imports to Exports: the Import Identity Table

## 4.1 Assignment from the code and its imports

Uids are **assigned**, never chosen, by the canonical traversal of [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Section 7.3:

| Step | Rule |
| :-: | :--- |
| 1 | **imports first**: the modules of `IMPI` in their sorted order; inside a module the used entities in ascending ordinal; the imported entity rows are the uids `0 .. I-1` |
| 2 | **roots**: the entry, every export and every `KEEP` entity take the next uids |
| 3 | **discovery**: every other local entity takes the next uid when the scan of the bodies (uid order, layout order, operands left to right) first references it |
| 4 | an entity that is none of these is dead and is not present |

The result depends only on the logical module and on its imports, never on the order in which the compiler created things. An imported entity has **no local name and no declared symbol**: it is the row `base_j + k` of `ENTY`, the `k`-th used export of the `j`-th `IMPI` entry.

## 4.2 `IMPI` and the loader

| Part | Rule |
| :--- | :--- |
| entry | `mflags` (`NATIVE`, `DEP_ONLY`), `identity` (32-byte `core_hash` of the imported module, or a 4-byte native namespace id), `nused`, the used ordinals (ascending, delta coded) |
| ordinal | the index of the imported entity in the imported module's own export list (the expanded runs of its `EXPT`, ascending uid); only exported entities can be imported |
| used only | an entry exists only if one of its entities is referenced (a `call`, `faddr`, `gaddr` or a `TREQ` alternative) or it is `DEP_ONLY`; every used ordinal is referenced at least once; ordinals are ordered by ordinal, not by first use, so adding a use elsewhere never renumbers the others; an imported entity is never re-exported |

Binding happens at load, lowering or VBF-link time, per link unit:

| Step | Rule |
| :-: | :--- |
| 1 | the loader walks `IMPI` in order; for entry `j` it resolves `identity` to the imported module by `core_hash` in the VRE module store (or the link unit) |
| 2 | for each used ordinal it looks up the imported module's exported uid and gives the importing module's import row `base_j + k` (`base_j` = sum of `nused` of the earlier entries) that entity |
| 3 | it checks that the kind and the structural type of the row equal the imported entity's declared kind and type (check `V4.05`; `fn` types equal parameter by parameter and result by result); a mismatch is `ERR_COMP_LINK_UNDEFINED_SYMBOL` naming the difference |
| 4 | a module not found by that `core_hash`, or a module with a different `core_hash`, is `ERR_COMP_LINK_UNDEFINED_SYMBOL` naming the identity: a rebuilt dependency is a different module |
| 5 | an unresolved **weak** import (`WEAK` in the `ext` word of the import row) binds to the null address; a call through it is a defined trap of the lowering (reason `unreachable`) |
| 6 | a native import (`NATIVE` entry; entity kind `IMP_NATIVE`) binds to the host table by the native namespace id and the ordinal (the native service id); arity, result count and the `cap` capability class must agree (the VVM rule, [`../vvm/8-native-interface-and-system-call-bridge.md`](../vvm/8-native-interface-and-system-call-bridge.md)); the namespace registry is **PENDING CONVENTION (R14-VBF2-09)** |
| 7 | entities not reachable from the entry or from the link unit's declared roots may be removed by dead-code elimination in a link-time optimization (`--gc-sections` semantics at module level) |

Symbol visibility: only the `EXPT` runs are visible; internal functions and globals have no names and cannot be imported.

## 4.3 Closed world

| Topic | Rule |
| :--- | :--- |
| ids are closure-relative | uids are meaningful only inside the module and the imports named by its `IMPI`; a different import (another core hash) is a different closure |
| rebuild on change | a rebuilt dependency has a new `core_hash`; the importer's `IMPI` is then stale and the importer must be rebuilt (`ERR_COMP_LINK_UNDEFINED_SYMBOL` at load); this is the same lock-hash binding as [`../vre/3-module-discovery-resolution-and-versioning.md`](../vre/3-module-discovery-resolution-and-versioning.md) and [`../seal/6-verification-pipeline-and-error-codes.md`](../seal/6-verification-pipeline-and-error-codes.md) |
| dynamic modules and plugins | a plugin **cannot share uids with the host automatically**: host and plugin are two closures. The VRE builds a **load-time map** (host import ordinal to plugin export ordinal) from the plugin's `IMPI` and the host's `EXPT`; a stable plugin interface descriptor is **PENDING CONVENTION (R14-VBF2-05)** |
| DCVBF | the name table is keyed by uid, hence bound to the same closure; recovering names needs only the core and `RIMP` (imported entities have local alias names in `RNAM`) |

# 5. Generic Code and Instantiation

Version 2 carries only **instantiated** (monomorphic) code. A generic function exported by a library therefore exists in the module only for the instantiations that **the library itself uses** or that were requested at library build time (for example the instantiations for the types of the standard library). A consumer that needs a new instantiation of a library generic must have the library's source or its generic `.vlib` template. Consequences: a VBF-only distribution of a generic library supports only the shipped instantiations. A generic-capable profile (MIR with unresolved type parameters, instantiated at lowering) is **PENDING CONVENTION (R8-VBF-02)**; it would require a second type-table tag family for type parameters, a constraint section, and verifier rules for generic bodies.

# 6. VBF Link: Merging Modules

`vbf link` (proposal, [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md)) merges the modules of a link unit into **one** canonical VBF module. Use cases: shipping small modules together (removes the fixed overhead of [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) Section 3), whole-program lowering with cross-module optimization (the compilation engine's link-time optimization works on merged SSA, Section 4.10), and producing the single portable payload of a sealed container.

| Step | Operation |
| :-: | :--- |
| 1 | read and verify all inputs (safe level); each input's `IMPI` entries are the dependency edges of the link unit |
| 2 | build the combined **type** table (structural union), **constant** pool and **data** blobs (union with dedup); there is no name pool |
| 3 | resolve every `IMPI` entry whose identity is the `core_hash` of a module in the set (Section 4.2); resolved import rows become direct references to the merged local entities; the **resolved entries are dropped** and the **unresolved ones are kept** (their rows stay import rows of the merged module) |
| 4 | apply weak and duplicate rules: an imported entity is bound once; two strong definitions for one export ordinal of one identity cannot occur (identity is by hash); two modules of equal `core_hash` in the set are deduplicated; a weak import yields to a resolved one |
| 5 | merge variant sets: sets with the same entity identity are unioned; predicates deduplicated |
| 6 | choose the exports of the merged module (all exports of the inputs, or those selected by `--export` given as export ordinals of the inputs), the entry (the program module's entry) and the `META` (version from `--version`, the **minimum** feature set, the **strictest** specialization of the inputs; incompatible specializations are an error); the merged module has no name |
| 7 | optionally run a link-time cleanup: dead-function removal from the roots; identical-function folding by body bytes where address identity is not observed (`--icf=safe` semantics) |
| 8 | **renumber** everything by the canonical traversal of Section 4.1 on the merged set ([`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) Section 3), then write the canonical module |

Properties:

| Property | Statement |
| :--- | :--- |
| determinism | the output depends on the input set and the options, not on file order **except** for the order of the root block (a producer choice, membership checked only) and the weak tie-break; inputs are given in a stated order recorded in the output's provenance, not in the module |
| hash | the merged module is **a new module with a new `core_hash`**; the inputs' hashes are listed by the tool in its output report (and may be recorded in a debug section or a vendor section; **not** in core) except that the unresolved `IMPI` entries keep their identities inside core |
| debug | debug sections of the inputs are merged by function uid remapping when `--keep-debug` is given |
| idempotence | linking a single canonical module yields the same module |
| associativity | linking `{A, B}` then `{AB, C}` equals linking `{A, B, C}` when no weak conflicts exist |

# 7. Type Identity Values (`$typeid`) Carry No Name

**Decision (orchestrator, applied once here; other files link to this section).** The compilation engine derives the canonical 64-bit `$typeid` hash (`hash_id`) from a type name ([`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 9.3). A VBF 2.0 module has **no type names**. Therefore:

| Item | Rule |
| :--- | :--- |
| who computes it | the **front end** computes the `$typeid` value at compile time, from the name and type in the source, exactly as the engine specifies today |
| how it is carried | as **ordinary constant data**: an 8-byte constant in `CNST` (a `u64` `iconst` or an 8-byte `DATA` blob) referenced by the code or the RTTI record that needs it; it is an ordinary constant and has no special section |
| what VBF stores | no name for it, no type name, no hash-of-name field; the constant is one more 8-byte value covered by `core_hash` |
| back end | emits the `.rodata.rtti` record from that constant ([`14-lowering-to-backends.md`](14-lowering-to-backends.md) Section 7); it never recomputes the value from a name |
| two modules | two modules that compare `$typeid(A) == $typeid(B)` compare the front-end values; identical values are the concern of the front end's one algorithm, not of VBF |
| structural types | the structural identity of VBF types (equal structure is one type, `NOMINAL` structs aside) is separate from `$typeid`; the nominal identity of a type is a DCVBF fact |

**PENDING CONVENTION (R14-VBF2-17): engine-side consequence.** The compilation engine Section 9.3 must state that the `hash_id` of a type is computed by the front end from the source name at compile time and handed to the back end as constant data, and that a back end working from a nameless VBF module cannot derive it. The text of the engine is not changed by this file; the owner confirms the convention.

# 8. Initialization Order

VBF has no static initializer section. Global initializers are constants (the `init` of a `GLOBAL` row of `ENTY`); run-time initialization is code. The module initializer convention is **R6-VVM-12** ([`../vvm/14-versioning-and-compatibility.md`](../vvm/14-versioning-and-compatibility.md) Section 9); until it is decided, a module that needs initialization exports an ordinary function and the entry function calls the initializers of its dependencies in import-DAG order (the compiler already rejects import cycles, `ERR_COMP_DAG_CYCLE`, so no cyclic initialization exists).

# 9. Cross-Compilation With Libraries

A cross build on host `H` for target `T` imports libraries as VBF (not as host objects): the VDK lowers the merged module for `T` with `T`'s standard library, which is available as VBF in the VDK ([`../vdk/10-cross-compilation-and-target-matrices.md`](../vdk/10-cross-compilation-and-target-matrices.md) Section 6). The VBF form of the standard library is therefore a VDK installation component, and the VRE ships the lowered form; the same module bytes (`core_hash`) produce both, which is how the rebuild check `vre-verify --rebuild` ([`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) Section 10) can compare a lowered library with its VBF source of truth.

# 10. Unified 64-Bit Dynamic Linking (`0x04`, `0x82`–`0x84`), UVCF, and `adv-math-calc` (Additive)

Within the Unified 64-Bit (8-Byte) Word Framing (`[Byte 7 MSB Classifier:8 (bits[63:56]) | Bytes 6..4 Header:24 (bits[55:32]) | Bytes 3..0 Payload/IDs:32 (bits[31:0])]`, UVCF `Domain 26` subtype `3`, `N=64`), library packaging, imports, and polyglot linking map to dedicated MSB bands:

| Band / Mechanism | Role in Linking & Lowering |
| :--- | :--- |
| **`0x82` Dynamic Packages** | Package-level identity and `.vlib`/`.vdep` closure metadata in 64-bit framed streams. |
| **`0x83` Dynamic Imports (`IMPI`/`FRIT`/`RIMP`)** | Binds VBF `IMPI` (`core_hash` + ordinals), foreign runtime imports `FRIT`, and DCVBF `RIMP` import statements uniformly across link units. |
| **`0x84` Dynamic Modules & Containers** | Frames `$mod`, `$struct`, `$cls`, `$fn`, `$trait`, `$enum`, `$stmac`, `$pl`, `$ppl`, and Foreign `PGLM`/`GPUM` containers; `0x85–0xFF` carries Dynamic Workspace/3rd-Party/FFI/JIT extensions. |
| **`0x04` Translational Engine (Pure Vetra / Mixed / Pure Foreign)** | **Pure Vetra**: links `0x82–0x84` closures via `IMPI` and lowers to native/VVM targets. **Mixed (Vetra + Foreign)**: resolves `0x83` (`IMPI` + `FRIT`) and `0x84` (`$mod`/`$fn` + `PGLM`/`GPUM`), running **Forward** lowering (`Foreign -> VBF/DCVBF -> Machine Code`) or **Reverse** emission (`Vetra/VBF/DCVBF -> Target Source -> Compile & Exec`). **Pure Foreign**: links `PGLM`/`GPUM`/`FRIT`/`FPAY` closures and executes Forward lowering or Reverse emission without a Vetra entry point. |
| **UVCF & `adv-math-calc` Across `vbf link`** | Linked `CNST`/`DATA`, tensors, and `INOD`/`ELNK` DAG arrays use UVCF (`[Count:32 \| Value:32]` + `K*N` payload, `compressed=1` `[codec:16][raw_length:64][frame]` with `1024×` cap, `encrypted=1`, `sealed=1`). `vbf link` remaps `0x84` container uids and preserves `SEMH(43)` (`canonical_dataflow` `h7`/`h3`/`h1`, `D_32` domain/codomain, differentiability, piecewise breakpoints) and `GRAD(42)`/`GRPH(8)`/`INOD(16)`/`ELNK(41)` DAGs across merged modules. |

# 11. Cross-Links

[`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) · [`9-canonical-form-and-determinism.md`](9-canonical-form-and-determinism.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`14-lowering-to-backends.md`](14-lowering-to-backends.md) · [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md) · [`../vre/3-module-discovery-resolution-and-versioning.md`](../vre/3-module-discovery-resolution-and-versioning.md) · [`../vre/4-standard-library-as-shipped.md`](../vre/4-standard-library-as-shipped.md) · [`../../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) · [`../../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md) · [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md)
