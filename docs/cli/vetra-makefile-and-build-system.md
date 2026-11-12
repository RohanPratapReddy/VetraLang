# VETRA MAKEFILE (`.vtramk` / `vetra make`), UNIQUE CONVENTIONS, PHASE-0 `__mk_*__` DUNDERS & COMPILER CLI (`vetrac compile`)

- **NOTE**: This specification defines **`vetra make`** and the **`.vtramk`** declarative Makefile format (e.g., `build.vtramk` / `VetraMakefile.vtramk`) with **unique, separate `.vtramk` build conventions** and **top-of-file Phase-0 `__mk_*__` dunders that execute strictly before anything else**, alongside **`vetrac compile` / `vetra build`** — implemented **100% in pure Vetra** (`vetra/cli/src/cmd_makefile.vtra` & `cmd_compile.vtra`), aligned with [`compilation-engine.md`](../engines/compilation-engine.md), [`directives-and-build-profiles.md`](../conventions/directives-and-build-profiles.md), and [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`E0801`–`E0810`). Inside `.vtramk`, Phase-0 `__mk_*__` dunders are permitted **exclusively at the top of the file before any `$mk_*` build directive**; placing any `__xxx__` inside `$mk_target`, `$mk_pattern`, `$mk_rule`, `$mk_pre`, `$mk_post`, or expressions is a hard error (`ERR_MK_002` / `E0808`).
- **NOTE**: Every `$stmac` state MUST strictly be declared as an individual `$struct: $state_*` (`E4001`).

---

# 1. PHASE-0 `.vtramk` TOP-OF-FILE DUNDERS (`__mk_*__` — RUNS FIRST BEFORE ANYTHING)

Just like `.vtra` source files evaluate Phase-0 `__comp_*__` / `__vmem_*__` before AST lowering, **`.vtramk` files execute all top-level `__mk_*__` statements in Phase-0 FIRST — strictly before `$mk_include`, `$mk_var`, `$mk_env`, `$mk_toolchain`, `$mk_target`, or any `$mk_rule` executes.**

## 1.1 Mandatory Phase-0 `.vtramk` Execution Laws
1. **Top-of-File First**: Phase-0 `__mk_*__` statements MUST appear before any `$mk_include`, `$mk_var`, `$mk_target`, or `$mk_pattern`. Any `__mk_*__` appearing after a `$mk_*` block raises `ERR_MK_001`.
2. **Zero-Exception Scope Ban**: Placing `__mk_*__` (or any `__xxx__`) inside `$mk_target`, `$mk_pattern`, `$mk_rule`, `$mk_pre`, `$mk_post`, or `$fn` raises `ERR_MK_002` / `E0808`.
3. **12 / 28 / 60-Char Bit-Width Law (`E0806`) & Closed Registry (`E0804`/`E0805`)**: Only the registered `__mk_*__` singletons below are valid in `.vtramk`.

## 1.2 Closed `.vtramk` Phase-0 Dunder Registry (`__mk_*__`)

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
| **`__mk_cross_target_toolchain_matrix_map__`** | `38` | Multi-arch (`x86_64` / `aarch64` / `gpu` / `mpu`) cross-compile toolchain table |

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
    $mk_depends: ["compiler/**/*.vtra", "engines/**/*.vtra", "phase0/**/*.vtra", "cli/**/*.vtra"];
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

