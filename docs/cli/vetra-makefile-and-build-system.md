# VETRA MAKEFILE (`.vtramk` / `vetra make`), UNIQUE CONVENTIONS, PHASE-0 `__mk_*__` DUNDERS & COMPILER CLI (`vetrac compile`)

- **NOTE**: This specification defines **`vetra make`** and the **`.vtramk`** declarative Makefile format (e.g., `build.vtramk` / `VetraMakefile.vtramk`) with **unique, separate `.vtramk` build conventions** and **top-of-file Phase-0 `__mk_*__` dunders that execute strictly before anything else**, alongside **`vetrac compile` / `vetra build`** — implemented **100% in pure Vetra** (`vetra/cli/src/cmd_makefile.vtra` & `cmd_compile.vtra`), aligned with [`compilation-engine.md`](../engines/compilation-engine.md), [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md), and [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`E0801`–`E0810`). Inside `.vtramk`, Phase-0 `__mk_*__` dunders are permitted **exclusively at the top of the file before any `$mk_*` build directive**; placing any `__xxx__` inside `$mk_target`, `$mk_pattern`, `$mk_rule`, `$mk_pre`, `$mk_post`, or expressions is a hard error (`ERR_MK_002` / `E0808`).
- **NOTE**: Every `$stmac` state MUST strictly be declared as an individual `$struct: $state_*` (`E4001`).


**Contents**: 1 Phase-0 `__mk_*__` dunders · 2 `.vtramk` conventions (2.1 discovery, 2.2 DSL reference, 2.3 example, 2.4 `$BuildGraphFSM`, 2.5 CLI flags, 2.6 variables, 2.7 rule semantics, 2.8 automatic variables, 2.9 built-in functions, 2.10 build DB/cache/ECC/hermeticity, 2.11 discovered dependencies, 2.12 scheduling/pools/jobserver, 2.13 presets/install, 2.14 extended example, 2.15 VBF, sealing and bundle stages) · 3 `vetrac compile` CLI (3.3.1 emit kinds, 3.3.1a `.vlib` payloads, 3.3.9 sealed bundles and fat containers, 3.3.10 seal stage, 3.3.11 VBF stages, 3.3.12 packaging and publishing, 3.3.13 reproducibility, 3.3.14 CI key use) · 4 pure-Vetra implementation · 5 error ids · 6 comparison, incremental rules, testing, performance.

- **NOTE (platform integration)**: the platform documents add the VM image kind (`--emit=vmar`, virtual target `vvm`, Section 3.3.1), the two meanings of `.vlib` (Section 3.3.1a), and the **code-protection** and **VBF** build stages: sealed bundles and fat multi-target containers (3.3.9), the seal stage (3.3.10), VBF stages (3.3.11), publishing (3.3.12), reproducibility (3.3.13) and non-interactive CI key use (3.3.14), with the `.vtramk` forms in Section 2.15. Command reference: [`vetra-seal-keys-and-vbf-cli.md`](vetra-seal-keys-and-vbf-cli.md). All of it is DESIGN and off by default; with every protection scope off, no rule of this document changes.

> **Execution class summary**: every `vetra make` / `vetrac` driver operation is **ASYNC** (`$handle[...]`, completion by `$intr_cycle`); the only **SYNC-GATE** operations are the atomic build-journal page commit, the atomic output rename, and constant-time per-page ECC verification of a cache hit.

---

# 1. PHASE-0 `.vtramk` TOP-OF-FILE DUNDERS (`__mk_*__` — RUNS FIRST BEFORE ANYTHING)

Just like `.vtra` source files evaluate Phase-0 `__comp_*__` / `__vmem_*__` before the streaming front end lowers the first declaration to VBF, **`.vtramk` files execute all top-level `__mk_*__` statements in Phase-0 FIRST — strictly before `$mk_include`, `$mk_var`, `$mk_env`, `$mk_toolchain`, `$mk_target`, or any `$mk_rule` executes.**

## 1.1 Mandatory Phase-0 `.vtramk` Execution Laws
1. **Top-of-File First**: Phase-0 `__mk_*__` statements MUST appear before any `$mk_include`, `$mk_var`, `$mk_target`, or `$mk_pattern`. Any `__mk_*__` appearing after a `$mk_*` block raises `ERR_MK_001`.
2. **Zero-Exception Scope Ban**: Placing `__mk_*__` (or any `__xxx__`) inside `$mk_target`, `$mk_pattern`, `$mk_rule`, `$mk_pre`, `$mk_post`, or `$fn` raises `ERR_MK_002` / `E0808`.
3. **12 / 28 / 60-Char Bit-Width Law (`E0806`) & Closed Registry (`E0804`/`E0805`)**: Only the registered `__mk_*__` singletons below are valid in `.vtramk`.

## 1.2 Closed `.vtramk` Phase-0 Dunder Registry (`__mk_*__`)

> **Normative status**: the 14 `__mk_*__` names below are NORMATIVE members of the closed 70-entry engine registry of [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md) (same names, same inner lengths, same E0804/E0805/E0806 diagnostics); this table is the build-system view of those rows. Their *value domains* (e.g. the `__mk_cache__` tier strings, `__mk_arch__` ISA list) are PENDING until the matching `vetra make` flags in Section 2.5 are frozen; any `__mk_*__` name not in the registry is `E0805`.

### A. 128-bit Format (`L <= 12` inner chars)
| Dunder (`__mk_*__`) | Inner Len | Pre-DAG Effect (Executed First) |
| :--- | :-: | :--- |
| **`__mk_jobs__`** | `7` | Sets `$worker_pool` parallelism (`auto` or integer `N`) before DAG scheduling |
| **`__mk_arch__`** | `7` | Sets default target ISA (`x86_64`, `aarch64`, `riscv64`, `nvptx64`, `spirv64`, `vetra-mpu-v1`) |
| **`__mk_prof__`** | `7` | Selects active build profile (`$dev`, `$release`, `$bootstrap`, `$baremetal`) |
| **`__mk_hash__`** | `7` | Enables bit-exact content-addressed caching (`sha256` vs `blake3` vs `off`) |
| **`__mk_cache__`** | `8` | Sets build cache tier (`$vmem.$tier2_dram` / `$tier5_storage` / path) |
| **`__mk_vmem__`** | `7` | Reserves `$vmem` workspace pages for parallel `.vtramk` build workers |
| **`__mk_ecc__`** | `6` | Enables ECC / CRC32C verification on cached build artifacts (`secded+crc32c`) |
| **`__mk_strict__`** | `9` | Enforces hermetic env, zero warnings, and automatic `vetra check` pre-gate |

### B. 256-bit Format (`L <= 28` inner chars)
| Dunder (`__mk_*__`) | Inner Len | Pre-DAG Effect (Executed First) |
| :--- | :-: | :--- |
| **`__mk_default_target__`** | `17` | Declares default target when `vetra make` is invoked with no target arg |
| **`__mk_shell_sandbox__`** | `16` | Locks rule execution inside hermetic sandbox (blocks ambient `$PATH`/network) |
| **`__mk_artifact_dir__`** | `15` | Sets canonical output directory (default `./build`) before rule path resolution |
| **`__mk_phase0_pass_env__`** | `18` | Forwards Phase-0 `__comp_*__` / `__vmem_*__` compiler flags to all `vetrac` invocations |

### C. 512-bit Format (`L <= 60` inner chars)
| Dunder (`__mk_*__`) | Inner Len | Pre-DAG Effect (Executed First) |
| :--- | :-: | :--- |
| **`__mk_vmem_build_tier_policy_descriptor__`** | `36` | Full `$vmem` Tier 0..5 build-cache, hugepage & NVMe spill policy |
| **`__mk_cross_target_toolchain_matrix_map__`** | `36` | Multi-arch (`x86_64` / `aarch64` / `gpu` / `mpu`) cross-compile toolchain table |

---

# 2. UNIQUE `.vtramk` CONVENTIONS & `vetra make` BUILD SYSTEM

`.vtramk` uses dedicated `$mk_*` build constructs so build files are **unambiguously distinct from `.vtra` runtime code** while remaining 100% native to Vetra's `$`-sigil syntax.

## 2.1 `.vtramk` Discovery Order & `vetra make` CLI Syntax
1. `./build.vtramk`
2. `./VetraMakefile.vtramk`
3. Single unique `*.vtramk` in CWD (or explicit `-f <path.vtramk>`).

```text
vetra make [TARGET...] [KEY=VALUE...] [FLAGS]
  -f, --file <path.vtramk>  Explicit .vtramk build file (must end in .vtramk)
  -j, --jobs <N>            Overrides __mk_jobs__ for $worker_pool lanes
  -B, --always-make         Force rebuild ignoring SHA-256 content cache
  -n, --dry-run             Print Phase-0 summary + DAG steps without executing rules
  -w, --watch               Incremental file-watcher rebuild loop
  --clean                   Execute $mk_clean target and purge .vtramk cache
  --dump-dag=<dot|json>     Export build dependency graph
```

## 2.2 Complete `.vtramk` `$mk_*` DSL Reference
| `.vtramk` Construct | Purpose |
| :--- | :--- |
| **`$mk_var: NAME = val;`** | Typed build variable overridable via CLI (`vetra make ARCH=aarch64`) |
| **`$mk_env: { ... }`** & **`$mk_allow_env: [...]`** | Hermetic build environment variables & explicit host-env allowlist |
| **`$mk_toolchain: { ... }`** | Compiler, linker, assembler, and target triple configuration |
| **`$mk_include: [...]`** | Imports modular sub-`.vtramk` fragments (after Phase-0 runs) |
| **`$mk_phony: [...]`** | Non-file phony targets (`all`, `clean`, `test`, `bootstrap`) |
| **`$mk_verify: true`** | Runs `vetra check` (Phase-0, `$stmac` `$state_*`, anti-dunder `$_`/`_$`, `$export`) before build rules |
| **`$mk_target: "<name>" { ... }`** | Concrete build node with `$mk_depends`, `$mk_order_only`, `$mk_outputs`, `$mk_inputs_sha256`, `$mk_parallel_safe`, `$mk_pre`, `$mk_rule`, `$mk_post`, `@cfg(...)` |
| **`$mk_pattern: "<out>" <- "<in>" { ... }`** | Pattern rule using `<-` edge and automatic variables `$mk_in`, `$mk_out`, `$mk_stem`, `$mk_dir`, `$mk_sha256` |
| **`$mk_clean: { ... }`** | Deterministic artifact & cache purge block |

## 2.3 Complete Pure-Vetra `build.vtramk` Example (With Top-of-File Phase-0 Dunders)
```vetra
# === PHASE-0 .vtramk DUNDERS (RUN STRICTLY FIRST BEFORE ANYTHING ELSE) ===
__mk_jobs__           <- 16;
__mk_arch__           <- "x86_64";
__mk_prof__           <- "$release";
__mk_hash__           <- "sha256";
__mk_cache__          <- $vmem.$tier2_dram;
__mk_ecc__            <- "secded+crc32c";
__mk_strict__         <- true;
__mk_default_target__ <- "all";
__mk_artifact_dir__   <- "./build";
__mk_shell_sandbox__  <- { $allow_net: false; $hermetic_path: true; };

# === UNIQUE .vtramk BUILD CONVENTIONS (EVALUATED AFTER PHASE-0) ===
$mk_include: ["bootstrap/boot.vtramk"];
$mk_phony: ["all", "clean", "test", "bootstrap"];
$mk_verify: true;

$mk_var: ARCH = __mk_arch__;
$mk_var: PROFILE = __mk_prof__;
$mk_allow_env: ["VETRA_HOME"];
$mk_env: { $VETRA_CACHE_MODE: "deterministic"; };

$mk_toolchain: {
    $compiler: "vetrac";
    $target: ARCH;
    $profile: PROFILE;
}

$mk_target: "all" {
    $mk_depends: ["build/vetrac", "build/stdlib.vlib"];
}

$mk_target: "build/vetrac" {
    $mk_depends: ["compiler/**/*.vtra", "engines/**/*.vtra", "engine_controls/**/*.vtra", "cli/**/*.vtra"];
    $mk_order_only: ["build/dirs"];
    $mk_outputs: ["build/vetrac"];
    $mk_inputs_sha256: true;
    $mk_parallel_safe: true;
    $mk_pre:  { $std::io::println("Auditing & compiling vetrac..."); }
    $mk_rule: { $exec: f"vetrac compile --workspace ./registrar.pkg.yml --profile={PROFILE} --target={ARCH} -o {$mk_out[0]}"; }
    $mk_post: { $std::io::println(f"Sealed {$mk_out[0]} ({$mk_sha256})"); }
}

$mk_pattern: "build/%.vlib" <- "std/%/**/*.vtra" {
    $mk_inputs_sha256: true;
    $mk_parallel_safe: true;
    $mk_rule: { $exec: f"vetrac compile --pkg std/{$mk_stem} --emit=obj -o {$mk_out[0]}"; }
}

$mk_clean: {
    $std::fs::remove_dir_all("build");
}
```

