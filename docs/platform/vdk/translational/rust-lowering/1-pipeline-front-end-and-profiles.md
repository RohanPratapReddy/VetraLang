# 1. PIPELINE, FRONT END CHOICE AND PROFILES

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md).

# 1.1 Input choice

| Candidate input | What a Vetra lowering would still have to do | Stability | Verdict |
| :--- | :--- | :--- | :--- |
| **source text** | all of the front end: lexing, macro expansion (including running procedural macros), name resolution, type inference, trait solving, borrow checking, drop elaboration, `match` compilation, coroutine transform, constant evaluation, layout | source language is stable | **rejected**: this is a second Rust compiler, and any difference from `rustc` is a silent miscompile. Kept only as the text recorded in DCVBF |
| **HIR** (high-level IR) | still generic, still has `match`, `?` partly sugared, no drop placement, no coroutine state machine; type results and borrow results are side tables | compiler internal; dumps need nightly flags | **rejected**: most of the semantic work remains |
| **MIR** (after borrow check and drop elaboration) | SSA construction, monomorphisation if the facts are generic, mapping of places, calls and unwind edges | compiler internal; textual dump accepted by stable `rustc` but with no format promise; a public API exists but needs compiler-internal components | **chosen** (RSD-01) |
| **LLVM IR** | read LLVM text, replace `poison`, `undef` and flag-based semantics by defined ones, recover Rust types from debug data | depends on the LLVM version inside `rustc` | **rejected as input**; usable as a differential oracle (file 11) |

Reasons for MIR: (1) the pinned `rustc` stays the only judge of type, trait and borrow correctness; (2) control flow, drops, unwind edges, bounds checks, overflow checks and coroutine states are already explicit, and VBF is also a block graph with explicit unwind edges; (3) MIR operations have defined meanings or are explicit undefined behaviour, which can be mapped to a defined VBF result one by one; (4) engine Section 26.5 already requires it.

# 1.2 How MIR facts reach the lowering

| | Route T: textual dump (`--emit=mir`) | Route A: exporter over the public MIR interface (`rustc_public`, formerly "stable MIR") |
| :--- | :--- | :--- |
| toolchain | stable `rustc` | needs the `rustc-dev` component and compiler-internal feature gates; neither is on the host (index baseline) |
| bodies | the compiled crate only; generic functions appear **generic** | monomorphic instances, with instance resolution for trait calls |
| layouts, ABIs, vtables, drop glue | not complete in the dump | available as queries |
| format | text meant for people; may change in any release | typed API; also still evolving |
| language of the extra tool | none | the exporter must be written in Rust, which conflicts with the Vetra-only rule for product code unless the owner treats it as part of the external provider (RSQ-01) |

These properties are stated from knowledge of `rustc` and were not probed on this host.

**Consequence.** Engine 26.5.1 asks for monomorphic MIR and 26.5.2 names `--emit=mir`. The two do not fit for generic code. Defaults taken (RSD-02):

| Profile | Input | Coverage | Level |
| :--- | :--- | :--- | :--- |
| `base` | Route T, one hash-pinned `rustc`, a dump grammar recorded per pinned version | functions of the block crate; generics declared in the block crate when every trait call resolves to an impl in that crate (Vetra-side substitution); library calls only through the closed table of file 8; layouts of `repr(C)`, primitives and probe-confirmed types | engine 26.5.1 |
| `full` (**PROPOSED**) | Route A exporter, pinned together with the toolchain | whole program: every reachable instance, `core`, `alloc` and translatable `std` | L1 and L2; L0 and L3 residue |

In `base` an unknown line of the dump is a refusal, never a guess (`ERR_TRANSLATE_RUST_MIR_FORMAT_UNRECOGNIZED`). Layout facts that the dump lacks are obtained by a generated probe crate that stores `size_of`, `align_of` and `offset_of!` values in a static byte array of an object file that is read but never executed. Private fields cannot be probed from outside the crate; such a type is refused.

# 1.3 Pipeline

