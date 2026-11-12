# VETRA UNIFIED CLI ARCHITECTURE, COMMANDS & PACKAGE TOOLING (`vetra` / `vetrac`)

- **NOTE**: This specification defines the complete, unified **`vetra`** (and compiler alias **`vetrac`**) Command-Line Interface architecture, global flags, exit codes, package/workspace commands, static verification, testing/benchmarking, translational cache, bootstrap, and shell completions — implemented **100% in pure Vetra** (`vetra/cli/src/*.vtra`) using [`$std::devtools::cli`](../std/devtools/std-devtools-cli-library.md), [`$std::io`](../std/core/std-io-library.md), [`$std::errors`](../std/core/std-errors-and-exceptions-library.md), and [`$std::routines`](../std/core/std-routines-library.md).
- **NOTE**: For Makefile/build-DAG & compilation commands (`vetra make`, `vetrac compile`, `vetra build`), see [`vetra-makefile-and-build-system.md`](vetra-makefile-and-build-system.md). For execution, debugging, profiling, and `load_from checkpoint`, see [`vetra-debug-execute-and-checkpoint-cli.md`](vetra-debug-execute-and-checkpoint-cli.md). For codebase layout, see [`vetra-codebase-scaffolding.md`](../vetra/vetra-codebase-scaffolding.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`E0801`–`E0810`, `ERR_MOD_501`). Every `$stmac` state MUST strictly be declared as an individual `$struct: $state_*` (`E4001`).

---

# 1. UNIFIED CLI GRAMMAR, GLOBAL FLAGS & EXIT CODES

```text
vetra  [GLOBAL_FLAGS] <COMMAND> [SUBCOMMAND] [COMMAND_FLAGS] [TARGET_OR_FILE...]
vetrac [GLOBAL_FLAGS] <build|compile|emit-ir|emit-asm|check|bootstrap> [FLAGS] [INPUT...]
```

## 1.1 Global Flags (Valid Across Every Command)
| Flag | Values / Default | Behavior |
| :--- | :--- | :--- |
| **`--workspace <path>`** | Path to `registrar.pkg.yml` (default: `./registrar.pkg.yml`) | Resolves workspace root, `$members`, and `$profiles` |
| **`--profile <name>`** | `$dev` (default), `$release`, `$bootstrap`, `$baremetal` | Applies optimization, `$vmem` ECC, and debug settings |
| **`--target <triple>`** | `x86_64`, `aarch64`, `riscv64`, `nvptx64`, `spirv64`, `vetra-mpu-v1` | Target architecture for build/check/run/migrate |
| **`--mcpu <cpu>`** | `native`, `znver4`, `sapphirerapids`, `neoverse-v2`, `apple-m3` | Enables ISA extensions (AVX-512, AMX, SVE2, SME) |
| **`--vmem-tier <0..5>`** | `auto` (default), `0`..`5` | Overrides default `$vmem` tier ceiling for execution |
| **`-j, --threads <N>`** | `auto` (hardware concurrency) | Sets `$worker_pool` thread count for build/test/run |
| **`--json` / `--sarif`** | Boolean flags | Emits machine-readable JSON or SARIF v2.1.0 diagnostics |
| **`--color <mode>`** | `auto`, `always`, `never` | Controls ANSI diagnostic rendering |
| **`-q, --quiet` / `-v, --verbose`** | Boolean / `-vv` trace | Controls telemetry verbosity (`$profile` / `$tc` logs) |

## 1.2 Standard Exit Codes (`0`–`127`)
| Code | Meaning | Code | Meaning |
| :--- | :--- | :--- | :--- |
| `0` | Success | `1` | Compilation, semantic, or Phase-0/anti-dunder error |
| `2` | CLI argument / flag parse error (`ERR_CLI_001`) | `3` | Missing `registrar.pkg.yml` or `*.vtramk` build file |
| `4` | Test / assertion / benchmark regression failure | `5` | `$vmem` / ECC / `PWR_FAIL` runtime trap |
| `6` | Checkpoint decrypt / TTL-expired / integrity failure | `7` | Bootstrap `Stage 2 != Stage 3` SHA-256 mismatch (`ERR_BOOT_012`) |

---

# 2. COMPLETE CLI COMMAND MATRIX