## 2.4 `$BuildGraphFSM` (`$stmac`)
```vetra
$struct: $state_mk_phase0 { $var: vtramk_path: string; $var: jobs: uint32; $var: strict_mode: bool; }
$struct: $state_dag_loading { $var: include_count: uint32; }
$struct: $state_dag_hashing { $var: node_count: uint32; }
$struct: $state_dag_executing { $var: active_workers: uint32; $var: completed: uint32; }
$struct: $state_dag_succeeded { $var: rebuilt_count: uint32; $var: cached_count: uint32; }
$struct: $state_dag_failed { $var: err_code: string; $var: failed_target: string; }

$stmac: ($name <- "BuildGraphFSM"; $model <- finite-state-machines) {
    $states: [$struct:$state_mk_phase0, $struct:$state_dag_loading, $struct:$state_dag_hashing, $struct:$state_dag_executing, $struct:$state_dag_succeeded, $struct:$state_dag_failed];
    $init: $struct:$state_mk_phase0;
    $transition: (from: $state_mk_phase0, to: $state_dag_loading, on: trigger);
    $transition: (from: $state_dag_loading, to: $state_dag_hashing, on: trigger);
    $transition: (from: $state_dag_hashing, to: $state_dag_executing, on: trigger);
    $transition: (from: $state_dag_executing, to: $state_dag_succeeded, on: trigger);
    $transition: (from: $state_mk_phase0, to: $state_dag_failed, on: trigger);
    $transition: (from: $state_dag_loading, to: $state_dag_failed, on: trigger);
    $transition: (from: $state_dag_hashing, to: $state_dag_failed, on: trigger);
    $transition: (from: $state_dag_executing, to: $state_dag_failed, on: trigger);
}
```

## 2.5 CLI Surface of `vetra make` (Complete Flag Table)

Execution class of the whole command: **ASYNC** — the driver is a `$routine` that schedules every rule as a `$handle[RuleOutcome]` on the `$worker_pool`; the only **SYNC-GATE** operations are the atomic build-DB commit (single `__pipeline__`-style slot commit of the DAG journal page) and the constant-time cache-entry ECC verification of Section 2.10.

| Flag | Default | Semantics | GNU make / ninja / cargo / cmake / gradle analogue |
| :--- | :--- | :--- | :--- |
| `-f, --file <path.vtramk>` | discovery (§2.1) | explicit build file; must end in `.vtramk` (`ERR_CLI_BUILD_FILE_MISSING`) | `make -f`, `ninja -f`, `cmake -S` |
| `-C, --directory <dir>` | CWD | change directory before discovery (applied before `-f`) | `make -C`, `ninja -C`, `cargo -C`, `gradle -p` |
| `-j, --jobs <N\|auto>` | `__mk_jobs__` / `auto` | worker lanes; `auto` = physical cores, capped by `__mk_vmem__` pages; `0` is invalid (`ERR_MK_023`) | `make -j`, `ninja -j`, `cargo -j`, `gradle --max-workers` |
| `-l, --load-average <f>` | off | do not start a new rule while the 1-minute load average exceeds `f` | `make -l`, `ninja -l` |
| `-k, --keep-going [N]` | off | continue past failed rules until `N` failures (`0`/omitted = unlimited); independent branches still complete; exit `1` at the end | `make -k`, `ninja -k N`, `cargo --keep-going`, `gradle --continue` |
| `-B, --always-make` | off | treat every target as out of date (cache is still written) | `make -B`, `cargo clean && build` |
| `-n, --dry-run` | off | print Phase-0 summary and the exact rule commands in execution order; nothing runs, nothing is written | `make -n`, `ninja -n` |
| `-q, --question` | off | run nothing; exit `0` if all targets up to date, `1` otherwise | `make -q` |
| `-t, --touch` | off | mark targets up to date without running rules (records a `touched` build-DB state, never silently equal to a hash match) | `make -t` |
| `-W, --what-if <file>` | none | pretend `<file>` is newer; repeatable | `make -W` |
| `-o, --old-file <file>` | none | pretend `<file>` is old; repeatable | `make -o` |
| `-s, --silent` / `-v, --verbose` | normal | suppress / expand rule echo (`-vv` also prints environment and cache-key inputs) | `make -s`, `ninja -v`, `cargo -v` |
| `-w, --watch` | off | rebuild loop driven by `$std::fs` watch events; debounce `150 ms`; never runs two overlapping graphs | `cargo watch`, `bazel` ibazel |
| `--clean` | off | run `$mk_clean` and purge `.vtramk` build DB + local cache | `make clean`, `ninja -t clean`, `cargo clean` |
| `--dump-dag=<dot\|json\|mermaid>` | off | export dependency graph | `ninja -t graph`, `make -p`, `cmake --graphviz` |
| `--dump-commands` | off | print the compile-command database as JSON (`compile_commands.json` schema) | `ninja -t compdb`, `cmake -DCMAKE_EXPORT_COMPILE_COMMANDS` |
| `--explain-rebuild` | off | for every rule that runs print the reason (`input-changed`, `phase0-changed`, `output-missing`, `cache-ecc-failed`, `forced`, `touched`) | `ninja -d explain`, `cargo -vv` fingerprints |
| `--timings=<html\|json>` | off | per-rule start/finish, lane id, critical path, cache hit flag | `cargo --timings`, `ninja -d stats`, gradle build scan |
| `--locked` / `--frozen` / `--offline` | off | `--locked`: fail if `pkg.lock` would change; `--offline`: no registry access; `--frozen` = both | `cargo --locked/--frozen/--offline` |
| `--sandbox=<on\|off\|strict>` | `on` under `__mk_strict__` | `strict` additionally denies reads of undeclared inputs (`ERR_MK_019`) | Bazel sandboxing, `unshare`-based builders |
| `--remote-cache=<url>` | none | additional read-through cache tier (Section 2.10) | Bazel `--remote_cache`, `sccache`, Gradle remote cache |
| `--keep-state=<N>` | `3` | number of build-DB generations retained for `--explain-rebuild` | n/a |
| `--print-directory` | off | emit `Entering directory` / `Leaving directory` records (recursive builds only) | `make -w` |
| `--verify-seals` | off | **PENDING CONVENTION (R9-CLI-06)**: append a final rule that runs `vetra seal verify` on every seal output (Section 3.3.10) | `cargo verify-project`, `jarsigner -verify` |
| `KEY=VALUE` | none | override `$mk_var` (typed; mismatch is `ERR_MK_020`) | `make VAR=val`, `cmake -D` |

Exit codes: `0` success; `1` a rule failed or `-q` found stale targets; `2` usage error; `3` missing/ambiguous build file or frozen-lockfile mismatch; `7` bootstrap stage mismatch (see [`vetra-cli-architecture-and-commands.md`](vetra-cli-architecture-and-commands.md) §5.3).

## 2.6 Variables, Flavors and Expansion Order

Variables are resolved in a strict, deterministic order so a build is reproducible from `(Phase-0 dunders, CLI KEY=VALUE, environment allowlist, file)`:

| Priority (high to low) | Source | Note |
| :-: | :--- | :--- |
| 1 | `KEY=VALUE` on the command line | typed against the declared `$mk_var` type |
| 2 | `$mk_env` / `$mk_allow_env` values | only names in the allowlist cross the sandbox |
| 3 | `$mk_var` declarations in the file (last one wins, later `$mk_include` overrides earlier) | variables follow last-wins (a duplicate *target* definition, unlike a variable, is `ERR_MK_017`) |
| 4 | Phase-0 `__mk_*__` values | read-only inside rules |
| 5 | built-in defaults | e.g. `ARCH`, `PROFILE`, `JOBS` |

Flavors (GNU make `=`, `:=`, `?=`, `+=` map to the forms below):

| GNU make | Vetra `.vtramk` | Evaluation time |
| :--- | :--- | :--- |
| `X := v` (simple) | `$mk_var: X = v;` | eager, once, at load |
| `X = v` (recursive) | `$mk_var_lazy: X = v;` | lazy, re-expanded at each use; cycle is `ERR_MK_020` |
| `X ?= v` | `$mk_var_default: X = v;` | only if not set by CLI/env |
| `X += v` | `$mk_var_append: X = v;` | list append (typed `[T]`), never string concatenation |
| `X != cmd` | `$mk_var: X = $std::process::capture(cmd)?;` | evaluated eagerly; forbidden under `--sandbox=strict` unless the tool is in `$mk_toolchain` |

> **PENDING CONVENTION (R2-A3-01)**: `$mk_var_lazy`, `$mk_var_default`, `$mk_var_append` are proposed `.vtramk` constructs (build DSL only; not in `docs/conventions/`).

Types of a `$mk_var`: `string`, `bool`, `int64`, `[string]` (path list), `path` (normalized, workspace-relative, `..` escape is `ERR_MK_022`), `enum` (closed set, checked at load). Interpolation uses the existing f-string form `f"... {NAME} ..."`; there is no `$(...)` / `${...}` shell-style expansion, so a stray `$` in a rule string can never be re-expanded (the classic make `$$` problem does not exist).

Worked example (typed variables, defaults, appended lists):

```vetra
$mk_var: ARCH = __mk_arch__;
$mk_var_default: CODEGEN_UNITS = 16;
$mk_var_append: EXTRA_FLAGS = ["--check-cfg", "cfg(bench_mode)"];
$mk_var_lazy: OUT_DIR = f"{__mk_artifact_dir__}/{ARCH}/{PROFILE}";
```

## 2.7 Rule Semantics (Target, Pattern, Phony, Order-Only, Grouped, Intermediate)

| Make / ninja / cmake concept | Vetra `.vtramk` form | Defined behaviour |
| :--- | :--- | :--- |
| Explicit rule `out: in` | `$mk_target: "out" { $mk_depends: [...]; }` | out of date when any input content hash, the rule text hash or a Phase-0 value changed (not mtime) |
| Pattern rule `%.o: %.c` | `$mk_pattern: "build/%.o" <- "src/%.c"` | stem `%` matches one or more path segments; most specific pattern wins; two equally specific matches are `ERR_MK_005` |
| Static pattern rule | `$mk_pattern` with explicit `$mk_targets: [...]` list | restricts the pattern to the listed targets |
| `.PHONY` | `$mk_phony: [...]` | never produce files; always considered stale; declaring a phony name that exists as a file target is `ERR_MK_026` |
| Order-only prerequisite `\| dir` | `$mk_order_only: [...]` | must exist/complete first, never triggers a rebuild |
| Grouped targets `a b &: dep` | `$mk_outputs: ["a", "b"]` on one `$mk_target` | one rule invocation produces all outputs; all are cached/restored atomically |
| `.SECONDARY` / `.INTERMEDIATE` | `$mk_intermediate: true` on a target | intermediates are rebuilt only when a consumer needs them; deleted by `--clean`, never by success |
| `.DELETE_ON_ERROR` | default (no knob) | every rule writes outputs to a `<name>.tmp.<pid>` sibling then renames atomically; a failed rule leaves no partial output |
| `.ONESHELL` | default | one rule body = one process group; there is no per-line shell |
| `.NOTPARALLEL` | `$mk_parallel_safe: false` | serializes that rule only |
| `.EXPORT_ALL_VARIABLES` | not provided | environment is allowlist-only (hermetic) |
| `VPATH` / `vpath` | not provided | all inputs are workspace-relative; use `$mk_include` search roots in `registrar.pkg.yml` |
| `-include` (optional include) | `$mk_include: [{ $path: "x.vtramk"; $optional: true; }]` | missing optional include is silently skipped; present-but-malformed is an error |
| Double-colon rules | not provided | ordering by construction is ambiguous; use `$mk_post` |
| ninja `restat` | `$mk_restat: true` | after the rule, downstream targets are not rebuilt if the output hash is unchanged |
| ninja `generator` | `$mk_generator: true` | output regenerates the `.vtramk` DAG itself (re-load after it runs) |
| ninja `console` pool | `$mk_pool: "console"` | serializes interactive rules |
| cmake custom target / custom command | `$mk_target` with `$mk_outputs` empty (phony) / non-empty | as above |
| bazel `genrule` | `$mk_target` + `--sandbox=strict` | declared inputs/outputs only |

> **PENDING CONVENTION (R2-A3-02)**: `$mk_targets`, `$mk_intermediate`, `$mk_restat`, `$mk_generator`, `$mk_pool`, optional-include record form are proposed `.vtramk` constructs.

## 2.8 Automatic Variables

| GNU make | Vetra | Meaning |
| :--- | :--- | :--- |
| `$@` | `$mk_out[0]` (all: `$mk_out`) | rule outputs |
| `$<` | `$mk_in[0]` | first prerequisite |
| `$^` | `$mk_in` | all prerequisites, de-duplicated, order preserved |
| `$+` | `$mk_in_all` | all prerequisites including duplicates |
| `$?` | `$mk_newer` | prerequisites whose hash changed since the last successful run |
| `$\|` | `$mk_order_in` | order-only prerequisites |
| `$*` | `$mk_stem` | stem matched by `%` |
| `$(@D)` / `$(@F)` | `$mk_dir` / `$mk_base` | directory part / file name of the first output |
| n/a | `$mk_sha256` | content hash of the first output after the rule (`$mk_post` only) |
| n/a | `$mk_jobs_slot` | lane index `0..jobs-1` (for sharded temp dirs) |

