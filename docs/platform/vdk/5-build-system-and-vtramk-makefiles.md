# VDK: BUILD SYSTEM (`vetra make`, `.vtramk` MAKEFILES, PROFILES, CACHE AND HERMETIC BUILDS)

- **NOTE**: This file describes the build system of the VDK as a product: the `.vtramk` build file format, the `vetra make` driver, the relation to `registrar.pkg.yml` and build profiles, the content-addressed build database, hermeticity, scheduling, and the reproducibility contract. The normative text is [`../../cli/vetra-makefile-and-build-system.md`](../../cli/vetra-makefile-and-build-system.md) ("the makefile document"); this file **cross-references and does not redefine** its flag tables, its `$mk_*` DSL reference or its error list. It adds the platform view: where the build system sits in the kit, what is implemented, what is pending, and the JDK comparison (Maven and Gradle).
- **NOTE (status marks)**: **IMPLEMENTED** = built under `vetra/`; **DOCUMENTED** = specified, not built (`vetra/cli/src/cmd_makefile.vtra` does not exist; the root `vetra/build.vtramk` exists as an empty file); **PLATFORM** = defined by this set; **PENDING CONVENTION** = a proposal marked as such by the makefile document (`R2-A3-nn`) or by this set (`R6-VDK-nn`).
- **NOTE (spelling)**: the build file extension is `.vtramk`, the command `vetra make`; the plan text that says `vetra.mk` means this (plan 7, terminology note).
- **NOTE (rules)**: `.vtramk` examples are shown in `text` fences because Phase-0 `__mk_*__` names exceed the 12-character width law for ordinary Vetra fences in some cases; the `$mk_*` constructs themselves are Vetra syntax.

# 0. STREAMING AND ASYNC BUILDS

**Decision (default).** `vetra make` drives the streaming compiler ([compilation-engine](../../engines/compilation-engine.md) section 0): targets compile as async jobs keyed by function hash, not whole-file ASTs. The build cache is content-addressed per function (key: declaration token digest, callee signature hashes, compiler id, flags), so an edit re-lowers only the changed declaration and its signature dependents. `.vtramk` gains add-only keys: `async_compile` [`true`], `compile_threads` [cores minus one], `jit_tier` [`auto`]. Hermetic builds stay deterministic: output order is by function hash, and `--async-compile=off` yields the single-task reference result; both must produce byte-identical images.


## Table of Contents