| Stage | Done by | Output | Failure |
| :-: | :--- | :--- | :--- |
| 1 discover | engine | provider path, version, hash | `ERR_TRANSLATE_FRONTEND_MISSING`, `..._HASH_MISMATCH` |
| 2 resolve | engine reads `Cargo.toml`, `Cargo.lock`, vendor tree | crate graph, features, `cfg` set | `ERR_TRANSLATE_OFFLINE_ARTIFACT_MISSING`, E1-2504, E1-2505 |
| 3 build-time code | sandbox (file 2), `full` only | build script outputs, expanded macros | E1-2508 to E1-2513 |
| 4 front end | pinned `rustc` per crate, argument vector | diagnostics, metadata, MIR facts | E1-2503 |
| 5 collect instances | `base`: Vetra; `full`: exporter | ordered instance list from the roots | E1-2525, E1-2526 |
| 6 lower | Vetra, one instance at a time | SSA graph, type and constant rows | E1-2520 to E1-2538 |
| 7 emit | canonical writer | word run and section bytes | E1-2539 |
| 8 recover | writer, recoverable build only | DCVBF records | E1-2540 |
| 9 verify | VBF verifier incl. check 19 | accepted module | `E9467` |

No stage keeps a foreign syntax tree; stage 6 reads and discards one instance at a time (engine Section 0 and 23).

# 1.4 Provider and invocation

| Item | Rule |
| :--- | :--- |
| provider | `rustc` (`tool_id` 4). The pin must resolve to the toolchain binary under the sysroot, **not** to a `rustup` proxy such as `~/.cargo/bin/rustc`: a proxy can be redirected by a `rust-toolchain` file |
| minimum version | 1.85 for edition 2024 (engine 26.5.2; the provider table of 24.2 says 1.78, see 13.3) |
| hash pin | `sha256` of `rustc`, of its driver library and of the sysroot libraries used |
| cargo | used only to read metadata and to vendor, offline and frozen. **`cargo build`, `cargo check` and `cargo run` are never invoked**: all of them run build scripts. The engine starts `rustc` itself, crate by crate |
| arguments | `--edition`, `--crate-name`, `--crate-type`, `--target`, `--cfg` and `--check-cfg` from the resolved features, `--extern` with vendored artifacts, `--remap-path-prefix`, `-C panic=`, `-C overflow-checks=`, `-C debug-assertions=`, `-C codegen-units=1`, `-C debuginfo=0` |
| environment | explicit, empty by default; `LC_ALL=C`, `SOURCE_DATE_EPOCH=0`; `RUSTFLAGS`, `RUSTC_WRAPPER`, `RUSTC_BOOTSTRAP` and `CARGO_*` of the caller are ignored |
| optimisation | MIR is taken with MIR inlining disabled by default (`-C opt-level=0`), so that spans and instance boundaries stay stable; the VBF back end optimises. A release build may raise it, and the level enters the cache key |
| linking | none: the engine never asks `rustc` to link, except for sealed L0 payloads (file 7) |

# 1.5 Build profile mapping

| Vetra profile | `overflow-checks` | `debug-assertions` | panic strategy | VBF effect |
| :--- | :-: | :-: | :--- | :--- |
| `$dev` | on | on | by `$panic` | MIR `Assert` terminators are present and lowered |
| `$release` | off | off | by `$panic` | wrapping operations |
| `$overflow <- trap` | on | profile | any | checks in release |
| `$panic <- trap` | any | any | `abort` | no `EH` feature |
| `$panic <- result` (default of a block with a handler) | any | any | `unwind` | feature `EH`, boundary converts to `Err` |

# 1.6 Units and roots

| Unit | Roots |
| :--- | :--- |
| inline block (`$lang_block`, `$kind <- "body"`) | the block wrapped in a generated function whose parameters are the captures |
| declaration block | the exported items named by `get` and every `pub extern` item |
| crate, library | public non-generic items; generic items only at requested instances |
| executable | `main` and the statics it reaches |

A block is wrapped into a generated shim crate; the shim text is deterministic, is hashed into `PGLM`, and its lines are marked as generated in `RFNM` (flag bit 2).