> **PENDING CONVENTION (R2-A3-03)**: `$mk_in_all`, `$mk_newer`, `$mk_order_in`, `$mk_base`, `$mk_jobs_slot` (the first five automatic variables `$mk_in`, `$mk_out`, `$mk_stem`, `$mk_dir`, `$mk_sha256` are baseline).

## 2.9 Built-in Functions (Replacement for `$(wildcard ...)`, `$(patsubst ...)`, `$(foreach ...)`)

`.vtramk` expressions are ordinary Vetra expressions evaluated in the Phase-0 interpreter; there is no second macro language. The build-time standard surface is a closed subset of `$std::fs`, `$std::strings`, `$std::iter`:

| GNU make function | Vetra expression | Notes |
| :--- | :--- | :--- |
| `$(wildcard src/*.c)` | `$std::fs::glob("src/*.vtra")` | sorted lexicographically (deterministic); `**` supported |
| `$(patsubst %.c,%.o,$(SRCS))` | `SRCS.map(\|p\| p.with_ext("o").rebase("src", "build"))` | `[string]` methods; closures use the form in [`oop-and-meta-programming.md`](../conventions/oop-and-meta-programming.md) |
| `$(foreach f,$(L),...)` | `$mk_for: f in L { ... }` | expands to N targets at load time |
| `$(filter %.c,$(L))` / `$(filter-out ...)` | `L.filter(...)` / `L.reject(...)` | |
| `$(sort ...)` / `$(dir ...)` / `$(notdir ...)` / `$(basename ...)` / `$(suffix ...)` | `.sorted()` / `.dir()` / `.file_name()` / `.stem()` / `.ext()` | |
| `$(shell cmd)` | `$std::process::capture(cmd)` | forbidden under strict sandbox |
| `$(if c,a,b)` | `$if (c) { a } $else { b }` as expression | |
| `$(call f,args)` | direct `$fn` call | `$fn` defined in the file or imported from a `$mk_include`d `.vtramk` |
| `$(eval ...)` | not provided | no text re-evaluation; use `$mk_for` |
| `$(abspath ...)` / `$(realpath ...)` | `.absolute()` / `.canonical()` | `canonical` follows symlinks; forbidden outside workspace in hermetic mode |
| `ifeq` / `ifdef` | `$mk_if (cond) { ... } $mk_else { ... }` | evaluated at load, not at rule time |

> **PENDING CONVENTION (R2-A3-04)**: `$mk_for`, `$mk_if` / `$mk_else` are proposed load-time constructs of the `.vtramk` DSL.

## 2.10 Build Database, Cache Keys, ECC and Hermeticity

**Build DB** (`<artifact_dir>/.vtramk/`): `graph.vdag` (last loaded DAG, content-addressed), `journal.vjrn` (append-only rule outcomes), `cas/` (content-addressed artifacts), `cas.index`. All files are 4 KiB aligned; the journal page commit is the single atomic SYNC-GATE of the driver (`__pipeline__`-style single-slot commit; no torn journal on power loss).

**Cache key** of a rule (all fields hashed with `__mk_hash__` — `sha256` by default, `blake3` when selected, `off` disables the cache):

```text
key = H( rule_text_hash
       , sorted( (input_path, H(input_bytes)) )
       , toolchain_id           # vetrac build id + target triple + sysroot hash
       , phase0_digest          # __mk_arch__, __mk_prof__, forwarded __comp_*__/__vmem_*__
       , allowed_env_digest     # only $mk_allow_env names and their values
       , pool_policy_version )
```

