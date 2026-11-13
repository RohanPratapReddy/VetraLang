# VETRA UNIFIED CLI ARCHITECTURE, COMMANDS & PACKAGE TOOLING (`vetra` / `vetrac`)

- **NOTE**: This specification defines the complete, unified **`vetra`** (and compiler alias **`vetrac`**) Command-Line Interface architecture, global flags, exit codes, package/workspace commands, static verification, testing/benchmarking, translational cache, bootstrap, and shell completions — implemented **100% in pure Vetra** (`vetra/cli/src/*.vtra`) using [`$std::devtools::cli`](../std/devtools/std-devtools-cli-library.md), [`$std::io`](../std/core/std-io-library.md), [`$std::errors`](../std/core/std-errors-and-exceptions-library.md), and [`$std::routines`](../std/core/std-routines-library.md).
- **NOTE**: For Makefile/build-DAG & compilation commands (`vetra make`, `vetrac compile`, `vetra build`), see [`vetra-makefile-and-build-system.md`](vetra-makefile-and-build-system.md). For execution, debugging, profiling, and `load_from checkpoint`, see [`vetra-debug-execute-and-checkpoint-cli.md`](vetra-debug-execute-and-checkpoint-cli.md). For codebase layout, see [`vetra-codebase-scaffolding.md`](../vetra/vetra-codebase-scaffolding.md).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`E0801`–`E0810`, `ERR_MOD_501`). Every `$stmac` state MUST strictly be declared as an individual `$struct: $state_*` (`E4001`).

- **NOTE**: **Execution class of the CLI**: every `vetra` subcommand body is `ASYNC` — the dispatcher spawns the command handler as a `$routine`, receives a `$handle[int32]`, and `$await`s it; file, network, process and registry I/O all complete through `$intr`/`$intr_cycle`. The only `SYNC-GATE` operations touched by the CLI are those owned by the engines it drives (strict durability fence when `vetra pkg sync` commits `pkg.lock`, `vetra checkpoint` zeroization, `$vmem` ECC trap on `vetra run`); the CLI itself adds no blocking gate.
- **NOTE**: CLI diagnostic tags `ERR_CLI_nnn`, `ERR_MK_nnn`, `ERR_BOOT_nnn` are **tool-level string tags** printed in `[TAG] message` form and mapped to process exit statuses (Section 1.2); they are *not* numeric registry codes. Numeric registry codes in CLI output (`E0382`, `E4001`, `E8312`, ...) come from [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) §8. The library-level error enum for programmatic use is `CliError` (`@error_band("E10540..E10559")`, [`std-devtools-cli-library.md`](../std/devtools/std-devtools-cli-library.md) §7). See `R2-A1-01` in Section 6.7.