| Command Group | Commands & Subcommands | Backing Specification |
| :--- | :--- | :--- |
| **Build & Make** | `vetra make`, `vetra build`, `vetrac compile`, `vetrac emit-ir`, `vetrac emit-asm` | [`vetra-makefile-and-build-system.md`](vetra-makefile-and-build-system.md) |
| **Execute & Checkpoint** | `vetra run`, `vetra exec`, `vetra load_from checkpoint`, `vetra checkpoint {list,inspect,verify,prune,export,import}` | [`vetra-debug-execute-and-checkpoint-cli.md`](vetra-debug-execute-and-checkpoint-cli.md) |
| **Debug & Profile** | `vetra debug`, `vetra profile` | [`vetra-debug-execute-and-checkpoint-cli.md`](vetra-debug-execute-and-checkpoint-cli.md) |
| **Project & Packages** | `vetra new <name>`, `vetra init`, `vetra pkg {add,remove,update,sync,publish,tree,audit}` | [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) |
| **Static Audit & Docs** | `vetra check`, `vetra fmt`, `vetra lint`, `vetra doc` | [`dunder-variables-and-special-identifiers.md`](../conventions/dunder-variables-and-special-identifiers.md), [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) |
| **Testing & Fuzzing** | `vetra test`, `vetra bench`, `vetra fuzz` | [`testing-and-benchmarking.md`](../engines/testing-and-benchmarking.md) |
| **Translational Bridge** | `vetra translate`, `vetra cache {--list-translate,--clean-translate}` | [`translational-engine.md`](../engines/translational-engine.md) |
| **Bootstrap & Shell** | `vetra bootstrap`, `vetra completions <bash|zsh|fish|powershell>` | [`vetra-asm-self-hosting-bootstrap.md`](../vetra/vetra-asm-self-hosting-bootstrap.md) |

---

# 3. PROJECT, STATIC AUDIT, TEST, TRANSLATE & BOOTSTRAP COMMANDS

## 3.1 `vetra new` / `vetra init` / `vetra pkg`
```text
vetra new <project_name> [--template=app|lib|baremetal|ml_dl|server]
vetra init [--workspace]
vetra pkg add <pkg_name> [--version=^1.0] [--git=<url>]
vetra pkg remove <pkg_name>
vetra pkg update [pkg_name]
vetra pkg sync [--frozen-lockfile]
vetra pkg tree [--duplicates]
vetra pkg audit [--strict-hashes]
vetra pkg publish [--dry-run]
```

## 3.2 `vetra check`, `vetra fmt`, `vetra lint`, `vetra doc`
- **`vetra check [--all] [--strict-phase0] [--strict-stmac]`**: Runs lexer, parser, Phase-0 `__xxx__` width/closed-registry audit (`E0801`–`E0808`), class anti-dunder `$_`/`_$` audit (`E0809`/`E0810`), `$stmac` `$struct: $state_*` invariant check (`E4001`), `$export` guard (`ERR_MOD_501`/`WARN_MOD_401`), and `$borrow_checker` (`E0382`) without emitting machine code.
- **`vetra fmt [--check] [--write]`**: Canonical `$xxx` formatter (4-space indent, semicolon/brace alignment, `$import`/`$export` sorting).
- **`vetra lint [--deny-warnings]`**: Checks unused `$var`, dead `$stmac` states, non-exhaustive `$switch`, and missing `$vmem` tier hints.
- **`vetra doc [--open] [--output=./target/doc]`**: Generates cross-linked HTML/Markdown API docs from docstrings and `$export` surfaces.

## 3.3 `vetra test`, `vetra bench`, `vetra fuzz`
```text
vetra test [filter] [--all] [--vmem-ecc-inject] [--ckpt-roundtrip] [--coverage] [--sarif]
vetra bench [filter] [--warmup=10] [--iters=1000] [--big-o] [--baseline=main]
vetra fuzz <target_fn> [--max-time=60s] [--seed=42] [--corpus=./corpus]
```

## 3.4 `vetra translate`, `vetra cache`, `vetra bootstrap`, `vetra completions`
```text
vetra translate <input_file> --lang=<python|c|cpp|rust|go|cuda> [-o out.vtra] [--translate-all]
vetra cache --list-translate | --clean-translate | --clean-ckpt-expired
vetra bootstrap [--workspace ./vetra/registrar.pkg.yml] [--verify-sha256] [--cross-arch=x86_64,aarch64]
vetra completions <bash|zsh|fish|powershell>
```

---

# 4. PURE-VETRA CLI DISPATCHER DESIGN (`vetra/cli/src/cli_main.vtra`)