mtime is **never** an input (parity with Bazel/Gradle input hashing, unlike `make`/`ninja` which compare mtimes; `ninja` additionally keeps `.ninja_log` mtimes — Vetra's `journal.vjrn` replaces `.ninja_log`/`.ninja_deps`).

**Cache tiers** (`__mk_cache__`): `L0` in-process map; `L1` `$vmem.$tier2_dram` or `$vmem.$tier5_storage` directory (default `<artifact_dir>/.vtramk/cas`); `L2` remote (`--remote-cache`, read-through, write-back; entries are signed with the build key and verified before use). Hits are restored by hard link / `reflink` where the filesystem supports it, else by copy; restored files carry the recorded permissions and a fixed mtime (`SOURCE_DATE_EPOCH` = recorded build epoch, or `0` under `--deterministic`).

**ECC** (`__mk_ecc__ <- "secded+crc32c"`): every CAS blob stores a CRC32C per 4 KiB page plus a `secded` code per 64 B; a hit is accepted only after verifying them. A correctable single-bit error is repaired in place and reported as a warning; an uncorrectable error evicts the entry and re-runs the rule (`ERR_MK_007`, non-fatal). Verification is constant-time per page and is a SYNC-GATE only for the page being read.

**Hermetic rules** (`__mk_shell_sandbox__`, `--sandbox`): rules execute with an empty environment plus the allowlist; `PATH` is reconstructed from `$mk_toolchain`; network is denied unless `$allow_net: true`; under `strict`, a read of a workspace path not listed in `$mk_depends`/`$mk_order_only` is `ERR_MK_019` (parity with Bazel sandboxing and Nix builds).

**Reproducibility contract** (`--deterministic`, default in `$bootstrap`): sorted globs; no timestamps in artifacts (`SOURCE_DATE_EPOCH` honoured when set); path prefixes remapped (`--remap-path-prefix`); worker completion order never influences output bytes (outputs are written by rule, not appended); after a successful build the driver can re-run a random 5 % of rules (`--verify-determinism=<pct>`) and compare hashes (mismatch is `ERR_MK_027`).

## 2.11 Discovered Dependencies (Replacement for `gcc -MMD`, ninja `depfile`/`deps = gcc`, `dyndep`)

C/C++ builds need compiler-emitted header dependency files; Vetra does not: `vetrac` knows the module import graph exactly (`$import`, `$module`, `$mk_include`). The driver therefore asks the compiler for the **import closure** of each compilation unit before hashing:

```text
vetrac compile <unit.vtra> --emit=deps -o build/<unit>.vdep   # one record per resolved module + std/lib package hash
```

Every `vpi.vtra` facade met while resolving the closure is a recorded input of the unit (its content hash joins the rule's cache key), and a `$module` child is an input of its package even when only the facade's exports are used downstream; `vetra build` / `vetrac compile --workspace` resolve directory packages by [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) Section 10 and report `ERR_PKG_VPI_*` ids before any rule runs. A `.vtramk` that lists sources by glob must not list files that a `vpi.vtra` does not declare (`WARN_PKG_VPI_ORPHAN_FILE`).

The `.vdep` file is consumed by the driver (never by `make`-syntax parsers), merged into the rule's input set, and stored in `journal.vjrn`. Foreign sources (`$translate: true`) contribute the foreign compiler's own dependency file (`.d`, ninja depfile format) through `$mk_depfile: "<path>"`, parsed by `$std::file` with the ninja `deps = gcc` subset (escaped spaces, `\` continuation).

| Upstream mechanism | Vetra |
| :--- | :--- |
| `gcc -MMD -MP` | `vetrac compile --emit=deps` (no phony header stubs needed; deleted inputs are detected by hash/absence) |
| ninja `deps = msvc` | not provided (no `/showIncludes` parsing needed) |
| ninja `dyndep` | `$mk_dyndeps: "<file.vdyn>"` — a rule may produce a file of additional edges consumed before the dependent rules are scheduled (Fortran modules / C++20 module-scan parity) |
| cargo `dep-info` | same as `.vdep` |
| CMake `depfile` / `IMPLICIT_DEPENDS` | same as `.vdep` |

> **PENDING CONVENTION (R2-A3-05)**: `$mk_depfile`, `$mk_dyndeps` proposed; a malformed depfile/dyndep file is `ERR_MK_025`.

## 2.12 Scheduling, Pools and the Jobserver

- **Scheduler**: ready-queue ordered by critical-path length (longest remaining downstream chain first); ties by target name for determinism of the *schedule trace* (not of outputs). Rules become `$handle[RuleOutcome]`; completion is signalled with `$intr_cycle` from the worker, never polled.
- **Pools** (`$mk_pool: "link"`; ninja `pool`): a named concurrency limit, declared once: `$mk_pool_def: "link" { $depth: 2; }`. Default pools: `console` (depth 1, inherits the TTY), `link` (depth = `max(1, jobs/4)`), `cpu` (depth = `jobs`).
- **Jobserver**: `vetra make` publishes a POSIX jobserver (`--jobserver-auth=R,W` in `MAKEFLAGS`) so child `make`, `cargo`, `ninja` and `vetra make` invocations share one `-j` budget (parity with GNU make 4.4 FIFO jobserver and cargo's jobserver client). An invalid or closed jobserver descriptor is `ERR_MK_023`.
- **Memory pressure**: `__mk_vmem__` reserves `$vmem` pages for worker arenas; if reservation fails the driver lowers `jobs` rather than failing.
- **Rule timeout**: `$mk_timeout: <seconds>` (default none) — exceeded is `ERR_MK_028` and the process group receives `SIGTERM`, then `SIGKILL` after `5 s`.
- **Recursion**: `$(MAKE)`-style recursion is discouraged; `$mk_include` composes graphs into one DAG (the classic "recursive make considered harmful" problem is avoided by construction). `vetra make -C subdir` still works and inherits the jobserver.

> **PENDING CONVENTION (R2-A3-06)**: `$mk_pool_def`, `$mk_pool`, `$mk_timeout` proposed.

## 2.13 Configuration Presets, Options and Install Rules

| Upstream concept | `.vtramk` / manifest form | Note |
| :--- | :--- | :--- |
| cargo `[profile.dev]`/`[profile.release]` | `$profiles` in `registrar.pkg.yml` + `__mk_prof__` | profile selects `-O`, `debug-assertions`, `panic`, `lto`, `codegen-units` |
| cmake presets (`CMakePresets.json`) | `$mk_preset: "ci-aarch64" { $vars: { ARCH: "aarch64"; PROFILE: "$release"; }; }` selected with `vetra make --preset ci-aarch64` | presets may inherit: `$inherits: ["base"]` |
| cmake `option()` / `cache variable` | `$mk_var` with `$doc: "..."`, shown by `vetra make --list-vars` | |
| cmake `install()` / `make install` | `$mk_install: { $files: [...]; $dest: "{PREFIX}/bin"; $mode: 0o755; }` target `install`; honours `DESTDIR` | atomic: files are staged then renamed |
| cmake `ctest` / `make check` | `$mk_target: "test"` running `vetra test`; failing tests set exit `4` | |
| cpack / `cargo package` | `vetra pkg publish --dry-run` ([`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md)) | |
| cargo `build.rs` | `$mk_target` with `$build_dependencies` host plugins | always compiled for the host triple |
| cargo `--features` | `KEY=VALUE` `FEATURES=a,b` -> forwarded as `--features` | features must be additive |
| gradle `--refresh-dependencies` / maven `-U` | `vetra pkg update` then `vetra make --locked` | |
| gradle toolchains | `$mk_toolchain` with `$vetrac_version: "^1.0"`; mismatch is `ERR_MK_021` | |

> **PENDING CONVENTION (R2-A3-07)**: `$mk_preset`, `$mk_install`, `--preset`, `--list-vars` proposed.

## 2.14 Extended Worked Example: Cross-Compiled Workspace with Codegen, Tests and Install

```vetra
__mk_jobs__          <- "auto";
__mk_arch__          <- "aarch64";
__mk_prof__          <- "$release";
__mk_hash__          <- "blake3";
__mk_cache__         <- $vmem.$tier5_storage;
__mk_ecc__           <- "secded+crc32c";
__mk_strict__        <- true;
__mk_default_target__ <- "dist";
__mk_artifact_dir__  <- "./build";
__mk_shell_sandbox__ <- { $allow_net: false; $hermetic_path: true; };

$mk_phony: ["dist", "test", "install", "clean"];
$mk_pool_def: "link" { $depth: 2; }

$mk_var: PREFIX = "/usr/local";
$mk_var: SRC_DIRS = ["core", "net", "cli"];
$mk_var_lazy: OBJ_DIR = f"{__mk_artifact_dir__}/{__mk_arch__}";

$mk_toolchain: { $compiler: "vetrac"; $target: __mk_arch__; $profile: __mk_prof__; $vetrac_version: "^1.0"; }

# 1. Generated sources (restat: unchanged output does not trigger downstream rebuilds)
$mk_target: "build/gen/wire.vtra" {
    $mk_depends: ["proto/wire.schema"];
    $mk_outputs: ["build/gen/wire.vtra"];
    $mk_restat: true;
    $mk_rule: { $exec: f"vetra codegen --schema {$mk_in[0]} -o {$mk_out[0]}"; }
}

# 2. One object per module, expanded at load time
$mk_for: dir in SRC_DIRS {
    $mk_for: src in $std::fs::glob(f"{dir}/**/*.vtra") {
        $mk_target: f"{OBJ_DIR}/{src.stem()}.vobj" {
            $mk_depends: [src, "build/gen/wire.vtra"];
            $mk_outputs: [f"{OBJ_DIR}/{src.stem()}.vobj"];
            $mk_inputs_sha256: true;
            $mk_rule: { $exec: f"vetrac compile {src} --emit=obj --target={__mk_arch__} -o {$mk_out[0]}"; }
        }
    }
}

# 3. Link (pooled; at most 2 concurrent linkers)
$mk_target: "build/netd" {
    $mk_depends: $std::fs::glob(f"{OBJ_DIR}/*.vobj");
    $mk_outputs: ["build/netd"];
    $mk_pool: "link";
    $mk_timeout: 600;
    $mk_rule: { $exec: f"vetrac link {$mk_in} --emit=elf64 --lto=thin -o {$mk_out[0]}"; }
}

$mk_target: "test" {
    $mk_depends: ["build/netd"];
    $mk_rule: { $exec: "vetra test --target=aarch64 --runner=qemu-user"; }
}

$mk_install: { $files: ["build/netd"]; $dest: f"{PREFIX}/bin"; $mode: 0o755; }
$mk_target: "dist" { $mk_depends: ["build/netd"]; }
```

`$test:`-style verification of the build system itself (cycle detection, hash determinism, jobserver sharing, ECC repair) is in Section 6.3; micro-benchmark of the scheduler in Section 6.4.

---

## 2.15 VBF, Sealing and Bundle Stages in `.vtramk`

Three additive constructs describe the platform stages in a build file (**PENDING CONVENTION R9-CLI-06**; each has an equivalent plain `$mk_rule: { $exec: ... }` form that works today, so a build file never depends on the sugar):

| Construct | Purpose | Equivalent command |
| :--- | :--- | :--- |
| **`$mk_vbf: "<out.vbf>" { $mk_depends: [...]; $strip_debug: bool; }`** | emit the canonical VBF module of the listed sources (target-independent; the same bytes on every host) | `vetrac emit-vbf` / `vetrac compile --emit=vbf` (Section 3.3.11) |
| **`$mk_seal: "<out>" { $input: "<artifact>"; $mode: "sign"\|"seal"; $sign_with: "<key-ref>"; $recipients: [...]; $targets: [...]; $payload: "vbf"\|"source"\|"none"; $expire: "<dur>"; $counter: "auto"\|N; $deterministic: bool; $required: bool; }`** | sign or seal one artifact after linking | `vetra seal <artifact> ...` (reference file Section 4.1) |
| **`$mk_bundle: "<out>" { $members: [...]; $kind: "fat"\|"vlib"; }`** | assemble a fat multi-target container or a `.vlib` with typed payload from per-target outputs | Section 3.3.9 |

Rules:

1. **A build file can never switch a scope on.** A `$mk_seal` rule is executed as a seal only when the invoking CLI (flag, configuration key or environment) has the matching scope on (`share` or `cross` for `seal`, `internal` for `sign`); otherwise it runs as a **pass-through** (the input becomes the output unchanged, a `-v` note is printed) so the same build file works for local builds. `$required: true` turns the pass-through into `ERR_CLI_BAD_FLAG` ("rule requires `--seal=<scope>`"), the build-file form of `seal.require`.
2. **No secret ever appears in a build file, in `$mk_env` or in the build database.** Key references (`ik`, aliases, `key_id`, `pkcs11:<uri>`) are names; PINs and passphrases come only through inherited descriptors (Section 3.3.14). `$mk_allow_env` cannot allow `VETRA_SEAL*` variables under `__mk_shell_sandbox__` unless listed explicitly (the existing `VETRAC_FLAGS` rule).
3. The seal rule is `$mk_parallel_safe: true` but runs in its own pool (`$mk_pool_def: "seal" { $depth: 2; }`) because the seal agent serializes signing.
4. Seal rules are ordered **after** link and **before** install, package and publish rules; `$mk_depends` on a seal output is the way to require it (Section 3.3.10).

```vetra
$mk_pool_def: "seal" { $depth: 2; }

$mk_target: "dist/app" {
    $mk_depends: ["build/x86_64/app", "build/aarch64/app", "build/app.vbf"];
    $mk_outputs: ["dist/app.vseal"];
    $mk_rule: { $exec: f"vetra seal build/x86_64/app --seal-mode=seal --seal-targets=x86_64-unknown-linux-gnu,aarch64-unknown-linux-gnu --payload-from build/app.vbf -o dist/app.vseal"; }
}

$mk_vbf: "build/app.vbf" {
    $mk_depends: ["src/**/*.vtra"];
    $strip_debug: true;
}

$mk_seal: "dist/app.vseal" {
    $input: "build/x86_64/app";
    $mode: "seal";
    $sign_with: "ik";
    $recipients: ["prod-1"];
    $targets: ["x86_64-unknown-linux-gnu", "x86_64-pc-windows-msvc"];
    $payload: "vbf";
    $deterministic: true;
    $required: false;
}
```

(The first target is the plain-`$exec` form; the `$mk_seal` block is the same stage as sugar. A real build file uses one of the two for a given output.)

# 3. `vetrac compile` / `vetra build` / `emit-*` CLI SPECIFICATION

## 3.1 Subcommand Set

```text
vetrac compile  <INPUT.vtra | --workspace registrar.pkg.yml> [FLAGS]   # full pipeline to --emit kind
vetra  build    [INPUT.vtra | --workspace registrar.pkg.yml] [FLAGS]   # package-aware wrapper (resolves pkg.lock first)
vetrac check    <INPUT.vtra | --workspace ...>                          # front-end + borrow check, no codegen
vetrac link     <UNIT.vobj...> [-o out] [--emit=bin|elf64|pe32+|macho|so|dll|dylib]
vetrac emit-ir  <INPUT.vtra> [-o out.vir] [--pass-dump] [--pass-dump=<name>]
vetrac emit-vbf <INPUT.vtra | --workspace registrar.pkg.yml> [-o out.vbf] [--vbf-*]   # canonical VBF module (Section 3.3.11)
vetrac emit-asm <INPUT.vtra> --target=<x86_64|aarch64|nvptx64|spirv64> [-o out.s]
vetrac print    <cfg|target-list|target-features|sysroot|crate-name|file-names|native-static-libs|diagnostic-codes>
vetrac explain  <E####|ERR_*>                                           # prints the long form of a diagnostic
```

All of them are **ASYNC** drivers: each translation unit becomes a `$handle[UnitResult]`; the only SYNC-GATE is the atomic object-file rename. They share the flag grammar below.

## 3.2 Core Flags (Existing Table, Kept)

| Flag | Values / Default | Compiler Effect |
| :--- | :--- | :--- |
| **`-O0 .. -O3`** | `-O0` (`$dev`), `-O2`, `-O3` (`$release`) | Configures Phase-0 `__comp_opt__` & VIR optimization schedule |
| **`--lto=<off\|thin\|full>`** | `thin` in `$release` | Cross-module link-time optimization |
| **`--emit=<kind>`** | `bin`, `elf64`, `pe32+`, `macho`, `obj`, `lib`, `staticlib`, `so`, `dll`, `dylib`, `cdylib`, `wheel`, `ir`, `asm`, `deps`, `metadata`, `link`, `vmar` and `vbf` (Section 3.3.1) | Selects output container format (`vetra_obj`); the complete value table is Section 3.3.1 |
| **`-o, --output <path>`** | Output binary/artifact path | Destination path |
| **`--deterministic`** | Boolean (`true` in `$bootstrap`) | Strips timestamps/random build-IDs for bit-exact SHA-256 output |
| **`--dump-pipeline-graph`** | Boolean | Emits `$pl` / `$ppl` / `$std::flowchart` topology (Mermaid/DOT/SVG) |
| **`--dump-state-machine`** | Boolean | Emits DOT/Mermaid graphs of all `$stmac` FSMs & `$state_*` structs |
| **`--dump-vmem-map`** | Boolean | Prints Phase-0 `__vmem_tiers__` / `__vmem_addrs__` reservation map |
| **`--translate-all`** | Boolean | Pre-compiles all `$translate: true` foreign modules AOT |

## 3.3 Extended Flag Reference and Upstream Mapping

### 3.3.1 Output kinds (`--emit=`)

| `--emit=` value | Result | Closest upstream |
| :--- | :--- | :--- |
| `bin` / `elf64` / `pe32+` / `macho` | executable for host / explicit container | `cc -o`, `rustc --crate-type bin` |
| `obj` | relocatable `vetra_obj` (`.vobj`) | `cc -c`, `rustc --emit=obj` |
| `lib` | Vetra library (`.vlib`, for `$import`): metadata plus a **typed payload** (`native` objects for a native `--target`, `vm` modules for `--target=vvm`); see Section 3.3.1a | `rustc --crate-type rlib`, `javac` `.class` tree |
| `vbf` | canonical, target-independent VBF module (`.vbf`; text form `.vbfs` with `--emit-vbf-text`) for sealing as the portable payload, for cross-compilation and for library exchange ([`../platform/vbf/1-overview-and-goals.md`](../platform/vbf/1-overview-and-goals.md)); no `--target` selects code (Section 3.3.11) | LLVM bitcode is **not** this (`--emit=llvm-ir` of the compilation engine) |
| `vmar` | VVM bytecode image (`.vmar`) for the virtual target `vvm` ([`../platform/vvm/2-bytecode-and-vmar-image-format.md`](../platform/vvm/2-bytecode-and-vmar-image-format.md)); implies `--target=vvm` | `javac` `.class`, `jar` entry |
| `staticlib` | archive for foreign link (`.a` / `.lib`) | `ar rcs`, `--crate-type staticlib` |
| `so` / `dll` / `dylib` / `cdylib` | shared object with C ABI exports only | `cc -shared`, `--crate-type cdylib` |
| `wheel` | Python-loadable extension wheel | `maturin`, `setuptools` ext |
| `ir` / `asm` | `.vir` text IR / assembly | `cc -S`, `--emit=llvm-ir,asm` |
| `deps` | import-closure record (`.vdep`, Section 2.11) | `gcc -MMD`, `rustc --emit=dep-info` |
| `metadata` | type-checked interface only (no codegen) | `rustc --emit=metadata`, `cargo check` |
| `link` | final link step output | linker driver |

Several kinds can be requested together (`--emit=obj,asm,deps`); `-o` is then a directory (`ERR_CLI_OUTPUT_PATH_INVALID` if it is a file).

**`vmar` and the virtual target `vvm` (Resolution of Conflict C-1 / R6-VDK-06).** `--emit=vmar` and `--target=vvm` imply each other; `vvm` is a driver-level virtual target, not an ISA row of [`targets.md`](../vetra/targets.md), and `--mcpu` is not valid with it (`ERR_CLI_BAD_TARGET_TRIPLE`). `--emit=vmar` with a native `--target`, or `--target=vvm` with a native kind (`bin`, `obj`, `so`, ...), is `ERR_CLI_BAD_EMIT_KIND`, exit `2`. Until the bytecode generator is wired into `vetrac`, `vmtool compile src.vtra -o out.vmar` produces the same image. The full contract is [`vetra-cli-architecture-and-commands.md`](vetra-cli-architecture-and-commands.md) Section 7.4.

### 3.3.1a The two meanings of `.vlib` (Resolution of Conflict C-5 / R6-VDK-05)
The compiler documents defined `.vlib` as *metadata plus objects*; the runtime documents ([`../platform/vre/3-module-discovery-resolution-and-versioning.md`](../platform/vre/3-module-discovery-resolution-and-versioning.md)) define a shipped `.vlib` as *a set of `.vmar` modules with an export table*. The CLI resolves the naming, not the byte layout: **one extension, one command, a typed payload.**

| Payload type | Produced by | Consumed by | Reported by `vetra inspect` as |
| :--- | :--- | :--- | :--- |
| `native` | `vetrac compile --emit=lib --target=<native>` | `$import` / `--extern name=path` at link time | `kind: lib, payload: native` |
| `vm` | `vetrac compile --emit=lib --target=vvm` (equivalently `--emit=lib,vmar`) | the VRE module resolver; `--extern` at compile time | `kind: lib, payload: vm` |
| `native+vm` | both targets in one invocation (`--target=x86_64,vvm`) or a fat container (Section 3.3.9) | either consumer picks its payload | `kind: lib, payload: native+vm` |

Both payload types carry the same `META` surface (the `$export` signatures and types), so one `--extern` resolves identically for both. The byte layout of the container stays owned by VVM/VRE (R6-VVM-04, R6-VRE-03) and is **PENDING CONVENTION (R9-CLI-04)** on the CLI side only for the name `payload`; `vetra pkg publish` publishes a `.vlib` of any payload type (Section 3.3.9).

### 3.3.2 Codegen options (`-C <key>=<value>`)

| Key | Values (default) | Effect | Upstream |
| :--- | :--- | :--- | :--- |
| `opt-level` | `0`,`1`,`2`,`3`,`s`,`z` (`0` dev, `3` release) | alias of `-O<n>` | `rustc -C opt-level`, `gcc -O` |
| `debuginfo` | `0`,`line-tables-only`,`2` | DWARF 5 (ELF/Mach-O) or CodeView (PE) | `-g`, `-g1`, `-g3`, `-C debuginfo` |
| `panic` | `unwind`,`abort` (`unwind`) | see [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) §2.2 | `-C panic`, `-fno-exceptions` |
| `lto` | `off`,`thin`,`full` | cross-module LTO | `-flto`, `-C lto` |
| `codegen-units` | `1..256` (`16`; `1` in `$bootstrap`) | parallel CGU split; `1` maximises inlining | `-C codegen-units` |
| `target-cpu` | `native`, `x86-64-v3`, `znver4`, `neoverse-v2`, `apple-m3`, `sm_90` ... | scheduling + ISA baseline | `-march=`, `-mcpu=`, `-C target-cpu` |
| `target-feature` | `+avx512f,-sse4a,+sve2,+sme` ... | explicit ISA features | `-m<feature>`, `-C target-feature` |
| `relocation-model` | `pic`,`pie`,`static`,`dynamic-no-pic` | position independence | `-fPIC`, `-fPIE`, `-C relocation-model` |
| `code-model` | `small`,`medium`,`large`,`kernel` | addressing model | `-mcmodel` |
| `link-arg` / `link-args` | string | pass through to linker driver | `-Wl,...`, `-C link-arg` |
| `linker` / `linker-flavor` | `vlink`,`ld.lld`,`ld`,`link.exe` (`vlink`) | choose linker | `-fuse-ld`, `-C linker` |
| `strip` | `none`,`debuginfo`,`symbols` | post-link strip | `strip`, `-C strip` |
| `inline-threshold` | integer | inliner cost cap | `-C inline-threshold` |
| `overflow-checks` | `on`,`off` (`on` dev, `off` release) | arithmetic overflow traps (a checked-arithmetic `$panic`) | `-C overflow-checks`, `-ftrapv` |
| `debug-assertions` | `on`,`off` | `$debug_assert` enabled | `-C debug-assertions`, `-DNDEBUG` |
| `force-frame-pointers` | `on`,`off` (`off`; `on` in profile builds) | keep `rbp`/`x29` chain for profilers | `-fno-omit-frame-pointer` |
| `soft-float` / `float-abi` | `off`/`hard`,`soft` | FPU use | `-msoft-float`, `-mfloat-abi` |

Unknown keys or values are `ERR_CLI_BAD_CODEGEN_OPTION`.

### 3.3.3 Search paths, defines and linking

| Vetra flag | Meaning | C/C++ | Rust | Java | Python |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `--cfg <name[=value]>` | set a `@cfg(...)` predicate | `-D` | `--cfg` | n/a | n/a |
| `--check-cfg <spec>` | declare valid cfg names (typos become warnings) | n/a | `--check-cfg` | n/a | n/a |
| `-L <dir>` / `--lib-path` | native library search directory | `-L` | `-L` | `-Djava.library.path` | `LD_LIBRARY_PATH` |
| `-l <name[:kind]>` | link native library (`static`,`dylib`,`framework`) | `-l` | `-l` | `System.loadLibrary` | `ctypes.CDLL` |
| `--module-path <dirs>` | extra `.vlib` roots (in addition to `pkg.lock` cache) | `-I` | `--extern`/`-L dependency=` | `--module-path` | `PYTHONPATH` |
| `--extern <name=path>` | pin a dependency to a `.vlib` | n/a | `--extern` | `-cp` | n/a |
| `--sysroot <dir>` | cross sysroot | `--sysroot` | `--sysroot` | `--system` | n/a |
| `--target <triple>` | target triple (`aarch64-unknown-linux-gnu`, `x86_64-pc-windows-msvc`, `aarch64-apple-darwin`, `nvptx64-nvidia-cuda`, `spirv64-vulkan`, `vetra-mpu-v1`) | `--target`/`-march` | `--target` | `--release` | n/a |
| `--remap-path-prefix FROM=TO` | rewrite paths in debug info and `$file` | `-ffile-prefix-map` | `--remap-path-prefix` | n/a | n/a |
| `--crate-name` / `--pkg-name` | override package name | n/a | `--crate-name` | n/a | n/a |
| `-Z` style unstable flags | not provided; use `$experimental` features in `$profiles` | | `-Z` | `--enable-preview` | `-X` |

### 3.3.4 Diagnostics control

| Flag | Effect | Upstream |
| :--- | :--- | :--- |
| `--warn <lint>` / `--allow <lint>` / `--deny <lint>` / `--forbid <lint>` | lint levels (`forbid` cannot be overridden by `@warn.allow`) | `-W`/`-A`/`-D`/`-F`, `-Wall -Werror` |
| `--cap-lints <level>` | upper bound for dependency lints (default `warn` for registry deps) | `--cap-lints` |
| `--error-format=<human\|short\|json\|sarif>` | rendering | `--error-format`, `-fdiagnostics-format` |
| `--message-format=<human\|json\|json-render-diagnostics>` | build-event stream (JSON Lines on `stdout`) | `cargo --message-format` |
| `--color=<auto\|always\|never>` | ANSI | `-fdiagnostics-color` |
| `--diagnostic-width <n>` | wrap width | `--diagnostic-width` |
| `--explain <E####>` | long description + example | `rustc --explain`, `cppcheck --errorlist` |
| `-fmax-errors <n>` (`--max-errors`) | stop after `n` errors (default `100`) | `-fmax-errors`, `-Xmaxerrs` |
| `--fix` / `--fix-dry-run` | apply machine-applicable suggestions | `cargo fix`, `clang-tidy --fix` |

### 3.3.4a Feature switches

Language features that a program can be compiled without. The switches are the compiler's ([`../audit/compiler-and-kernels.md`](../audit/compiler-and-kernels.md), "Feature switches"); `vetra compile`, `build`, `check` and `emit-vbf` take them and `vetrac` takes the same words.

| Flag | Effect |
| :--- | :--- |
| `--disable=<name,...>` | switch features off; may be repeated, the lists add up |
| `--enable=<name,...>` | ask for features to be on; every feature that is on by default already is, and the two that are off by default cannot be switched on yet (below) |
| `--preset=kernel` | the kernel rules for the program |

| Switch | Refuses | Default | Kernel preset |
| :--- | :--- | :--- | :--- |
| `exceptions` | `$try`, `$throw` | on | off |
| `classes` | `$cls`, `$class` | on | off |
| `inheritance` | a class with a parent | on | off |
| `dynamic_dispatch` | `&dyn Trait`, classes with overridden methods | on | off |
| `containers` | the types `$list`, `$dict`, `$set` | on | off |
| `generics` | generic declarations | on | only declarations with a size parameter (`const N: uint64`) |
| `state_machines` | `$stmac` | on | on |
| `async` | `$async`, `$spawn`, `$await`, routines, `$chan` | on | on |
| `floats` | float types and literals | on | on |
| `simd` | vector types and `__simd_*__` | on | on |
| `tensors` | `$tensor` | on | on |
| `gpu` | nothing yet: the compiler has no GPU call construct | on | on |
| `python_layout` | the python style layout (not built) | off | off |
| `dynamic_values` | values without a static type: python style sources run by the interpreter only; native compilation refuses them | off | off |

Borrow checking and memory safety are not switches and cannot be switched off.

- Switches act on the file named on the command line and on every file outside the toolchain tree, dependencies and every chosen workspace member included; the prelude is never restricted. The kernels of the toolchain tree (`vdk/tools/vetrac/kernels`) are under the kernel preset by themselves, and `--enable` does not lift it there: a use of such a feature is refused by the kernel rule, and `--enable` of a feature the preset takes away, given for a source in a folder of that name, is noted as `W_CLI_KERNEL_PRESET`.
- A use of a switched off feature is a compile error that names the switch (`E11302`, status 1). A container reached only through an inferred or imported result type is not refused.
- `vetra print feature-switches` lists one switch per line: `<name> default=<on|off> kernel=<on|off|sized>`.
- Refused before anything is read or written, with status 2 (`ERR_CLI_BAD_FLAG`): an unknown or empty name; a name both enabled and disabled; `--preset` with another value than `kernel`; `--preset=kernel` with `--enable` of a feature the preset switches off or of `generics`; `--enable=python_layout` (not built) and `--enable=dynamic_values` (the interpreter is not built); any switch with `--from-vbf`, since a module holds no source.
- `--disable=python_layout` and `--disable=dynamic_values` are accepted and change nothing: both are off.
- Not taken from the environment: `VETRAC_FLAGS` refuses the three flags. Not taken by `vetra test`, because the test runner passes no compiler words. There is no manifest key for them: the manifest key `$features` is the optional features of a package ([`../conventions/modules-and-package-manager.md`](../conventions/modules-and-package-manager.md), Section 1.3), which is something else.

### 3.3.5 Instrumentation, sanitizers and profile data

| Flag | Values | Effect |
| :--- | :--- | :--- |
| `--sanitize=<list>` | `address`,`undefined`,`thread`,`memory`,`leak`,`vmem`,`cfi`,`shadow-stack`,`hwaddress`,`memtag` | instrument; `vmem` validates `$vmem` tier/ownership at runtime (`E8301`-`E8317`); combinations follow LLVM compatibility (`address`+`thread` rejected, `ERR_CLI_BAD_CODEGEN_OPTION`) |
| `--coverage` / `--coverage=<line\|branch\|mcdc>` | | emit `.vprof` counters (gcov / `-C instrument-coverage` parity) |
| `--pgo-gen <dir>` / `--pgo-use <file>` | | instrumentation PGO (`-fprofile-generate`/`-fprofile-use`) |
| `--sample-profile <file>` | | AutoFDO / perf-based profile |
| `--emit-stack-sizes` | | per-function stack usage for `$baremetal` budgets |
| `--timings` | `html`,`json` | compile-phase timings (parse, resolve, check, borrow, mono, VIR passes, codegen, link) |

### 3.3.6 `vetrac print` keys

`cfg` (all active `@cfg` predicates for the target), `target-list`, `target-features`, `target-cpus`, `sysroot`, `file-names` (artifact names for the chosen `--emit`), `native-static-libs` (extra `-l` needed to link a `staticlib`), `diagnostic-codes` (registry dump of [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) §8.2), `feature-switches` (Section 3.3.4a). An unknown key is `ERR_CLI_UNKNOWN_PRINT_KEY`.

### 3.3.7 Environment variables

| Variable | Meaning | Precedence |
| :--- | :--- | :--- |
| `VETRA_HOME` | toolchain root (`lib/`, `std/`, `bin/`) | below CLI |
| `VETRA_TARGET`, `VETRA_PROFILE`, `VETRA_THREADS`, `VETRAC_FLAGS` | see [`vetra-cli-architecture-and-commands.md`](vetra-cli-architecture-and-commands.md) §5.1 | |
| `VETRA_CACHE_DIR` | override the global package/artifact cache (`$vmem.$tier5_storage` path) | |
| `SOURCE_DATE_EPOCH` | pins embedded timestamps (honoured with or without `--deterministic`) | |
| `NO_COLOR`, `CLICOLOR_FORCE` | color control | `--color` wins |
| `VETRA_SEAL`, `VETRA_SEAL_MODE`, `VETRA_SEAL_TRUST`, `VETRA_SEAL_CACHE`, `VETRA_SEAL_DIR`, `VETRA_SEAL_GRANT` | code-protection toggles and paths ([`vetra-seal-keys-and-vbf-cli.md`](vetra-seal-keys-and-vbf-cli.md) Section 5.3); never hold secrets; ignored in a sandbox unless allow-listed | below CLI |
| `MAKEFLAGS` | jobserver hand-off to child builds | internal |
| `CC`, `CXX`, `AR`, `LD`, `PKG_CONFIG_PATH` | only for `$translate: true` foreign modules and `-l` discovery; ignored in sandbox unless allowlisted | |

### 3.3.8 Cross-tool equivalence table

| Task | gcc / clang | rustc / cargo | javac / maven / gradle | python | `vetrac` / `vetra` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Compile one unit | `cc -c a.c` | `rustc --emit=obj a.rs` | `javac A.java` | `python -m py_compile a.py` | `vetrac compile a.vtra --emit=obj` |
| Release build | `-O2 -DNDEBUG` | `cargo build --release` | `mvn -Prelease package` | `python -m build` | `vetra build --profile=$release` |
| Check only | `-fsyntax-only` | `cargo check` | `javac -proc:none` | `python -m compileall` / `mypy` | `vetrac check` |
| Dump IR | `-emit-llvm -S` | `--emit=llvm-ir` | `javap -c` | `dis` | `vetrac emit-ir` |
| Cross compile | `--target= --sysroot=` | `--target=` | n/a | `cibuildwheel` | `--target= --sysroot=` |
| Reproducible build | `SOURCE_DATE_EPOCH`, `-ffile-prefix-map` | `--remap-path-prefix` | `project.build.outputTimestamp` | `SOURCE_DATE_EPOCH` | `--deterministic --remap-path-prefix` |
| Link-time optimisation | `-flto=thin` | `-C lto=thin` | `jlink` (module trim) | n/a | `--lto=thin` |
| Static analysis | `--analyze`, `clang-tidy` | `cargo clippy` | `spotbugs` | `ruff` | `vetra lint` |
| Compilation database | `-MJ`, `bear` | `rust-project.json` | n/a | n/a | `vetra make --dump-commands` |

### 3.3.9 Targets and Outputs: Sealed Bundles and Fat Multi-Target Containers

The seal set ([`../platform/seal/3-container-format.md`](../platform/seal/3-container-format.md)) defines the container; the build system produces it. Output kinds and where the protection lives:

| Output | Extension / host | Produced by | Contents |
| :--- | :--- | :--- | :--- |
| plain artifact | `.vmar`, ELF, PE, Mach-O, `.so`/`.dll`/`.dylib`, `.vlib` | `--emit=...` as before | unchanged |
| sign-only `.vmar` | `.vmar` with flag `SIGNED` and a `SIG` section | `--seal=internal` (mode `sign`) | the image plus a metadata block (signature records, no wraps) |
| sealed file | `.vseal` | `--seal-stub=none` | metadata block at the top, encrypted sections |
| sealed native wrapper | the usual executable name (`app`, `app.exe`) | `--seal-stub=auto` (default) | an unencrypted launcher stub that carries the sealed container; the original image is stored encrypted |
| detached signature | `<name>.vsig` | libraries loaded by foreign loaders (cannot be encrypted) | signature over the artifact, trust by key |
| **fat multi-target container** | any of the above with flag `FAT` | `--seal-targets=<t1,t2,...>` | one machine slice per target, optionally one shared VBF module (`--seal-payload=vbf`) and per-target debug symbols |
| VBF module | `.vbf` (text form `.vbfs`) | `--emit=vbf` / `vetrac emit-vbf` (Section 3.3.11) | the canonical, target-erased module |
| `.vlib` with typed payload | `.vlib` | `--emit=lib` (Section 3.3.1a) | `native`, `vm` or `native+vm` payload, optionally with a cleartext `INTERFACE` (`--seal-interface`) |

**Building a fat container.** `vetra build --seal=share,cross --seal-targets=a,b` is the single-command form: the driver compiles the package once per listed target with the host's Stage-2 `vetrac` (cross compilation never uses the target's compiler), emits the VBF module **once**, then seals all slices and the module into one container. A consumer picks the slice matching its OS, architecture, ISA level and CPU features; if none matches and `cross` is on, the VRE rematerializes from the VBF module. `--seal-targets` entries are validated like `--target` (`ERR_CLI_BAD_TARGET_TRIPLE`; the virtual target `vvm` is allowed and yields a `.vmar` slice). The workspace form is `$mk_bundle: ... { $kind: "fat"; }` (Section 2.15). `--seal-payload=none` yields a container that runs only on the listed targets; `--seal-payload=source` embeds encrypted source instead of VBF.