## Table of Contents
1. [Unified CLI Grammar, Global Flags & Exit Codes](#1-unified-cli-grammar-global-flags--exit-codes)
2. [Complete CLI Command Matrix](#2-complete-cli-command-matrix)
3. [Project, Package, Static Audit, Test, Translate, Bootstrap & Utility Commands](#3-project-static-audit-test-translate--bootstrap-commands)
4. [Pure-Vetra CLI Dispatcher Design](#4-pure-vetra-cli-dispatcher-design-vetraclisrccli_mainvtra)
5. [Flag Resolution, Output Contract & Command Reference Supplement](#5-flag-resolution-output-contract--command-reference-supplement)
6. [Extended Reference: Upstream Tool Parity, Config Layers, Diagnostics, Testing](#6-extended-reference-upstream-tool-parity-config-layers-diagnostics--testing)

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
| **`-C, --cwd <dir>`** | Current directory | Changes directory before resolving `--workspace` (cargo `-C`, `make -C`, `git -C`) |
| **`--offline`** | Boolean (default `false`) | Forbids registry/network access; resolution uses `pkg.lock` + local cache only (cargo `--offline`, `pip --no-index`, `mvn -o`, `gradle --offline`) |
| **`--locked` / `--frozen`** | Boolean | `--locked`: fail if `pkg.lock` would change (cargo `--locked`); `--frozen` = `--locked` + `--offline` |
| **`--config <key=value>`** | Repeatable | Per-invocation override of a config-layer key (Section 6.2); parsed as YAML scalar/flow value (cargo `--config`, `git -c`, `gcc -D`-style) |
| **`--message-format <fmt>`** | `human` (default), `short`, `json`, `sarif` | Superset selector for `--json` / `--sarif`; `--json` == `--message-format=json` (cargo `--message-format`, `gcc -fdiagnostics-format`); diagnostic *rendering* is selected by `--error-format=human\|short\|json\|sarif` (conventions error-handling §3; `--diag-format` is a deprecated alias of `--error-format`) |
| **`--manifest-path <file>`** | Path to a `registrar.pkg.yml` | Alias of `--workspace` restricted to a single package file (cargo `--manifest-path`) |
| **`-h, --help` / `-V, --version`** | Boolean | `--help` prints grammar for the (sub)command; `--version` prints `vetra <semver> (<git-sha> <date>) <host-triple>` and exits `0` |
| **`--` (separator)** | — | Ends flag parsing; the rest is `APP_ARGS` (Section 5.1) |

Global-flag typing is normative (all parsed by `$std::devtools::cli::CliParser`; see [`std-devtools-cli-library.md`](../std/devtools/std-devtools-cli-library.md) §2 for validators): `--threads` is `u32` (`0`/`auto` = hardware concurrency), `--vmem-tier` is `u8 in 0..=5` or the literal `auto`, `--target` is validated against the target registry in [`docs/vetra/targets.md`](../vetra/targets.md) (unknown triple -> `ERR_CLI_001` with a Damerau-Levenshtein "did you mean" suggestion), `--mcpu` is validated against the selected target's CPU table.

### 1.1.1 Upstream Global-Flag Parity
| Concern | cargo / rustc | gcc / clang | pip / python | mvn / gradle | go | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Working directory | `-C` (unstable) | `-C dir` (make) | `-C`/`--directory` (pytest `--rootdir`) | `-f pom.xml` / `-p dir` | `-C dir` | `-C, --cwd` |
| Verbosity | `-v`, `-vv`, `-q` | `-v`, `-###` | `-v`/`-vv`/`-q` | `-X`/`-q` / `--info`,`--debug`,`-q` | `-v`, `-x` | `-v`, `-vv`, `-q` |
| Offline / locked | `--offline`, `--locked`, `--frozen` | n/a | `--no-index`, `--require-hashes` | `-o` / `--offline` | `GOFLAGS=-mod=vendor` | `--offline`, `--locked`, `--frozen` |
| Parallel jobs | `-j` | `-j` (make) | `-n` (pytest-xdist) | `-T 1C` / `--parallel` | `-p` | `-j, --threads` |
| Machine output | `--message-format=json` | `-fdiagnostics-format=json`/`sarif` | `--report-log` | `--json` plugins | `-json` | `--json`, `--sarif`, `--message-format` |
| Target | `--target` | `-target`, `-march` | n/a | `-Dmaven.compiler.target` | `GOOS/GOARCH` | `--target`, `--mcpu` |
| Config override | `--config` | `-D`, `-Wl,` | `-c`/`--config-settings` | `-D`, `-P` | `-ldflags` | `--config key=value` |
| Color | `--color` | `-fdiagnostics-color` | `--color` | `-Dstyle.color` | n/a | `--color` + `NO_COLOR` |
| Not provided | JVM `-Xmx` heap flags, Python `-X` implementation flags, GIL toggles (`-X gil=0`) — N-A: no VM heap/GIL; use `--vmem-tier` and `$worker_pool` sizing | | | | | |

## 1.2 Standard Exit Codes (`0`–`127`, plus `128`+ signal exits)
| Code | Meaning | Code | Meaning |
| :--- | :--- | :--- | :--- |
| `0` | Success | `1` | Compilation, semantic, or Phase-0/anti-dunder error |
| `2` | CLI argument / flag parse error (`ERR_CLI_001`) | `3` | Missing `registrar.pkg.yml` or `*.vtramk` build file |
| `4` | Test / assertion / benchmark regression failure | `5` | `$vmem` / ECC / `PWR_FAIL` runtime trap |
| `6` | Checkpoint decrypt / TTL-expired / integrity failure | `7` | Bootstrap `Stage 2 != Stage 3` SHA-256 mismatch (`ERR_BOOT_012`) |
| `8` | Registry / network / signature failure during `pkg *` (`ERR_CLI_040`–`ERR_CLI_043`) | `9` | Lint/format policy violation (`vetra lint --deny-warnings`, `fmt --check`) with no compile error |
| `10` | Fuzz target crash artifact written (`vetra fuzz`) | `11` | `vetra doc --test` doctest failure |
| `64`–`78` | Reserved: BSD `sysexits.h` parity for embedders (`EX_USAGE=64` ... `EX_CONFIG=78`); never emitted by `vetra` itself | `128`+ | POSIX signal termination `128 + signo` (Section 5.3) |

Exit status is the **numerically smallest class that applies** when several fail in one invocation, except that signal exits (`128`+) and `5`/`6` runtime traps always win over `1`/`4`/`9`. `ExitCode` (`$std::devtools::cli`) is the typed mirror of this table (`discr: "external"`; the discriminants are process statuses, not registry codes).

### 1.2.1 Exit-Code Parity with Upstream Tools
| Situation | cargo | gcc / make | pytest / pip | mvn / gradle | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Usage error | `1` (clap: `2`) | `1` / `2` (make) | `2` (pytest usage) / `2` | `1` | `2` |
| Build/compile failure | `101` for panics, `1` for build | `1` | n/a | `1` | `1` |
| Test failure | `101` | n/a | `1` (tests failed), `5` (no tests) | `1` | `4` |
| No tests collected | `0` | n/a | `5` | `0` | `0` plus warning `W_CLI_NO_TESTS` (`4` with `--fail-if-empty`) |
| Interrupted | `130` | `130` | `2`/`130` | `130` | `130` (`SIGINT`) |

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
| **Bootstrap & Shell** | `vetra bootstrap`, `vetra completions <bash\|zsh\|fish\|powershell>` | [`vetra-asm-self-hosting-bootstrap.md`](../vetra/vetra-asm-self-hosting-bootstrap.md) |
| **Utility & Introspection** | `vetra clean`, `vetra explain <code>`, `vetra env`, `vetra version`, `vetra metadata`, `vetra repl`, `vetra install` / `vetra uninstall` | Section 3.6 of this document; `vetra repl` -> [`interpreter-engine.md`](../engines/interpreter-engine.md) |

- Every command listed above is reachable as `vetra <command>`; `vetrac` is the compiler-only alias exposing `build\|compile\|emit-ir\|emit-asm\|check\|bootstrap` (Section 1). `vetra <external>` falls back to an executable named `vetra-<external>` on `$PATH` (git/cargo external-subcommand convention); built-in command names always win and cannot be shadowed.
- Backing-spec cross-check: `vetra check` diagnostics follow [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) §3; `vetra pkg` semantics (MVS, `pkg.lock`, workspaces) follow [`modules-and-package-manager.md`](../conventions/modules-and-package-manager.md) §1–§3; `vetra test/bench/fuzz` follow [`testing-and-benchmarking.md`](../engines/testing-and-benchmarking.md) §1–§3.

---

# 3. PROJECT, STATIC AUDIT, TEST, TRANSLATE & BOOTSTRAP COMMANDS

Notation used in the usage blocks below: `<x>` required, `[x]` optional, `a|b` alternatives, `...` repeatable. Flags may be written `--flag value` or `--flag=value`; boolean flags accept `--flag` / `--no-flag`. Every command also accepts all global flags of Section 1.1.

## 3.1 `vetra new` / `vetra init`
```text
vetra new <project_name> [--template=app|lib|baremetal|ml_dl|server|workspace|plugin]
                         [--vcs=git|none] [--edition=2026] [--license=<spdx>] [--name=<pkg_name>] [--path=<dir>]
vetra init [--workspace] [--template=...] [--edition=2026] [--force]
```
| Flag | Default | Behaviour |
| :--- | :--- | :--- |
| `--template` | `app` | `app`: `src/main.vtra` + `$bin`; `lib`: `src/lib.vtra` + one `$export` block; `baremetal`: `$profile=$baremetal`, linker script stub, no `$std::io` dependency; `ml_dl`: `$std::dl` + `$tensor` skeleton; `server`: `$std::backend` skeleton; `workspace`: root `registrar.pkg.yml` with `$members: []`; `plugin`: crate-type-style dynamic library exporting an `$ffi` surface |
| `--vcs` | `git` | Writes `.gitignore` (`/target`, `/.cache`, `pkg.lock` kept for `app`, ignored for `lib` like cargo) when `git` |
| `--edition` | newest | Writes `$edition` into `registrar.pkg.yml` (modules doc §1.1) |
| `--license` | none | SPDX identifier; also emits `LICENSE` header from the SPDX template store |
| `--force` (`init`) | `false` | Allows `init` in a non-empty directory; never overwrites an existing `registrar.pkg.yml` |

- `vetra new` refuses names that are not valid package identifiers (`[a-z][a-z0-9_-]{0,63}`), reserved `$`-keywords, or Phase-0 dunder-shaped names (`ERR_CLI_033`, exit `2`); an existing target directory is `ERR_CLI_034`.
- Complexity: O(template files); writes are `ASYNC` and fenced by a single directory-level strict durability fence (`SYNC-GATE`: strict durability fence) so a crash never leaves a half-written project.

## 3.2 `vetra pkg` — Dependency & Package Management
```text
vetra pkg add <pkg_name>[@<req>] [--version=^1.0] [--git=<url> [--branch=<b>|--tag=<t>|--rev=<sha>]]
                                 [--path=<dir>] [--registry=<url|name>] [--dev|--build] [--optional]
                                 [--features=a,b] [--no-default-features] [--rename=<alias>] [--dry-run]
vetra pkg remove <pkg_name>... [--dev|--build] [--dry-run]
vetra pkg update [pkg_name...] [--precise=<ver>] [--aggressive] [--dry-run] [--breaking]
vetra pkg sync [--frozen-lockfile] [--no-dev] [--only=<member>] [--vendor-dir=<dir>]
vetra pkg tree [--duplicates] [--invert=<pkg>] [--depth=<n>] [--prune=<pkg>] [--format=text|json|dot|spdx|cyclonedx] [--edges=normal,dev,build,features]
vetra pkg audit [--strict-hashes] [--json] [--deny=<severity>] [--ignore=<advisory_id>] [--db=<path|url>]
vetra pkg publish [--dry-run] [--allow-dirty] [--no-verify] [--registry=<name>] [--token-env=<VAR>] [--package=<member>]
vetra pkg search <query> [--limit=<n>] [--registry=<name>]
vetra pkg info <pkg_name>[@<ver>] [--json]
vetra pkg why <pkg_name>               # shortest dependency path(s) from the root (npm explain / cargo tree -i)
vetra pkg outdated [--workspace] [--aggressive] [--exit-code]
vetra pkg verify [--strict-hashes]     # re-hash vendored/cached sources against pkg.lock (cargo verify-project + pip check)
vetra pkg vendor <dir> [--versioned-dirs]   # copy all sources into <dir> for hermetic builds (cargo vendor)
vetra pkg fetch [--target=<triple>]     # pre-populate the cache without building (cargo fetch, pip download, mvn dependency:go-offline)
vetra pkg yank <pkg_name>@<ver> [--undo] [--registry=<name>]
vetra pkg owner <pkg_name> [--add=<id>|--remove=<id>|--list]
vetra pkg login [--registry=<name>] [--token-stdin]
vetra pkg logout [--registry=<name>]
vetra pkg cache <info|clean|gc> [--max-age=<dur>] [--max-size=<size>]
```
| Subcommand | Reads | Writes | Execution class | Exit codes |
| :--- | :--- | :--- | :--- | :--- |
| `add` / `remove` | `registrar.pkg.yml` | `registrar.pkg.yml` (round-trip preserving comments/order), `pkg.lock` | `ASYNC` (registry index fetch), manifest commit = `SYNC-GATE` strict durability fence | `0`, `2`, `3`, `8` |
| `update` | manifest, lock, registry index | `pkg.lock` | `ASYNC` | `0`, `3`, `8` |
| `sync` | manifest, `pkg.lock` | cache, optional vendor dir | `ASYNC`; with `--frozen-lockfile` fails `3` if lock is missing/out of date | `0`, `3`, `8` |
| `tree` / `why` / `outdated` | manifest, lock | stdout only | `ASYNC` (read-only) | `0`, `3` (`outdated --exit-code`: `1` when updates exist) |
| `audit` | lock, advisory db | stdout / `--json` | `ASYNC` | `0`, `1` (advisory >= `--deny`), `8` |
| `publish` | manifest, sources | registry upload, git tag if configured | `ASYNC`; Ed25519/ECDSA signing via `$std::crypto` | `0`, `3`, `8` |

Semantics (normative):
1. **Resolution** is Minimal Version Selection (modules doc §2.2): `add pkg --version=^1.0` records the constraint, resolves the *minimum* satisfying version for each requirement, never "newest". `update` is the only command that raises locked versions; `--precise=<ver>` pins one package; `--aggressive` also raises transitive packages whose constraints allow it.
2. **Lockfile**: `pkg.lock` records name, version, source (registry URL / git rev / path), and a content hash (`sha256`) per package; `--strict-hashes` (audit/verify) fails if any recorded hash is missing or algorithm-downgraded (e.g. `sha1`) — parity with `pip --require-hashes` and `Cargo.lock` checksums.
3. **Source kinds**: registry (`--registry`), git (`--git` + one of `--branch|--tag|--rev`, default branch HEAD resolved to a rev and locked), path (`--path`, never published; `publish` rejects path-only dependencies unless a `version` accompanies them, as in cargo).
4. **Dependency kinds**: normal, `--dev` (tests/benches/examples only), `--build` (build scripts and `.vtramk` helper code); semantics in modules doc §6 (`GAP-CONV-05`).
5. **Features**: `--features`/`--no-default-features` follow the `$features` table of the manifest; feature unification across the workspace is additive-only (same as cargo resolver 2).
6. **Offline/locked**: with `--offline` or `--frozen`, a missing cache entry is `ERR_CLI_041` (exit `8`); with `--locked`, any lock change is `ERR_CLI_042` (exit `3`).
7. **Security**: registry index and package archives are verified against the registry's signing key (`ERR_CLI_043` on mismatch); package archives are extracted into a staging directory with path-traversal (`..`, absolute path, symlink-escape) rejection before commit (`ERR_CLI_044`).

```vetra
# Worked example: parse "name@req" and decide dependency kind for `vetra pkg add`.
$enum: PkgKind { Normal, Dev, Build }

$struct: PkgSpec {
    $var: string name;
    $var: Option[string] req;
    $var: PkgKind kind;
    $var: Option[string] registry;
}

$fn:"parse_pkg_spec"(string raw, bool dev, bool build) -> Result[PkgSpec, string] {
    $if (dev && build) {
        $ret Result::Err("ERR_CLI_001: --dev and --build are mutually exclusive");
    }
    $var: u64 at <- raw.find("@").unwrap_or(raw.len());
    $var: string name <- raw.slice(0, at);
    $if (name.is_empty() || !is_valid_pkg_ident(name)) {
        $ret Result::Err(f"ERR_CLI_033: invalid package name '{name}'");
    }
    $var: Option[string] req <- $if (at < raw.len()) { Option::Some(raw.slice(at + 1, raw.len())) } $else { Option::None };
    $var: PkgKind kind <- $if (dev) { PkgKind::Dev } $else { $if (build) { PkgKind::Build } $else { PkgKind::Normal } };
    $ret Result::Ok(PkgSpec { name: name, req: req, kind: kind, registry: Option::None });
}

$test: "pkg_spec_parsing_smoke" {
    $var: PkgSpec s <- parse_pkg_spec("crypto-core@^2.1.0", false, false)?;
    assert_exact(s.name === "crypto-core");
    assert_exact(s.req === Option::Some("^2.1.0"));
    assert_true(parse_pkg_spec("x", true, true).is_err());
}
```

## 3.3 `vetra check`, `vetra fmt`, `vetra lint`, `vetra doc`
- **`vetra check [--all] [--package=<m>...] [--exclude=<m>...] [--strict-phase0] [--strict-stmac] [--emit-diagnostics=<path>] [--fix]`**: Runs lexer, parser, Phase-0 `__xxx__` width/closed-registry audit (`E0801`–`E0808`), class anti-dunder `$_`/`_$` audit (`E0809`/`E0810`), `$stmac` `$struct: $state_*` invariant check (`E4001`), `$export` guard (`ERR_MOD_501`/`WARN_MOD_401`), `E0811` legacy `ret`/`yld`/`yield`/`$return:` audit, `E0812`/`E0813` unterminated `/? ?/` and triple-quote audit, `E0814` missing `__pipeline__` engine dunder audit, error-band audit (`E1100`–`E1119`, [`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) §8.5) and `$borrow_checker` (`E0382`) without emitting machine code. `--fix` applies only machine-applicable fix-its (e.g. `E0811` `ret` -> `$ret`); it refuses a dirty working tree unless `--allow-dirty`. Parity: `cargo check`, `cc -fsyntax-only`, `mypy`, `javac -proc:none`.
- **`vetra fmt [--check] [--write] [--stdin] [--emit=files|stdout|diff] [--config=<path>] [--files=<glob>...]`**: Canonical `$xxx` formatter (4-space indent, semicolon/brace alignment, `$import`/`$export` sorting). Idempotent (`fmt(fmt(x)) == fmt(x)`), comment-preserving (`#` and `/? ?/` are never reflowed), docstring-preserving (`'''`/`"""` bodies are byte-identical). `--check` prints a unified diff and exits `9` if any file would change (rustfmt `--check`, `black --check`, `clang-format --dry-run -Werror`). Formatter never touches text inside `f"..."` interpolation braces except whitespace around the expression.
- **`vetra lint [--deny-warnings] [--fix] [--allow=<rule>...] [--warn=<rule>...] [--deny=<rule>...] [--forbid=<rule>...] [--cap-lints=<level>] [--list-rules] [--explain=<rule>]`**: Checks unused `$var`, dead `$stmac` states, non-exhaustive `$switch`, missing `$vmem` tier hints, unreachable code after `$ret`/`$break`/`$continue`, `$yield` inside a non-routine, accidental `==` between `float` operands (use `===` or tolerance), shadowed loop labels, `if let` irrefutable patterns, `$par_for` with `&mut` captures, and `$select` arms with no `$default`/`$timeout` in a `$nano_routine` (blocks forever). Rule levels follow clippy/ruff/checkstyle: `allow < warn < deny < forbid`; `forbid` cannot be overridden by `@warn`/`@error` attributes ([`error-handling-and-diagnostics.md`](../conventions/error-handling-and-diagnostics.md) §3.3). `--deny-warnings` is equivalent to `--deny=warnings` and exits `9` when anything fires.
- **`vetra doc [--open] [--output=./target/doc] [--no-deps] [--document-private-items] [--test] [--format=html|md|json] [--theme=light|dark|auto]`**: Generates cross-linked HTML/Markdown API docs from docstrings (`'''`/`"""` first statements; `$keep_docs` is required to keep docs in `$release` binaries) and `$export` surfaces. `--test` compiles and runs every ```vetra fence in docstrings as a doctest (rustdoc `--test`, Python `doctest`, Java `jshell`-style snippets); failures exit `11`. `--format=json` emits the machine-readable item graph (rustdoc JSON parity) with stable item ids.

```vetra
# Worked example: a `fmt --check`/`lint` gate that aggregates diagnostics as JSON Lines and sets the exit class.
$struct: GateReport { $var: u32 fmt_dirty; $var: u32 lint_hits; $var: u32 errors; }

$fn:"gate_exit_class"(GateReport r) -> int32 {
    $if (r.errors > 0)    { $ret 1; }     # compile/semantic error wins
    $if (r.lint_hits > 0 || r.fmt_dirty > 0) { $ret 9; }
    $ret 0;
}

$test: "gate_exit_class_table" {
    assert_exact(gate_exit_class(GateReport { fmt_dirty: 0, lint_hits: 0, errors: 0 }) === 0);
    assert_exact(gate_exit_class(GateReport { fmt_dirty: 2, lint_hits: 0, errors: 0 }) === 9);
    assert_exact(gate_exit_class(GateReport { fmt_dirty: 2, lint_hits: 3, errors: 1 }) === 1);
}
```

## 3.4 `vetra test`, `vetra bench`, `vetra fuzz`
```text
vetra test [filter] [--all] [--vmem-ecc-inject] [--ckpt-roundtrip] [--coverage] [--sarif]
           [--list] [--exact] [--skip=<filter>...] [--ignored|--include-ignored] [--shuffle [--seed=<u64>]]
           [--test-threads=<n>] [--timeout=<dur>] [--fail-fast|--no-fail-fast] [--nocapture]
           [--junit=<path>] [--sched-fuzz] [--deadlock-check] [--fail-if-empty] [--doc] [--package=<m>...]
vetra bench [filter] [--warmup=10] [--iters=1000] [--big-o] [--baseline=main]
            [--save-baseline=<name>] [--compare=<name>] [--noise-threshold=<pct>] [--json] [--pmu=<events>] [--no-run]
vetra fuzz <target_fn> [--max-time=60s] [--seed=42] [--corpus=./corpus]
           [--runs=<n>] [--jobs=<n>] [--dict=<file>] [--max-len=<bytes>] [--minimize=<artifact>] [--cmin]
           [--sanitizer=none|address|memory|thread|vmem-ecc] [--artifact-dir=<dir>]
```
| Flag | Default | Semantics (testing engine §1–§3) |
| :--- | :--- | :--- |
| `filter` | all `$test` | Substring match on the test path `module::name`; `--exact` requires full equality (cargo test, pytest `-k`, gtest `--gtest_filter`) |
| `--list` | off | Print discovered `$test`/`$bench`/`$fuzz` ids, one per line (`pytest --collect-only`, `cargo test -- --list`); never runs anything |
| `--ignored` / `--include-ignored` | off | Run only / also tests marked with the ignore attribute defined in the testing doc |
| `--shuffle` / `--seed` | off / random, printed | Deterministic schedule permutation of test order; the seed is always printed so a failure is reproducible (`pytest-randomly`, `cargo test -Zrandomize`) |
| `--test-threads` | `auto` | Number of concurrent `$routine` test workers; `1` forces serial |
| `--timeout` | `60s` per test | Cooperative cancellation through `CancelToken`, then forced `$routine` teardown; timeout is a failure (`4`) |
| `--vmem-ecc-inject` | off | Injects single-bit/double-bit ECC faults into `$vmem` pages (`E8312`) to exercise scrubbers |
| `--ckpt-roundtrip` | off | Saves then restores a checkpoint after every `$stmac` transition and compares state (`E8314`) |
| `--sched-fuzz` | off | Runs the deterministic schedule-permutation race detector (`$test_concurrent`) |
| `--deadlock-check` | off | Monitors `$chan` queues and lock graphs for stall cycles |
| `--coverage` | off | Emits line/branch/`$stmac`-transition coverage; formats `lcov`, `cobertura`, `sarif` (select with `--coverage-format`) |
| `--junit` | none | Writes JUnit XML (JUnit/Surefire/pytest-junitxml parity) |
| `--baseline` / `--save-baseline` / `--compare` | none | Benchmark regression gate vs a stored baseline; regression above `--noise-threshold` (default `5%`) is exit `4` |
| `--sanitizer` | `none` | Fuzz-time instrumentation (ASan/MSan/TSan-class checks, or `vmem-ecc` for `$vmem` fault checks) |
| `--cmin` / `--minimize` | off | Corpus minimization / artifact shrinking (libFuzzer `-merge`/`-minimize_crash`, AFL `afl-cmin`/`afl-tmin`) |

- `vetra test` exit statuses: `0` all passed; `4` any failure/timeout; `5` `$vmem`/ECC/`PWR_FAIL` trap inside a test process; `1` compile error; `0` + `W_CLI_NO_TESTS` when nothing matched (unless `--fail-if-empty`).
- Doctests (`--doc`) are discovered from docstring ```vetra fences and are reported under the synthetic module `doc::<item>`.

```vetra
# Worked example: shell out to the CLI from a test, asserting exit class and JSON Lines shape.
$test: "cli_unknown_flag_exits_2_with_json_diag" {
    $var: ProcessOutput out <- $std::process::run_capture("vetra --json check --no-such-flag")?;
    assert_exact(out.status === 2);
    $var: string first <- out.stdout.lines().next().unwrap();
    assert_true(first.contains("\"code\":\"ERR_CLI_001\""));
    assert_true(out.stderr.is_empty());           # --json keeps diagnostics on stdout only
}

$bench: "cli_parse_global_flags"(iterations: 100_000, warmup: 1_000) {
    $var: List[string] argv <- ["vetra", "--profile=$release", "-j", "8", "build", "--", "a", "b"];
    $var: auto parsed <- $std::devtools::cli::CliParser("vetra", "1.0.0", "bench").parse(argv);
    black_box(parsed);
}
```

## 3.5 `vetra translate`, `vetra cache`, `vetra bootstrap`, `vetra completions`
```text
vetra translate <input_file> --lang=<python|c|cpp|rust|go|cuda> [-o out.vtra] [--translate-all]
                [--report=<path>] [--strict] [--map-types=<file>] [--dry-run]
vetra cache --list-translate | --clean-translate | --clean-ckpt-expired
            [--dry-run] [--older-than=<dur>] [--json]
vetra bootstrap [--workspace ./vetra/registrar.pkg.yml] [--verify-sha256] [--cross-arch=x86_64,aarch64]
                [--stage=0|1|2|3] [--keep-stages] [--attest=<out.seal>] [--seed-dir=<dir>]
vetra completions <bash|zsh|fish|powershell|elvish|nushell> [--install] [--prefix=<dir>]
```
- `vetra translate` hands source to the translational engine ([`translational-engine.md`](../engines/translational-engine.md) §2 `$lang:$properties`); unsupported constructs become `TODO(translate)` comments plus an entry in `--report` (JSON), and `--strict` turns any such entry into exit `1`. `-o -` writes to stdout. Translation never executes foreign code.
- `vetra cache --list-translate` lists `.cache/$translate/<hash>/` entries with size and age; `--clean-translate` deletes them (`--dry-run` prints only); `--clean-ckpt-expired` reaps checkpoints past their TTL (`ERR_CLI_022`).
- `vetra bootstrap --stage=N` re-runs only stage `N` of the 6-stage pipeline of [`vetra-asm-self-hosting-bootstrap.md`](../vetra/vetra-asm-self-hosting-bootstrap.md) (stage 0 = assembly seed on x86-64/ARM64); `--verify-sha256` compares `sha256(stage2_vetrac)` with `sha256(stage3_vetrac)` and exits `7` on mismatch (`ERR_BOOT_012`); `--cross-arch` additionally requires x86-64 and AArch64 digests to agree (`ERR_BOOT_014`); `--attest` writes the attestation seal checked by `ERR_BOOT_016`.
- `vetra completions` writes the script to stdout (idempotent); `--install` writes it to the shell's standard completion directory instead (`$XDG_DATA_HOME/bash-completion/completions`, `~/.zfunc`, `~/.config/fish/completions`). Completions are generated from the same `CommandSpec` that drives `--help`, so they cannot drift (clap_complete / `argcomplete` parity).

## 3.6 Utility & Introspection Commands
```text
vetra clean [--package=<m>] [--target-dir=<dir>] [--release|--profile=<name>] [--cache] [--dry-run]
vetra explain <code>                 # E0382, E4001, ERR_CLI_001, ERR_MK_006, ERR_BOOT_012, ...
vetra env [--json] [--list|<VAR>]    # print resolved toolchain environment (rustc --print / python -m sysconfig / go env)
vetra version [--verbose] [--json]
vetra metadata [--format-version=1] [--no-deps] [--filter-platform=<triple>]   # JSON package graph (cargo metadata)
vetra repl [--profile=$dev] [--load=<file.vtra>]
vetra install <pkg_name|--path=<dir>|--git=<url>> [--root=<dir>] [--force] [--bin=<name>]
vetra uninstall <pkg_name> [--root=<dir>]
```
| Command | Behaviour | Parity |
| :--- | :--- | :--- |
| `clean` | Removes `target/` build outputs (or a single package/profile) and, with `--cache`, the translation/IR cache. Never touches `pkg.lock`, vendored sources or checkpoints | `cargo clean`, `make clean`, `mvn clean`, `gradle clean` |
| `explain` | Prints the long explanation, a minimal reproducer and the fix-it for a registry code (`E####`, from `error-handling-and-diagnostics.md`) or a CLI tag; unknown code exits `2` (`ERR_CLI_001`) | `rustc --explain`, `ruff rule`, `clang-tidy --list-checks` |
| `env` | Prints `VETRA_HOME`, cache dir, resolved target/mcpu, `$vmem` tier availability (0..5) and worker-pool size | `go env`, `rustc --print cfg`, `python -m sysconfig` |
| `version --verbose` | Adds commit, build date, LLVM-free backend id, enabled bootstrap stage, host triple and ISA features | `rustc -vV`, `gcc -v`, `java -version` |
| `metadata` | JSON graph with packages, targets, features, resolved dependency edges; schema is versioned by `--format-version` | `cargo metadata`, `mvn dependency:tree -DoutputType=json`, `pip inspect` |
| `repl` | Interactive session on the interpreter/JIT tier ([`interpreter-engine.md`](../engines/interpreter-engine.md)); line editing, history and completion from `$std::devtools::cli::repl` | `python`, `jshell`, `evcxr`, `ghci` |
| `install` / `uninstall` | Installs a package's `$bin` targets into `<root>/bin` (default `$VETRA_HOME/bin`), recording them in `<root>/.install.yml` | `cargo install`, `pipx install`, `go install`, `mvn install` (artifact-level) |

`vetra explain` reads a built-in catalogue generated from the code registry; the catalogue is versioned with the toolchain so that `explain` output never refers to a retired code.

---

# 4. PURE-VETRA CLI DISPATCHER DESIGN (`vetra/cli/src/cli_main.vtra`)

## 4.1 `$CliDispatchFSM` (`$stmac`)
```vetra
$struct: $state_cli_init { $var: argc: int32; }
$struct: $state_cli_parsing { $var: subcmd: string; $var: json_mode: bool; }
$struct: $state_cli_dispatching { $var: handler_id: uint16; }
$struct: $state_cli_completed { $var: exit_code: int32; }
$struct: $state_cli_error { $var: err_code: string; $var: message: string; }

$stmac: ($name <- "CliDispatchFSM"; $model <- finite-state-machines) {
    $states: [$struct:$state_cli_init, $struct:$state_cli_parsing, $struct:$state_cli_dispatching, $struct:$state_cli_completed, $struct:$state_cli_error];
    $init: $struct:$state_cli_init;
    $transition: (from: $state_cli_init, to: $state_cli_parsing, on: trigger);
    $transition: (from: $state_cli_parsing, to: $state_cli_dispatching, on: trigger);
    $transition: (from: $state_cli_dispatching, to: $state_cli_completed, on: trigger);
    $transition: (from: $state_cli_parsing, to: $state_cli_error, on: trigger);
    $transition: (from: $state_cli_dispatching, to: $state_cli_error, on: trigger);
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
    cmd_audit;
    cmd_util;
    completions;
    $std::process;
    $std::fs;
    $std::clib;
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

$fn:"env_or"(string name, string fallback) -> string {
    # Owned copy of the environment value (std-clib c_getenv returns a borrowed view; copy before use).
    $var: Option[StringView] v <- $std::clib::c_getenv(name);
    $ret $if (v.is_some()) { v.unwrap().to_owned() } $else { fallback };
}

$fn:"resolve_global_opts"(auto parsed) -> GlobalCliOpts {
    # Precedence (Section 5.1): explicit flag > __mk_*__ (make/build only) > VETRA_* env > $profiles entry > built-in default.
    $var: GlobalCliOpts o <- GlobalCliOpts();
    o.workspace <- parsed.get_or("workspace", env_or("VETRA_WORKSPACE", o.workspace));
    o.profile   <- parsed.get_or("profile",   env_or("VETRA_PROFILE", "$dev"));
    o.target    <- parsed.get_or("target",    env_or("VETRA_TARGET", "native"));
    o.mcpu      <- parsed.get_or("mcpu",      "native");
    o.threads   <- parse_threads(parsed.get_or("threads", env_or("VETRA_THREADS", "auto")));
    o.json_out  <- parsed.flag("json") || parsed.get_or("message-format", "human") === "json";
    o.sarif_out <- parsed.flag("sarif") || parsed.get_or("message-format", "human") === "sarif";
    o.verbose   <- parsed.count("verbose") - parsed.count("quiet");
    $ret o;
}

# Execution class: ASYNC. `dispatch` runs as the root routine; every subcommand handler it calls returns through the
# Hyper-Async scheduler (spawn/wait, registry fetch, file IO complete via $intr). The only SYNC-GATEs on this path are the
# final process-exit status write and the checkpoint/manifest durability fences owned by the individual subcommands.
$fn:"dispatch"(List[string] args) -> int32 {
    $var: parser = $std::devtools::cli::CliParser("vetra", "1.0.0", "Pure-Vetra Unified Toolchain CLI");
    $var: parsed = parser.parse(args);
    $if (parsed.is_err()) {
        $std::io::eprintln(f"[ERR_CLI_001] {parsed.err_msg()}");
        $ret 2;
    }

    # Resolve global flags through the Section 5.1 precedence chain (CLI > __mk_*__ > env > $profiles > default).
    $var: opts = resolve_global_opts(parsed);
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
        $case "fmt":       { $ret cmd_audit::run_fmt(parsed, opts); }
        $case "lint":      { $ret cmd_audit::run_lint(parsed, opts); }
        $case "doc":       { $ret cmd_audit::run_doc(parsed, opts); }
        $case "test":      { $ret cmd_test_bench::run_test(parsed, opts); }
        $case "bench":     { $ret cmd_test_bench::run_bench(parsed, opts); }
        $case "fuzz":      { $ret cmd_test_bench::run_fuzz(parsed, opts); }
        $case "translate": { $ret cmd_translate::run_translate(parsed, opts); }
        $case "cache":     { $ret cmd_translate::run_cache(parsed, opts); }
        $case "bootstrap": { $ret cmd_compile::run_bootstrap(parsed, opts); }
        $case "completions": { $ret completions::emit(parsed.positional(0)); }
        $case "clean":     { $ret cmd_util::run_clean(parsed, opts); }
        $case "explain":   { $ret cmd_util::run_explain(parsed, opts); }
        $case "env":       { $ret cmd_util::run_env(parsed, opts); }
        $case "version":   { $ret cmd_util::run_version(parsed, opts); }
        $case "metadata":  { $ret cmd_util::run_metadata(parsed, opts); }
        $case "repl":      { $ret cmd_util::run_repl(parsed, opts); }
        $case "install":   { $ret cmd_pkg::run_install(parsed, opts); }
        $case "uninstall": { $ret cmd_pkg::run_uninstall(parsed, opts); }
        $default: {
            # External-subcommand fallback: vetra <x> -> vetra-<x> on $PATH (built-ins already matched above).
            $var: Option[string] ext <- $std::fs::which(f"vetra-{cmd}");
            $if (ext.is_some()) {
                # argv is passed as a list: no shell, no re-joining, so quoting and metacharacters in user arguments are preserved verbatim.
                $var: $list[string] rest <- parsed.trailing_passthrough();
                $var: ExitStatus st <- await $std::process::Command::new(ext.unwrap()).args(rest).status()?;
                $ret st.code_or_signal_exit();
            }
            $std::io::eprintln(f"[ERR_CLI_002] Unknown command: {cmd}");
            $ret 2;
        }
    }
}

# Program entry: `$main` is the single entry point (never `$fn:"main"`); it forwards the process argv to `dispatch`.
$main {
    $ret dispatch($std::process::argv());
}

> **PENDING CONVENTION (R2-A1-03)**: `$std::process::argv()` (process argument vector as `List[string]`) and `ExitStatus.code_or_signal_exit()` (exit code, or `128 + signo`) are not yet defined in the process library; the external-subcommand fallback uses the `Command` builder with an argv list (`args(...)`, `status()`) instead of the shell-based `$std::process::run(string)` helper, which would lose quoting and is injection-prone.

$export: {
    GlobalCliOpts, env_or, resolve_global_opts, dispatch,
    $CliDispatchFSM, $state_cli_init, $state_cli_parsing, $state_cli_dispatching, $state_cli_completed, $state_cli_error
}
```


---

# 5. FLAG RESOLUTION, OUTPUT CONTRACT & COMMAND REFERENCE SUPPLEMENT

## 5.1 Flag Resolution Order
Global flags (Section 1.1) are resolved by `$std::devtools::cli::CliParser` using a single, deterministic precedence chain (highest wins):

| Rank | Source | Notes |
| :-: | :--- | :--- |
| 1 | Explicit command-line flag | `--profile=$release` overrides everything below |
| 2 | `__mk_*__` Phase-0 dunder inside the active `*.vtramk` | Only for `vetra make` / `vetra build`; see [`vetra-makefile-and-build-system.md`](vetra-makefile-and-build-system.md) |
| 3 | `VETRA_*` / `VETRAC_FLAGS` environment variables | Overridden by CLI flags and Phase-0 `__mk_*__`; ignored under `__mk_shell_sandbox__` unless allowlisted |
| 4 | `$profiles` entry in `registrar.pkg.yml` | Selected by `--profile` or `VETRA_PROFILE` |
| 5 | Built-in default (Section 1.1) | e.g. `$dev`, `auto` threads |

- A flag given twice is a parse error (`ERR_CLI_001`, exit `2`) except `-v` / `-vv` (cumulative verbosity) and repeatable list flags (`--cross-arch=a,b`).
- Unknown flags are never silently ignored (parity with `cargo`/`gcc -Werror=unknown-option`, unlike Python `argparse` default prefix-matching which Vetra forbids): they raise `ERR_CLI_001`.
- `--` terminates flag parsing; every following token is forwarded verbatim as `APP_ARGS` (`vetra run`, `vetra debug`, `vetra profile`).

### Normative Environment-Variable Overrides (`GAP-CLI-01`)
| Variable | Equivalent CLI Flag | Semantics & Edge Cases |
| :--- | :--- | :--- |
| `VETRA_PROFILE` | `--profile=<name>` | Selects active build profile (`$dev`, `$release`, `$realtime`, `$size_opt`); invalid name raises `ERR_CLI_001` |
| `VETRA_TARGET` | `--target=<triple>` | Overrides host/default target triple (e.g. `aarch64-unknown-linux-gnu`, `nvptx64-nvidia-cuda`) |
| `VETRA_THREADS` | `-j <N>` / `--threads=<N>` | Positive integer or `auto`; `0` or non-numeric raises `ERR_CLI_001` |
| `VETRAC_FLAGS` | Extra `vetrac` flags | Space-separated flags prepended before explicit CLI flags (quoted tokens supported); disallowed inside `__mk_shell_sandbox__` without `$mk_allow_env("VETRAC_FLAGS")` (`ERR_MK_006`) |
| `VETRA_COLOR` / `NO_COLOR` / `CLICOLOR_FORCE` | `--color=<mode>` | `NO_COLOR` non-empty forces `never` (no-color.org); `CLICOLOR_FORCE` non-zero forces `always`; `VETRA_COLOR` takes `auto\|always\|never`; explicit `--color` still wins |
| `VETRA_HOME` | — | Toolchain root; default `~/.vetra` (`%LOCALAPPDATA%\\Vetra` on Windows). Holds `bin/`, `cache/`, `registry/`, `config.yml` |
| `VETRA_CACHE_DIR` | — | Overrides `$VETRA_HOME/cache` (package, IR and `.cache/$translate` stores) |
| `VETRA_TARGET_DIR` | — | Overrides `./target` output directory (cargo `CARGO_TARGET_DIR`, maven `${project.build.directory}`) |
| `VETRA_OFFLINE` | `--offline` | `1`/`true` enables offline mode |
| `VETRA_LOG` | `-v` / `-vv` | `error\|warn\|info\|debug\|trace` or per-module filter `vetra::pkg=debug,vetra::lint=trace` (`RUST_LOG`/`env_logger` parity) |
| `VETRA_REGISTRY_TOKEN` / `VETRA_REGISTRY_TOKEN_<NAME>` | `vetra pkg login` | Registry credential; never echoed, never written to `pkg.lock`, redacted from `--json` and `-vv` traces |
| `VETRA_WORKSPACE` | `--workspace` | Default workspace path |
| `VETRA_EDITOR` / `PAGER` | — | Used by `vetra doc --open` (browser from `BROWSER`) and long `--help`/`--explain` output |

## 5.2 Output Contract (`stdout` / `stderr` / `--json` / `--sarif`)
| Stream | Content | Rule |
| :--- | :--- | :--- |
| `stdout` | Command result data (`vetra pkg tree`, `vetra doc --open` URL, `vetra completions` script, `vetra translate -o -`) | Machine-parsable; never mixed with diagnostics |
| `stderr` | Diagnostics, progress, `[ERR_CLI_xxx]` lines, `-v` telemetry | Rendered per `--color` |
| `--json` | One JSON object per line (JSON Lines) on `stdout` for every diagnostic | Schema: `code`, `severity`, `message`, `file`, `line`, `col`, `help` |
| `--sarif` | One SARIF v2.1.0 document written at command end | Mutually composable with `--json`; SARIF goes to `--sarif-out` path or `stdout` if omitted |

```vetra
$fn:"json_escape"(string raw) -> string {
    $var: string out <- "";
    for (ch in raw.chars()) {
        $switch (ch.code()) {                    # compare code points; no char literals needed
            $case 0x22: { out += "\\\""; }          # "  -> \"
            $case 0x5C: { out += "\\\\"; }          # \  -> \\
            $case 0x0A: { out += "\\n"; }
            $case 0x09: { out += "\\t"; }
            $default: {
                $if (ch.code() < 0x20) { out += f"\\u{ch.code():04x}"; } $else { out.push(ch); }
            }
        }
    }
    $ret out;
}

$fn:"emit_diagnostic_line"(GlobalCliOpts opts, string code, string message) -> void {
    $if (opts.json_out) {
        # JSON Lines on stdout; every string value is escaped (RFC 8259) so a message containing quotes cannot corrupt the stream.
        $std::io::println(f"{{\"code\":\"{json_escape(code)}\",\"severity\":\"error\",\"message\":\"{json_escape(message)}\"}}");
    } $else {
        $std::io::eprintln(f"[{code}] {message}");
    }
}
```

## 5.3 Exit-Code Mapping by Command Group
| Command Group | Possible Exit Codes | Typical Triggering Diagnostic |
| :--- | :--- | :--- |
| `vetra make` / `build` / `vetrac compile` | `0`, `1`, `2`, `3`, `7` | `E0801`–`E0810`, `ERR_MK_*`, `ERR_CLI_004` |
| `vetra check` / `lint` / `fmt --check` | `0`, `1`, `2` | `E4001`, `ERR_MOD_501`, `E0382` |
| `vetra test` / `bench` / `fuzz` | `0`, `2`, `4`, `5` | Assertion failure, baseline regression, `$vmem` ECC trap |
| `vetra run` / `exec` | `0`, application exit code, `5`, `6` | Forwarded from the program's `$main` return value, else runtime trap |
| `vetra load_from checkpoint` / `checkpoint` | `0`, `6` | `ERR_CLI_019`–`ERR_CLI_030` |
| `vetra bootstrap` | `0`, `1`, `7` | `ERR_BOOT_012` |
| `vetra pkg *` | `0`, `2`, `3`, `8` | Missing `registrar.pkg.yml`, lockfile mismatch (`--frozen-lockfile`) |
| `vetra fmt --check` / `lint --deny-warnings` / `doc --test` | `0`, `1`, `9`, `11` | Format diff, deny-level lint hit, doctest failure |
| `vetra fuzz` | `0`, `10`, `5` | Crash artifact written / `$vmem` ECC trap during fuzzing |
| `vetra clean` / `explain` / `env` / `version` / `metadata` / `repl` / `install` / `uninstall` / `completions` | `0`, `2`, `3`, `8` | `ERR_CLI_001` on unknown code/shell, `ERR_CLI_035` for `install` conflicts |

- Exit code of `vetra run` is the `int32` returned by the user's `$main` / `main` truncated to `0`–`127`; values `128`+ are reserved for POSIX signal termination (`128 + signo`), identical to the C/`bash` convention.
- **Abort-Panic & Hardware-Trap Exit Status (`GAP-CLI-02`)**: A `$panic` compiled with `-C panic=abort` (`UD2` on x86-64, `UDF` on ARM64) is bridged by `$std::errors` / `$std::interrupts` (`IsrErrorBridge`) to `SIGABRT` (`signo = 6`), producing exit code **`134`** (`128 + SIGABRT`). Other fatal hardware traps follow `128 + signo` (`SIGILL` -> `132`, `SIGFPE` -> `136`, `SIGSEGV` -> `139`).

## 5.4 Command Reference Supplement
| Command | Purpose | Closest Analogue (C / C++ / Python / Rust / Java) |
| :--- | :--- | :--- |
| `vetra make` | Evaluate `.vtramk` DAG | `make` / `cmake --build` / `python -m build` / `cargo build` / `mvn package` |
| `vetra build` / `vetrac compile` | Compile sources to artifacts | `cc` / `c++` / `py_compile` / `rustc` / `javac` |
| `vetrac emit-ir` / `emit-asm` | Dump SSA IR / assembly | `cc -S` / `-emit-llvm` / `dis` / `--emit=asm,llvm-ir` / `javap -c` |
| `vetra check` | Front-end + borrow-check, no codegen | `cc -fsyntax-only` / `clang-tidy` / `mypy` / `cargo check` / `javac -proc:none` |
| `vetra fmt` | Canonical formatter | `clang-format` / `clang-format` / `black` / `rustfmt` / `google-java-format` |
| `vetra lint` | Static linter | `cppcheck` / `clang-tidy` / `ruff` / `clippy` / `checkstyle` |
| `vetra doc` | API documentation | `doxygen` / `doxygen` / `pydoc` / `rustdoc` / `javadoc` |
| `vetra test` / `bench` / `fuzz` | Test, benchmark, fuzz | `ctest` / `gtest`, `benchmark` / `pytest` / `cargo test/bench/fuzz` / `junit`, `jmh` |
| `vetra pkg *` | Dependency management | `vcpkg`, `conan` / same / `pip` / `cargo` / `maven`, `gradle` |
| `vetra completions` | Shell completion scripts | — / — / `argcomplete` / `cargo completions` / — |
| `vetra translate` | Foreign source → `.vtra` | `c2rust` style tools |
| `vetra clean` | Remove build outputs | `make clean` / `cmake --build . --target clean` / `pip cache purge` (cache) / `cargo clean` / `mvn clean` |
| `vetra explain` | Long-form diagnostic text | `man 3 errno` / `clang --help` / `python -m pydoc` / `rustc --explain` / `javac -X` |
| `vetra metadata` | Machine-readable package graph | `cmake --graphviz` / `pipdeptree --json` / `cargo metadata` / `mvn dependency:tree` |
| `vetra repl` | Interactive interpreter | `cling` / `python` / `evcxr` / `jshell` |
| `vetra install` | Install a binary package | `make install` / `pipx install` / `cargo install` / `mvn install` |

## 5.5 Worked Example: Strict CI Gate (pure Vetra build script)
```vetra
$pkg: "ci-gate";
$import: {
    $std::io;
    $std::process;
}

$fn: main(args: List[string]) -> int32 {
    $var: steps: List[string] = ["check --all --strict-phase0 --strict-stmac", "lint --deny-warnings", "fmt --check", "test --all --coverage", "bench --baseline=main"];
    for ($var: u32 i <- 0; i < steps.len(); i++) {
        $var: int32 rc = $std::process::run(f"vetra --json {steps[i]}");
        $if (rc != 0) {
            $std::io::eprintln(f"[CI] step failed (exit {rc}): vetra {steps[i]}");
            $ret rc;
        }
    }
    $ret 0;
}

$export: { main }
```

- **Process-Spawn Signature Alignment (`GAP-CLI-05`)**: `$std::process::run(cmd: string) -> int32` and `$std::process::run_capture(cmd: string) -> Result[ProcessOutput, ProcessError]` are canonically specified in [`std-process-library.md`](../std/systems/std-process-library.md) (§2).

## 5.6 Testing the CLI
- **Argument-parser tests**: table-driven cases for every flag in 1.1, including duplicate, unknown, and `--` forwarding (`ERR_CLI_001`, exit `2`).
- **Exit-code tests**: each row of 1.2 must have at least one `vetra test` case asserting the exact status.
- **Golden diagnostics**: `--json` output for `E0801`–`E0810` fixtures is compared byte-for-byte; `--sarif` output validated against the SARIF 2.1.0 schema.
- **Completions tests**: `vetra completions <shell>` output must be idempotent and must list every command in Section 2.

- **Package-command tests**: `pkg add` round-trip leaves comments/ordering in `registrar.pkg.yml` unchanged except for the added key; `pkg sync --frozen-lockfile` exits `3` after a manual manifest edit; `--offline` against an empty cache exits `8`; `pkg tree --format=json` validates against the `metadata` schema.
- **Determinism tests**: `vetra --json check` over the same tree twice produces byte-identical output (diagnostics are sorted by `(file, line, col, code)`, not by completion order of parallel workers).
- **Signal tests**: `SIGINT` during `vetra test` cancels via `CancelToken`, flushes partial JUnit/SARIF, exits `130`; `SIGPIPE` on a closed `stdout` (`vetra pkg tree | head -1`) exits `0` silently (no `EPIPE` message), as `cargo`/`git` do.

## 5.7 Cross-Platform Notes
- Paths in flags accept `/` on all platforms; on Windows `\` is accepted and normalized before workspace resolution.
- ANSI color falls back to `never` automatically when `stderr` is not a TTY and `--color auto` is in effect.
- `-j auto` resolves to hardware concurrency reported by `$tc`; in containers it honors cgroup CPU quotas.
- On Windows, `vetra completions powershell` emits a `Register-ArgumentCompleter` script; `vetra run` forwards `CTRL_C_EVENT` as `SIGINT` to the child and reports `STATUS_CONTROL_C_EXIT` (`0xC000013A`) as exit `130`; console UTF-8 is enabled (`SetConsoleOutputCP(65001)`) before the first diagnostic is written.
- Command-line length: `vetra` never builds a single shell string for child processes internally (arguments are passed as an `argv` array to `$std::process`); the `run(f"...")` helper used in the CI-gate example is for brevity only and is subject to the host's `ARG_MAX` (`getconf ARG_MAX`, 32 767 characters for `cmd.exe`).
- Environment passed to children is the sanitized environment of the active profile: `$release` and `$bootstrap` strip `LD_PRELOAD`, `DYLD_*` and `PYTHON*`-style injection variables unless allow-listed (`$mk_allow_env`).

---

# 6. EXTENDED REFERENCE: UPSTREAM TOOL PARITY, CONFIG LAYERS, DIAGNOSTICS & TESTING

## 6.1 Upstream Command Parity Matrix
Triage of the public command surface of the upstream toolchains against `vetra`. Rows with "Not provided" state why.

| Task | cargo / rustc | gcc / clang / make / cmake | python / pip / pytest | mvn / gradle / javac | go | gdb / lldb / valgrind / perf | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| New project | `cargo new/init` | `cmake -S . -B build` (no scaffolder) | `python -m venv`, `poetry new`, `pip install cookiecutter` | `mvn archetype:generate`, `gradle init` | `go mod init` | — | `vetra new` / `vetra init` |
| Build | `cargo build [--release]` | `make`, `cmake --build`, `cc` | `python -m build`, `pip wheel` | `mvn package`, `gradle build`, `javac` | `go build` | — | `vetra build`, `vetra make`, `vetrac compile` |
| Type/syntax check only | `cargo check` | `cc -fsyntax-only` | `mypy`, `python -m py_compile` | `javac -proc:none` | `go vet` | — | `vetra check` |
| Run | `cargo run` | `./a.out` | `python file.py` | `java`, `mvn exec:java`, `gradle run` | `go run` | — | `vetra run`, `vetra exec` |
| Test | `cargo test` | `ctest` | `pytest`, `unittest` | `mvn test`, `gradle test` | `go test` | — | `vetra test` |
| Benchmark | `cargo bench` | Google Benchmark | `pytest-benchmark`, `timeit` | JMH | `go test -bench` | `perf stat` | `vetra bench` |
| Fuzz | `cargo fuzz` | `libFuzzer`, `afl++` | `atheris`, `hypothesis` | Jazzer | `go test -fuzz` | — | `vetra fuzz` |
| Format | `cargo fmt` | `clang-format` | `black`, `ruff format` | `google-java-format`, `spotless` | `gofmt` | — | `vetra fmt` |
| Lint | `cargo clippy` | `clang-tidy`, `cppcheck` | `ruff`, `pylint`, `flake8` | `checkstyle`, `spotbugs`, `errorprone` | `staticcheck` | — | `vetra lint` |
| Docs | `cargo doc` | `doxygen` | `pydoc`, `sphinx` | `javadoc` | `go doc` | — | `vetra doc` |
| Add / remove dep | `cargo add/remove` | `vcpkg add port`, `conan install` | `pip install/uninstall`, `poetry add` | edit `pom.xml` / `gradle` | `go get` | — | `vetra pkg add/remove` |
| Lock / update | `cargo update` | `conan lock create` | `pip-compile`, `poetry lock` | `mvn versions:*`, `gradle --write-locks` | `go get -u`, `go mod tidy` | — | `vetra pkg update/sync` |
| Dependency graph | `cargo tree` | `cmake --graphviz` | `pipdeptree` | `mvn dependency:tree`, `gradle dependencies` | `go mod graph` | — | `vetra pkg tree` / `why` |
| Vulnerability audit | `cargo audit` | — | `pip-audit`, `safety` | `dependency-check` | `govulncheck` | — | `vetra pkg audit` |
| Publish | `cargo publish` | — | `twine upload` | `mvn deploy` | tag + proxy | — | `vetra pkg publish` |
| Vendor / hermetic | `cargo vendor` | `conan --build=missing` | `pip download`, `pip install --no-index` | `mvn dependency:go-offline` | `go mod vendor` | — | `vetra pkg vendor/fetch` + `--offline` |
| Clean | `cargo clean` | `make clean` | `pip cache purge` | `mvn clean` | `go clean` | — | `vetra clean` |
| Explain a diagnostic | `rustc --explain E0382` | — | `ruff rule` | — | — | — | `vetra explain` |
| Metadata | `cargo metadata` | `compile_commands.json` | `pip inspect` | `mvn help:effective-pom` | `go list -json` | — | `vetra metadata`; `vetrac --emit=compile-commands` |
| Install binary | `cargo install` | `make install` | `pipx install` | — | `go install` | — | `vetra install` |
| Debugger | — | — | `pdb` | `jdb` | `dlv` | `gdb`, `lldb`, `rr` | `vetra debug` (TTD built in; DAP via `--dap`) |
| Profiler | `cargo flamegraph` | `perf`, `gprof` | `cProfile` | JFR | `pprof` | `perf record`, `valgrind --tool=callgrind` | `vetra profile` |
| Sanitizers | `RUSTFLAGS=-Zsanitizer` | `-fsanitize=address,undefined,thread` | — | — | `-race` | `valgrind memcheck` | `vetra fuzz --sanitizer`, `vetra test --vmem-ecc-inject`, `--sched-fuzz` |
| Cross compile | `--target` | `-target`, toolchain files | cibuildwheel | — | `GOOS/GOARCH` | — | `--target`, `--mcpu`, `--cross-arch` |
| REPL | `evcxr` (3rd party) | `cling` | `python` | `jshell` | `gore` (3rd party) | — | `vetra repl` |
| Shell completion | `rustup completions` | `bash-completion` | `argcomplete` | — | `go completion` (cobra) | — | `vetra completions` |
| Not provided: Python virtual environments (`venv`), JVM `jlink/jpackage`, `go work` multi-module (use workspace `$members`), Gradle daemon, `pip install -e` editable installs (use `--path` dependencies), Maven profiles (`-P`; use `--profile`/`$profiles`), `cmake -D` cache variables (use `--config key=value`) | | | | | | | N-A: single manifest + deterministic lock; no ambient interpreter/VM environment |

## 6.2 Configuration Layers & `config.yml`
Configuration (as distinct from flags/env, Section 5.1) merges, lowest to highest priority: built-in defaults < `$VETRA_HOME/config.yml` (user) < `<workspace>/.vetra/config.yml` (project, committed) < `registrar.pkg.yml` `$profiles` < `VETRA_*` env < explicit flags / `--config key=value`. Merging is key-wise for maps, replace for lists, and `+key:` prefix appends to a list (`+registries: [...]`).

| Key | Type | Default | Meaning |
| :--- | :--- | :--- | :--- |
| `build.jobs` | `u32 \| auto` | `auto` | Same as `--threads` |
| `build.target_dir` | path | `target` | Output root |
| `build.incremental` | bool | `true` in `$dev` | Content-hash keyed incremental cache (never mtime-based) |
| `net.offline` | bool | `false` | As `--offline` |
| `net.retries` | `u32` | `3` | Registry retry count (exponential backoff `250ms * 2^n`, cap `8s`, jitter `+-20%`) |
| `net.timeout` | duration | `30s` | Per-request deadline (`Deadline` of the registry client) |
| `net.http_proxy` | URL | env `HTTPS_PROXY` | Registry/git proxy |
| `registries.<name>.index` | URL | official registrar | Registry index URL |
| `registries.<name>.key` | base64 | pinned | Registry Ed25519 index-signing public key |
| `term.color` | `auto\|always\|never` | `auto` | As `--color` |
| `term.progress` | `auto\|always\|never` | `auto` | Progress bars (disabled when not a TTY or when `--json`) |
| `lint.level.<rule>` | `allow\|warn\|deny\|forbid` | per rule | Same lattice as `vetra lint` |
| `fmt.indent` | `u8` | `4` | Spaces per indent (must stay `4` for the canonical `$release` gate) |
| `test.timeout` | duration | `60s` | Default `--timeout` |
| `cache.max_size` | size | `10GiB` | `vetra pkg cache gc` threshold |
| `alias.<name>` | string | none | `alias.b: "build --profile=$release"` (cargo alias parity); cannot shadow built-ins |

An unknown key is `W_CLI_UNKNOWN_CONFIG` (warning) in `.vetra/config.yml`, error (`ERR_CLI_001`) via `--config`.

```vetra
# Worked example: key-wise merge of two config layers with the "+key" list-append rule.
$struct: CfgLayer { $var: $dict[string, Any] kv; }

$fn:"merge_layers"(CfgLayer low, CfgLayer high) -> CfgLayer {
    $var: CfgLayer out <- low;
    for ((k, v) in high.kv) {
        $if (k.starts_with("+")) {
            # "+key" appends to the list already present under "key"
            $var: string base <- k.slice(1, k.len());
            $var: List[Any] merged <- [];
            $if (out.kv.contains(base)) { merged <- out.kv.get(base).unwrap().as_list(); }
            merged.extend(v.as_list());
            out.kv.insert(base, Any::from(merged));
        } else if (v.is_map() && out.kv.contains(k) && out.kv.get(k).unwrap().is_map()) {
            # maps merge key-wise, recursively
            $var: CfgLayer inner <- merge_layers(CfgLayer { kv: out.kv.get(k).unwrap().as_map() }, CfgLayer { kv: v.as_map() });
            out.kv.insert(k, Any::from(inner.kv));
        } $else {
            out.kv.insert(k, v);          # scalars and lists replace
        }
    }
    $ret out;
}

$test: "config_merge_append_and_replace" {
    $var: CfgLayer a <- CfgLayer { kv: {"registries": Any::from(["a"]), "build.jobs": Any::from(4)} };
    $var: CfgLayer b <- CfgLayer { kv: {"+registries": Any::from(["b"]), "build.jobs": Any::from(8)} };
    $var: CfgLayer m <- merge_layers(a, b);
    assert_exact(m.kv.get("registries").unwrap().as_list().len() === 2);
    assert_exact(m.kv.get("build.jobs").unwrap().as_int() === 8);
}
```

## 6.3 Diagnostics Schema (`--json` / `--sarif`)
JSON Lines record (`--json`), one object per diagnostic, keys always emitted in this order:
`code` (registry code `E####` or tag), `severity` (`error|warning|note|help`), `message`, `file`, `line`, `col`, `end_line`, `end_col`, `help` (optional fix-it text), `fixits` (array of `{file, start, end, replacement, applicability}` with `applicability in machine-applicable|maybe-incorrect|has-placeholders`), `related` (array of `{file,line,col,message}`), `rule` (lint rule id or `null`), `package`, `target`. `--message-format=short` prints `file:line:col: severity[code]: message` (gcc `-fdiagnostics-format=text` / `-fno-diagnostics-show-caret` parity). SARIF mapping: `code` -> `result.ruleId`; `severity` -> `result.level` (`error`/`warning`/`note`); `file/line/col` -> `physicalLocation.region`; `fixits` -> `result.fixes[]`; each registry code appears once in `tool.driver.rules[]` with the `vetra explain` text as `fullDescription`.

Streams: with `--json`, **no** non-JSON text is written to `stdout` (progress goes to `stderr` and is suppressed when `stderr` is not a TTY); a final record `{"event":"summary","errors":N,"warnings":M,"exit":K}` is always the last line so consumers can detect truncation.

## 6.4 Registered CLI Diagnostic Tags (this document's range)
Complete tag ranges across the three CLI docs: `ERR_CLI_001`–`003` flags/commands/manifest ([`vetra-makefile-and-build-system.md`](vetra-makefile-and-build-system.md) §5), `004`–`018` build/make, `019`–`032` run/debug/checkpoint ([`vetra-debug-execute-and-checkpoint-cli.md`](vetra-debug-execute-and-checkpoint-cli.md) §5), and the following, allocated by this document (`033`–`060`; `045`–`060` reserved for future project/pkg commands and must not be reused):

| Tag | Condition | Exit |
| :--- | :--- | :-: |
| `ERR_CLI_033` | Invalid package/project name (reserved `$`-keyword, dunder-shaped name, bad characters, length > 64) | `2` |
| `ERR_CLI_034` | `vetra new` target directory exists and is non-empty | `2` |
| `ERR_CLI_035` | `vetra install` binary-name collision without `--force`, or `uninstall` of a package not in `.install.yml` | `2` |
| `ERR_CLI_036` | `vetra fmt`/`lint --fix` refused: dirty working tree without `--allow-dirty` | `2` |
| `ERR_CLI_037` | `vetra pkg publish` rejected: path-only dependency, missing `$license`, or dirty tree without `--allow-dirty` | `3` |
| `ERR_CLI_038` | `vetra pkg add` version requirement unsatisfiable (no version matches `^req` in any registry index) | `3` |
| `ERR_CLI_039` | `vetra pkg audit` advisory at or above `--deny` severity | `1` |
| `ERR_CLI_040` | Registry unreachable after `net.retries` attempts | `8` |
| `ERR_CLI_041` | `--offline`: required package missing from cache | `8` |
| `ERR_CLI_042` | `--locked`/`--frozen`: `pkg.lock` would change | `3` |
| `ERR_CLI_043` | Registry/index signature or archive content-hash mismatch | `8` |
| `ERR_CLI_044` | Archive extraction rejected (path traversal, absolute path, symlink escape, decompression bomb ratio > 1000:1) | `8` |

## 6.5 Edge Cases & Normative Behaviours
1. **Workspace discovery**: with no `--workspace`, the CLI searches `registrar.pkg.yml` in the current directory and then every ancestor up to the filesystem root or the first directory containing a `.git`/`.vetra-root` marker; not found is `ERR_CLI_003` / exit `3`.
2. **Duplicate flags** across `--flag` and `VETRA_*` are not duplicates: env is a lower layer. Two occurrences of the same CLI flag are `ERR_CLI_001` (Section 5.1).
3. **Abbreviations**: long-option prefix abbreviation (`--prof` for `--profile`) is rejected (Python `argparse allow_abbrev` is disabled); only the documented short flags exist.
4. **Argument files**: `@file` expansion (gcc/javac `@argfile`) is supported **only** as the sole argument form `vetra @args.txt` (one argument per line, `#` comments); mixed use is `ERR_CLI_001`.
5. **Non-UTF-8 arguments** (Unix): preserved as `bytes`-backed `OsString`; only flags whose value must be text (`--profile`, `--target`) reject them (`ERR_CLI_001`).
6. **Concurrency**: two concurrent `vetra pkg sync` in one workspace serialise through an advisory lock file `target/.vetra-lock` (`flock`/`LockFileEx`); the loser waits with a `Deadline` of `net.timeout` and prints "Blocking waiting for file lock" at `-v`.
7. **Determinism**: given identical `pkg.lock`, sources, `--profile`, `--target`, `--mcpu` and toolchain version, `vetra build` output is bit-identical (timestamps zeroed, canonical symbol/section order — the same property enforced by bootstrap `Stage 2 == Stage 3`).
8. **Interrupt handling**: the first `SIGINT`/`SIGTERM` requests cooperative cancellation (`CancelToken`, `$intr` top-half ISR ack is the only `SYNC-GATE`); a second `SIGINT` within 2 s aborts with exit `130` without waiting for cleanup.
9. **Resource limits**: command handlers allocate in `$vmem.$tier2_dram` by default; `vetra build --profile=$bootstrap` is restricted to the Stage-0/Stage-1 arena budget (`ERR_BOOT_002`); `--vmem-tier=N` caps *residency*, it does not change correctness.

## 6.6 Cross-Language Mapping (Reference Only)
| Python (`argparse`/`click`/`typer`) | Rust (`clap`) | Java (`picocli`) | C (`getopt_long`) | Vetra |
| :--- | :--- | :--- | :--- | :--- |
| `parser.add_argument("--x", type=int)` | `#[arg(long)] x: i32` | `@Option(names="--x") int x` | `{"x", required_argument, 0, 'x'}` | `$@Arg(long: "x")` on a `$struct` field (`$std::devtools::cli`) |
| subparsers | `#[derive(Subcommand)]` | `@Command(subcommands=...)` | manual `argv[1]` switch | `$@Subcommand` / `$switch (cmd)` as in Section 4.2 |
| `allow_abbrev=False` | default (no abbreviation) | `abbreviatedOptionsAllowed=false` | `getopt_long` abbreviates by default | always disabled |
| `exit(2)` on usage | exit `2` | exit `2` (`ExitCode.USAGE`) | `exit(EXIT_FAILURE)` | exit `2` |
| `sys.exit(code)` | `std::process::exit` | `System.exit` | `exit()` | `$ret int32` from `main`; no `exit` that skips `$defer`/destructors |

## 6.7 Gaps Logged for This Document
> **PENDING CONVENTION (R2-A1-01)**: the CLI application's own `ERR_CLI_*` / `ERR_MK_*` / `ERR_BOOT_*` tags have no registry band; they are specified as string tags. Proposed: allocate `E9230..E9269` (toolchain engines band `E9200-E9299`) for a `$enum: VetraCliTag` with `@error_band("E9230..E9269")` so `--json` can emit a numeric `error_id` next to the tag. Until allocated, tags remain strings and `CliError` (`E10540..E10559`) remains the library-level enum.

> **PENDING CONVENTION (R2-A1-02)**: `$std::devtools::cli::CliParser` accessors used in the dispatcher (`get_or`, `flag`, `count`, `trailing_passthrough`) and `$std::fs::which` are used with the signatures shown here; the library spec should add them to its `ParsedMatches` listing. This is a library alignment, not a language change.

## 6.8 Benchmarks & Platform Notes
- **Startup**: `vetra --version` budget `<= 3 ms` cold on x86-64/ARM64 (single static image, no dynamic loader work, no registry access); `vetra check` on a warm incremental cache `<= 50 ms` for an unchanged 1 000-file workspace (content-hash short circuit, `ASYNC` directory walk).
- **Parallel diagnostics ordering**: workers produce diagnostics into per-worker `$chan` rings merged by a deterministic `(file, line, col, code)` sort before printing, so `-j 1` and `-j 64` print identical output.
- **x86-64 / ARM64**: no ISA-specific CLI behaviour except `--mcpu` validation tables; CLI binaries are built with `$profile=$release` and the seed-compatible subset required by the bootstrap pipeline.
- **GPU/TPU targets** (`nvptx64`, `spirv64`, `vetra-mpu-v1`): `vetra run` requires the matching runtime; `vetra check`/`build` work without device hardware, and `vetra test` on such targets marks device tests `ignored` (reported, not failed) when no device is present.