0. [STREAMING AND ASYNC BUILDS](#0-streaming-and-async-builds)
1. [Role and Position](#1-role-and-position)
2. [Inputs: Manifest, Profiles and Build File](#2-inputs-manifest-profiles-and-build-file)
3. [Phase-0 Controls of a `.vtramk`](#3-phase-0-controls-of-a-vtramk)
4. [The `$mk_*` Language](#4-the-mk_-language)
5. [Variables, Rules, Automatic Variables, Functions](#5-variables-rules-automatic-variables-functions)
6. [Driver: Flags, Discovery, Exit Statuses](#6-driver-flags-discovery-exit-statuses)
7. [Build Database, Cache and ECC](#7-build-database-cache-and-ecc)
8. [Hermeticity, Sandbox and Reproducibility](#8-hermeticity-sandbox-and-reproducibility)
9. [Discovered Dependencies](#9-discovered-dependencies)
10. [Scheduling, Pools and the Jobserver](#10-scheduling-pools-and-the-jobserver)
11. [Presets, Install Rules and Packaging Hooks](#11-presets-install-rules-and-packaging-hooks)
12. [`vetra build` Versus `vetra make`](#12-vetra-build-versus-vetra-make)
13. [Build Graph of the Workspace](#13-build-graph-of-the-workspace)
14. [Diagnostics: `ERR_MK_*`](#14-diagnostics-err_mk_)
15. [Incremental Rebuild Semantics](#15-incremental-rebuild-semantics)
16. [Comparison With Other Build Systems](#16-comparison-with-other-build-systems)
17. [Implemented Versus Design](#17-implemented-versus-design)
18. [Testing the Build System](#18-testing-the-build-system)
19. [Pending Conventions](#19-pending-conventions)
20. [Cross-Links](#20-cross-links)

---

# 1. Role and Position

The build system turns a workspace into artifacts by evaluating a DAG of rules whose nodes are keyed by **content hashes**, not timestamps. It is the VDK counterpart of `make`, `ninja`, `cargo`, Maven and Gradle at once: `.vtramk` is the explicit build file (make or ninja role); `registrar.pkg.yml` is the declarative manifest (Cargo.toml or pom.xml role); `vetra build` is the package-aware convenience driver (`cargo build`, `mvn package`).

| Layer | File | Tool | Role |
| :--- | :--- | :--- | :--- |
| declarative | `registrar.pkg.yml`, `pkg.lock` | `vetra pkg`, `vetra build` | packages, dependencies, targets, profiles |
| imperative DAG | `build.vtramk`, `VetraMakefile.vtramk`, `*.vtramk` | `vetra make` | custom rules, codegen, cross builds, install, release steps |
| compilation | `.vtra` | `vetrac compile`, `vetra build` | one unit or one package |

The makefile document states the execution class: every driver operation is `ASYNC` (the driver is a `$routine`; each rule becomes a `$handle[RuleOutcome]` on the `$worker_pool`); the only `SYNC-GATE` operations are the atomic build-journal page commit, the atomic output rename and the constant-time per-page ECC verification of a cache hit. The driver is a native static program, not a JVM-like daemon: "no warm JVM exists to keep alive".

---

# 2. Inputs: Manifest, Profiles and Build File

## 2.1 The manifest `registrar.pkg.yml`

Key reference: [`../../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) Section 1.2. Build-relevant keys: `$targets` (`$lib`, `$bin`, `$examples`, `$tests`, `$benches`, `$fuzz`, `$kernels`, `$cdylib`, `$staticlib`), `$dependencies`, `$dev_dependencies`, `$build_dependencies`, `$features`, `$workspace` and `$members`, `$profiles`, `$edition`, `$min_vetra`, `$links`, `$error_band`. The root manifest of the repository workspace lists the ten targets of `targets.md` first, then extras, the four profiles `$dev`, `$release`, `$bootstrap`, `$baremetal`, and the members `engine_controls`, `compiler/*`, `cli`, `engines/*`, `std/*`, `non_std/*`, `data/*`, `bootstrap`, `tests`, `examples` ([`../../vetra/vetra-codebase-scaffolding.md`](../../vetra/vetra-codebase-scaffolding.md) Section 1). The file `vetra/registrar.pkg.yml` does not exist yet.

### 2.1a Directory packages and the build

The manifest root (`registrar.pkg.yml`) and the package roots (directories with `vpi.vtra`, below `src/`) are different things ([`../../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) Section 10): the manifest decides *what is built and with which dependencies*, `vpi.vtra` decides *how sources inside it are grouped and exposed*. Build rules treat each `vpi.vtra` in the import closure as an input (its content hash joins the rule's cache key), the tree hash of a manifest package covers every `vpi.vtra`, and `vetra build` fails with the `ERR_PKG_VPI_*` id before any rule runs when a facade is ambiguous, missing or bypassed. A `.vtramk` never enumerates sources of a directory package; it names the manifest or the facade and lets the compiler discover the declared children.

## 2.2 Build profiles

Two documents define profile names (conflict C-3 of [`2-tool-catalog-and-command-line-reference.md`](2-tool-catalog-and-command-line-reference.md) Section 12; **PENDING CONVENTION R6-VDK-09**):

| Source | Names |
| :--- | :--- |
| CLI documents and the scaffolding manifest | `$dev` (default), `$release`, `$bootstrap`, `$baremetal` |
| [`../../conventions/directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md) Section 3 | `dev`, `release`, `realtime`, `size_opt`; `test` implied by `vetra test`; the makefile layer adds `$bootstrap` and `$baremetal` (Section 3.4 there) |

The profile reference matrix of the conventions (Section 3.1):

| Profile | Optimization | LTO | Debug symbols | Panic | Sanitizers | Scenario |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `dev` | `-O0` | off | DWARF 5 full | `unwind` | AddressSanitizer | local iteration, debugging |
| `release` | `-O3` | full cross-module | stripped or split | `unwind` | off | production services |
| `realtime` | `-O3` deterministic | full | minimal line tables | `abort` | off | avionics, robotics |
| `size_opt` | `-Oz` | aggressive dead-code | stripped | `abort` | off | microcontrollers |

The scaffolding manifest gives the CLI view: `$dev` has `$opt: 0`, `$debug_ttd: true`, `$borrow_audit: "strict"`, `$vmem_ecc: "soft"`; `$release` has `$opt: 3`, `$lto: "thin"`, `$vmem_ecc: "secded+crc32c"`; `$bootstrap` has `$opt: 2`, `$deterministic_sha256: true`, `$stages: [0, 1, 2, 3]`; `$baremetal` has `$opt: 3`, `$no_os: true`, `$vmem_tiers: [0, 1, 2]`. The two sets agree on `dev` and `release` as the first two; the rest differ. This set uses the CLI names in command lines and names the conventions' names when quoting the conventions.

Profile keys (conventions Section 3.3) include `$opt_level`, `$lto`, `$vectorize`, `$panic`, `$overflow_checks`, `$debug_assertions`, `$debuginfo`, `$strip`, `$codegen_units`, `$sanitize`, `$coverage`, `$rtti`, `$zero_allocation`, `$deterministic_timing`, `$inherits`; custom profiles are allowed (`$profile: ($name <- "ci_fuzz"; $inherits <- "dev")`).

## 2.3 The build file `.vtramk`

Discovery order: `./build.vtramk`, `./VetraMakefile.vtramk`, a single `*.vtramk` in the current directory, or `-f <path.vtramk>` (the extension is mandatory; otherwise `ERR_CLI_BUILD_FILE_MISSING`, `E9233`).

```text
# build.vtramk (shape only; every name is defined by the makefile document)
__mk_jobs__          <- 16;
__mk_prof__          <- "$release";
__mk_hash__          <- "sha256";
__mk_ecc__           <- "secded+crc32c";
__mk_strict__        <- true;
__mk_artifact_dir__  <- "./build";

$mk_phony: ["all", "clean", "test"];
$mk_verify: true;
$mk_var: ARCH = __mk_arch__;

$mk_target: "build/app" {
    $mk_depends: ["src/**/*.vtra"];
    $mk_outputs: ["build/app"];
    $mk_inputs_sha256: true;
    $mk_rule: { $exec: f"vetrac compile --workspace ./registrar.pkg.yml --profile={PROFILE} -o {$mk_out[0]}"; }
}
```

---

# 3. Phase-0 Controls of a `.vtramk`

`__mk_*__` statements run **first**, before `$mk_include`, `$mk_var`, `$mk_target` or any rule. A late one raises `ERR_MK_001`; one inside a rule, pattern, `$mk_pre`, `$mk_post` or `$fn` raises `ERR_MK_002` and `E0808`. The 14 names are normative members of the closed 70-entry engine registry of the dunder convention; unregistered names are `E0805`, wrong length is `E0806` (12 / 28 / 60 inner-character law).

| Class | Name | Effect before the DAG runs |
| :--- | :--- | :--- |
| 128-bit | `__mk_jobs__` | `$worker_pool` parallelism, `auto` or integer |
| | `__mk_arch__` | default target ISA (`x86_64`, `aarch64`, `riscv64`, `nvptx64`, `spirv64`, `vetra-mpu-v1`) |
| | `__mk_prof__` | active profile |
| | `__mk_hash__` | `sha256`, `blake3` or `off` (off disables cache and ECC) |
| | `__mk_cache__` | cache tier (`$vmem.$tier2_dram`, `$tier5_storage`, a path); `$tier0_cache` and `$tier1_vram` are invalid (`ERR_MK_004`) |
| | `__mk_vmem__` | `$vmem` pages reserved for parallel build workers |
| | `__mk_ecc__` | ECC and CRC32C on cached artifacts (`secded+crc32c`) |
| | `__mk_strict__` | hermetic environment, zero warnings, automatic `vetra check` pre-gate |
| 256-bit | `__mk_default_target__` | target built when none is named |
| | `__mk_shell_sandbox__` | hermetic rule execution (blocks ambient `PATH` and network) |
| | `__mk_artifact_dir__` | output directory (default `./build`) |
| | `__mk_phase0_pass_env__` | forwards Phase-0 `__comp_*__` and `__vmem_*__` flags to every `vetrac` |
| 512-bit | `__mk_vmem_build_tier_policy_descriptor__` | full tier policy of the build cache, hugepages and NVMe spill |
| | `__mk_cross_target_toolchain_matrix_map__` | multi-architecture cross-compile toolchain table |

The value domains of some controls (cache tier strings, ISA list) are PENDING in the makefile document until the matching flags are frozen. Resolution rank: a `__mk_*__` value sits between the explicit flag and the `VETRA_*` environment.

---

# 4. The `$mk_*` Language

| Construct | Purpose |
| :--- | :--- |
| `$mk_var: NAME = val;` | typed variable, overridable as `vetra make ARCH=aarch64` |
| `$mk_env: { ... }`, `$mk_allow_env: [...]` | hermetic environment, host-env allowlist |
| `$mk_toolchain: { ... }` | compiler, linker, assembler, target, `$vetrac_version` constraint (`ERR_MK_021`) |
| `$mk_include: [...]` | sub-fragments, after Phase-0 |
| `$mk_phony: [...]` | non-file targets |
| `$mk_verify: true` | run `vetra check` before the rules (`ERR_MK_008`) |
| `$mk_target: "<name>" { ... }` | node with `$mk_depends`, `$mk_order_only`, `$mk_outputs`, `$mk_inputs_sha256`, `$mk_parallel_safe`, `$mk_pre`, `$mk_rule`, `$mk_post`, `@cfg(...)` |
| `$mk_pattern: "<out>" <- "<in>" { ... }` | pattern rule with `$mk_in`, `$mk_out`, `$mk_stem`, `$mk_dir`, `$mk_sha256` |
| `$mk_clean: { ... }` | deterministic purge |

Proposals marked PENDING by the makefile document: `$mk_var_lazy`, `$mk_var_default`, `$mk_var_append` (`R2-A3-01`); `$mk_targets`, `$mk_intermediate`, `$mk_restat`, `$mk_generator`, `$mk_pool`, optional include (`R2-A3-02`); `$mk_in_all`, `$mk_newer`, `$mk_order_in`, `$mk_base`, `$mk_jobs_slot` (`R2-A3-03`); `$mk_for`, `$mk_if`/`$mk_else` (`R2-A3-04`); `$mk_depfile`, `$mk_dyndeps` (`R2-A3-05`); `$mk_pool_def`, `$mk_timeout` (`R2-A3-06`); `$mk_preset`, `$mk_install`, `--preset`, `--list-vars` (`R2-A3-07`).

The state machine of the driver is `$BuildGraphFSM` with states `$state_mk_phase0`, `$state_dag_loading`, `$state_dag_hashing`, `$state_dag_executing`, `$state_dag_succeeded`, `$state_dag_failed` (each state its own `$struct: $state_*`, `E4001`).

---

# 5. Variables, Rules, Automatic Variables, Functions

## 5.1 Variable priority (high to low)

| Priority | Source |
| :-: | :--- |
| 1 | `KEY=VALUE` on the command line (typed against the declared type; mismatch is `ERR_MK_020`) |
| 2 | `$mk_env` and `$mk_allow_env` values |
| 3 | `$mk_var` declarations in the file (last wins; later `$mk_include` overrides earlier) |
| 4 | Phase-0 `__mk_*__` values (read-only inside rules) |
| 5 | built-in defaults (`ARCH`, `PROFILE`, `JOBS`) |

Types: `string`, `bool`, `int64`, `[string]`, `path` (normalized, workspace-relative; `..` escape is `ERR_MK_022`), `enum`. Interpolation uses f-strings `f"... {NAME} ..."`; there is no `$(...)` expansion, so a stray `$` can never be re-expanded.

## 5.2 Rule semantics (summary of makefile document Section 2.7)

| Concept | Form |
| :--- | :--- |
| out of date | any input content hash, rule text hash or Phase-0 value changed (never mtime) |
| pattern rule | `%` matches one or more path segments; most specific wins; equal specificity is `ERR_MK_005` |
| phony | never produces files; a phony that is also a file target is `ERR_MK_026` |
| order-only | must complete first, never triggers a rebuild |
| grouped outputs | `$mk_outputs: ["a", "b"]`: one invocation produces all; cached and restored atomically |
| atomic outputs | every rule writes `<name>.tmp.<pid>` then renames; a failed rule leaves no partial output |
| one process group | a rule body is one process group; no per-line shell |
| not provided | `.EXPORT_ALL_VARIABLES`, `VPATH`, double-colon rules, `$(eval)`, implicit built-in rules, suffix rules |

## 5.3 Automatic variables and functions

| GNU make | Vetra | Meaning |
| :--- | :--- | :--- |
| `$@` | `$mk_out[0]` | outputs |
| `$<` | `$mk_in[0]` | first prerequisite |
| `$^` | `$mk_in` | all prerequisites, de-duplicated |
| `$*` | `$mk_stem` | matched stem |
| `$(@D)` | `$mk_dir` | directory of the first output |
| n/a | `$mk_sha256` | content hash of the first output (`$mk_post` only) |

Build-time functions are ordinary Vetra expressions from a closed subset of `$std::fs`, `$std::strings`, `$std::iter`: `$std::fs::glob` (sorted, `**` supported), `.map`, `.filter`, `.sorted`, `.with_ext`, `.rebase`, `$std::process::capture` (forbidden under the strict sandbox). There is no second macro language.

---

# 6. Driver: Flags, Discovery, Exit Statuses

The flag table is makefile document Section 2.5 and is not copied; the grouping:

| Group | Flags |
| :--- | :--- |
| selection | `TARGET...`, `KEY=VALUE`, `-f`, `-C` |
| parallelism | `-j`, `-l`, `-k` |
| staleness | `-B`, `-n`, `-q`, `-t`, `-W`, `-o` |
| output | `-s`, `-v`, `-vv`, `--print-directory`, `--timings=<html\|json>` |
| watch | `-w` (150 ms debounce, never two overlapping graphs) |
| inspection | `--dump-dag=<dot\|json\|mermaid>`, `--dump-commands` (compile-command database in the `compile_commands.json` schema), `--explain-rebuild` (reasons `input-changed`, `phase0-changed`, `output-missing`, `cache-ecc-failed`, `forced`, `touched`) |
| hermeticity | `--sandbox=<on\|off\|strict>`, `--locked`, `--frozen`, `--offline` |
| cache | `--remote-cache=<url>`, `--keep-state=<N>` (default `3`), `--clean` |

Exit statuses: `0`; `1` (a rule failed, or `-q` found stale targets); `2` usage; `3` missing or ambiguous build file or frozen-lockfile mismatch; `7` bootstrap stage mismatch.

---

# 7. Build Database, Cache and ECC

## 7.1 Layout

`<artifact_dir>/.vtramk/` holds `graph.vdag` (last loaded DAG, content-addressed), `journal.vjrn` (append-only rule outcomes), `cas/` (content-addressed artifacts) and `cas.index`. Files are 4 KiB aligned; the journal page commit is the driver's single atomic `SYNC-GATE` (no torn journal on power loss).

## 7.2 Cache key of a rule

```text
key = H( rule_text_hash
       , sorted( (input_path, H(input_bytes)) )
       , toolchain_id           # vetrac build id + target triple + sysroot hash
       , phase0_digest          # __mk_arch__, __mk_prof__, forwarded __comp_*__/__vmem_*__
       , allowed_env_digest     # only $mk_allow_env names and their values
       , pool_policy_version )
```

`H` is `__mk_hash__` (sha256 default, blake3 selectable). mtime is never an input; the build journal replaces `.ninja_log` and `.ninja_deps`.

## 7.3 Tiers

| Tier | Where | Persistence |
| :--- | :--- | :--- |
| L0 | in-process map | process |
| L1 | `$vmem.$tier2_dram` or the `$tier5_storage` directory (default `<artifact_dir>/.vtramk/cas`) | DRAM or disk |
| L2 | remote cache (`--remote-cache`, read-through, write-back, entries signed with the build key and verified before use) | shared |

Hits are restored by hard link or reflink where supported, otherwise by copy; restored files carry recorded permissions. A remote integrity or authentication failure is `ERR_MK_024`; the local build continues with `--remote-cache-optional`.

## 7.4 ECC

With `__mk_ecc__ <- "secded+crc32c"` every CAS blob stores a CRC32C per 4 KiB page plus a `secded` code per 64 B; a hit is accepted only after verification. A correctable single-bit error is repaired in place and reported as a warning; an uncorrectable error evicts the entry and re-runs the rule (`ERR_MK_007`, non-fatal).

Performance notes: `blake3` is about 3x faster than `sha256` without SHA extensions and about 1.1x with SHA-NI or ARMv8 SHA2; hard-link restore is `O(1)`; DAG load is `O(V+E)`, with a target of 100,000 targets and 400,000 edges loaded and cycle-checked in under 120 ms on x86-64 (single lane).

---

# 8. Hermeticity, Sandbox and Reproducibility

| Mechanism | Rule |
| :--- | :--- |
| environment | rules run with an empty environment plus the allowlist; `PATH` is rebuilt from `$mk_toolchain`; `$release` and `$bootstrap` strip `LD_PRELOAD`, `DYLD_*`, `PYTHON*` injection variables unless allow-listed |
| violations | ambient environment access without `$mk_allow_env` under `__mk_shell_sandbox__` is `ERR_MK_006`; under `--sandbox=strict`, a read of an undeclared workspace path or network access without `$allow_net` is `ERR_MK_019` |
| network | denied unless `$allow_net: true` |
| build scripts | `$build_dependencies` and host plug-ins run in the sandbox: no network, read-only source tree, write only to the output directory |
| determinism flag | `--deterministic` (default in `$bootstrap`): sorted globs, no timestamps (`SOURCE_DATE_EPOCH` honoured), path prefixes remapped, worker completion order never influences output bytes |
| verification | `--verify-determinism=<pct>` re-runs a sample of rules and compares hashes; a mismatch is `ERR_MK_027` |
| host triple | `$build_dependencies` artifacts compiled for the wrong triple are `ERR_PKG_024` |

Comparable systems named by the makefile document: Bazel sandboxing, Nix builds, `cargo --locked/--frozen/--offline`.

---

# 9. Discovered Dependencies

C and C++ builds need compiler-emitted header dependency files; Vetra does not: the compiler knows the import graph exactly. The driver asks `vetrac compile <unit.vtra> --emit=deps -o build/<unit>.vdep` for the import closure of each unit before hashing; the `.vdep` records one entry per resolved module plus the standard-library package hash and is stored in the journal. Foreign sources (`$translate: true`) contribute the foreign compiler's own dependency file through `$mk_depfile`, parsed with the ninja `deps = gcc` subset. `$mk_dyndeps` lets a rule produce additional edges before dependents are scheduled. A malformed depfile or dyndep file is `ERR_MK_025`.

---

# 10. Scheduling, Pools and the Jobserver

| Item | Rule |
| :--- | :--- |
| scheduler | ready queue ordered by critical-path length; ties by target name (deterministic schedule trace, not output) |
| completion | rules are `$handle[RuleOutcome]`; completion by `$intr_cycle` from the worker, never polled |
| pools | named concurrency limits (`$mk_pool_def`); defaults `console` (depth 1), `link` (depth `max(1, jobs/4)`), `cpu` (depth `jobs`) |
| jobserver | a POSIX jobserver is published (`--jobserver-auth=R,W` in `MAKEFLAGS`) so child `make`, `cargo`, `ninja` and `vetra make` share one `-j` budget; a closed or invalid descriptor is `ERR_MK_023` |
| memory pressure | `__mk_vmem__` reserves worker arenas; if the reservation fails the driver lowers `jobs` instead of failing |
| timeout | `$mk_timeout` exceeded is `ERR_MK_028`; `SIGTERM`, then `SIGKILL` after 5 s |
| recursion | discouraged; `$mk_include` composes into one DAG; `vetra make -C subdir` inherits the jobserver |

---

# 11. Presets, Install Rules and Packaging Hooks

| Upstream concept | Form | Status |
| :--- | :--- | :--- |
| cargo profiles | `$profiles` in the manifest plus `__mk_prof__` | DOCUMENTED |
| CMake presets | `$mk_preset` selected with `vetra make --preset <name>`, with `$inherits` | proposal (`R2-A3-07`) |
| CMake options | `$mk_var` with `$doc`, listed by `--list-vars` | proposal |
| `make install`, `cmake install()` | `$mk_install: { $files; $dest; $mode }`; target `install`; honours `DESTDIR`; staged then renamed | proposal |
| `ctest` | a `test` target running `vetra test`; failing tests exit `4` | DOCUMENTED |
| `cargo package` | `vetra pkg publish --dry-run` | DOCUMENTED |
| `build.rs` | `$mk_target` with `$build_dependencies` host plug-ins, always for the host triple | DOCUMENTED |
| features | `FEATURES=a,b` forwarded as `--features` | DOCUMENTED |
| toolchains | `$mk_toolchain` with `$vetrac_version: "^1.0"` | DOCUMENTED |

---

# 12. `vetra build` Versus `vetra make`

| Aspect | `vetra build` | `vetra make` |
| :--- | :--- | :--- |
| input | `INPUT.vtra` or `--workspace registrar.pkg.yml` | `build.vtramk` |
| resolution | resolves `pkg.lock` first | uses the lock through the rules it invokes |
| rules | none: one package graph from the manifest | explicit DAG |
| Phase-0 controls | not applicable (`__mk_*__` apply to `vetra make` and `vetra build` per the resolution order when a `.vtramk` is active) | first thing evaluated |
| typical use | everyday compile | release pipelines, codegen, cross builds, install, bootstrap, CI |
| JDK analogue | `mvn package` | Gradle task graph, Ant |

---

# 13. Build Graph of the Workspace

The scaffolding defines the workspace DAG layers (Section 4.1 there), realized as `$mk_target` nodes or manifest dependencies:

| Layer | Content |
| :-: | :--- |
| 0 | `engine_controls/`: evaluate `__comp_opt__`, `__vmem_tiers__`, `__vmem_addrs__`, `__tc_rings__` before the front end lowers the first declaration to VBF |
| 1 | `compiler/{diagnostics,lexer,ast,parser}` |
| 2 | `compiler/{sema,vir}` |
| 3 | `compiler/{backends,obj,driver}` (emit and link `vetrac`) |
| 4 | `engines/*` |
| 5 | `std/core` first, then the other twelve `std/*` families and `non_std/*` in parallel; `std/graphs/tree/*` after `std/math` |
| 6 | `bootstrap/` and `tests/`: Stage 0 to 3 and the SHA-256 check |

Node identity is a content hash of `(sources, manifest slice, compiler hash, target triple, profile, feature set)`; two builds with equal hashes produce byte-identical artifacts. Independent nodes run in parallel on the elastic worker pool; results are committed in sorted node order. A cycle is `ERR_MOD_CYCLE` before any compilation. One graph is built per `$targets` entry; cross compilation uses the host's Stage-2 `vetrac`, never the target's.

---

# 14. Diagnostics: `ERR_MK_*`

Symbolic ordinal ids (registry Section 8.9: names, not numeric codes, no `@error_band`). The condition table is makefile document Section 5.1; the index:

| Id | Severity | Subject |
| :--- | :-: | :--- |
| `ERR_MK_001` | fatal | `__mk_*__` after a `$mk_*` block |
| `ERR_MK_002` | fatal | `__xxx__` inside a rule or `$fn` (also `E0808`) |
| `ERR_MK_003` | fatal | `$mk_include` missing, unreadable, not `.vtramk`, or listed twice |
| `ERR_MK_004` | fatal | unregistered or wrongly typed Phase-0 dunder |
| `ERR_MK_005` | fatal | ambiguous `$mk_pattern` |
| `ERR_MK_006` | fatal | hermetic violation (ambient env) |
| `ERR_MK_007` | warning | uncorrectable cache ECC mismatch, entry evicted, rule re-run |
| `ERR_MK_008` | fatal | `$mk_verify` pre-build check failed |
| `ERR_MK_009`..`016` | reserved | never reused |
| `ERR_MK_017` | fatal | duplicate target |
| `ERR_MK_018` | fatal | declared output missing (or undeclared output under strict) |
| `ERR_MK_019` | fatal | sandbox violation |
| `ERR_MK_020` | fatal | variable type mismatch, unknown variable, lazy-expansion cycle |
| `ERR_MK_021` | fatal | toolchain unresolved |
| `ERR_MK_022` | fatal | path escapes the workspace |
| `ERR_MK_023` | fatal | jobserver violation or invalid `-j` |
| `ERR_MK_024` | fatal | remote-cache integrity or authentication failure |
| `ERR_MK_025` | fatal | malformed depfile or dyndep file |
| `ERR_MK_026` | fatal | phony name also a file target |
| `ERR_MK_027` | fatal | `--verify-determinism` mismatch |
| `ERR_MK_028` | fatal | rule exceeded `$mk_timeout` |

Registry-coded companions from `CliToolError`: `ERR_CLI_BUILD_FILE_MISSING` (`E9233`), `ERR_CLI_DEPENDS_CYCLE` (`E9235`, exit `1`), `ERR_CLI_INCLUDE_CYCLE` (`E9236`, exit `1`), `ERR_CLI_RULE_FAILED` (`E9237`, exit `1`), `ERR_CLI_RULE_SIGNALED` (`E9238`, exit `1`), `ERR_CLI_BAD_TARGET_TRIPLE` (`E9239`), `ERR_CLI_NONDETERMINISTIC_BUILD` (`E9243`, exit `7`), `ERR_CLI_WORKSPACE_MEMBER_MISSING` (`E9244`, exit `3`).

---

# 15. Incremental Rebuild Semantics

1. Each target hashes its declared inputs and the active Phase-0 settings; the key formula is Section 7.2.
2. If the hash is in the cache tier and, with ECC on, passes CRC32C verification, the rule is skipped.
3. A failed ECC check invalidates the entry and re-runs the rule; it never silently reuses the artifact.
4. Changing any Phase-0 value invalidates every target that depends on it.
5. A `restat` target whose output hash is unchanged does not invalidate dependents.
6. An output without a journal entry (after `-t` or a manual copy) is rebuilt unless `-t` recorded it.
7. Deleting an input is a change (an absent-input marker is hashed): no "stale header deleted" silent success.
8. `-n` never mutates the build database; `-q` reads it read-only.

---

# 16. Comparison With Other Build Systems

| Concern | `.vtramk` | make, ninja, cmake | Cargo | Maven, Gradle | Bazel |
| :--- | :--- | :--- | :--- | :--- | :--- |
| file | `*.vtramk` | Makefile, `build.ninja`, `CMakeLists.txt` | `Cargo.toml`, `build.rs` | `pom.xml`, `build.gradle` | `BUILD` |
| language | Vetra DSL (`$mk_*`) | make or CMake script | TOML plus Rust | XML, Groovy, Kotlin | Starlark |
| change detection | content hash | mtime and depfile | fingerprint | input hash | content digest |
| cache | local CAS with ECC plus remote | `ccache`, `sccache` | `sccache` | build cache | remote cache |
| hermeticity | `__mk_shell_sandbox__`, `--sandbox` | none | `--locked`, `--offline` | toolchains | sandbox |
| daemon | none | none | none | Gradle daemon | server |
| query tools | `--dump-dag`, `--explain-rebuild` | `ninja -t` | `cargo tree`, `metadata` | `gradle dependencies` | `bazel query` |
| remote execution | not provided (cache only) | n/a | n/a | n/a | yes |

Not provided, with reasons: recursive text macro expansion, implicit built-in rules, suffix rules, `VPATH`, ambient environment export, daemon, in-process Python `setup.py`.

---

# 17. Implemented Versus Design

| Area | State |
| :--- | :--- |
| `vetra make` driver (`cmd_makefile.vtra`), `.vtramk` reader, `$BuildGraphFSM` | DESIGN: wave W2 lane B of the build plan ([`13-implementation-status-and-build-plan-modules.md`](13-implementation-status-and-build-plan-modules.md)) |
| `vetra/build.vtramk` | present, empty (0 bytes) |
| content-hash staleness in practice | used by the shell tooling that exists: `amalgam.sh --check`, `gen_messages.sh --check`, `generate_templates.sh --check`, `extract_*.sh --check` re-generate and compare |
| the bootstrap chain | `build_chain.sh` is the existing build script: seven ordered steps, one fixed point |
| dependency graph of the repository | `platform/vdk/compiler/parts/order.txt` (nested part paths) is the only ordering authority for parts; "a part may only require parts listed above it" |

The shell `--check` pattern ("regenerate, diff, fail on drift") is the working precursor of the `.vtramk` content-hash rule and is what the plan keeps for generated tables.

---

# 18. Testing the Build System

From makefile document Section 6.3 (test intents; none can run until the driver exists):

| Test | Intent |
| :--- | :--- |
| cycle | a `$mk_depends` cycle exits with `ERR_CLI_DEPENDS_CYCLE`, zero artifacts; an include cycle with `ERR_CLI_INCLUDE_CYCLE` |
| ordering | a `__mk_*__` after `$mk_include`, `$mk_var`, `$mk_target` or `$mk_pattern` fails with `ERR_MK_001` |
| hermetic | ambient env without `$mk_allow_env` fails with `ERR_MK_006`; an undeclared read under strict fails with `ERR_MK_019` |
| reproducibility | two clean builds with sha256 are byte identical; `--verify-determinism=100` reports zero `ERR_MK_027` |
| ECC | flip one bit in a CAS blob: warning and repaired restore; two bits in one 64 B word: `ERR_MK_007`, rule re-run |
| jobserver | `vetra make -j4` with a child `cargo build` and a child `vetra make` never exceeds 4 processes |

Plan 7 adds: every flag table of the three CLI documents is covered by a table-driven test (flag, arity, exit code).

---

# 19. Pending Conventions

| Id | Subject |
| :--- | :--- |
| R6-VDK-09 | profile-name sets of the CLI documents and the build-profiles document |
| R6-VDK-08 | linker selection used by the build rules |
| R6-VDK-16 | packaging rules (`jar`/`jlink`-class) |

Inherited from the makefile document: `R2-A3-01` to `R2-A3-07`. Value domains of `__mk_cache__` and `__mk_arch__` are PENDING there.

---

# 20. Cross-Links

[`2-tool-catalog-and-command-line-reference.md`](2-tool-catalog-and-command-line-reference.md) · [`3-compiler-pipeline-and-bytecode-generation.md`](3-compiler-pipeline-and-bytecode-generation.md) · [`6-package-manager-and-registry.md`](6-package-manager-and-registry.md) · [`10-cross-compilation-and-target-matrices.md`](10-cross-compilation-and-target-matrices.md) · [`12-bootstrap-and-reproducible-builds.md`](12-bootstrap-and-reproducible-builds.md) · [`../../cli/vetra-makefile-and-build-system.md`](../../cli/vetra-makefile-and-build-system.md) · [`../../conventions/directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md) · [`../../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) · [`../../vetra/vetra-codebase-scaffolding.md`](../../vetra/vetra-codebase-scaffolding.md)
