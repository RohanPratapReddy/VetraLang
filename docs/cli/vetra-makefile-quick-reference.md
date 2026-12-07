# Vetra Makefile (`.vtramk`) Quick Reference

A **Vetra Makefile** (`build.vtramk` / `VetraMakefile.vtramk` / `*.vtramk`) automates Vetra builds by tracking **SHA-256 content hashes** (never timestamps) and rebuilding only what changed. Rules use Vetra's `$`-sigil block syntax — **no Tab-indentation pitfalls**, no implicit shell word-splitting, and atomic output renames by default.

> Normative specification: [`vetra-makefile-and-build-system.md`](vetra-makefile-and-build-system.md) and [`../platform/vdk/5-build-system-and-vtramk-makefiles.md`](../platform/vdk/5-build-system-and-vtramk-makefiles.md). Driver implementation: `vetra/vdk/tools/vmake/`.

```text
# Phase-0 controls (must appear at top of file before any $mk_* directive)
__mk_jobs__           <- "auto";
__mk_arch__           <- "x86_64";
__mk_prof__           <- "$release";
__mk_hash__           <- "sha256";
__mk_default_target__ <- "all";
__mk_artifact_dir__   <- "build";

$mk_target: "build/app" {
    $mk_depends: ["src/main.vtra", "src/util.vtra"];
    $mk_outputs: ["build/app"];
    $mk_rule: {
        $exec: f"compl --profile={PROFILE} {$mk_in[0]} -o {$mk_out[0]}";
    }
}
```

- **Phase-0 `__mk_*__` Controls:** Evaluated strictly first before any `$mk_*` construct. Placing one inside a rule or after a `$mk_*` block is a hard error (`ERR_MK_001` / `ERR_MK_002`).
- **Target (`$mk_target`):** The artifact to build (e.g., `"build/app"`) or a phony action name (`"all"`, `"clean"`).
- **Prerequisites (`$mk_depends`, `$mk_order_only`):** Files, globs, or targets that must be up to date before running `$mk_rule`.
- **Recipe (`$mk_rule`):** Direct `$exec:` steps (no shell; arguments are split cleanly and interpolated via Vetra f-strings `f"..."`). Outputs are written to `.tmp.<pid>` siblings and renamed atomically only on success.

---

## Variable Assignment Operators

| C Make | Vetra `.vtramk` | Name | Behavior |
| :--- | :--- | :--- | :--- |
| `X := v` | `$mk_var: X = v;` | Simple / Eager | Assigned at load time (default). |
| `X = v` | `$mk_var_lazy: X = v;` | Recursive / Lazy | Expanded when referenced (`f"..."` / variable references; cycles → `ERR_MK_020`). |
| `X ?= v` | `$mk_var_default: X = v;` | Conditional | Sets `X` only if not already defined. |
| `X += v` | `$mk_var_append: X = v;` | Append | Appends items to a list variable, or space-separated text to a string. |

---

## Automatic Variables

Use these inside `f"..."` strings in `$mk_rule`, `$mk_pre`, and `$mk_post`:

| C Make | Vetra `.vtramk` | Meaning |
| :--- | :--- | :--- |
| `$@` | `{$mk_out[0]}` / `{$mk_out}` | First output / all outputs of the current target. |
| `$<` | `{$mk_in[0]}` | First prerequisite. |
| `$^` | `{$mk_in}` | All prerequisites (deduplicated, order preserved). |
| `$+` | `{$mk_in_all}` | All prerequisites. |
| `$?` | `{$mk_newer}` | Changed prerequisites. |
| `$\|` | `{$mk_order_in}` | Order-only prerequisites. |
| `$*` | `{$mk_stem}` | Stem matched by `%` in a `$mk_pattern` rule. |
| `$(@D)` / `$(@F)` | `{$mk_dir}` / `{$mk_base}` | Directory part / filename part of the first output. |
| *(none)* | `{$mk_sha256}` | SHA-256 content hash of the first output (`$mk_post` only). |
| *(none)* | `{$mk_jobs_slot}` | Parallel worker lane index `0..jobs-1`. |

---

## Essential `vmake` / `vetra make` CLI Flags

Run `vmake [TARGET...] [FLAGS] [KEY=VALUE...]` (or `vetra make ...`). If no target is given, `vmake` builds `__mk_default_target__` or the first concrete `$mk_target`. Discovery order: `build.vtramk` → `VetraMakefile.vtramk` → unique `*.vtramk` in CWD.

