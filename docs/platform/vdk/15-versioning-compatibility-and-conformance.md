# VDK: VERSIONING, COMPATIBILITY WITH VVM AND VRE, CONFORMANCE & THE CONSOLIDATED PENDING LIST

- **NOTE**: This file defines what is versioned in the VDK, how versions relate to the VVM and the VRE, which compatibility promises each artifact kind carries, how the VDK itself is conformance-tested (the compiler, the tools and the kit as a whole), what a VDK release consists of, and how deprecation works. It closes the VDK set with the **consolidated list of `PENDING CONVENTION (R6-VDK-nn)` ids**, a summary of the source conflicts found while writing the set, and the amendment this set requires to the planned file list of `0-index.md`.
- **NOTE (ownership)**: the VVM-side rules are [`../vvm/14-versioning-and-compatibility.md`](../vvm/14-versioning-and-compatibility.md) (image revisions, profiles, compatibility rules, deprecation stages), the VRE-side rules are [`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) Sections 5, 6, 10 and 11. This file adds the VDK dimension and **does not contradict** either; where a number or policy is undefined it is marked PENDING with an id.
- **NOTE (status marks)**: **IMPLEMENTED**, **DOCUMENTED**, **PLATFORM** (defined by this set), **PENDING CONVENTION (R6-VDK-nn)**.
- **NOTE (JDK mapping)**: [`14-jdk-comparison.md`](14-jdk-comparison.md) Section 11.

## Table of Contents

1. [What Is Versioned](#1-what-is-versioned)
2. [Version Identifiers and Their Format](#2-version-identifiers-and-their-format)
3. [Compatibility With the VVM and the VRE](#3-compatibility-with-the-vvm-and-the-vre)
4. [Source Compatibility: Editions and Language Levels](#4-source-compatibility-editions-and-language-levels)
5. [Artifact and Data Compatibility](#5-artifact-and-data-compatibility)
6. [Conformance and Testing of the VDK](#6-conformance-and-testing-of-the-vdk)
7. [Release Process and Release Checks](#7-release-process-and-release-checks)
8. [Deprecation and Removal](#8-deprecation-and-removal)
9. [Consolidated Pending Conventions](#9-consolidated-pending-conventions)
10. [Source Conflicts Found While Writing the Set](#10-source-conflicts-found-while-writing-the-set)
11. [Amendment to the Planned File List](#11-amendment-to-the-planned-file-list)
12. [Cross-Links](#12-cross-links)

---

# 1. What Is Versioned

| # | Item | Where it is written | Defined by | Status |
| :-: | :--- | :--- | :--- | :-: |
| 1 | VDK product version | `release` file, `vetra --version`, `vetra version --json` | this set | PLATFORM |
| 2 | compiler (`vetrac`) build id | `vetra version --verbose`, `$mk_toolchain` `$vetrac_version` constraint, cache keys (`toolchain_id`) | CLI documents | DOCUMENTED |
| 3 | language edition | manifest `$edition` (a year string), `$min_vetra` | modules document | DOCUMENTED |
| 4 | bootstrap language level | pragma `$lang: N;`, `--lang N`, `LV_MAX` | bootstrap ladder | IMPLEMENTED |
| 5 | emitted image revision and profile | `isa_rev`, `profile_mask` in the `.vmar` header | VVM set | IMPLEMENTED |
| 6 | emitted native container versions | ELF, PE, Mach-O fields; device containers | compilation engine | DOCUMENTED |
| 7 | lock-file format | `$lock_version`, `$resolver: "mvs-1"` | modules document | DOCUMENTED |
| 8 | binary VIR | `virb_version` | compilation engine | DOCUMENTED |
| 9 | build database | journal and DAG formats | makefile document | DOCUMENTED |
| 10 | registry index and API | `/index/config.json` `"schema": 1`, `/api/v1/` | modules document | DOCUMENTED |
| 11 | diagnostics schema | JSON Lines keys, SARIF mapping, `--format-version` of `vetra metadata` | CLI documents | DOCUMENTED |
| 12 | checkpoint formats | `format_version` of the sealed header and the `.vckpt` bundle | debug CLI document | DOCUMENTED |
| 13 | config schemas | JSON Schemas in `share/schemas` | this set | PLATFORM |
| 14 | standard library | the toolchain version, selected by `$edition` and `$min_vetra`; never in `pkg.lock` | modules document Section 4.4 | DOCUMENTED |
| 15 | rule books | `"rules": "FLW-1"` in flowchart IR output; regex rule book version | rule books | DOCUMENTED |
| 16 | the target registry | `BootstrapTarget` ids `0x0001`..`0x000A` | `targets.md` | DOCUMENTED |

---

# 2. Version Identifiers and Their Format

## 2.1 Product version

The VDK uses the same string form as the CLI documents: `vetra <semver> (<git-sha> <date>) <host-triple>` on `vetra --version` and `vetrac --version`, and the VRE and VVM mirror it (`vre <semver> (<build-id>) <host-triple>`, `vvm <semver> (<git-sha> <date>) <host-triple>`). The release `date` is fixed at release time (taken from `SOURCE_DATE_EPOCH`), never the wall clock of a later rebuild.

| Component | Format |
| :--- | :--- |
| `VDK_VERSION` | SemVer 2.0.0 `MAJOR.MINOR.PATCH[-pre][+build]` (proposal; SemVer is the package manager's scheme) |
| `ISA_REV_MIN`, `ISA_REV_MAX` | integers: the revisions the bytecode generator can emit (today `1` and `1`) |
| `EDITION_MIN`, `EDITION_MAX` | year strings the compiler accepts (today `"2026"` in the CLI examples) |
| `RUNTIME_MIN`, `RUNTIME_BUNDLED` | VRE versions |
| `HOST_TRIPLE` | one of the canonical triples |
| `VETRAC_SHA256` | digest of the compiler binary, for DDC and attestation |

## 2.2 Bump rules (PLATFORM proposal, **PENDING CONVENTION R6-VDK-11**)

| Change | Bump |
| :--- | :--- |
| an edition is removed from the accepted window; a command, flag or output format is removed or changes meaning; the lock-file major format changes; a documented exit status changes | major |
| a new command or flag; a new target, emit kind or container; a new edition added to the window; a new diagnostic code; a new rule; a new `isa_rev` or profile that the generator can emit | minor |
| a bug fix; an optimizer improvement with identical semantics; performance work; documentation | patch |

A change of emitted bytes for the same inputs is **not** a break by itself (the byte-reproducibility contract holds *per toolchain version*), but it is announced because it changes cache keys and release hashes.

## 2.3 The platform version

A **platform version** names a tested triple (VVM, VRE, VDK versions). Its scheme, the support window and the conformance terms are **PENDING CONVENTION R6-VVM-05**; the VDK adds only the requirement that the VDK's `release` file carries the triple it was tested with.

---

# 3. Compatibility With the VVM and the VRE

| Pairing | Rule |
| :--- | :--- |
| VDK and its bundled VRE | the VDK produces images with `isa_rev <= ISA_REV` of the bundled runtime and uses only profile bits the runtime implements; the bundled runtime is the one `vetra run`, `test`, `repl` and `debug` of bytecode use |
| VDK and a different VRE | allowed with `--runtime-home` or `VETRA_RUNTIME_HOME`; the VDK refuses a runtime older than `RUNTIME_MIN` (ISA revision, profile mask); newer runtimes are accepted if their `ISA_REV` is at least that of the images produced |
| new VDK, old runtime on the deployment machine | the generator may emit an older `isa_rev` on request; an image refused by the target VVM is rejected cleanly at load (the VVM header check); cross-version deployment is a feature, not an accident |
| old VDK, new runtime | images keep running (a VVM runs every valid image of revisions `1..N` that its built profiles cover) |
| source compiled by a newer VDK | an edition older than the toolchain minimum is `ERR_PKG_019`; `$min_vetra` states the oldest toolchain that may build a package |
| native binaries | independent of any runtime; they depend on the host OS and ABI only |
| the `vmtool` and `vvm` tools | the tool subcommands (`verify`, `dis`, `canon`, `rehash`) refuse an unknown revision with the same rule as the loader |
| debugger and profiler front ends | attach to the VVM through the agent interface; the VDK declares the agent interface revision it needs (R6-VVM-10 defines the event set) |
| device add-ons | per device target; the VDK back end version and the VRE device add-on version must agree on the container format (PTX, HSACO, SPIR-V, TPU-Bin, NEFF) |

Release alignment (VVM set Section 10): "a VDK release must not emit an `isa_rev` or profile that the VVM of its paired VRE does not implement; a VRE release must not ship a VVM older than the libraries require."

## 3.1 Compatibility of the standard library

`$std::*` is part of the toolchain, not of the dependency graph. The compile-time interfaces in the VDK (`lib/std/interfaces`) and the run-time images in the VRE (`lib/std`) must be **the same release**: per-module content hashes in `vdk.yml` are compared with `runtime.yml` (file 1, Section 12). An interface newer than the runtime library is a deployment error detected at load (`ERR_MOD_001` for a missing module or a descriptor disagreement refused before execution, per the image document).

---

# 4. Source Compatibility: Editions and Language Levels

| Mechanism | Rule |
| :--- | :--- |
| edition | a year string in `$edition` selecting the keyword set, lint defaults and `std` ABI; items documented in the standard library are stable within an edition; `$unstable` items need `$experimental: [...]` in `$profiles` (no nightly toolchain) |
| `$min_vetra` | SemVer requirement of the oldest toolchain that may build the package |
| language levels (bootstrap track) | a level is a syntactic superset of the level below; level 0 never changes; deliberate differences are the `chg.*` list of the ladder; one level per compilation |
| mapping between the two | **PENDING CONVENTION R6-VDK-19** |
| deprecated spellings | `E0811` for `ret`, `yld`, `yield`, `$return:`; `vetra fmt` and `vetra check --fix` rewrite them |
| experimental features | `$experimental` entries in `$profiles` |
| the seed dialect | `Vetra-0` is a strict subset of Language-1: every Vetra-0 program is a valid Language-1 program with identical meaning (except the six seed intrinsics, provided by `$std::sys` wrappers) |

---

# 5. Artifact and Data Compatibility

| Artifact | Promise |
| :--- | :--- |
| `.vmar` | image-level compatibility as in the VVM set; deterministic bytes for equal inputs |
| `.vobj`, `.virb` | internal; a reader rejects a newer major (`ERR_COMP_CACHE_CORRUPT` for `virb`); caches are keyed by compiler version and never affect output |
| `pkg.lock` | a toolchain refuses a newer `$lock_version` (`ERR_PKG_027`) and migrates older ones in memory, writing only on `update` |
| build database | a changed Phase-0 value or toolchain id invalidates dependents; generations kept by `--keep-state` (default 3) |
| diagnostics JSON | keys always emitted in the documented order; a summary record always last; new keys are additive |
| `vetra metadata` | versioned by `--format-version` (today `1`) |
| `.vttd`, `.vckpt`, checkpoint slots | `format_version` in the sealed header; an unsupported version is `ERR_CLI_CKPT_HEADER_INVALID` (`E9250`); a `.vttd` recorded on an incompatible ISA is `ERR_CLI_TTD_TRACE_INVALID` (`E9256`) |
| registry API | the `schema` field of `config.json`; the index record format is append-only except `yanked` |
| config files | key-wise merge; unknown key in a project file is a warning, via `--config` an error |
| generated tables and parts | regenerated from their sources; drift is caught by `--check` |

---

# 6. Conformance and Testing of the VDK

## 6.1 What conformance means for a toolchain

The VVM set defines conformance levels C0 to C5 for a VM; the VDK needs the analogue for **a conforming toolchain**. Documents define no such level, so the following is a **PLATFORM proposal, PENDING CONVENTION R6-VDK-12** (certification suite name and terms included):

| Level | Name | Requirement | Evidence in the repository today |
| :-: | :--- | :--- | :--- |
| D0 | seed toolchain | a Vetra-0 compiler that is byte-compatible with the primitive compiler, a gate program set, and a verified chain | IMPLEMENTED: `tests/platform/vdk/seed`, `tests/platform/vdk/compiler/{differential,chain,gate}` |
| D1 | levelled compiler | D0 plus language levels selectable by `--lang`/`$lang`, with the corpus of each level and the unchanged-level-0 guarantee | IMPLEMENTED for levels 1a, 1b, 1c: `ladder_levels` and related layers |
| D2 | image toolset | assembler, disassembler, `canon`, `rehash`, `verify`, bytecode generator for a given profile, deterministic images | IMPLEMENTED for the integer profile: `tests/platform/vvm/interpreter` layers |
| D3 | full-language native compiler | the full front end, VIR, optimizer and at least one native back end, reproducible, with the sanitizer of the diagnostics registry | PLAN |
| D4 | package and build tools | `vetra build/make/pkg` with lock, cache, hermetic mode | PLAN |
| D5 | observation tools | debugger, profiler, checkpoint tools | PLAN |
| D6 | test and doc tools | `vetra test/bench/fuzz/doc/fmt/lint/check` | PLAN |
| D7 | self-hosting | `sha256(stage2) == sha256(stage3)` on two architectures plus DDC | PLAN (the chain covers the bootstrap compiler only) |

A toolchain claims a level only with the evidence of all lower levels. The repository today meets D0, D1 and D2 on x86-64 Linux.

## 6.2 Test layers that exist

| Suite | Layers | Used as |
| :--- | :--- | :--- |
| `tests/platform/vdk/seed` | `base lex symtab bytes parse codegen disasm end_to_end arith diag limits fuzz determinism selfhost` (+ `scale`) | D0 evidence |
| `tests/platform/vdk/compiler` | `lexical frontend core backend driver gate chain differential`, ladder layers, aggregate layers, `tools` | D0 and D1 evidence |
| `tests/platform/vvm/interpreter` | `tables machine arithmetic verifier container fuzz determinism differential random_programs bytecode_compiler debugger selfcheck` | D2 evidence |
| `tests/tools` | doc and layout tooling with self-tests | the repository rules |

All runners are POSIX `sh`; each builds the primitive compiler into a private temporary directory, runs layers, prints one summary line, and exits `0` only if every layer passed and at least one ran. Independent oracles: the primitive compiler's byte output, GNU `as` and `objdump` decoding of every template row, `bc`, `sha256sum`, awk implementations of arithmetic, an independent awk image writer (the `container` layer requires byte equality with the Vetra writer). Every suite has a `selfcheck`-style proof that a deliberately wrong expectation fails.

## 6.3 Test layers planned

From the compilation engine Section 21 and plan 4 (16 layers): golden tests per phase; VIR round trip; verifier fuzz with a rule-coverage matrix; per-pass golden, idempotence and interpreter-differential tests; encoder differential against GNU `as` and `objdump`; end-to-end runs; ELF validators (`readelf`, `objdump`, an own checker); determinism matrix (directory, umask, environment, `setarch -R`, arena size); the reproducible-build hash gate; gate-contract checks (non-blocking gates); ABI corpus against the host C compiler (generated at test time only); memory-model litmus tests; property tests (optimizer idempotence, `parse(print(ast)) == ast`); fuzz targets for lexer, parser, `.vir`, `.virb`, object readers, linker; constant-time audit; self-compile benchmark with the baseline gate; the bootstrap and DDC per release candidate.

## 6.4 Doc-drift gates

`check_layout.sh`, `cover.sh`, `doc_examples.sh` (census), `stamp_check.sh`, the generators' `--check` modes and `lint_names.sh` detect drift between documents, tables, generated parts and the tree ([`13-implementation-status-and-build-plan-modules.md`](13-implementation-status-and-build-plan-modules.md) Section 12).

---

# 7. Release Process and Release Checks

## 7.1 Release inputs

| Input | Rule |
| :--- | :--- |
| source | a clean checkout of the release branch; the repository flow is `dev` to `main` to `v0.0.0` in that order only; CI and tests run on `main`, releases are cut from `v0.0.0`; merging into the release branch publishes nothing by itself |
| version | bumped in the version file on `dev` before the merge chain (the primitive compiler uses `VERSION`); a tag `primitive-v<version>` on a release-branch commit or a manual release workflow run triggers the release |
| toolchain | built by the previous verified `vetrac` or by the bootstrap chain from source; no seed binary is committed |

## 7.2 Release checks (all must pass)

| # | Check | Detail |
| :-: | :--- | :--- |
| 1 | conformance | the evidence of the claimed level (Section 6.1) |
| 2 | reproducibility | the chain: first, second, third generation byte identical (`build_chain.sh` exit `0`); for the full compiler `vetra bootstrap --verify-sha256 --cross-arch=x86_64,aarch64` (exit `7` on mismatch) |
| 3 | DDC | the shipped compiler equals `X2` of the DDC procedure (compilation engine Section 11.4); the seal covers `cA`, `X1`, `X2` and the cross-architecture comparison (`ERR_BOOT_016` if missing) |
| 4 | determinism | two clean builds identical; cold and warm cache identical; `-j1` and `-jN` identical; different host paths with `--remap-path-prefix` identical |
| 5 | interfaces versus runtime | per-module hashes of `lib/std/interfaces` equal those of the bundled runtime's images |
| 6 | docs | the generated `catalog` equals the registry; the CLI flag tables covered by table-driven tests; the doc-example census green |
| 7 | naming and layout | `lint_names.sh`, `check_layout.sh` clean |
| 8 | license and SBOM | `legal/` complete; SBOM generated |
| 9 | signing | PENDING (R6-VDK-14) |
| 10 | attestation | a build-provenance attestation accompanies the artifacts |

## 7.3 Release artifacts

| Artifact | Content |
| :--- | :--- |
| VDK archive per host triple | the tree of file 1 (deterministic: sorted entries, mtime 0, fixed compression), including the bundled runtime |
| build-only profile archive | compiler, linker, package tools, no runtime (PLATFORM) |
| `SHA256SUMS`, attestation | digests and provenance |
| device add-ons | per device target |
| sources | `lib/std/sources`, optional toolchain sources |
| the VDK documentation | `share/docs` |

The primitive compiler's release, which exists as a workflow in the repository's design, carries a tarball (static binary, README, interface document, license), the bare binary, `SHA256SUMS` and a build-provenance attestation. Installation and upgrade of the kit follow the VRE installation file by analogy (archive install, package-manager install, side-by-side versions); a VDK-specific installation file is not written: the layout and descriptors are in [`1-contents-and-installed-layout.md`](1-contents-and-installed-layout.md).

## 7.4 Support policy

Release channels (`stable`, `lts`, `preview`) and the length of the support window are **PENDING** with R6-VRE-16 and R6-VDK-11; a preview toolchain may emit an `isa_rev` that stable runtimes reject.

---

# 8. Deprecation and Removal

| Stage | Meaning for the VDK |
| :--- | :--- |
| deprecated | still accepted; `vetra check` and `vetra lint` warn; documented with a replacement; `vetra fmt` or `--fix` rewrites where the rewrite is machine-applicable |
| frozen | accepted, no further changes |
| removed | no longer accepted: a flag, command, edition or emitted revision; announced at least one minor release ahead (policy proposal, same as the VVM's R6-VVM-05) |

Special cases: a registry code is never reused (`vetra explain` never refers to a retired code; the catalogue is versioned with the toolchain); `ERR_MK_009`..`ERR_MK_016` and the reserved `ERR_BOOT` numbers are reserved forever; the deprecated target aliases `AWS_TRANIUM` and `AWS_INFERIUM` are accepted with `WARN_CLI_014`; `--diag-format` is a deprecated alias of `--error-format`; `--lto=fat` is an alias of `full`.

---

# 9. Consolidated Pending Conventions

Twenty-one ids, `R6-VDK-01` to `R6-VDK-21`. Each is a convention that does not exist in `docs/conventions` or the CLI documents and that this set uses or proposes. Ids raised by other sets keep their own series (`R6-VVM-nn`, `R6-VRE-nn`); the documents' own ids (`R2-..`, `R3-..`) are cited where inherited.

| Id | Subject | Raised in | Proposal summary |
| :--- | :--- | :--- | :--- |
| R6-VDK-01 | VDK directory layout, `release`, `vdk.yml`, `release.sums` | 1, 5 | the layout of file 1 Section 3 and the descriptors of Section 11 |
| R6-VDK-02 | toolchain-side runtime manager `vetra runtime {install,list,use,remove,verify}` | 1, 2 | joint with R6-VRE-08 |
| R6-VDK-03 | headers and interfaces: embedding headers, generated C headers for `cdylib` and `staticlib` exports | 1, 4 | content of `include/interfaces/` |
| R6-VDK-04 | optional toolchain source archive | 1, 14 | `src/` of the kit |
| R6-VDK-05 | `.vlib` container: metadata plus objects (CLI) versus a set of `.vmar` with export table (VRE) | 1, 4 | joint with R6-VRE-03 and R6-VVM-04 |
| R6-VDK-06 | `--emit=vmar` and a VM target in the compiler driver | 2, 3, 10 | an emit kind and target selector for the bytecode generator |
| R6-VDK-07 | assembler and image tools as `vetra` subcommands | 2, 4 | names and mapping from `vmtool` |
| R6-VDK-08 | linker selection: built-in `vlink` versus external linkers; reproducibility scope | 1, 4, 10 | built-in only on the release path |
| R6-VDK-09 | profile names: `$dev`, `$release`, `$bootstrap`, `$baremetal` versus `dev`, `release`, `realtime`, `size_opt` | 2, 5 | one set with the union and aliases |
| R6-VDK-10 | exit-status unification for audit advisories and registry failures (`1`/`8` versus `3`) | 2, 6 | one table in the CLI document |
| R6-VDK-11 | VDK versioning, bump rules, release train, support window, readiness reporting | 13, 15 | Section 2.2 |
| R6-VDK-12 | conformance levels and certification suite of the VDK; solver packaging for `$verify`; `vetra verify`, `vetra audit` commands | 8, 15 | Section 6.1 |
| R6-VDK-13 | language server command, feature set and editor integration beyond diagnostics and DAP | 9, 11 | a `vetra lsp` over the query graph |
| R6-VDK-14 | signing of toolchain releases and images | 1, 4, 11 | with R6-VVM-06 |
| R6-VDK-15 | one debug and profile front end for native binaries and VVM images | 2, 7, 11 | an adapter onto the agent interface (R6-VVM-10) |
| R6-VDK-16 | packaging beyond one module: bundle, application image, trimmed runtime (`jar`, `jlink`, `jpackage` class) | 3, 4, 6, 11 | with R6-VVM-04 and the VRE `vre-trim` proposal |
| R6-VDK-17 | one formatter specification; layout of shipped generated API documentation | 9 | |
| R6-VDK-18 | sysroot policy for cross-compilation | 1, 10 | user-supplied sysroots; bundled stubs only for Vetra's own runtime objects |
| R6-VDK-19 | mapping of bootstrap language levels to editions | 3, 6, 12 | a table in the ladder document |
| R6-VDK-20 | engine selector for `vetra run`: VM image versus native | 2, 11 | joint with R6-VVM-01 |
| R6-VDK-21 | deterministic emission of DCVBF recovery sections (`rec_id`, recovery key, nonces under `--deterministic`) and the VBF `core_hash` as an attestation input | 12 | the recovery sections are random as specified by the DCVBF set; a derivation from the build inputs would make them reproducible; until then the gate compares `plain_core_hash` |

**Ids of the platform sets that the VDK files cite instead of duplicating** (no new `R6-VDK` id is raised for them): the VBF tools, writer position, standard library as VBF, RISC-V lowering and CLI names are `R8-VBF-03`, `R8-VBF-05`, `R8-VBF-23`, `R8-VBF-26` ([`../vbf/23-implementation-status-and-pending-conventions.md`](../vbf/23-implementation-status-and-pending-conventions.md) Section 3); the seal, key and certificate tools, deterministic sealing, `.vmar` `SIG` and error enum are `R7-SEAL-02`, `R7-SEAL-04`, `R7-SEAL-05`, `R7-SEAL-17`, `R7-SEAL-18` ([`../seal/10-conformance-failure-modes-and-pending.md`](../seal/10-conformance-failure-modes-and-pending.md) Section 6); the retained front-end data, formatter identity `fmt_ident` for `vetra fmt` (file 9 Section 3), file extensions and the `vc` and `dcvbf` commands are `R10-DCV-01`, `R10-DCV-02`, `R10-DCV-03`, `R10-DCV-06`, `R10-DCV-07`, `R10-DCV-13` ([`../dcvbf/19-status-licensing-and-pending-conventions.md`](../dcvbf/19-status-licensing-and-pending-conventions.md) Section 2); the CLI integration side is `R9-CLI-13` to `R9-CLI-17` ([`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 9.3).

