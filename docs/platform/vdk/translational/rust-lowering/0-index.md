# LOWERING RUST TO VBF AND DCVBF (TRANSLATIONAL ENGINE): INDEX

- **NOTE**: Status **DESIGN** (add-only, documentation only). Nothing described in this folder is implemented. No program was compiled for this set, no listing or word was produced or checked by a tool, and no registry, VBF, DCVBF or error file was edited.
- **NOTE (refines)**: [`../../../../engines/translational-engine.md`](../../../../engines/translational-engine.md) Section 26.5 (Rust, `$lang: "rust"`, `lang_id` 5) stays normative for the **base profile**. This set extends it end to end. Points where it differs or where sources disagree are listed in [`13-gaps-proposals-requirements-and-open-questions.md`](13-gaps-proposals-requirements-and-open-questions.md) Section 13.3.
- **NOTE (64-bit words, owner rule)**: every VBF word is `[classifier bits 63:56 | header bits 55:32 | payload or index bits 31:0]`, upper 32 bits header, lower 32 bits payload or index. Registry words are reused; everything else is a **pending** proposal ([`9-words-vbf-emission-and-dcvbf-recovery.md`](9-words-vbf-emission-and-dcvbf-recovery.md)).
- **NOTE (numbers)**: the operation sub-domain `0x0105` of classifier `0x20` and the error band `E1-2500..E1-2579` are **proposals**. Both await **one shared cross-language scheme** that this set and the sibling lowering sets should be renumbered into.

## Baseline (observed on the development host, 2026-12-03)

| Item | Value |
| :--- | :--- |
| `rustc` / `cargo` | `rustc 1.98.1 (48a229cea 2026-09-01)`, `cargo 1.98.1 (797e8a9bc 2026-08-05)` |
| installed toolchain components | `rustc`, `cargo`, `clippy`, `rustfmt`, `rust-docs`, `rust-std` for several targets; **no `rustc-dev`, no `rust-src`** |
| host `cfg` | `x86_64`, little endian, `panic="unwind"`, atomics 8, 16, 32, 64 and pointer width (no 128 in the stable `cfg` list) |
| editions in scope | 2021 and 2024 |
| `lang_id` / `tool_id` | 5 / 4 (`rustc`) |
| runtime import namespace | `0x46525405` |

## State of the repository (read, not run)

| Component | What was seen |
| :--- | :--- |
| `vetra/vdk/tools/vetrac/translational/core.vtra` | a stub bridge: `translate_foreign_to_vbf` returns success for any non-empty text and emits only one `0x04` word; `compile_foreign_unit` returns the single byte `0xC3`; no Rust front end |
| `vetra/vdk/tools/vetrac/compl/bytecode/compiler.vtra` | compiles **Vetra** source; its VBF writer states that it writes sections `META` and `VIRB` (kind 21, provisional) "until the SSA FLOW form exists"; feature constants include `EH`, `ATOMIC`, `VECTOR`, `DCV`. No `PGLM`, `FTYP` or `FRIT` writer was found by text search |
| Rust-related library sources | Vetra-written parity libraries such as `_base/container/ds/polyglot/rust_go_std.vtra` and `_base/algorithm/polyglot/rust_iter_slice.vtra`; their equivalence with Rust was not tested here |

## The shape in one picture

```text
 Rust crate sources + Cargo.lock + vendored crates + pins
        |  (1) pinned rustc, sandboxed, no network: parse, macro expansion, type check,
        |      trait solving, borrow check, drop elaboration, coroutine transform, const evaluation
        v
 MIR facts, one instance at a time: bodies, layouts, ABIs, vtables, constant allocations
        |  (2) Vetra-written lowering
        v
 SSA block graph with block parameters
        |  (3) canonical writer: 64-bit word run <-> section bytes
        v
 VBF core (META IMPI TYPS CNST DATA ENTY EXPT FLOW INST) + PGLM FTYP FRIT (FPAY EMHT)
        |  (4) recoverable build only
        v
 DCVBF recovery (RFBL RFMP RFNM RFRC RINS, DBGL, SRCH, MACX)
```

## Documents

