# VRE MEMORY & RESOURCE LIMITS, SECURITY POLICY, SANDBOX, LOGGING, CRASH DUMPS AND DIAGNOSTICS

- **NOTE**: The VVM set owns the *mechanisms* (guest arena, `$vmem` model, capability classes, verifier, native bridge, trap machinery): see [`../vvm/1-architecture-and-goals.md`](../vvm/1-architecture-and-goals.md) and the VVM files named in its cross-links (`../vvm/6-memory-model-vmem-heap-stacks-and-safety.md`, `../vvm/10-security-sandboxing-and-capabilities.md`, `../vvm/11-debugging-profiling-and-checkpoint-interfaces.md`). This file owns the **operational layer**: which limits an operator can set, which policy files exist, how a run is sandboxed, what is logged, what a crash dump contains. It does not redefine a VVM mechanism.
- **NOTE**: Existing engine documents define the enforced sandbox keys ([`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Section 23.5), the `$vmem` model and error band `E8300`-`E8399` ([`../engines/memory-safety.md`](../../engines/memory-safety.md)), the checkpoint zone and TTL rules (run CLI), and the security-engine rules ([`../engines/security-and-cryptography.md`](../../engines/security-and-cryptography.md)). They are reused as written.
- Status words as in [`1-runtime-contents-and-installed-layout.md`](1-runtime-contents-and-installed-layout.md). Keys referenced here are cataloged in [`5-runtime-configuration-system.md`](5-runtime-configuration-system.md).
- Analogue: JVM `-Xmx`/`-Xss`/container awareness, `java.security` and policy files, JFR and `hs_err_pid` files, Unified Logging (`-Xlog`).

---

## Table of Contents

1. [Model](#1-model)
2. [Memory Layout Seen by an Operator](#2-memory-layout-seen-by-an-operator)
3. [Limits and Their Enforcement](#3-limits-and-their-enforcement)
4. [Host Awareness: Containers, cgroups, Job Objects](#4-host-awareness-containers-cgroups-job-objects)
5. [Security Model of the Runtime](#5-security-model-of-the-runtime)
6. [Policy Files](#6-policy-files)
7. [Sandbox Profiles](#7-sandbox-profiles)
8. [Crash Handling and Crash Dumps](#8-crash-handling-and-crash-dumps)
9. [Logging](#9-logging)
10. [Diagnostics, Counters and Tracing](#10-diagnostics-counters-and-tracing)
11. [Checkpoints as an Operational Tool](#11-checkpoints-as-an-operational-tool)
12. [Supply Chain: Images, Libraries, Natives](#12-supply-chain-images-libraries-natives)
13. [Hardening Checklist](#13-hardening-checklist)
14. [Error and Exit Mapping](#14-error-and-exit-mapping)
15. [Java Comparison](#15-java-comparison)
16. [Pending Conventions](#16-pending-conventions)
17. [Cross-Links](#17-cross-links)

---

# 1. Model

| Layer | Question it answers | Owner |
| :--- | :--- | :--- |
| Verifier | is this image structurally and semantically safe to run at all | VVM (13 ordered checks, stop at first failure) |
| Traps | what happens when a running program violates a rule | VVM (exact traps, never crashes) |
| Limits | how much may a program consume | VRE configuration, enforced by VVM allocator hooks and safepoints |
| Capabilities | what may a program ask the host for | VVM native bridge, granted by VRE policy |
| Trust | who vouches for an image or a native library | VRE policy (`trust.yml`) |
| Logging and dumps | what do we know afterwards | VRE |

Design rule: **deny by default, narrow only upward-checked**. The default sandbox grants no `fs`, `net`, `process`, `ffi`, `env` capability to an unsigned, unlisted image; operators grant, they do not need to deny.

---

# 2. Memory Layout Seen by an Operator

| Region | What it holds | Size control | Notes |
| :--- | :--- | :--- | :--- |
| Guest arena | the program's address space: DATA image, globals, heap objects, register stack | `limits.arena` (default `128M`; `arena_hint` of the image is a hint) | one arena per VM instance, with a null page; bump arena in the implemented machine |
| Register stack | frames and call windows inside the arena | `limits.stack` (`32M` implemented default) | frame cap `limits.frames` (`1000000`) |
| `$vmem` tiers | unified memory over six tiers (`$tier0_cache`, `$tier1_vram`, `$tier2_dram`, `$tier3_cxl`, `$tier4_zram`, `$tier5_storage`) | `limits.vmem_total`, `limits.tier_budget` | design; the VVM backs the guest arena with it |
| Code cache | Tier 2/Tier 3 compiled code, W^X | `limits.jit_cache` | design |
| Loader structures | module objects, function tables, verified cache entries | counted in `limits.session_memory_mb` for embedded sessions; bounded by module count otherwise | |
| Native memory | whatever native bindings allocate | not limited by the arena; bounded by the host (`limits.fds`, container limits) and by the bridge's pointer translation (guest pointers never expose host addresses) | an operator needs a container or OS limit for this part |
| Checkpoint zone | `$boot_hot_ckpt_zone` | `ckpt.quota` | host-provisioned |
| Runtime caches | verified cache, profile hints | `cache.max_size` | on disk |

The VRE does **not** have heap generations, a GC-selection menu or a metaspace to tune (see the "Not provided" note of the configuration file). The memory-safety document describes ownership-first reclamation plus a precise generational collector for `$shared` data; the implemented machine has only the bump arena (VVM conflict #1). Operators therefore size with arena, tier budgets and a total cap, and treat the collector (when it exists) as an internal detail with counters only (Section 10).

---

# 3. Limits and Their Enforcement

## 3.1 Limit Table (Operator View)

The catalog of keys is in the configuration file Section 5. Enforcement points:

| Limit | Enforced at | Check cost | Violation result | Registry entry |
| :--- | :--- | :--- | :--- | :--- |
| arena size | arena creation and growth | O(1) | creation failure exits `5` (the `$vmem` trap class) | `$vmem` band `E83xx` |
| stack bytes / frame count | every call (frame push) | one compare | trap | `ERR_INTERP_STACK_DEPTH` (embedded) / machine trap reason |
| total `$vmem` footprint | allocation | one add + compare | the allocation returns `Err` to the task; the program decides | none (task error) |
| per-tier budget | placement | table lookup | placed in the next permitted tier, else `Err` | none |
| step budget (`fuel`) | safepoint polls (back-edges and calls) | counter decrement | trap reason `fuel` | machine trap |
| wall clock | supervisor | timer | `SIGTERM` then `SIGKILL`, exit `124` | none |
| per-evaluation timeout | safepoints and rate limiter; a hung native call is interrupted through the bridge cancellation hook | | `ERR_INTERP_TIMEOUT` | |
| session memory | allocator hook | | `ERR_INTERP_MEMORY_LIMIT` (evaluation aborted, session survives) | |
| worker threads | scheduler | | clamped; `E8311` family on pool exhaustion | |
| open handles | native bridge | | the native call returns the bridge error result | |
| output bytes | stdio binding | | sandbox violation trap | `ERR_INTERP_SANDBOX_VIOLATION` |
| checkpoint quota | checkpoint writer | | `E8317` (`ERR_VMEM_CHECKPOINT_QUOTA_EXCEEDED`) | |

Safepoints are the places where the VVM can stop a program safely (back-edges and calls); limits that are checked at safepoints are therefore *bounded-latency*, not *immediate*, and a pathological straight-line native call is bounded by the bridge hook instead.

## 3.2 Defaults by Distribution Profile

| Limit | `full` | `server` | `slim` | `container` | `embedded` |
| :--- | :-: | :-: | :-: | :-: | :-: |
| `limits.arena` | `128M` | `2G` | `64M` | from cgroup (Section 4) | `4M`..`16M` |
| `limits.stack` | `32M` | `64M` | `8M` | `32M` | `256K`..`1M` |
| `limits.frames` | `1000000` | `1000000` | `100000` | `1000000` | `4096` |
| `limits.output` | none | `1G` | none | none | none |
| `hw.ecc` | `secded+crc32c` | `secded+crc32c` | `secded` | host default | `off` |
| `crash.include_memory` | `stack` | `none` | `stack` | `none` | `none` |

Numbers for `slim`, `server` and `embedded` are proposals (**PENDING CONVENTION R6-VRE-10**, folded with the slim-profile definitions); `full` uses only values that exist in the implemented machine or the engine documents.

## 3.3 Exhaustion Behavior Rules

1. A limit violation is **always** reported, never swallowed: a trap record with reason, function, pc and step (the VVM trap record), or a registry code through the session API.
2. A violation inside one VM instance never affects another instance in the same host process (separate arenas; instances share only verified immutable code).
3. Hitting `limits.arena` does not corrupt the arena: allocation fails before any write.
4. An out-of-memory condition in *native* code is the native library's concern; the bridge treats a null allocation result as the bridge error of that service and the guest sees an error value, not a crash.

```vetra
$import: { $std::vmem, $std::errors };

# A program that handles an allocation limit instead of dying: the task receives Err and chooses.
$fn:"load_chunk"(size: u64) -> Result[bool, string] {
    $var: buf = $std::vmem::alloc(size);
    $match buf {
        Result::Ok(b)  => { $std::vmem::free(b); $ret Result::Ok(true); }
        Result::Err(e) => { $ret Result::Err("allocation refused by limits"); }
    }
}
```

---

# 4. Host Awareness: Containers, cgroups, Job Objects

A runtime started inside a resource-limited container must size itself from the **container limit, not the host**, the same lesson the JVM learned.

| Host | Source of the limit | Applied to |
| :--- | :--- | :--- |
| Linux cgroup v2 | `memory.max`, `cpu.max`, `pids.max` | `limits.arena` default (`min(profile default, 50% of memory.max)` with an explicit `--limit arena=` winning), `sched.threads` (`ceil(cpu.max quota/period)`), `limits.threads` |
| Linux cgroup v1 | `memory.limit_in_bytes`, `cpu.cfs_quota_us` | same |
| Windows | job object limits | same |
| macOS | none (no container model); `ulimit`/launchd limits | `limits.fds` |
| BSD | `rctl`/jail limits (PENDING with the BSD layout, `R6-VRE-07`) | same |

`vre info --json` reports `limits.source` for each limit (`default`, `config`, `cgroup`, `flag`). Detecting a container limit can be disabled with `--config engine.host_aware=false`; the key is added to the catalog of the configuration file as a start-only key (**PENDING CONVENTION R6-VRE-04**).

---

# 5. Security Model of the Runtime

## 5.1 Threat Model

| Threat | Mitigation | Where |
| :--- | :--- | :--- |
| malformed or malicious image | verifier before first execution; traps instead of crashes | VVM |
| tampered image on disk | per-section CRC-32C, `code_sha256`, `content_sha256`; signature when the chain exists (`R6-VVM-06`) | VVM + policy `verify.require_signed` |
| image asking for host power it should not have | capability classes at `CALL_NATIVE` descriptors; policy decides grants | VVM + `capabilities.yml` |
| library-path injection | `$std` never shadowed; locked names cannot come from rank-4 roots; hash equality with lock | module file Sections 4, 6 |
| malicious native binding | signed natives (`natives.require_signed`), allow-list, descriptor check | Section 12 |
| JIT spraying | W^X code cache (design), constant blinding in untrusted sessions, no Tier 3 for untrusted code | interpreter engine Section 23.5 / 25.2 |
| side channels | constant-time rules for crypto; native crypto only; no secret-dependent branches in bytecode wrappers | security engine |
| denial of service | limits (Section 3), safepoint-bounded latency, output cap | VRE |
| secrets in logs and dumps | redaction, `crash.include_memory`, no tokens ever logged | Sections 8, 9 |
| tampered runtime tree | `release.sums`, `vre-verify`, read-only tree | layout file Section 9 |

## 5.2 Trust Levels of an Image

| Level | How established | Default grants |
| :--- | :--- | :--- |
| `local` | built on this machine by the VDK in the same user session (`--deterministic` image whose `content_sha256` is in the local build ledger) | per `$default` profile |
| `signed` | a valid signature chain from a signer in `trust.yml` (DESIGN) | per `capabilities.yml` entry for the signer |
| `listed` | `content_sha256` listed in `capabilities.yml` | the entry's grants |
| `unknown` | none of the above | `$strict` profile only |

The `local` ledger and the signature chain are **PENDING CONVENTION (R6-VRE-05, R6-VVM-06)**; until they exist every image is `listed` or `unknown`, which is the safe default.

Design (code sealing set): `signed` is established by an Ed25519 signature from a `trust.yml` signer with scope `image` (or `seal-sign` for containers), not revoked, within its validity window and above the rollback mark; `local` is established by the **local endorsement** record the seal agent signs for an artifact it rematerialized or built here ([`../seal/7-rematerialization-transaction.md`](../seal/7-rematerialization-transaction.md) Section 12). Details: [`../seal/4-keys-trust-and-distribution.md`](../seal/4-keys-trust-and-distribution.md) Section 4.

## 5.3 Privilege Rules

1. The runtime never needs elevated privileges to run ordinary programs; `dev` capability programs (device modules of the `systems` family) run only when the OS grants the process the privilege **and** policy lists the image.
2. The launcher refuses to run as the superuser without `--allow-superuser` or policy `policy.allow_superuser` (**PENDING CONVENTION R6-VRE-05**), except in the `container` profile where uid 0 is common.
3. Child processes started through `$std::process` inherit the sandbox's `proc` grant only, never wider; `--clear-env` is honored.

---

# 6. Policy Files

All under `conf/policy/` (layer 1); they form the **ceiling** for the whole configuration stack (launcher file Section 6.2).

## 6.1 `capabilities.yml`

Grants by program identity. Capability strings reuse the grammar of the interpreter sandbox (`fs:read:/data`, `net:connect:*.example.org:443`).

```yaml
version: 1
default_profile: '$default'
programs:
  - match: { content_sha256: "e3b0c442..." }          # exact image
    profile: '$strict'
    grant: [ "fs:read:/srv/app/data", "net:connect:api.example.org:443" ]
  - match: { signer: "acme-release-2026" }            # any image signed by this signer
    profile: '$default'
    grant: [ "fs:read:/srv/app", "fs:write:/var/lib/app", "env" ]
  - match: { path: "/opt/tools/*.vmar" }              # path glob, weakest identity
    profile: '$strict'
deny: [ "ffi", "process", "dev" ]                     # global denials, win over any grant
```

Rules: `deny` beats `grant`; the first matching program entry (top to bottom) applies; an image with no entry gets `default_profile`; a grant wider than the profile's ceiling is clipped and logged.

## 6.2 `trust.yml`

```yaml
version: 1
signers:
  - id: acme-release-2026
    algorithm: ed25519          # algorithm and encoding are PENDING (R6-VVM-06)
    public_key: "base64..."
    scope: [ image, native ]
revoked:
  - { id: acme-release-2025, reason: "key compromise" }
anchors:
  - { kind: registry-index, name: official, key: "base64..." }   # matches registries.<name>.key
```

**Version 2 of `trust.yml` (design, code sealing set)**: adds `local`, `recipients`, `organizations`, a `key_id`, validity window, per-signer `scope` values (`image`, `native`, `seal-sign`), `max_release_counter`, revocation entries with `revoked_at`, and `revocation-feed` anchors; the key encoding is base64 of the 32 raw Ed25519 bytes. Version 1 files stay readable. Schema and rules: [`../seal/4-keys-trust-and-distribution.md`](../seal/4-keys-trust-and-distribution.md) Section 4. The layering is restrict-only: lower layers may add distrust, never trust above the installation file (unless `seal.allow_user_trust`).

## 6.3 `sandbox-profiles.yml`

See Section 7.

## 6.4 `natives.yml`

```yaml
version: 1
allow:
  - { service: "fs.read",   class: fs }
  - { service: "time.now",  class: clock }
  - { service: "rng.fill",  class: rng }
deny_unlisted: true
require_signed: true
```

Service ids are those of the VVM native table (the implemented host has six; the open table is DESIGN). A service not listed is **not bound**: a module needing it fails to link (`ERR_MOD_001` with the service id named), which makes unexpected capability needs visible at start, not mid-run.

## 6.5 Policy Evaluation Order

```text
1  resolve identity (content_sha256, signer, path)
2  select program entry -> profile + grants
3  clip grants to the profile ceiling
4  apply global deny
5  intersect with natives.yml allow-list
6  intersect with run-time --grant/--deny/--sandbox (restrict-only above ceiling)
7  freeze: the result is the immutable capability set of this VM instance
```

## 6.6 DCVBF Modules and Recovery Policy (design, PENDING CONVENTION R6-VRE-18)

A VRE reads a DCVBF module like a VBF module: the required feature bit 12 `DCV` is accepted, the module passes the same sealing checks and trust levels as any other (Section 5.2), and the recovery sections are never needed to run or to rematerialize, so they are never decrypted at run time and cause no new trust check. `trust.yml` gains no new file and no new scope for running; the `source-recovery` scope of a Vetra Certificate matters only to source recovery.

| Rule | Statement |
| :--- | :--- |
| launcher never back-converts | `vre run`, `vre verify`, `vre rematerialize` and the embedding API never produce source from a DCVBF module, whatever the policy keys say; only `vetra dcvbf decompile` in the VDK does, with a Vetra Certificate that carries the `source-recovery` scope |
| `dcvbf.allow_back_conversion` | default `false`; a ceiling key (a layer cannot relax what an administrator layer set) |
| `dcvbf.recovery_authority` | key reference of the authority whose certificates may authorize recovery on this installation |
| `dcvbf.require_vc_scope` | default `source-recovery` |
| failures | signature, trust and revocation class failures of a certificate exit `65` (R9-CLI-14, RESOLVED) |

Key catalog: [`5-runtime-configuration-system.md`](5-runtime-configuration-system.md) Section 4.7. Authorization and audit: [`../dcvbf/10-recovery-authorization-rules.md`](../dcvbf/10-recovery-authorization-rules.md), [`../dcvbf/11-relation-to-sealing.md`](../dcvbf/11-relation-to-sealing.md), [`../seal/18-vc-recovery-authorization-workflow-and-audit-log.md`](../seal/18-vc-recovery-authorization-workflow-and-audit-log.md).
The frozen set is what the native bridge consults at every `CALL_NATIVE`; the check is a bit-set test, not a policy re-evaluation.

---

# 7. Sandbox Profiles

Profiles are named bundles of the `SandboxLimits` fields of the interpreter engine ([`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Section 24.1: `max_memory_mb`, `timeout_ms`, `max_steps`, `max_stack_frames`, `capabilities`, `allow_foreign`) plus VRE-level switches.

| Profile | Capabilities | Foreign | JIT | Natives | Limits | Intended use |
| :--- | :--- | :-: | :--- | :--- | :--- | :--- |
| `$strict` | none (pure compute, stdout/stderr only) | no | Tier 1-2, no Tier 3, constant blinding on, no `$tier1_secure_sram` capability | allow-list only, signed | tight (`512` MB, `1000` ms eval default of embedded sessions, frames `1000000`) | untrusted code, plugins, multi-tenant evaluation |
| `$default` | `fs` and `env` as granted; `net` as granted; no `proc`, `ffi`, `dev` | no | all tiers | signed in `server` | as `limits.yml` | ordinary programs |
| `$open` | everything the OS allows except `dev` | per `modules.allow_foreign` | all tiers | any listed | as `limits.yml` | development machines, trusted batch jobs |
| `$device` | `$default` plus `dev` for listed images | no | Tier 1 only (predictable timing) | listed | tight | drivers, firmware, system tools |

The reduced-JIT-trust rule of the interpreter engine applies to every profile that evaluates untrusted code: no Tier 3, constant blinding, no foreign snippets, no secure-SRAM capability.

```yaml
# conf/policy/sandbox-profiles.yml (excerpt)
profiles:
  '$strict':
    max_memory_mb: 512
    timeout_ms: 1000
    max_steps: 0
    max_stack_frames: 1000000
    capabilities: []
    allow_foreign: false
    jit: { max_tier: 2, blind_constants: true }
  '$default':
    max_memory_mb: 4096
    timeout_ms: 0
    capabilities: [ "fs", "env", "net" ]
    allow_foreign: false
    jit: { max_tier: 3, blind_constants: false }
```

---

# 8. Crash Handling and Crash Dumps

## 8.1 What Is a Crash

| Event | Crash? | Result |
| :--- | :-: | :--- |
| program trap (exact trap record) | no | trap record on `stderr`, exit `1`; the VM is intact |
| program `$panic` | no | panic report (`VETRA_BACKTRACE` controls detail), exit `134` under `abort` |
| `$vmem`/ECC/`PWR_FAIL` fatal condition | yes (runtime fatal) | dump, exit `5`, checkpoint retained when enabled |
| fatal signal in the runtime itself (`SIGSEGV`, `SIGBUS`, `SIGILL`, `SIGABRT` in the engine or a native library) | yes (runtime bug or native bug) | dump, exit `128 + signo` |
| watchdog: runtime internal deadlock | yes | dump, exit `134` |

A *VM trap* is not a crash: the machine's guarantee is "traps instead of crashes". A crash is, by definition, a defect of the VRE or of a native binding.

## 8.2 Crash Dump Directory

One directory per crash: `<state.crash_dir>/<run-id>-<utc-yyyymmddThhmmss>/`. (The timestamp is in the *directory name only*, never inside images or the runtime tree, so determinism of artifacts is unaffected.)

| File | Content | Contains secrets? |
| :--- | :--- | :-: |
| `summary.json` | run id, runtime release and build id, host triple, OS version, image `content_sha256` and path, entry function, exit status, signal, trap record, effective configuration (secrets redacted), module search list | no |
| `trap.txt` | trap reason, function, pc, step, bytecode window, source span when `HAS_DEBUG`/`LINES` present | no |
| `stack.txt` | guest call stack with function names (from `FUNCS`, `LINES`), register values only for `stack` or `arena` inclusion | maybe |
| `modules.txt` | loaded modules with state (`located`..`failed`), digests, roots | no |
| `native-stack.txt` | host stack of the runtime/native frames at the fault | no |
| `counters.json` | per-function counters, tier events, safepoint polls | no |
| `log-tail.txt` | last `log.rotate_size/8` bytes of the log | redacted |
| `arena.bin` | guest arena content when `crash.include_memory: arena` | **yes** |
| `ckpt.ref` | the checkpoint id retained (`checkpoint retained: <CKPT_ID> (ttl <dur>)`) | no |

Format and versioning of the dump are **PENDING CONVENTION (R6-VRE-06)**; the file set above is the proposal. `crash.keep` bounds the number of dumps; the oldest are removed first.

## 8.3 Writing Rules

1. The writer runs in the supervisor, not in the crashed context, whenever the host allows (a separate thread or process), and uses only pre-allocated buffers for the first record (`summary.json`) so that a memory exhaustion crash can still report itself.
2. A second fault during dump writing aborts the dump and exits with the original status; the directory is marked `INCOMPLETE`.
3. Dumps are created with owner-only permissions (`0700` directory, `0600` files; Windows: user-only ACL).
4. `vre-verify --dump <dir>` validates the dump structure; the VDK debugger front end can open a dump for post-mortem inspection (the run CLI Section 2.5 post-mortem path), reading `trap.txt` and `stack.txt` against the image's debug sections.
5. Dumps are never sent anywhere by the runtime; there is no telemetry upload. Operators collect them.

## 8.4 Relationship to Checkpoints

A crash dump explains *what happened*; a checkpoint (run CLI Section 4-5) allows the program to *resume*. They are independent: a clean exit deletes the checkpoint, never the dump; a fatal trap retains the checkpoint for its TTL and writes a dump.

---

# 9. Logging

| Aspect | Rule |
| :--- | :--- |
| Vocabulary | `error`, `warn`, `info`, `debug`, `trace` (same as `VETRA_LOG`) |
| Components (filter targets) | `vre::launcher`, `vre::config`, `vre::resolver`, `vre::loader`, `vre::verifier`, `vre::policy`, `vre::natives`, `vre::sched`, `vre::vmem`, `vre::jit`, `vre::ckpt`, `vre::crash`, `vre::pkg` |
| Sinks | `stderr`, `file` (rotation), `syslog`, `journal` (Linux), `eventlog` (Windows), `none` |
| Record fields | level, component, run id, monotonic time in nanoseconds since VM creation, message, key=value pairs; wall-clock time is added by the sink, not by the VM, to keep the VM deterministic |
| JSON form | JSON Lines using the diagnostics schema of the CLI document Section 6.3 |
| Redaction | tokens, keys, passwords never logged; field names in `log.redact` are replaced by `<redacted>` |
| Program logs | programs use `$std::...` logging libraries (the `std-devtools-tui` log hooks, `$std::daemon::log`); the runtime logs are separate from program output |
| Overhead | disabled levels cost one compare; `trace` is for debugging only |
| Audit events | policy denials, native binds, module loads from rank 4, configuration relaxations refused, verification failures: always at least `warn`, and written to the audit sink when `log.sink` includes `file` or `syslog` (no separate audit sink is defined: **PENDING R6-VRE-06**) |

Example record:

```text
{"level":"warn","component":"vre::policy","run":"r-7f3a","t_ns":1203441,"msg":"capability denied","capability":"net:connect:*.evil.example:443","image":"sha256:e3b0c442","code":"ERR_INTERP_SANDBOX_VIOLATION"}
```

---

# 10. Diagnostics, Counters and Tracing

| Facility | Enable | Output | Cost |
| :--- | :--- | :--- | :--- |
| `vre info` | always | runtime facts | none |
| `--time` | flag | wall/user/sys time, peak RSS, per-tier `$vmem` peak, `$tc` high-water marks on `stderr` | negligible |
| counters | `diag.counters` | per-function call and loop counts, tier transitions, safepoint polls; the implemented machine has per-function counters | low |
| trace | `diag.trace: calls` or `full` (the implemented `--trace`) | instruction/call trace | high; forces Tier 1 and is allowed only in `$open`/`$device` |
| metrics | `diag.metrics_sink` | periodic key/value snapshot (arena used, frames high-water, tier budgets, JIT cache bytes, verified-cache hits, native calls by service, policy denials) | low |
| agent interface | policy: `agent.enable` (**PENDING R6-VRE-05**) | breakpoints, stepping, reverse execution, counters, checkpoints, sampling, as the VVM agent interface | zero when no agent attached |
| profile hints | `engine.profile_hints` | `ICHINTS`/`OSRMAP` for faster warm start | low |

The agent interface is **off by default in `server`, `slim`, `container` and `embedded`** and requires an explicit policy grant elsewhere; a debugger attach to a production runtime is a capability, not a default. The debugger *front ends* are VDK ([`../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) Section 2); the VRE only exposes the agent endpoint.

Determinism note: all diagnostics are observation only. Enabling counters or trace never changes program results (VVM Section 8 contract); `engine.deterministic: true` additionally pins the scheduler for replay.

---

# 11. Checkpoints as an Operational Tool

Checkpointing is configured through `ckpt.*` and the run CLI flags; operational rules from the run CLI:

| Rule | Value |
| :--- | :--- |
| interval | default and floor `250ms`; raise for very large heaps |
| TTL | default `24h`, bounds `30m..7d`; immediate secure deletion on clean exit |
| quota | `ckpt.quota`; `E8317` when the compressed slot cannot fit |
| zone | `$boot_hot_ckpt_zone` must be provisioned by the host; without it checkpointing silently degrades (note on `stderr`) or fails under `--strict` (`ERR_CLI_STRICT_CKPT_ZONE_ABSENT`, exit `5`) |
| restore | `vetra load_from checkpoint` (VDK CLI) or the hosting API call `resume`; integrity/TTL failure exits `6` |
| encryption | slots are sealed; key handling is owned by the memory-safety document; the VRE stores no keys in logs or dumps |

In a container, the checkpoint zone is typically a mounted volume; the container profile documents the mount point (slim-profile file Section 6).

---

# 12. Supply Chain: Images, Libraries, Natives

| Artifact | Integrity | Authenticity | Policy switch |
| :--- | :--- | :--- | :--- |
| runtime tree | `release.sums` | installer signature; package manager signatures | `vre-verify` |
| shipped `.vlib` | `content_sha256` per module | covered by `release.sums` | boot image digest |
| program image | CRC, `code_sha256`, `content_sha256` | signature chain (DESIGN) | `verify.require_signed` |
| locked library | hash from lock | registry index Ed25519, transparency log entry | `registries.*`, `natives.require_signed` |
| native library | digest in `release.sums` or the bundle | detached signature against `trust.yml` | `natives.require_signed` |
| foreign bridge library | hash from the translational cache record | local build ledger | `modules.allow_foreign` |

The supply-chain table of the package manager ([`../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) Section 7.4) is the reference for registry-side measures (deterministic archives, MVS without silent upgrades, typosquatting rejection, `vetra pkg audit`, SBOM). The VRE adds **run-time enforcement** of them (hash equality, signature, allow-list). An SBOM of the runtime itself (components, versions, licenses) is generated by the packager into `legal/` (installation file Section 8).

---

# 13. Hardening Checklist

| # | Item | Setting |
| :-: | :--- | :--- |
| 1 | read-only tree | `state.read_only_tree: true`; mount `--read-only` |
| 2 | unprivileged user | run as a dedicated uid; no `dev` grants |
| 3 | default profile | `$strict` unless an entry grants more |
| 4 | no ambient env | `--clear-env` plus explicit `--env` |
| 5 | verify cached, never off | `verify.allow_off: false` |
| 6 | signed natives | `natives.require_signed: true`, `deny_unlisted: true` |
| 7 | no foreign | `modules.allow_foreign: false` |
| 8 | no dynamic loading | `modules.allow_dynamic: false` unless plugins are required |
| 9 | offline | `net.offline: true`, no `vre-pkg` in the image |
| 10 | limits | explicit `arena`, `vmem_total`, `frames`, `output`, `wall` |
| 11 | ECC | `hw.ecc: secded+crc32c` |
| 12 | dumps | `crash.include_memory: none`, dumps on a restricted volume |
| 13 | agent | disabled |
| 14 | logging | `json` to a collector, audit level `warn` |
| 15 | cgroup limits | memory, cpu, pids set by the orchestrator |

---

# 14. Error and Exit Mapping

| Condition | Registry entry or class | Exit |
| :--- | :--- | :-: |
| verifier rejection | verifier message (`verifier_messages.tbl` set of the implemented slice) | `65` |
| capability denied | `ERR_INTERP_SANDBOX_VIOLATION` | trap `1` |
| arena creation failure, ECC/`PWR_FAIL` fatal | `$vmem` band `E8300`-`E8399` (for example `E8312`, `E8313`) | `5` |
| checkpoint integrity/TTL | `E8314` family | `6` |
| checkpoint quota | `E8317` | `5` |
| wall limit | none | `124` |
| module not found / native not bound | `ERR_MOD_001` | `67` |
| strict degradation | `ERR_CLI_STRICT_DEVICE_ABSENT`, `ERR_CLI_STRICT_CKPT_ZONE_ABSENT`, `ERR_CLI_STRICT_ECC_UNAVAILABLE` | `1`, `5`, `5` |
| session limits | `ERR_INTERP_MEMORY_LIMIT`, `ERR_INTERP_TIMEOUT`, `ERR_INTERP_STACK_DEPTH`, `ERR_INTERP_FOREIGN_SNIPPET` | session API |
| fatal signal | POSIX signal | `128 + signo` |

Seal failures (design) are values of `SealError` (`E7640..E7659`), exit `65` at the launcher, with the std crypto error as cause; the table of causes is [`../seal/6-verification-pipeline-and-error-codes.md`](../seal/6-verification-pipeline-and-error-codes.md) Section 9. Rematerialization is atomic and crash safe but gives **consistency, not secrecy** against a privileged administrator of the host; the realistic meaning of "no user or admin access" is in [`../seal/8-hardening-and-key-stores.md`](../seal/8-hardening-and-key-stores.md) Section 6.

---

# 15. Java Comparison

| Concern | JRE | VRE |
| :--- | :--- | :--- |
| heap size | `-Xmx`, `-Xms`, generations | `limits.arena`, `limits.vmem_total`, tier budgets (no generations) |
| thread stack | `-Xss` | `limits.stack`, `limits.frames` |
| native memory tracking | NMT | `vre info`, metrics sink; native allocations bounded by the host |
| container awareness | cgroup-aware ergonomics | Section 4 |
| security manager / policy files | deprecated; module encapsulation, JEP 411 removal | capability policy with a ceiling, sandbox profiles, verifier; always on |
| code signing | jar signing | image signature chain (DESIGN) |
| crash file | `hs_err_pid<pid>.log` | crash dump directory (Section 8) |
| unified logging | `-Xlog` | `log.*`, `VETRA_LOG` |
| flight recorder | JFR | counters + metrics + agent sampling (DESIGN); no always-on recorder |
| attach API | dynamic attach | agent interface, off by default |
| verification | bytecode verifier | verifier is mandatory and cannot be disabled except by signed/local policy |

---

# 16. Pending Conventions

| Id | Topic |
| :-- | :--- |
| R6-VRE-05 | capability grouping to class-id mapping, policy file schemas (`capabilities.yml`, `natives.yml`, `trust.yml`), image trust levels and local ledger, superuser policy, agent policy |
| R6-VRE-06 | crash dump format and audit sink |
| R6-VRE-10 | per-profile limit defaults for `slim`, `server`, `embedded` |
| R6-VRE-04 | `engine.host_aware` key |
| R6-VRE-18 | DCVBF acceptance and the `dcvbf.*` policy keys (Section 6.6) |
| R6-VVM-06 | signature chain format |

---

# 17. Cross-Links

[`1-runtime-contents-and-installed-layout.md`](1-runtime-contents-and-installed-layout.md) · [`2-launcher-command-line-and-environment.md`](2-launcher-command-line-and-environment.md) · [`5-runtime-configuration-system.md`](5-runtime-configuration-system.md) · [`3-module-discovery-resolution-and-versioning.md`](3-module-discovery-resolution-and-versioning.md) · [`4-standard-library-as-shipped.md`](4-standard-library-as-shipped.md) · [`8-slim-profiles-containers-and-embedding.md`](8-slim-profiles-containers-and-embedding.md) · [`../vvm/1-architecture-and-goals.md`](../vvm/1-architecture-and-goals.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) · [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) · [`../engines/memory-safety.md`](../../engines/memory-safety.md) · [`../engines/security-and-cryptography.md`](../../engines/security-and-cryptography.md) · [`../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md)


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

Device memory limits, per-task-group queue and inflight limits, capability tokens, device-module signature verification and zeroization rules: doc 31 Section 8 and doc 33 Section 8.

Set: [`30`](../vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.
