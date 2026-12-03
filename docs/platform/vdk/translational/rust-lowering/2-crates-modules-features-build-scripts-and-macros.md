# 2. CRATES, MODULES, CARGO FEATURES, BUILD SCRIPTS AND MACROS

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). This file carries the **security rules** for code that runs at build time.

# 2.1 Crates

| Topic | Rule |
| :--- | :--- |
| crate instance | identified by (name, version, source checksum, feature set, `cfg` set, target, profile, pin set); two instances of one name are two crates |
| lock file | `Cargo.lock` is required and read as data; every vendored file is checked against the recorded checksum (E1-2504, E1-2505) |
| dependency sources | only the unit's `vendor/` tree (engine 24.7); no registry, git or path outside the unit |
| module mapping | `base`: one VBF module per block. `full`: one module per final artifact (closed world), or one per library crate with `IMPI` imports between them |
| cross-crate generics | the instance belongs to the module that requests it; equal instances are merged at link by canonical instance hash |
| `dylib`, `cdylib`, `proc-macro`, `staticlib` kinds | `cdylib` and `staticlib` roots become `ABI_C` exports; `proc-macro` crates are build-time code (2.4) and are never lowered into the module; Rust `dylib` is refused |
| global items | exactly one `#[global_allocator]`, `#[panic_handler]` and `#[alloc_error_handler]` in the closed graph; they replace the corresponding runtime rows (file 8) |
| `no_std`, `no_core` | `no_std` accepted; `no_core` refused |

# 2.2 Modules, paths, visibility

| Source | Lowering |
| :--- | :--- |
| `mod`, files, `#[path]` | erased: MIR facts name items by definition; `#[path]` must stay inside the unit view |
| `use`, re-exports, globs | resolved by `rustc`; recorded only as `RFRC` common item `0x06` (import origin) |
| `pub`, `pub(crate)`, `pub(in ..)`, private | enforced by `rustc`; core keeps only `EXPT` for exported roots; the spelling goes to `RFNM.vis` and `RFRC` `0x08` |
| names | VBF core holds no name; the v0 or legacy symbol is kept as the mangled string of `RFNM` |
| attributes | semantic ones (`repr`, `inline`, `cold`, `no_mangle`, `export_name`, `track_caller`, `must_use`, `target_feature`) are consumed by `rustc` or by file 7; the text list is `RFRC` `0x04` and `0x20` |
| `#[test]`, `#[cfg(test)]` | absent unless the unit builds a test artifact |

# 2.3 Features, `cfg` and editions

| Topic | Rule |
| :--- | :--- |
| feature resolution | computed by the pinned cargo's resolver on the frozen lock file; the result (crate, sorted features) is an explicit input of every `rustc` call and of the cache key |
| additivity | features unify per build; the engine records the unified set and refuses a unit that demands two incompatible sets of one instance (E1-2507) |
| `cfg(target_*)` | taken from the **requested target**, never from the host |
| `cfg(feature)`, custom `--cfg` | from the resolver, the block property and allowed build script output |
| editions | 2021 and 2024 for block text; a vendored dependency of an older edition is compiled by `rustc` under its own edition and recorded |
| unstable features | `#![feature(..)]` is refused in every crate (E1-2523), except in the pinned sysroot itself |
| consequence | code removed by `cfg` does not exist in the module; only DCVBF block text still shows it |

# 2.4 Code that runs at build time

| Kind | Where it runs | What it can do without a sandbox |
| :--- | :--- | :--- |
| build script (`build.rs`) and its build dependencies | its own process, before the crate | anything the user can: files, network, processes; chooses `cfg`, environment values, linker inputs and generated source |
| procedural macro (derive, attribute, function-like) | **inside the compiler process** | the same, with direct access to the compiler's memory and outputs |
| declarative macro (`macro_rules!`) | compiler's expander | pure token rewriting; no code runs; can only exhaust time and memory |
| constant evaluation (`const`, `static`, `const fn`) | compiler's interpreter | cannot reach the host; can exhaust time and memory |
| `include!`, `include_str!`, `include_bytes!`, `env!`, `option_env!` | compiler | reads host files and environment values into the artifact |
| linker, `-C linker`, `runner`, `rustc-wrapper` from configuration files | spawned by cargo or `rustc` | arbitrary programs |