Output naming: with `--seal-stub=auto` the sealed wrapper replaces the usual output name (`-o dist/app` gives `dist/app` or `dist/app.exe`); with `--seal-stub=none` the extension `.vseal` is appended. `-o` with several `--emit` kinds is a directory (Section 3.3.1).

### 3.3.10 The Seal Stage: Position in the Pipeline

```text
sources --> check --> compile (per target) --> link --> [emit VBF once] --> seal/sign --> install | package | publish
                                                                   ^
                                  runs only when a producer scope is on; otherwise a pass-through
```

| Property | Rule |
| :--- | :--- |
| position | **after** linking, **before** install, package and publish; a rule that consumes a sealed output lists it in `$mk_depends` |
| trigger | the invoking CLI's scopes (`--seal`, `seal.*`, `VETRA_SEAL`, policy floor); a build file or manifest cannot enable `share` or `cross` (reference file Section 2.1) |
| execution | `ASYNC`; the seal agent serializes signing; the atomic file rename of the output is the only gate |
| cache | the build cache (Section 2.10) stores **plaintext** artifacts only (compiled slices, the VBF module). The seal rule's key hashes the plaintext hashes, the mode, recipients' `key_id`s, the signer `key_id`, targets, payload kind, counter and expiry; **never a secret**. A sealed output is stored in the cache only with `--seal-deterministic` (otherwise ciphertext differs per run) and is verified by signature before reuse like any `L2` entry |
| remote cache | sealed outputs are never written to a shared remote cache unless deterministic; plaintext intermediates follow the existing signed-entry rule |
| failure | a missing key (`ERR_SEAL_KEYSTORE_UNAVAILABLE`), no recipient, or write failure fails the rule with exit `1`; `-k` continues independent branches |
| verification gate | `vetra make --verify-seals` (**PENDING CONVENTION R9-CLI-06**) re-runs `vetra seal verify` on every seal output as a final rule |
| dry run | `-n` prints the seal command line with key *references* only |
| incremental | a changed recipient, key reference, counter, expiry or target list invalidates the seal rule and nothing upstream |

