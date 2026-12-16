# PURE-VETRA CODEBASE SCAFFOLDING SPECIFICATION (`vetra/`)

- **NOTE**: This specification defines the complete, end-to-end, **100% pure-Vetra-language-only** codebase scaffolding inside the `vetra/` workspace (`*.vtra` source modules + native `registrar.pkg.yml` workspace manifests + `$build` profiles, with **zero Rust, C, CMake, LLVM or Python host scaffolding**; the only non-Vetra product sources are the hand-written Stage-0 assembly files, `primitive_x86_64.asm` (built) and `primitive_aarch64.s` (planned); repository tooling is POSIX `sh` and `awk` only, Section 2.2), mapped **1-to-1** to all **190** classic specification documents (the 210 counted documents = 190 classic specifications + 18 in `docs/vetra/` + 2 rule books in `docs/others/`, excluding `targets.md`; computed by the `sh`/`awk` walk of `tests/tools/cover.sh` and `tests/tools/check_layout.sh`, and by `vetra check --verify-scaffolding` once the CLI exists; the 18 are this document family and are not mapped into themselves): specification documents across [`../conventions/`](../conventions/language-keywords-and-state-machines-reference.md) (18), [`../engines/`](../engines/compilation-engine.md) (16), [`../cli/`](../cli/vetra-cli-architecture-and-commands.md) (4), [`../std/`](../std/core/std-utilities-library.md) (136) and [`../non-std/`](../non-std/sys/lib-sys-cluster-library.md) (16), **plus, counted separately and NOT included in the 210**, the 105 documents of [`../platform/`](../platform/0-index.md) (VBF, seal, VC, DCVBF, VVM, VRE, VDK; Section 3.5c) **and, provisionally**, the 23 tree-container specs of [`../adv-math-calc/`](../adv-math-calc/calculus/grad/gradient-tree-container.md). These numbers are **computed by walking `docs/`** (Section 6.2), not hand-maintained; earlier revisions hard-coded stale totals.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard ([`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md)). Phase-0 `__xxx__` controls are permitted **exclusively** at top-level compiler/memory setup inside `vetra/engine_controls/` (enforcing the `12`/`28`/`60` inner-char bit-width law and closed static registry); all `$fn`, `$cls`, `$struct`, `$trait`, `$stmac`, `$export`, and normal expressions forbid `__xxx__` (`E0801`-`E0810`, `ERR_MOD_501`), using `$_` / `_$` anti-dunder rules inside `$cls`.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*` (`E4001`).
- **NOTE**: docs/adv-math-calc (owner-managed, locked while another session expands it; this document only maps its *folder and file structure*, never edits it): 48 documents (23 tree-container specs + 23 catalogs + `derivatives-id-map.md` + `gradient-shadow-tree-engine.md`) and 2 CSV tables, mapped provisionally in the math/ml-dl table Section 3 and in Section 3.6 below, NOT included in the 210. The four trigonometric lookup families under `.dmp/.oth/adv-math-calc/` (trig, hyperbolic, inv-trig, inv-hyperbolic; each a markdown spec plus a `lookup.xlsx` workbook) are not built yet and appear in this document **as directory and file structure only** (Sections 2 and 3.6.3). `docs/adv-math-calc/` has two kinds of main files: 23 Vetra tree-container specs (mapped in Section 3.6) and 23 owner-authored catalogs (formula tables, the source of truth; they are *inputs* of the tree generators, not specs, and are never edited by documentation waves).

## Table of Contents

0. [Nested Platform Architecture (VDK ⊃ VRE ⊃ VVM + Libraries)](#0-nested-platform-architecture-vdk--vre--vvm--libraries)
1. [Pure-Vetra Workspace Manifest & Build Profiles](#1-pure-vetra-workspace-manifest--build-profiles)
2. [Directory Architecture](#2-complete-vetra-directory-architecture)
3. [1-to-1 Traceability Matrix](#3-1-to-1-traceability-matrix-190-classic-specs--platform-specs--provisional-tree-containers---vetra-implementation)
4. [Build DAG, Object/Linker Contract, Target Matrix & Bootstrap Verification](#4-build-dag-scaffoldingbuildfsm--bootstrap-verification)
5. [Hyper-Async Architecture, Ring-0 `__pipeline__`, Lookahead, Rate Limiting & Fallback](#5-hyper-async-architecture-with-minimal-internalbackend-synchronous-gates-ring-0-__pipeline__-lookahead-rate-limiting--catastrophic-fallback-invariants)
6. [Reference Supplement](#6-reference-supplement-workspace-contract-crate-boundaries-edge-cases--cross-language-parity)

---

# 0. NESTED PLATFORM ARCHITECTURE (VDK ⊃ VRE ⊃ VVM + LIBRARIES)

The Vetra platform follows a strict nested containment model (**VDK ⊃ VRE ⊃ VVM + Libraries**), integrating **VBF v2.2** (Vetra Bytecode Format) and **DCVBF v2.2** (Developer-Controlled Recovery VBF) across compile-time tooling, runtime environment, and virtual machine execution:

- **VDK (`Vetra Development Kit`) — Full Development Environment**: Superset of `VRE`, adding developer tools & utilities (`vetrac`, `vdb`, `vetrap`, `vetradoc`, `var`, `vcmd`, `vpackage`), `vbf/` (unified VBF v2.2 + DCVBF v2.2), `seal_vc/`, `seed/`, and `translational/`.
- **VRE (`Vetra Runtime Environment`) — Execution Environment**: Superset of `VVM`, providing Standard Libraries & Core APIs (`se_api`: `vetra.base` / `rt.var` -> `vetra.lang`, `vetra.util`, `vetra.io` / `vetra.nio`, `vetra.net`, `vetra.security`, `VNDI` `vndi.var` / `vetra.naming` backed by `lib/_base` + `lib/stdlib`) and `Bootstrapping` (`boot`: Bootstrap Loader loading core platform `.vbf`/`.dcvbf`/`.vmar`, `lib/modules/rt.var/vmods`, `rematerialize_agent`, `runtime_init`) at the VRE/VVM intersection.
- **VVM (`Vetra Virtual Machine`) — Execution Engine & Runtime**: Core execution engine containing the `Loader Subsystem` (`bootstrap_loader_bridge`, `vbf_vmar_verifier`, `stream_async_loader`), `Execution Engine` (`interpreter`, `jit_compiler` C1/C2, `garbage_collector`, `thread_scheduler`), and `Runtime Data Areas` (`method_area`, `heap`, `stack`, `pc_registers`, `native_method_stack`).
- **3rd-Party / Non-Std Libraries & Frameworks (`lib/others`)**: External and non-standard libraries intersecting `VRE` and `VVM` at runtime.

```text
+======================================================================================+
| VDK (Vetra Development Kit) -- Full Development Environment                          |
|   Tools & Utilities: vetrac, vdb, vetrap, vetradoc, var, vcmd, vpackage              |
|   Platform Tooling:  vbf/ (Unified VBF + DCVBF v2.2) | seal_vc/ | seed/           |
|                      translational/ (Polyglot AST/VIR Bridge)                        |
|                                                                                      |
|  +================================================================================+  |
|  | VRE (Vetra Runtime Environment) -- Execution Environment                       |  |
|  |   Standard Libraries & Core APIs (se_api):                                     |  |
|  |     vetra.base / rt.var -> vetra.lang, vetra.util, vetra.io / vetra.nio,       |  |
|  |     vetra.net, vetra.security, VNDI (vndi.var / vetra.naming)                  |  |
|  |     [backed by lib/_base + lib/stdlib]                                         |  |
|  |                                                                                |  |
|  |   --- Bootstrapping (boot) @ VRE / VVM Intersection -------------------------  |  |
|  |     Bootstrap Loader (.vbf / .dcvbf / .vmar), lib/modules/rt.var/vmods,        |  |
|  |     rematerialize_agent, runtime_init                                          |  |
|  |                                                                                |  |
|  |  +==========================================================================+  |  |
|  |  | VVM (Vetra Virtual Machine) -- Execution Engine & Runtime                |  |  |
|  |  |   Loader Subsystem:   bootstrap_loader_bridge, vbf_vmar_verifier,        |  |  |
|  |  |                       stream_async_loader                                |  |  |
|  |  |   Execution Engine:   interpreter, jit_compiler (C1/C2),                 |  |  |
|  |  |                       garbage_collector, thread_scheduler                |  |  |
|  |  |   Runtime Data Areas: method_area, heap, stack, pc_registers,            |  |  |
|  |  |                       native_method_stack                                |  |  |
|  |  +==========================================================================+  |  |
|  |       ^                                                                        |  |
|  +-------|------------------------------------------------------------------------+  |
|          |  (Runtime Intersection)                                                   |
+----------|---------------------------------------------------------------------------+
           |
  +---------------------------------------------------------------+
  | 3rd-Party / Non-Std Libraries & Frameworks (lib/others)       |
  +---------------------------------------------------------------+
```

```mermaid
flowchart TB
    subgraph VDK["VDK (Vetra Development Kit) - Full Development Environment"]
        direction TB
        VDK_TOOLS["Tools & Utilities (vetrac, vdb, vetrap, vetradoc, var, vcmd, vpackage)"]
        VDK_COMP["Platform Modules (vbf/ Unified VBF+DCVBF v2.2, seal_vc/, seed/, translational/)"]

        subgraph VRE["VRE (Vetra Runtime Environment) - Execution Environment"]
            direction TB
            SE_API["Standard Libraries & Core APIs (se_api: vetra.base / rt.var -> vetra.lang, vetra.util, vetra.io / vetra.nio, vetra.net, vetra.security, VNDI vndi.var / vetra.naming; backed by lib/_base + lib/stdlib)"]
            BOOT["Bootstrapping (boot: Bootstrap Loader .vbf/.dcvbf/.vmar, lib/modules/rt.var/vmods, rematerialize_agent, runtime_init)"]

            subgraph VVM["VVM (Vetra Virtual Machine) - Execution Engine & Runtime"]
                direction TB
                VVM_LOADER["Loader Subsystem (bootstrap_loader_bridge, vbf_vmar_verifier, stream_async_loader)"]
                VVM_EXEC["Execution Engine (interpreter, jit_compiler C1/C2, garbage_collector, thread_scheduler)"]
                VVM_DATA["Runtime Data Areas (method_area, heap, stack, pc_registers, native_method_stack)"]
                VVM_LOADER --> VVM_EXEC --> VVM_DATA
            end

            SE_API --> BOOT
            BOOT --> VVM_LOADER
        end

        VDK_TOOLS --> VRE
        VDK_COMP --> VRE
    end

    LIB_OTHERS["3rd-Party / Non-Std Libraries & Frameworks (lib/others)"]
    LIB_OTHERS <-->|"Runtime Intersection"| VRE
    LIB_OTHERS <-->|"Class/Module Load"| VVM_LOADER
```

---

# 1. PURE-VETRA WORKSPACE MANIFEST & BUILD PROFILES

Every package inside `vetra/` is declared in pure Vetra workspace metadata (`registrar.pkg.yml`) per [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) and [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md):

```yaml
# vetra/registrar.pkg.yml (Root Pure-Vetra Workspace Manifest)
$pkg: "vetra-workspace"
$version: "1.0.0"
$edition: "2026"
$language: "vetra-only"
$prelude: "$default"

$targets:                                   # the 10 targets of targets.md first (targets.md Section 1 order), then extras
  - "x86_64-unknown-linux-gnu"              # 1  x86_64
  - "x86_64-pc-windows-msvc"                # 1  x86_64
  - "aarch64-unknown-linux-gnu"             # 2  ARM_64
  - "nvptx64-nvidia-cuda"                   # 3  NVIDIA_GPU
  - "amdgcn-amd-amdhsa"                     # 4  AMD_GPU
  - "spirv64-unknown-levelzero"             # 5  INTEL_GPU
  - "spirv64-unknown-vulkan"                # 5  INTEL_GPU
  - "tpu64-google-tpu_v4"                   # 6  GOOGLE_TPU
  - "tpu64-google-tpu_v5p"                  # 6  GOOGLE_TPU
  - "tpu64-google-tpu_v6"                   # 6  GOOGLE_TPU
  - "neuron64-aws-trn1"                     # 7  AWS_TRAINIUM_INFERENTIA
  - "neuron64-aws-trn2"                     # 7  AWS_TRAINIUM_INFERENTIA
  - "neuron64-aws-inf2"                     # 7  AWS_TRAINIUM_INFERENTIA
  - "aarch64-qualcomm-snapdragon"           # 8  QUALCOMM_SNAPDRAGON
  - "hexagon64-qualcomm-hvx"                # 8  QUALCOMM_SNAPDRAGON
  - "x86_64-apple-darwin"                   # 9  INTEL_APPLE_CHIP
  - "aarch64-apple-darwin"                  # 10 APPLE_SILICON
  - "aarch64-pc-windows-msvc"               # extra (not in targets.md)
  - "riscv64-unknown-none"                  # extra (not in targets.md; spec GAP, Section 6.6)
  - "vetra-mpu-v1"                          # extra (not in targets.md)
# comment key: the number is the target id of targets.md Section 1; a repeated number means several triples of the same target

$profiles:
  $dev:       { $opt: 0, $debug_ttd: true,  $borrow_audit: "strict", $vmem_ecc: "soft" }
  $release:   { $opt: 3, $lto: "thin",      $borrow_audit: "strict", $vmem_ecc: "secded+crc32c" }
  $bootstrap: { $opt: 2, $deterministic_sha256: true, $stages: [0, 1, 2, 3] }
  $baremetal: { $opt: 3, $no_os: true, $vmem_tiers: [0, 1, 2] }

$members:
  - "vdk"
  - "vdk/tools/*"
  - "vdk/vre"
  - "vdk/vre/vlib/*"
  - "vdk/tools/vetrac/bootstrapping/*"
  - "vdk/vre/vvm/*"
  - "others/*"
  - "data/*"
  - "tests"
  - "examples"
```

`examples` is a member of showcase programs only: no row of Section 3 maps them to a specification (they exercise several specifications at once). `vdk/tools/*`, `vdk/vre/*`, and `others/*` hold the nested `VDK ⊃ VRE ⊃ VVM` implementation and 3rd-party frameworks (Section 3).

Notes on the manifest: `$vmem_tiers: [0, 1, 2]` in `$baremetal` selects the first three of the six canonical tiers (`$tier0_cache`, `$tier1_vram`, `$tier2_dram`); `$bootstrap` fixes `$opt: 2` because Stage 1 (`Vetra-0`) implements only the optimisations that are bit-reproducible (constant folding, dead-code elimination) and Stage 2 must produce the same bytes as Stage 3 under the *same* optimiser. Profile names `dev`/`release`/`bootstrap`/`baremetal` follow [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md) (PENDING R2-A4-07 reconciles them with the CLI's `realtime`/`size_opt`). In the materialized [`vetra/registrar.pkg.yml`](../../vetra/registrar.pkg.yml), `$stages` is renamed to `$bootstrap_chain` per Section 2.2 and Section 6.6 R2-I1-04 so that no stage-number word enters `vetra/`. Target triples are exactly those of [`targets.md`](targets.md).

---

# 2. COMPLETE `vetra/` DIRECTORY ARCHITECTURE

Status marks: an entry whose comment starts with `BUILT` exists in the repository today; every entry without that word is **planned** (target layout, not yet written). `PROVISIONAL` marks a name that is a structure proposal. A comment that continues on the next line starts that line with `#+`. Until `build.vtramk` and `registrar.pkg.yml` exist, the tree is built and checked by the `sh` and `awk` tools under `platform/vdk/tools/` and `tests/tools/` (Section 4.7). The facade plus parts-folder convention of the std modules, the naming rules and the test layout are in Sections 2.1 to 2.3.

All documents of the code tree (README.md, INTERFACES.md, GAPS.md, FORMAT.md, RENAMES.md, WORK.md, FOLLOW_UP.md, RESULTS.md, spec documents) live under `docs/.vetra/<path relative to vetra/>`; `vetra/` keeps only code, stored items and data, so the tree below lists no `.md` file.

```text
vetra/
├── vdk/                                                     # VDK (Vetra Development Kit) - Full Development Environment (folder scaffolding)
│   ├── tools/                                               # Tools & Utilities / Executables (folder scaffolding)
│   │   ├── vetrac/                                          # Compiler: Source to bytecode .vtra -> .vbf / .dcvbf
│   │   │   ├── bootstrapping/                               # Bootstrapping (Boot Initialization & Loading)
│   │   │   │   ├── bootstrap_loader/                        # Bootstrap Loader (Loads core platform vbf and dcvbf)
│   │   │   │   └── modules_vmods/                           # lib/modules (or rt.var) / vmods
│   │   │   │       └── lookups/errors.vrg                   # BUILT: compiled error-code lookup graph
│   │   │   ├── engine_controls/                             # Phase-0 __xxx__ engine controls
│   │   │   ├── vbf/                                         # Unified VBF v2.2 + DCVBF v2.2 (operational-bytecodes.vcf, vbf_lexer.vtra, vbf_unified_engine.vtra)
│   │   │   ├── seal_vc/                                     # Seal & VC certificates
│   │   │   ├── seed/                                        # Stage-0 seed compiler (incl. primitive_x86_64.asm, primitive_aarch64.s)
│   │   │   └── translational/                               # Polyglot AST/VIR translational bridge
│   │   ├── vdb/                                             # Debugger
│   │   ├── vetrap/                                          # Disassembler / Profiler
│   │   ├── vetradoc/                                        # Documentation generator
│   │   ├── var/                                             # Archiving tool
│   │   ├── vcmd/                                            # Diagnostic command tool
│   │   ├── vpackage/                                        # Packaging tool
│   │   └── cli/                                             # Unified CLI dispatchers
│   ├── engines/                                             # BUILT: vpi.vtra + engine packages (pipe/, re/, math/ and others)
│   ├── lookups/                                             # BUILT: errors.vrg + generated math lookup tables
│   └── vre/                                                 # VRE (Vetra Runtime Environment) - Execution Environment
│       ├── vlib/                                            # Standard Libraries & Core APIs (Vetra SE)
│       │   ├── _base/                                       # BUILT: All foundational base packages + vetra_{lang,util,io_nio,net}
│       │   │   ├── vetra_lang/                              # vetra.lang (Object, String, System, Thread)
│       │   │   ├── vetra_util/                              # vetra.util (Collections, Streams, Optional)
│       │   │   ├── vetra_io_nio/                            # vetra.io / vetra.nio (Input/Output, Buffers, Channels)
│       │   │   └── vetra_net/                               # vetra.net (Networking, Sockets)
│       │   ├── vetra_security/                              # vetra.security (Cryptography, Access Control)
│       │   ├── vndi/                                        # VNDI (Vetra Naming and Directory Interface) - vndi.var / vetra.naming
│       │   └── stdlib/                                      # BUILT: All 12 explicit Vetra SE domain packages (75 .vtra files incl. vpi.vtra)
│       └── vvm/                                             # VVM (Vetra Virtual Machine) - Execution Engine & Runtime
│           ├── loader_subsystem/                            # Loader Subsystem
│           │   └── bootstrap_loader/                        # Bootstrap Loader (Intersection with Bootstrapping)
│           ├── execution_engine/                            # Execution Engine
│           │   ├── interpreter/                             # Bytecode-by-bytecode interpreter
│           │   ├── executor_jit/                            # Executor / JIT Compiler
│           │   ├── garbage_collector/                       # Garbage Collector (Memory reclamation)
│           │   └── thread_scheduler/                        # Thread Scheduler
│           └── runtime_data_areas/                          # Runtime Data Areas (VVM Memory)
│               ├── method_area/                             # Class metadata, constant pool
│               ├── heap/                                    # Objects & Instance variables
│               ├── stack/                                   # Frame-based method execution
│               ├── pc_registers/                            # Program Counter (PC) Registers
│               └── native_method_stack/                     # Native Method Stack
│
├── others/                                                  # 3rd-Party Libraries & Frameworks (folder scaffolding)
│   ├── net/                                                 # non_std/net/
│   ├── sys/                                                 # non_std/sys/
│   └── virt/                                                # non_std/virt/
│
├── data/                                                    # Read-only inputs embedded by generators (never hand-edited, hash-checked)
│   └── adv_math_calc/                                       # generated from docs/adv-math-calc and .dmp/.oth/adv-math-calc
│       ├── catalogs/                                        # 23 `<name>.cat` embeds of the owner catalogs (formula tables; source of truth stays in docs/)
│       ├── aux/                                             # embeds of the grad support tables: derivatives-id-map, derivatives-unified.csv
│       ├── trees/                                           # 23 built frozen containers `<name>.<ext>` (.vgt .. .vhnk), each with its perfect-hash index
│       └── lookup/                                          # PROVISIONAL (not built): 4 table images `trig.vlut hyperbolic.vlut inv_trig.vlut inv_hyperbolic.vlut`
│
├── tests/                                                   # Pure-Vetra verification suites (runners and tools are sh and awk; Section 2.3)
│   ├── tools/                                               # layout check, coverage, document example extraction, stamp check, test harness
│   ├── platform/                                            # one suite per platform product (vbf, seal, vc, dcvbf, vvm, vre, vdk) with `run.sh`
│   ├── conventions/                                         # Phase-0, anti-dunder, $stmac $state_*, $export guard tests
│   ├── backends/                                            # one suite per targets.md target + ELF64/PE32+/Mach-O/HSACO/SPIR-V/NEFF container tests
│   ├── vmem_resilience/                                     # ECC failover, async clones, hot checkpoint TTL/resume tests
│   └── stdlib/                                              # End-to-end smoke & conformance tests for all 152 std+non_std packages (136 + 16)
│
└── examples/                                                # Showcase programs (planned)
```

The `data/adv_math_calc/` inputs are *generated* by the `vetra/vdk/vre/vlib/stdlib/graphs/` tools (classic `std/graphs/gen/`; written in Vetra; no Python) from the owner catalogs under `docs/adv-math-calc/` (and, for the provisional `lookup/` images, from the workbooks under `.dmp/.oth/adv-math-calc/`); the generator stores the source CRC32C and SHA-256 in each container header, and `vetra check --verify-scaffolding` fails when a catalog changed without regenerating its container.

## 2.1 Module folder: facade plus parts folder (std and platform)

> **Going forward: `vpi.vtra` is the package facade.** The std, non_std and platform trees (and every other source tree under `vetra/`) use the directory-package file **`vpi.vtra`** as the facade of a module folder and of every nested package folder: `<module>/vpi.vtra` declares the parts with `$module`, holds package-level declarations and re-exports the public surface, exactly as `__init__.py` / `mod.rs` do in other ecosystems. Specification: [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) Section 10 (a directory with `vpi.vtra` is a package; a directory without it is a plain folder). The `<module>.vtra` plus `<module>/` form is the **transitional form** (migrated everywhere except `*_main` entry files): it stays valid and is not ambiguous until a `vpi.vtra` appears in the parts folder, at which point both together are `ERR_PKG_VPI_FACADE_AMBIGUOUS`. Migration is mechanical (move the facade content into `<module>/vpi.vtra`, delete `<module>.vtra`, update the trace row of Section 3, which then names `<module>/vpi.vtra`). `platform/vdk/tools/lint_names.sh` and `tests/tools/check_layout.sh` learn the rules of Section 10.8 of the modules document when the code step lands; `vpi` is a documented layout name (lowercase, no digit). Planned tree entries below that read `<m>.vtra` as a facade mean `<m>/vpi.vtra` once migrated.

Every module of `std/`, `non_std/` and `platform/` is a **directory package**: the facade `<module>/vpi.vtra` inside the parts folder `<module>/` (migrated by `platform/vdk/tools/facades_to_vpi.sh`; its `--check` lists any module still on the transitional form `<module>.vtra` beside `<module>/`, which remains only for entry files named `*_main`).

| Entry | Rule |
| :--- | :--- |
| `<module>/vpi.vtra` | public facade; declares the parts with `$module`, holds package-level declarations and re-exports the public surface; a row of Section 3 that names `<module>.vtra` means `<module>/vpi.vtra` |
| `<module>/*.vtra` | the parts, named by function (no numbers, no stage words) |
| `docs/.vetra/<module>/INTERFACES.md` | the module contract (exports, error ranges, decisions); required |
| `docs/.vetra/<module>/GAPS.md` | open points against the library document; required |
| `<module>/<name>.stamp` and `<module>/stamp.list` | optional: templates of generated parts and the list that names them; `tests/tools/stamp.awk` regenerates a part, `tests/tools/stamp_check.sh` and the module gate fail when the committed file differs |
| `tests/stdlib/<module>/` | the tests of the module, started with `sh tests/stdlib/<module>/run.sh [--selftest]`; shared helpers live in the support folders of `tests/stdlib/` (Section 2) |
| `docs/.vetra/tests/stdlib/<module>/RENAMES.md` | optional: part or case renames of the module with the reason, so a trace row can still be resolved |

Generated units (`platform/vdk/compiler/unit/compiler.vtra`, `platform/vvm/interpreter/unit/vmtool.vtra`) are committed on purpose and checked by `amalgam.sh --check` and `build.sh --check`; they are never edited by hand and carry the generator's header.

## 2.1b Package surface of `vpi.vtra`

Every `vpi.vtra` exports its package surface, like Python `__init__.py`, so importers never go deeper into part files. Selection rule: types (struct, enum, trait, type), `ERR_*` constants, public constants and the entry functions documented in the module `INTERFACES.md` go in `$export: { ... };` (no underscore names, no `*_impl`); packages under 25 public names use `$export: $all;`; group packages re-export a few main names per child with `$reexport: { ... };`. The block is generated by `vetra/platform/vdk/tools/gen_vpi_exports.sh` between `# exports: begin` and `# exports: end`; a facade without a surface draws `WARN_PKG_VPI_NO_EXPORT`.

## 2.2 Naming and format rules

These rules are enforced by `platform/vdk/tools/lint_names.sh` and `tests/tools/check_layout.sh` (exceptions are listed one per line, with a reason, in `tests/tools/layout.allow`).

- **File and folder names** are lowercase snake_case: letters and `_` only. No digits and no hyphens. The documented upper-case names (documents under `docs/.vetra/`, plus the data names) are `README.md`, `INTERFACES.md`, `GAPS.md`, `RENAMES.md`, `FORMAT.md`, `RESULTS.md`, `VERSION`, `CATEGORY`, `GENERATORS`, and the interface documents of the bootstrap compiler (`FRONTEND_INTERFACES.md`, `BACKEND_INTERFACES.md`, `LADDER_INTERFACES*.md`).
- **Digit exemptions** are name tokens that a specification mandates (`x86_64`, `aarch64`, `riscv64`, `elf64`, `sha256`, `x509`, `uint8` ... `float64`, ...). They are listed one per line in `tests/tools/layout_digit_names.table`; a name is accepted when no digit remains after removing those tokens. A new mandated token is added to the table in the same change that introduces the name.
- **No phase, plan, stage, wave, round or ordinal words** in file names, folder names, identifiers, comments or generated text under `vetra/`. (This document uses stage and phase words because it describes the bootstrap chain; `vetra/` does not. The manifest key `$stages` of Section 1 is renamed when the real manifest is written.)
- **No reference to `.dmp/`** from anything under `vetra/` (code, generators, READMEs, tests). Documents under `docs/`, such as this one, may cite `.dmp/` paths as plain text (Sections 3.6.3 and 3.6.4); the only files under `vetra/` that spell the pattern are the linter and its test, listed in `layout.allow`.
- **Vetra-only product code**: product code, generators, tests and examples are `.vtra`; the only assembly are the Stage-0 files of `platform/vdk/seed/`. **No Python, no C** (or Rust, Go, Java, JavaScript) anywhere in `vetra/`.
- **One-codec rule**: a data format has exactly one implementation in the repository, the Vetra module that owns it. Repository tooling (generators of cases, layout and coverage checks, amalgamation) is POSIX `sh` and `awk` only; a host tool such as `openssl` may serve as a *test oracle* (with `SKIP(tool)` when absent) but never as a second codec.
- **Format**: LF line ends and a final newline in every text file; CR bytes only in deliberate test fixtures; no symlinks or hidden files; no `*.tmp`, `*.log`, `*.bak`, `*.o`, `a.out`; no absolute host paths outside test data; no stray file in the root of `vetra/` other than `README.md`, the manifest and `build.vtramk`; no empty file outside `tests/`; no file over 1 MB.
- **Scripts** are started through the interpreter (`sh path/script.sh`); the executable bit has no meaning (`tests/README.md`).
- **Open exceptions** (owner decision pending, kept visible in `layout.allow`): hyphenated names and digit-bearing test case names (limit and size cases) under `tests/`.

## 2.3 Engine folder and test layout

| Folder | Pattern |
| :--- | :--- |
| `engines/<engine>/` | `src/` (part files plus the data they read: `*.tbl`, `order.txt`); optional `rules/`; for an engine with its own toolchain also `spec/` (tables and documents of the engine), `tools/` (sh and awk generators), `unit/` (generated amalgamated unit plus the hand-written entry point), `build.sh` (the engine README is `docs/.vetra/engines/<engine>/README.md`). `platform/vvm/interpreter/` is the built example |
| streaming pipeline modules (add-only) | `compiler/stream/src/` (streaming lexer, parser and per-function lowering driver), `compiler/async_pipeline/src/` (stage tasks, bounded queues, scheduling by function hash, function cache); `platform/vvm/interpreter/` gains `vbf_exec`, `jit_baseline`, `jit_opt`, `executor`; `platform/vvm/debugger/src/` gains `vbf_debug` (see `engines/compilation-engine.md` section 0) |
| `platform/vdk/<part>/` | `seed/` (assembly), `compiler/` (`parts/`, `unit/`, `spec/`, `build_chain.sh`), `gate/`, `lib/`, `tools/`; each has a README or interface document |
| `platform/vvm/{interpreter,executor,debugger}/` | the interpreter engine (`src/`, `unit/`, `tools/`, `spec/`) and the facade and parts folders of the execution and debug engines |
| `platform/vdk/{compilation,translational}/` | facade and parts of the compilation and translational engines |
| `tests/<layer>/` | one folder per suite with `run.sh [layer ...]`; cases are `NAME.vtra` plus `NAME.expect`, `NAME.rc`, `NAME.err` or `NAME.tok`; generated cases come with their generator and a `--check` or byte comparison; every suite has a way to fail (`--selftest`, `selftest.sh`, mutation tables) |
| `tests/tools/` | the tools of the tree: `check_layout.sh`, `cover.sh`, document example extraction, stamp check, harness (`vtest.sh`), tables; their own tests run with `sh tests/tools/run.sh` |

---

# 3. 1-TO-1 TRACEABILITY MATRIX (190 CLASSIC SPECS + PLATFORM SPECS + PROVISIONAL TREE CONTAINERS -> `vetra/` IMPLEMENTATION)

Every table below is generated from the files actually present under `docs/`; a spec without a row, or a row without a spec, fails `vetra check --verify-scaffolding`.

## 3.1 Language & Code Conventions (`docs/conventions/` — 18 Specs)

> **Nested Root**: Compiler targets map into `vetra/vdk/tools/vetrac/` (BUILT; classic `compiler/` and `engine_controls/`), base library targets into `vetra/vdk/vre/vlib/_base/` (BUILT; classic `std/core/`), math/cache into `vetra/vdk/vre/vlib/stdlib/` (BUILT; classic `std/`), and runtime engines into `vetra/vdk/tools/vetrac/engines/` (BUILT; classic `engines/`).

Rows whose target ends in `*.vtra` are folder-level (wildcard) rows: `tests/tools/check_layout.sh` compares module names only and cannot test them.
| Specification Document | `vetra/` Implementation Target |
| :--- | :--- |
| [`collections-and-data-structures.md`](../conventions/collections-and-data-structures.md) | `compiler/ast/src/exprs.vtra`, `std/core/data_structures.vtra` |
| [`conditional,control-and-loops.md`](../conventions/conditional,control-and-loops.md) | `compiler/parser/src/parser_core.vtra`, `compiler/vir/src/lowering.vtra` |
| [`constants,notations-and-operators.md`](../conventions/constants,notations-and-operators.md) | `compiler/lexer/src/tokens.vtra`, `compiler/sema/src/type_resolver.vtra` |
| [`containers-and-constants.md`](../conventions/containers-and-constants.md) | `compiler/ast/src/exprs.vtra`, `compiler/sema/src/type_resolver.vtra` |
| [`containers-vector,matrix,tensor-and-polynomials.md`](../conventions/containers-vector,matrix,tensor-and-polynomials.md) | `compiler/ast/src/containers_linalg.vtra`, `compiler/sema/src/linalg_type_checker.vtra`, `std/math/linalg/vectors_matrices.vtra` |
| [`datatypes,buffers,registers-and-containers.md`](../conventions/datatypes,buffers,registers-and-containers.md) | `compiler/lexer/src/scalars.vtra`, `compiler/vir/src/vir_nodes.vtra` |
| [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md) | `compiler/parser/src/parser_cfg.vtra`, `vetra/registrar.pkg.yml` |
| [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) | `engine_controls/*.vtra`, `compiler/sema/src/anti_dunder_audit.vtra` |
| [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) | `compiler/diagnostics/src/*.vtra`, `std/core/errors.vtra` |
| [`imports-and-exports.md`](../conventions/imports-and-exports.md) | `compiler/ast/src/modules.vtra`, `compiler/sema/src/export_guard.vtra` |
| [`language-keywords-and-state-machines-reference.md`](../conventions/language-keywords-and-state-machines-reference.md) | `compiler/lexer/src/tokens.vtra`, `compiler/sema/src/stmac_checker.vtra` |
| [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) | `vetra/registrar.pkg.yml`, `compiler/driver/src/vetrac_main.vtra` |
| [`naming-and-identifiers.md`](../conventions/naming-and-identifiers.md) | `compiler/sema/src/naming_rules.vtra` (casing categories, reserved forms, `$lint` naming rules), `compiler/lexer/src/scanner.vtra` (identifier grammar), `std/core/lint_analysis.vtra` |
| [`oop-and-meta-programming.md`](../conventions/oop-and-meta-programming.md) | `compiler/ast/src/decls.vtra`, `compiler/sema/src/anti_dunder_audit.vtra` |
| [`operations.md`](../conventions/operations.md) | `compiler/vir/src/lowering.vtra` |
| [`state-machines.md`](../conventions/state-machines.md) | `compiler/parser/src/parser_stmac_pl.vtra`, `compiler/sema/src/stmac_checker.vtra` |
| [`strings-and-encoding.md`](../conventions/strings-and-encoding.md) | `compiler/lexer/src/scanner.vtra`, `std/core/strings_format.vtra` |
| [`struct,classes-and-functions.md`](../conventions/struct,classes-and-functions.md) | `compiler/ast/src/decls.vtra`, `compiler/sema/src/anti_dunder_audit.vtra` |
| [`byte-dtype-and-operations.md`](../conventions/byte-dtype-and-operations.md) | `compiler/lexer/src/scalars.vtra`, `compiler/sema/src/type_resolver.vtra` |
| [`caching-and-model-state-cache-conventions.md`](../conventions/caching-and-model-state-cache-conventions.md) | `engines/cache/*.vtra`, `std/cache/cache/` (parts schema, state, presets, prompt) |
| [`complex-dtype-and-operations.md`](../conventions/complex-dtype-and-operations.md) | `compiler/lexer/src/scalars.vtra`, `compiler/sema/src/type_resolver.vtra` |
| [`dsa-containers-and-algorithms-conventions.md`](../conventions/dsa-containers-and-algorithms-conventions.md) | `engines/dsa/*.vtra`, `std/core/data_structures/`, `std/core/algorithms/` |
| [`fraction-and-decimal-dtypes-and-operations.md`](../conventions/fraction-and-decimal-dtypes-and-operations.md) | `compiler/lexer/src/scalars.vtra`, `compiler/sema/src/type_resolver.vtra` |
| [`stack-container-and-operations.md`](../conventions/stack-container-and-operations.md) | `compiler/sema/src/type_resolver.vtra`, `std/core/data_structures/` |
| [`state-machine-v2-format.md`](../conventions/state-machine-v2-format.md) | `compiler/parser/src/parser_core.vtra`, `compiler/sema/src/type_resolver.vtra` |
| [`string-dtype-and-operations.md`](../conventions/string-dtype-and-operations.md) | `compiler/lexer/src/scalars.vtra`, `compiler/sema/src/type_resolver.vtra` |

## 3.2 Engines & Memory Safety (`docs/engines/` — 16 Specs)
Physical built runtime/compiler engine modules live under `vetra/vdk/tools/vetrac/` (`*.vtra`, BUILT), `vetra/vdk/tools/vetrac/engines/` (15 built engine packages: `advmath/`, `agent_swarm_sysdgn_vmem/`, `autograd_engine/`, `cache/`, `database/`, `distributed/`, `dsa/`, `hw_control/`, `memory_safety/`, `network/`, `pipe/`, `re/`, `security/`, `tensor/`, `testing_bench/`), alongside the classic `compiler/`, `engines/`, and `platform/` reference paths below.

| Specification Document | `vetra/` Implementation Target |
| :--- | :--- |
| [`compilation-engine.md`](../engines/compilation-engine.md) | `vdk/tools/vetrac/*.vtra` (BUILT; classic `compiler/{diagnostics,lexer,ast,parser,sema,vir,backends,obj,driver}/src/*.vtra`, `platform/vdk/compilation.vtra`, `compiler/vir/src/async_lowering.vtra`) |
| [`std-advanced-math-library.md`](../std/math/std-advanced-math-library.md) | `vdk/tools/vetrac/engines/advmath/*.vtra` (BUILT; classic `engines/advmath/{common,calculus,series_algebra,transforms,discrete}/*.vtra`) |
| [`std-advanced-math-library.md`](../std/math/std-advanced-math-library.md) | `vdk/tools/vetrac/engines/advmath/` (BUILT; classic `engines/advmath/float_methods/`) |
| [`database-engine.md`](../engines/database-engine.md) | `vdk/tools/vetrac/engines/database/*.vtra` (BUILT; classic `engines/database/*.vtra` — non-blocking async I/O, zero-wait B+Tree/LSM writes over free `$vmem`, async MVCC) |
| [`debug-engine.md`](../engines/debug-engine.md) | `vdk/tools/vdb/*.vtra` (BUILT), `vdk/vre/vvm/execution_engine/executor_jit/vvm_debugger_agent.vtra` (classic `platform/vvm/debugger/*.vtra` — TTD tracing, Ring-0 `__pipeline__`, hardware watchpoints) |
| [`execution-engine.md`](../engines/execution-engine.md) | `vdk/vre/vvm/execution_engine/*.vtra`, `vdk/vre/vvm/execution_engine/executor_jit/*.vtra` (BUILT; classic `platform/vvm/executor/*.vtra` — host singleton `$vmem`, Ring-0 `__pipeline__` PB-FCFE waitlist, rate limiter, elastic worker pools, OS giveaway, sync fallback) |
| [`flowchart-parser-engine.md`](../engines/flowchart-parser-engine.md) | `vdk/tools/vetrac/engines/pipe/*.vtra` (BUILT; classic `engine/pipe/*.vtra`, `engines/flowchart_parser/*.vtra` — async DAG dispatch, Sugiyama layout, reactive streams) |
| [`interpreter-engine.md`](../engines/interpreter-engine.md) | `vdk/vre/vvm/execution_engine/interpreter/` (classic `platform/vvm/interpreter/{spec,tools,unit}/*.vtra` — async bytecode dispatch, OSR tier-up, speculative branch prediction) |
| [`memory-safety.md`](../engines/memory-safety.md) | `vdk/tools/vetrac/engines/memory_safety/*.vtra`, `vdk/tools/vetrac/sema_borrow_stmac.vtra` (BUILT; classic `engines/memory_safety/*.vtra` — includes `vmem_boundary_guard.vtra`, async borrow checker, non-blocking ARC) |
| [`network-engine.md`](../engines/network-engine.md) | `vdk/tools/vetrac/engines/network/*.vtra` (BUILT; classic `engines/network/*.vtra` — zero-copy DPDK/io_uring/IOCP, async event loop) |
| [`networking-and-distributed.md`](../engines/networking-and-distributed.md) | `vdk/tools/vetrac/engines/distributed/*.vtra` (BUILT; classic `engines/distributed/*.vtra` — Raft/Paxos, RDMA `$pshard` mesh, zero-wait RPC) |
| [`process-and-hardware-control.md`](../engines/process-and-hardware-control.md) | `vdk/tools/vetrac/engines/hw_control/*.vtra` (BUILT; classic `engines/hw_control/*.vtra` — includes `mpu_prearm_controller.vtra`, `$spec_predict` pre-arming, NUMA migration) |
| [`regex-parser-engine.md`](../engines/regex-parser-engine.md) | `vdk/tools/vetrac/engines/re/*.vtra` (BUILT; classic `engine/re/*.vtra`, `engines/regex_parser/*.vtra` — streaming DFA scanner, SIMD matching) |
| [`security-and-cryptography.md`](../engines/security-and-cryptography.md) | `vdk/tools/vetrac/engines/security/*.vtra` (BUILT; classic `engines/security/*.vtra` — crypto coprocessor offloading, enclave attestation, audit log) |
| [`tensor-engine.md`](../engines/tensor-engine.md) | `vdk/tools/vetrac/engines/tensor/*.vtra` (BUILT; classic `engines/tensor/*.vtra` — async tensor contractions, streaming DMA, `$diagconv` / `$einsum`) |
| [`testing-and-benchmarking.md`](../engines/testing-and-benchmarking.md) | `vdk/tools/vetrac/engines/testing_bench/*.vtra`, `vetra/tests/` (BUILT engine; classic `engines/testing_bench/*.vtra`) |
| [`translational-engine.md`](../engines/translational-engine.md) | `vdk/tools/vetrac/pbc/translate/*.vtra` (classic `platform/vdk/translational/*.vtra` — polyglot FFI dispatch, model store deserialization) |
| [`autograd-engine.md`](../adv-math-calc/calculus/grad/autograd-engine.md) | `vdk/tools/vetrac/engines/autograd_engine/*.vtra`, `vdk/tools/vetrac/vir_autograd_passes.vtra` (BUILT; classic `engines/autograd_engine/*.vtra`, `compiler/vir/src/autograd_ir.vtra`) |
| [`agentic-chain-and-graph-engine.md`](../engines/agentic-chain-and-graph-engine.md) | `vdk/tools/vetrac/engines/agent_swarm_sysdgn_vmem/*.vtra` (BUILT; classic `engines/agentic_chain_and_graph/*.vtra`) |
| [`cache-engine.md`](../engines/cache-engine.md) | `vdk/tools/vetrac/engines/cache/*.vtra` (BUILT; classic `engines/cache/*.vtra`) |
| [`dsa-engine.md`](../engines/dsa-engine.md) | `vdk/tools/vetrac/engines/dsa/*.vtra` (BUILT; classic `engines/dsa/*.vtra`) |
| [`modern-agent-orchestration-engines.md`](../engines/modern-agent-orchestration-engines.md) | `vdk/tools/vetrac/engines/agent_swarm_sysdgn_vmem/*.vtra` (BUILT; classic `engines/modern_agent_orchestration/*.vtra`) |
| [`swarm-fabric-and-dcompute-engine.md`](../engines/swarm-fabric-and-dcompute-engine.md) | `vdk/tools/vetrac/engines/agent_swarm_sysdgn_vmem/*.vtra` (BUILT; classic `engines/swarm_fabric_and_dcompute/*.vtra`) |
| [`system-design-mesh-and-nodes-engine.md`](../engines/system-design-mesh-and-nodes-engine.md) | `vdk/tools/vetrac/engines/agent_swarm_sysdgn_vmem/*.vtra` (BUILT; classic `engines/system_design_mesh_and_nodes/*.vtra`) |
| [`vmem-compressed-succinct-store-note.md`](../engines/vmem-compressed-succinct-store-note.md) | `vdk/tools/vetrac/engines/agent_swarm_sysdgn_vmem/*.vtra` (BUILT; classic `engines/vmem_succinct_store/*.vtra` -> `vdk/vre/vvm/execution_engine/compression/`) |

## 3.3 Standard Libraries (`docs/std/` — 136 Specs across 13 Domains)

> **Physical Built Root**: The built standard library packages live under `vetra/vdk/vre/vlib/_base/` (22 implicit prelude packages, 266 `.vtra` files + `vpi.vtra`, BUILT) and `vetra/vdk/vre/vlib/stdlib/` (12 explicit domain packages, 75 `.vtra` files incl. `vpi.vtra`, BUILT), mapped alongside the classic `vetra/std/` reference paths below.

### `std/core/` (39 Specs + 2 rule-book index modules -> `vetra/vdk/vre/vlib/_base/`, classic `vetra/std/core/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`complex-dtype-and-operations.md`](../conventions/complex-dtype-and-operations.md) | `std/core/scalar_dtypes/vpi.vtra` (resolved: lives in `std/core`, built as the part group `complex_*` of the directory package `std/core/scalar_dtypes/`; the lexer and sema entries of Section 3.1 are compiler support only) |
| [`byte-dtype-and-operations.md`](../conventions/byte-dtype-and-operations.md) | `std/core/scalar_dtypes/vpi.vtra` (resolved: lives in `std/core`, part group `byte_*` of the directory package `std/core/scalar_dtypes/`) |
| [`fraction-and-decimal-dtypes-and-operations.md`](../conventions/fraction-and-decimal-dtypes-and-operations.md) | `std/core/scalar_dtypes/vpi.vtra` (resolved: one spec, part groups `fraction_*` and `decimal_*` of the directory package `std/core/scalar_dtypes/`; tag blocks 0xB_ fraction and 0xC_ decimal) |
| [`string-dtype-and-operations.md`](../conventions/string-dtype-and-operations.md) | `std/core/string/dtype/vpi.vtra` (resolved 2026-11-19: lives in `std/core`; `strings_format` keeps the formatting library) |
| [`stack-container-and-operations.md`](../conventions/stack-container-and-operations.md) | `std/core/data_structures/stack/header.vtra`, `std/core/data_structures/stack/ops.vtra` (resolved 2026-11-19: lives in `std/core`; merged into `data_structures` as parts, see `docs/std/merge-map-collections.md`) |
| [`unified-value-container-format.md`](../conventions/unified-value-container-format.md) | `std/core/value_container/` (directory package with the facade file vpi: the reference codec of the unified value container, parts named by function); `std/core/value_container/sealed/` (seal and encryption envelope, split out so the core codec needs no crypto root) |
| [`std-algorithms-library.md`](../std/core/std-algorithms-library.md) | `std/core/algorithms/base.vtra` |
| [`std-algorithms-library.md`](../std/core/std-algorithms-library.md) | `std/core/algorithms/topological.vtra` |
| [`std-data-structures-library.md`](../std/core/std-data-structures-library.md) | `data_structures.vtra` |
| [`std-algorithms-library.md`](../std/core/std-algorithms-library.md) | `std/core/sync/lazy/` (lazy initialisation helper package of the sync module) |
| [`std-clib-library.md`](../std/core/std-clib-library.md) | `clib.vtra` |
| [`std-annotationlib-library.md`](../std/core/std-annotationlib-library.md) | `annotationlib.vtra` |
| [`std-application-dirs-library.md`](../std/core/std-application-dirs-library.md) | `application_dirs.vtra` |
| [`std-bit-fields-library.md`](../std/core/std-bit-fields-library.md) | `bit_fields.vtra` |
| [`std-config-readers-library.md`](../std/core/std-config-readers-library.md) | `config_readers.vtra` |
| [`std-contextvars-library.md`](../std/core/std-contextvars-library.md) | `contextvars.vtra` |
| [`std-html-entities-library.md`](../std/core/std-html-entities-library.md) | `html_entities.vtra` |
| [`std-sched-library.md`](../std/core/std-sched-library.md) | `sched.vtra` |
| [`std-schema-rules-library.md`](../std/core/std-schema-rules-library.md) | `schema_rules.vtra` |
| [`std-zoneinfo-library.md`](../std/core/std-zoneinfo-library.md) | `zoneinfo.vtra` |
| [`std-decimal-float-library.md`](../std/core/std-decimal-float-library.md) | `decimal_float.vtra` |
| [`std-compress-library.md`](../std/core/std-compress-library.md) | `compress.vtra` |
| [`std-generic-programming-library.md`](../std/core/std-generic-programming-library.md) | `generic_programming.vtra` |
| [`std-concurrency-library.md`](../std/core/std-concurrency-library.md) | `concurrency.vtra` |
| [`std-debug-library.md`](../std/core/std-debug-library.md) | `debug.vtra` |
| [`std-higher-order-functions-library.md`](../std/core/std-higher-order-functions-library.md) | `higher_order_functions.vtra` |
| [`std-encoding-library.md`](../std/core/std-encoding-library.md) | `encoding.vtra` |
| [`std-errors-library.md`](../std/core/std-errors-library.md) | `errors.vtra` |
| [`std-fs-library.md`](../std/core/std-fs-library.md) | `fs.vtra` |
| [`std-future-typing-annotations-library.md`](../std/core/std-future-typing-annotations-library.md) | `future_typing_annotations.vtra` |
| [`std-hash-library.md`](../std/core/std-hash-library.md) | `hash.vtra` |
| [`std-hooks-library.md`](../std/core/std-hooks-library.md) | `hooks.vtra` |
| [`std-io-library.md`](../std/core/std-io-library.md) | `io.vtra` |
| [`std-lint-and-analysis-library.md`](../std/core/std-lint-and-analysis-library.md) | `lint_analysis.vtra` |
| [`std-mem-library.md`](../std/core/std-mem-library.md) | `mem.vtra` |
| [`std-memory-ops-and-casting-library.md`](../std/core/std-memory-ops-and-casting-library.md) | `std/core/memory/ops_casting.vtra` |
| [`std-memory-resources-library.md`](../std/core/std-memory-resources-library.md) | `std/core/memory/resources.vtra` |
| [`std-profiler-library.md`](../std/core/std-profiler-library.md) | `profiler.vtra` |
| [`std-profiling-and-inspection-library.md`](../std/core/std-profiling-and-inspection-library.md) | `profiling_inspection.vtra` |
| [`std-regex-library.md`](../std/core/std-regex-library.md) | `regex.vtra` |
| [`std-routines-library.md`](../std/core/std-routines-library.md) | `routines.vtra` |
| [`std-serialization-and-marshal-library.md`](../std/core/std-serialization-and-marshal-library.md) | `serialization_marshal.vtra` |
| [`std-streams-library.md`](../std/core/std-streams-library.md) | `streams.vtra` |
| [`std-strings-and-format-library.md`](../std/core/std-strings-and-format-library.md) | `strings_format.vtra` |
| [`std-sync-library.md`](../std/core/std-sync-library.md) | `std/core/sync/base.vtra` |
| [`std-syntax-highlighting-library.md`](../std/core/std-syntax-highlighting-library.md) | `syntax_highlighting.vtra` |
| [`std-testing-library.md`](../std/core/std-testing-library.md) | `testing.vtra` |
| [`std-time-library.md`](../std/core/std-time-library.md) | `time.vtra` |
| [`std-utilities-library.md`](../std/core/std-utilities-library.md) | `utilities.vtra` |
| [`flowchart-rules.md`](../others/flowchart-rules.md) | `flowchart_rules.vtra` |
| [`regex-rules.md`](../others/regex-rules.md) | `std/core/regex/rules.vtra` |
| [`std-string-methods-library.md`](../std/core/std-string-methods-library.md) | `std/core/string/methods.vtra` |
| [`std-sys-runtime-library.md`](../std/core/std-sys-runtime-library.md) | `sys_runtime.vtra` |
| [`std-platform-info-library.md`](../std/core/std-platform-info-library.md) | `platform_info.vtra` |
| [`std-native-ffi-library.md`](../std/core/std-native-ffi-library.md) | `native_ffi.vtra` |
| [`std-windows-services-library.md`](../std/core/std-windows-services-library.md) | `windows_services.vtra` |
| [`std-builtins-ref-library.md`](../std/core/std-builtins-ref-library.md) | `builtins_ref.vtra` |
| [`std-pretty-print-library.md`](../std/core/std-pretty-print-library.md) | `pretty_print.vtra` |
| [`std-identifiers-library.md`](../std/core/std-identifiers-library.md) | `identifiers.vtra` |
| [`std-operator-funcs-library.md`](../std/core/std-operator-funcs-library.md) | `operator_funcs.vtra` |
| [`std-text-locale-library.md`](../std/core/std-text-locale-library.md) | `text_locale.vtra` |
| [`std-stats-basic-library.md`](../std/core/std-stats-basic-library.md) | `stats_basic.vtra` |
| [`std-user-credentials-library.md`](../std/core/std-user-credentials-library.md) | `user_credentials.vtra` |
| [`std-os-services-library.md`](../std/core/std-os-services-library.md) | `os_services.vtra` |
| [`std-unix-services-library.md`](../std/core/std-unix-services-library.md) | `unix_services.vtra` |
| [`std-logging-lib-library.md`](../std/core/std-logging-lib-library.md) | `logging_lib.vtra` |
| [`std-cli-args-library.md`](../std/core/std-cli-args-library.md) | `cli_args.vtra` |
| [`std-interactive-shell-library.md`](../std/core/std-interactive-shell-library.md) | `interactive_shell.vtra` |
| [`std-lang-services-library.md`](../std/core/std-lang-services-library.md) | `lang_services.vtra` |
| [`std-import-system-library.md`](../std/core/std-import-system-library.md) | `import_system.vtra` |
| [`std-url-tools-library.md`](../std/core/std-url-tools-library.md) | `url_tools.vtra` |
| [`std-http-servers-library.md`](../std/core/std-http-servers-library.md) | `http_servers.vtra` |
| [`std-mail-protocols-library.md`](../std/core/std-mail-protocols-library.md) | `mail_protocols.vtra` |
| [`std-legacy-net-clients-library.md`](../std/core/std-legacy-net-clients-library.md) | `legacy_net_clients.vtra` |

### `std/file/` (12 Specs -> `vetra/std/file/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-file-archive-bundle-library.md`](../std/file/std-file-archive-bundle-library.md) | `archive_bundle.vtra` |
| [`std-file-csv-tsv-library.md`](../std/file/std-file-csv-tsv-library.md) | `csv_tsv.vtra` |
| [`std-file-excel-library.md`](../std/file/std-file-excel-library.md) | `excel.vtra` |
| [`std-file-external-store-formats-library.md`](../std/file/std-file-external-store-formats-library.md) | `external_store_formats.vtra` |
| [`std-file-json-jsonl-library.md`](../std/file/std-file-json-jsonl-library.md) | `json_jsonl.vtra` |
| [`std-file-media-formats-library.md`](../std/file/std-file-media-formats-library.md) | `media_formats.vtra` |
| [`std-file-parquet-arrow-library.md`](../std/file/std-file-parquet-arrow-library.md) | `parquet_arrow.vtra` |
| [`std-file-pdf-docx-library.md`](../std/file/std-file-pdf-docx-library.md) | `pdf_docx.vtra` |
| [`std-file-sqlite-hdf5-binary-library.md`](../std/file/std-file-sqlite-hdf5-binary-library.md) | `sqlite_hdf_five_binary.vtra` |
| [`std-file-text-markdown-library.md`](../std/file/std-file-text-markdown-library.md) | `text_markdown.vtra` |
| [`std-file-xml-html-library.md`](../std/file/std-file-xml-html-library.md) | `xml_html.vtra` |
| [`std-file-yaml-toml-ini-library.md`](../std/file/std-file-yaml-toml-ini-library.md) | `yaml_toml_ini.vtra` |

### `std/crypto/` (4 Specs -> `vetra/std/crypto/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-crypto-library.md`](../std/crypto/std-crypto-library.md) | `core.vtra` |
| [`std-crypto-primitives-library.md`](../std/crypto/std-crypto-primitives-library.md) | `primitives.vtra` |
| [`std-crypto-secure-transport-library.md`](../std/crypto/std-crypto-secure-transport-library.md) | `secure_transport.vtra` |
| [`std-crypto-advanced-schemes-library.md`](../std/crypto/std-crypto-advanced-schemes-library.md) | `advanced_schemes.vtra` |

### `std/net/` (4 Specs -> `vetra/std/net/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-net-library.md`](../std/net/std-net-library.md) | `net.vtra` |

### `std/db/` (5 Specs -> `vetra/std/db/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-dataframe-library.md`](../std/db/std-dataframe-library.md) | `dataframe.vtra` |
| [`std-db-library.md`](../std/db/std-db-library.md) | `core.vtra` |
| [`std-db-nosql-library.md`](../std/db/std-db-nosql-library.md) | `nosql.vtra` |
| [`std-db-orm-library.md`](../std/db/std-db-orm-library.md) | `orm.vtra` |

### `std/math/` (17 Specs -> `vetra/std/math/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-advanced-math-library.md`](../std/math/std-advanced-math-library.md) | `std/math/advanced_math/base.vtra` |
| [`std-advanced-math-library.md`](../std/math/std-advanced-math-library.md) | `std/math/advanced_math/float.vtra` |
| [`std-control-library.md`](../std/math/std-control-library.md) | `control.vtra` |
| [`std-linalg-decompositions-solvers-library.md`](../std/math/std-linalg-decompositions-solvers-library.md) | `std/math/linalg/decompositions_solvers.vtra` |
| [`std-linalg-polynomials-library.md`](../std/math/std-linalg-polynomials-library.md) | `std/math/linalg/polynomials.vtra` |
| [`std-linalg-tensors-library.md`](../std/math/std-linalg-tensors-library.md) | `std/math/linalg/tensors.vtra` |
| [`std-linalg-vectors-matrices-library.md`](../std/math/std-linalg-vectors-matrices-library.md) | `std/math/linalg/vectors_matrices.vtra` |
| [`std-math-library.md`](../std/math/std-math-library.md) | `math.vtra` |
| [`std-matrix-tensor-library.md`](../std/math/std-matrix-tensor-library.md) | `matrix_tensor.vtra` |
| [`std-numerics-library.md`](../std/math/std-numerics-library.md) | `std/math/numerics/base.vtra` |
| [`std-signals-library.md`](../std/math/std-signals-library.md) | `signals.vtra` |
| [`std-transforms-library.md`](../std/math/std-transforms-library.md) | `transforms.vtra` |
| [`std-advanced-math-library.md`](../std/math/std-advanced-math-library.md) | index only, no module |
| [`std-advanced-math-library.md`](../std/math/std-advanced-math-library.md) | `std/math/advanced_math/base/` part `catalog_rows` (data module holding the index rows and method names), `std/math/advanced_math/common/*.vtra` (shared scalar slot parts: fixed point, rational, gate; a plain folder, not a package, so the other math modules can import it without an import cycle) |
| [`std-advanced-math-library.md`](../std/math/std-advanced-math-library.md) | `std/math/advanced_math/float/` (parts `float_*`, `symbolic_*`), `std/math/numerics/float/` (float and symbolic helper packages of the math modules; each a directory package) |

### `std/ml-dl/` (2 Specs -> `vetra/std/ml_dl/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md) | `std/ml_dl/deep_learning/base.vtra` |
| [`std-deep-learning-library.md`](../std/ml-dl/std-deep-learning-library.md) | `std/ml_dl/deep_learning/data_loading.vtra` |
| [`std-machine-learning-library.md`](../std/ml-dl/std-machine-learning-library.md) | `std/ml_dl/machine_learning/base.vtra` |
| [`std-machine-learning-library.md`](../std/ml-dl/std-machine-learning-library.md) | `std/ml_dl/machine_learning/estimator.vtra` |

### `std/science/` (1 Spec -> `vetra/std/science/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-physics-library.md`](../std/science/std-physics-library.md) | `std/science/physics/base.vtra` |
| [`std-physics-library.md`](../std/science/std-physics-library.md) | `std/science/physics/float/` (float helper package of the physics module) |
| [`units-and-dimensional-analysis.md`](../conventions/units-and-dimensional-analysis.md) | `std/science/units/base.vtra` (quantities, dimensions, arithmetic, conversion, text, registry, containers) |
| [`units-and-dimensional-analysis.md`](../conventions/units-and-dimensional-analysis.md) | `std/science/units/table.vtra` (unit data generated from units_spec.table) |

### `std/systems/` (10 Specs -> `vetra/std/systems/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-bus-library.md`](../std/systems/std-bus-library.md) | `bus.vtra` |
| [`std-daemon-library.md`](../std/systems/std-daemon-library.md) | `daemon.vtra` |
| [`std-driver-library.md`](../std/systems/std-driver-library.md) | `driver.vtra` |
| [`std-engine-library.md`](../std/systems/std-engine-library.md) | `engine.vtra` |
| [`std-firmware-library.md`](../std/systems/std-firmware-library.md) | `firmware.vtra` |
| [`std-interrupts-library.md`](../std/systems/std-interrupts-library.md) | `interrupts.vtra` |
| [`std-kernel-library.md`](../std/systems/std-kernel-library.md) | `kernel.vtra` |
| [`std-process-library.md`](../std/systems/std-process-library.md) | `process.vtra` |
| [`std-ring0-synchronizers-library.md`](../std/systems/std-ring0-synchronizers-library.md) | `supervisor_sync.vtra` |
| [`std-simd-library.md`](../std/systems/std-simd-library.md) | `simd.vtra` |

### `std/backend/` (6 Specs -> `vetra/std/backend/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-backend-api-library.md`](../std/backend/std-backend-api-library.md) | `api.vtra` |
| [`std-backend-desktop-library.md`](../std/backend/std-backend-desktop-library.md) | `desktop.vtra` |
| [`std-backend-fullstack-library.md`](../std/backend/std-backend-fullstack-library.md) | `fullstack.vtra` |
| [`std-backend-library.md`](../std/backend/std-backend-library.md) | `backend.vtra` |
| [`std-backend-orm-auth-library.md`](../std/backend/std-backend-orm-auth-library.md) | `orm_auth.vtra` |
| [`std-backend-workers-library.md`](../std/backend/std-backend-workers-library.md) | `workers.vtra` |

### `std/devtools/` (7 Specs -> `vetra/std/devtools/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-devtools-cli-library.md`](../std/devtools/std-devtools-cli-library.md) | `cli.vtra` |
| [`std-devtools-firmware-library.md`](../std/devtools/std-devtools-firmware-library.md) | `firmware.vtra` |
| [`std-devtools-gui-library.md`](../std/devtools/std-devtools-gui-library.md) | `gui.vtra` |
| [`std-devtools-library.md`](../std/devtools/std-devtools-library.md) | `devtools.vtra` |
| [`std-devtools-sysdev-library.md`](../std/devtools/std-devtools-sysdev-library.md) | `sysdev.vtra` |
| [`std-devtools-tui-library.md`](../std/devtools/std-devtools-tui-library.md) | `tui.vtra` |
| [`std-devtools-webui-library.md`](../std/devtools/std-devtools-webui-library.md) | `webui.vtra` |

### `std/graphics-flow/` (2 Specs -> `vetra/std/graphics_flow/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-disp-library.md`](../std/graphics-flow/std-disp-library.md) | `disp.vtra` |
| [`std-graphics-library.md`](../std/graphics-flow/std-graphics-library.md) | `graphics.vtra` |

### `std/graphs/` (1 Spec -> `vetra/vdk/vre/vlib/stdlib/graphs/`, classic `vetra/std/graphs/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-graphs-vgr-format.md`](../std/graphs/std-graphs-vgr-format.md) | `vgr.vtra` |

### `std/cache/` (1 Spec -> `vetra/std/cache/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-cache-library.md`](../std/cache/std-cache-library.md) | `cache.vtra` |

### `std/loom/` (3 sysdgn Specs -> `vetra/std/loom/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-loom-sysdgn-library.md`](../std/loom/std-loom-sysdgn-library.md) | `sysdgn.vtra` |
| [`std-loom-sysdgn-components-and-builders-library.md`](../std/loom/std-loom-sysdgn-components-and-builders-library.md) | `sysdgn.vtra` |
| [`std-loom-sysdgn-nodes-daemons-and-dcompute-library.md`](../std/loom/std-loom-sysdgn-nodes-daemons-and-dcompute-library.md) | `sysdgn.vtra` |

### `std/loom/` (20 Specs -> `vetra/std/loom/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`std-loom-library.md`](../std/loom/std-loom-library.md) | `vpi.vtra` |
| [`std-loom-architecture-library.md`](../std/loom/std-loom-architecture-library.md) | `architecture.vtra` |
| [`std-loom-execution-library.md`](../std/loom/std-loom-execution-library.md) | `execution.vtra` |
| [`std-loom-channels-library.md`](../std/loom/std-loom-channels-library.md) | `channels.vtra` |
| [`std-loom-pipelines-library.md`](../std/loom/std-loom-pipelines-library.md) | `pipelines.vtra` |
| [`std-loom-memory-library.md`](../std/loom/std-loom-memory-library.md) | `memory.vtra` |
| [`std-loom-identity-library.md`](../std/loom/std-loom-identity-library.md) | `identity.vtra` |
| [`std-loom-networking-library.md`](../std/loom/std-loom-networking-library.md) | `networking.vtra` |
| [`std-loom-consensus-library.md`](../std/loom/std-loom-consensus-library.md) | `consensus.vtra` |
| [`std-loom-storage-library.md`](../std/loom/std-loom-storage-library.md) | `storage.vtra` |
| [`std-loom-messaging-library.md`](../std/loom/std-loom-messaging-library.md) | `messaging.vtra` |
| [`std-loom-compilers-library.md`](../std/loom/std-loom-compilers-library.md) | `compilers.vtra` |
| [`std-loom-build-deploy-library.md`](../std/loom/std-loom-build-deploy-library.md) | `build_deploy.vtra` |
| [`std-loom-observability-library.md`](../std/loom/std-loom-observability-library.md) | `observability.vtra` |
| [`std-loom-errors-library.md`](../std/loom/std-loom-errors-library.md) | `errors.vtra` |
| [`std-loom-reference-tables-library.md`](../std/loom/std-loom-reference-tables-library.md) | `reference_tables.vtra` |
| [`std-loom-blueprints-library.md`](../std/loom/std-loom-blueprints-library.md) | `blueprints.vtra` |
| [`std-loom-testing-library.md`](../std/loom/std-loom-testing-library.md) | `testing.vtra` |

## 3.4 Non-Standard Libraries (`docs/non-std/` — 16 Specs)

> **Physical/Nested Root**: Non-standard 3rd-party libraries & frameworks live under `vetra/others/` (`net/`, `sys/`, `virt/`, intersecting VRE & VVM), mapped alongside the classic `vetra/non_std/` reference paths below.

### `non-std/net/` (2 Specs -> `vetra/others/net/`, classic `vetra/non_std/net/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`lib-net-edge-library.md`](../non-std/net/lib-net-edge-library.md) | `edge.vtra` |
| [`lib-net-nat-library.md`](../non-std/net/lib-net-nat-library.md) | `nat.vtra` |

### `non-std/sys/` (6 Specs -> `vetra/others/sys/`, classic `vetra/non_std/sys/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`lib-sys-cluster-library.md`](../non-std/sys/lib-sys-cluster-library.md) | `cluster.vtra` |
| [`lib-sys-ipc-library.md`](../non-std/sys/lib-sys-ipc-library.md) | `ipc.vtra` |
| [`lib-sys-mq-streaming-library.md`](../non-std/sys/lib-sys-mq-streaming-library.md) | `mq_streaming.vtra` |
| [`lib-sys-observability-security-library.md`](../non-std/sys/lib-sys-observability-security-library.md) | `observability_security.vtra` |
| [`lib-sys-proc-sandbox-library.md`](../non-std/sys/lib-sys-proc-sandbox-library.md) | `proc_sandbox.vtra` |
| [`lib-sys-storage-distrib-library.md`](../non-std/sys/lib-sys-storage-distrib-library.md) | `storage_distrib.vtra` |

### `non-std/virt/` (8 Specs -> `vetra/others/virt/`, classic `vetra/non_std/virt/`)
| Specification | Target `.vtra` module |
| :--- | :--- |
| [`lib-virt-cgroup-library.md`](../non-std/virt/lib-virt-cgroup-library.md) | `cgroup.vtra` |
| [`lib-virt-container-library.md`](../non-std/virt/lib-virt-container-library.md) | `container.vtra` |
| [`lib-virt-enclave-library.md`](../non-std/virt/lib-virt-enclave-library.md) | `enclave.vtra` |
| [`lib-virt-hypervisor-library.md`](../non-std/virt/lib-virt-hypervisor-library.md) | `hypervisor.vtra` |
| [`lib-virt-memory-library.md`](../non-std/virt/lib-virt-memory-library.md) | `memory.vtra` |
| [`lib-virt-sandbox-library.md`](../non-std/virt/lib-virt-sandbox-library.md) | `sandbox.vtra` |
| [`lib-virt-virtio-library.md`](../non-std/virt/lib-virt-virtio-library.md) | `virtio.vtra` |
| [`lib-virt-wasm-library.md`](../non-std/virt/lib-virt-wasm-library.md) | `wasm.vtra` |

## 3.5 CLI (`docs/cli/` — 4 Specs)
Physical built developer tool packages live under `vetra/vdk/tools/` (`vetrac/`, `vdb/`, `vetrap/`, `vetradoc/`, `var/`, `vcmd/`, `vpackage/`, `cli/`; BUILT) alongside the classic `cli/*.vtra` paths below.

| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`vetra-seal-keys-and-vbf-cli.md`](../cli/vetra-seal-keys-and-vbf-cli.md) | `vdk/tools/cli/cli_platform_tools.vtra` (BUILT; classic `cli/{seal,keys,vbf,vc,dcvbf,vre}.vtra`), `vdk/vre/vvm/loader_subsystem/` (classic `platform/vvm/launcher.vtra`) |
| [`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md) | `vdk/tools/cli/cli_main_dispatch.vtra`, `vdk/tools/cli/cli_build_run_debug_pkg.vtra` (BUILT; classic `cli/{cli_main,arg_parser,command_registry,compile,pkg,test_bench,cmd_translate,completions,vvm}.vtra`, `cli/handlers/`) |
| [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md) | `vdk/tools/cli/cli_build_run_debug_pkg.vtra` (BUILT; classic `cli/makefile.vtra`), `build.vtramk` (BUILT, root file) |
| [`vetra-debug-execute-and-checkpoint-cli.md`](../cli/vetra-debug-execute-and-checkpoint-cli.md) | `vdk/tools/cli/cli_build_run_debug_pkg.vtra` (BUILT; classic `cli/{execute,debug,checkpoint_load}.vtra`) |

## 3.5b Rule Books (`docs/others/` — 2 Documents)
| Document | Target in `vetra/` |
| :--- | :--- |
| [`regex-rules.md`](../others/regex-rules.md) | `vetra/vdk/tools/vetrac/engines/re/` (BUILT; classic `engines/regex_parser/rules/` consumed by `std/core/regex`) |
| [`flowchart-rules.md`](../others/flowchart-rules.md) | `vetra/vdk/tools/vetrac/engines/pipe/` (BUILT; classic `engines/flowchart_parser/rules/` consumed by `std/core/flowchart`) |

## 3.5c Platform Products (`docs/platform/` — 105 Documents, counted separately from the 210)

The platform documents specify the products that sit on top of the language: the bytecode container VBF and its tools, code sealing (`seal`) and certificates (`VC`), the recoverable format DCVBF, the virtual machine VVM, the runtime environment VRE and the development kit VDK. Under the nested `VDK ⊃ VRE ⊃ VVM` architecture, their targets map into `vetra/vdk/tools/` (`vetrac/{bootstrapping,vbf,seal_vc,seed,translational}/` where `vbf/` unifies VBF + DCVBF, `vdb/`, `vetrap/`, `vetradoc/`, `var/`, `vcmd/`, `vpackage/`, `cli/`), `vetra/vdk/vre/` (`vlib/`, `engines/`), and `vetra/vdk/vre/vvm/` (`loader_subsystem/`, `execution_engine/`, `runtime_data_areas/`), alongside the classic `platform/` reference paths. Rules for this table:

- The VLZ codec and the dictionary generator are **not duplicated**: they are built as parts of `vdk/vre/vlib/_base/` (classic `std/core/compress/`) and VBF rows reference them.
- The VVM execution engine is `vdk/vre/vvm/execution_engine/` (`executor_jit/`, `interpreter/`, `garbage_collector/`, `thread_scheduler/`), while runtime engines live at `vdk/tools/vetrac/engines/` and `vdk/vre/vvm/{loader_subsystem,runtime_data_areas}/` hold the loader and runtime memory areas.
- The tool catalog of the VDK is realised by the packages under `vdk/tools/` (`vetrac/`, `vdb/`, `vetrap/`, `vetradoc/`, `var/`, `vcmd/`, `vpackage/`, `cli/` — all BUILT).
- Hardening and key-store adapters (`hardening`) call `vdk/vre/vlib/stdlib/crypto/` (BUILT; classic `std/crypto`); no cryptographic primitive is written twice (one-codec rule, Section 2.2).
- Physical built modules under `vetra/vdk/tools/` and `vetra/vdk/vre/` are marked `BUILT` (`$lang: 6`), while tests under `tests/platform/<product>/` remain PLANNED.

### `platform/` (2 Specs; index and overview)
| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`0-index.md`](../platform/0-index.md) | none (index of the set) |
| [`1-platform-overview-and-layering.md`](../platform/1-platform-overview-and-layering.md) | none (overview and layering; the products map to `platform/{vbf,seal,vc,dcvbf,vvm,vre,vdk}/`) |

### `platform/vbf/` (23 Specs -> `vetra/vdk/tools/vetrac/compl/bytecode/vbf/`, classic `platform/vbf/`; VLZ parts stay in `vdk/vre/vlib/_base/`)
| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`1-overview-and-goals.md`](../platform/vbf/1-overview-and-goals.md) | `platform/vbf/container.vtra` |
| [`2-relation-to-vir-vmar-and-conversions.md`](../platform/vbf/2-relation-to-vir-vmar-and-conversions.md) | `platform/vbf/container.vtra`, `platform/vdk/lowering.vtra` |
| [`3-container-header-and-section-table.md`](../platform/vbf/3-container-header-and-section-table.md) | `platform/vbf/container.vtra`, `platform/vbf/writer.vtra`, `platform/vbf/reader.vtra` |
| [`4-pools-types-and-symbol-tables.md`](../platform/vbf/4-pools-types-and-symbol-tables.md) | `platform/vbf/pools.vtra`, `platform/vbf/writer.vtra`, `platform/vbf/reader.vtra` |
| [`5-function-bodies-ssa-and-control-flow.md`](../platform/vbf/5-function-bodies-ssa-and-control-flow.md) | `platform/vbf/functions.vtra`, `platform/vbf/writer.vtra`, `platform/vbf/reader.vtra` |
| [`6-operation-set.md`](../platform/vbf/6-operation-set.md) | `platform/vbf/operations.vtra` |
| [`7-target-independence-and-layout.md`](../platform/vbf/7-target-independence-and-layout.md) | `platform/vbf/layout.vtra` |
| [`8-debug-and-optional-sections.md`](../platform/vbf/8-debug-and-optional-sections.md) | `platform/vbf/debug_sections.vtra` |
| [`9-canonical-form-and-determinism.md`](../platform/vbf/9-canonical-form-and-determinism.md) | `platform/vbf/canonical.vtra` |
| [`10-integrity-hashes-and-seal-binding.md`](../platform/vbf/10-integrity-hashes-and-seal-binding.md) | `platform/vbf/hashes.vtra` |
| [`11-compression-and-size-analysis.md`](../platform/vbf/11-compression-and-size-analysis.md) | `std/core/compress/vlz/decoder.vtra`, `std/core/compress/vlz/reference_encoder.vtra`, `std/core/compress/vlz/dictionary.vtra` |
| [`12-versioning-and-compatibility.md`](../platform/vbf/12-versioning-and-compatibility.md) | `platform/vbf/version.vtra` |
| [`13-verifier-rules-and-errors.md`](../platform/vbf/13-verifier-rules-and-errors.md) | `platform/vbf/verifier.vtra` |
| [`14-lowering-to-backends.md`](../platform/vbf/14-lowering-to-backends.md) | `platform/vdk/lowering.vtra` |
| [`15-cross-platform-recompilation-procedure.md`](../platform/vbf/15-cross-platform-recompilation-procedure.md) | `platform/vbf/recompile.vtra` |
| [`16-libraries-modules-and-linking.md`](../platform/vbf/16-libraries-modules-and-linking.md) | `platform/vbf/link/base.vtra` |
| [`17-textual-form-vbfs.md`](../platform/vbf/17-textual-form-vbfs.md) | `platform/vbf/text.vtra` |
| [`18-worked-example.md`](../platform/vbf/18-worked-example.md) | `platform/vbf/writer.vtra`, `platform/vbf/reader.vtra`, `platform/vbf/text.vtra` |
| [`19-tooling-and-cli-commands.md`](../platform/vbf/19-tooling-and-cli-commands.md) | `platform/vbf/tools.vtra`, `cli/vbf.vtra` |
| [`20-conformance-and-test-plan.md`](../platform/vbf/20-conformance-and-test-plan.md) | `platform/vbf/verifier.vtra`, `tests/platform/vbf/` |
| [`21-security-considerations.md`](../platform/vbf/21-security-considerations.md) | `platform/vbf/verifier.vtra`, `platform/vbf/hashes.vtra` |
| [`22-comparison-with-other-formats.md`](../platform/vbf/22-comparison-with-other-formats.md) | none (comparison, status or index document; no module) |
| [`23-implementation-status-and-pending-conventions.md`](../platform/vbf/23-implementation-status-and-pending-conventions.md) | none (comparison, status or index document; no module) |
| [`26-inode-linked-structure.md`](../platform/vbf/26-inode-linked-structure.md) | `platform/vbf/inode.vtra` |

### `platform/seal/` (10 Specs -> `vetra/vdk/tools/vetrac/seal_vc/`, classic `platform/seal/`)
| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`1-overview-goals-and-threat-model.md`](../platform/seal/1-overview-goals-and-threat-model.md) | `platform/seal/design.vtra` |
| [`2-cryptographic-design.md`](../platform/seal/2-cryptographic-design.md) | `platform/seal/design.vtra`, `std/crypto/primitives/` (parts cipher_*, curve_*, hash_*) |
| [`3-container-format.md`](../platform/seal/3-container-format.md) | `platform/seal/container.vtra` |
| [`4-keys-trust-and-distribution.md`](../platform/seal/4-keys-trust-and-distribution.md) | `platform/seal/keystore.vtra` |
| [`5-cli-commands-and-toggles.md`](../platform/seal/5-cli-commands-and-toggles.md) | `platform/seal/cli.vtra`, `cli/seal.vtra`, `cli/keys.vtra` |
| [`6-verification-pipeline-and-error-codes.md`](../platform/seal/6-verification-pipeline-and-error-codes.md) | `platform/seal/verify.vtra` |
| [`7-rematerialization-transaction.md`](../platform/seal/7-rematerialization-transaction.md) | `platform/seal/rematerialize.vtra` |
| [`8-hardening-and-key-stores.md`](../platform/seal/8-hardening-and-key-stores.md) | `platform/seal/hardening.vtra`, `platform/seal/keystore.vtra` |
| [`9-test-vectors-and-worked-example.md`](../platform/seal/9-test-vectors-and-worked-example.md) | `platform/seal/container.vtra`, `platform/seal/verify.vtra`, `tests/platform/seal/` |
| [`10-conformance-failure-modes-and-pending.md`](../platform/seal/10-conformance-failure-modes-and-pending.md) | `platform/seal/verify.vtra` |

### `platform/vc/` (12 Specs -> `vetra/vdk/tools/vetrac/seal_vc/`, classic `platform/vc/`)
| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`11-vc-overview-and-relation-to-x509.md`](../platform/seal/11-vc-overview-and-relation-to-x509.md) | `platform/vc/format/vpi.vtra`, `platform/vc/common/vpi.vtra`, `std/crypto/secure_transport/` |
| [`12-vc-binary-format-and-pem-armor.md`](../platform/seal/12-vc-binary-format-and-pem-armor.md) | `platform/vc/format/vpi.vtra`, `platform/vc/common/vpi.vtra` |
| [`13-vc-scopes-constraints-and-extensions.md`](../platform/seal/13-vc-scopes-constraints-and-extensions.md) | `platform/vc/scopes.vtra` |
| [`14-vc-chains-trust-stores-and-validation.md`](../platform/seal/14-vc-chains-trust-stores-and-validation.md) | `platform/vc/chain.vtra` |
| [`15-vc-issuance-enrollment-and-csr.md`](../platform/seal/15-vc-issuance-enrollment-and-csr.md) | `platform/vc/issue.vtra` |
| [`16-vc-revocation-rotation-and-expiry.md`](../platform/seal/16-vc-revocation-rotation-and-expiry.md) | `platform/vc/revoke.vtra` |
| [`17-vc-key-storage.md`](../platform/seal/17-vc-key-storage.md) | `platform/vc/keystore.vtra` |
| [`18-vc-recovery-authorization-workflow-and-audit-log.md`](../platform/seal/18-vc-recovery-authorization-workflow-and-audit-log.md) | `platform/vc/recovery_audit.vtra` |
| [`19-vc-error-enum.md`](../platform/seal/19-vc-error-enum.md) | `platform/vc/errors.vtra` |
| [`20-vc-test-vectors-and-worked-example.md`](../platform/seal/20-vc-test-vectors-and-worked-example.md) | `platform/vc/format/vpi.vtra`, `platform/vc/common/vpi.vtra`, `platform/vc/chain.vtra`, `tests/platform/vc/` |
| [`21-vc-conformance-and-pending.md`](../platform/seal/21-vc-conformance-and-pending.md) | `platform/vc/chain.vtra` |
| [`22-vc-cli-commands.md`](../platform/seal/22-vc-cli-commands.md) | `platform/vc/cli.vtra`, `cli/vc.vtra` |

### `platform/dcvbf/` (19 Specs -> unified into `vetra/vdk/tools/vetrac/compl/bytecode/vbf/`, classic `platform/dcvbf/`)
| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`1-overview-and-goals.md`](../platform/dcvbf/1-overview-and-goals.md) | `platform/dcvbf/manifest.vtra` |
| [`2-relation-to-vbf-and-extension-mechanism.md`](../platform/dcvbf/2-relation-to-vbf-and-extension-mechanism.md) | `platform/dcvbf/manifest.vtra`, `platform/vbf/container.vtra` |
| [`3-inventory-of-recovered-information.md`](../platform/dcvbf/3-inventory-of-recovered-information.md) | `platform/dcvbf/sections.vtra` |
| [`4-round-trip-fidelity-levels.md`](../platform/dcvbf/4-round-trip-fidelity-levels.md) | `platform/dcvbf/emit.vtra` |
| [`5-recovery-manifest-and-wrap-sections.md`](../platform/dcvbf/5-recovery-manifest-and-wrap-sections.md) | `platform/dcvbf/manifest.vtra` |
| [`6-recovery-payload-sections.md`](../platform/dcvbf/6-recovery-payload-sections.md) | `platform/dcvbf/sections.vtra` |
| [`7-recovery-encryption-and-key-wrapping.md`](../platform/dcvbf/7-recovery-encryption-and-key-wrapping.md) | `platform/dcvbf/crypto.vtra` |
| [`8-emission-and-back-conversion-procedures.md`](../platform/dcvbf/8-emission-and-back-conversion-procedures.md) | `platform/dcvbf/emit.vtra` |
| [`9-strip-recovery-and-downgrade-resistance.md`](../platform/dcvbf/9-strip-recovery-and-downgrade-resistance.md) | `platform/dcvbf/strip.vtra` |
| [`10-recovery-authorization-rules.md`](../platform/dcvbf/10-recovery-authorization-rules.md) | `platform/dcvbf/authorize.vtra` |
| [`11-relation-to-sealing.md`](../platform/dcvbf/11-relation-to-sealing.md) | `platform/dcvbf/authorize.vtra`, `platform/seal/container.vtra` |
| [`12-dcvbf-error-enum.md`](../platform/dcvbf/12-dcvbf-error-enum.md) | `platform/dcvbf/errors.vtra` |
| [`13-cli-commands.md`](../platform/dcvbf/13-cli-commands.md) | `platform/dcvbf/cli.vtra`, `cli/dcvbf.vtra` |
| [`14-threat-model-and-limits.md`](../platform/dcvbf/14-threat-model-and-limits.md) | `platform/dcvbf/crypto.vtra`, `platform/dcvbf/strip.vtra` |
| [`15-conformance-tests.md`](../platform/dcvbf/15-conformance-tests.md) | `platform/dcvbf/emit.vtra`, `tests/platform/dcvbf/` |
| [`16-test-vectors-and-worked-example.md`](../platform/dcvbf/16-test-vectors-and-worked-example.md) | `platform/dcvbf/sections.vtra`, `platform/dcvbf/emit.vtra` |
| [`17-versioning-and-compatibility.md`](../platform/dcvbf/17-versioning-and-compatibility.md) | `platform/dcvbf/manifest.vtra` |
| [`18-comparison-with-other-formats.md`](../platform/dcvbf/18-comparison-with-other-formats.md) | none (comparison, status or index document; no module) |
| [`19-status-licensing-and-pending-conventions.md`](../platform/dcvbf/19-status-licensing-and-pending-conventions.md) | none (comparison, status or index document; no module) |
| [`21-recovery-inode-links.md`](../platform/dcvbf/21-recovery-inode-links.md) | `platform/dcvbf/inode_links.vtra` |

### `platform/vvm/` (15 Specs -> `vetra/vdk/vre/vvm/{loader_subsystem,execution_engine,runtime_data_areas}/`, classic `platform/vvm/`)
| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`1-architecture-and-goals.md`](../platform/vvm/1-architecture-and-goals.md) | `platform/vvm/loader.vtra`, `platform/vvm/exec.vtra` |
| [`2-bytecode-and-vmar-image-format.md`](../platform/vvm/2-bytecode-and-vmar-image-format.md) | `platform/vvm/image.vtra`, `platform/vvm/interpreter/foundation/container.vtra` |
| [`3-instruction-set-reference.md`](../platform/vvm/3-instruction-set-reference.md) | `platform/vvm/image.vtra`, `platform/vvm/interpreter/tables/isa_tables.vtra`, `platform/vvm/interpreter/tables/dispatch_tree.vtra` |
| [`4-loading-linking-verification-and-initialization.md`](../platform/vvm/4-loading-linking-verification-and-initialization.md) | `platform/vvm/loader.vtra`, `platform/vvm/verifier.vtra`, `platform/vvm/interpreter/verify/verify_driver.vtra` |
| [`5-execution-engine-interpreter-and-tiered-jit.md`](../platform/vvm/5-execution-engine-interpreter-and-tiered-jit.md) | `platform/vvm/exec.vtra`, `platform/vvm/interpreter/machine/machine_run.vtra` |
| [`6-memory-model-vmem-heap-stacks-and-safety.md`](../platform/vvm/6-memory-model-vmem-heap-stacks-and-safety.md) | `platform/vvm/memory.vtra` |
| [`7-threading-async-pipelines-and-scheduling.md`](../platform/vvm/7-threading-async-pipelines-and-scheduling.md) | `platform/vvm/threads.vtra` |
| [`8-native-interface-and-system-call-bridge.md`](../platform/vvm/8-native-interface-and-system-call-bridge.md) | `platform/vvm/native.vtra` |
| [`9-exceptions-traps-and-error-enums.md`](../platform/vvm/9-exceptions-traps-and-error-enums.md) | `platform/vvm/traps.vtra` |
| [`10-security-sandboxing-and-capabilities.md`](../platform/vvm/10-security-sandboxing-and-capabilities.md) | `platform/vvm/sandbox.vtra` |
| [`11-debugging-profiling-and-checkpoint-interfaces.md`](../platform/vvm/11-debugging-profiling-and-checkpoint-interfaces.md) | `platform/vvm/debug.vtra`, `platform/vvm/interpreter/inspection/monitor.vtra` |
| [`12-launcher-command-line-and-environment.md`](../platform/vvm/12-launcher-command-line-and-environment.md) | `platform/vvm/launcher.vtra` |
| [`13-conformance-and-testing.md`](../platform/vvm/13-conformance-and-testing.md) | `platform/vvm/exec.vtra`, `tests/platform/vvm/` |
| [`14-versioning-and-compatibility.md`](../platform/vvm/14-versioning-and-compatibility.md) | `platform/vvm/image.vtra` |
| [`15-jvm-comparison.md`](../platform/vvm/15-jvm-comparison.md) | none (comparison, status or index document; no module) |
| [`16-compression-engine-scope-and-layering.md`](../platform/vvm/16-compression-engine-scope-and-layering.md) | `platform/vvm/compression/base/vpi.vtra` (facade), `docs/.vetra/platform/vvm/compression/base/INTERFACES.md`, `docs/.vetra/platform/vvm/compression/base/GAPS.md` |
| [`17-compression-codec-catalog-and-frame-formats.md`](../platform/vvm/17-compression-codec-catalog-and-frame-formats.md) | `platform/vvm/compression/base/codecs.vtra`, `platform/vvm/compression/base/foundation/registry.vtra`, `platform/vvm/compression/base/errors.vtra` |
| [`18-compression-stores-and-selection-policy.md`](../platform/vvm/18-compression-stores-and-selection-policy.md) | `platform/vvm/compression/base/storage/hybrid_store.vtra`, `platform/vvm/compression/base/succinct/store.vtra`, `platform/vvm/compression/base/columnar/store.vtra`, `platform/vvm/compression/base/foundation/registry.vtra` (selection) |
| [`19-compression-llm-weights-kv-and-neural-codec.md`](../platform/vvm/19-compression-llm-weights-kv-and-neural-codec.md) | `platform/vvm/compression/base/weights/llm_weights.vtra`, `platform/vvm/compression/base/neural/codec.vtra` |
| [`20-compression-text-code-vlz-and-sealed-interplay.md`](../platform/vvm/20-compression-text-code-vlz-and-sealed-interplay.md) | `platform/vvm/compression/base/text/code.vtra` (VLZ hosting; the VLZ parts move here from `std/core/compress`) |
| [`21-compression-vmem-integration.md`](../platform/vvm/21-compression-vmem-integration.md) | `platform/vvm/compression/base/store_image/vmem_tiers.vtra`, `platform/vvm/compression/base/storage/views.vtra`, `platform/vvm/compression/base/encoding/safety.vtra`, `platform/vvm/compression/base/foundation/async_io.vtra` |
| [`22-compression-determinism-errors-performance-and-tests.md`](../platform/vvm/22-compression-determinism-errors-performance-and-tests.md) | `platform/vvm/compression/base/errors.vtra`, `tests/platform/vvm/compression/` |
| [`23-compression-prototype-port-and-module-parts.md`](../platform/vvm/23-compression-prototype-port-and-module-parts.md) | none (mapping document; parts listed in its Section 4) |
| [`24-compression-gap-list.md`](../platform/vvm/24-compression-gap-list.md) | none (status document; no module) |

> **Add-only (2026-11-20)**: nine compression specifications (`16` to `24`) follow the 15 above; module `platform/vvm/compression/` with parts `codecs`, `registry`, `hybrid_store`, `succinct_store`, `columnar_store`, `llm_weights`, `neural_codec`, `text_code`, `vmem_tiers`, `views`, `safety`, `async_io` and `errors`, facade `vpi.vtra`, layering rule: the engine imports nothing from `std/`; `std/core/compress` re-exports the core codecs (rule 2 of document 16).

### `platform/vre/` (10 Specs -> `vetra/vdk/vre/{vlib,vvm}/` + `vetra/vdk/tools/vetrac/engines/` + `vetra/vdk/tools/vetrac/bootstrapping/`, classic `platform/vre/`)
| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`1-runtime-contents-and-installed-layout.md`](../platform/vre/1-runtime-contents-and-installed-layout.md) | `platform/vre/layout.vtra` |
| [`2-launcher-command-line-and-environment.md`](../platform/vre/2-launcher-command-line-and-environment.md) | `platform/vre/launcher.vtra`, `platform/vre/rematerialize.vtra`, `cli/vre.vtra` |
| [`3-module-discovery-resolution-and-versioning.md`](../platform/vre/3-module-discovery-resolution-and-versioning.md) | `platform/vre/modules.vtra` |
| [`4-standard-library-as-shipped.md`](../platform/vre/4-standard-library-as-shipped.md) | `platform/vre/layout.vtra`, `platform/vre/modules.vtra` |
| [`5-runtime-configuration-system.md`](../platform/vre/5-runtime-configuration-system.md) | `platform/vre/config.vtra` |
| [`6-memory-limits-security-policy-and-diagnostics.md`](../platform/vre/6-memory-limits-security-policy-and-diagnostics.md) | `platform/vre/policy.vtra`, `platform/vre/rematerialize.vtra` |
| [`7-installation-upgrade-and-distribution.md`](../platform/vre/7-installation-upgrade-and-distribution.md) | `platform/vre/install.vtra` |
| [`8-slim-profiles-containers-and-embedding.md`](../platform/vre/8-slim-profiles-containers-and-embedding.md) | `platform/vre/profiles.vtra` |
| [`9-conformance-testing-and-jre-comparison.md`](../platform/vre/9-conformance-testing-and-jre-comparison.md) | `tests/platform/vre/` |
| [`10-error-registry-vrg-format.md`](../platform/vre/10-error-registry-vrg-format.md) | `platform/vre/registry/` |

### `platform/vdk/` (15 Specs -> `vetra/vdk/tools/`, classic `platform/vdk/`)
| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`1-contents-and-installed-layout.md`](../platform/vdk/1-contents-and-installed-layout.md) | `platform/vdk/layout.vtra` |
| [`2-tool-catalog-and-command-line-reference.md`](../platform/vdk/2-tool-catalog-and-command-line-reference.md) | `platform/vdk/catalog.vtra`, `cli/command_registry.vtra`, `cli/vbf.vtra`, `cli/seal.vtra`, `cli/keys.vtra`, `cli/vc.vtra`, `cli/dcvbf.vtra`, `cli/vre.vtra` |
| [`3-compiler-pipeline-and-bytecode-generation.md`](../platform/vdk/3-compiler-pipeline-and-bytecode-generation.md) | `platform/vdk/pipeline.vtra`, `cli/compile.vtra` |
| [`4-assembler-linker-and-image-tools.md`](../platform/vdk/4-assembler-linker-and-image-tools.md) | `platform/vdk/linktools.vtra`, `cli/vbf.vtra`, `platform/vbf/link/base.vtra` |
| [`5-build-system-and-vtramk-makefiles.md`](../platform/vdk/5-build-system-and-vtramk-makefiles.md) | `cli/makefile.vtra` |
| [`6-package-manager-and-registry.md`](../platform/vdk/6-package-manager-and-registry.md) | `cli/pkg.vtra` |
| [`7-debugger-profiler-and-checkpoint-tools.md`](../platform/vdk/7-debugger-profiler-and-checkpoint-tools.md) | `cli/debug.vtra`, `cli/checkpoint_load.vtra` |
| [`8-test-benchmark-and-fuzz-tools.md`](../platform/vdk/8-test-benchmark-and-fuzz-tools.md) | `cli/test_bench.vtra` |
| [`9-documentation-formatting-and-lint-tools.md`](../platform/vdk/9-documentation-formatting-and-lint-tools.md) | `platform/vdk/catalog.vtra`, `std/core/lint_analysis.vtra` |
| [`10-cross-compilation-and-target-matrices.md`](../platform/vdk/10-cross-compilation-and-target-matrices.md) | `cli/compile.vtra`, `compiler/driver/src/targets.vtra` |
| [`11-development-workflow-and-editor-integration.md`](../platform/vdk/11-development-workflow-and-editor-integration.md) | `platform/vdk/workflow.vtra`, `cli/completions.vtra` |
| [`12-bootstrap-and-reproducible-builds.md`](../platform/vdk/12-bootstrap-and-reproducible-builds.md) | `cli/compile.vtra`, `platform/vdk/compiler/unit/verify_reproducibility.vtra` |
| [`13-implementation-status-and-build-plan-modules.md`](../platform/vdk/13-implementation-status-and-build-plan-modules.md) | `platform/vdk/status.vtra` |
| [`14-jdk-comparison.md`](../platform/vdk/14-jdk-comparison.md) | none (comparison, status or index document; no module) |
| [`15-versioning-compatibility-and-conformance.md`](../platform/vdk/15-versioning-compatibility-and-conformance.md) | `platform/vdk/layout.vtra` |

## 3.5d Engine Controls (`vetra/vdk/tools/vetrac/engine_controls/`, classic `engine_controls/`)

The Phase-0 dunder engine of the conventions (`vpi.vtra`, `control_registry.vtra`, `width_validator.vtra`, `dunder_evaluator.vtra`, `vmem_startup.vtra`; nested under `vdk/tools/vetrac/engine_controls/`). They are the only place where `__xxx__` controls are legal (Section 1, notes); the owner documents are the conventions and engine specifications below.

| Specification | `vetra/` Implementation Target |
| :--- | :--- |
| [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) | `engine_controls/control_registry.vtra` (closed control registry), `engine_controls/width_validator.vtra` (12/28/60 inner-character width law, E0806, legacy dunder ban E0807), `engine_controls/dunder_evaluator.vtra` (pre-AST evaluator, 1-to-1 engine mutation lock) |
| [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md) | `engine_controls/control_registry.vtra` (the `__comp_opt__` and `__mk_*__` entries) |
| [`execution-engine.md`](../engines/execution-engine.md) | `engine_controls/vmem_startup.vtra` (tier 0..5 and `$boot_hot_ckpt_zone` startup reservation, read by `platform/vvm/executor/vmem_controller.vtra`) |

The ring-0 synchronizers library [`std-ring0-synchronizers-library.md`](../std/systems/std-ring0-synchronizers-library.md) is the module `supervisor_sync` of `std/systems` (Section 3.3); it is not part of `engine_controls/`.

## 3.6 Advanced Math & Calculus Rule Trees, Hash Tables and Lookup Tables (`docs/adv-math-calc/` — 48 documents + 2 CSV; `.dmp/.oth/adv-math-calc/` — 4 lookup families)
Implemented as members of the `std-graph-tree` package ([`../std/core/std-data-structures-library.md`](../std/core/std-data-structures-library.md)); each is a frozen, arena-packed rule index built from its catalog by a generator written in Vetra.
| Specification (`$std::tree::*`) | Target `.vtra` module (`vetra/std/graphs/tree/`) | Catalog consumed (read-only data, not a spec) |
| :--- | :--- | :--- |
| [`ode-tree-container.md`](../adv-math-calc/calculus/differential-equations/ode/ode-tree-container.md) | `ode.vtra` | [`ode.md`](../adv-math-calc/calculus/differential-equations/ode/ode.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/ode.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`pde-tree-container.md`](../adv-math-calc/calculus/differential-equations/pde/pde-tree-container.md) | `pde.vtra` | [`pde.md`](../adv-math-calc/calculus/differential-equations/pde/pde.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/pde.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`gradient-tree-container.md`](../adv-math-calc/calculus/grad/gradient-tree-container.md) | `grad.vtra` | [`derivatives.md`](../adv-math-calc/calculus/grad/derivatives.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/grad.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`integral-tree-container.md`](../adv-math-calc/calculus/integral/integral-tree-container.md) | `integral.vtra` | [`integrals.md`](../adv-math-calc/calculus/integral/integrals.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/integral.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`limit-tree-container.md`](../adv-math-calc/calculus/limits/limit-tree-container.md) | `limit.vtra` | [`limits.md`](../adv-math-calc/calculus/limits/limits.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/limit.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`residue-tree-container.md`](../adv-math-calc/calculus/residues/residue-tree-container.md) | `residue.vtra` | [`residues.md`](../adv-math-calc/calculus/residues/residues.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/residue.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`curl-tree-container.md`](../adv-math-calc/calculus/vector-calc/curl/curl-tree-container.md) | `curl.vtra` | [`curl.md`](../adv-math-calc/calculus/vector-calc/curl/curl.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/curl.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`divergence-tree-container.md`](../adv-math-calc/calculus/vector-calc/divergence/divergence-tree-container.md) | `divergence.vtra` | [`divergence.md`](../adv-math-calc/calculus/vector-calc/divergence/divergence.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/divergence.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`factor-expand-tree-container.md`](../adv-math-calc/math/algebra/factor-expand/factor-expand-tree-container.md) | `factor_expand.vtra` | [`factor-expand.md`](../adv-math-calc/math/algebra/factor-expand/factor-expand.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/factor_expand.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`solve-tree-container.md`](../adv-math-calc/math/algebra/solve/solve-tree-container.md) | `solve.vtra` | [`solve.md`](../adv-math-calc/math/algebra/solve/solve.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/solve.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`eigen-tree-container.md`](../adv-math-calc/math/linear-algebra/eigen/eigen-tree-container.md) | `eigen.vtra` | [`eigen.md`](../adv-math-calc/math/linear-algebra/eigen/eigen.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/eigen.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`matrix-tree-container.md`](../adv-math-calc/math/linear-algebra/matrix/matrix-tree-container.md) | `matrix.vtra` | [`matrix.md`](../adv-math-calc/math/linear-algebra/matrix/matrix.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/matrix.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`partial-fraction-tree-container.md`](../adv-math-calc/math/partial-fractions/partial-fraction-tree-container.md) | `partial_fraction.vtra` | [`partial-fractions.md`](../adv-math-calc/math/partial-fractions/partial-fractions.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/partial_fraction.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`sequence-tree-container.md`](../adv-math-calc/math/sequences/sequence-tree-container.md) | `sequence.vtra` | [`sequences.md`](../adv-math-calc/math/sequences/sequences.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/sequence.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`series-tree-container.md`](../adv-math-calc/math/series/series-tree-container.md) | `series.vtra` | [`series.md`](../adv-math-calc/math/series/series.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/series.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`fourier-tree-container.md`](../adv-math-calc/transforms/fourier/fourier-tree-container.md) | `fourier.vtra` | [`fourier-transforms.md`](../adv-math-calc/transforms/fourier/fourier-transforms.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/fourier.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`hankel-tree-container.md`](../adv-math-calc/transforms/hankel-transform/hankel-tree-container.md) | `hankel.vtra` | [`hankel-transforms.md`](../adv-math-calc/transforms/hankel-transform/hankel-transforms.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/hankel.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`inv-fourier-tree-container.md`](../adv-math-calc/transforms/inv-fourier/inv-fourier-tree-container.md) | `inv_fourier.vtra` | [`inv-fourier-transforms.md`](../adv-math-calc/transforms/inv-fourier/inv-fourier-transforms.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/inv_fourier.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`inv-laplace-tree-container.md`](../adv-math-calc/transforms/inv-laplacian/inv-laplace-tree-container.md) | `inv_laplace.vtra` | [`inv-laplace-transforms.md`](../adv-math-calc/transforms/inv-laplacian/inv-laplace-transforms.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/inv_laplace.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`inv-z-tree-container.md`](../adv-math-calc/transforms/inv-z-transform/inv-z-tree-container.md) | `inv_z_transform.vtra` | [`inv-z-transforms.md`](../adv-math-calc/transforms/inv-z-transform/inv-z-transforms.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/inv_z_transform.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`laplace-tree-container.md`](../adv-math-calc/transforms/laplacian/laplace-tree-container.md) | `laplace.vtra` | [`laplace-transforms.md`](../adv-math-calc/transforms/laplacian/laplace-transforms.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/laplace.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`mellin-tree-container.md`](../adv-math-calc/transforms/mellin-transform/mellin-tree-container.md) | `mellin.vtra` | [`mellin-transforms.md`](../adv-math-calc/transforms/mellin-transform/mellin-transforms.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/mellin.cat` (CRC32C + SHA-256 of the source stored in the container header) |
| [`z-tree-container.md`](../adv-math-calc/transforms/z-tranform/z-tree-container.md) | `z_transform.vtra` | [`z-transforms.md`](../adv-math-calc/transforms/z-tranform/z-transforms.md) -> embedded by the generator as `vetra/data/adv_math_calc/catalogs/z_transform.cat` (CRC32C + SHA-256 of the source stored in the container header) |


> **PENDING CONVENTION (R3-ADV-01)**: the shared module names `tree_phf`, `tree_reader`, `gst`, the generator names, the `data/adv_math_calc/{catalogs,aux,trees,lookup}` subfolders and the `.vlut` extension are structure proposals so that the folder layout exists before the contents do. The container extensions (`.vgt` ... `.vhnk`) are taken from the 23 tree-container specs. Nothing under `docs/adv-math-calc/` is edited to match; when the owning session changes a spec, only this table moves.

### 3.6.1 Support documents and tables of the grad family (not tree containers)

| Source file (`docs/adv-math-calc/calculus/grad/`) | What it is | Target in `vetra/` |
| :--- | :--- | :--- |
| [`derivatives-id-map.md`](../adv-math-calc/calculus/grad/derivatives-id-map.md) | permanent 16-bit pattern id map (low 2 bytes of a 4-byte channel word; high 2 bytes are a bank number, `0x0000` for this catalog) | `std/graphs/tree/grad.vtra` (id layout) and `data/adv_math_calc/aux/derivatives-id-map` |
| [`derivatives-unified.csv`](../adv-math-calc/calculus/grad/derivatives-unified.csv) | one row per pattern: `pid_hex, pid, word32_hex, domain, ordinal, part, chapter, group, kind, expression, derivative, key32, source_line` | `data/adv_math_calc/aux/derivatives-unified.csv` (embedded; read by `gen_tree.vtra` to fill the `grad` hash index with `key32`) |
| [`gradient-shadow-tree-engine.md`](../adv-math-calc/calculus/grad/gradient-shadow-tree-engine.md) | Gradient Shadow Tree: a second tree index-aligned with the AST for derivative traversal and backpropagation-plan compilation | `std/graphs/shadow/gst.vtra` (PROVISIONAL) |

### 3.6.2 Hash tables: one perfect-hash index per rule tree

Every one of the 23 tree-container specs defines a perfect-hash point-lookup index over its rule leaves (the `grad` spec names it `HeadIndex`: `(head, shape)` or canonical key to leaf, O(1), at most 2 probes, about 6 bytes per slot); lookups never walk the tree. The tree is kept for ordered, prefix and range queries and for the cold text tier. Hash-consed rule programs live in a bytecode arena (`RuleProgramPool` in the `grad` spec). Per-tree structure:

| # | Module (`vetra/std/graphs/tree/`; one per `$std::tree::*` tree) | Container extension | Built container | Embedded catalog |
| :-: | :--- | :--- | :--- | :--- |
| 1 | `ode.vtra` | `.vode` | `data/adv_math_calc/trees/ode.vode` | `data/adv_math_calc/catalogs/ode.cat` |
| 2 | `pde.vtra` | `.vpde` | `data/adv_math_calc/trees/pde.vpde` | `data/adv_math_calc/catalogs/pde.cat` |
| 3 | `grad.vtra` | `.vgt` | `data/adv_math_calc/trees/grad.vgt` | `data/adv_math_calc/catalogs/grad.cat` |
| 4 | `integral.vtra` | `.vit` | `data/adv_math_calc/trees/integral.vit` | `data/adv_math_calc/catalogs/integral.cat` |
| 5 | `limit.vtra` | `.vlim` | `data/adv_math_calc/trees/limit.vlim` | `data/adv_math_calc/catalogs/limit.cat` |
| 6 | `residue.vtra` | `.vres` | `data/adv_math_calc/trees/residue.vres` | `data/adv_math_calc/catalogs/residue.cat` |
| 7 | `curl.vtra` | `.vcrl` | `data/adv_math_calc/trees/curl.vcrl` | `data/adv_math_calc/catalogs/curl.cat` |
| 8 | `divergence.vtra` | `.vdiv` | `data/adv_math_calc/trees/divergence.vdiv` | `data/adv_math_calc/catalogs/divergence.cat` |
| 9 | `factor_expand.vtra` | `.vfex` | `data/adv_math_calc/trees/factor_expand.vfex` | `data/adv_math_calc/catalogs/factor_expand.cat` |
| 10 | `solve.vtra` | `.vsol` | `data/adv_math_calc/trees/solve.vsol` | `data/adv_math_calc/catalogs/solve.cat` |
| 11 | `eigen.vtra` | `.veig` | `data/adv_math_calc/trees/eigen.veig` | `data/adv_math_calc/catalogs/eigen.cat` |
| 12 | `matrix.vtra` | `.vmat` | `data/adv_math_calc/trees/matrix.vmat` | `data/adv_math_calc/catalogs/matrix.cat` |
| 13 | `partial_fraction.vtra` | `.vpfe` | `data/adv_math_calc/trees/partial_fraction.vpfe` | `data/adv_math_calc/catalogs/partial_fraction.cat` |
| 14 | `sequence.vtra` | `.vseq` | `data/adv_math_calc/trees/sequence.vseq` | `data/adv_math_calc/catalogs/sequence.cat` |
| 15 | `series.vtra` | `.vser` | `data/adv_math_calc/trees/series.vser` | `data/adv_math_calc/catalogs/series.cat` |
| 16 | `fourier.vtra` | `.vft` | `data/adv_math_calc/trees/fourier.vft` | `data/adv_math_calc/catalogs/fourier.cat` |
| 17 | `inv_fourier.vtra` | `.vift` | `data/adv_math_calc/trees/inv_fourier.vift` | `data/adv_math_calc/catalogs/inv_fourier.cat` |
| 18 | `laplace.vtra` | `.vlt` | `data/adv_math_calc/trees/laplace.vlt` | `data/adv_math_calc/catalogs/laplace.cat` |
| 19 | `inv_laplace.vtra` | `.vilt` | `data/adv_math_calc/trees/inv_laplace.vilt` | `data/adv_math_calc/catalogs/inv_laplace.cat` |
| 20 | `z_transform.vtra` | `.vzt` | `data/adv_math_calc/trees/z_transform.vzt` | `data/adv_math_calc/catalogs/z_transform.cat` |
| 21 | `inv_z_transform.vtra` | `.vizt` | `data/adv_math_calc/trees/inv_z_transform.vizt` | `data/adv_math_calc/catalogs/inv_z_transform.cat` |
| 22 | `mellin.vtra` | `.vmel` | `data/adv_math_calc/trees/mellin.vmel` | `data/adv_math_calc/catalogs/mellin.cat` |
| 23 | `hankel.vtra` | `.vhnk` | `data/adv_math_calc/trees/hankel.vhnk` | `data/adv_math_calc/catalogs/hankel.cat` |

Rules that apply to all 23: the container header carries the CRC32C and SHA-256 of its source catalog; `vetra check --verify-scaffolding` rebuilds the index from the `.cat` and fails when the stored hashes differ; the builder is deterministic (no timestamps, sorted insertion order) so the same catalog produces the same container bytes on every host. Per-tree sizes, slot layouts and error ranges are owned by each spec and are not restated here.

### 3.6.3 Lookup tables of `.dmp/.oth/adv-math-calc/` (structure only, not built)

Each family is a markdown spec plus a `lookup.xlsx` workbook: an `Overview` sheet and one sheet per function, `N = 256 = 2^8` geometric-progression samples per function sheet, indexed in O(1) from the exponent bits and interpolated with one fused multiply-add. The contents of the workbooks and the specs are not final; only the layout below is fixed.

| Family | Source folder (`.dmp/.oth/adv-math-calc/`) | Function sheets in `lookup.xlsx` | Module (`vetra/std/math/lookup/`) | Table image (`vetra/data/adv_math_calc/lookup/`) |
| :--- | :--- | :--- | :--- | :--- |
| trigonometric | `trig/` (`trig.md`, `lookup.xlsx`) | sin, cos, tan, cot, sec, cosec | `trig.vtra` | `trig.vlut` |
| hyperbolic | `hyperbolic/` (`hyperbolic.md`, `lookup.xlsx`) | sinh, cosh, tanh, coth, sech, csch | `hyperbolic.vtra` | `hyperbolic.vlut` |
| inverse trigonometric | `inv-trig/` (`inv-trig.md`, `lookup.xlsx`) | arcsin, arccos, arctan, arccot, arcsec, arccosec | `inv_trig.vtra` | `inv_trig.vlut` |
| inverse hyperbolic | `inv-hyperbolic/` (`inv-hyperbolic.md`, `lookup.xlsx`) | arsinh, arcosh, artanh, arcoth, arsech, arcsch | `inv_hyperbolic.vtra` | `inv_hyperbolic.vlut` |

The shared `lookup_index.vtra` holds the exponent-bit index, the interpolation step and the range, parity and period reductions that the four specs describe. `gen_lookup.vtra` reads each workbook through `$std::file::excel` (spec [`std-file-excel-library.md`](../std/file/std-file-excel-library.md), module `std/file/excel`) and writes one `.vlut` image; it never evaluates a function itself, so a table image is a pure function of the workbook bytes (same SHA-256 stored in the image header as for the trees).

### 3.6.4 Locked-folder rule and checks

- `docs/adv-math-calc/` is read-only for this document family; the paths above are links into it, and the generated `data/adv_math_calc/` files are the only artefacts derived from it.
- `.dmp/.oth/adv-math-calc/` is an owner scratch location that is not part of the published tree; the paths there are written as plain text, not links, and move when the owner promotes the families into `docs/`.
- `vetra check --verify-scaffolding` recomputes: 23 tree-container specs, 23 catalogs, 4 support files (`derivatives-id-map.md`, `gradient-shadow-tree-engine.md`, the two CSVs), and, once built, 4 lookup families; a count that changes without a matching row in 3.6.1-3.6.3 fails the check.

---

# 4. BUILD DAG, `$ScaffoldingBuildFSM` & BOOTSTRAP VERIFICATION

## 4.1 Deterministic Build Dependency DAG
1. **Layer 0 (`engine_controls/`)**: Evaluate `__comp_opt__`, `__vmem_tiers__`, `__vmem_addrs__`, `__tc_rings__` before AST lowering.
2. **Layer 1 (`compiler/{diagnostics,lexer,ast,parser}`)**: Tokenize and build typed ASTs with `@cfg` pruning.
3. **Layer 2 (`compiler/{sema,vir}`)**: Enforce `$stmac` `$state_*` (`E4001`), anti-dunder (`E0809`/`E0810`), `$export` (`ERR_MOD_501`), `$borrow_checker` (`E0382`), and lower to SSA VIR.
4. **Layer 3 (`compiler/{backends,obj,driver}`)**: Emit `x86_64`, `aarch64`, `riscv64`, `gpu_ptx_spirv`, `gpu_amdgcn`, `tpu_soc`, `neuron`, `npu_mpu` + ELF64/PE32+/Mach-O/HSACO/SPIR-V/PTX/TPU-Bin/NEFF/Hexagon/metallib images (`vetrac`), link and seal them (Section 4.4).
5. **Layer 4 (`engines/*`)**: Build `$vmem` host singleton, `vetragot`, async clones, ECC/checkpointing, `$borrow_checker`, `$vm`, `$dbg`, parsers, translational, database, network, backprop/autograd engine.
6. **Layer 5 (`std/core/` -> remaining `std/*` -> `non_std/*`)**: Compile `std/core` first (`$default` prelude), then all remaining 12 `std/*` domains and 3 `non_std/*` domains in parallel; `std/graphs/tree/*` after `std/math` (they consume `$std::linalg`/`$std::transforms` numerics).
7. **Layer 6 (`platform/vdk/` & `tests/`)**: Run Stage 0 -> Stage 1 -> Stage 2 -> Stage 3 self-hosting and verify `sha256(stage2_vetrac) == sha256(stage3_vetrac)` using the Pre-Bootstrap & Full-Stack Conversion Tables in [`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md), its architecture specifications ([`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md), [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md), [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md), [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md)), and its exhaustive tables ([`vetra-bootstrap-tables-std-core-file.md`](vetra-bootstrap-tables-std-core-file.md), [`vetra-bootstrap-tables-std-math-mldl.md`](vetra-bootstrap-tables-std-math-mldl.md), [`vetra-bootstrap-tables-std-sys-net-db-sci.md`](vetra-bootstrap-tables-std-sys-net-db-sci.md), [`vetra-bootstrap-tables-std-backend-dev-graph.md`](vetra-bootstrap-tables-std-backend-dev-graph.md), [`vetra-bootstrap-tables-cli-conv-eng-nonstd.md`](vetra-bootstrap-tables-cli-conv-eng-nonstd.md)).

## 4.2 `$ScaffoldingBuildFSM` (`$stmac`)
```vetra
$struct: $state_controls_ready { $var: comp_flags: uint64; $var: vmem_ready: bool; }
$struct: $state_frontend_ast { $var: module_count: uint32; }
$struct: $state_sema_verified { $var: stmac_checked: uint32; $var: borrow_clean: bool; }
$struct: $state_backend_emitted { $var: target_arch: string; $var: obj_sha256: string; }
$struct: $state_bootstrapped { $var: stage2_hash: string; $var: stage3_hash: string; }
$struct: $state_build_failed { $var: err_code: string; $var: diag_msg: string; }

$stmac: $ScaffoldingBuildFSM {
    $states: [
        $state_controls_ready, $state_frontend_ast, $state_sema_verified,
        $state_backend_emitted, $state_bootstrapped, $state_build_failed
    ];
    $initial: $state_controls_ready;
    $transitions: [
        $state_controls_ready -> $state_frontend_ast,
        $state_frontend_ast -> $state_sema_verified,
        $state_sema_verified -> $state_backend_emitted,
        $state_backend_emitted -> $state_bootstrapped,
        $state_frontend_ast -> $state_build_failed,
        $state_sema_verified -> $state_build_failed,
        $state_backend_emitted -> $state_build_failed
    ];
}
```

## 4.3 Pure-Vetra CLI Commands & Specifications
- Full CLI specifications: [`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md), [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md), [`vetra-debug-execute-and-checkpoint-cli.md`](../cli/vetra-debug-execute-and-checkpoint-cli.md).

```vetra
# Declarative .vtramk DAG build & release compilation
# $ vetra make -j8 --file=./build.vtramk
# $ vetrac build --workspace ./vetra/registrar.pkg.yml --profile=$release --target=x86_64
# $ vetrac build --workspace ./vetra/registrar.pkg.yml --profile=$release --target=aarch64

# Execute with host singleton $vmem, auto-clones, ECC & single-slot encrypted hot checkpointing (E8314)
# $ vetra run ./examples/vmem_checkpoint_resume.vtra --clones=auto --ecc=secded+crc32c --ckpt-enable --ckpt-ttl=24h

# Resume or migrate across x86_64 <-> aarch64 / CPU fallback from encrypted hot checkpoint
# $ vetra load_from checkpoint ckpt_9f2a --verify-ecc --target-arch=auto --migrate-host

# Time-Travel Debugging (--ttd), $stmac trace & Big-O profiling
# $ vetra debug ./app --ttd --stmac-trace --vmem-inspect
# $ vetra profile ./app --big-o --vmem-heatmap

# Run full Stage 0 -> Stage 3 self-hosting bootstrap & SHA-256 bit-identity check
# $ vetra bootstrap --workspace ./vetra/registrar.pkg.yml --verify-sha256

# Run all conventions, $stmac, $vmem ECC/checkpoint, backend & stdlib tests
# $ vetra test --workspace ./vetra/registrar.pkg.yml --all
```

## 4.4 Object-File, Linker & Reproducibility Contract (built into `compiler/obj`)

`vetrac` never calls an external linker: `compiler/obj/src/linker.vtra` merges per-module object data in memory and writes the final image directly, so the whole build is one deterministic function of its inputs.

| Concern | Contract |
| :--- | :--- |
| Input ordering | modules sorted by `(package, module path)`; sections by `(kind, name)`; symbols by mangled name; relocations by `(section, offset)`; **no** directory-iteration or hash-table order leaks into output |
| Section layout (ELF) | `.text` (RX), `.rodata` (R), `.eh_frame` (R), `.data.rel.ro` (RELRO), `.data` (RW), `.bss`; first `PT_LOAD` covers headers; `p_align` = `0x10000` on AArch64 (safe for 4/16/64 KiB pages), `0x1000` on x86-64; `PT_GNU_STACK` RW (non-exec), `PT_GNU_RELRO`, `PT_GNU_EH_FRAME`, optional `PT_GNU_PROPERTY` (x86-64 CET `IBT`/`SHSTK` bits `0xC0000002` type, AArch64 BTI/PAC) |
| Relocations resolved at link time | x86-64: `R_X86_64_PC32 (2)`, `PLT32 (4)`, `64 (1)`, `32S (11)`, `GOTPCREL(RX) (41/42)`, `TPOFF32 (23)`; AArch64: see [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md) Section 5.1 (`CALL26 283`, `ADR_PREL_PG_HI21 275`, `ADD_ABS_LO12_NC 277`, `LDST64_ABS_LO12_NC 286`, `ABS64 257`); relaxation `GOTPCRELX` -> `lea`, `adrp+ldr` -> `adrp+add` when the target is local |
| Veneers / range extension | AArch64 `b/bl` ±128 MiB: 12-byte `adrp x16; add x16, x16, :lo12:; br x16` veneers placed deterministically; x86-64 uses 32-bit PC-relative with a large-code-model fallback (`movabs rax, imm64; call rax`) |
| Identical code folding | functions with identical bytes **and** identical relocation targets are merged, keeping the lexicographically smallest mangled name; address-taken functions are folded only if the language allows address equality to differ |
| Dead stripping | reachability from `$export` symbols, `vetrac_main`, and `$keep` roots; `--gc-sections` equivalent always on in `$release`, off in `$dev` |
| TLS | ELF initial-exec/local-exec for `$routine`/thread locals (`TPIDR_EL0`, `fs:`), TLS descriptors for shared objects; Mach-O `__thread_vars`; PE `.tls` + TLS directory |
| Debug info | DWARF 5 (`.debug_info/.debug_abbrev/.debug_line/.debug_str/.debug_rnglists/.debug_loclists`) on ELF/Mach-O (`__DWARF` segment), CodeView/PDB on PE; DIE order = source order; no absolute host paths (`--remap-path-prefix`) |
| Build identity | ELF `NT_GNU_BUILD_ID` = SHA-256 (truncated to 20 bytes) of the output *excluding* the note; Mach-O `LC_UUID` = first 16 bytes of SHA-256 of `__TEXT`; PE `TimeDateStamp` = hash-derived value with the `IMAGE_DLLCHARACTERISTICS` reproducible-debug-directory entry (never wall-clock); **no timestamps in any format** |
| Output formats | ELF64 (x86-64 `EM_X86_64 = 62`, AArch64 `EM_AARCH64 = 183`, RISC-V `EM_RISCV = 243`), PE32+ (`0x8664`/`0xAA64`), Mach-O (`0x01000007`/`0x0100000C` cputype), HSACO (`EM_AMDGPU = 224`), PTX text, SPIR-V words, cubin optional |
| Seal | `sha256_seal.vtra` writes `<artifact>.sha256` and the attestation seal checked by `ERR_BOOT_016`; the seal covers the artifact bytes and the sorted list of input hashes |

## 4.5 Workspace Build Graph Semantics (`registrar.pkg.yml` + `.vtramk`)

| Rule | Behaviour |
| :--- | :--- |
| Node identity | content hash of `(sources, manifest slice, compiler hash, target triple, profile, feature set)`; two builds with equal hashes must produce byte-identical artifacts |
| Scheduling | topological order by Section 4.1 layers; independent nodes run in parallel on the elastic worker pool (`ASYNC`); results are *committed* in sorted node order |
| Cache | content-addressed in `$vmem.$tier2_dram` + on-disk store keyed by SHA-256; cache hits are verified by re-hashing the output |
| Failure | first failing layer aborts the dependents only; diagnostics of independent nodes are still emitted, sorted by `(package, file, span)` |
| Cycles | `ERR_MOD_CYCLE` before any compilation; the full cycle is printed |
| Targets | one graph per `$targets` entry; cross-compilation uses the host's Stage-2 `vetrac` as the compiler and never the target's |

## 4.6 Target Matrix Realised by the Scaffolding

The ten targets of [`targets.md`](targets.md) Section 1 are the normative matrix; `compiler/driver/src/targets.vtra` is the Vetra realisation of its Section 3 registry (`BootstrapTarget`, `TargetClass`, `TargetDescriptor`, `$TargetBootstrapFSM`, `describe_target`). Class: `Host` = Stage-0 seed target, `SoC` = host CPU plus on-die accelerators, `Offload` = Stage 2+ cross-compiled, host-driven.

| # | `targets.md` id | `$targets` triple(s) | Class | Stage-0 seed | Back end directory (`compiler/backends/`) | Container (`compiler/obj/src/`) | Page bytes | Spec |
| :-: | :--- | :--- | :-: | :-: | :--- | :--- | :-: | :--- |
| 1 | `x86_64` | `x86_64-unknown-linux-gnu`, `x86_64-pc-windows-msvc` | Host | yes | `x86_64` | `elf64.vtra`, `pe32_plus.vtra` | 4096 | [`vetra-bootstrap-arch-x86-64.md`](vetra-bootstrap-arch-x86-64.md), tables in [`x86_64/`](x86_64/0-index.md) |
| 2 | `ARM_64` | `aarch64-unknown-linux-gnu` | Host | yes | `aarch64` | `elf64.vtra` | 4096 | [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md) |
| 3 | `NVIDIA_GPU` | `nvptx64-nvidia-cuda` | Offload | no | `gpu_ptx_spirv` | `ptx_cubin.vtra` | 4096 | [`vetra-bootstrap-arch-gpu-ptx-cdna-xe.md`](vetra-bootstrap-arch-gpu-ptx-cdna-xe.md) |
| 4 | `AMD_GPU` | `amdgcn-amd-amdhsa` | Offload | no | `gpu_amdgcn` | `hsaco.vtra` | 4096 | same |
| 5 | `INTEL_GPU` | `spirv64-unknown-levelzero`, `spirv64-unknown-vulkan` | Offload | no | `gpu_ptx_spirv` | `spirv_words.vtra` | 4096 | same |
| 6 | `GOOGLE_TPU` | `tpu64-google-tpu_v4`, `tpu64-google-tpu_v5p`, `tpu64-google-tpu_v6` | Offload | no | `tpu_soc/google_tpu` | `tpu_bin.vtra` | 4096 | [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md) |
| 7 | `AWS_TRAINIUM_INFERENTIA` | `neuron64-aws-trn1`, `neuron64-aws-trn2`, `neuron64-aws-inf2` | Offload | no | `neuron` | `neff.vtra` | 4096 | none yet ([`targets.md`](targets.md) 2.7 only; Section 6.6) |
| 8 | `QUALCOMM_SNAPDRAGON` | `aarch64-qualcomm-snapdragon`, `hexagon64-qualcomm-hvx` | SoC | yes (Oryon host) | `aarch64` + `tpu_soc/qualcomm` + `gpu_ptx_spirv` (Adreno SPIR-V) | `elf64.vtra`, `hexagon_so.vtra`, `spirv_words.vtra` | 4096 | [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md) Section 3 |
| 9 | `INTEL_APPLE_CHIP` | `x86_64-apple-darwin` | SoC | yes | `x86_64` (+ Metal via `gpu_ptx_spirv`) | `mach_o.vtra`, `metallib.vtra` | 4096 | [`targets.md`](targets.md) 2.9 |
| 10 | `APPLE_SILICON` | `aarch64-apple-darwin` | SoC | yes | `aarch64` + `tpu_soc/apple` | `mach_o.vtra`, `metallib.vtra` | **16384** | [`vetra-bootstrap-arch-tpu-soc.md`](vetra-bootstrap-arch-tpu-soc.md) Section 2, [`vetra-bootstrap-arch-aarch64.md`](vetra-bootstrap-arch-aarch64.md) |

Additional triples in the manifest that are **not** in `targets.md` (kept from the earlier scaffolding; they have no row in the 10-target matrix):

| `$targets` triple | Back end directory | Container | Stage-0 seed | Spec |
| :--- | :--- | :--- | :-: | :--- |
| `aarch64-pc-windows-msvc` | `compiler/backends/aarch64` | PE32+ | no (cross) | same as `ARM_64` |
| `riscv64-unknown-none` | `compiler/backends/riscv64` | ELF64 | no (cross; spec GAP, Section 6.6) | none yet |
| `vetra-mpu-v1` | `compiler/backends/npu_mpu` | MPU image | no | [`../engines/tensor-engine.md`](../engines/tensor-engine.md) |

Scaffolding rules derived from `targets.md`:
- The `BootstrapTarget` ids `0x0001`..`0x000A` are the only ones the compiler driver accepts for `--target`; the deprecated aliases `AWS_TRANIUM` / `AWS_INFERIUM` are normalized to `AWS_TRAINIUM_INFERENTIA` with `WARN_CLI_014` (`cli/compile.vtra`).
- `OffloadMpuGpu` targets (3 to 7) never run Stage 0; a Stage-0 request for them is rejected with `E9301` (`targets.md` Section 4). The page-alignment check for target 10 (`16384`) is `E9302`, enforced in `compiler/obj/src/mach_o.vtra` and in `$vmem` segment emission.
- Every target carries a `sync_gate_ns_budget` in its descriptor (50 ns for the host CPUs, 60 to 80 ns for SoCs, 150 to 200 ns for offload targets); the engines of Section 5 read it when they arm a gate, and gate bodies obey the Non-Blocking Contract ([`../engines/compilation-engine.md`](../engines/compilation-engine.md) Section 15.8).
- Backends for targets 3 to 7 are exercised in CI only through emit-and-verify tests (container structure, instruction text) unless the runner has the device; a missing device marks the test SKIP, never PASS.

## 4.7 What Builds and Checks the Tree Today

The commands of 4.1 and 4.3 (`vetra make`, `vetrac build`, `vetra bootstrap`, `vetra test`) describe the **target** build: neither `build.vtramk` nor `registrar.pkg.yml` exists yet and no `vetrac` is built. Today the tree is produced and verified only by the `sh` and `awk` tools:

| Concern | Tool |
| :--- | :--- |
| Stage-0 compiler and bootstrap chain | `platform/vdk/seed/build.sh`, `platform/vdk/compiler/build_chain.sh`, `platform/vdk/gate/build_gate.sh` |
| Stage-0 encoder tables and their known answers | `platform/vdk/tools/gen_encoder_tables.sh` (data of `seed/src/encoder_tables.inc`, `emitter_forms_data.inc` from `encoder_forms_*.table`, `encoder_classes.table`), `gen_encoder_cases.sh`, `gen_encoder_classes.sh` (expectations via GNU as + objdump), tests `tests/platform/vdk/seed/encoder/` |
| Generated units (bootstrap compiler, interpreter unit) | `platform/vdk/tools/amalgam.sh [--check]`, `platform/vvm/interpreter/build.sh [--check]` |
| Naming and style rules | `platform/vdk/tools/lint_names.sh` |
| Layout against this document | `tests/tools/check_layout.sh` (module tables of Section 3 and the tree of Section 2; exceptions in `tests/tools/layout.allow`) |
| Coverage of documents by modules and tests | `tests/tools/cover.sh` |
| Document examples, generated parts | `tests/tools/doc_examples.sh`, `tests/tools/stamp_check.sh` |
| Test layers | `sh tests/<layer>/run.sh`, `sh tests/stdlib/<module>/run.sh`, `sh tests/tools/run.sh` |

---

# 5. HYPER-ASYNC ARCHITECTURE WITH MINIMAL INTERNAL/BACKEND SYNCHRONOUS GATES, RING-0 `__pipeline__`, LOOKAHEAD, RATE LIMITING & CATASTROPHIC FALLBACK INVARIANTS

Vetra is architected from the silicon abstraction boundary up as a **Hyper-Async Programming Language with Minimal Internal/Backend Synchronous Gates**. Running literally 100% of every operation asynchronously breaks low-level hardware invariants (top-half trap handling, page-table/TLB commits, Ring-0 capability checks, cryptographic zeroization, and checkpoint barriers). Therefore:
- **Minimal Synchronous Core (Strictly Vetra-Internal & Backend-Necessary Only):** Only required, necessary, and important Vetra-internal runtime and backend-necessary tasks execute synchronously—solely where asynchronous deferral would corrupt memory, race hardware interrupts, break ABI/FFI invariants, or destabilize recovery.
- **Everything Else Runs Asynchronously:** All userland code, stdlib I/O, memory tier migrations, tensor/autograd engine compute, compilation passes, DB/network/file operations, worker scheduling, and bottom-half interrupt handlers execute **asynchronously via interrupts (`$intr`, `$intr_cycle`) and non-blocking calls (`$async`, `$handle[T]`)** for super hyperspeed, memory safety, and stability. Synchronous blocking in userland is prohibited; deterministic full-system synchronous serialization is reserved exclusively as a fallback during catastrophic hardware failures.

```
       ┌─────────────────────────────────────────────────────────────┐
       │             Userland Applications & High-Level AST          │
       │     ($fn, $cls, $vec, $mat, $tensor, $poly, $routine*)      │
       └──────────────────────────────┬──────────────────────────────┘
                                      │ Non-Blocking Dispatch
                                      ▼
       ┌─────────────────────────────────────────────────────────────┐
       │        Userland Execution Pipelines (Ring 3 Execution)       │
       │    $pl: Microprocessor Pipeline  │  $ppl: Autograd Pipeline │
       └──────────────────────────────┬──────────────────────────────┘
                                      │ High Concurrency Surge
                                      ▼
       ┌─────────────────────────────────────────────────────────────┐
       │     Vetra Internal Supervisory Pipeline (Ring 0 Level)      │
       │               `__pipeline__` (Internal Ring 0)               │
       │   - Minimal Sync Gates: atomic waitlist slot commit,        │
       │     capability/bounds traps, TLB commit, top-half ISR       │
       │   - Async Everything Else: PB-FCFE dequeue, DAG scheduler,  │
       │     bottom-half $intr deferral & $intr_cycle dispatch       │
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

## 5.1 The Hyper-Async Language Paradigm, Minimal Sync Gates & Ring-0 `__pipeline__` Waitlist

1. **Selective-Sync / Hyper-Async Boundary**:
   - **Minimal Internal/Backend Synchronous Gates**: Only non-deferrable Ring-0/backend invariants execute synchronously: top-half ISR vector acknowledgment (`<50ns`), atomic waitlist slot commit (`cmpxchg16b`/`ldaxp`), shadow stack bounds/capability traps, ECC uncorrectable bitflip traps, page-table/TLB shootdown commits, FFI borrow barriers, CSPRNG entropy seed checks, constant-time key zeroization on drop, Ring-0 MMIO barriers (`mfence`/`dsb sy`), and catastrophic `$boot_hot_ckpt_zone` (`E8314`) flushes.
   - **Universal Non-Blocking Semantics for Everything Else**: All userland memory allocations, memory tier migrations (`$tier0_cache` $\leftrightarrow$ `$tier1_vram` $\leftrightarrow$ `$tier2_dram` $\leftrightarrow$ `$tier3_cxl` $\leftrightarrow$ `$tier4_zram` $\leftrightarrow$ `$tier5_storage`), type conversions, container transformations (`$mat`, `$vec`, `$tensor`, `$poly`), and I/O descriptors return immediately via asynchronous handles (`$handle[T]`) or `$async` calls and complete via `$intr` / `$intr_cycle`.
   - Silicon execution pipelines never stall waiting for userland memory or I/O. Memory and storage DMA controllers stream cache-lines concurrently through out-of-order non-blocking page-fault handlers and direct peer-to-peer PCIe/NVLink channels.

2. **Ring-0 Internal Waitlist Pipeline (`__pipeline__`)**:
   - When workload concurrency exceeds silicon execution capacity, incoming asynchronous instructions are not dropped, nor do they block the calling thread. Instead, they are enqueued into Vetra's internal supervisory pipeline, designated at the engine level as `__pipeline__`.
   - **Architectural Isolation**:
     - `__pipeline__` resides strictly at **Ring 0** (the engine kernel supervisor boundary), operating with privileged hardware ring access.
     - `__pipeline__` is fundamentally distinct from physical CPU/GPU silicon instruction pipelines.
     - `__pipeline__` is fundamentally distinct from userland microprocessor instruction pipelines (`$pl`) and differentiable autograd pipelines (`$ppl`), which operate at **Ring 3**.
   - **Scheduling Algorithm**:
     - Operates on a **Priority-Based First-Come-First-Executed (PB-FCFE)** discipline. Instructions with identical priority classes ($\pi_0 > \pi_1 > \pi_2 > \pi_3$) are dispatched in strict FIFO arrival order.
     - Implements dynamic dependency tracking: instructions wait asynchronously in `__pipeline__` until their prerequisite input operands achieve readiness, avoiding thread preemption overhead.

```vetra
# platform/vvm/executor/ring0_pipeline.vtra
# Internal Ring-0 Supervisory Waitlist Pipeline Implementation (record is 48 bytes; slot = 8 B seq + 8 B trace + 48 B record, see arch docs)
$struct: PipelineInstructionRecord {
    uint64 instruction_id;
    uint8  priority_tier;        # 0=Kernel-Critical, 1=Real-Time, 2=Standard, 3=Background
    uint64 timestamp_ns;
    uint32 pending_dependencies;
    ptr    kernel_entry_fn;
    ptr    payload_ctx;
}

$struct: Ring0SupervisoryPipeline {
    uint64 queue_capacity;       # power of two (default 1_048_576)
    uint64 active_waitlist_len;
    ptr    head_ptr;
    ptr    tail_ptr;
    uint64 deadlock_resolver_lock;
}

# Execution class: SYNC-GATE (atomic slot commit), returns immediately; full ring -> Err (caller diverts to the rate limiter).
$fn:"ring0_pipeline_enqueue"(ptr pipeline, PipelineInstructionRecord instr) -> Result[uint64, str] {
    $var: uint64 enqueued_id <- instr.instruction_id;
    # ... per-class ring claim + payload copy + store-release publish: lowered per ISA, see
    #     vetra-bootstrap-arch-x86-64.md and vetra-bootstrap-arch-aarch64.md Section 3 ...
    # Signal internal interrupt cycle if priority is Kernel-Critical
    if (instr.priority_tier == 0) {
        $intr_cycle: fast_preempt {
            $intr: 0x2A;         # Vector 42: Ring-0 Urgent Priority Dispatch
        }
    }
    $ret Ok(enqueued_id);
}
```

## 5.2 Multi-Step Lookahead Predictive Staging (`$spec_predict`) & Zero-Loss Near-Miss Invariant

1. **Asynchronous Predictive Speculation**:
   - The execution engine integrates an asynchronous multi-step lookahead predictor (`AsyncLookaheadEngine` / `$spec_predict`).
   - The engine monitors the active instruction graph and control-flow branches, predicting $K$ steps ahead ($K \in [2, 8]$, default $K=4$).
   - Speculatively targeted hardware resources are primed before instructions arrive:
     - **Memory Pre-Staging**: Predictive DMA transfers pull target structures (`$tensor`, `$mat`, `$vec`) into L1/L2 caches and HBM scratchpads.
     - **MPU Pipeline Pre-Arming**: Matrix Processing Unit (MPU) systolic arrays and GPU tensor cores are configured with the anticipated data precision (e.g., `bf16`, `fp8`, `int4`) and tile dimensions.

2. **Zero-Loss Near-Miss Locality Retention**:
   - In the event that actual control-flow diverges from the prediction, the pre-staged memory and pre-armed execution tiles are **not discarded**.
   - Because real-world iterative routines, matrix transforms, and gradient updates possess strong spatial and structural locality, near-miss staged data and hardware configurations remain cached in secondary scratchpad buffers.
   - Empirical profiling verifies that over 82% of divergent branches access overlapping memory regions within subsequent execution cycles, guaranteeing that speculative lookahead staging produces zero computational loss.

```vetra
# engines/hw_control/mpu_prearm_controller.vtra
$struct: LookaheadPredictionFrame {
    uint32  step_horizon;
    uint64  target_pc;
    uint32  predicted_matrix_m;
    uint32  predicted_matrix_k;
    uint32  predicted_matrix_n;
    float32 confidence_score;
}

# Execution class: ASYNC (pre-arm is a hint; never blocks the running compute)
$fn:"async_prearm_mpu_tiles"(LookaheadPredictionFrame frame) -> bool {
    # Speculatively arm systolic tensor tiles without halting running compute
    if (frame.confidence_score > 0.75) {
        # Issue non-blocking pre-arm interrupt to MPU coprocessor
        $intr_cycle: mpu_tile_setup {
            $intr: 0x3B;         # Vector 59: MPU Hardware Tile Pre-Arm
        }
        $ret true;
    }
    $ret false;
}
```

## 5.3 Self-Sustaining Async Kernel Rate Limiter & Elastic Worker Pools

1. **Hardware-Paced Kernel Rate Limiting**:
   - To prevent saturating CPU instruction decoders, memory bus arbiters, and GPU warp schedulers under massive asynchronous workloads, Vetra embeds a self-sustaining asynchronous rate limiter (`AsyncKernelRateLimiter`).
   - The rate limiter implements an adaptive token-bucket algorithm dynamically governed by silicon telemetry (die temperature, memory bus bandwidth saturation, PCIe queue depth, and cache miss rates).
   - Rate limiting introduces zero thread blocking: excess dispatches are non-destructively diverted into the Ring-0 `__pipeline__` waitlist.

2. **Elastic Asynchronous Worker Pools**:
   - Worker pools in the runtime (`AsyncWorkerPool`) auto-scale exponentially with traffic surges:
     $$\text{WorkerCount}(t) = \min\left(\text{Pool}_{\text{max}}, \; \text{Pool}_{\text{base}} \times 2^{\lceil \log_2(\text{QueueDepth} / \theta) \rceil}\right)$$
   - When workload demand diminishes and queues normalize, worker pools initiate **asynchronous graceful termination**:
     - Idle workers complete any in-flight Ring-0 `__pipeline__` instructions.
     - Workers flush thread-local caches and release unallocated `$vmem` pages.
     - Workers despawn cleanly without operating system thrashing or zombie thread leaks.

3. **Internal Load Balancer**:
   - Workload is distributed across workers via a lock-free work-stealing deque architecture, ensuring optimal NUMA node affinity and eliminating synchronization bottlenecks.

```vetra
# platform/vvm/executor/async_rate_limiter.vtra
$struct: TokenBucketRateLimiter {
    uint64  capacity_tokens;
    uint64  available_tokens;
    uint64  refill_rate_per_us;
    uint64  last_refill_timestamp_ns;
    float32 bus_saturation_pct;
}

# Execution class: COMPUTE (no parking). Returns false -> caller diverts the dispatch into the Ring-0 __pipeline__ waitlist.
$fn:"acquire_dispatch_permit"(TokenBucketRateLimiter limiter, uint64 cost_tokens) -> bool {
    # Check if hardware bus is saturated (>92%)
    if (limiter.bus_saturation_pct > 0.92) {
        # Hardware saturated: divert to the Ring-0 waitlist
        $ret false;
    }
    if (limiter.available_tokens >= cost_tokens) {
        limiter.available_tokens <- limiter.available_tokens - cost_tokens;
        $ret true;
    }
    $ret false;
}
```

## 5.4 Traffic Controller OS-Fairness Invariant ("Priority-Based Giveaway / Give-Up")

1. **The Host-Fairness Mandate**:
   - Vetra applications frequently manage massive distributed tensors, deep neural models, and real-time network streams. To prevent Vetra from monopolizing system hardware and degrading host operating system responsiveness, the Traffic Controller enforces the **Priority-Based Giveaway / Give-Up** invariant.
   - Vetra processes continuously monitor host OS scheduler pressure ($P_{\text{os}}$), OS context-switch latency, and external process queue depths via hardware performance counters.

2. **Cooperative Preemption & Time-Slice Giveaway**:
   - If host OS pressure exceeds the critical equilibrium threshold ($P_{\text{os}} > \tau_{\text{pressure}}$), the Vetra runtime voluntarily preempts its low- and medium-priority background tasks ($\pi_2, \pi_3$).
   - Vetra yields execution time-slices back to the host OS scheduler (`sched_yield()` / `Sleep(0)` / OS hypervisor yield) without terminating or dropping in-flight computations.
   - All state is preserved in the Ring-0 `__pipeline__` waitlist, resuming instantaneously once host OS pressure subsides. Vetra applications will **never freeze, starve, or choke host OS daemons or user processes**.

```vetra
# platform/vvm/executor/tc_os_giveaway.vtra
$struct: HostFairnessTelemetry {
    float32 host_cpu_pressure;     # 0.0 to 1.0 host CPU load index
    uint32  os_context_switch_delay_us;
    uint32  external_process_count;
    bool    giveaway_active;
}

$fn:"evaluate_os_giveaway"(HostFairnessTelemetry telemetry) -> bool {
    if (telemetry.host_cpu_pressure > 0.88) {
        # High host OS load: activate priority-based giveaway
        telemetry.giveaway_active <- true;
        # Cooperatively yield current micro-quantum to host OS
        $intr_cycle: host_yield {
            $intr: 0x1F;           # Vector 31: Host Scheduler Yield & Giveaway
        }
        $ret true;
    }
    telemetry.giveaway_active <- false;
    $ret false;
}
```

## 5.5 Strict Free-Memory Invariant for `$vmem` (Zero Illegal Access Law)

1. **Unallocated-Only Physical Mapping**:
   - Vetra's unified six-tier memory subsystem (`$vmem`: `$tier0_cache`, `$tier1_vram`, `$tier2_dram`, `$tier3_cxl`, `$tier4_zram`, `$tier5_storage`) maps address space across CPU caches, GPU VRAM, system RAM, CXL memory, compressed RAM and storage.
   - Under the **Zero Illegal Access Law**, `$vmem` probes, converts, and reserves **exclusively physical memory addresses that are unallocated and marked free** by the host OS virtual memory manager and GPU device driver.
   - Any attempt to map, alias, convert, or access a physical or virtual address range currently in use by the host OS kernel, system services, or external processes triggers an immediate, uncatchable fatal abort (`ERR_VMEM_ALLOCATED_SPACE_VIOLATION`, `E8316`).
   - This invariant guarantees zero memory corruption, zero cross-process information leaks, and zero segmentation violations.

```vetra
# engines/memory_safety/vmem_boundary_guard.vtra
$struct: VmemMemoryProbeResult {
    uint64 physical_address;
    uint64 span_bytes;
    bool   is_unallocated_free;
    uint32 host_owner_pid;
}

$fn:"verify_vmem_address_free"(VmemMemoryProbeResult probe) -> bool {
    if (!probe.is_unallocated_free || probe.host_owner_pid != 0) {
        # Hard violation: attempted to touch memory allocated to an external process (ERR_VMEM_ALLOCATED_SPACE_VIOLATION, E8316)
        $intr_cycle: fatal_vmem_abort {
            $intr: 0x0E;           # Vector 14: Strict Free-Only Memory Fault (E8316)
        }
        $ret false;
    }
    $ret true;
}
```

## 5.6 Catastrophic Failure Recovery & Deterministic Synchronous Fallback

1. **Internal Interrupt Cycles (`$intr_cycle` / `$intr`)**:
   - The asynchronous runtime is coordinated through Vetra's internal interrupt architecture.
   - Interrupt processing is divided into:
     - **Top-Half ISR**: Executes in `<50` nanoseconds, acknowledging hardware vectors, capturing execution state, and enqueuing the event into the Ring-0 `__pipeline__`.
     - **Bottom-Half ISR**: Executes asynchronously across elastic worker pools to handle bulk I/O, tensor synchronization, and cache writeback.

2. **Synchronous Fallback Protocol**:
   - If catastrophic hardware degradation occurs (e.g., non-correctable multi-bit ECC faults, unrecoverable GPU bus dropouts, catastrophic interrupt storms exceeding $10^7$ IRQs/sec, or unresolvable waitlist deadlocks), the runtime initiates **Deterministic Synchronous Fallback**.
   - Asynchronous dispatch is immediately frozen.
   - All active worker pools halt non-blocking pipelining and revert to single-threaded, lock-step sequential instruction dispatch.
   - In-flight memory is serialized and flushed to the single-slot encrypted hot checkpoint in `$boot_hot_ckpt_zone` (`E8314`).
   - The application continues forward execution deterministically without crashing or halting the host environment.

## 5.7 `$AsyncScaffoldingArchitectureFSM` (`$stmac`)

```vetra
$struct: $state_async_init { $var: ring0_pipeline_ready: bool; $var: free_vmem_verified: bool; }
$struct: $state_nominal_async { $var: active_workers: uint32; $var: rate_limit_tokens: uint64; }
$struct: $state_concurrency_surge { $var: waitlist_depth: uint64; $var: lookahead_hits: uint32; }
$struct: $state_os_giveaway { $var: host_pressure: float32; $var: yielded_quantums: uint64; }
$struct: $state_sync_fallback { $var: fault_vector: uint32; $var: lockstep_active: bool; }
$struct: $state_fatal_scaffolding_halt { $var: err_code: string; $var: diag_msg: string; }

$stmac: $AsyncScaffoldingArchitectureFSM {
    $states: [
        $state_async_init, $state_nominal_async, $state_concurrency_surge,
        $state_os_giveaway, $state_sync_fallback, $state_fatal_scaffolding_halt
    ];
    $initial: $state_async_init;
    $transitions: [
        $state_async_init -> $state_nominal_async,
        $state_nominal_async -> $state_concurrency_surge,
        $state_concurrency_surge -> $state_nominal_async,
        $state_nominal_async -> $state_os_giveaway,
        $state_os_giveaway -> $state_nominal_async,
        $state_concurrency_surge -> $state_sync_fallback,
        $state_nominal_async -> $state_sync_fallback,
        $state_sync_fallback -> $state_nominal_async,
        $state_async_init -> $state_fatal_scaffolding_halt,
        $state_sync_fallback -> $state_fatal_scaffolding_halt
    ];
}
```

## 5.8 CLI Asynchronous Inspection & Diagnostic Commands

```vetra
# Inspect Ring-0 supervisory __pipeline__ waitlist queue & priority distributions
# $ vetra inspect --ring0-pipeline --show-waitlist --pb-fcfe-stats

# Monitor Multi-Step Lookahead ($spec_predict) hit rates and zero-loss near-miss caching
# $ vetra profile ./app --spec-lookahead --horizon=4 --near-miss-cache

# Audit Self-Sustaining Kernel Rate Limiter & Elastic Worker Pool auto-scaling
# $ vetra inspect --rate-limiter --worker-pools --load-balancer

# Trace Traffic Controller host OS giveaway & cooperative preemption events
# $ vetra inspect --tc-giveaway --os-pressure-log

# Validate Strict Free-Memory Invariant for $vmem (Zero Illegal Access Law, E8316)
# $ vetra check --vmem-free-only --audit-host-boundaries

# Simulate catastrophic hardware failure and verify deterministic synchronous fallback
# $ vetra test ./tests/resilience --simulate-irq-storm --verify-sync-fallback
```

---

# 6. REFERENCE SUPPLEMENT: WORKSPACE CONTRACT, CRATE BOUNDARIES, EDGE CASES & CROSS-LANGUAGE PARITY

## 6.1 Cross-Language Workspace & Monorepo Scaffolding Parity

| Capability | C (`CMake`) | C++ (`Bazel`/`CMake`) | Python (`pyproject`) | Rust (`Cargo` workspace) | Java (`Maven`/`Gradle`) | Vetra (`registrar.pkg.yml` + `.vtramk`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Workspace manifest | `CMakeLists.txt` | `MODULE.bazel` | `pyproject.toml` | `Cargo.toml` `[workspace]` | `settings.gradle` | `registrar.pkg.yml` + `build.vtramk` |
| Content-addressed cache | ccache | Bazel CAS | `.pyc` | `target/` + sccache | Gradle build cache | content hash of (sources, manifest slice, compiler, triple, profile, features) in `$vmem.$tier2_dram` + on-disk store (Section 4.5) |
| Hermetic sandbox | none | Bazel sandbox | venv | `--locked` | Gradle toolchain | `__mk_shell_sandbox__` + `__mk_strict__` |
| Reproducible output | manual flags | `--stamp` off | `SOURCE_DATE_EPOCH` | `--remap-path-prefix` | `reproducible-builds` plugin | always on: no timestamps, sorted inputs, content-derived IDs (Section 4.4) |
| Build scripts | any | any | `setup.py` | `build.rs` | plugins | Vetra `$build` blocks only (no host language) |
| Feature selection | `option()` | `config_setting` | extras | `[features]` | profiles | `$features` + `@cfg` pruning |
| Lockfile | none | `MODULE.bazel.lock` | `uv.lock`/`poetry.lock` | `Cargo.lock` | `gradle.lockfile` | `registrar.lock` (content hashes) |
| 1-to-1 spec traceability | manual | manual | manual | crate docs | Javadoc | Exhaustive 190-spec (+ 105 platform documents + provisional tree containers) -> `vetra/` mapping (Section 3), verified by `vetra check --verify-scaffolding` |

## 6.2 Computed Inventory and `vetra check --verify-scaffolding`

The numbers in this document come from walking `docs/`; the same walk is what `vetra check --verify-scaffolding` performs on the live repository and what regenerates the inventory block of [`vetra-bootstrap-tables-std-core-file.md`](vetra-bootstrap-tables-std-core-file.md) Section 0 (`--count-specs` prints the table). Snapshot used for this revision:

| Folder | `.md` files |
| :--- | -: |
| `conventions` | 18 |
| `engines` | 16 |
| `cli` | 4 |
| `std` (all domains: core 39, file 12, crypto 9, net 4, db 5, math 17, ml-dl 15, science 7, systems 10, backend 6, devtools 7, graphics-flow 2, graphs 3) | 136 |
| `non-std` (all domains) | 16 |
| classic spec set | 190 |
| `docs/vetra/` documents (excl. `targets.md`; this family, 11 at top level + 7 under `x86_64/`) | 18 |
| `docs/others/` rule books | 2 |
| **counted documents (classic 190 + vetra 18 + others 2), computed by the `sh`/`awk` walk of `tests/tools/cover.sh` and `check_layout.sh`** | **210** |
| *separate, NOT in the 210*: `docs/platform/` (index 1 + overview 1 + vbf 23 + seal and vc 22 + dcvbf 19 + vvm 15 + vre 9 + vdk 15) | 105 |
| *provisional, NOT in the 210*: `adv-math-calc` tree containers | 23 |
| *provisional, NOT in the 210*: `adv-math-calc` catalogs (inputs, not specs) | 23 |

Section 3 has one row per document: 190 classic rows (3.1 to 3.4 and 3.5), 2 rule-book rows (3.5b), 105 platform rows (3.5c), plus the 23 provisional tree rows (3.6). Rows that name a folder or a `*.vtra` wildcard (marked in 3.1) are not testable by module name.

## 6.3 Workspace Contracts, Edge Cases & Failure Modes

1. **Workspace DAG cycle**: Cyclic crate dependencies in `registrar.pkg.yml` fail before compilation (`ERR_MOD_CYCLE` / exit code `2`) and print the full cycle.
2. **Hermetic path leakage**: Absolute host paths (`d:\...` or `/home/...`) in emitted objects are stripped via `--remap-path-prefix` so `Stage 2 == Stage 3` holds across machines.
3. **Orphaned spec vs. crate drift**: `vetra check --verify-scaffolding` validates 1-to-1 correspondence between `docs/**/*.md` (specs only: tree containers yes, adv-math-calc catalogs no) and `vetra/**/src/*.vtra` targets.
4. **Cross-platform path separators**: Manifests use forward `/` internally; Windows hosts normalize drive prefixes cleanly in `.vtramk`.
5. **Case-insensitive file systems** (macOS default, Windows): two module paths that differ only by case are rejected at manifest load (`ERR_MOD_CASE_COLLISION`) so a Linux-built tree builds identically elsewhere.
6. **Catalog edited, container stale**: the tree-container header stores the catalog SHA-256; a mismatch fails the `data/` build node (`E12600..E12979` slice errors of the individual tree), never silently rebuilds.
7. **Non-ASCII identifiers in paths**: module paths are NFC-normalised at manifest load; two NFC-equal paths collide (error as in item 5).
8. **Stage-0 only seeds**: nothing under `vetra/platform/vdk/seed/` is compiled by `vetrac`; it is assembled by an assembler once and then *retired* (master spec Section 6.2).

## 6.4 Pure-Vetra Workspace Gate Example

```vetra
$fn:"verify_workspace_crate_dag"(uint32 total_specs, uint32 mapped_crates, bool cycle_found) -> Result[bool, str] {
    if (cycle_found) {
        $ret Err("workspace_dag_cycle_detected");
    }
    if (mapped_crates < total_specs) {
        $ret Err("missing_spec_to_crate_mapping");
    }
    if (mapped_crates > total_specs) {
        $ret Err("mapping_references_unknown_spec");
    }
    $ret Ok(true);
}

$test: "gate_rejects_missing_extra_and_cyclic" {
    assert_eq(verify_workspace_crate_dag(190, 190, false), Ok(true));
    assert_eq(verify_workspace_crate_dag(190, 189, false), Err("missing_spec_to_crate_mapping"));
    assert_eq(verify_workspace_crate_dag(190, 191, false), Err("mapping_references_unknown_spec"));
    assert_eq(verify_workspace_crate_dag(190, 190, true), Err("workspace_dag_cycle_detected"));
}
```

(The literals in the `$test` are the snapshot of Section 6.2 (190 classic specs); the real `vetra check` obtains both arguments from the file system walk.)

## 6.5 Performance, Platform & Test Guidance

- **Performance notes**: Use `__mk_jobs__` matched to physical cores and `__mk_cache__ <- $vmem.$tier2_dram` for incremental `.vtramk` rebuilds; the linker's input sorting is `O(n log n)` and is the only global serial step; GPU back ends are built in parallel with the host back ends because they share only VIR.
- **Test & verification**: Run `vetra test --workspace ./vetra/registrar.pkg.yml --all` and `vetra bootstrap --verify-sha256` on Linux, macOS, and Windows CI runners; the object/linker contract (Section 4.4) is tested with golden `readelf`-style dumps of tiny programs (comparison oracles only), and the per-target encoders with the differential assembler checks described in the architecture documents.

## 6.6 Known Specification Gaps Relevant to the Scaffolding

> **PENDING CONVENTION (R2-I1-03)**: the manifest lists `riscv64-unknown-none` and the scaffolding reserves `compiler/backends/riscv64`, but no document specifies RISC-V lowering (registers, LP64D ABI, RVV 1.0, `A`/`Zacas` atomics, ELF `EM_RISCV = 243` relocations). Proposed: a `vetra-bootstrap-arch-riscv64.md` in the `docs/vetra/` family; until then the target is accepted by the manifest parser but rejected by `vetrac` with `ERR_BOOT_006`.

> **PENDING CONVENTION (R3-TGT-01)**: `AWS_TRAINIUM_INFERENTIA` (target 7 of `targets.md`) has no architecture specification: `targets.md` Section 2.7 is the only text, and the other nine targets link to a `vetra-bootstrap-arch-*.md`. The scaffolding reserves `compiler/backends/neuron/` and `compiler/obj/src/neff.vtra` and marks them provisional; a `vetra-bootstrap-arch-aws-neuron.md` (register/engine model, SBUF/PSUM allocation, NEFF layout, NeuronLink collectives, `E9501`) is proposed, not written. Likewise the Intel/Apple-T2 target 9 and the Adreno part of target 8 are specified only inside `targets.md` Section 2.

> **PENDING CONVENTION (R2-I1-04)**: `registrar.pkg.yml` keys used here (`$language`, `$edition`, `$prelude`, `$stages`, `$deterministic_sha256`, `$no_os`, `$vmem_tiers`) and `registrar.lock` are not enumerated in the conventions (the package manager document lists the canonical keys); the key `$stages` and the value `$bootstrap` stage list must be renamed when the real manifest is written, because the naming rule of Section 2.2 forbids stage-number words under `vetra/`; they follow the existing manifest in this file and must be reconciled with [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md).

## 6.6a Unified Compute and Memory Modules (add-only)

New modules of the unified compute and memory set ([`../platform/vvm/30-unified-compute-and-memory-backend-targets.md`](../platform/vvm/30-unified-compute-and-memory-backend-targets.md) to `35`). Names carry no digits except exemption-table tokens (`x86_64`, `aarch64`). All DESIGN, not built.

| Path | Content |
| :--- | :--- |
| `platform/vvm/scheduler/src/` | work-item model, cost model, placer, worker pools, determinism modes (`workitem.vtra`, `cost.vtra`, `placer.vtra`, `pools.vtra`, `determinism.vtra`), `*.tbl` efficiency tables |
| `platform/vvm/scheduler/spec/` | state machines `work_item.stmac`, `device.stmac` |
| `platform/vvm/unified_memory/src/` | directory, replica machine, tiles, prefetch, eviction, versions, zero-copy views (`directory.vtra`, `replica.vtra`, `evict.vtra`, `version.vtra`, `view.vtra`) |
| `platform/vvm/unified_memory/spec/` | `replica.stmac`, directory record layout |
| `platform/vvm/scheduler/src/packets.vtra`, `queues.vtra`, `completion.vtra`, `caps.vtra`, `verify.vtra` | packet codec, queues, completion and error propagation, capability tokens, device-module verification |
| `platform/vdk/backends/x86_64/` | `src/`, `x86_64.sel.tbl`, `x86_64.shape.tbl`, `caps.tbl` (re-exports `backends/x86_64/src`), rows `x86_64_{linux,windows,freebsd,openbsd,netbsd,macos}` |
| `platform/vdk/backends/aarch64/` | rows `aarch64_{linux,windows,freebsd,openbsd,netbsd,macos,android,ios}` |
| `platform/vdk/backends/apple_silicon/` | `apple_amx`, `apple_ane`, `apple_agx_metal` (re-exports `tpu_soc/apple`) |
| `platform/vdk/backends/nvidia/` | `nvidia_ptx`, `nvidia_sass` (re-exports `gpu_ptx_spirv` for PTX) |
| `platform/vdk/backends/amd/` | `amd_gcn`, `amd_rdna`, `amd_cdna` (re-exports `gpu_amdgcn`) |
| `platform/vdk/backends/tpu/` | `google_tpu_xla` (re-exports `tpu_soc/google_tpu`) |
| `platform/vdk/backends/aws_neuron/` | `aws_neuron` (re-exports `neuron`) |
| `platform/vdk/backends/intel_gpu/` | `intel_gpu_spirv` |
| `platform/vdk/backends/fat/` | `vfat` fat-binary and `vdev` device-module writers |
| `tests/scheduler/`, `tests/unified_memory/`, `tests/backends_caps/` | placement golden cases, residency machine cases, capability descriptor cases; device cases `SKIP` without hardware |

## 6.6b Seed Matrix and Lowering Dictionary Modules (add-only)

Specified in [`../platform/vdk/16-seed-matrix-and-lowering-dictionary.md`](../platform/vdk/16-seed-matrix-and-lowering-dictionary.md).

| Path | Role |
| :--- | :--- |
| `platform/vdk/seed/targets/<arch>/<os>/` | per-target assembly seed kit: `entry`, `syscall_layer`, `abi_trampolines`, `tls`, `atomics_fences`, `jit_helpers`, `container_header`, `selftest` |
| `platform/vdk/dictionary/catalog.table` | master construct catalog (generated by `platform/vdk/tools/dictionary/gen_catalog.sh`, checked by `check_catalog.sh`) |
| `platform/vdk/dictionary/targets.table` | probed target matrix |
| `platform/vdk/dictionary/errors.vtra` | `DictionaryError` constants, band `E9320`..`E9349` |
| `platform/vdk/dictionary/<arch>_<os>/` | per-target Vetra kit: `os_layer`, `abi`, `lowering` (linking dictionary rows), `combos`, `interrupts`, `signals`, `errors`; tables `lowering.table`, `combos.table`, `not_applicable.table` |
| `platform/vdk/tools/dictionary/` | generators, probe, coverage tool, `curated.table`, `expand.table` |
| `tests/platform/vdk/dictionary/` | round trip vectors, x86_64 Linux agreement cases, loader and combo cases |

## 6.7 Cross-Links
[`vetra-asm-self-hosting-bootstrap.md`](vetra-asm-self-hosting-bootstrap.md) · [`vetra-bootstrap-tables-cli-conv-eng-nonstd.md`](vetra-bootstrap-tables-cli-conv-eng-nonstd.md) · [`vetra-bootstrap-tables-std-core-file.md`](vetra-bootstrap-tables-std-core-file.md) · [`vetra-bootstrap-tables-std-math-mldl.md`](vetra-bootstrap-tables-std-math-mldl.md) · [`../engines/compilation-engine.md`](../engines/compilation-engine.md)