$stmac: $BuildGraphFSM {
    $states: [
        $state_mk_phase0, $state_dag_loading, $state_dag_hashing,
        $state_dag_executing, $state_dag_succeeded, $state_dag_failed
    ];
    $initial: $state_mk_phase0;
    $transitions: [
        $state_mk_phase0 -> $state_dag_loading,
        $state_dag_loading -> $state_dag_hashing,
        $state_dag_hashing -> $state_dag_executing,
        $state_dag_executing -> $state_dag_succeeded,
        $state_mk_phase0 -> $state_dag_failed,
        $state_dag_loading -> $state_dag_failed,
        $state_dag_hashing -> $state_dag_failed,
        $state_dag_executing -> $state_dag_failed
    ];
}
```

---

# 3. `vetrac compile` / `vetra build` / `emit-*` CLI SPECIFICATION

```text
vetrac compile <INPUT.vtra | --workspace registrar.pkg.yml> [FLAGS]
vetra  build   [INPUT.vtra | --workspace registrar.pkg.yml] [FLAGS]
vetrac emit-ir <INPUT.vtra> [-o out.vir] [--pass-dump]
vetrac emit-asm <INPUT.vtra> --target=<x86_64|aarch64|nvptx64|spirv64> [-o out.s]
```

| Flag | Values / Default | Compiler Effect |
| :--- | :--- | :--- |
| **`-O0 .. -O3`** | `-O0` (`$dev`), `-O2`, `-O3` (`$release`) | Configures Phase-0 `__comp_opt__` & VIR optimization schedule |
| **`--lto=<off\|thin\|full>`** | `thin` in `$release` | Cross-module link-time optimization |
| **`--emit=<kind>`** | `bin`, `elf64`, `pe32+`, `macho`, `obj`, `so`, `dll`, `dylib`, `wheel`, `ir`, `asm` | Selects output container format (`vetra_obj`) |
| **`-o, --output <path>`** | Output binary/artifact path | Destination path |
| **`--deterministic`** | Boolean (`true` in `$bootstrap`) | Strips timestamps/random build-IDs for bit-exact SHA-256 output |
| **`--dump-pipeline-graph`** | Boolean | Emits `$pl` / `$ppl` / `$std::flowchart` topology (Mermaid/DOT/SVG) |
| **`--dump-state-machine`** | Boolean | Emits DOT/Mermaid graphs of all `$stmac` FSMs & `$state_*` structs |
| **`--dump-vmem-map`** | Boolean | Prints Phase-0 `__vmem_tiers__` / `__vmem_addrs__` reservation map |
| **`--translate-all`** | Boolean | Pre-compiles all `$translate: true` foreign modules AOT |

---

# 4. PURE-VETRA IMPLEMENTATION (`cmd_makefile.vtra` & `cmd_compile.vtra`)

```vetra
$pkg: "vetra-cli";
$import: { $std::fs; $std::io; $std::routines; $std::crypto::hash; }