## 4.1 `$CliDispatchFSM` (`$stmac`)
```vetra
$struct: $state_cli_init { $var: argc: int32; }
$struct: $state_cli_parsing { $var: subcmd: string; $var: json_mode: bool; }
$struct: $state_cli_dispatching { $var: handler_id: uint16; }
$struct: $state_cli_completed { $var: exit_code: int32; }
$struct: $state_cli_error { $var: err_code: string; $var: message: string; }

$stmac: $CliDispatchFSM {
    $states: [$state_cli_init, $state_cli_parsing, $state_cli_dispatching, $state_cli_completed, $state_cli_error];
    $initial: $state_cli_init;
    $transitions: [
        $state_cli_init -> $state_cli_parsing,
        $state_cli_parsing -> $state_cli_dispatching,
        $state_cli_dispatching -> $state_cli_completed,
        $state_cli_parsing -> $state_cli_error,
        $state_cli_dispatching -> $state_cli_error
    ];
}
```

## 4.2 Pure-Vetra `cli_main.vtra` Implementation
```vetra
$pkg: "vetra-cli";
$import: {
    $std::devtools::cli;
    $std::io;
    $std::errors;
    cmd_makefile;
    cmd_compile;
    cmd_execute;
    cmd_debug;
    cmd_checkpoint_load;
    cmd_pkg;
    cmd_test_bench;
    cmd_translate;
    completions;
}

$struct: GlobalCliOpts {
    $var: workspace: string = "./registrar.pkg.yml";
    $var: profile: string = "$dev";
    $var: target: string = "native";
    $var: mcpu: string = "native";
    $var: threads: int32 = 0;
    $var: json_out: bool = false;
    $var: sarif_out: bool = false;
    $var: verbose: int32 = 0;
}

$fn: main(args: List[string]) -> int32 {
    $var: parser = $std::devtools::cli::CliParser("vetra", "1.0.0", "Pure-Vetra Unified Toolchain CLI");
    $var: parsed = parser.parse(args);
    $if (parsed.is_err()) {
        $std::io::eprintln(f"[ERR_CLI_001] {parsed.err_msg()}");
        $ret 2;
    }

    $var: opts = GlobalCliOpts();
    $var: cmd = parsed.subcommand();
    $switch (cmd) {
        $case "make":      { $ret cmd_makefile::run_make(parsed, opts); }
        $case "build":     { $ret cmd_compile::run_compile(parsed, opts); }
        $case "compile":   { $ret cmd_compile::run_compile(parsed, opts); }
        $case "emit-ir":   { $ret cmd_compile::run_emit_ir(parsed, opts); }
        $case "emit-asm":  { $ret cmd_compile::run_emit_asm(parsed, opts); }
        $case "run":       { $ret cmd_execute::run_exec(parsed, opts); }
        $case "exec":      { $ret cmd_execute::run_exec(parsed, opts); }
        $case "debug":     { $ret cmd_debug::run_debug(parsed, opts); }
        $case "profile":   { $ret cmd_debug::run_profile(parsed, opts); }
        $case "load_from": { $ret cmd_checkpoint_load::run_load_from(parsed, opts); }
        $case "checkpoint":{ $ret cmd_checkpoint_load::run_checkpoint_mgmt(parsed, opts); }
        $case "pkg":       { $ret cmd_pkg::run_pkg(parsed, opts); }
        $case "new":       { $ret cmd_pkg::run_new(parsed, opts); }
        $case "init":      { $ret cmd_pkg::run_init(parsed, opts); }
        $case "check":     { $ret cmd_compile::run_check(parsed, opts); }
        $case "test":      { $ret cmd_test_bench::run_test(parsed, opts); }
        $case "bench":     { $ret cmd_test_bench::run_bench(parsed, opts); }
        $case "fuzz":      { $ret cmd_test_bench::run_fuzz(parsed, opts); }
        $case "translate": { $ret cmd_translate::run_translate(parsed, opts); }
        $case "cache":     { $ret cmd_translate::run_cache(parsed, opts); }
        $case "bootstrap": { $ret cmd_compile::run_bootstrap(parsed, opts); }
        $case "completions": { $ret completions::emit(parsed.positional(0)); }
        $default: {
            $std::io::eprintln(f"[ERR_CLI_002] Unknown command: {cmd}");
            $ret 2;
        }
    }
}

$export: {
    GlobalCliOpts, main,
    $CliDispatchFSM, $state_cli_init, $state_cli_parsing, $state_cli_dispatching, $state_cli_completed, $state_cli_error
}
```

