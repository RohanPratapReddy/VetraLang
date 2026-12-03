# 13. GAPS, PROPOSALS, DISAGREEMENTS, REQUIREMENTS AND OPEN QUESTIONS

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md).

# 13.1 Gaps

| Id | Gap |
| :-: | :--- |
| RSG-01 | no Rust front end, no polyglot section writer and no `FLOW` writer exist in the compiler that was read |
| RSG-02 | VBF has no arithmetic operation that yields the overflow bit without trapping |
| RSG-03 | VBF has no trap reason for panic or abort |
| RSG-04 | VVM `EXC` unwinding is design only |
| RSG-05 | VBF has no compiler-only fence and no spin hint |
| RSG-06 | VBF has no pointer provenance; `inttoptr` under tagged pointer lowerings is unspecified |
| RSG-07 | VBF has no thread-local storage, no portable assembly, no target-feature region |
| RSG-08 | library gaps of file 8.2; the std ledger is not measured against the current library |
| RSG-09 | `routine.spawn` and `chan.*` are still pending typing |
| RSG-10 | no word for most VBF operations and no operand word rule; 16-bit block and uid fields; pools have no word form |
| RSG-11 | no section kind stores a word run; hashes are defined on section bytes |
| RSG-12 | `DBGS` layout and the encryption of recovery sections are not available to this lowering |
| RSG-13 | MIR is target specific; no portable module |
| RSG-14 | `rustc` offers no stable, complete, monomorphic MIR export to non-Rust consumers |

# 13.2 Proposals

| Id | Proposal | Where |
| :-: | :--- | :--- |
| RSP-01 | sub-domain `0x0105` mirror and record heads (pending rows) | 9.4 |
| RSP-02 | one shared sub-domain and one operand word rule for all translators | 9.4, 9.5 |
| RSP-03 | `RustLoweringError` `E1-2500..E1-2579` | 10.2 |
| RSP-04 | `RFRC` items `0x26` to `0x2D` for `lang_id` 5 | 9.7 |
| RSP-05 | runtime imports `rt_id` `0x0100` to `0x0108` | 8.4 |
| RSP-06 | `PGLM` dialect codes for editions 2021 and 2024 | 9.6 |
| RSP-07 | VBF additions: overflow-flag results, a panic trap reason, compiler fence | 13.1 |
| RSP-08 | allow-list rows for build-time code in the pin file | 2.5 |
| RSP-09 | `full` profile with the MIR exporter | 1.2 |

# 13.3 Disagreements between sources (recorded, not repaired)

| Id | Disagreement | Default taken |
| :-: | :--- | :--- |
| RSX-01 | engine 26.5.1 requires monomorphic MIR; 26.5.2 names `--emit=mir`, which prints generic functions generically (from knowledge, not probed) | profiles of 1.2 |
| RSX-02 | engine 26.5.1 says iterator chains are already fused in MIR; MIR does not guarantee that | 5.5 |
| RSX-03 | engine 24.2 gives minimum `rustc` 1.78, 26.5.2 gives 1.85 | 1.85 for edition 2024 |
| RSX-04 | engine 26.5.1 lists proc macros and `build.rs` as refused; 26.5.7 allows an allow-listed vendored crate with a build script | refused in `base`, allow list in `full` |
| RSX-05 | engine 26.5.3 maps panic to a trap of an "abort class"; the VBF trap table names none | `unreachable` after recording |
| RSX-06 | `translational/core.vtra` numbers Rust as `ForeignLanguageId` 2; the VBF registry `lang_id` is 5 | 5 |
| RSX-07 | `lower_foreign_0x04_word` places the language at word bit 44; the header table places it at bits 47:42 | table |
| RSX-08 | the compiler writes function section kind 21 (`VIRB`, provisional); the GPU addendum of VBF 32 assigns kind 21 to `GPUM` | none needed here |
| RSX-09 | sibling sets differ in operand words (Java offsets by one, C uses `0x21` words and 30-bit groups, JavaScript, Go and Python use raw fields) | 9.5 |
| RSX-10 | sibling sets count 5005 registry words; the registry read for this set has 5193 rows and a sub-domain `0x0004` | current file |

# 13.4 Requirement ledger

| Id | Requirement | Where | Status |
| :-: | :--- | :--- | :-: |
| RSL-001 | provider presence, hash pins, offline | 1.4 | design |
| RSL-002 | MIR input, profiles | 1.2 | design |
| RSL-003 | crates, lock file, features, `cfg` | 2.1 to 2.3 | design |
| RSL-004 | build-time code security | 2.5 | design |
| RSL-005 | types and exact layout | 3 | design |
| RSL-006 | ownership, borrows, drops | 4.1 to 4.3 | design |
| RSL-007 | checks, panics, unwinding, boundary | 4.4 to 4.6 | design |
| RSL-008 | monomorphisation, traits, `dyn`, closures, patterns, iterators | 5 | design |
| RSL-009 | async, threads, atomics, memory model | 6 | design |
| RSL-010 | unsafe, assembly, FFI, constants | 7 | design |
| RSL-011 | library mapping and missing list | 8 | design |
| RSL-012 | words, sections, recovery | 9 | design |
| RSL-013 | diagnostics, security, determinism | 10 | design |
| RSL-014 | verification and tests | 11 | design |

# 13.5 Open questions

| Id | Question | Default |
| :-: | :--- | :--- |
| RSQ-01 | May the MIR exporter be written in Rust as part of the external provider, with the components and feature gates it needs? Without it only the narrow `base` profile is possible | `base` only until ruled |
| RSQ-02 | Translate `core`, `alloc`, `std` from the sysroot, or map to Vetra libraries? | translate, with overlays |
| RSQ-03 | One shared word sub-domain and operand rule for all languages? | `0x0105` until then |
| RSQ-04 | Confirm error band `E1-2500..E1-2579` or give a shared scheme | as proposed |
| RSQ-05 | Write `noalias`/`nonnull` for crates without `unsafe`? | no |
| RSQ-06 | Add a panic trap reason to the VVM table? | use `unreachable` |
| RSQ-07 | Add overflow-flag results to VBF? | bit formulas |
| RSQ-08 | May Rust threads share routine workers? | one worker per thread |
| RSQ-09 | Is the sealed native route for assembly acceptable at all in release units? | off unless a policy flag |
| RSQ-10 | Should DCVBF store vendored dependency sources? | no, identity and checksum |
| RSQ-11 | Multi-target modules through variant sets? | one target per module |
| RSQ-12 | State in the VBF memory model that back ends introduce no new stores | requested |
| RSQ-13 | Allow any procedural macro in `base` (common derives are everywhere)? | no |
| RSQ-14 | Who runs the first probe that confirms the `rustc` behaviour assumed here (dump completeness, public MIR interface, sysroot MIR availability) on the pinned toolchain? | before any implementation |