| File | Content |
| :--- | :--- |
| [`1-pipeline-front-end-and-profiles.md`](1-pipeline-front-end-and-profiles.md) | input choice (source, HIR, MIR, LLVM IR) and why, pipeline, provider, invocation, profiles |
| [`2-crates-modules-features-build-scripts-and-macros.md`](2-crates-modules-features-build-scripts-and-macros.md) | crates, modules, visibility, cargo features, `cfg`, build scripts, declarative and procedural macros, build-time security rules |
| [`3-types-layout-and-values.md`](3-types-layout-and-values.md) | every type, layout, niche, DSTs, numeric semantics |
| [`4-ownership-borrows-lifetimes-drops-and-panics.md`](4-ownership-borrows-lifetimes-drops-and-panics.md) | MIR places and statements, ownership, borrows, lifetimes, drops, panics, unwinding |
| [`5-generics-traits-closures-enums-patterns-and-iterators.md`](5-generics-traits-closures-enums-patterns-and-iterators.md) | monomorphisation, traits, `dyn`, closures, enums, `match`, iterators, MIR operation table |
| [`6-async-threads-atomics-and-memory-model.md`](6-async-threads-atomics-and-memory-model.md) | `async`, futures, wakers, threads, atomics, memory orderings |
| [`7-unsafe-assembly-ffi-abi-and-const-evaluation.md`](7-unsafe-assembly-ffi-abi-and-const-evaluation.md) | `unsafe`, raw pointers, inline assembly, intrinsics, FFI, ABI, constants and statics |
| [`8-standard-library-mapping.md`](8-standard-library-mapping.md) | `core`, `alloc`, `std` on `vetra/vdk/vre/vlib`, runtime imports, what is missing |
| [`9-words-vbf-emission-and-dcvbf-recovery.md`](9-words-vbf-emission-and-dcvbf-recovery.md) | 64-bit words, pending rows, collision check, sections, DCVBF records, what cannot be recovered |
| [`10-diagnostics-security-and-determinism.md`](10-diagnostics-security-and-determinism.md) | error band, threat model, determinism, caching |
| [`11-verification-and-conformance.md`](11-verification-and-conformance.md) | verification, differential testing, conformance test plan |
| [`12-worked-examples.md`](12-worked-examples.md) | source to listing to words (hand constructed, unverified) |
| [`13-gaps-proposals-requirements-and-open-questions.md`](13-gaps-proposals-requirements-and-open-questions.md) | gaps, proposals, disagreements, requirement ledger, open questions |

## Decisions (default taken)

| Id | Decision |
| :-: | :--- |
| RSD-01 | Lowering starts from **MIR** after borrow checking and drop elaboration, never from source text or HIR (file 1). |
| RSD-02 | Two profiles. `base`: engine 26.5 with the stable textual MIR dump. `full` (**PROPOSED**): monomorphic MIR facts from an exporter over the compiler's public MIR interface; blocked on RSQ-01. |
| RSD-03 | Generics are fully monomorphised; no template body enters core. |
| RSD-04 | Layout is taken from the pinned `rustc` for one explicit target and reproduced exactly; Vetra never recomputes a `repr(Rust)` layout. |
| RSD-05 | The lowering follows MIR for overflow and check behaviour; it adds no check that MIR lacks and removes none. |
| RSD-06 | No `noalias`, `nonnull` or range assertion is written from Rust facts by default (they are assertions in VBF, and `unsafe` code can break them). |
| RSD-07 | Build scripts and procedural macros are refused in `base`; `full` admits them only by a hash-pinned allow list in a sandbox. |
| RSD-08 | Inline assembly is refused in portable output; the only route is an explicit sealed native payload. |
| RSD-09 | Output uses the 64-bit word format; error enum `RustLoweringError` `E1-2500..E1-2579` (proposed). |

## Terms

| Term | Meaning |
| :--- | :--- |
| MIR | the mid-level intermediate representation of `rustc`: a control flow graph of basic blocks over typed places |
| instance | one function or drop glue with all generic arguments fixed |
| facts | the data about an instance that the lowering reads: body, local types, layouts, ABI, vtables, constant allocations, spans |
| accept / refuse | lowered with stated semantics / translation stops with an error and writes no module |
| level | L0 `abi_stub`, L1 `typed_core`, L2 `runtime_assisted`, L3 `sealed_payload` (engine 23.1) |
| unverified | constructed by hand; no tool has checked it |

## References

| Reference | Use |
| :--- | :--- |
| The Rust Reference, `doc.rust-lang.org/reference` | language semantics, type layout, behaviour considered undefined |
| `core::sync::atomic` module documentation | memory orderings (stated there to follow the C++20 model) |
| The `rustc` development guide, `rustc-dev-guide.rust-lang.org` | MIR, monomorphisation, drop elaboration |
| The Cargo Book, `doc.rust-lang.org/cargo` | features, build scripts, vendoring, lock files |

These references were **not** re-fetched while writing this set; statements about `rustc` behaviour that the repository does not record are from prior knowledge and must be confirmed by the first probe (RSQ-14).