| Flag | Effect |
| :--- | :--- |
| `-j N` / `--jobs N\|auto` | Run up to `N` parallel `$mk_parallel_safe: true` jobs (`auto` = CPU count, max 32). |
| `-f FILE` / `--file FILE` | Use `FILE` (must end in `.vtramk`) instead of default discovery. |
| `-C DIR` / `--directory DIR` | Change to directory `DIR` before reading the `.vtramk` file. |
| `-n` / `--dry-run` | Print commands that would run without executing them. |
| `-B` / `--always-make` | Force-rebuild all targets unconditionally. |
| `-k` / `--keep-going` | Continue building independent targets even if one fails. |
| `-s` / `--silent` | Suppress echoing commands to stdout. |
| `-q` / `--question` | Check staleness without running commands (exit `0` fresh, `1` stale). |
| `-t` / `--touch` | Record targets as touched/up-to-date in the build journal without running commands. |
| `-W FILE` / `--what-if FILE` | Pretend `FILE` changed to force dependents to rebuild. |
| `-o FILE` / `--old-file FILE` | Treat `FILE` as up-to-date. |
| `-v` / `-d` / `--explain-rebuild` | Explain why each target rebuilds (`input-changed`, `output-missing`, `forced`, etc.). |
| `--clean` | Run `$mk_clean` and remove `<artifact_dir>/.vtramk/`. |
| `--dump-dag=dot\|json\|mermaid` | Export the build dependency graph. |
| `--dump-commands` | Export `compile_commands.json` entries for all rules. |
| `--list-targets` / `--list-vars` | List declared targets or variables and exit. |
| `--preset=NAME` | Apply a named `$mk_preset` variable bundle. |
| `--sandbox=on\|off` | Confine rules with seccomp socket/ptrace filter and fixed `PATH`. |
| `KEY=VALUE` | Override a declared `$mk_var` from the command line (type-checked). |

---

## Key `.vtramk` Features

- **Phony Targets (`$mk_phony`):** `$mk_phony: ["all", "clean", "test"];`
- **Pattern Rules (`$mk_pattern`):** `$mk_pattern: "build/%.vbf" <- "src/%.vtra" { ... }` (optionally restricted with `$mk_targets: [...]`).
- **Recipe Step Modifiers:**
  - `$exec: "..."` — standard command step.
  - `$exec_quiet: "..."` — suppresses printing this command (like `@command`).
  - `$exec_ignore: "..."` — ignores non-zero exit status (like `-command`).
- **Pre/Post Hooks:** `$mk_pre: { ... }` and `$mk_post: { $std::io::println(f"Built {$mk_base} ({$mk_sha256})"); }`.
- **Optional Includes (`-include`):** `$mk_include: [{ $path: "local.vtramk"; $optional: true; }];`.
- **Load-Time Conditionals:** `$mk_if (PROFILE == "release") { ... } $mk_else { ... }`.
- **Presets:** `$mk_preset: "release" { $mk_var: PROFILE = "release"; }` selected via `--preset=release`.
- **Built-in Functions:**
  - `$std::fs::glob("src/**/*.vtra")` — deterministic sorted file glob.
  - `.with_ext("vbf")`, `.rebase("src", "build")`, `.dir()`, `.file_name()`, `.stem()`, `.sorted()`, `.filter("*.vtra")`.
- **Pools, Depfiles, Dyndeps & Timeouts:** `$mk_pool_def`, `$mk_pool`, `$mk_depfile`, `$mk_dyndeps`, `$mk_restat`, `$mk_timeout`.

---

## Production-Ready Vetra `build.vtramk` Template

```text
# === Phase-0 Controls ===
__mk_jobs__           <- "auto";
__mk_arch__           <- "x86_64";
__mk_prof__           <- "$release";
__mk_hash__           <- "sha256";
__mk_default_target__ <- "all";
__mk_artifact_dir__   <- "build";

# === Variables & Presets ===
$mk_var:         TARGET  = "build/app";
$mk_var_default: PROFILE = "release";
$mk_var_default: VFLAGS  = ["--profile=release"];
$mk_var_append:  VFLAGS  = ["--seed-dialect"];
$mk_var:         SRCS    = $std::fs::glob("src/**/*.vtra");
$mk_var:         OBJS    = SRCS.with_ext("vbf").rebase("src", "build");
$mk_var_lazy:    OUT_DIR = f"{__mk_artifact_dir__}/{ARCH}";

$mk_preset: "dev" {
    $mk_var: PROFILE = "dev";
}

$mk_if (PROFILE == "release") {
    $mk_var_append: VFLAGS = ["-O2"];
} $mk_else {
    $mk_var_append: VFLAGS = ["-O0"];
}

$mk_phony: ["all", "clean", "test"];
$mk_include: [{ $path: "local.vtramk"; $optional: true; }];

# === Rules ===
$mk_target: "all" {
    $mk_depends: ["build/app"];
}

$mk_target: "build/app" {
    $mk_depends:       ["src/main.vtra", "src/**/*.vtra"];
    $mk_order_only:    ["build/dirs"];
    $mk_outputs:       ["build/app"];
    $mk_parallel_safe: true;
    $mk_timeout:       120;
    $mk_pre:  { $std::io::println(f"Compiling {$mk_base} ({PROFILE})..."); }
    $mk_rule: { $exec: f"compl --profile={PROFILE} {$mk_in[0]} -o {$mk_out[0]}"; }
    $mk_post: { $std::io::println(f"Built {$mk_out[0]} sha256={$mk_sha256}"); }
}

$mk_pattern: "build/%.vbf" <- "src/%.vtra" {
    $mk_parallel_safe: true;
    $mk_rule: { $exec: f"compl --emit-vbf {$mk_out[0]} --check {$mk_in[0]}"; }
}

$mk_target: "build/dirs" {
    $mk_rule: { $exec_quiet: "mkdir -p build"; }
}

$mk_clean: {
    $std::fs::remove_dir_all("build");
}
```