Inherited pending ids used in this set: `R2-A3-01`..`R2-A3-07` (makefile DSL proposals), `R2-A3-21`..`R2-A3-23` (manifest keys, registry and `pkg` subcommands, std layers), `R2-B4-01`, `R2-B4-15`, `R2-B4-17`, `R2-B4-18`, `R2-B4-20` (testing and compilation engine proposals), `R2-DBG-15`, `R2-I2-01`, `R2-I2-02` (seed dialect), `R2-A4-06` (`target_vendor`), `R6-VVM-01`, `-04`, `-05`, `-06`, `-09`, `-10`, `-11`, `R6-VRE-03`, `-07`, `-08`, `-16`.

---

# 10. Source Conflicts Found While Writing the Set

The platform set never edits an existing document; every disagreement found is listed here and, where it affects a command, in the file that owns the topic.

| # | Conflict | Sources | Where treated |
| :-: | :--- | :--- | :--- |
| 1 | `--emit` and `--target` have no VVM bytecode value; the plan's `--engine=vm` is undefined | makefile doc 3.3.1; VVM set | file 2 Section 12 (C-1, C-2); R6-VDK-06, -20 |
| 2 | profile names differ between the CLI documents and the build-profiles document | CLI; directives | file 5 Section 2.2; R6-VDK-09 |
| 3 | `vetra new` scaffold flags: `--template` versus `--lib\|--bin` | CLI; modules | file 6 Section 15 |
| 4 | exit status of `pkg audit` advisories and registry failures: `1`, `8` versus `3` | CLI; modules | file 6 Section 15; R6-VDK-10 |
| 5 | `.vlib` is metadata plus objects (CLI) versus a set of `.vmar` (VRE) | CLI makefile doc; VRE set | file 4 Section 6.2; R6-VDK-05 |
| 6 | linker: built-in `vlink`, scaffolding says no external linker; conventions select `ld.lld`, `link.exe`, `ld64.lld` | scaffolding 4.4; directives 4.2; compilation engine 9.4 | file 4 Section 7; R6-VDK-08 |
| 7 | the bootstrap documents describe a chain over the final compiler; the implemented chain is over the bootstrap compiler | bootstrap doc; `build_chain.sh` | file 12 Section 9 |
| 8 | language level 1c is called "later" or "not started" by the bootstrap README and `language_ladder.md` while sources, tests, plan 7 and `rungs.table` show it implemented | `vetra/platform/vdk` | file 12 Section 14 (C-11) |
| 9 | `--target` value lists differ (CLI short names, `targets.md` ids and triples, directives' five triples); `riscv64`, `vetra-mpu-v1`, `aarch64-pc-windows-msvc` have no row in `targets.md` | CLI; targets.md; scaffolding | file 10 Section 13 |
| 10 | `vetra audit ct`, `vetra verify --check-cert`, `vetra debug --interpreter=mi3`, `vetra inspect` are named by engine or bootstrap documents and absent from the CLI documents | engines; bootstrap doc | files 7, 8 |
| 11 | tier-up thresholds differ between the interpreter and compiler documents | engines | VVM set (conflict table) |
| 12 | the profiler sampling rate: 997 Hz in the debug engine, 99 Hz in `vetra profile` | VVM debugging file | file 7 Section 11.1 |
| 13 | `vetra debug --ckpt` and `--core-on-abort` appear only in Section 2.5 of the debug CLI document, not in the synopsis | debug CLI doc | file 2 Section 12 (C-7) |
| 14 | `ERR_BOOT` budget numbers: the seed's design budget of about 2,000 instructions versus the implemented source size | bootstrap doc; primitive README | file 12 Section 10 |
| 15 | the bootstrap document lists `rehost_compiler.vtra` and `primitive_aarch64.s` as parts of the tree; they do not exist | scaffolding; `vetra/platform/vdk` | file 12 Section 14 |
| 16 | the root `vetra/build.vtramk` and an empty file named `*.dis` exist as zero-byte placeholders | `vetra/` | file 13 Section 1 |

---

# 11. Amendment to the Planned File List

The VDK file list of `0-index.md` Section 4.4 is provisional ("authoritative VDK file names are whatever exists in the folder"). The layout change of the owner moved the VDK set into `docs/platform/vdk/` with numbered file names without a set prefix. **The index is not edited by this set**; the amendment it needs is below.

| Provisional name (index Section 4.4) | Authoritative file in `docs/platform/vdk/` |
| :--- | :--- |
| `4-vdk-contents-and-installed-layout.md` | `1-contents-and-installed-layout.md` |
| `4-vdk-command-line-reference.md` | `2-tool-catalog-and-command-line-reference.md` |
| `4-vdk-compiler-pipeline-and-bytecode-generation.md` | `3-compiler-pipeline-and-bytecode-generation.md` |
| `4-vdk-assembler-disassembler-and-image-tools.md` | `4-assembler-linker-and-image-tools.md` |
| `4-vdk-package-manager-and-build-system.md` | split into `5-build-system-and-vtramk-makefiles.md` and `6-package-manager-and-registry.md` |
| `4-vdk-debugger-and-profiler-frontends.md` | `7-debugger-profiler-and-checkpoint-tools.md` |
| `4-vdk-test-benchmark-and-fuzz-tools.md` | `8-test-benchmark-and-fuzz-tools.md` |
| (not planned) | `9-documentation-formatting-and-lint-tools.md` (also covers code generation, templates and the rule books as tooling) |
| (not planned) | `10-cross-compilation-and-target-matrices.md` |
| (not planned) | `11-development-workflow-and-editor-integration.md` |
| (not planned) | `12-bootstrap-and-reproducible-builds.md` |
| (not planned) | `13-implementation-status-and-build-plan-modules.md` |
| (not planned) | `14-jdk-comparison.md` |
| `4-vdk-installation-and-release-process.md` | folded into `15-versioning-compatibility-and-conformance.md` Section 7 and `1-contents-and-installed-layout.md` |
| (not planned) | `15-versioning-compatibility-and-conformance.md` |

The index Section 9 ("Pending Conventions") should add one row for the VDK set: ids `R6-VDK-01` to `R6-VDK-21`, listed in Section 9 of this file; and the index glossary may add `.vtramk`, `registrar.pkg.yml`, `pkg.lock`, `VIR`, `vlink` and `Stage 0 to Stage 3`.

---

# 12. Cross-Links

[`1-contents-and-installed-layout.md`](1-contents-and-installed-layout.md) · [`12-bootstrap-and-reproducible-builds.md`](12-bootstrap-and-reproducible-builds.md) · [`13-implementation-status-and-build-plan-modules.md`](13-implementation-status-and-build-plan-modules.md) · [`14-jdk-comparison.md`](14-jdk-comparison.md) · [`../0-index.md`](../0-index.md) · [`../1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md) · [`../vvm/14-versioning-and-compatibility.md`](../vvm/14-versioning-and-compatibility.md) · [`../vvm/13-conformance-and-testing.md`](../vvm/13-conformance-and-testing.md) · [`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) · [`../vre/9-conformance-testing-and-jre-comparison.md`](../vre/9-conformance-testing-and-jre-comparison.md)