### 3.3.11 VBF Stages

| Stage | Command | Notes |
| :--- | :--- | :--- |
| emit once | `vetrac emit-vbf <in> -o app.vbf` (or `vetrac compile --emit=vbf`; options `--vbf-debug`, `--vbf-specialize`, `--vbf-prof`, `--vbf-compress`, `--emit-vbf-text`) | canonical and target-independent: the same input gives the same bytes on every host, so the VBF hash is a build identity and the rematerialization cache key; `--deterministic` is the default of `emit-vbf` |
| strip debug | `vetra vbf strip app.vbf -o app.min.vbf` (or `$strip_debug: true`) | removes the strippable debug sections (`--keep-prof`, `--drop-vendor`); the core hash does not change |
| inspect / verify / diff / canon / hash / link | `vetra vbf inspect\|verify\|diff\|canon\|hash\|link` | reference file Section 6; `vetra vbf diff --exit-code` and `canon --check` give a CI gate (exit `4`) |
| lower | `vetra vbf lower app.vbf --target=<triple>` | the VDK-side use of the same lowering the VRE runs during rematerialization; produces objects or a linked image for one target; for `vvm` the VM lowering to `.vmar` |
| seal | `--seal-payload=vbf` (default) | the module is encrypted into the container next to the machine slices |
| libraries | `.vlib` publishes the interface metadata; VBF modules carry the code | the compile-time import closure `.vdep` (Section 2.11) is unchanged |

Cross-compilation without a target toolchain on the build host is the VBF use case: the build host emits VBF, the target's toolchain (or the VRE of the target) lowers it.

### 3.3.12 Packaging and Publishing Sealed Artifacts (`vetra pkg`)

| Topic | Behaviour |
| :--- | :--- |
| `vetra pkg publish` | publishes sealed or signed artifacts as **opaque files** next to the package archive (`.vseal`, `.vlib`, `.vbf`, `.vsig`); the registry signs its index and archives separately (`ERR_CLI_REGISTRY_SIGNATURE_MISMATCH` is unrelated to seal signatures); a publish never seals implicitly: `--seal=share` or `seal.share` must be on for a sealed upload |
| `vetra pkg publish --sealed-only` | **PENDING CONVENTION (R9-CLI-10)**: refuse the publish when any declared artifact is unsigned (`ERR_CLI_PUBLISH_REJECTED`, exit `3`) |
| `vetra pkg sync` / `fetch` of sealed dependencies | the compiler verifies every sealed input (signature, trust, scope) before reading its interface; the cleartext `INTERFACE` section (`--seal-interface`) is used for type checking; implementation sections are not decrypted for LTO unless the signer granted it; with `share` off a sealed dependency is `ERR_SEAL_SCOPE_DENIED` |
| `--require-signed-deps` | **PENDING (R9-CLI-10)**: on `build`, `pkg sync`, `pkg verify`: every dependency artifact must be signed by a trusted signer, otherwise `ERR_SEAL_NOT_SEALED` / `ERR_SEAL_UNTRUSTED_SIGNER` |
| `pkg.lock` | proposed to record `container_id`, `manifest_sha256` and the signer `key_id` per sealed artifact next to the content hash (`--locked` then fails with `ERR_CLI_LOCKFILE_WOULD_CHANGE` when a sealed artifact changes) |
| `vetra pkg audit` / `outdated` / `tree` | unchanged; `--format=json` may list `sealed: true` per node |
| bundles for installation | a `vetra install` of a sealed `$bin` installs the wrapper; the first run verifies and, on `cross`, rematerializes into the cache; no plaintext binary is installed |
| application and trimmed-runtime packaging | outside this document (R6-VDK-16); a bundle of a sealed application plus a `vre-trim` runtime is a packaging rule over the outputs of this section |

### 3.3.13 Reproducibility Rules

1. The reproducibility contract (`--deterministic`, Section 2.10) is on **plaintext**: slices, the VBF module, the manifest and the plaintext hashes recorded in it are bit-identical for identical `pkg.lock`, sources, profile, target, CPU and toolchain. `ERR_CLI_NONDETERMINISTIC_BUILD` compares plaintext hashes (`vetra seal verify --plaintext-hashes` for a key holder), never ciphertext.
2. **Ciphertext is not reproducible by default** (a fresh random content key per container). `--seal-deterministic` derives the content key and nonces from the manifest and the signer's secret, giving byte-identical sealed output for equal inputs; the cost is that equality of plaintext across containers becomes observable. Ed25519 signing is deterministic, so a fixed manifest gives a fixed signature.
3. A fully reproducible sealed output needs: `--deterministic`, `--seal-deterministic`, a fixed `--seal-counter=<n>` (not `auto`), a fixed `--seal-expire` date (not a duration), `SOURCE_DATE_EPOCH` for the signing time, fixed recipient and target lists in a fixed order (sorted by the driver), and `--remap-path-prefix`.
4. Fat containers: slices are ordered by target triple; the VBF module is shared (`target_idx` of all targets); per-target debug symbols are sorted with their slice.
5. The VBF module's canonical form is the reproducibility anchor: two hosts that emit VBF for the same input must produce the same VBF hash, and the rematerialization cache key uses it. `vetra vbf lower --verify-reproducible` checks the lowering side; `--mcpu native` is forbidden with `--deterministic`.
6. Build databases and caches never contain keys, passphrases, grants or staging data (Section 3.3.10).

### 3.3.14 Non-Interactive Key Use in CI

| Need | Rule (full table: [`vetra-seal-keys-and-vbf-cli.md`](vetra-seal-keys-and-vbf-cli.md) Section 5.5) |
| :--- | :--- |
| signing key on a runner | `--seal-sign-with=ik` or an alias held by the runner-local seal agent, provisioned once from an encrypted key backup (`vetra keys restore`, passphrase via `--passphrase-fd`); HSM or KMS bridge via `--seal-sign-with=pkcs11:<uri>` with the PIN via `--seal-pin-fd` |
| no secrets in build definitions | not in `.vtramk`, `$mk_env`, `registrar.pkg.yml`, command lines or environment variables; the agent never reads secrets from the environment |
| trust on a fresh runner | `vetra keys trust <file.vkey> --purpose seal-sign --fingerprint <hex> --yes` with the fingerprint pinned in the pipeline |
| monotone counters | `--seal-counter=<build number>` on stateless runners |
| required scopes | `seal.require: [share]` in the manifest profile; `vetra make --strict` fails when the invocation lacks them |
| no prompts | a non-terminal run that would prompt fails with `ERR_CLI_BAD_FLAG` naming the missing flag |

---

# 4. PURE-VETRA IMPLEMENTATION (`cmd_makefile.vtra` & `cmd_compile.vtra`)

## 4.0 Driver Entry Points (Discovery, Phase-0, `run_make`)

