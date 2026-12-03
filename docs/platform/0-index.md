# VETRA PLATFORM DOCUMENTATION: INDEX (VVM, VRE, VDK)

- **NOTE**: This is the entry point of `docs/platform/`, the documentation of the three layered products of the Vetra platform: **VVM** (Vetra Virtual Machine, the JVM analogue), **VRE** (Vetra Runtime Environment, the JRE analogue) and **VDK** (Vetra Development Kit, the JDK analogue). It holds the layering diagram, the relation of the three products, the glossary, the reading order, the cross-reference conventions and the planned file list of all three sets and of the design sets that belong to them (code sealing and certificates, portable bytecode VBF, recoverable bytecode DCVBF).
- **NOTE (ownership)**: `0-index.md`, `1-platform-overview-and-layering.md` and the `vvm/` files belong to the VVM set; `vre/` belong to the VRE set; `vdk/` belong to the VDK set. The file lists of Section 4 are the actual folder contents (counts verified with `ls`: `vvm/` 15, `vre/` 9, `vdk/` 15, `seal/` 22, `vbf/` 23, `dcvbf/` 19); the design sets `seal/` (code sealing and the Vetra Certificate), `vbf/` (portable bytecode) and `dcvbf/` (recoverable bytecode) were written alongside and are indexed in Sections 4.5 to 4.7.
- **NOTE (rules)**: documents here follow the repository rules: `$xxx` syntax in `vetra` fences only, no assembly (the `.vasm` text form is described in tables), foreign-language code only as tables or prose, LF line endings, undefined conventions marked **PENDING CONVENTION** with ids (`R6-VVM-nn` for the VVM set and the series of Section 9.1 for the others), no invented error codes (registry entries only; the platform enums `SealError`, `VcError`, `DcvbfError` are registered in the conventions).

## Table of Contents