Type checking alone is **not** safe: expanding a crate that uses a procedural macro runs that macro.

# 2.5 Security rules (normative for this design)

| Id | Rule | Error |
| :--- | :--- | :--- |
| RS-SEC-01 | `base`: a build script or a procedural macro anywhere in the graph refuses the translation, including built-in-looking ecosystem derives | E1-2508, E1-2509 |
| RS-SEC-02 | `full`: each one needs an allow-list row in the pin file: crate name, version, `sha256` of the whole vendored source and of its build dependencies, and the granted outputs. Any change invalidates the row | E1-2510 |
| RS-SEC-03 | every `rustc` process of a graph that contains such code runs in a sandbox: no network, no process creation beyond the compiler's own, read-only view of unit, vendor tree and sysroot, write access only to the output directory, no home directory, explicit environment, time and memory limits. If the host cannot provide it the translation is refused under `--untrusted` (`ERR_TRANSLATE_SANDBOX_REQUIRED`) | E1-2511 |
| RS-SEC-04 | the allow list is written by a human in the unit; the tool never adds a row by itself | - |
| RS-SEC-05 | build script directives are parsed against a closed set: `rustc-cfg`, `rustc-check-cfg`, `rustc-env` (allow-listed names), `rerun-if-changed`, `rerun-if-env-changed`, `warning`. `rustc-link-lib`, `rustc-link-search`, `rustc-link-arg`, `rustc-flags` and unknown keys are refused unless declared in the pin row | E1-2513 |
| RS-SEC-06 | generated files in the output directory are hashed; a second run must give the same bytes | E1-2512 |
| RS-SEC-07 | probes for host tools (C compiler, `pkg-config`) by build scripts fail, because the sandbox holds no such tool unless pinned | E1-2511 |
| RS-SEC-08 | `.cargo/config`, `.cargo/config.toml`, `rust-toolchain` and `rust-toolchain.toml` inside the unit or the vendor tree are refused, not merged | E1-2506 |
| RS-SEC-09 | `include*!` resolves only inside the unit view; `env!` and `option_env!` see only the explicit environment of the pin row | E1-2514 |
| RS-SEC-10 | macro recursion limit, expansion size and constant evaluation steps are bounded by engine limits that a `#![recursion_limit]` cannot raise past | E1-2515 |
| RS-SEC-11 | build-time code of a vendored crate never runs during a **recovery** or a cache hit: outputs are reused from the hashed cache; recovery only reads stored bytes | - |
| RS-SEC-12 | a module built with allow-listed build-time code records each row in `RFRC` and sets the `PGLM` block level at least L2, so that a policy can reject it | - |
| RS-SEC-13 | native libraries linked by a crate (`#[link]`) must be named in the pin set; there is no lookup by a runtime string (PGX-3) | E1-2541 |

A sandbox limits what build-time code can reach; it does **not** make the produced code trustworthy. A hostile macro can emit hostile source. The allow list is a statement that a human accepted that crate.

# 2.6 Macros in the output

| Topic | Rule |
| :--- | :--- |
| core | only expanded code exists; no macro entity, no token stream |
| spans | an instruction from an expansion maps to the invocation site in `RFMP`; `MACX` gives the definition |
| recovery | the block text is the **pre-expansion** source, so macro invocations are recovered as written; `RFRC` common `0x03` names the macro, proposed item `0x26` records kind, definition crate and expansion hash |
| hygiene | resolved by `rustc`; the lowering sees only distinct definitions |
| `asm!`, `format_args!`, `panic!`, `vec!` | built-in macros expand to MIR calls or assembly; assembly follows file 7, formatting follows file 8 |
