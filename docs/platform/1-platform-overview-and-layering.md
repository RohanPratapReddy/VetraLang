# VETRA PLATFORM OVERVIEW & LAYERING (VVM, VRE, VDK)

- **NOTE**: This document explains the three layered products of the Vetra platform, modelled on Java: the **VVM** (Vetra Virtual Machine, like the JVM) executes Vetra bytecode images; the **VRE** (Vetra Runtime Environment, like the JRE) is the VVM plus the standard libraries and supporting files needed to *run* Vetra programs; the **VDK** (Vetra Development Kit, like the JDK) is the VRE plus the compiler, debugger and tools needed to *build* Vetra programs. It states what each layer contains, what it promises to the layer above, how a program travels from source to execution, and how the platform relates to the engine documents under `docs/engines`. Index, glossary and conventions: [`0-index.md`](0-index.md).
- **NOTE (status marks)**: **IMPLEMENTED** = built under `vetra/` (today: the interpreter engine slice, the bootstrap compilers, the CLI skeleton as described in the scaffolding document); **DESIGN** = specified in `docs/`; **PLATFORM** = defined by the `docs/platform` set. This overview does not restate details; each section points at the file that owns them.
- **NOTE (rules)**: no error code is invented; undefined conventions are marked **PENDING CONVENTION** with ids `R6-VVM-nn` (VVM set, consolidated in [`vvm/14-versioning-and-compatibility.md`](vvm/14-versioning-and-compatibility.md) Section 9); the other sets keep their own id series, registered in [`0-index.md`](0-index.md) Section 9.1.

## Execution flow across the layers

```text
 Source/VBF ──> [Loader] ──> [VBF Verifier] ──> [Interpreter]   (always the first executor)
                  class-loader      │                 ▲
                  role              │ dashed          │ dashed
                                    ▼                 ┆
                                  [JIT] ┄┄┄┄┄┄┄┄┄┄┄┄┄┘
   verifier -> JIT (dashed): verified VBF, hot-candidate hints, profile data
   JIT -> interpreter (dashed): compiled code installed into the interpreter's function dispatch table,
        entered on the next call or by on-stack replacement; a guard failure deoptimizes back to the interpreter
   everything is async: compile queue, install, deopt notifications
```

The VVM layer implements this flow: loader, verifier, interpreter, and the JIT module `vetra/platform/vvm/jit`; the compilers behind it are the VDK backends (`platform/vdk/backends`), the executable memory policy is W^X. See `platform/vvm/5-execution-engine-interpreter-and-tiered-jit.md` section 0.

## Table of Contents