1. [The Three Products and Their Layering](#1-the-three-products-and-their-layering)
2. [Relation of the Three Products](#2-relation-of-the-three-products)
3. [Reading Order](#3-reading-order)
4. [Planned File List](#4-planned-file-list)
5. [Glossary](#5-glossary)
6. [Cross-Reference Conventions](#6-cross-reference-conventions)
7. [Status Marks and Evidence Levels](#7-status-marks-and-evidence-levels)
8. [Source Documents Behind the Set](#8-source-documents-behind-the-set)
9. [Pending Conventions of the VVM Set (and the Register of All Series, 9.1)](#9-pending-conventions-of-the-vvm-set)
10. [Known Conflicts Between Sources](#10-known-conflicts-between-sources)
11. [Maintenance Rules](#11-maintenance-rules)

---

# 1. The Three Products and Their Layering

## 1.1 Layering diagram

```text
+----------------------------------------------------------------------------+
| VDK   build programs                                                       |
|   compiler, bytecode generator, assembler, debugger front ends, profiler,   |
|   test and benchmark runners, package and build tools                       |
|  +----------------------------------------------------------------------+  |
|  | VRE   run programs                                                    |  |
|  |   standard libraries, module path, configuration, policy, launcher     |  |
|  |  +----------------------------------------------------------------+  |  |
|  |  | VVM   execute images                                            |  |  |
|  |  |   loader, verifier, interpreter, JIT, memory, scheduler, bridge |  |  |
|  |  +----------------------------------------------------------------+  |  |
|  +----------------------------------------------------------------------+  |
+----------------------------------------------------------------------------+
```

## 1.2 Layering as a table

| Layer | Contains | Adds over the layer below | Java analogue |
| :--- | :--- | :--- | :--- |
| VVM | loader, verifier, interpreter, tiered JIT, memory manager, scheduler, native bridge, agent interface, VVM launcher | n/a (innermost) | JVM |
| VRE | VVM + standard library images (`$std::*`), module path, runtime configuration, security policy, installed layout, launcher integration | the files and configuration needed to run a program | JRE |
| VDK | VRE + compiler (front end, VIR, optimizer, back ends, bytecode generator), assembler, debugger and profiler front ends, test and benchmark tools, package and build tools | the tools needed to build a program | JDK |

## 1.3 Product capabilities matrix

| Capability | VVM | VRE | VDK |
| :--- | :-: | :-: | :-: |
| run a verified `.vmar` image | yes | yes | yes |
| find standard libraries by name | no | yes | yes |
| apply runtime configuration and policy | no | yes | yes |
| compile `.vtra` source | no | no | yes |
| produce `.vmar` images | no | no | yes |
| debugger and profiler front ends | agent interface only | agent interface only | yes |
| build, package, test tools | no | no | yes |
| run native ahead-of-time binaries | not applicable | not applicable | yes (the toolchain builds them) |

---

# 2. Relation of the Three Products

| Relation | Statement |
| :--- | :--- |
| containment | VDK contains VRE, VRE contains VVM; nothing depends upward |
| data flow | the VDK produces images; the VRE supplies context; the VVM executes |
| versioning | each product has its own version; a platform version names a tested triple (PENDING CONVENTION R6-VVM-05) |
| contracts | image contract (ISA revision and profiles), native contract, library contract, configuration contract, agent contract; details in [`1-platform-overview-and-layering.md`](1-platform-overview-and-layering.md) Section 4 |
| documents | the sets describe products; the normative engine specifications under `docs/engines` stay authoritative for design intent |
| implementation | today only a slice of the VVM exists (`vetra/platform/vvm/interpreter`, integer profile); everything else is design |

---

# 3. Reading Order

## 3.1 For a newcomer

1. [`1-platform-overview-and-layering.md`](1-platform-overview-and-layering.md): what the three products are and how a program travels from source to execution.
2. [`vvm/15-jvm-comparison.md`](vvm/15-jvm-comparison.md): if you know Java.
3. [`vvm/1-architecture-and-goals.md`](vvm/1-architecture-and-goals.md): the machine model, tiers, implemented versus design.
4. Then the VVM files by interest (Section 3.2); then the VRE set to learn how programs are deployed; then the VDK set to learn how they are built.

## 3.2 VVM set order

| # | File | Read it to learn |
| :-: | :--- | :--- |
| 1 | `vvm/1-architecture-and-goals.md` | goals, components, machine model, lifecycle, conflicts between sources |
| 2 | `vvm/2-bytecode-and-vmar-image-format.md` | the `.vmar` container, words, tables |
| 3 | `vvm/3-instruction-set-reference.md` | every opcode of revision 1 |
| 4 | `vvm/4-loading-linking-verification-and-initialization.md` | the 13 checks, linking, start-up |
| 5 | `vvm/5-execution-engine-interpreter-and-tiered-jit.md` | Tier 1, JIT tiers, OSR, deopt, code cache |
| 6 | `vvm/6-memory-model-vmem-heap-stacks-and-safety.md` | `$vmem`, ownership, collector policy, stacks |
| 7 | `vvm/7-threading-async-pipelines-and-scheduling.md` | routines, `$async`, `$pl`, scheduler |
| 8 | `vvm/8-native-interface-and-system-call-bridge.md` | natives, capabilities, foreign code |
| 9 | `vvm/9-exceptions-traps-and-error-enums.md` | traps, panics, error enums |
| 10 | `vvm/10-security-sandboxing-and-capabilities.md` | security model |
| 11 | `vvm/11-debugging-profiling-and-checkpoint-interfaces.md` | agent interface, monitor, checkpoint |
| 12 | `vvm/12-launcher-command-line-and-environment.md` | options, environment, exit status |
| 13 | `vvm/13-conformance-and-testing.md` | conformance levels, test layers |
| 14 | `vvm/14-versioning-and-compatibility.md` | versioning, compatibility, pending ids |
| 15 | `vvm/15-jvm-comparison.md` | JVM mapping |
| 16 | `vvm/16-compression-engine-scope-and-layering.md` | compression engine scope, layering, parts |
| 17 | `vvm/17-compression-codec-catalog-and-frame-formats.md` | frame, codec catalog, exact formats |
| 18 | `vvm/18-compression-stores-and-selection-policy.md` | stores, selection by dtype and container |
| 19 | `vvm/19-compression-llm-weights-kv-and-neural-codec.md` | quantization, KV, activations, neural codec |
| 20 | `vvm/20-compression-text-code-vlz-and-sealed-interplay.md` | text, code, VLZ, sealing order |
| 21 | `vvm/21-compression-vmem-integration.md` | `$vmem` levels, thresholds, views, writes, safety |
| 22 | `vvm/22-compression-determinism-errors-performance-and-tests.md` | determinism, error band, targets, tests, vectors |
| 23 | `vvm/23-compression-prototype-port-and-module-parts.md` | prototype mapping, parts |
| 24 | `vvm/24-compression-gap-list.md` | compression gap list |

## 3.2.1 Reading the design sets

| Set | Entry | Then |
| :--- | :--- | :--- |
| `vbf/` (portable bytecode) | [`vbf/1-overview-and-goals.md`](vbf/1-overview-and-goals.md) | 2, 3, 9, 10, 13, 14, 15, 18 |
| `seal/` (code sealing) | [`seal/1-overview-goals-and-threat-model.md`](seal/1-overview-goals-and-threat-model.md) | 2, 3, 6, 7, 9, then the certificate files 11 to 22 as needed |
| `dcvbf/` (recoverable bytecode) | [`dcvbf/1-overview-and-goals.md`](dcvbf/1-overview-and-goals.md) | 2, 5, 7, 8, 9, 10, 11, 16 |
| commands | [`../cli/vetra-seal-keys-and-vbf-cli.md`](../cli/vetra-seal-keys-and-vbf-cli.md) | `vetra seal`, `keys`, `vbf` (Sections 4 to 6), `vc` (4.3), `dcvbf` (4.4) |

## 3.3 Reading by role

| Role | Suggested path |
| :--- | :--- |
| VM implementer | 2, 3, 4, 5, 6, 8, 9, 13, 14 of the VVM list |
| security reviewer | 4, 8, 10, 6 (Section 10), 3 (verifier properties) |
| embedder | 1, 8, 12, 11, then the VRE launcher file |
| toolchain author | 2, 3, 14, then the VDK compiler files |
| operator | platform overview, VRE files, launcher file |

---

# 4. Planned File List

All files live in `docs/platform/`.

## 4.1 Index and overview (VVM set)

| File | Content |
| :--- | :--- |
| `0-index.md` | this file |
| `1-platform-overview-and-layering.md` | the three products, contracts, source-to-execution flow |

## 4.2 VVM set (`vvm/`, 15 files)

| File | Content |
| :--- | :--- |
| `vvm/1-architecture-and-goals.md` | architecture, goals, machine model, tiers, lifecycle, implemented map, conflicts |
| `vvm/2-bytecode-and-vmar-image-format.md` | container, header, sections, words, `.vasm` |
| `vvm/3-instruction-set-reference.md` | opcode tables generated from `isa.tbl`, semantics per profile |
| `vvm/4-loading-linking-verification-and-initialization.md` | loader, 13 checks, linking, initialization |
| `vvm/5-execution-engine-interpreter-and-tiered-jit.md` | interpreter, tiers, thresholds, JIT, W^X, OSR, deopt |
| `vvm/6-memory-model-vmem-heap-stacks-and-safety.md` | `$vmem`, heap, arenas, collector policy, stacks, safety engine |
| `vvm/7-threading-async-pipelines-and-scheduling.md` | concurrency, `$async`, `$pl`, `$tc`, scheduler |
| `vvm/8-native-interface-and-system-call-bridge.md` | natives, classes, foreign bridge |
| `vvm/9-exceptions-traps-and-error-enums.md` | traps, panics, registry enums |
| `vvm/10-security-sandboxing-and-capabilities.md` | security and capability model |
| `vvm/11-debugging-profiling-and-checkpoint-interfaces.md` | JVMTI analogue |
| `vvm/12-launcher-command-line-and-environment.md` | launcher options and environment |
| `vvm/13-conformance-and-testing.md` | conformance, tests |
| `vvm/14-versioning-and-compatibility.md` | versioning, compatibility, pending list |
| `vvm/15-jvm-comparison.md` | JVM-to-VVM comparison |

## 4.3 VRE set (`vre/`, 9 files)

The runtime environment: contents and layout, launcher, module path, shipped standard library, configuration, limits and policy, installation, slim profiles, conformance. Ids `R6-VRE-nn`, consolidated in [`vre/1-runtime-contents-and-installed-layout.md`](vre/1-runtime-contents-and-installed-layout.md) Section 11.

| File | Content |
| :--- | :--- |
| `vre/1-runtime-contents-and-installed-layout.md` | what the VRE contains, installed layout, pending list |
| `vre/2-launcher-command-line-and-environment.md` | the `vre` launcher, options, exit codes, environment, precedence |
| `vre/3-module-discovery-resolution-and-versioning.md` | module path, resolution, lock, lazy and dynamic loading |
| `vre/4-standard-library-as-shipped.md` | every `docs/std` family as shipped, loading mode, dependencies |
| `vre/5-runtime-configuration-system.md` | `vre.yml`, `limits.yml`, `logging.yml`, `modules.yml` |
| `vre/6-memory-limits-security-policy-and-diagnostics.md` | limits, security policy, sandbox, logging, crash dumps |
| `vre/7-installation-upgrade-and-distribution.md` | installation, upgrade, rollback, side-by-side versions, distribution packaging |
| `vre/8-slim-profiles-containers-and-embedding.md` | slim profiles, headless and container deployment, embedding API |
| `vre/9-conformance-testing-and-jre-comparison.md` | conformance, compatibility rules, testing the distribution, JRE comparison |

## 4.4 VDK set (`vdk/`, 15 files)

The development kit: contents and layout, tool catalog, compiler pipeline (with the VBF writer position and the retained-data requirement of DCVBF), image tools and artifact kinds, build system, package manager, debugger, test and fuzz tools (including the portable-format fuzz targets), formatter and documentation tools, cross-compilation (VBF as the second portable path), workflow, bootstrap and reproducibility, build-plan modules, JDK comparison, versioning. Ids `R6-VDK-nn`, consolidated in [`vdk/15-versioning-compatibility-and-conformance.md`](vdk/15-versioning-compatibility-and-conformance.md) Section 9.

| File | Content |
| :--- | :--- |
| `vdk/1-contents-and-installed-layout.md` | what the VDK contains, installed layout (including `lib/std/vbf/`), release descriptor |
| `vdk/2-tool-catalog-and-command-line-reference.md` | master command matrix, command groups (including `vbf`, `seal`, `keys`, `vc`, `dcvbf`), exit statuses, conflicts |
| `vdk/3-compiler-pipeline-and-bytecode-generation.md` | front end, VIR, optimizer, VBF writer, back ends, bytecode generator |
| `vdk/4-assembler-linker-and-image-tools.md` | assembler, linker, image tools, artifact kinds (`.vbf`, `.vbfs`, `.vseal`, `.vsig`, `.vkey`, `.vc`) |
| `vdk/5-build-system-and-vtramk-makefiles.md` | `vetra make`, `.vtramk`, profiles, cache, hermetic builds |
| `vdk/6-package-manager-and-registry.md` | `vetra pkg`, lock files, workspaces, registry |
| `vdk/7-debugger-profiler-and-checkpoint-tools.md` | debugger, profiler, tracing, checkpoints |
| `vdk/8-test-benchmark-and-fuzz-tools.md` | test, bench, fuzz, `$verify`, fuzz targets of the portable-format parsers |
| `vdk/9-documentation-formatting-and-lint-tools.md` | `vetra doc`, `fmt` (formatter identity), `lint`, `check`, `translate`, templates |
| `vdk/10-cross-compilation-and-target-matrices.md` | triples, CPUs, sysroots, device back ends, the `.vmar` and VBF portable paths |
| `vdk/11-development-workflow-and-editor-integration.md` | create, build, test, debug, package, release, editors |
| `vdk/12-bootstrap-and-reproducible-builds.md` | bootstrap chain, reproducibility rules, VBF and sealing in the determinism gate |
| `vdk/13-implementation-status-and-build-plan-modules.md` | what exists under `vetra/`, waves, modules for VBF, seal, VC, DCVBF |
| `vdk/14-jdk-comparison.md` | JDK-to-VDK tool table (including the `javap`, `jlink`, `keytool`, `jarsigner` analogues) |
| `vdk/15-versioning-compatibility-and-conformance.md` | versioning, compatibility, conformance, consolidated pending list |

## 4.5 Code sealing set (`seal/`, 22 files, design)

The signature and encryption layer for sharing and transferring build outputs across installations, operating systems and CPUs (files 1 to 10), and the **Vetra Certificate (VC)** specification (files 11 to 22). Nothing in it is implemented; ids `R7-SEAL-nn` (files 1 to 10) and `R10-DCV-nn` (the VC files, shared with `dcvbf/`).

| File | Content |
| :--- | :--- |
| `seal/1-overview-goals-and-threat-model.md` | goals, modes and scopes (internal, share, cross), threat model, limits |
| `seal/2-cryptographic-design.md` | Ed25519, X25519 conversion, XChaCha20-Poly1305, HKDF, key wrapping, sign-then-encrypt decision, domain separation |
| `seal/3-container-format.md` | byte-level container, metadata block at the top, PE, ELF, Mach-O hosts, the `.vmar` `SIG` section |
| `seal/4-keys-trust-and-distribution.md` | installation key, trust stores, distribution, revocation, rotation, escrow |
| `seal/5-cli-commands-and-toggles.md` | the complete proposed CLI surface, configuration, policy, environment |
| `seal/6-verification-pipeline-and-error-codes.md` | checks in the compiler, interpreter, executor and debugger, async pipeline, `SealError` |
| `seal/7-rematerialization-transaction.md` | the atomic decrypt, verify, lower, link, commit transaction, journal, cache |
| `seal/8-hardening-and-key-stores.md` | OS key stores, the protected seal agent, what "no admin access" means |
| `seal/9-test-vectors-and-worked-example.md` | verified known-answer vectors and a complete container |
| `seal/10-conformance-failure-modes-and-pending.md` | failure modes, migration, conformance plan, pending list |
| `seal/11-vc-overview-and-relation-to-x509.md` | the Vetra Certificate (VC): goals, relation to X.509, the `.vkey` bundle as a self-issued VC |
| `seal/12-vc-binary-format-and-pem-armor.md` | VC byte layout, tags, text armor |
| `seal/13-vc-scopes-constraints-and-extensions.md` | scopes (`seal-sign`, `seal-recipient`, `source-recovery`, ...), constraints, extensions, `enc_key` |
| `seal/14-vc-chains-trust-stores-and-validation.md` | chains, trust stores, the validation algorithm |
| `seal/15-vc-issuance-enrollment-and-csr.md` | issuance, enrollment, the certificate request (CSR) |
| `seal/16-vc-revocation-rotation-and-expiry.md` | revocation lists (`VRL`), rotation, expiry |
| `seal/17-vc-key-storage.md` | VC subject and issuer key storage |
| `seal/18-vc-recovery-authorization-workflow-and-audit-log.md` | the source-recovery authorization workflow and the audit log |
| `seal/19-vc-error-enum.md` | `VcError` `E7660..E7679` |
| `seal/20-vc-test-vectors-and-worked-example.md` | verified VC vectors and a worked example |
| `seal/21-vc-conformance-and-pending.md` | VC conformance, failure modes, pending ids |
| `seal/22-vc-cli-commands.md` | proposed `vetra vc` commands (transcribed in [`../cli/vetra-seal-keys-and-vbf-cli.md`](../cli/vetra-seal-keys-and-vbf-cli.md) Section 4.3) |

The portable payload of a sealed container is a VBF module (set `vbf/`, Section 4.6).

The VC files (certificate format, scopes, chains, validation, issuance, revocation, key storage, recovery workflow, `VcError`, vectors, CLI) are normative for the certificate; `seal/4-keys-trust-and-distribution.md` Section 5.1 points to them. The container (`seal/3`) carries the container-level recovery-wrap records of DCVBF payloads (header field `rwrap_count`, flag bit 6 `RECOVERY_WRAPS`). Error enums: `SealError` `E7640..E7659` (`seal/6`), `VcError` `E7660..E7679` (`seal/19`), registered in [`../conventions/error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md).

## 4.6 Portable bytecode set (`vbf/`, 23 files, design)

VBF (Vetra Bytecode Format): the compact, platform-independent, canonical intermediate representation that sealed binaries carry instead of full source, so the VRE on another OS or CPU can verify it and lower it to a local binary; also the compact form of libraries and cross-compilation input. A canonical, target-erased, nameless profile of MIR-level VIR (an entity table and a flow table, ids assigned by a canonical traversal, codec VLZ) with its own container (format version 2.0); not executed by the VVM (the `.vmar` is one of its lowering targets). Nothing in it is implemented; ids `R8-VBF-nn`, listed in [`vbf/23-implementation-status-and-pending-conventions.md`](vbf/23-implementation-status-and-pending-conventions.md) Section 3. Entry: [`vbf/1-overview-and-goals.md`](vbf/1-overview-and-goals.md).

| File | Content |
| :--- | :--- |
| `vbf/1-overview-and-goals.md` | purpose, goals, non-goals, decisions, document map |
| `vbf/2-relation-to-vir-vmar-and-conversions.md` | VIR profile decision, `.vmar` relation, conversion table, DCVBF pointer |
| `vbf/3-container-header-and-section-table.md` | magic, header, section table, LEB128, features, limits |
| `vbf/4-pools-types-and-symbol-tables.md` | no names (validated symbol set), types, constants, data, uids, import identity table, entity table, exports, graph rows |
| `vbf/5-function-bodies-ssa-and-control-flow.md` | SSA choice, value numbering, bodies, blocks, exceptions |
| `vbf/6-operation-set.md` | all operations with opcodes and semantics |
| `vbf/7-target-independence-and-layout.md` | erased and parameterized properties, abstract layout, target variants |
| `vbf/8-debug-and-optional-sections.md` | debug (by uid, no names), profile and vendor sections, stripping |
| `vbf/9-canonical-form-and-determinism.md` | canonical ordering, uid assignment, forbidden content |
| `vbf/10-integrity-hashes-and-seal-binding.md` | leaf, core (with import closure), full, interface hashes; seal binding |
| `vbf/11-compression-and-size-analysis.md` | compression, the codec VLZ and its dictionaries, size methodology, design targets |
| `vbf/12-versioning-and-compatibility.md` | versions, features, unknown content |
| `vbf/13-verifier-rules-and-errors.md` | verifier checks, limits, error mapping |
| `vbf/14-lowering-to-backends.md` | per-target lowering needs |
| `vbf/15-cross-platform-recompilation-procedure.md` | the VRE rematerialization procedure |
| `vbf/16-libraries-modules-and-linking.md` | libraries, closed world, import identity, VBF link, plugins, `$typeid` as constant data |
| `vbf/17-textual-form-vbfs.md` | the `.vbfs` text form |
| `vbf/18-worked-example.md` | the 156-byte `demo_sum` file: source, `.vbfs`, annotated bytes, hashes; a second function; the real `convert.vtra` module (sizes, per-function table, ablation) |
| `vbf/19-tooling-and-cli-commands.md` | proposed commands |
| `vbf/20-conformance-and-test-plan.md` | conformance levels and test layers |
| `vbf/21-security-considerations.md` | threats, hardening, limits; VLZ decoder limits, nameless modules, import closure, uid overflow |
| `vbf/22-comparison-with-other-formats.md` | WebAssembly, JVM, LLVM bitcode, CIL, SPIR-V |
| `vbf/23-implementation-status-and-pending-conventions.md` | status, conflicts, pending ids, integration lists |
| `vbf/32-polyglot-sections-and-foreign-lowering.md` | polyglot sections `PGLM`, `FTYP`, `FRIT`, `FPAY`, `EMHT`, feature `POLY`, operations `1F0` to `1F4`, verifier check 19 (`V19.nn`) (design, add-only; files 24 to 31 are listed in the VBF entry file) |
| `vbf/33-polyglot-worked-example.md` | fused C and Python unit: VBF text, section bytes, reverse emission to JavaScript |
| `vbf/34-emission-tables-and-structured-control-flow.md` | emission table file `.vemt`, structured control flow recovery, lowering shims, residual constructs |

## 4.7 Recoverable bytecode set (`dcvbf/`, 19 files, design)

DCVBF (Dual Conversion Vetra Bytecode Format): a VBF module plus encrypted recovery sections that allow converting it back to Vetra source, only with a Vetra Certificate (VC, specified in `seal/11` to `seal/22`). The core lowers without any certificate. Nothing in it is implemented; ids `R10-DCV-nn`.

| File | Content |
| :--- | :--- |
| `dcvbf/1-overview-and-goals.md` | purpose, goals, decisions, document map (index of the folder) |
| `dcvbf/2-relation-to-vbf-and-extension-mechanism.md` | bit 12 `DCV`, kinds 48 to 63, hashes, plain projection, verifier check 18 |
| `dcvbf/3-inventory-of-recovered-information.md` | what plain VBF discards and which section restores it |
| `dcvbf/4-round-trip-fidelity-levels.md` | semantic, canonical formatted, byte-identical |
| `dcvbf/5-recovery-manifest-and-wrap-sections.md` | `DCVM`, `DCVW`, the extra hash |
| `dcvbf/6-recovery-payload-sections.md` | `RSRC`, `RMAP`, `RNAM`, `RTRV`, `RLIT`, `RAST`, `RIMP`, `RRES` byte layouts and the two VLZ text streams `RTX1`, `RTX2` |
| `dcvbf/7-recovery-encryption-and-key-wrapping.md` | recovery key, tiers, AEAD segments, wraps to VC keys, shares |
| `dcvbf/8-emission-and-back-conversion-procedures.md` | emit, lower without a VC, decompile, verify |
| `dcvbf/9-strip-recovery-and-downgrade-resistance.md` | irreversible strip to plain VBF, downgrade defences |
| `dcvbf/10-recovery-authorization-rules.md` | who may back-convert, what is enforced by what |
| `dcvbf/11-relation-to-sealing.md` | payload kind 3, tag `0017`, container recovery-wrap records |
| `dcvbf/12-dcvbf-error-enum.md` | `DcvbfError` `E7680..E7699` |
| `dcvbf/13-cli-commands.md` | proposed `vetra dcvbf` commands for the CLI owner |
| `dcvbf/14-threat-model-and-limits.md` | threat model and stated limits |
| `dcvbf/15-conformance-tests.md` | positive and negative tests |
| `dcvbf/16-test-vectors-and-worked-example.md` | the recovery sections of the real 156-byte module byte by byte, VLZ streams, strip, fidelity, measured sizes of `convert.vtra` |
| `dcvbf/17-versioning-and-compatibility.md` | versions, features, unknown content |
| `dcvbf/18-comparison-with-other-formats.md` | source maps, ProGuard mappings, .NET PDBs, WASM name sections |
| `dcvbf/19-status-licensing-and-pending-conventions.md` | status, licensing note, pending ids `R14-DCV2-nn` and `R10-DCV-nn`, integration list |
| `dcvbf/24-foreign-recovery-records.md` | kinds 68 to 71 `RFBL`, `RFMP`, `RFNM`, `RFRC`: foreign block source, spans, names, construct records (design, add-only; files 20 to 23 are listed in the DCVBF entry file) |
| `dcvbf/25-polyglot-recovery-worked-example.md` | the records of the C and Python fused unit |

## 4.8 Naming and directory set (`vndi/`, 23 files, design)

VNDI (Vetra Naming and Directory Interface), the analogue of the Java Naming and Directory Interface, planned as `$std::naming` in `vetra/vdk/vre/vlib/vndi/`. Names resolve to data only: no execution path, everything ingested is untrusted. Nothing in it is implemented; ids `R17-VNDI-nn`.

| File | Content |
| :--- | :--- |
| `vndi/0-index.md` | entry file of the set: document map, reading order, terms (names, contexts, directory and search, events, federation, providers, LDAP, errors `E1-1200..E1-1279`, CLI, mapping from JNDI, requirement ledger) |
| `vndi/21-execution-and-ingestion-security.md` | normative: no remote code or shell, poisoned ingestion, attack table, the Log4Shell chain |

---

# 5. Glossary

| Term | Definition |
| :--- | :--- |
| agent interface | the VVM interface used by debuggers, profilers and checkpoint managers (JVMTI analogue) |
| arena | contiguous memory region with one lifetime; the implemented VVM has one guest arena |
| ASYNC, COMPUTE, SYNC-GATE | execution classes of an operation: non-blocking with handle; pure and bounded; bounded atomic commit |
| bytecode | the instruction words of the VVM (32-bit, register-based) |
| capability class | declared kind of outside access a native needs (files, memory, exit; network, process, foreign, environment in design) |
| code cache | W^X region holding JIT-compiled code |
| conformance level | C0 to C5, what a VVM implementation covers |
| deoptimization | leaving compiled code for Tier 1 with an exactly reconstructed frame |
| entry function | function named by `entry_fn_id` of the image header |
| fiber | green-thread state of a routine in the bytecode VM |
| gate | bounded synchronous commit inside the otherwise asynchronous engine |
| guest address | arena offset plus `0x1000`; what a program can name |
| heat | `invocations + 8 * back_edges`, input of tier-up |
| image | a `.vmar` file |
| `.vasm` | the text form of bytecode (tool format) |
| ISA revision | integer in the image header identifying the instruction set |
| kind | verifier-assigned category of a register at a program point: `BOT`, `I64`, `F64`, `REF`, `HANDLE`, `UNIT`, `TOP` |
| module | content of one `.vmar`: functions, constants, globals, data, metadata |
| native | host service reached by `CALL_NATIVE` through the native table |
| OSR | on-stack replacement of a running loop by a higher tier |
| ownership | compile-time single-owner discipline (`$own`, `$move`, borrows) |
| profile | named subset of the ISA gated by a bit of `profile_mask` (P0 integer, P1 object, P2 runtime, PF floating point) |
| routine | unit of concurrent work: `$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine` |
| safepoint | point where the machine may stop, inspect or replace state |
| session | embedding object with sandbox limits, symbol table and history (REPL) |
| `$shared` | designated data collected by the precise generational collector |
| `$tc` | traffic controller with priority lanes `$p0`, `$p1`, `$p2` |
| tier | execution mode: Tier 0 evaluator, Tier 1 bytecode machine, Tier 2 baseline JIT, Tier 3 optimizing JIT |
| trap | exact, reason-coded machine fault (eleven reasons in revision 1) |
| VDK, VRE, VVM | Vetra Development Kit, Runtime Environment, Virtual Machine |
| `$vmem` | unified virtual memory with six tiers and logical coordinates |
| VBF | Vetra Bytecode Format (`.vbf`, text form `.vbfs`): the canonical, target-independent portable module that sealed binaries carry instead of source; not executed by the VVM |
| DCVBF | Dual Conversion Vetra Bytecode Format: a VBF module plus encrypted recovery sections that allow conversion back to Vetra source only with a VC; lowering needs no certificate |
| seal, sealed container | the signature and encryption layer for sharing builds (`.vseal`, magic `VSEAL`); off by default, scopes `internal`, `share`, `cross`, atomic rematerialization on another OS or CPU |
| VC | Vetra Certificate: compact Ed25519 certificate with scopes and constraints (`seal-sign`, `seal-recipient`, `source-recovery`); the `.vkey` bundle is a self-issued VC |
| `core_hash` | the VBF hash that identifies the code of a module (a DCVBF module has its own; `plain_core_hash` names the plain projection) |
| W^X | write xor execute: pages are never writable and executable at once |
| WIDE | opcode prefix selecting 16-bit register fields |

---

# 6. Cross-Reference Conventions

| Convention | Form | Example |
| :--- | :--- | :--- |
| link to a platform document | relative markdown link with the file name in backticks | [`1-platform-overview-and-layering.md`](1-platform-overview-and-layering.md) |
| link to an engine, CLI, convention or std document | relative link from `docs/platform/` | [`../engines/interpreter-engine.md`](../engines/interpreter-engine.md) |
| link to a section | file link followed by `Section N` or `Section N.M` in prose | `vvm/1-architecture-and-goals.md` Section 10 |
| file outside `docs/` (implementation) | path in backticks, never a link | `vetra/platform/vvm/interpreter/spec/isa.tbl` |
| files of another set not yet present | file name in backticks, no link | `4-vdk-command-line-reference.md` |
| status | `IMPLEMENTED`, `DESIGN`, `PLATFORM` marks in tables or notes | see Section 7 |
| pending convention | `PENDING CONVENTION (R6-VVM-nn)` in bold; a consolidated list exists in the versioning file | Section 9 |
| error codes | registry name plus code, for example `ERR_INTERP_BYTECODE_VERIFY` (`E9467`) | never an unregistered code |
| opcode names | upper case in backticks, for example `CALL_NATIVE` | |
| options and commands | in backticks; synopses in `text` fences | |
| numbers | design-point numbers are labelled "design", measured numbers "measured" | |
| headings | numbered `# N.` sections with `## N.M` subsections; each document starts with a title, `NOTE` bullets and a table of contents | |
| document end | a `Cross-Links` section | |

Language fences: `vetra` (pure Vetra, `$xxx` syntax, `#` comments), `text` (command lines, layouts), `mermaid`, `json`, `yaml`. No other languages, no assembly.

---

# 7. Status Marks and Evidence Levels

| Mark | Meaning | Evidence |
| :--- | :--- | :--- |
| IMPLEMENTED | exists and is tested in the repository | `vetra/platform/vvm/interpreter` sources, specs and test layers |
| DESIGN | specified in `docs/` but not built | engine documents, plans |
| PLATFORM | defined for the first time by `docs/platform` | the platform set |
| internal | exists only inside an implementation and is not part of a contract | quickened opcodes |
| PENDING CONVENTION | proposed but not accepted into `docs/conventions` | consolidated list |

When a statement mixes marks, each sentence or table row carries its own.

---

# 8. Source Documents Behind the Set

| Source | Used for |
| :--- | :--- |
| `vetra/platform/vvm/interpreter/spec/` (`isa.tbl`, `instruction_set.md`, `container_format.md`, `verifier.md`, `verifier_messages.tbl`, `machine.md`, `debugger.md`, `bytecode_compiler.md`, `assembler.md`) | everything IMPLEMENTED about the VVM |
| `docs/engines/interpreter-engine.md` | ISA design text, tiers, JIT, sessions, sandbox, `InterpError` |
| `docs/engines/memory-safety.md` | `$vmem`, ownership, `$gc`, relocation, ECC, checkpoint |
| `docs/engines/execution-engine.md` | scheduler, `$tc`, interrupts, foreign bridge |
| `docs/engines/debug-engine.md` | agent interface, `DebugSession`, `DebugError` |
| `docs/engines/security-and-cryptography.md` | sandbox and enclave context |
| `docs/engines/process-and-hardware-control.md` | processes, timers, interrupts |
| `docs/cli/*.md` | launcher conventions, flags, exit codes, environment |
| `docs/conventions/error-handling-and-diagnostics.md` | error registry |
| `docs/vetra/*.md` | bootstrap and scaffolding context; [`../vetra/vetra-codebase-scaffolding.md`](../vetra/vetra-codebase-scaffolding.md) Section 3.5c maps every platform document to its module under `vetra/platform/` |
| the plans for runtime, interpreter, JIT, debugger and build | design of the unimplemented parts and the capability ladder |

---

# 9. Pending Conventions of the VVM Set

Twelve ids, `R6-VVM-01` to `R6-VVM-12`, are listed with their subjects in [`vvm/14-versioning-and-compatibility.md`](vvm/14-versioning-and-compatibility.md) Section 9. Summary:

| Id | Subject |
| :--- | :--- |
| R6-VVM-01 | launcher name and options |
| R6-VVM-02 | `VVM_*` environment variables |
| R6-VVM-03 | ratification of implementation-assigned opcode rows |
| R6-VVM-04 | multi-module packaging, module path, loader delegation |
| R6-VVM-05 | release versioning, conformance suite, deprecation policy |
| R6-VVM-06 | signature chain format |
| R6-VVM-07 | open native table |
| R6-VVM-08 | meaning of `EXC` entry kinds |
| R6-VVM-09 | launcher exit-status unification |
| R6-VVM-10 | agent interface events and naming |
| R6-VVM-11 | image profile-data persistence |
| R6-VVM-12 | module initializer convention |

The seal set (`seal/`) resolves the design of `R6-VVM-06` (signature chain format) with its own id series `R7-SEAL-01` to `R7-SEAL-21` (`R7-SEAL-07`, the VBF integration contract, is resolved by the VBF set; `R7-SEAL-10` and `R7-SEAL-11` are resolved for the VC parts), listed in [`seal/10-conformance-failure-modes-and-pending.md`](seal/10-conformance-failure-modes-and-pending.md) Section 6.

The VRE and VDK sets keep their own id series and list them in their own files.

## 9.1 Register of All Pending-Id Series

Each series is listed with its subjects in the file named in the last column; the platform sets add no id that is not in one of these lists. Counts verified against the owning files.

| Series | Range | Owner | Where the list is |
| :--- | :--- | :--- | :--- |
| `R6-VVM-nn` | 01 to 12 | VVM set | [`vvm/14-versioning-and-compatibility.md`](vvm/14-versioning-and-compatibility.md) Section 9 |
| `R6-VRE-nn` | 01 to 18 | VRE set | [`vre/1-runtime-contents-and-installed-layout.md`](vre/1-runtime-contents-and-installed-layout.md) Section 11 |
| `R6-VDK-nn` | 01 to 21 | VDK set | [`vdk/15-versioning-compatibility-and-conformance.md`](vdk/15-versioning-compatibility-and-conformance.md) Section 9 |
| `R7-SEAL-nn` | 01 to 21 | seal set (files 1 to 10) | [`seal/10-conformance-failure-modes-and-pending.md`](seal/10-conformance-failure-modes-and-pending.md) Section 6 |
| `R8-VBF-nn` | 01 to 26 | VBF set | [`vbf/23-implementation-status-and-pending-conventions.md`](vbf/23-implementation-status-and-pending-conventions.md) Section 3 (Section 3.1 cites the DCVBF ids that touch VBF) |
| `R9-CLI-nn` | 01 to 17 | CLI integration (`docs/cli`) | [`../cli/vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md) Section 9.3 |
| `R10-DCV-nn` | 01 to 15 | DCVBF set and the VC files | [`dcvbf/19-status-licensing-and-pending-conventions.md`](dcvbf/19-status-licensing-and-pending-conventions.md) Section 2; VC subset in [`seal/21-vc-conformance-and-pending.md`](seal/21-vc-conformance-and-pending.md) Section 5 |
| `R14-VBF2-nn` | 01 to 18 | VBF 2.0 redesign | [`vbf/23-implementation-status-and-pending-conventions.md`](vbf/23-implementation-status-and-pending-conventions.md) Section 3.1 |
| `R14-DCV2-nn` | 01 to 11 | DCVBF 2.0 redesign | [`dcvbf/19-status-licensing-and-pending-conventions.md`](dcvbf/19-status-licensing-and-pending-conventions.md) Section 2.1 |
| `R15-POLY-nn` | 01 to 08 | polyglot / translational engine expansion | [`../engines/translational-engine.md`](../engines/translational-engine.md) Part 28.6 |
| `R11-NAME-nn` | 01 to 07 | naming conventions | [`../conventions/naming-and-identifiers.md`](../conventions/naming-and-identifiers.md) Section 13 |
| `R12-STR-nn` | 01 to 15 | strings and encoding (std strings library) | [`../std/core/std-string-methods-library.md`](../std/core/std-string-methods-library.md) Section 30 |
| `R17-VNDI-nn` | 01 to 25 | naming and directory set | [`vndi/19-open-questions-compiler-needs-and-status.md`](vndi/19-open-questions-compiler-needs-and-status.md) |

Status of the cross-set ids: `R7-SEAL-07` (the VBF integration contract) is resolved by the VBF set; `R7-SEAL-10` and `R7-SEAL-11` are resolved for the VC parts by `seal/11` to `seal/22`; `R7-SEAL-21` is resolved for the DCVBF payload binding and the container-level recovery-wrap records and still reserved for an X.509 interoperability profile; `R7-SEAL-05` and `R10-DCV-12` (registration of `SealError`, `VcError`, `DcvbfError`) are done in the conventions; `R10-DCV-13` (CLI transcription) is done in `docs/cli` and leaves the CLI ids `R9-CLI-13` to `R9-CLI-17` pending except `R9-CLI-14` (exit status of signature, trust and revocation class `VcError`: `65`, RESOLVED); `R8-VBF-16` is partly resolved by `R11-NAME-01` to `03`.

---

# 10. Known Conflicts Between Sources

Summarized here; the full table is in [`vvm/1-architecture-and-goals.md`](vvm/1-architecture-and-goals.md) Section 10.

| Topic | Conflict |
| :--- | :--- |
| reclamation | owner shorthand "manual/arena based" versus `memory-safety.md` hybrid (ownership plus collector for `$shared`) versus implemented bump arena |
| frame model | engine document `v0..v255` and chained segments versus implemented 255 registers and one segment |
| kind lattice | engine document order versus implemented absorbing `BOT` |
| trap reasons | ten in the plan versus eleven implemented (`fuel`) |
| tier thresholds | interpreter document versus compiler document |
| exit statuses | `vmtool` 65 to 67 and trap 1 versus the `vetra` table (`5` for `$vmem` traps) |
| engine selector | the plan's `--engine=vm` is not defined in `docs/cli` |
| `vetra exec` | native binaries only; the VM launcher is separate |

---

# 11. Maintenance Rules

| Rule | Detail |
| :--- | :--- |
| generated table | the opcode tables of the instruction-set reference are regenerated from `isa.tbl` whenever it changes |
| drift | a change to a limit or default is made in the owning table and propagated by search; the architecture file lists the headline numbers |
| new pending id | added to the consolidated list in the versioning file in the same change |
| validation | `validate.py --files` and `check_codes.py` over `docs/platform/*.md` after every change (broken links, fences, headings, registry codes) |
| other sets | the VRE and VDK authors append their files to Section 4 and may not edit the VVM files; the VVM author does not edit theirs |
| existing documents | the platform set never edits `docs/engines` or `docs/vetra/targets.md`; conflicts are reported, not patched. The reconciliation of 2026-11-15 (one editor for `docs/platform`, `docs/cli` and `docs/conventions`) transcribed the `vetra vc`, `vetra dcvbf` and `vetra seal rewrap --recovery` commands into `docs/cli`, registered `SealError`, `VcError` and `DcvbfError` in the CRYPTO_LIBS table of the conventions, and aligned all platform sets; later changes to those folders follow the normal ownership of each folder |
| design sets | `seal/`, `vbf/` and `dcvbf/` keep their own `Cross-Links` and pending lists; a new id is added to the register of Section 9.1 in the same change; folder links point at the set entry file (`vbf/1-overview-and-goals.md`, `dcvbf/1-overview-and-goals.md`, `seal/1-overview-goals-and-threat-model.md`) |


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY SET

[`vvm/30-unified-compute-and-memory-backend-targets.md`](vvm/30-unified-compute-and-memory-backend-targets.md) (target matrix, lowering, formats) · [`vvm/31-unified-compute-and-memory-model.md`](vvm/31-unified-compute-and-memory-model.md) (one `$vmem` plane) · [`vvm/32-unified-compute-and-memory-scheduler.md`](vvm/32-unified-compute-and-memory-scheduler.md) (`__vctrl__` decisions, `__pipeline__` mechanism, `__vetragot__` residency) · [`vvm/33-unified-compute-and-memory-command-routing.md`](vvm/33-unified-compute-and-memory-command-routing.md) (packets, queues, state machines, security, errors `E9900..E9979`, PENDING) · [`vvm/34-unified-compute-and-memory-worked-example.md`](vvm/34-unified-compute-and-memory-worked-example.md) · [`vvm/35-unified-compute-and-memory-gaps.md`](vvm/35-unified-compute-and-memory-gaps.md).


---

## ADDENDUM (add-only): BARE METAL BYPASS (DESIGN)

[`../conventions/bare-metal-bypass.md`](../conventions/bare-metal-bypass.md) language rules · [`vdk/22-bare-metal-bypass-compilation.md`](vdk/22-bare-metal-bypass-compilation.md) compilation · [`vbf/35-bare-metal-bypass-lowering.md`](vbf/35-bare-metal-bypass-lowering.md) VBF lowering and 64-bit words · [`dcvbf/27-bare-metal-bypass-recovery.md`](dcvbf/27-bare-metal-bypass-recovery.md) DCVBF lowering and recovery. PENDING `R22-BARE-01`.

## ADDENDUM (add-only): SYNC REGIONS (DESIGN)

[`../conventions/sync-regions.md`](../conventions/sync-regions.md) language rules · [`vdk/23-sync-region-compilation.md`](vdk/23-sync-region-compilation.md) compilation · [`vbf/36-sync-region-lowering.md`](vbf/36-sync-region-lowering.md) VBF lowering and 64-bit words · [`dcvbf/28-sync-region-recovery.md`](dcvbf/28-sync-region-recovery.md) DCVBF lowering and recovery. PENDING `R23-SYNC-01`.
