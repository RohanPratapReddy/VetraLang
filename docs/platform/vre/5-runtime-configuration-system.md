# VRE RUNTIME CONFIGURATION SYSTEM (`vre.yml`, `limits.yml`, `logging.yml`, `modules.yml`)

- **NOTE**: The documents define one configuration mechanism for the toolchain: layered `config.yml` files with key-wise merge, `+key` list append, `--config key=value` overrides and a closed key catalog ([`../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 6.2), plus the `registrar.pkg.yml` `$profiles` of the package manager. The VRE **reuses that mechanism** and adds runtime key families. No second configuration language is introduced. A "senconf-like" separate daemon-style configuration service is not defined by any Vetra document and is not part of the VRE.
- Status words: **DOCUMENTED**, **IMPLEMENTED**, **DESIGN**, **PENDING CONVENTION** as in [`1-runtime-contents-and-installed-layout.md`](1-runtime-contents-and-installed-layout.md).
- Analogue: JVM `conf/` (`java.security`, `logging.properties`, `net.properties`), `JAVA_TOOL_OPTIONS`, `-XX:Flags=.hotspotrc`.

---

## Table of Contents

1. [Principles](#1-principles)
2. [Files and Layers](#2-files-and-layers)
3. [Merge Semantics](#3-merge-semantics)
4. [Key Catalog: `vre.yml`](#4-key-catalog-vreyml)
5. [Key Catalog: `limits.yml`](#5-key-catalog-limitsyml)
6. [Key Catalog: `logging.yml`](#6-key-catalog-loggingyml)
7. [Key Catalog: `modules.yml`](#7-key-catalog-modulesyml)
8. [Inherited Keys of the Unified CLI](#8-inherited-keys-of-the-unified-cli)
9. [Validation and Unknown Keys](#9-validation-and-unknown-keys)
10. [Flag, Variable and Key Equivalence Table](#10-flag-variable-and-key-equivalence-table)
11. [Reload Semantics](#11-reload-semantics)
12. [Typed Access From Programs](#12-typed-access-from-programs)
13. [Worked Examples](#13-worked-examples)
14. [Pending Conventions](#14-pending-conventions)
15. [Cross-Links](#15-cross-links)

---

# 1. Principles

| # | Principle | Consequence |
| :-: | :--- | :--- |
| 1 | One mechanism | all runtime configuration is YAML in the same layer stack as the toolchain; the launcher never invents a parallel file format |
| 2 | Closed catalog | every key is listed in this file; unknown keys warn (`W_CLI_UNKNOWN_CONFIG`) in files and fail with `ERR_CLI_BAD_FLAG` through `--config` (CLI rule) |
| 3 | Deterministic | no key depends on time, host name or absolute path, so the same layers give the same effective configuration |
| 4 | Restrict-only above the ceiling | security keys can be tightened by higher layers but not relaxed (launcher file Section 6.2) |
| 5 | Content-hash, never mtime | caches keyed by content (CLI: "Content-hash keyed incremental cache (never mtime-based)") |
| 6 | Immutable installation | `conf/` files are defaults; operator changes go to layer 1 copies marked `config` in `release.sums` or to layers 2-6 |
| 7 | Introspectable | `vre config list`, `vre config get KEY` and `vre run --print-config` show every effective key with its source layer |

---

# 2. Files and Layers

| File | Layer 1 location (system) | Purpose | Keys section |
| :--- | :--- | :--- | :--- |
| `vre.yml` | `conf/vre.yml` | engine behavior, execution tiers, scheduler, state directories, verification | Section 4 |
| `limits.yml` | `conf/limits.yml` | memory and resource limits | Section 5 |
| `logging.yml` | `conf/logging.yml` | logs, diagnostics, crash dumps, telemetry | Section 6 |
| `modules.yml` | `conf/modules.yml` | module path, package roots, registries, loading modes | Section 7 |
| `policy/*.yml` | `conf/policy/` | capability grants, trust, sandbox profiles, native allow-list | [`6-memory-limits-security-policy-and-diagnostics.md`](6-memory-limits-security-policy-and-diagnostics.md) |
| `config.yml` | `$VETRA_HOME/config.yml` | user layer (CLI keys plus any VRE key) | Sections 4-8 |
| `.vetra/config.yml` | project | project layer | Sections 4-8, restricted for security keys |

The four runtime files are separate only for readability and for packaging (a container image may ship `limits.yml` alone). Logically they form one namespace of dotted keys: `vre.yml` holds `engine.*`, `sched.*`, `state.*`, `verify.*`, `time.*`, `ssl.*`, `net.*` and the inherited CLI keys; `limits.yml` holds `limits.*`; `logging.yml` holds `log.*`, `crash.*`, `diag.*`; `modules.yml` holds `modules.*`, `registries.*`, `loading.*`.

---

# 3. Merge Semantics

Taken unchanged from the CLI document Section 6.2:

1. layers merge lowest to highest priority; maps merge key-wise and recursively;
2. scalars and plain lists **replace**;
3. a key spelled `+key` **appends** to the list already under `key`;
4. `alias.*` cannot shadow built-in command names (CLI rule, irrelevant to the runtime but kept to keep one parser);
5. a value from `--config key=value` is parsed as a YAML scalar or flow value.

The worked merge example in the CLI document (`merge_layers`) is the reference implementation of rules 1-3; the VRE ships the same code in `$std::devtools::cli` (the standard CLI library, [`../std/devtools/std-devtools-cli-library.md`](../../std/devtools/std-devtools-cli-library.md)) and does not fork it.

---

# 4. Key Catalog: `vre.yml`

Types: `u32`, `bool`, `size` (`512M`, `2G`, `10GiB`), `duration` (`250ms`, `30s`, `7d`), `path`, `enum`, `list`.

## 4.1 Engine and Execution

| Key | Type | Default | Meaning |
| :--- | :--- | :--- | :--- |
| `engine.mode` | enum `ast\|bytecode\|baseline\|tiered` | `tiered` where built, else `bytecode` | highest tier allowed; the VVM evaluation modes (`EvalMode`); equals `--mode` |
| `engine.jit` | bool | `true` where built | `false` disables Tier 2 and Tier 3; equals `--jit=on\|off` |
| `engine.tier_thresholds` | `u32:u32` | `1000:10000` | the `$t1_to_t2` and `$t2_to_t3_osr` thresholds, the VVM launcher default of `--tierup`; the compiler-document semantics `2:1000:100000` are selected by `engine.tier_preset: compiler` (VVM architecture conflict #9) |
| `engine.tier_preset` | enum `interpreter\|compiler` | `interpreter` | selects the threshold semantics |
| `engine.osr` | bool | `true` | allow on-stack replacement between tiers |
| `engine.boot_image` | enum `auto\|off` | `auto` | use `lib/boot/boot.vimg` when valid |
| `engine.profile_hints` | bool | `true` | read and write `ICHINTS`/`OSRMAP` hints in the profile cache |
| `engine.deterministic` | bool | `false` | force the single-worker deterministic scheduler and Tier 1 only (for replay and tests; the VVM determinism contract) |
| `engine.strict_traps` | bool | `true` | exact traps (never relaxed in production) |

## 4.2 Scheduler and Hardware

| Key | Type | Default | Meaning |
| :--- | :--- | :--- | :--- |
| `sched.threads` | `u32\|auto` | `auto` | `$worker_pool` size; same as `build.jobs`/`--threads` semantics |
| `sched.clones` | `u32\|auto` | `auto` | worker clones; integer in `1..=1024` |
| `sched.coexec` | list of `cpus\|gpus\|mpus\|auto` | `auto` | co-execution devices |
| `sched.tc_qos` | `u8:u8:u8` | `60:25:15` | `$tc` ring weights; sum `100` |
| `sched.vmem_host_ctrl` | enum `singleton` | `singleton` | attach to the host `$vetra_host_ctrl` (collision guard `E8310`) |
| `hw.ecc` | enum `off\|secded\|secded+crc32c\|rs-parity` | `secded+crc32c` | ECC mode; `off` only in a development policy profile |

## 4.3 State Directories

| Key | Type | Default | Meaning |
| :--- | :--- | :--- | :--- |
| `state.cache_dir` | path | `var/cache` (or `VETRA_CACHE_DIR`) | verified-module and profile caches |
| `state.log_dir` | path | `var/log` | log files |
| `state.crash_dir` | path | `var/crash` | crash dumps |
| `state.run_dir` | path | `var/run` | pid and lock files |
| `state.tmp_dir` | path | host temporary directory | scratch for `$std::fs::temp` |
| `state.read_only_tree` | bool | `false` | assert that the tree is read-only; when `true`, the runtime refuses to create files under the runtime home |

## 4.4 Verification and Checkpointing

| Key | Type | Default | Meaning |
| :--- | :--- | :--- | :--- |
| `verify.mode` | enum `always\|cached\|off` | `cached` | `cached`: skip verification when the content hash is in the verified cache |
| `verify.allow_off` | bool | `false` | ceiling key: permit `off` for signed or locally built images |
| `verify.require_signed` | bool | `false` (`true` in `server`/`container`) | refuse unsigned images; the signature chain format is `R6-VVM-06`, and the implemented build rejects `SIGNED` images, so `true` effectively means "reject everything" until the chain is built (see Section 14) |
| `ckpt.enable` | bool | `false` | same as `--ckpt-enable` |
| `ckpt.interval` | duration | `250ms` | same floor as the run CLI (`ERR_CLI_CKPT_INTERVAL_BELOW_FLOOR` family of the run CLI) |
| `ckpt.ttl` | duration | `24h` | bounds `30m..7d` |
| `ckpt.quota` | size | zone default | per-task bytes in `$boot_hot_ckpt_zone` |

## 4.5 Host Data Selection

| Key | Type | Default | Meaning |
| :--- | :--- | :--- | :--- |
| `ssl.ca_bundle` | path | `share/certs/ca-bundle.pem` | CA bundle for `$std::ssl` |
| `ssl.use_system_store` | bool | `false` | use the OS trust store instead of the bundle |
| `ssl.min_version` | enum `tls1.2\|tls1.3` | `tls1.2` | minimum protocol version |
| `time.tz_dir` | path | `share/tz` | compiled zone database |
| `time.use_system_tz` | bool | `false` | prefer the host database |
| `locale.default` | string | `C` | default locale tag |
| `locale.dir` | path | `share/locale` | catalogs |

## 4.6 Network Defaults for Runtime-Side Fetching

| Key | Type | Default | Meaning |
| :--- | :--- | :--- | :--- |
| `net.offline` | bool | `false` (`true` in `container`) | as the CLI key |
| `net.retries` | `u32` | `3` | backoff `250ms * 2^n`, cap `8s`, jitter +-20% (CLI) |
| `net.timeout` | duration | `30s` | per-request deadline |
| `net.http_proxy` | URL | env `HTTPS_PROXY` | proxy |

## 4.7 DCVBF Policy Keys (design, PENDING CONVENTION R6-VRE-18)

A VRE reads DCVBF modules like VBF modules (required feature bit 12 `DCV` accepted; recovery sections never needed to run or rematerialize). The keys only gate what the runtime tooling will *offer*; the launcher never back-converts to source, whatever the keys say (only `vetra dcvbf decompile` in the VDK does, with a Vetra Certificate). Rules and trust: [`6-memory-limits-security-policy-and-diagnostics.md`](6-memory-limits-security-policy-and-diagnostics.md) Section 6.6; [`../dcvbf/10-recovery-authorization-rules.md`](../dcvbf/10-recovery-authorization-rules.md); [`../dcvbf/11-relation-to-sealing.md`](../dcvbf/11-relation-to-sealing.md); [`../seal/18-vc-recovery-authorization-workflow-and-audit-log.md`](../seal/18-vc-recovery-authorization-workflow-and-audit-log.md).

| Key | Type | Default | Meaning |
| :--- | :--- | :--- | :--- |
| `dcvbf.allow_back_conversion` | bool | `false` | ceiling key: permit source recovery of DCVBF modules on this installation by the VDK tool; it has no effect on `vre` itself, which never back-converts |
| `dcvbf.recovery_authority` | key ref | none | the key (alias, `key_id`, or `.vkey` file) of the recovery authority whose Vetra Certificates are accepted for source recovery; resolved through `trust.yml` |
| `dcvbf.require_vc_scope` | string | `source-recovery` | the certificate scope a recovery request must carry |

---

# 5. Key Catalog: `limits.yml`

All limits are *enforced*, never advisory (the interpreter sandbox rule, [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Section 23.5). A limit that is reached produces the registry code of the owning component. The detailed enforcement text is in [`6-memory-limits-security-policy-and-diagnostics.md`](6-memory-limits-security-policy-and-diagnostics.md) Section 3.

| Key | Type | Default | Enforced as | On violation |
| :--- | :--- | :--- | :--- | :--- |
| `limits.arena` | size | `128M` | guest arena size (the implemented default; `arena_hint` of the image is a hint, never a limit) | allocation `Err` of the task; `$vmem` trap `5` class when the arena cannot be reserved |
| `limits.stack` | size | `32M` | register stack inside the arena (implemented default) | `ERR_INTERP_STACK_DEPTH`-class trap |
| `limits.frames` | `u32` | `1000000` | maximum frames (implemented `--max-frames` default and engine-document limit) | `ERR_INTERP_STACK_DEPTH` |
| `limits.vmem_total` | size | none | hard cap of the task's unified `$vmem` footprint over all tiers (same as `--vmem-limit`) | allocation `Err`, not a launcher error |
| `limits.tier_budget` | `t0:t1:t2:t3:t4:t5` | `auto` | per-tier byte budgets (`$tier0_cache`..`$tier5_storage`); `0` disables a tier | allocation placed in the next permitted tier or `Err` |
| `limits.steps` | `u64` | `0` (unlimited) | abstract step budget (bytecodes retired; the `fuel` trap reason of the implemented machine) | trap `fuel` |
| `limits.wall` | duration | none | wall-clock limit (same as `--timeout`) | exit `124` |
| `limits.timeout_eval` | duration | `1000ms` | per-evaluation budget in embedded sessions | `ERR_INTERP_TIMEOUT` |
| `limits.session_memory_mb` | `u32` | `512` | embedded session allocation accounting | `ERR_INTERP_MEMORY_LIMIT` |
| `limits.threads` | `u32` | `sched.threads` | upper bound for workers a program may request | request clamped; `E8311` family when the pool is exhausted |
| `limits.fds` | `u32` | host default | open file descriptors/handles granted through the native bridge | native call returns the bridge's error result |
| `limits.output` | size | none | bytes the program may write to stdout+stderr | trap through the sandbox violation class |
| `limits.ckpt_quota` | size | zone default | same as `ckpt.quota` | `E8317` (`ERR_VMEM_CHECKPOINT_QUOTA_EXCEEDED`) |
| `limits.jit_cache` | size | `128M` | code-cache bytes (DESIGN; Tier 2/3 absent in the implemented engine) | cache sweep, then Tier 1 execution |

**Not provided (with reason)**: `-Xmx`-style single heap size and `-XX:MaxMetaspaceSize`. The VVM has one guest arena backed by `$vmem` (`limits.arena`, `limits.vmem_total`), no heap generations, and no metaspace; module metadata lives in the load-time structures counted under `limits.session_memory_mb`.

---

# 6. Key Catalog: `logging.yml`

| Key | Type | Default | Meaning |
| :--- | :--- | :--- | :--- |
| `log.level` | enum `error\|warn\|info\|debug\|trace` | `warn` | global level; same vocabulary as `VETRA_LOG` |
| `log.filter` | string | none | per-module filter `vre::loader=debug,vre::policy=trace` (the `RUST_LOG`-parity grammar of `VETRA_LOG`) |
| `log.sink` | list of `stderr\|file\|syslog\|journal\|eventlog\|none` | `[stderr]` | where logs go; `syslog` on Unix and BSD, `journal` on Linux, `eventlog` on Windows, unified log on macOS under the name `syslog` |
| `log.file` | path | `<state.log_dir>/vre.log` | file sink |
| `log.rotate_size` | size | `64M` | rotate when exceeded |
| `log.rotate_keep` | `u32` | `8` | rotated files kept |
| `log.format` | enum `text\|json` | `text` (`json` when `--json`) | JSON Lines uses the CLI diagnostics schema |
| `log.redact` | list | `[token, key, password]` | field names whose values are replaced by `<redacted>` (registry tokens are never logged regardless) |
| `crash.enabled` | bool | `true` | write a crash dump on fatal trap or fatal signal |
| `crash.keep` | `u32` | `10` | dumps retained |
| `crash.include_memory` | enum `none\|stack\|arena` | `stack` | how much guest memory is dumped (arena dumps may contain secrets; off in the `server` profile) |
| `diag.trace` | enum `off\|calls\|full` | `off` | the implemented machine's `--trace` |
| `diag.counters` | bool | `false` | per-function counters, tier events |
| `diag.metrics_sink` | enum `none\|file\|socket` | `none` | runtime metrics export |
| `diag.metrics_path` | path | none | metrics file or socket path |

---

# 7. Key Catalog: `modules.yml`

| Key | Type | Default | Meaning |
| :--- | :--- | :--- | :--- |
| `modules.path` | list of path | `[]` | extra module roots searched for `$installed` and `$workspace` scope modules (see [`3-module-discovery-resolution-and-versioning.md`](3-module-discovery-resolution-and-versioning.md) Section 3) |
| `modules.package_root` | path | `<state.cache_dir>/packages` | where fetched library roots live |
| `modules.lockfile` | path | `pkg.lock` next to the program | the lock consulted for exact versions |
| `modules.std_dir` | path | `lib/std` | shipped standard library root; **cannot be shadowed** |
| `modules.allow_dynamic` | bool | `true` | permit `$dynamic` ingestion at run time |
| `modules.allow_foreign` | bool | `false` (`true` in `full` for desktop profile only) | permit `$translate` bridge modules (`allow_foreign` of the sandbox) |
| `loading.eager` | list of module | the boot set | modules mapped from the boot image at start |
| `loading.lazy` | list of module | all not eager and not native | resolved on first use through `$lazy` trampolines |
| `loading.native` | list of module | the native modules of the shipped table | native binding loaded at first bound `CALL_NATIVE` |
| `loading.force` | map module -> `eager\|lazy\|native` | `{}` | operator override of a module's loading mode, subject to Section 7 of the shipped-library file (a module without a bytecode fallback cannot be forced from `native`) |
| `registries.<name>.index` | URL | official registrar | registry index, as the CLI key |
| `registries.<name>.key` | base64 | pinned | Ed25519 index-signing key |
| `registries.allow` | list of name | `[]` in `container` | registries the runtime-side fetch may contact |

---

# 8. Inherited Keys of the Unified CLI

These keys exist in the CLI catalog and keep meaning and defaults when read by the launcher: `build.jobs` (read as `sched.threads` fallback), `build.target_dir` (ignored), `net.offline`, `net.retries`, `net.timeout`, `net.http_proxy`, `registries.<name>.index`, `registries.<name>.key`, `term.color`, `term.progress`, `cache.max_size` (applies to the verified-module cache and package cache together), `test.timeout` (ignored by the runtime), `lint.*` and `fmt.*` (ignored), `alias.*` (ignored). Ignoring a key means *accepting without warning*, so that a user `config.yml` shared with the VDK does not produce noise on a runtime-only machine.

---

# 9. Validation and Unknown Keys

| Case | Behavior |
| :--- | :--- |
| unknown key in a file | `W_CLI_UNKNOWN_CONFIG` warning, key ignored |
| unknown key via `--config` | `ERR_CLI_BAD_FLAG`, exit `2` |
| wrong type, out-of-range value | exit `2` naming file and key |
| `sched.tc_qos` not summing to `100` | exit `2`, as `ERR_CLI_TC_QOS_INVALID` of the run CLI |
| `ckpt.ttl` outside `30m..7d` | as `ERR_CLI_CKPT_TTL_OUT_OF_BOUNDS` of the run CLI |
| `ckpt.interval` below `250ms` | as `ERR_CLI_CKPT_INTERVAL_BELOW_FLOOR` of the run CLI |
| `sched.clones` outside `1..=1024` | as `ERR_CLI_CLONES_OUT_OF_RANGE` of the run CLI |
| security key relaxed by a lower layer | kept at the ceiling, warning (launcher file Section 6.2) |
| duplicate key within one file | last occurrence wins, warning |

`vre config validate [--file F]` checks a file against `share/schemas/<file>.schema.json` and exits `0` or `2`. The schemas are generated from the catalogs of this file; keeping them in sync is a conformance check (see [`9-conformance-testing-and-jre-comparison.md`](9-conformance-testing-and-jre-comparison.md)).

---

# 10. Flag, Variable and Key Equivalence Table

| Concern | Flag | Variable | Key |
| :--- | :--- | :--- | :--- |
| threads | `-j`, `--threads` | `VETRA_THREADS` | `sched.threads` |
| clones | `--clones` | `VETRA_CLONES` | `sched.clones` |
| co-execution | `--coexec` | `VETRA_COEXEC` | `sched.coexec` |
| ECC | `--ecc` | none | `hw.ecc` |
| QoS | `--tc-qos` | none | `sched.tc_qos` |
| vmem cap | `--vmem-limit` | none | `limits.vmem_total` |
| tier budget | `--tier-budget` | none | `limits.tier_budget` |
| checkpointing | `--ckpt-enable`, `--ckpt-interval`, `--ckpt-ttl`, `--ckpt-quota` | `VETRA_CKPT_ENABLE`, `VETRA_CKPT_TTL` | `ckpt.*` |
| offline | `--offline` | `VETRA_OFFLINE` | `net.offline` |
| log | `-v`, `-vv`, `--log` | `VETRA_LOG` | `log.level`, `log.filter` |
| color | `--color` | `VETRA_COLOR`, `NO_COLOR` | `term.color` |
| jit and tier cap | `--jit`, `--mode` | `VETRA_MODE` | `engine.jit`, `engine.mode` |
| limits | `--limit k=v` | `VETRA_LIMITS` | `limits.*` |
| sandbox | `--sandbox` | `VETRA_SANDBOX` | `policy.sandbox` (policy file) |
| module path | `--module-path` | `VETRA_MODULE_PATH` | `modules.path` |
| crash dir | `--crash-dir` | `VETRA_CRASH_DIR` | `state.crash_dir` |
| cache dir | none | `VETRA_CACHE_DIR` | `state.cache_dir` |
| verification | `--verify` | none | `verify.mode` |

---

# 11. Reload Semantics

| Class | Keys | Reload |
| :--- | :--- | :--- |
| Start-only | `engine.*`, `sched.*`, `hw.*`, `state.*`, `verify.*`, `limits.arena`, `limits.stack`, `limits.frames` | read once at launch; a running VM never changes them |
| Live-tunable | `log.level`, `log.filter`, `diag.*`, `crash.*`, `limits.output`, `limits.wall` (lowering only) | reloaded on `SIGHUP` (Unix) or the embedding API call `reload_config`; a restricted value is applied, a relaxed one is refused |
| Per-load | `modules.*`, `loading.*` | read when a module is first resolved; the *search list* is frozen at launch (launcher file Section 7) so a reload cannot change what already resolved |
| Policy | `policy.*` | not reloadable; policy changes need a new process (a running program's grants never widen) |

---

# 12. Typed Access From Programs

A program reads runtime facts through the standard library, not through the files: the configuration is exposed read-only as a typed view so the file layout can change without breaking programs. The view is a DESIGN item layered on `$std::process` / `$std::devtools::cli`; names are illustrative.

```vetra
$import: { $std::process, $std::io };

$struct: EffectiveLimits {
    $var: arena_bytes: u64;
    $var: frames: u32;
    $var: threads: u32;
}

$fn:"describe_limits"(l: EffectiveLimits) -> string {
    $ret "arena=" + l.arena_bytes.to_string() + " frames=" + l.frames.to_string() + " threads=" + l.threads.to_string();
}

$test: "describe_limits_format" {
    $var: l = EffectiveLimits { arena_bytes: 134217728, frames: 1000000, threads: 8 };
    assert_eq(describe_limits(l), "arena=134217728 frames=1000000 threads=8");
}
```

The hosting API (see [`8-slim-profiles-containers-and-embedding.md`](8-slim-profiles-containers-and-embedding.md)) offers the same view to a non-Vetra host, plus *setters* that apply only to a new instance.

---

# 13. Worked Examples

## 13.1 Server profile `vre.yml` and `limits.yml`

```yaml
# conf/vre.yml  (layer 1, administrator)
engine: { jit: tiered, boot_image: auto, profile_hints: true }
sched:  { threads: auto, clones: auto, tc_qos: "60:25:15" }
hw:     { ecc: "secded+crc32c" }
state:  { cache_dir: /var/cache/vetra, log_dir: /var/log/vetra, crash_dir: /var/crash/vetra, read_only_tree: true }
verify: { mode: cached, allow_off: false }
ssl:    { ca_bundle: share/certs/ca-bundle.pem, min_version: tls1.2 }
net:    { offline: false, retries: 3, timeout: 30s }
```

```yaml
# conf/limits.yml
limits:
  arena: 2G
  stack: 64M
  frames: 1000000
  vmem_total: 8G
  steps: 0
  fds: 4096
  output: 1G
```

## 13.2 A user layer that tightens, and one that tries to relax

```yaml
# $VETRA_HOME/config.yml (layer 2): allowed, it restricts
limits: { arena: 512M, output: 100M }
log:    { level: info }
```

```yaml
# project .vetra/config.yml (layer 3): the relaxation is refused at the ceiling
policy: { allow_override: true }    # refused: ceiling key lives in layer 1
```

## 13.3 Appending to the module path

```yaml
modules:
  +path: [ /srv/app/libs ]
```

---

# 14. Pending Conventions

| Id | Topic | Proposal |
| :-- | :--- | :--- |
| R6-VRE-04 | runtime configuration file names and keys | the four files and the catalogs of Sections 4-7 |
| R6-VRE-02 | runtime-only flags and variables | see the launcher file |
| R6-VRE-18 | DCVBF acceptance and policy keys `dcvbf.allow_back_conversion`, `dcvbf.recovery_authority`, `dcvbf.require_vc_scope` | Section 4.7; launcher never back-converts |
| R6-VVM-06 | signature chain format | until the chain exists, `verify.require_signed: true` rejects every image because the implemented build rejects `SIGNED` images and the chain verifier is absent |

---

# 15. Cross-Links

[`1-runtime-contents-and-installed-layout.md`](1-runtime-contents-and-installed-layout.md) · [`2-launcher-command-line-and-environment.md`](2-launcher-command-line-and-environment.md) · [`3-module-discovery-resolution-and-versioning.md`](3-module-discovery-resolution-and-versioning.md) · [`6-memory-limits-security-policy-and-diagnostics.md`](6-memory-limits-security-policy-and-diagnostics.md) · [`8-slim-profiles-containers-and-embedding.md`](8-slim-profiles-containers-and-embedding.md) · [`9-conformance-testing-and-jre-comparison.md`](9-conformance-testing-and-jre-comparison.md) · [`../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) · [`../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) · [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) · [`../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md)