```vetra
$pkg: "vetra-cli";
$import: { $std::fs; $std::io; $std::routines; $std::crypto::hash; }

$fn: discover_vtramk(explicit_path: Option[string]) -> Option[string] {
    $if (explicit_path != None) {
        $if (!explicit_path.ends_with(".vtramk") || !$std::fs::exists(explicit_path)) {
            $ret None;
        }
        $ret explicit_path;
    }
    $if ($std::fs::exists("./build.vtramk")) { $ret "./build.vtramk"; }
    $if ($std::fs::exists("./VetraMakefile.vtramk")) { $ret "./VetraMakefile.vtramk"; }
    $ret $std::fs::find_single_glob("./*.vtramk");
}

$fn: eval_vtramk_phase0(path: string) -> Result[MkPhase0Config, string] {
    # 1. Scan top-of-file Phase-0 __mk_*__ statements strictly BEFORE any $mk_* directive
    # 2. Enforce closed __mk_*__ registry & 12/28/60-char bit-width law (E0806)
    # 3. Reject any __mk_*__ appearing after $mk_* or inside $mk_target/$mk_rule (ERR_MK_001/ERR_MK_002)
    $ret Ok(MkPhase0Config::default());
}

$fn: run_make(parsed: CliMatches, opts: GlobalCliOpts) -> int32 {
    $var: vtramk = discover_vtramk(parsed.opt_flag("file"));
    $if (vtramk == None) {
        $std::io::eprintln("[E9233] ERR_CLI_BUILD_FILE_MISSING No valid .vtramk build file found (expected build.vtramk / *.vtramk)");
        $ret 3;
    }
    $var: p0 = eval_vtramk_phase0(vtramk);
    $if (p0.is_err()) {
        $std::io::eprintln(p0.err());
        $ret 1;
    }
    # Load $mk_include, resolve $mk_var CLI overrides, run $mk_verify (`vetra check`), hash & execute DAG in $worker_pool
    $ret 0;
}
```

## 4.1 DAG Loading, Cycle Detection and Cache Key (Reference Implementation)

Complexity: loading `O(V+E)`; cycle detection `O(V+E)` (iterative DFS with colour marks, no recursion, so a 10^6-node graph cannot overflow the stack); key computation `O(total_input_bytes)` hashed in parallel per input as `$handle[Digest]`. Thread-safety: the DAG is immutable after `$state_dag_hashing`; mutable scheduler state lives in a single `$routine` owner and is reached by workers only through `$chan` messages.

```vetra
$struct: MkNode {
    $var: name: string;
    $var: deps: [uint32];
    $var: order_only: [uint32];
    $var: outputs: [string];
    $var: parallel_safe: bool;
}

$enum: MkColour : uint8 { WHITE = 0, GREY = 1, BLACK = 2 }

# Returns the cycle as a path of node names, or None when the graph is acyclic.
$fn: find_cycle(nodes: &[MkNode]) -> Option[[string]] {
    $var: colour <- $list[MkColour]::filled(MkColour::WHITE, nodes.len());
    $var: stack <- $list[(uint32, uint32)]::new();      # (node, next-edge-index)
    for ($var: uint32 root in 0..nodes.len()) {
        $if (colour[root] != MkColour::WHITE) { continue; }
        stack.push((root, 0u));
        colour[root] = MkColour::GREY;
        while (!stack.is_empty()) {
            $var: top <- stack.last_mut();
            $var: n <- top.0;
            $if (top.1 < nodes[n].deps.len()) {
                $var: d <- nodes[n].deps[top.1];
                top.1 = top.1 + 1;
                $if (colour[d] == MkColour::GREY) {
                    $ret Some(extract_cycle(&stack, d, nodes));
                }
                $if (colour[d] == MkColour::WHITE) {
                    colour[d] = MkColour::GREY;
                    stack.push((d, 0u));
                }
            } $else {
                colour[n] = MkColour::BLACK;
                stack.pop();
            }
        }
    }
    $ret None;
}

$fn: rule_cache_key(rule_text: &string, inputs: &[(string, Digest)], tc: &ToolchainId,
                    p0: &Phase0Digest, env: &AllowedEnvDigest) -> Digest {
    $var: h <- $std::crypto::hash::Hasher::new(p0.hash_alg);
    h.update(rule_text.bytes());
    for ($var: uint32 i in 0..inputs.len()) {              # inputs are pre-sorted by path
        h.update(inputs[i].0.bytes());
        h.update(inputs[i].1.bytes());
    }
    h.update(tc.bytes());
    h.update(p0.bytes());
    h.update(env.bytes());
    $ret h.finalize();
}
```

## 4.2 ASYNC Rule Scheduler (`$handle[RuleOutcome]` per Rule)

Execution class: **ASYNC**. A rule is spawned on the `$worker_pool` and reports through its handle; the owner `$routine` only reacts to completion events (`$intr_cycle`), it never blocks a lane. `SYNC-GATE`: `journal_commit` (atomic journal page commit) and `cas_verify_page` (constant-time ECC check) only.

```vetra
$enum: RuleState : uint8 { PENDING = 0, READY = 1, RUNNING = 2, CACHED = 3, DONE = 4, FAILED = 5 }

$struct: RuleOutcome { $var: node: uint32; $var: state: RuleState; $var: sha256: Digest; $var: elapsed_ns: uint64; }

$async $fn: run_rule(node: &MkNode, key: Digest, cas: &Cas) -> Result[RuleOutcome, MkFailure] {
    match (cas.lookup(key)) {
        case Some(entry): {
            # cache hit: ECC-verify every 4 KiB page, repair single-bit errors, restore by reflink/hard link
            match (cas.verify_and_restore(entry)) {
                case Ok(_):  $ret Ok(RuleOutcome { node: node.id, state: RuleState::CACHED, sha256: entry.sha, elapsed_ns: 0u });
                case Err(_): { cas.evict(key); }              # ERR_MK_007: fall through and rebuild
            }
        }
        case None: {}
    }
    $var: t0 <- $std::time::monotonic_ns();
    $var: proc <- $await $std::process::spawn_sandboxed(node.command, node.sandbox)?;
    $if (proc.exit_code != 0) { $ret Err(MkFailure::rule_failed(node.name, proc.exit_code)); }  # ERR_CLI_RULE_FAILED
    $await cas.commit_outputs(key, node.outputs)?;           # temp + atomic rename + ECC encode
    $ret Ok(RuleOutcome { node: node.id, state: RuleState::DONE, sha256: cas.first_digest(key), elapsed_ns: $std::time::monotonic_ns() - t0 });
}

$async $fn: run_graph(g: &MkGraph, jobs: uint32, keep_going: uint32) -> Result[MkSummary, MkFailure] {
    $var: ready <- g.initial_ready();
    $var: running <- $list[$handle[Result[RuleOutcome, MkFailure]]]::new();
    $var: failures: uint32 = 0u;
    while (!ready.is_empty() || !running.is_empty()) {
        while (!ready.is_empty() && running.len() < jobs) {
            $var: n <- ready.pop_longest_critical_path();
            running.push(run_rule(&g.nodes[n], g.keys[n], &g.cas));
        }
        $var: done <- $await $select_any(running);           # completion via $intr_cycle, no polling
        match (done.value) {
            case Ok(o): g.mark_done(o, &ready);
            case Err(e): {
                failures = failures + 1u;
                g.mark_failed(e);
                $if (keep_going == 0u || failures > keep_going) { $ret Err(e); }
            }
        }
    }
    g.journal_commit();                                      # SYNC-GATE: single atomic journal page commit
    $ret Ok(g.summary());
}
```

> **PENDING CONVENTION (R2-A3-08)**: `$select_any(handles)` (wait for the first of N `$handle[T]`), `$list[T]::filled`/`::new`, `.last_mut()`, tuple `(a, b)` element access `.0/.1` are used as the dominant forms in sibling std docs but are not normatively defined in `docs/conventions/`; the sibling `$fn: name(arg: T)` declaration form in this file also differs from the `$fn:"name"(T arg)` form of the conventions (owner has not chosen; dominant file form retained; tracked as **R2-A3-09**).

## 4.3 Phase-0 Parser Contract for `.vtramk`

`eval_vtramk_phase0` is a three-pass function: (1) lex with the ordinary Vetra lexer (comments `#`, `/? ?/`; `E0812` if a block comment is unterminated); (2) collect leading `__mk_*__ <- expr;` statements until the first non-dunder statement, validating each name against the closed registry of Section 1.2 (`ERR_MK_004` for unknown names or inner-length violation, `E0806` for the 12/28/60 width class) and each value's type (`__mk_jobs__`: `uint32|"auto"`; `__mk_arch__`: closed ISA set; `__mk_prof__`: closed profile set; `__mk_hash__`: `"sha256"|"blake3"|"off"`; `__mk_cache__`: tier path or directory string; `__mk_vmem__`: `uint64` pages; `__mk_ecc__`: `"secded+crc32c"|"crc32c"|"off"`; `__mk_strict__`: `bool`); (3) scan the remainder for any `__xxx__` token outside strings: found before the first `$mk_*` is a late-dunder `ERR_MK_001`, found anywhere inside a rule body is `ERR_MK_002`/`E0808`. Duplicate Phase-0 dunder is `E0804`.

---

# 5. ERROR IDS (`ERR_MK_001`–`ERR_MK_028` & `CliToolError::ERR_CLI_*`)

`ERR_MK_001`–`028` are **symbolic ordinal ids** in the sense of [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) §8.9 (`ERR_<PFX>_NNN`): names, not numeric registry codes, therefore they carry no `@error_band` and occupy no `E####` number (R3-REG-08); `ERR_MK` is defined only in this document. The `ERR_CLI_*` conditions of this document are members of the numeric `$enum` `CliToolError` (`E9230..E9269` + overflow, declared in [`vetra-cli-architecture-and-commands.md`](vetra-cli-architecture-and-commands.md) Section 6.4, registry §8.15): this document defines the members `E9230`–`E9247` (former ordinals `ERR_CLI_001`–`018`); the checkpoint/TTD members `E9248`–`E9261` and the run/debug members are defined in [`vetra-debug-execute-and-checkpoint-cli.md`](vetra-debug-execute-and-checkpoint-cli.md). Other numeric `E####` codes quoted below belong to the compiler bands (`E0801`–`E0814`, `E1100`-range, `E4001`). The in-process error *enum* of the CLI library (`CliError`, `@error_band("E10540..E10559")`) lives in [`std-devtools-cli-library.md`](../std/devtools/std-devtools-cli-library.md); `CliToolError` is the user-visible diagnostic enum.

## 5.1 `ERR_MK_*` (build-file and DAG diagnostics)

| Id | Severity | Condition | Where reported |
| :--- | :-: | :--- | :--- |
| `ERR_MK_001` | fatal | Phase-0 `__mk_*__` dunder appeared after `$mk_include`, `$mk_var`, `$mk_target`, or `$mk_pattern` | file:line of the late dunder |
| `ERR_MK_002` | fatal | Forbidden `__xxx__` dunder inside `$mk_target`, `$mk_pattern`, `$mk_rule`, `$mk_pre`, `$mk_post`, or `$fn` (also `E0808`) | rule span |
| `ERR_MK_003` | fatal | `$mk_include` target missing, unreadable, not `.vtramk`, or listed twice in one include chain (include *cycles* are `ERR_CLI_INCLUDE_CYCLE`) | include span |
| `ERR_MK_004` | fatal | Unregistered `__mk_*__` dunder, wrong value type, or inner-length violation (`12`/`28`/`60` law, `E0806`; unregistered, `E0805`) | dunder span |
| `ERR_MK_005` | fatal | Ambiguous `$mk_pattern`: two patterns of equal specificity match one target, or a stem would contain `%` | target + both patterns |
| `ERR_MK_006` | fatal | Hermetic violation: ambient env var (`VETRAC_FLAGS`, etc.) accessed without `$mk_allow_env` under `__mk_shell_sandbox__` | rule span |
| `ERR_MK_007` | warning | Cache-entry ECC/content-hash mismatch (uncorrectable) — entry evicted, rule re-run; never silently reused | target, cache tier |
| `ERR_MK_008` | fatal | `$mk_verify` pre-build `vetra check` failed (Phase-0 / `$stmac` / anti-dunder / `$export`) | wraps the underlying `E####` |
| `ERR_MK_009`–`016` | reserved | reserved by the registrar for future `.vtramk` DAG/toolchain diagnostics; MUST NOT be reused | – |
| `ERR_MK_017` | fatal | Duplicate target: two non-pattern rules declare the same output path | both rule spans |
| `ERR_MK_018` | fatal | Rule finished with exit `0` but a declared output is missing (or an output exists that no rule declares under `--sandbox=strict`) | target, path |
| `ERR_MK_019` | fatal | Sandbox violation: read of an undeclared workspace path under `--sandbox=strict`, or network access without `$allow_net` | rule, path/endpoint |
| `ERR_MK_020` | fatal | `$mk_var` override type mismatch, unknown variable on the command line, or lazy-variable expansion cycle | variable name |
| `ERR_MK_021` | fatal | `$mk_toolchain` unresolved: compiler not found, version outside `$vetrac_version`, or target unsupported by the toolchain | toolchain block |
| `ERR_MK_022` | fatal | Path escapes the workspace (`..` above root, absolute path under hermetic mode) in `$mk_include`, `$mk_depends`, `$mk_outputs` | path |
| `ERR_MK_023` | fatal | Jobserver protocol violation (closed/invalid descriptor) or invalid `-j` value (`0`, negative, non-numeric) | – |
| `ERR_MK_024` | fatal | Remote-cache integrity/authentication failure (signature mismatch, TLS verification failure) — local build continues if `--remote-cache-optional` | cache URL |
| `ERR_MK_025` | fatal | Malformed depfile (`$mk_depfile`) or dyndep file | file:line |
| `ERR_MK_026` | fatal | A `$mk_phony` name is also declared as a file-producing target | name |
| `ERR_MK_027` | fatal | `--verify-determinism` found two builds of one rule with different output hashes | rule, both digests |
| `ERR_MK_028` | fatal | Rule exceeded `$mk_timeout` | rule, seconds |