$fn: discover_vtramk(explicit_path: Optional[string]) -> Optional[string] {
    $if (explicit_path != $none) {
        $if (!explicit_path.ends_with(".vtramk") || !$std::fs::exists(explicit_path)) {
            $ret $none;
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
    $if (vtramk == $none) {
        $std::io::eprintln("[ERR_CLI_004] No valid .vtramk build file found (expected build.vtramk / *.vtramk)");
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

---

# 5. ERROR CODES (`ERR_MK_001`–`ERR_MK_016` & `ERR_CLI_001`–`ERR_CLI_018`)

| Error Code | Condition |
| :--- | :--- |
| `ERR_MK_001` | Phase-0 `__mk_*__` dunder appeared after `$mk_include`, `$mk_var`, `$mk_target`, or `$mk_pattern` |
| `ERR_MK_002` | Forbidden `__xxx__` dunder placed inside `$mk_target`, `$mk_pattern`, `$mk_rule`, `$mk_pre`, or `$mk_post` |
| `ERR_MK_003` | **`RESERVED`** (future Phase-0 `.vtramk` include-graph diagnostic) |
| `ERR_MK_004` | Unregistered `__mk_*__` dunder or inner-length violation (`12`/`28`/`60` law, `E0806`) |
| `ERR_MK_005` | **`RESERVED`** (future `$mk_pattern` wildcards/stem conflict diagnostic) |
| `ERR_MK_006` | Hermetic violation: ambient env var (`VETRAC_FLAGS`, etc.) accessed without `$mk_allow_env` under `__mk_shell_sandbox__` |
| `ERR_MK_007` | **`RESERVED`** (future cache-tier ECC/content-hash mismatch diagnostic) |
| `ERR_MK_008` | `$mk_verify` pre-build `vetra check` failed (Phase-0 / `$stmac` / anti-dunder / `$export`) |
| `ERR_MK_009`–`016` | **`RESERVED`** (reserved by the Vetra registrar for future `.vtramk` DAG/toolchain diagnostics; MUST NOT be reused) |
| `ERR_CLI_001`–`003` | Invalid CLI flag, unknown command, or malformed `registrar.pkg.yml` |
| `ERR_CLI_004` | Missing `.vtramk` file, non-`.vtramk` extension on `-f`, ambiguous `*.vtramk`, or unknown `$mk_target` |
| `ERR_CLI_006`–`018` | Cyclic `$mk_depends`/`$mk_include`, rule failure, bad `--target`/`--emit`, or bootstrap mismatch |

```vetra
$export: {
    discover_vtramk, eval_vtramk_phase0, run_make, run_compile, run_emit_ir, run_emit_asm, run_check, run_bootstrap,
    $BuildGraphFSM, $state_mk_phase0, $state_dag_loading, $state_dag_hashing, $state_dag_executing, $state_dag_succeeded, $state_dag_failed
}
```


---

# 6. SUPPLEMENTAL REFERENCE: BUILD SYSTEM COMPARISON, INCREMENTAL RULES & TESTING

## 6.1 `.vtramk` vs. Other Build Systems
| Concern | `.vtramk` | C / C++ (`make`, `cmake`) | Python (`setuptools`, `pip`) | Rust (`cargo`) | Java (`maven`, `gradle`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Build file | `build.vtramk` / `*.vtramk` | `Makefile`, `CMakeLists.txt` | `pyproject.toml` | `Cargo.toml`, `build.rs` | `pom.xml`, `build.gradle` |
| Language of build file | Pure Vetra DSL (`$mk_*`) | Make/CMake script | TOML + Python | TOML + Rust | XML / Groovy / Kotlin |
| Early global config | Phase-0 `__mk_*__` dunders | `CFLAGS`, `-D` | `[build-system]` | `[profile.*]` | properties |
| Cache key | Content hash (`__mk_hash__`: `sha256`/`blake3`/`off`) | mtime | none/wheels | fingerprint | task inputs hash |
| Hermeticity | `__mk_shell_sandbox__`, `__mk_strict__` | none | `--no-build-isolation` off by default | `--locked` | toolchains |
| Cross-compile | `__mk_arch__`, `--target`, toolchain matrix | toolchain files | cibuildwheel | `--target` | n/a |

## 6.2 Incremental Rebuild Semantics
1. Each `$mk_target` computes a content hash of its declared inputs and the active Phase-0 settings (`__mk_arch__`, `__mk_prof__`, forwarded `__comp_*__`/`__vmem_*__`).
2. If the hash exists in the cache tier (`__mk_cache__`) and, when `__mk_ecc__` is on, passes CRC32C verification, the rule is skipped.
3. A failed ECC check invalidates the cached entry and re-runs the rule; it never silently reuses the artifact.
4. Changing any Phase-0 dunder value invalidates every target that depends on it.

## 6.3 Testing the Build System
- **Cycle test**: a `$mk_depends` cycle must exit with `ERR_CLI_006`–`018` family diagnostics and zero artifacts.
- **Ordering test**: any `__mk_*__` dunder after `$mk_include`/`$mk_var`/`$mk_target`/`$mk_pattern` must fail with `ERR_MK_001`.
- **Hermetic test**: reading an ambient env var without `$mk_allow_env` under `__mk_shell_sandbox__` must fail with `ERR_MK_006`.
- **Reproducibility test**: two clean builds with `__mk_hash__ = sha256` must produce byte-identical artifacts.

## 6.4 Performance Notes
- DAG loading is `O(V+E)`; scheduling uses the `$worker_pool` sized by `__mk_jobs__` (or `-j` / `VETRA_THREADS`).
- Cache lookup is `O(1)` per target; placing the cache in `$vmem.$tier2_dram` (`__mk_cache__`) trades persistence for latency.
- All reserved `ERR_MK_*` slots (`ERR_MK_003`, `005`, `007`, `009`–`016`) are tracked in Section 5 (`GAP-CLI-04`).