1. [The Three Products](#1-the-three-products)
2. [The Java Mapping](#2-the-java-mapping)
3. [What Each Layer Contains](#3-what-each-layer-contains)
4. [Layer Contracts](#4-layer-contracts)
5. [From Source to Execution](#5-from-source-to-execution)
6. [Deployment Shapes](#6-deployment-shapes)
7. [Relationship to the Engine Documents](#7-relationship-to-the-engine-documents)
8. [Implemented Today Versus Design](#8-implemented-today-versus-design)
9. [Execution Paths: Bytecode Versus Native](#9-execution-paths-bytecode-versus-native)
10. [Platform-Wide Invariants](#10-platform-wide-invariants)
11. [Naming, Files and Locations](#11-naming-files-and-locations)
12. [Versioning and Release Alignment](#12-versioning-and-release-alignment)
13. [Security Posture Across Layers](#13-security-posture-across-layers)
14. [Open Questions and Pending Conventions](#14-open-questions-and-pending-conventions)
15. [Cross-Links](#15-cross-links)

---

# 1. The Three Products

```text
+--------------------------------------------------------------------------+
| VDK  Vetra Development Kit        build programs                          |
|   compiler, bytecode generator, assembler, debugger front ends, profiler, |
|   test and benchmark runners, package and build tools, documentation      |
|  +--------------------------------------------------------------------+  |
|  | VRE  Vetra Runtime Environment     run programs                     |  |
|  |   standard libraries ($std), module path, runtime configuration,    |  |
|  |   launcher, installed layout, native libraries, policy files        |  |
|  |  +--------------------------------------------------------------+  |  |
|  |  | VVM  Vetra Virtual Machine         execute images             |  |  |
|  |  |   loader, verifier, interpreter, JIT tiers, memory, scheduler, |  |  |
|  |  |   native bridge, agent interface                               |  |  |
|  |  +--------------------------------------------------------------+  |  |
|  +--------------------------------------------------------------------+  |
+--------------------------------------------------------------------------+
```

| Product | One-line definition | Audience | Document set |
| :--- | :--- | :--- | :--- |
| VVM | the engine that executes Vetra bytecode images (`.vmar`) | VM implementers, embedders, security reviewers | `vvm/` |
| VRE | VVM plus standard libraries and the supporting files needed to run Vetra programs | operators, deployers, end users | `vre/` |
| VDK | VRE plus compiler, debugger and tools needed to build Vetra programs | program authors, toolchain maintainers | `vdk/` |

Containment is strict and one-directional: the VDK contains the VRE, the VRE contains the VVM; nothing in a lower layer depends on a higher one. A machine that only runs programs installs the VRE; a build machine installs the VDK; an embedder who brings its own libraries may use the VVM alone.

---

# 2. The Java Mapping

| Java | Vetra | Meaning in both |
| :--- | :--- | :--- |
| JVM | VVM | runs verified bytecode; knows no source language |
| JRE | VRE | JVM plus class libraries and configuration needed to run |
| JDK | VDK | JRE plus `javac`, `jdb`, `jar` and the other tools |
| `.class` | `.vmar` module | unit of executable bytecode |
| `.jar` | not defined yet (R6-VVM-04) | grouping of modules with a manifest |
| `java` | `vvm` launcher (R6-VVM-01) and the `vetra run` driver | start a program |
| `javac` | `vetrac` / `vetra build` | compile |
| `rt.jar` / modules | standard library modules (`$std::*`) | the platform library |
| `JAVA_HOME` | `VETRA_HOME` (`VVM_HOME` proposed for VVM-only use) | installation root |

Where Vetra differs fundamentally from Java (register machine, ownership instead of a universal collector, no null, deterministic Tier 1, capability classes in the image) the comparison table is [`vvm/15-jvm-comparison.md`](vvm/15-jvm-comparison.md).

---

# 3. What Each Layer Contains

## 3.1 VVM (owner of `vvm/`)

| Component | Detail file |
| :--- | :--- |
| image format `.vmar`, instruction words | [`vvm/2-bytecode-and-vmar-image-format.md`](vvm/2-bytecode-and-vmar-image-format.md) |
| instruction set revision 1 (133 rows, four profiles) | [`vvm/3-instruction-set-reference.md`](vvm/3-instruction-set-reference.md) |
| load, verify (13 checks), link, initialize | [`vvm/4-loading-linking-verification-and-initialization.md`](vvm/4-loading-linking-verification-and-initialization.md) |
| interpreter, tiered JIT, OSR, deopt, code cache | [`vvm/5-execution-engine-interpreter-and-tiered-jit.md`](vvm/5-execution-engine-interpreter-and-tiered-jit.md) |
| `$vmem`, arenas, ownership, collector for `$shared`, stacks, safety | [`vvm/6-memory-model-vmem-heap-stacks-and-safety.md`](vvm/6-memory-model-vmem-heap-stacks-and-safety.md) |
| compression engine (`vvm/compression`): frame and codecs, stores, selection by dtype, quantized model data, neural codec, `$vmem` levels (parts: `errors`, `codecs`, `registry`, `hybrid_store`, `succinct_store`, `columnar_store`, `llm_weights`, `neural_codec`, `text_code`, `vmem_tiers`, `views`, `safety`, `async_io`); the user-level library on top is `std/core/compress` | [`vvm/16-compression-engine-scope-and-layering.md`](vvm/16-compression-engine-scope-and-layering.md) to [`vvm/24-compression-gap-list.md`](vvm/24-compression-gap-list.md) |
| fibers, `$async`, `$pl`, `$tc`, scheduler | [`vvm/7-threading-async-pipelines-and-scheduling.md`](vvm/7-threading-async-pipelines-and-scheduling.md) |
| native bridge, capability classes, foreign code | [`vvm/8-native-interface-and-system-call-bridge.md`](vvm/8-native-interface-and-system-call-bridge.md) |
| traps, exceptions, error enums | [`vvm/9-exceptions-traps-and-error-enums.md`](vvm/9-exceptions-traps-and-error-enums.md) |
| security, sandboxing | [`vvm/10-security-sandboxing-and-capabilities.md`](vvm/10-security-sandboxing-and-capabilities.md) |
| debug, profile, checkpoint interfaces | [`vvm/11-debugging-profiling-and-checkpoint-interfaces.md`](vvm/11-debugging-profiling-and-checkpoint-interfaces.md) |
| launcher options and environment | [`vvm/12-launcher-command-line-and-environment.md`](vvm/12-launcher-command-line-and-environment.md) |
| conformance, tests | [`vvm/13-conformance-and-testing.md`](vvm/13-conformance-and-testing.md) |
| versioning and compatibility | [`vvm/14-versioning-and-compatibility.md`](vvm/14-versioning-and-compatibility.md) |

## 3.2 VRE additions (owner of `vre/`)

The VRE adds, on top of the VVM: the standard library as shipped (`$std::*` modules as verified images), module discovery and resolution, the installed directory layout, runtime configuration, security and resource policy files, launcher integration, installation and upgrade. The VRE does not change the meaning of any image; it only supplies the context an image needs to find its libraries and its configuration.

| VRE topic | File |
| :--- | :--- |
| installed layout and contents | [`vre/1-runtime-contents-and-installed-layout.md`](vre/1-runtime-contents-and-installed-layout.md) |
| standard library as shipped | [`vre/4-standard-library-as-shipped.md`](vre/4-standard-library-as-shipped.md) |
| module discovery, resolution, versioning | [`vre/3-module-discovery-resolution-and-versioning.md`](vre/3-module-discovery-resolution-and-versioning.md) |
| runtime configuration | [`vre/5-runtime-configuration-system.md`](vre/5-runtime-configuration-system.md) |
| launcher, command line, environment | [`vre/2-launcher-command-line-and-environment.md`](vre/2-launcher-command-line-and-environment.md) |
| memory limits, security policy, diagnostics | [`vre/6-memory-limits-security-policy-and-diagnostics.md`](vre/6-memory-limits-security-policy-and-diagnostics.md) |
| installation, upgrade, distribution | [`vre/7-installation-upgrade-and-distribution.md`](vre/7-installation-upgrade-and-distribution.md) |
| slim profiles, containers, embedding | [`vre/8-slim-profiles-containers-and-embedding.md`](vre/8-slim-profiles-containers-and-embedding.md) |
| conformance, testing, JRE comparison | [`vre/9-conformance-testing-and-jre-comparison.md`](vre/9-conformance-testing-and-jre-comparison.md) |

## 3.3 VDK additions (owner of `vdk/`)

The VDK adds: the compilation engine (front end, VIR, optimizer, back ends including the bytecode generator), assembler and disassembler, the debugger front ends (command line and DAP), the profiler, the test, benchmark and fuzz runners, the package manager and build system, formatters and linters, documentation tools, and the bootstrap tools. The VDK's `vetra` command is the umbrella driver; its compile-and-run commands use the VRE underneath. The design sets add to it: the **streaming VBF writer** (no whole-program syntax tree: the front end emits one function record at a time, [`vbf/24-replacing-the-syntax-tree.md`](vbf/24-replacing-the-syntax-tree.md); async protocol in [`vbf/25-streaming-merge-and-async-pipeline.md`](vbf/25-streaming-merge-and-async-pipeline.md)) between the front end and the back end (the canonical portable module, [`vdk/3-compiler-pipeline-and-bytecode-generation.md`](vdk/3-compiler-pipeline-and-bytecode-generation.md) Section 5.4), the tools `vetra vbf`, `vetra seal`, `vetra keys`, `vetra vc` and `vetra dcvbf` ([`vdk/2-tool-catalog-and-command-line-reference.md`](vdk/2-tool-catalog-and-command-line-reference.md) Section 3.5), and, when recoverable emission is requested, the retained front-end data of DCVBF ([`vdk/3-compiler-pipeline-and-bytecode-generation.md`](vdk/3-compiler-pipeline-and-bytecode-generation.md) Section 3.4). The detail files are `vdk/1` to `vdk/15` (list in [`0-index.md`](0-index.md) Section 4.4).

---

# 4. Layer Contracts

| Contract | Provider | Consumer | Statement |
| :--- | :--- | :--- | :--- |
| image contract | VDK produces, VVM consumes | `.vmar` of ISA revision `N` and profile mask `M` | a VVM implementing `N` and `M` runs the image with identical observable behaviour; otherwise refuses it at load |
| native contract | VVM defines the closed table; VRE may extend it (R6-VVM-07) | libraries in the VRE | natives are stable ids with declared capability classes |
| library contract | VRE provides `$std::*` modules | programs | modules resolve by name through the module path; versions are compatible within a major version |
| configuration contract | VRE owns configuration files and variables | VVM launcher | configuration may restrict, never relax, what the embedder fixed |
| agent contract | VVM exposes the agent interface | debugger and profiler front ends (VDK) | attach never widens capabilities |
| diagnostic contract | all layers use registry error codes | tools, users | no layer invents a code; verifier payload texts are stable within a release line |
| determinism contract | VVM Tier 1 and the writer | tests | same image and inputs give same results and byte-identical rebuilds |
| portable-module contract (design) | VDK writes a VBF module; VRE and VDK lower it | native back ends, `.vmar` lowering | a verified canonical nameless module (identified by `core_hash`, which includes its import closure) lowers to every target that has a back end, with identical results and, for identical lowering inputs, identical bytes ([`vbf/14-lowering-to-backends.md`](vbf/14-lowering-to-backends.md)) |
| sealing contract (design) | VDK produces and signs; VRE verifies, decrypts and rebuilds | other installations, OSes and CPUs | nothing sealed is run or rebuilt unless signature, trust, scope, rollback and integrity checks pass; scopes are off by default ([`seal/6-verification-pipeline-and-error-codes.md`](seal/6-verification-pipeline-and-error-codes.md)) |
| recovery contract (design) | VDK emits a DCVBF module | certificate holders | source is recoverable only through a VC with scope `source-recovery`; lowering never needs one ([`dcvbf/10-recovery-authorization-rules.md`](dcvbf/10-recovery-authorization-rules.md)) |

---

# 5. From Source to Execution

```mermaid
graph LR
    S[".vtra source"] --> FE["VDK front end: lexer, parser, semantic analysis"]
    FE --> VIR["VIR and optimizer"]
    VIR --> BG["bytecode generator"]
    VIR --> NB["native back ends (x86-64, AArch64, ...)"]
    BG --> VMAR[".vmar image"]
    VMAR --> LD["VVM: load and verify"]
    LD --> RUN["VVM: Tier 1, then JIT tiers"]
    LIB["VRE: standard library images and module path"] --> LD
    NB --> BIN["native binary"]
```

| Step | Product | Detail |
| :--- | :--- | :--- |
| compile | VDK | `vetrac` / `vetra build`; the bytecode generator reuses the front end and VIR |
| package | VDK | one module per `.vmar` today; manifest and run-time image pending |
| portable payload | VDK, VRE | design: a VBF module (compact, target-erased, canonical, sealed with the binary) lets the VRE on another OS or CPU verify and lower the program to a local binary without the source; see [`vbf/1-overview-and-goals.md`](vbf/1-overview-and-goals.md) |
| protect (design, off by default) | VDK, VRE | `vetra seal` signs or seals the linked output for sharing (after linking, never inside the compiler pipeline); the VRE verifies, decrypts and rebuilds ([`seal/1-overview-goals-and-threat-model.md`](seal/1-overview-goals-and-threat-model.md)) |
| launch | VRE | resolve the module path, apply configuration, start the VVM |
| load, verify | VVM | 13 checks; rejection means nothing runs |
| execute | VVM | Tier 1, then tier-up |
| observe | VDK front ends over the VVM agent interface | breakpoints, stepping, reverse execution, profiling |

The implemented chain today: `vmtool compile` (front end plus bytecode generator for the first language level), `vmtool run`, `vmtool debug`.

---

# 6. Deployment Shapes

| Shape | Contents | Typical use |
| :--- | :--- | :--- |
| VVM only | launcher, VVM, no standard library | embedders with their own libraries; conformance testing; sandboxed evaluation |
| VRE | VVM plus standard library images, configuration, launcher | production servers, containers, end-user machines |
| VDK | VRE plus compiler and tools | developer machines, CI build agents |
| embedded session | a process hosting a `Session` object with sandbox limits | evaluation services, plugins |
| native deployment | a natively compiled program with no VVM | latency-critical services, bare metal (`$baremetal` profile) |

A native deployment bypasses the platform's VVM entirely; it still uses `$vmem` and the execution engine of the language runtime.

---

# 7. Relationship to the Engine Documents

The platform set is a *product view* over documents that already exist. It does not replace them.

| Engine document | Platform use |
| :--- | :--- |
| [`../engines/interpreter-engine.md`](../engines/interpreter-engine.md) | primary source of the VVM (ISA, tiers, JIT, sessions, sandbox) |
| [`../engines/memory-safety.md`](../engines/memory-safety.md) | `$vmem`, ownership, collector, relocation, ECC |
| [`../engines/execution-engine.md`](../engines/execution-engine.md) | scheduler, `$tc`, interrupts, foreign bridge, bootstrap handover |
| [`../engines/debug-engine.md`](../engines/debug-engine.md) | agent interface, `DebugSession`, TTD |
| [`../engines/compilation-engine.md`](../engines/compilation-engine.md) | VDK compiler |
| [`../engines/translational-engine.md`](../engines/translational-engine.md) | foreign-code bridge |
| [`../engines/security-and-cryptography.md`](../engines/security-and-cryptography.md) | constant time, enclaves, sandboxes |
| [`../engines/testing-and-benchmarking.md`](../engines/testing-and-benchmarking.md) | VDK test tools, conformance |
| [`../cli/vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md) | VDK driver |
| [`../cli/vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md) | VDK build system |
| [`../cli/vetra-debug-execute-and-checkpoint-cli.md`](../cli/vetra-debug-execute-and-checkpoint-cli.md) | run, debug, profile, checkpoint commands |
| [`../vetra/vetra-codebase-scaffolding.md`](../vetra/vetra-codebase-scaffolding.md) · [`vbf/1-overview-and-goals.md`](vbf/1-overview-and-goals.md) | where the sources live |
| [`../conventions/error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) | error registry used by all layers |

Rule: when the platform documents and an engine document disagree, the implemented behaviour wins for facts about what exists, and the engine document wins for design intent; every disagreement found is listed in the conflict table of [`vvm/1-architecture-and-goals.md`](vvm/1-architecture-and-goals.md) Section 10.

---

# 8. Implemented Today Versus Design

| Area | State |
| :--- | :--- |
| VVM instruction table, container, verifier, integer-profile machine, bytecode compiler for the first language level, debugger monitor with reverse execution | IMPLEMENTED (`vetra/platform/vvm/interpreter`) |
| VVM higher profiles, JIT tiers, sessions, REPL, scheduler, `$vmem` tiers, signatures | DESIGN |
| compilers: bootstrap stages for the first language levels | IMPLEMENTED in part (see the roadmap and bootstrap documents) |
| VRE: standard library images, module path, configuration | DESIGN |
| VDK: full compiler, package manager, test runners | DESIGN; the CLI scaffolding documents describe the target |

The implemented slice is deliberately small and self-hosting-oriented: it is the foundation the platform grows from, not a stub. Its numbers: 133 opcode rows, 55 in the integer profile, 13 verifier checks with 149 reject cases, 11 traps, six natives, `33x`-`118x` slower than native code on the four measured programs.

---

# 9. Execution Paths: Bytecode Versus Native

| Path | When | Properties |
| :--- | :--- | :--- |
| VVM bytecode | portable images, sandboxed evaluation, REPL, debugging with reverse execution, differential testing | deterministic Tier 1; capability checks; slower until the JIT exists |
| VVM with JIT | long-running programs | tier-up; same observable results |
| native ahead-of-time | latency-critical services, bare metal, bootstrap compilers | fastest; no VVM |
| native by rematerialization from VBF (design) | a sealed binary moved to another OS or CPU | the VRE lowers the portable VBF payload to a local native binary or, within the VM's profile mask, to a `.vmar`; no source needed ([`vbf/15-cross-platform-recompilation-procedure.md`](vbf/15-cross-platform-recompilation-procedure.md)) |

`vetra run` builds and runs through the CLI family; `vetra exec` runs a prebuilt *native* binary only. Running a `.vmar` image is the `vvm` launcher's job (R6-VVM-01); the CLI documents do not yet define an engine selector.

---

# 10. Platform-Wide Invariants

| # | Invariant |
| :-: | :--- |
| 1 | **verify before run**: no image executes unverified, in every product |
| 2 | **no raw physical addresses** anywhere in the platform's APIs |
| 3 | **deterministic rebuilds**: a build is byte identical when its inputs are |
| 4 | **registry-only errors**: every diagnostic is a registry value; documents invent no codes |
| 5 | **capabilities only narrow**: configuration, derived sessions and attached tools never widen |
| 6 | **ownership first**: reclamation is deterministic by default; the collector is opt-in for `$shared` |
| 7 | **tier equivalence**: JIT never changes observable results |
| 8 | **one table per fact**: the opcode table, the message table and the error registry each have one source |
| 9 | **layering**: no lower layer depends on a higher one |
| 10 | **no host python**: platform tooling is written in Vetra and POSIX shell and awk, as the repository rules require |

---

# 11. Naming, Files and Locations

| Item | Name or location |
| :--- | :--- |
| platform documentation | `docs/platform/` |
| VVM engine sources | `vetra/platform/vvm/interpreter/` (spec in `spec/`, parts in `src/`) |
| VVM tool | `vmtool` (implemented), `vvm` (platform launcher name, R6-VVM-01) |
| image extension | `.vmar` |
| text form | `.vasm` |
| portable module and text form (design) | `.vbf`, `.vbfs` |
| sealed container, detached signature (design) | `.vseal`, `.vsig` |
| public key bundle, certificate, request, revocation list (design) | `.vkey` (a self-issued VC), `.vc`, `.vcsr`, `.vrl`; `.dcvbf` is a conventional name for a DCVBF module (R10-DCV-07) |
| toolchain home | `VETRA_HOME` (default `~/.vetra`) |
| CLI family | `vetra`, `vetrac` |
| tests | `tests/platform/vvm/interpreter` (layers listed in the conformance file) |

---

# 12. Versioning and Release Alignment

Each product has its own version; the pairings are:

| Product | Version names | Constraint |
| :--- | :--- | :--- |
| VVM | semantic version plus `isa_rev` | independent |
| VRE | VRE version | lists the VVM version range it bundles |
| VDK | VDK version | lists the `isa_rev` range it emits and the VRE it targets |

A release train ships VVM, VRE and VDK together with one *platform version* naming a tested triple; the platform version scheme and the support window are **PENDING CONVENTION (R6-VVM-05)**. Compatibility rules per layer: [`vvm/14-versioning-and-compatibility.md`](vvm/14-versioning-and-compatibility.md).

---

# 13. Security Posture Across Layers

| Layer | Responsibility |
| :--- | :--- |
| VVM | verifier, bounds, traps, capability classes, W^X, sandbox limits |
| VRE | which capabilities launchers grant by default, security policy files, library signing, resource limits |
| VDK | reproducible builds, signing of images and libraries, audit tools (`unsafe` audit), never executing built programs with ambient authority without the user's request |

A conservative default is stated by the VVM set: untrusted-input launchers must set an explicit capability list; there is no option to disable verification.

**Code sealing (design)**: for sharing and transferring build outputs, a signature and encryption layer is specified in [`seal/1-overview-goals-and-threat-model.md`](seal/1-overview-goals-and-threat-model.md): off by default, togglable per scope (internal, share, cross-platform), with a per-installation Ed25519 key held by a protected seal agent, a sealed container whose metadata block sits at the top, and an atomic rematerialization transaction that lets the VRE rebuild a foreign binary from an encrypted VBF module. It sits across the layers: the VDK produces and signs, the VRE verifies, decrypts and rebuilds, the VVM keeps its verifier. It does not change the invariant "verify before run" and adds no option to skip verification.

**Recoverable bytecode (design)**: a DCVBF module ([`dcvbf/1-overview-and-goals.md`](dcvbf/1-overview-and-goals.md)) is a VBF module with encrypted recovery sections (source tree, names, comments, literal spellings, layout) that can be converted back to Vetra source only by a holder of a Vetra Certificate (VC, [`seal/11-vc-overview-and-relation-to-x509.md`](seal/11-vc-overview-and-relation-to-x509.md)); lowering to machine code never needs a certificate, and the protection covers source-level information, not behaviour ([`dcvbf/14-threat-model-and-limits.md`](dcvbf/14-threat-model-and-limits.md)).

---

# 14. Open Questions and Pending Conventions

| Question | Owner file | Id |
| :--- | :--- | :--- |
| multi-module packaging, manifest, run-time image | image format | R6-VVM-04 |
| platform release scheme, support window, conformance suite terms | versioning, conformance | R6-VVM-05 |
| launcher name and option set | launcher | R6-VVM-01 |
| environment variable family | launcher | R6-VVM-02 |
| signatures | image format, security | R6-VVM-06 |
| open native table | native interface | R6-VVM-07 |

The full list (12 ids) is in [`vvm/14-versioning-and-compatibility.md`](vvm/14-versioning-and-compatibility.md) Section 9. The other series (`R6-VRE`, `R6-VDK`, `R7-SEAL`, `R8-VBF`, `R9-CLI`, `R10-DCV`, `R11-NAME`, `R12-STR`) are registered with their owner files in [`0-index.md`](0-index.md) Section 9.1.

---

# 15. Cross-Links

[`0-index.md`](0-index.md) · [`vvm/1-architecture-and-goals.md`](vvm/1-architecture-and-goals.md) · [`vvm/15-jvm-comparison.md`](vvm/15-jvm-comparison.md) · [`vvm/14-versioning-and-compatibility.md`](vvm/14-versioning-and-compatibility.md) · [`../engines/interpreter-engine.md`](../engines/interpreter-engine.md) · [`../vetra/vetra-codebase-scaffolding.md`](../vetra/vetra-codebase-scaffolding.md) · [`vbf/1-overview-and-goals.md`](vbf/1-overview-and-goals.md) · [`seal/1-overview-goals-and-threat-model.md`](seal/1-overview-goals-and-threat-model.md) · [`dcvbf/1-overview-and-goals.md`](dcvbf/1-overview-and-goals.md) · [`../cli/vetra-seal-keys-and-vbf-cli.md`](../cli/vetra-seal-keys-and-vbf-cli.md)