## 5.2 `CliToolError` members `ERR_CLI_*` (compiler driver and `vetra make` front-end)

| Code | Variant | Legacy tag (alias) | Exit | Condition |
| :-- | :-- | :-- | :-: | :-- |
| `E9230` | `ERR_CLI_BAD_FLAG` | `ERR_CLI_001` | `2` | Invalid or repeated CLI flag |
| `E9231` | `ERR_CLI_UNKNOWN_COMMAND` | `ERR_CLI_002` | `2` | Unknown command or subcommand |
| `E9232` | `ERR_CLI_MANIFEST_INVALID` | `ERR_CLI_003` | `3` | Malformed or unreadable `registrar.pkg.yml` |
| `E9233` | `ERR_CLI_BUILD_FILE_MISSING` | `ERR_CLI_004` | `3` | Missing `.vtramk` file, non-`.vtramk` extension on `-f`, ambiguous `*.vtramk`, or unknown `$mk_target` |
| `E9234` | `ERR_CLI_BAD_CODEGEN_OPTION` | `ERR_CLI_005` | `2` | Invalid `-O` / `--lto` / `-C key=value` (unknown key, bad value) or an incompatible `--sanitize` combination |
| `E9235` | `ERR_CLI_DEPENDS_CYCLE` | `ERR_CLI_006` | `1` | Cyclic `$mk_depends` (the cycle path is printed) |
| `E9236` | `ERR_CLI_INCLUDE_CYCLE` | `ERR_CLI_007` | `1` | Cyclic `$mk_include` chain |
| `E9237` | `ERR_CLI_RULE_FAILED` | `ERR_CLI_008` | `1` | Rule failed (non-zero exit); the failing command line, exit code and captured stderr are printed |
| `E9238` | `ERR_CLI_RULE_SIGNALED` | `ERR_CLI_009` | `1` | Rule terminated by signal |
| `E9239` | `ERR_CLI_BAD_TARGET_TRIPLE` | `ERR_CLI_010` | `2` | Bad `--target` / `--cross-arch` triple or unsupported ISA |
| `E9240` | `ERR_CLI_BAD_EMIT_KIND` | `ERR_CLI_011` | `2` | Bad `--emit` kind, or kind not valid for the target (for example `pe32+` on `aarch64-apple-darwin`) |
| `E9241` | `ERR_CLI_OUTPUT_PATH_INVALID` | `ERR_CLI_012` | `2` | Output path unwritable, or `-o` is a file while several `--emit` kinds are requested |
| `E9242` | `ERR_CLI_BOOTSTRAP_STAGE_MISMATCH` | `ERR_CLI_013` | `7` | Bootstrap stage mismatch (stage-N and stage-N+1 compiler hashes differ) |
| `E9243` | `ERR_CLI_NONDETERMINISTIC_BUILD` | `ERR_CLI_014` | `7` | Deterministic-build self-check failed (`--deterministic` produced different bytes twice) |
| `E9244` | `ERR_CLI_WORKSPACE_MEMBER_MISSING` | `ERR_CLI_015` | `3` | `--workspace` member listed but missing on disk |
| `E9245` | `ERR_CLI_UNKNOWN_PRINT_KEY` | `ERR_CLI_016` | `2` | Unknown `vetrac print` key |
| `E9246` | `ERR_CLI_BAD_MESSAGE_FORMAT` | `ERR_CLI_017` | `2` | Unknown `--message-format` / `--error-format` |
| `E9247` | `ERR_CLI_SYSROOT_INVALID` | `ERR_CLI_018` | `3` | `--sysroot` missing or lacks the target's `libc`/runtime stubs |

The members are variants of the numeric `$enum` `CliToolError` declared once in [`vetra-cli-architecture-and-commands.md`](vetra-cli-architecture-and-commands.md) Section 6.4 (`@error_band("E9230..E9269", overflow: "E1-923000000..E1-923000019")`); the *Legacy tag* column keeps the former ordinals as documented aliases.

```vetra
$export: {
    discover_vtramk, eval_vtramk_phase0, run_make, run_compile, run_emit_ir, run_emit_asm, run_check, run_bootstrap,
    find_cycle, rule_cache_key, run_rule, run_graph,
    $BuildGraphFSM, $state_mk_phase0, $state_dag_loading, $state_dag_hashing, $state_dag_executing, $state_dag_succeeded, $state_dag_failed
}
```

---

# 6. REFERENCE: BUILD SYSTEM COMPARISON, INCREMENTAL RULES, TESTING & PERFORMANCE

## 6.1 `.vtramk` vs. Other Build Systems
| Concern | `.vtramk` | C / C++ (`make`, `ninja`, `cmake`) | Python (`setuptools`, `pip`) | Rust (`cargo`) | Java (`maven`, `gradle`) | Bazel / Buck2 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Build file | `build.vtramk` / `*.vtramk` | `Makefile`, `build.ninja`, `CMakeLists.txt` | `pyproject.toml` | `Cargo.toml`, `build.rs` | `pom.xml`, `build.gradle(.kts)` | `BUILD`, `MODULE.bazel` |
| Language of build file | Pure Vetra DSL (`$mk_*`) | Make/CMake script; ninja is generated | TOML + Python backend (PEP 517/518) | TOML + Rust | XML / Groovy / Kotlin | Starlark |
| Early global config | Phase-0 `__mk_*__` dunders | `CFLAGS`, `-D`, presets | `[build-system]` | `[profile.*]`, `.cargo/config.toml` | properties, init scripts | `.bazelrc` |
| Change detection | content hash | mtime (make/ninja) / depfile | none (rebuilds wheel) | fingerprint (mtime + hash) | input hash | content digest |
| Cache | local CAS + ECC + remote | `ccache`, `sccache` | `pip cache`, wheels | `sccache` | build cache | remote cache / exec |
| Hermeticity | `__mk_shell_sandbox__`, `--sandbox` | none | `--no-build-isolation` off by default | `--locked`, `--offline` | toolchains | sandbox + remote execution |
| Parallelism | `$worker_pool`, pools, jobserver | `-j`, jobserver, pools (ninja) | none | jobserver | workers | remote workers |
| Cross-compile | `--target`, `$mk_toolchain` matrix | toolchain files | cibuildwheel | `--target` | n/a | platforms/toolchains |
| Query / graph | `--dump-dag`, `--explain-rebuild` | `ninja -t`, `cmake --graphviz` | n/a | `cargo tree`, `cargo metadata` | `gradle dependencies` | `bazel query/cquery/aquery` |
| Remote execution | not provided (cache only; design leaves `$handle[RuleOutcome]` remotable) | n/a | n/a | n/a | n/a | RBE |

Not provided and why: recursive text macro expansion (`$(eval)`), implicit built-in rules (`.c.o`; every rule is explicit), suffix rules, `VPATH`, `.EXPORT_ALL_VARIABLES`, JVM/Gradle daemon (the driver is a native `$routine`; no warm JVM exists to keep alive), Python in-process `setup.py` execution (`$build_dependencies` plugins run in the Phase-0 interpreter sandbox).

## 6.2 Incremental Rebuild Semantics
1. Each `$mk_target` computes a content hash of its declared inputs and the active Phase-0 settings (`__mk_arch__`, `__mk_prof__`, forwarded `__comp_*__`/`__vmem_*__`); the key formula is Section 2.10.
2. If the hash exists in the cache tier (`__mk_cache__`) and, when `__mk_ecc__` is on, passes CRC32C verification, the rule is skipped.
3. A failed ECC check invalidates the cached entry and re-runs the rule; it never silently reuses the artifact (`ERR_MK_007`).
4. Changing any Phase-0 dunder value invalidates every target that depends on it.
5. `restat` targets whose output hash is unchanged do not invalidate dependents.
6. A target whose output exists but whose journal entry is missing (for example after `-t`/`--touch` or manual copy) is rebuilt unless `-t` recorded it.
7. Deleting an input is a change (the absent-input marker is hashed) — unlike mtime builds, there is no "stale header deleted" silent success.
8. `-n` never mutates the build DB; `-q` reads it read-only.

## 6.3 Testing the Build System
- **Cycle test**: a `$mk_depends` cycle must exit with `ERR_CLI_DEPENDS_CYCLE` and zero artifacts; a `$mk_include` cycle with `ERR_CLI_INCLUDE_CYCLE`.
- **Ordering test**: any `__mk_*__` dunder after `$mk_include`/`$mk_var`/`$mk_target`/`$mk_pattern` must fail with `ERR_MK_001`.
- **Hermetic test**: reading an ambient env var without `$mk_allow_env` under `__mk_shell_sandbox__` must fail with `ERR_MK_006`; reading an undeclared file under `--sandbox=strict` must fail with `ERR_MK_019`.
- **Reproducibility test**: two clean builds with `__mk_hash__ = sha256` must produce byte-identical artifacts; `--verify-determinism=100` must report zero `ERR_MK_027`.
- **ECC test**: flip one bit in a CAS blob -> warning + repaired restore; flip two bits in one 64 B word -> `ERR_MK_007`, rule re-run, new blob verified.
- **Jobserver test**: `vetra make -j4` invoking a child `cargo build` and a child `vetra make` must never exceed 4 concurrent processes.

```vetra
$test: "mk_cycle_is_reported_with_path" {
    $var: g <- MkGraphBuilder::new().target("a", ["b"]).target("b", ["c"]).target("c", ["a"]).build();
    match (find_cycle(g.nodes())) {
        case Some(path): assert_eq(path, ["a", "b", "c", "a"]),
        case None: $fail("cycle not detected"),
    }
}

$test: "mk_late_phase0_dunder_is_rejected" {
    $var: src <- "$mk_phony: [\"all\"];\n__mk_jobs__ <- 4;\n";
    match (eval_vtramk_phase0_from_str(src)) {
        case Err(e): assert_eq(e.id, "ERR_MK_001"),
        case Ok(_): $fail("late dunder accepted"),
    }
}

$bench: "mk_dag_load_100k_targets"(iterations: 20, warmup: 3) {
    $var: g <- synthetic_graph(100_000, 4);              # 100k nodes, avg out-degree 4
    $std::bench::black_box(find_cycle(g.nodes()));
}
```

## 6.4 Performance Notes
- DAG loading is `O(V+E)`; scheduling uses the `$worker_pool` sized by `__mk_jobs__` (or `-j` / `VETRA_THREADS`). Target budget: `100,000` targets / `400,000` edges load and cycle-check in under `120 ms` on x86-64 (single lane), hashing is the dominant cost afterwards.
- Cache lookup is `O(1)` per target; placing the cache in `$vmem.$tier2_dram` (`__mk_cache__`) trades persistence for latency; `$tier5_storage` is the default persistent choice. `$tier0_cache`/`$tier1_vram` are not valid cache tiers (`ERR_MK_004`: capacity and eviction policy unsuitable for CAS).
- Hashing: `blake3` is `~3x` faster than `sha256` without SHA extensions; with SHA-NI / ARMv8 SHA2 the difference narrows to `~1.1x`; `__mk_hash__ = "off"` disables caching and ECC entirely.
- Hard-link/reflink restore is `O(1)`; copy restore is `O(bytes)`.
- Platform notes: x86-64 uses SHA-NI/AVX2 (`blake3` AVX-512 where present); ARM64 uses SHA2/SHA3 crypto extensions and NEON; filesystems without hard links (FAT/exFAT, some network mounts) force copy restore.
- All reserved `ERR_MK_*` slots (`ERR_MK_009`–`016`) are tracked in Section 5 (`GAP-CLI-04`); `ERR_MK_003`, `005`, `007` are now assigned.

## 6.5 Cross-Links
- Directives, `@cfg`, build profiles: [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md)
- Package manifest/lockfile consumed by `vetra build`: [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) (directory packages, `vpi.vtra`: Section 10)
- Compiler pipeline behind `vetrac compile`: [`compilation-engine.md`](../engines/compilation-engine.md)
- CLI command catalog and exit-code contract: [`vetra-cli-architecture-and-commands.md`](vetra-cli-architecture-and-commands.md)
- Seal, keys and VBF command reference: [`vetra-seal-keys-and-vbf-cli.md`](vetra-seal-keys-and-vbf-cli.md); seal container format: [`../platform/seal/3-container-format.md`](../platform/seal/3-container-format.md); VBF: [`../platform/vbf/1-overview-and-goals.md`](../platform/vbf/1-overview-and-goals.md); VDK build system view: [`../platform/vdk/5-build-system-and-vtramk-makefiles.md`](../platform/vdk/5-build-system-and-vtramk-makefiles.md)
- Dunder rules: [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md)
