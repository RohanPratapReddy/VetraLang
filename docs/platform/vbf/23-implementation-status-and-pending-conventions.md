# VBF IMPLEMENTATION STATUS, CONFLICTS, PENDING CONVENTIONS AND INTEGRATION LIST

- **NOTE**: This file records what exists and what does not, the conflicts between the VBF set and existing documents, the consolidated list of pending conventions (`R8-VBF-01` to `R8-VBF-26`), the edits made to other documents, and what the seal and VDK document sets must reflect. Status marks: **IMPLEMENTED** (built and tested under `vetra/`), **DESIGN** (specified in `docs/`, not built), **PLATFORM** (defined by `docs/platform`).

## Table of Contents

1. [Implemented Versus Design](#1-implemented-versus-design)
2. [Conflicts With Existing Documents](#2-conflicts-with-existing-documents)
3. [Pending Conventions](#3-pending-conventions)
4. [Build Order Suggestion](#4-build-order-suggestion)
5. [Edits Made to Other Documents](#5-edits-made-to-other-documents)
6. [What the Seal Documents Must Reflect](#6-what-the-seal-documents-must-reflect)
7. [What the VDK Documents Must Cover](#7-what-the-vdk-documents-must-cover)
8. [Cross-Links](#8-cross-links)

---

# 1. Implemented Versus Design

| Component | Status | Evidence |
| :--- | :-: | :--- |
| VBF format, `.vbfs`, tools, verifier, lowering driver | **DESIGN** | this set; nothing under `vetra/` |
| the VBF writer in the compiler | DESIGN | the implemented compiler has a typed tree and **no VIR** ([`../vdk/3-compiler-pipeline-and-bytecode-generation.md`](../vdk/3-compiler-pipeline-and-bytecode-generation.md) Section 4.4) |
| VIR (MIR level) | DESIGN (DOCUMENTED) | [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md) Section 3 |
| `.virb` | DESIGN (DOCUMENTED) | same, Section 3.7 |
| x86-64 and AArch64 back ends as specified | DESIGN; the bootstrap primitive x86-64 and AArch64 compilers are implemented as separate assembly-rooted programs | [`../../vetra/vetra-asm-self-hosting-bootstrap.md`](../../vetra/vetra-asm-self-hosting-bootstrap.md) |
| `.vmar` format and the P0 integer ISA (the VM lowering target) | **IMPLEMENTED** | `vetra/engines/interpreter` (container, verifier, 55 P0 opcodes) |
| `.vmar` P1, P2, PF profiles | DESIGN | [`../vvm/3-instruction-set-reference.md`](../vvm/3-instruction-set-reference.md) |
| seal (signing, encryption, rematerialization) | DESIGN | [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) |
| `vetra` CLI | skeleton only | the scaffolding document |

Consequence: the first buildable slice is the **VM lowering of the integer subset** (VBF to `.vmar`), because its target exists; a native lowering needs the VIR-based back ends first.

# 2. Conflicts With Existing Documents

| # | Existing statement | Conflict with this set | Proposed resolution |
| :-: | :--- | :--- | :--- |
| 1 | VRE has no compiler ([`../1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md) capability matrix, [`../vre/1-runtime-contents-and-installed-layout.md`](../vre/1-runtime-contents-and-installed-layout.md)) | rematerialization needs a lowering subset in the VRE | name a VRE `lowering` component (**R8-VBF-24**); the capability row "compile `.vtra` source: no" stays true |
| 2 | VDK document: a `.vmar` image "replaces cross-compilation" ([`../vdk/10-cross-compilation-and-target-matrices.md`](../vdk/10-cross-compilation-and-target-matrices.md) Section 9) | VBF is the portable form for programs the VM cannot run (full language, floats, vectors) | add VBF as the second portable path in that section |
| 3 | seal set text: "the bytecode target (`vmar`) is the universal fallback" ([`../seal/7-rematerialization-transaction.md`](../seal/7-rematerialization-transaction.md)) | `.vmar` revision 1 is the integer profile only; a module needing floats, vectors, atomics or `$async` cannot be lowered to it | state "universal fallback for modules within the VM's profile mask" |
| 4 | compilation engine: `sdiv` rounding not stated | VBF fixes truncation | **R8-VBF-11** |
| 5 | conventions: struct auto layout "MAY reorder" and is not stable | VBF needs a fixed rule | **R8-VBF-07** |
| 6 | conventions: `UpperCamelCase` type names in examples (`InterpError`, `TargetDescriptor`) versus the owner statement that Vetra code identifiers follow strict snake case | the 6-bit alphabet admits both; this set defines no casing | **R8-VBF-16** |
| 7 | targets list of ten has no RISC-V; the CLI `--target`, scaffolding manifest and compilation engine (`svec` to RVV) mention `riscv64` | lowering spec is a documented GAP | **R8-VBF-23** |
| 8 | `.virb` is described only as "LEB128, content-hashed" | no schema | **R8-VBF-01** |
| 9 | the compilation engine's auto-vectorization is listed among target-independent passes (Section 4.2) | VBF requires it to run after lowering | the pass is target-parameterized by `--mcpu`; the VBF producer skips it ([`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) Section 5) |
| 10 | VVM image format: `SIGNED` images rejected; signature chain **R6-VVM-06** | VBF has no `SIG`; the seal manifest signs | none: consistent with the seal set |
| 11 | CLI exit table reserves `6` for checkpoint integrity | not used for VBF | **R8-VBF-22**, **R8-VBF-26** |
| 12 | compilation engine `$tier` aliases | VBF only has tiers 0 to 5 | none (aligned) |
| 13 | engines document `@pure`, `@used`, `@hot` spellings pending (**R2-B4-17**) | VBF stores semantic flags | none |

# 3. Pending Conventions

| Id | Subject | Where |
| :--- | :--- | :--- |
| R8-VBF-01 | relation of the private `.virb` schema to VBF (one reader for both?) | [`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) |
| R8-VBF-02 | export of generic (uninstantiated) code; a generic profile of MIR | [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) |
| R8-VBF-03 | how the front end exposes target-dependent `$comptime` values to the emitter | [`7-target-independence-and-layout.md`](7-target-independence-and-layout.md) |
| R8-VBF-04 | block-level target conditionals (v1 outlines to function variants) | same |
| R8-VBF-05 | carrying move and drop facts so an independent re-check is possible | [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) |
| R8-VBF-06 | a dedicated VBF error enum and band in the registry | same |
| R8-VBF-07 | deterministic field order for `@repr(auto)` structs (descending alignment, ties by declaration) | [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) |
| R8-VBF-08 | typed data blobs (byte-order-neutral tables) | same |
| R8-VBF-09 | numbers of the design capability classes (network, process, foreign, environment) | same; depends on **R6-VVM-07** |
| R8-VBF-10 | `KERNEL` function flag and launch contract for device entry functions | same; [`14-lowering-to-backends.md`](14-lowering-to-backends.md) |
| R8-VBF-11 | rounding of `sdiv` and `srem` in the compilation engine | [`6-operation-set.md`](6-operation-set.md) |
| R8-VBF-12 | misaligned atomic access behaviour | same |
| R8-VBF-13 | operand typing of `buf.*`, `stmac.step`, `chan.*`, `routine.*` | same |
| R8-VBF-14 | rounding modes and `$fenv` environment operations | same |
| R8-VBF-15 | `$const_time` regions and `secret` qualification | same; [`21-security-considerations.md`](21-security-considerations.md) |
| R8-VBF-16 | (partly resolved by [`naming-and-identifiers.md`](../../conventions/naming-and-identifiers.md); open: R11-NAME-01..03) exact casing categories (strict snake case, `SCREAMING_SNAKE_CASE` for constants, spec-mandated names) and treatment of sigil-prefixed special names in the name tables | [`4-pools-types-and-symbol-tables.md`](4-pools-types-and-symbol-tables.md) Sections 3.5 and 3.7 |
| R8-VBF-17 | mangling of monomorphized instance names and the 255-symbol limit | same, Section 3.1 |
| R8-VBF-18 | byte layout of `DBGS` | [`8-debug-and-optional-sections.md`](8-debug-and-optional-sections.md) |
| R8-VBF-19 | byte-level structural type serialization for `typehash` and the interface hash | [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) |
| R8-VBF-20 | shared compression dictionaries, whole-file wrapper, delta form | [`11-compression-and-size-analysis.md`](11-compression-and-size-analysis.md) |
| R8-VBF-21 | registry of vendor section identifiers | [`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md) |
| R8-VBF-22 | exit statuses `65` and `67` for a VBF-aware VM tool; `vvm vbf-verify` | [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) |
| R8-VBF-23 | RISC-V lowering specification and target entry | [`14-lowering-to-backends.md`](14-lowering-to-backends.md) |
| R8-VBF-24 | VRE `lowering` component in the installed layout and slim profiles | [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) |
| R8-VBF-25 | `pkg.lock` hash for VBF-distributed dependencies | [`16-libraries-modules-and-linking.md`](16-libraries-modules-and-linking.md) |
| R8-VBF-26 | command names, options, JSON schema and exit mappings of the `vbf` tools | [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md) |

The pending ids of other sets that this set depends on: **R6-VVM-04** (multi-module packaging), **R6-VVM-05** (platform versioning), **R6-VVM-06** (signature chain, resolved by the seal set), **R6-VVM-07** (open native table), **R6-VVM-12** (module initializer), **R2-B4-17** (attribute spellings).

## 3.1 Ids of the DCVBF Set That Touch This Set

The recoverable sibling set [`../dcvbf/`](../dcvbf/1-overview-and-goals.md) keeps its own series `R10-DCV-nn` ([`../dcvbf/19-status-licensing-and-pending-conventions.md`](../dcvbf/19-status-licensing-and-pending-conventions.md) Section 2). Those that bear on VBF are cited here; none changes a rule of this set, which only gains the facts listed in Section 5.

| Id | Subject | Effect on this set |
| :--- | :--- | :--- |
| R10-DCV-01 | source tree node-kind registry and `ast_schema` ids | none (recovery sections only) |
| R10-DCV-02 | canonical formatter identity `fmt_ident` | none for VBF; the `vetra fmt` identity is a VDK item ([`../vdk/9-documentation-formatting-and-lint-tools.md`](../vdk/9-documentation-formatting-and-lint-tools.md)) |
| R10-DCV-07 | file extensions (`.dcvbf`, `.vc`, `.vcsr`, `.vrl`) | `.vbf` stays valid for a DCVBF module because the format identity is bit 12 |
| R10-DCV-12 | registration of `VcError` and `DcvbfError` bands | check 18 failures use `DcvbfError` ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 7) |
| R10-DCV-13 | CLI transcription | `vbf strip` refuses bit 12; `vbf lower` and `vbf verify` accept DCVBF ([`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md)) |

# 4. Build Order Suggestion

| Step | Deliverable | Depends on |
| :-: | :--- | :--- |
| 1 | name pool codec, `ULEB`/`SLEB`, container reader and hash checks, `vbf hash`/`inspect` | none |
| 2 | verifier checks 1 to 8 and `.vbfs` for declarations | step 1 |
| 3 | function bodies, checks 9 to 16, `dis`/`asm`, golden worked example | steps 1, 2 |
| 4 | canonical writer from a hand-built in-memory VIR; `canon`, `strip`, `diff` | step 3 |
| 5 | VM lowering (VBF to `.vmar`, integer subset) and the differential layer against the interpreter | step 3, the implemented interpreter |
| 6 | VBF emission from the compiler once VIR exists | the compilation engine's VIR |
| 7 | native lowering for x86-64 and AArch64; `link`; the rematerialization hook of the seal agent | step 6, the back ends, the seal set |

# 5. Edits Made to Other Documents

| Document | Edit |
| :--- | :--- |
| [`../0-index.md`](../0-index.md) | added a `vbf` section (planned file list and reading note) |
| [`../1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md) | added a short `vbf` subsection to the source-to-execution flow and the containment note |
| [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md), [`../vvm/4-loading-linking-verification-and-initialization.md`](../vvm/4-loading-linking-verification-and-initialization.md) | see-also lines |
| [`../vre/1-runtime-contents-and-installed-layout.md`](../vre/1-runtime-contents-and-installed-layout.md), [`../vre/2-launcher-command-line-and-environment.md`](../vre/2-launcher-command-line-and-environment.md), [`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) | see-also lines |
| [`../../engines/compilation-engine.md`](../../engines/compilation-engine.md), [`../../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) | see-also lines |

| [`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md), [`3-container-header-and-section-table.md`](3-container-header-and-section-table.md), [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md), [`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md), [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md) | reconciliation with the DCVBF set: folder links point at the DCVBF entry file, check 18 `recovery`, strip refusal, DCVBF accepted by `lower` and `verify`, kinds 48 to 57 link |

Not edited by this set: `docs/platform/seal/`, `docs/platform/vdk/`, `docs/cli/`, `docs/vetra/targets.md`, `docs/adv-math-calc`, anything under `vetra/` or `.dmp`.

# 6. What the Seal Documents Must Reflect

| # | Seal document | Required change |
| :-: | :--- | :--- |
| 1 | `3-container-format.md` tag `0011`, field `vbf_endian` | use the final encoding: `0` little, `1` big, **`2` not specialized** (the seal currently uses `0` for "not specialized"); `vbf_ptr_width` keeps `0` = not specialized |
| 2 | `7-rematerialization-transaction.md` cache key | the key input named `vbf_sha256` is the module's **`core_hash`** (`vbf_core_hash`) |
| 3 | `7-rematerialization-transaction.md` T5 | "the bytecode target (`vmar`) is the universal fallback" holds only for modules within the VM profile mask (file 2 Section 4, file 14) |
| 4 | `6-verification-pipeline-and-error-codes.md` V9 and V14 | rename "VBF `feature_flags`" to `required_features` (and mention `optional_features`); V14 order: container check first, then recompute `core_hash` and `full_hash`, compare three values, then the VBF verifier at the **safe** level; VBF rule ids are `Vnn.nn` ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md) Section 6) |
| 5 | `9-test-vectors-and-worked-example.md` | the placeholder payload may be replaced by the **real 297-byte VBF module** of [`18-worked-example.md`](18-worked-example.md) with `vbf_core_hash = bfff8e0c...1588`, `vbf_full_hash = 818a01c1...16a8`, `vbf_raw_size = 297`, `vbf_required_features = 0`, `vbf_ptr_width = 0`, `vbf_endian = 2`; the interface hash stays a placeholder until **R8-VBF-19** |
| 6 | `3-container-format.md` flags | no `SIG` section is added to VBF; the seal never needs to read VBF internals except `META.ptr_width`/`endian` and the header |
| 7 | `10-conformance-failure-modes-and-pending.md` R7-SEAL-07 | resolved by this set: sections, verify and lower entry points ([`13-verifier-rules-and-errors.md`](13-verifier-rules-and-errors.md), [`14-lowering-to-backends.md`](14-lowering-to-backends.md)), feature flags ([`3-container-header-and-section-table.md`](3-container-header-and-section-table.md) Section 7), version rules ([`12-versioning-and-compatibility.md`](12-versioning-and-compatibility.md)) |
| 8 | compression order | compress VBF sections **before** encryption (ciphertext is incompressible) |
| 9 | toolchain identity | VBF carries **no producer string**; the compiler build id belongs in the manifest only |
| 10 | debug payload | debug sections are in VBF kinds 32 and above; the seal's `DEBUG_SYMBOLS` section can instead carry a separate debug-only module that the seal binds with `vbf_full_hash` |
| 11 | file name of the VBF entry | `../vbf/1-overview-and-goals.md` (exists) |

# 7. What the VDK Documents Must Cover

| VDK file | Required content about VBF |
| :--- | :--- |
| `2-tool-catalog-and-command-line-reference.md` | the tools of [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md): `vetrac emit-vbf`, `--emit=vbf`, `vetra vbf inspect|verify|dis|asm|canon|strip|hash|link|diff|patch|lower|upgrade`; mark them PENDING until the CLI owner accepts **R8-VBF-26** |
| `3-compiler-pipeline-and-bytecode-generation.md` | the VBF writer between phases 8 and 9; the MIR-level profile; the VM lowering as a back end beside the native ones; relation to `.virb` |
| `4-assembler-linker-and-image-tools.md` | artifact kinds `.vbf` and `.vbfs` in the artifact table; `canon`, `strip`, `link`, `hash` as image-class tools for VBF; fuzz and reject-corpus practice for the VBF reader |
| `1-contents-and-installed-layout.md` | the standard library installed **as VBF** for cross-lowering (VDK) in addition to lowered objects; the VBF lowering component |
| `10-cross-compilation-and-target-matrices.md` | VBF as the second portable path (Section 9 currently says `.vmar` replaces cross-compilation); `--target` for `vetra vbf lower`; the RISC-V GAP (**R8-VBF-23**) |
| `12-bootstrap-and-reproducible-builds.md` | VBF output in the determinism gate (Stage 2 and Stage 3 must emit identical VBF); `core_hash` as an attestation input |
| `8-test-benchmark-and-fuzz-tools.md` | fuzz targets for the VBF reader, name pool decoder and `.vbfs` parser; the layers of [`20-conformance-and-test-plan.md`](20-conformance-and-test-plan.md) |
| `13-implementation-status-and-build-plan-modules.md` | a module for the VBF library, verifier and tools, and the build order of Section 4 |
| `14-jdk-comparison.md` | `jlink`/`jmod`-like role of `vbf link`; `javap` role of `vbf dis` |

# 8. Cross-Links

[`1-overview-and-goals.md`](1-overview-and-goals.md) · [`2-relation-to-vir-vmar-and-conversions.md`](2-relation-to-vir-vmar-and-conversions.md) · [`10-integrity-hashes-and-seal-binding.md`](10-integrity-hashes-and-seal-binding.md) · [`15-cross-platform-recompilation-procedure.md`](15-cross-platform-recompilation-procedure.md) · [`19-tooling-and-cli-commands.md`](19-tooling-and-cli-commands.md) · [`../seal/1-overview-goals-and-threat-model.md`](../seal/1-overview-goals-and-threat-model.md) · [`../0-index.md`](../0-index.md)
