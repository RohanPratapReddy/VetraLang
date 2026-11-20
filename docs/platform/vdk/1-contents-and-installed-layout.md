# VDK: CONTENTS & INSTALLED DIRECTORY LAYOUT (THE VETRA DEVELOPMENT KIT)

- **NOTE**: The VDK is the third and outermost layer of the platform stack (VVM, VRE, VDK, see [`../1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md)). It is the product a developer installs to *build* Vetra programs: the analogue of the Java JDK. **VDK = VRE (VVM + standard libraries + runtime files) + everything needed to build, test, debug, profile, document, package and release a program**: compiler, linker and object tools, assembler and disassembler, debugger, profiler, package manager, build system, test and benchmark tools, documentation generator, formatter and linter, REPL, interface and sample material.
- **NOTE (status marks)**: **IMPLEMENTED** = exists and is tested under `vetra/` (today: the primitive compiler, the bootstrap compiler for the first language levels, the interpreter engine with its `vmtool`, the doc tooling of `vetra/tests/tools`); **DOCUMENTED** = specified in `docs/` (CLI, engines, conventions, scaffolding) but not built; **PLATFORM** = defined for the first time by this set; **PENDING CONVENTION (R6-VDK-nn)** = an undefined convention with an id, listed in [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md) Section 9. Nothing in a DOCUMENTED or PLATFORM row exists as a binary today.
- **NOTE (rules)**: `vetra` fences hold pure Vetra with the `$xxx` syntax; command lines and layouts are `text` fences; assembly never appears (the `.vasm` text form is described in tables); foreign-language code appears only as tables or prose; no error code is invented (registry names and codes only, with their owner document).
- **NOTE (set map)**: this is file 1 of the VDK set, in `docs/platform/vdk/`. The set is: 1 contents and layout (this file), 2 tool catalog and command-line reference, 3 compiler pipeline and bytecode generation, 4 assembler, linker and image tools, 5 build system, 6 package manager and registry, 7 debugger, profiler and checkpoint tools, 8 test, benchmark and fuzz tools, 9 documentation, formatting, lint and code-generation tools, 10 cross-compilation and target matrices, 11 development workflow and editor integration, 12 bootstrap and reproducible builds, 13 implementation status and build-plan modules, 14 JDK comparison, 15 versioning, compatibility and conformance. The VVM set is in [`../vvm/`](../vvm/1-architecture-and-goals.md), the VRE set in [`../vre/`](../vre/1-runtime-contents-and-installed-layout.md).

## Table of Contents

1. [Definition and Boundaries](#1-definition-and-boundaries)
2. [What the VDK Contains](#2-what-the-vdk-contains)
3. [Reference Layout of an Installed VDK](#3-reference-layout-of-an-installed-vdk)
4. [Directory-by-Directory Specification](#4-directory-by-directory-specification)
5. [Interfaces, Headers and Foreign Bindings](#5-interfaces-headers-and-foreign-bindings)
6. [Samples, Templates and Source Archives](#6-samples-templates-and-source-archives)
7. [The Bundled Runtime](#7-the-bundled-runtime)
8. [Per-Platform Layouts](#8-per-platform-layouts)
9. [Toolchain Home Discovery and Environment](#9-toolchain-home-discovery-and-environment)
10. [Writable State: Cache, Registry, Target Directories](#10-writable-state-cache-registry-target-directories)
11. [The Release Descriptor and Component Manifest](#11-the-release-descriptor-and-component-manifest)
12. [Integrity of an Installed Tree](#12-integrity-of-an-installed-tree)
13. [Implemented Versus Design](#13-implemented-versus-design)
14. [Pending Conventions](#14-pending-conventions)
15. [Cross-Links](#15-cross-links)

---

# 1. Definition and Boundaries

## 1.1 Definition

| Term | Meaning | Java analogue |
| :--- | :--- | :--- |
| VVM | loader, verifier, interpreter, JIT tiers, memory manager, scheduler, native bridge, agent interface | HotSpot |
| VRE | VVM plus launcher, shipped standard libraries, module path, configuration, policy ([`../vre/1-runtime-contents-and-installed-layout.md`](../vre/1-runtime-contents-and-installed-layout.md)) | JRE |
| VDK | VRE plus the toolchain of Section 2 | JDK |
| toolchain home | the root directory of one installed VDK (`VETRA_HOME`, default `~/.vetra`, `%LOCALAPPDATA%\Vetra` on Windows) | `JAVA_HOME` (a JDK install) |
| runtime home | the root of one installed VRE tree, inside the VDK under `runtimes/<version>/` | the `jre` directory of old JDKs |
| workspace | a tree with a root `registrar.pkg.yml` (see [`6-package-manager-and-registry.md`](6-package-manager-and-registry.md)) | a Maven or Gradle multi-project |

The CLI documents already fix part of this: `VETRA_HOME` "holds `bin/`, `cache/`, `registry/`, `config.yml`" ([`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 5.1) and `vetra install` puts package binaries into `$VETRA_HOME/bin` by default (Section 3.6 there). The VRE set states that "the VDK bundles a copy of the same runtime tree under `$VETRA_HOME/runtimes/<version>/`" ([`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) Section 3). Everything else in this file is PLATFORM or PENDING (R6-VDK-01).

## 1.2 Inclusion Rule

An item belongs to the VDK if and only if it matters only while *producing* an image or a native binary, or while inspecting, testing or publishing one. An item that a verified, already-built program needs in order to start belongs to the VRE.

| Item | VRE | VDK | Reason |
| :--- | :-: | :-: | :--- |
| VVM loader, verifier, interpreter, JIT | yes | yes (bundled) | executes images |
| `$std::*` library images (`.vlib` as shipped) | yes | yes (bundled) | linked at load time |
| Standard library **sources**, specifications and interface metadata | no | yes | needed to compile against and to debug into |
| `vetra run`, the VM launcher | yes | yes | launching is a runtime function |
| Lexer, parser, semantic analysis, VIR, optimizer, back ends | no | yes | authoring |
| Bytecode generator (VIR or tree to `.vmar`) | no | yes | authoring |
| Built-in linker, object writers, sealer | no | yes | authoring |
| Assembler for `.vasm`, disassembler, `canon`, `rehash`, digest tools | no | yes | image tools (the VVM launcher keeps `verify`, `dis`, `canon`, `rehash`, `fuzz` as tool subcommands, see [`../vvm/12-launcher-command-line-and-environment.md`](../vvm/12-launcher-command-line-and-environment.md) Section 9) |
| Debugger front ends (`vetra debug`, DAP), profiler front end | no | yes | the VVM exposes only the agent interface |
| Package manager (resolve, lock, publish) | fetch only (optional) | yes | authoring and publishing |
| Build system (`vetra make`, `.vtramk`) | no | yes | authoring |
| Test, benchmark, fuzz runners | no | yes | authoring |
| Formatter, linter, doc generator | no | yes | authoring |
| REPL console | optional | yes | the engine is VRE, the console front end is VDK |
| Cross-compilation material (sysroots, device back ends) | no | yes | authoring for other targets |
| Crash-dump writer, certificates, locale and time-zone data | yes | yes (bundled) | runtime facilities |

## 1.3 What the VDK Is Not

| Not VDK | Where |
| :--- | :--- |
| a second execution engine | the VM that runs `vetra run` of a bytecode image is the bundled VVM; native binaries need no VM |
| a package registry server | the registry protocol is specified in [`../../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) Section 7; a server is not part of the kit |
| an IDE | editor integration is limited to the protocols the documents define (DAP, SARIF, LSP bridge in `$std::devtools`), see [`11-development-workflow-and-editor-integration.md`](11-development-workflow-and-editor-integration.md) |
| an operating-system SDK | host libraries and headers are reached through `--sysroot` and `$translate`, never shipped (Section 5) |
| a container or hypervisor manager | no part of the kit manages containers |

---

# 2. What the VDK Contains

| # | Component | Role | Form | Detail file | Status |
| :-: | :--- | :--- | :--- | :--- | :-: |
| 1 | `vetra` | unified command-line driver | one static executable | [`2-tool-catalog-and-command-line-reference.md`](2-tool-catalog-and-command-line-reference.md) | DOCUMENTED |
| 2 | `vetrac` | compiler driver (alias of the compiler subset of `vetra`) | one static executable | same | DOCUMENTED |
| 3 | front end | lexer, parser, semantic analysis, borrow checker | library inside `vetrac` | [`3-compiler-pipeline-and-bytecode-generation.md`](3-compiler-pipeline-and-bytecode-generation.md) | DOCUMENTED; first language levels IMPLEMENTED in `vetra/platform/vdk/compiler/parts` |
| 4 | VIR and optimizer | SSA IR, passes, vectorizer, LTO, PGO | library | same | DOCUMENTED |
| 5 | native back ends | x86-64, AArch64, RISC-V, GPU, TPU, Neuron, SoC emitters | library | same and [`10-cross-compilation-and-target-matrices.md`](10-cross-compilation-and-target-matrices.md) | DOCUMENTED; x86-64 Linux level 0 IMPLEMENTED in `vetra/platform/vdk/seed` |
| 6 | bytecode generator | tree or VIR to `.vmar` | library | file 3 | IMPLEMENTED for language level 0 (`vmtool compile`); full generator DESIGN |
| 7 | assembler and disassembler | `.vasm` to `.vmar`, listings | tool | [`4-assembler-linker-and-image-tools.md`](4-assembler-linker-and-image-tools.md) | IMPLEMENTED (`tools/assemble.sh`, `vmtool dis`) |
| 8 | linker and object writers | `vlink`, ELF64, PE32+, Mach-O, HSACO, PTX, SPIR-V, TPU-Bin, NEFF, Hexagon, metallib | library | file 4 | DOCUMENTED |
| 9 | image tools | `canon`, `rehash`, `sha256`, `crc32c`, `verify`, `fuzz` | `vmtool` subcommands | file 4 | IMPLEMENTED |
| 10 | build system | `vetra make`, `.vtramk` | part of `vetra` | [`5-build-system-and-vtramk-makefiles.md`](5-build-system-and-vtramk-makefiles.md) | DOCUMENTED |
| 11 | package manager | `vetra pkg *`, `pkg.lock`, registry client | part of `vetra` | [`6-package-manager-and-registry.md`](6-package-manager-and-registry.md) | DOCUMENTED |
| 12 | debugger | `vetra debug`, DAP server, time-travel | part of `vetra` | [`7-debugger-profiler-and-checkpoint-tools.md`](7-debugger-profiler-and-checkpoint-tools.md) | DOCUMENTED; VM monitor IMPLEMENTED (`vmtool debug`) |
| 13 | profiler | `vetra profile` | part of `vetra` | file 7 | DOCUMENTED |
| 14 | checkpoint tools | `vetra checkpoint`, `vetra load_from checkpoint` | part of `vetra` | file 7 | DOCUMENTED |
| 15 | test tools | `vetra test`, `bench`, `fuzz`, `$verify` front | part of `vetra` | [`8-test-benchmark-and-fuzz-tools.md`](8-test-benchmark-and-fuzz-tools.md) | DOCUMENTED; layer runners IMPLEMENTED as shell under `vetra/tests` |
| 16 | formatter, linter, checker | `vetra fmt`, `lint`, `check` | part of `vetra` | [`9-documentation-formatting-and-lint-tools.md`](9-documentation-formatting-and-lint-tools.md) | DOCUMENTED |
| 17 | documentation generator | `vetra doc`, doctests | part of `vetra` | file 9 | DOCUMENTED |
| 18 | translator | `vetra translate` and the foreign-code cache | part of `vetra` | file 9 | DOCUMENTED |
| 19 | REPL | `vetra repl` | part of `vetra`, engine in the bundled runtime | file 2 | DOCUMENTED |
| 20 | bootstrap tools | `vetra bootstrap`, the chain script, gate programs | tools | [`12-bootstrap-and-reproducible-builds.md`](12-bootstrap-and-reproducible-builds.md) | IMPLEMENTED for the bootstrap compiler |
| 21 | shell completions | `vetra completions` output | generated text | file 2 | DOCUMENTED |
| 22 | bundled runtime | a full VRE tree | directory | Section 7 and the VRE set | DOCUMENTED |
| 23 | standard library sources and interfaces | `$std::*` specifications and sources | directory | Section 5 | PLATFORM |
| 24 | samples and templates | `vetra new` templates, example programs | directory | Section 6 | DOCUMENTED (template names), PLATFORM (location) |
| 25 | doc tooling of the repository | layout check, coverage gate, example census | shell and awk | [`13-implementation-status-and-build-plan-modules.md`](13-implementation-status-and-build-plan-modules.md) | IMPLEMENTED |
| 26 | VBF writer and tools | canonical portable module `.vbf`, text form `.vbfs`; `vetra vbf`, `vetrac emit-vbf` | library inside `vetrac`, part of `vetra` | file 3 Section 5.4; file 2 Section 3.5; [`../vbf/1-overview-and-goals.md`](../vbf/1-overview-and-goals.md) | DESIGN |
| 27 | sealing, key and certificate tools | `vetra seal`, `vetra keys`, `vetra vc` (client of the seal agent of the VRE) | part of `vetra` | file 2 Section 3.5; [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) | DESIGN |
| 28 | recoverable-module tools | `vetrac emit-dcvbf`, `vetra dcvbf` | part of `vetra`, retains front-end data (file 3 Section 3.4) | [`../dcvbf/1-overview-and-goals.md`](../dcvbf/1-overview-and-goals.md) | DESIGN |

## 2.1 Single-Executable Rule

The CLI document states that the CLI is "implemented 100% in pure Vetra" and that `vetra --version` has a start-up budget of `<= 3 ms` cold "single static image, no dynamic loader work, no registry access" ([`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 6.8). The VDK therefore ships `vetra` and `vetrac` as static images. The compiler libraries are linked into `vetrac` (and `vetra` embeds the same driver code); there is no JVM-like warm daemon (the makefile document lists "JVM/Gradle daemon" under "not provided").

## 2.2 External Subcommands

`vetra <external>` falls back to an executable named `vetra-<external>` found on `PATH`; built-in names always win and cannot be shadowed (CLI Section 2). A third-party tool may therefore extend the kit without editing it; `vetra install` places such binaries in `<root>/bin` and records them in `<root>/.install.yml`.

---

# 3. Reference Layout of an Installed VDK

The reference layout is the **Unix-style** layout; other platforms map it (Section 8). Directory names other than `bin/`, `cache/`, `registry/`, `config.yml` and `runtimes/` are PLATFORM proposals (**PENDING CONVENTION R6-VDK-01**).

```text
<toolchain-home>/                      (default ~/.vetra; system install /opt/vetra/vdk/<version>)
  bin/
    vetra                              unified driver
    vetrac                             compiler driver
    vetra-<external>...                installed package binaries and external subcommands
    vlink                              linker driver (also reachable as `vetrac link`)      (DOCUMENTED name, compilation engine 9.4)
    vmtool                             image tools of the implemented VM (becomes `vvm` subcommands)
  config.yml                           user configuration layer (CLI Section 6.2)
  runtimes/
    <vre-version>/                     one complete VRE tree (the layout of the VRE set)
    current -> <vre-version>           selected runtime (R6-VRE-08)
  lib/
    std/                               standard library as shipped, in compile-time form
      interfaces/<family>/*.vlib       export metadata and objects for `$import` (the CLI `--emit=lib` form)
      sources/<family>/                sources and specification pointers, for debugging into the library
      vbf/<family>/*.vbf               the standard library as canonical VBF modules, so the VDK can lower it for another OS or CPU    DESIGN (see 4.3)
    targets/<triple>/                  per-target sysroot stubs and runtime objects (CLI `--sysroot` content)
    devices/<target>/                  device back-end data (PTX, HSACO, SPIR-V, TPU-Bin, NEFF, Hexagon)
    plugins/                           host plug-ins for `$build_dependencies` (host triple only)
  include/
    interfaces/                        foreign-binding interface descriptions (Section 5)           PENDING R6-VDK-03
  share/
    templates/                         project templates of `vetra new` (app lib baremetal ml_dl server workspace plugin)
    samples/                           example programs (Section 6)
    docs/                              the platform documentation, the language documents and the generated API documentation
    schemas/                           JSON schemas: registrar.pkg.yml, config.yml, diagnostics JSON Lines, SARIF mapping
    completions/                       output of `vetra completions` for bash zsh fish powershell elvish nushell
    catalog/                           diagnostic catalogue read by `vetra explain` (generated from the code registry)
    rules/                             rule tables of the flowchart and regex rule books as data
  src/                                 optional source archive of the toolchain (Section 6.3)       PENDING R6-VDK-04
  cache/                               default package, IR and `.cache/$translate` stores (VETRA_CACHE_DIR)
  registry/                            index mirror, downloaded `.vpkg` archives, credentials metadata
  legal/                               LICENSE, NOTICE, THIRD_PARTY
  release                              key=value release descriptor (Section 11)
  vdk.yml                              component manifest (Section 11)
  release.sums                         SHA-256 of every immutable file
```

Rules:

1. Everything outside `cache/`, `registry/`, `config.yml` and `.install.yml` is **immutable after installation**: it can be placed on a read-only file system or an image layer.
2. The home is **relocatable**: no absolute path is baked into any file; every path is resolved relative to the home found by the driver (Section 9).
3. `runtimes/` may hold several runtimes side by side; the driver selects one by `--runtime-home`, `VETRA_RUNTIME_HOME` or `current` (VRE set, installation file).
4. Tools never write into `bin/`, `lib/` or `share/` except `vetra install` and `vetra uninstall` into `bin/` and the install record.

---

# 4. Directory-by-Directory Specification

## 4.1 `bin/`

| File | Purpose | Notes |
| :--- | :--- | :--- |
| `vetra` | the umbrella driver: every command of [`2-tool-catalog-and-command-line-reference.md`](2-tool-catalog-and-command-line-reference.md) | static image; also the host of `vetra make`, `pkg`, `debug`, `profile`, `test` |
| `vetrac` | the compiler subset: `build compile emit-ir emit-asm check bootstrap` plus `link print explain` | a separate executable so a build farm needs no package manager |
| `vlink` | the built-in linker driver (compilation engine Section 9.4) | the scaffolding says `vetrac` never calls an external linker; selectable alternatives are PENDING (R6-VDK-08) |
| `vmtool` | the implemented image tool and VM front end | IMPLEMENTED; its subcommands map to `vvm` and `vetra` subcommands in file 2 |
| `vetra-*` | external subcommands and installed package binaries | the install record is `.install.yml` |
| (no new file) | `vetra vbf`, `vetra seal`, `vetra keys`, `vetra vc`, `vetra dcvbf` | **subcommands of `vetra`** under the single-executable rule (Section 2.1); no separate `vbf`, `seal` or `keytool` executable is installed; `vetra seal` and `vetra vc` talk to the seal agent of the VRE (key material never lives in the VDK tree), and the producer-only commands are absent from a runtime-only install ([`../../cli/vetra-seal-keys-and-vbf-cli.md`](../../cli/vetra-seal-keys-and-vbf-cli.md) Section 7) |

## 4.2 `runtimes/`

One VRE tree per version. The VDK needs a runtime because `vetra run`, `vetra test`, `vetra repl` and `vetra debug` of bytecode images execute programs. A VDK build declares the **minimum** runtime it can drive (ISA revision, profile mask) in `vdk.yml` (Section 11).

## 4.3 `lib/std/`

| Directory | Content | Used by |
| :--- | :--- | :--- |
| `interfaces/<family>/` | per module: the export surface (`$export` list, types, signatures) and objects, in the `.vlib` form of the CLI document (metadata plus objects) | `$import: $std::<family>::<module>` resolution at compile time |
| `sources/<family>/` | the Vetra sources of the library and a pointer to its specification in `docs/std` | the debugger (source stepping), `vetra doc`, documentation links |
| `vbf/<family>/` | **DESIGN**: per module, the standard library as a canonical VBF module (`.vbf`, identified by its `core_hash`) in addition to the lowered objects of `interfaces/`; `vetra vbf lower` and cross-compilation (file 10 Section 9) bind imports against them, and the VRE rematerialization of a sealed binary can resolve `$std` imports against the VRE-side copy ([`../vbf/16-libraries-modules-and-linking.md`](../vbf/16-libraries-modules-and-linking.md)) | `vetra vbf lower`, `vetra vbf link`, cross-lowering |

The 13 family directories are exactly those of `docs/std`: `core`, `math`, `ml-dl`, `db`, `file`, `crypto`, `net`, `graphs`, `graphics-flow`, `science`, `systems`, `backend`, `devtools`; the on-disk spelling of `ml-dl` and `graphics-flow` follows the VRE layout. The same 129 modules exist twice in the kit: as compile-time interfaces (here) and as verified run-time images in the bundled runtime (`runtimes/<version>/lib/std`). Their contents must agree; the check is `vetra pkg verify` and the release check of [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md) Section 7. Whether a `.vlib` is one `.vmar` or a bundle with metadata is **PENDING CONVENTION (R6-VDK-05)**, coordinated with R6-VRE-03 and R6-VVM-04.

## 4.4 `lib/targets/` and `lib/devices/`

| Directory | Content | Source of the rule |
| :--- | :--- | :--- |
| `targets/<triple>/` | the minimal target runtime objects and libc stubs the linker needs for that triple | `--sysroot` must contain "target libc/runtime stubs", else `ERR_CLI_SYSROOT_INVALID` (`E9247`) |
| `devices/<target>/` | back-end tables and device runtime stubs for GPU, TPU, Neuron and SoC accelerators | [`../../vetra/targets.md`](../../vetra/targets.md) targets 3 to 8; offload targets never run Stage 0 (`E9301`) |

The bundled sysroots are **not** a complete C library: the CLI documents list "bundled sysroots are not provided" as not provided (cross-compilation rows). A foreign C library is reached by `--sysroot` or a `$translate: true` module. The VDK therefore ships only the runtime objects Vetra itself needs; the rest is the user's sysroot (R6-VDK-18).

## 4.5 `share/`

| Directory | Content |
| :--- | :--- |
| `templates/` | the seven `vetra new --template` skeletons (Section 6.1) |
| `samples/` | the example programs (Section 6.2) |
| `docs/` | the platform set, the language and engine documents, the standard library specifications, and the output of `vetra doc` for the standard library |
| `schemas/` | JSON Schema files for the manifest, `config.yml`, the JSON Lines diagnostic record (`code`, `error_id`, `severity`, `message`, `file`, `line`, `col`, `end_line`, `end_col`, `help`, `fixits`, `related`, `rule`, `package`, `target`), the `--json` summaries of `checkpoint list` and `load_from checkpoint` |
| `completions/` | the scripts `vetra completions <shell> --install` writes |
| `catalog/` | "a built-in catalogue generated from the code registry; the catalogue is versioned with the toolchain so that `explain` output never refers to a retired code" (CLI Section 3.6) |
| `rules/` | the two rule books as generated rule tables (`FLW-*`, `RGX-*`), checked in with a source hash |

## 4.6 `cache/`, `registry/`

See Section 10.

---

# 5. Interfaces, Headers and Foreign Bindings

| Need | What the documents define | Status |
| :--- | :--- | :--- |
| compile against a Vetra library | `.vlib` (`--emit=lib`) carries metadata and objects; `--module-path`, `--extern name=path` select roots | DOCUMENTED |
| compile against a foreign C or C++ library | `$translate: true` modules with `$lang`, `$run: "#include <...>"` and `get` clauses; the translational engine parses headers; `-L`, `-l`, `--sysroot` select native libraries | DOCUMENTED ([`../../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md) Section 3) |
| export a C ABI from Vetra | `--emit=staticlib`, `so`, `dll`, `dylib`, `cdylib` ("shared object with C ABI exports only"); `vetrac print native-static-libs` lists the extra link inputs | DOCUMENTED |
| a generated C header for those exports | **not defined** in any document | **PENDING CONVENTION (R6-VDK-03)** |
| a Python extension | `--emit=wheel` | DOCUMENTED |
| embedding the VM in a host | the hosting library lives in the VRE; its C headers "ship in the VDK, not the VRE" ([`../vre/1-runtime-contents-and-installed-layout.md`](../vre/1-runtime-contents-and-installed-layout.md) Section 4.10) | PLATFORM: header directory `include/interfaces/`, content PENDING (R6-VDK-03) |
| the native table and capability classes a program may call | `CALL_NATIVE` table of the VVM ([`../vvm/8-native-interface-and-system-call-bridge.md`](../vvm/8-native-interface-and-system-call-bridge.md)) | VVM set |
| machine-readable list of language items | `vetra doc --format=json` (stable item ids) and `vetra metadata` (package graph) | DOCUMENTED |

The directory `include/interfaces/` is therefore a *reserved* location: it will hold the embedding headers and any generated export headers once the conventions define them. A tool must not create files there.

---

# 6. Samples, Templates and Source Archives

## 6.1 Project templates

`vetra new <name> --template=<t>` writes a skeleton; the seven templates are defined by the CLI document (Section 3.1):

| Template | Content | Notes |
| :--- | :--- | :--- |
| `app` (default) | `src/main.vtra` and a `$bin` target | |
| `lib` | `src/lib.vtra` and one `$export` block | lock file kept for apps, ignored for libraries (like cargo) |
| `baremetal` | `$profile=$baremetal`, a linker script stub, no `$std::io` dependency | cannot be `run` on a hosted OS (`ERR_CLI_BAREMETAL_NOT_RUNNABLE`, `E9264`) |
| `ml_dl` | `$std::dl` and a `$tensor` skeleton | |
| `server` | `$std::backend` skeleton | |
| `workspace` | root `registrar.pkg.yml` with `$members: []` | |
| `plugin` | a dynamic library exporting an `$ffi` surface | host triple |

The modules document spells the scaffold flags `--lib|--bin` instead (Section 8 there): a **documented conflict**, resolved in favour of `--template` here because the CLI document is the owner of command grammar (see [`2-tool-catalog-and-command-line-reference.md`](2-tool-catalog-and-command-line-reference.md) Section 12).

## 6.2 Samples

The scaffolding defines four showcase programs in `vetra/examples/`: `hello_x86_aarch64.vtra`, `hybrid_ml_dl_pipeline.vtra`, `vmem_checkpoint_resume.vtra`, `async_clone_server.vtra` (none exists yet). The kit ships these under `share/samples/` once built, plus the runnable examples of `docs` through the doctest tool (`vetra doc --test`). The repository already holds smaller program corpora used as tests, for example `vetra/tests/platform/vdk/seed/selfhost` (three Vetra-0 programs the primitive compiler builds) and the end-to-end programs of the interpreter layers; they are test inputs, not shipped samples.

## 6.3 Source archive

A JDK ships `src.zip` so a debugger can step into the platform library. The VDK equivalent is `lib/std/sources/` (Section 4.3); an archive of the *toolchain* sources (compiler, CLI) is optional and **PENDING CONVENTION (R6-VDK-04)**. The debugger finds sources through `--source-map FROM=TO` and `--symbols <dir>` (split debug information) as defined in the debug CLI document.

---

# 7. The Bundled Runtime

| Question | Answer |
| :--- | :--- |
| Which runtime is bundled? | the VRE of the same release train; a full profile (all 13 families) |
| Is the bundled runtime the one `vetra run` uses? | yes, unless `--runtime-home` / `VETRA_RUNTIME_HOME` selects another |
| May a VDK be installed without a runtime? | no: a VDK without a runtime could not run its own tests; a build-only farm may use the *build profile* (compiler, linker, package tools, no `runtimes/`), which cannot `run`, `test`, `repl` or `debug` bytecode images (PLATFORM) |
| Which images does the VDK emit? | `isa_rev <= ISA_REV` of the selected runtime; an older revision on request (VRE installation file, Section 3) |
| Does installing a VDK change an installed VRE? | no; they are independent trees |
| Native binaries | need no runtime; they are compiled by the back ends and run directly (`vetra exec`) |

Compatibility between the two is stated in [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md) Section 3.

---

# 8. Per-Platform Layouts

The ten targets of [`../../vetra/targets.md`](../../vetra/targets.md) are the target matrix; the VDK *host* platforms are those with a Stage-0 or host runtime: `x86_64` (Linux, Windows), `ARM_64` (Linux), `QUALCOMM_SNAPDRAGON` (Oryon host), `INTEL_APPLE_CHIP`, `APPLE_SILICON`. The offload targets (3 to 7) are cross targets only.

| Host | Home (system) | Home (user) | Executables | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Linux | `/opt/vetra/vdk/<version>/` plus `/usr/local/bin` symlinks | `~/.vetra` | `vetra`, `vetrac` | the layout of Section 3 |
| macOS | `/usr/local/vetra/vdk/<version>/` | `~/.vetra` | same | Mach-O images need an ad-hoc code signature on Apple Silicon (compilation engine Section 9.1); 16 KiB page alignment for `APPLE_SILICON` (`E9302`) |
| Windows | `%ProgramFiles%\Vetra\vdk\<version>\` | `%LOCALAPPDATA%\Vetra` | `vetra.exe`, `vetrac.exe` | paths accept `/`; `vetra completions powershell` emits a `Register-ArgumentCompleter` script; console UTF-8 enabled before the first diagnostic |
| BSD | PENDING | PENDING | PENDING | `targets.md` lists no BSD target; the VRE set marks BSD layouts PENDING (R6-VRE-07); the compilation engine mentions ELF emission "for Linux, Android, and BSD" |

---

# 9. Toolchain Home Discovery and Environment

| Source (highest first) | Meaning |
| :--- | :--- |
| `--config key=value` / explicit flag | per invocation |
| `VETRA_HOME` | toolchain root |
| directory of the running `vetra` executable (`../`) | relocatable discovery (PLATFORM) |
| default `~/.vetra` (`%LOCALAPPDATA%\Vetra`) | user install |

Environment variables are defined by the CLI documents and are not redefined here: `VETRA_PROFILE`, `VETRA_TARGET`, `VETRA_THREADS`, `VETRAC_FLAGS`, `VETRA_COLOR`, `NO_COLOR`, `CLICOLOR_FORCE`, `VETRA_CACHE_DIR`, `VETRA_TARGET_DIR`, `VETRA_OFFLINE`, `VETRA_LOG`, `VETRA_REGISTRY_TOKEN`, `VETRA_REGISTRY_TOKEN_<NAME>`, `VETRA_WORKSPACE`, `VETRA_EDITOR`, `PAGER`, `SOURCE_DATE_EPOCH`, `MAKEFLAGS`, plus the run variables `VETRA_CKPT_ENABLE`, `VETRA_CKPT_TTL`, `VETRA_CLONES`, `VETRA_COEXEC`, `VETRA_BACKTRACE`. The runtime selector `VETRA_RUNTIME_HOME` is defined by the VRE set. `vetra env` prints the resolved values (home, cache directory, resolved target and CPU, `$vmem` tier availability, worker-pool size).

---

# 10. Writable State: Cache, Registry, Target Directories

| State | Default location | Override | Content |
| :--- | :--- | :--- | :--- |
| package and IR cache | `$VETRA_HOME/cache` | `VETRA_CACHE_DIR`, `build.target_dir`-independent | downloaded sources, `.virb` IR cache, `.cache/$translate/<hash>/` foreign-code entries |
| registry mirror | `$VETRA_HOME/registry/` | none | sparse index mirror keyed by registry URL hash, `.vpkg` archives, never credentials in clear |
| build outputs | `./target` | `VETRA_TARGET_DIR`, `build.target_dir` | per-profile outputs, `target/doc`, `target/bench/<baseline>/` |
| build database | `<artifact_dir>/.vtramk/` | `__mk_artifact_dir__` | `graph.vdag`, `journal.vjrn`, `cas/`, `cas.index` |
| user configuration | `$VETRA_HOME/config.yml` | | lowest-but-one configuration layer |
| project configuration | `<workspace>/.vetra/config.yml` | | committed per project |
| install record | `<root>/.install.yml` | | binaries placed by `vetra install` |
| checkpoint zone | host-provisioned (`$boot_hot_ckpt_zone`) | `--ckpt-quota` | encrypted checkpoint slots, not under the toolchain home |
| lock file for concurrent commands | `target/.vetra-lock` | | advisory lock (`flock` / `LockFileEx`) |

`vetra clean` removes build outputs (and with `--cache` the translation and IR cache); it never touches `pkg.lock`, vendored sources or checkpoints. `vetra pkg cache <info|clean|gc>` manages the package cache with `--max-age` and `--max-size` (default `cache.max_size` is `10GiB`).

---

# 11. The Release Descriptor and Component Manifest

**PLATFORM (R6-VDK-01)**: the VRE set defines `release`, `runtime.yml` and `release.sums` for a runtime ([`../vre/1-runtime-contents-and-installed-layout.md`](../vre/1-runtime-contents-and-installed-layout.md) Section 7); the VDK mirrors them.

| File | Content |
| :--- | :--- |
| `release` | `key=value` lines: `VDK_VERSION`, `RELEASE_DATE` (a fixed value taken from `SOURCE_DATE_EPOCH`), `HOST_TRIPLE`, `ISA_REV_MIN`, `ISA_REV_MAX` (the range the code generator emits), `PROFILE_MASK_EMIT`, `RUNTIME_MIN`, `RUNTIME_BUNDLED`, `EDITION_MIN`, `EDITION_MAX`, `LANG_LEVEL_MAX` (bootstrap track only), `BOOTSTRAP_STAGE`, `VETRAC_SHA256` |
| `vdk.yml` | components with versions, content hashes and the targets whose back ends are installed (`x86_64`, `aarch64`, device back ends), the registries preconfigured, the bundled runtimes |
| `release.sums` | SHA-256 of every immutable file; checked by `vetra pkg verify` for the toolchain tree (PLATFORM) |

`vetra version --verbose` prints "commit, build date, LLVM-free backend id, enabled bootstrap stage, host triple and ISA features" (CLI Section 3.6); `vetra --version` prints `vetra <semver> (<git-sha> <date>) <host-triple>`. Both must agree with `release`.

---

# 12. Integrity of an Installed Tree

| Check | Mechanism |
| :--- | :--- |
| files unchanged | `release.sums` (SHA-256) |
| toolchain reproducible | the toolchain is built by the bootstrap chain and `sha256(stage2) == sha256(stage3)` is part of the release gate ([`12-bootstrap-and-reproducible-builds.md`](12-bootstrap-and-reproducible-builds.md)) |
| attestation | the seal written by `vetra bootstrap --attest` (`ERR_BOOT_016`) accompanies the release |
| bundled runtime | `vre-verify` of the VRE set on `runtimes/<version>/` |
| interfaces equal run-time images | per-module content hashes in `vdk.yml` against the runtime `runtime.yml` |
| user cache | content-addressed with ECC and CRC32C per page (`__mk_ecc__`), a failed entry is evicted and rebuilt (`ERR_MK_007`) |

A tampered `bin/vetrac` is detected only if the user verifies; the driver does not verify itself at start-up (the budget of `vetra --version` is 3 ms). Signing of the toolchain release is **PENDING CONVENTION (R6-VDK-14)**.

---

# 13. Implemented Versus Design

| Area | State | Evidence |
| :--- | :--- | :--- |
| `vetra` and `vetrac` binaries | DESIGN: `vetra/cli/` and `vetra/compiler/` do not exist | the tree under `vetra/` holds `bootstrap`, `platform/vvm/interpreter`, `tests` |
| compiler for the first language levels | IMPLEMENTED as `bootstrap_compiler` | `vetra/platform/vdk/compiler/parts` (levels 0, 1a, 1b; level 1c parts present) |
| primitive compiler (x86-64 Linux) | IMPLEMENTED | `vetra/platform/vdk/seed` |
| bytecode generator for level 0 | IMPLEMENTED | `vetra/platform/vvm/interpreter/bytecode_compiler.vtra` |
| assembler, disassembler, image tools | IMPLEMENTED | `tools/assemble.sh`, `vmtool` |
| VM monitor with reverse execution | IMPLEMENTED | `vmtool debug` |
| installed layout, release descriptor | PLATFORM | this file |
| root build file `vetra/build.vtramk` | present, empty | 0 bytes |
| standard library, CLI, engines of the scaffolding | not started | build plan, file 13 |

The deliberate summary: **the VDK today is a bootstrap toolchain plus an image toolset**, and this file describes the kit the documents specify around it.

---

# 14. Pending Conventions

| Id | Subject |
| :--- | :--- |
| R6-VDK-01 | the VDK directory layout, `release`, `vdk.yml`, `release.sums` |
| R6-VDK-03 | header and interface directory content: embedding headers and generated export headers |
| R6-VDK-04 | optional toolchain source archive |
| R6-VDK-05 | `.vlib` container: metadata plus objects (CLI) versus set of `.vmar` (VRE) |
| R6-VDK-08 | linker selection and the position of `vlink` |
| R6-VDK-14 | signing of toolchain releases (code sealing, keys and certificates are owned by `R7-SEAL-*` and `R10-DCV-*`; the installed-layout additions of this file, `lib/std/vbf/` and the tool rows, cite them and add no `R6-VDK` id) |
| R6-VDK-18 | sysroot policy for cross-compilation |

The full list of the set is in [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md) Section 9.

---

# 15. Cross-Links

[`../0-index.md`](../0-index.md) · [`../1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md) · [`../vre/1-runtime-contents-and-installed-layout.md`](../vre/1-runtime-contents-and-installed-layout.md) · [`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) · [`2-tool-catalog-and-command-line-reference.md`](2-tool-catalog-and-command-line-reference.md) · [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) · [`../../vetra/vetra-codebase-scaffolding.md`](../../vetra/vetra-codebase-scaffolding.md) · [`../../vetra/targets.md`](../../vetra/targets.md)
