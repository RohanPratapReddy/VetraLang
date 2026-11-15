# VRE SLIM PROFILES (`jlink` ANALOGUE), HEADLESS & CONTAINER DEPLOYMENT, AND EMBEDDING THE VRE (HOSTING API)

- **NOTE**: Three related topics of the VRE: (1) *which subset* of the 129 shipped libraries a given deployment contains, (2) how a runtime runs headless and in containers, (3) how another program **hosts** a VRE inside its own process. The embedding surface reuses the `Session` API of [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Section 24 (`Session`, `SessionConfig`, `SandboxLimits`, `Value`, `InterpError`, module path `$std::interpreter`); the VRE does not redefine those types. A C-callable hosting ABI for non-Vetra hosts is not defined by any document: **PENDING CONVENTION (R6-VRE-09)**.
- Shipped-library facts used here: [`4-standard-library-as-shipped.md`](4-standard-library-as-shipped.md). Layout: [`1-runtime-contents-and-installed-layout.md`](1-runtime-contents-and-installed-layout.md).
- Analogue: `jlink --add-modules`, `jdeps`, distroless images, `java.base`-only runtimes, JNI Invocation API, GraalVM `Context`.

---

## Table of Contents

1. [Distribution Profiles](#1-distribution-profiles)
2. [Module Subset Mechanics](#2-module-subset-mechanics)
3. [Profile Membership Matrix (All 129 Modules)](#3-profile-membership-matrix-all-129-modules)
4. [Computing a Custom Subset](#4-computing-a-custom-subset)
5. [Headless Operation](#5-headless-operation)
6. [Container Deployment](#6-container-deployment)
7. [Embedding the VRE (Hosting API)](#7-embedding-the-vre-hosting-api)
8. [Embedding Scenarios](#8-embedding-scenarios)
9. [Threading, Lifetime and Isolation of Hosted Instances](#9-threading-lifetime-and-isolation-of-hosted-instances)
10. [Embedded and Freestanding Targets](#10-embedded-and-freestanding-targets)
11. [Pending Conventions](#11-pending-conventions)
12. [Cross-Links](#12-cross-links)

---

# 1. Distribution Profiles

A **profile** is a named, validated module subset plus defaults. Profile names appear in `release` (`PROFILE=`) and `runtime.yml`.

| Profile | Purpose | Modules | Native libs | Families present | Default policy |
| :--- | :--- | :-: | :--- | :--- | :--- |
| `full` | developer machines, batch hosts, desktops | 129 | all for the triple | all 13 | `$default`, agent allowed by grant |
| `server` | headless servers and services | 113 | all for included modules | 12 (`graphics-flow` absent) | `$strict` default, signed natives, agent off, crash memory off |
| `container` | OCI/container images | 110 | included modules only | 12 | as `server` + `net.offline: true`, `engine.host_aware` on, read-only tree |
| `slim` | small utilities, CLI tools, edge | 38 | included modules only | `core` plus a few | `$strict`, no network |
| `embedded` | embedding in a host, freestanding-ish targets | 18 | none (or host-supplied) | `core` + `alloc` base | `$strict`, no natives except host-supplied |
| `trimmed` | per-application runtimes computed by `vre-trim` | computed | computed | computed | per application |

Profile rules:

1. Every profile is **dependency-closed**: each member's runtime dependencies are members (checked by `vre verify`; the table of Section 3 was generated and checked under this rule).
2. Every profile contains the **eager set restricted to its closure**; the boot image of a profile contains exactly its eager members.
3. A profile **never changes the behavior** of a module it contains: a missing optional capability is the same degradation everywhere.
4. Importing a module that is not in the profile fails at *link* time with `ERR_MOD_001` and a note naming the profile, the module and the profiles that contain it.
5. An image is portable across profiles iff its std imports (closure) are contained; `vre check-profile <image> --profile P` reports the missing modules without running.

## 1.1 Profile Definitions

| Profile | Definition |
| :--- | :--- |
| `full` | all 129 modules |
| `server` | `full` minus: `graphics-flow` (2), `devtools-gui`, `devtools-tui`, `devtools-webui`, `devtools-firmware`, `devtools-sysdev`, `backend-desktop`, `backend-fullstack` (needs web UI toolkit), `bus`, `driver`, `engine`, `firmware`, `kernel` (privileged device modules), `browser-scraping` (needs an external browser), `file-media-formats` |
| `container` | `server` minus `browser-scraping`, `net-automation` (SSH/NETCONF automation), `daemon` (process supervision belongs to the orchestrator), `devtools` (umbrella) |
| `slim` | `embedded` plus `exceptions`, `io`, `fs`, `process`, `concurrency`, `routines`, `encoding`, `hash`, `utilities`, `functional-dataclasses`, `serialization-and-marshal`, `regex`, `streams`, `algo`, `file-json-jsonl`, `file-yaml-toml-ini`, `file-csv-tsv`, `file-text-markdown`, `devtools-cli`, `crypto-hash-kdf` |
| `embedded` | every `core`-layer module (12) plus `mem`, `memory-resources`, `stl-containers`, `strings-and-format`, `collections-abc`, `collections` |

Counts: `full` 129, `server` 113, `container` 110, `slim` 38, `embedded` 18.

## 1.2 Add-On Sets

Beyond profiles, an operator or packager adds **sets** (named closures). Sets exist so that a `slim` runtime can be extended without becoming `server`.

| Set | Adds (stems) | Needs capabilities | Typical size driver |
| :--- | :--- | :--- | :--- |
| `numeric` | `math`, `numerics`, `simd`, `linalg-*`, `matrix-tensor`, `transforms`, `signals`, `control`, `advmath-*`, `science-*` | `thr` | native kernels |
| `data` | `dataframe`, `db`, `db-*`, `file-*` (selected kinds), `compress` | `fs`, `net` | file codecs |
| `ml` | `ml-*`, `dl-*`, `dataloader-and-tensordata`, `model-format-and-serialization`, `quantization-compression` | `gpu` optional | requires `numeric` and `data` |
| `secure` | `crypto-*`, `ssl-tls` | `rng`, `net` | native crypto, CA bundle |
| `network` | `net`, `http-client` | `net` | requires `secure` for TLS |
| `server-app` | `backend-*` | `net`, `fs` | requires `network`, `secure`, `data` |
| `graph` | `graphs-*`, `graph-tree` | none | pure bytecode |
| `process` | `process`, `daemon`, `interrupts` | `proc` | small |
| `device` | `bus`, `driver`, `engine`, `firmware`, `kernel`, `devtools-firmware`, `devtools-sysdev` | `dev` | privileged |
| `desktop` | `disp`, `graphics`, `devtools-gui`, `backend-desktop` | `gpu`, `tty` | native graphics |
| `tooling` | `devtools-*` library modules | `tty`, `fs` | libraries only |

---

# 2. Module Subset Mechanics

## 2.1 What Is Removed From a Profile

| Artifact | Removed when the module is excluded |
| :--- | :--- |
| `lib/std/<family>/<module>.vlib` | yes |
| `lib/native/<triple>/<module>.*` | yes |
| entries in `runtime.yml` `modules` | yes (the manifest lists exactly what is installed) |
| aliases pointing to the module | yes (the alias table of `runtime.yml` is regenerated) |
| data files only that module family used | yes (`share/certs` when no `secure` set, `share/tz` when no `time::datetime` user, `share/locale` when no locale user) |
| family directory | when empty |
| boot image members | yes (rebuilt) |

## 2.2 What Is Never Removed

| Artifact | Why |
| :--- | :--- |
| `bin/vre`, `libvvm` | the runtime itself |
| the 18 `embedded` modules | every other module (transitively) depends on a subset of them |
| `release`, `runtime.yml`, `release.sums`, `legal/` | integrity and licensing |
| `conf/` defaults | configuration baseline |

## 2.3 Verification of a Profile

`vre verify` checks: closure (all dependencies present), layer rule, no hard cycles, every native module has its library, every eager module is in the boot image, `release.sums` complete. A profile that fails verification is a packaging error (no partial runtime is ever released).

## 2.4 Java Comparison

| Concern | Java | VRE |
| :--- | :--- | :--- |
| module graph | JPMS `module-info`, `java --list-modules` | `runtime.yml` `modules`, `vre list-modules` |
| compute needed modules | `jdeps --print-module-deps` | `vre-trim --print-modules <images...>` (proposed, `R6-VRE-08`) |
| build a small runtime | `jlink --add-modules ... --output` | `vre-trim` / profile `slim` |
| minimal runtime | `java.base` | profile `embedded` (the `core` + `alloc` base) |
| compression of the image | `--compress`, `--strip-debug` | `.vlib` already stripped of debug sections; zstd archive |
| distroless images | yes | profile `container` + minimal base |

---

# 3. Profile Membership Matrix (All 129 Modules)

`Y` = installed, `-` = not installed. The `full` column is `Y` for every row. Rows follow the order of the table in [`4-standard-library-as-shipped.md`](4-standard-library-as-shipped.md) Section 4 (`#` is the same number).

| # | module (stem without `std-`) | full | server | container | slim | embedded |
| :-: | :--- | :-: | :-: | :-: | :-: | :-: |
| 1 | `backend` | Y | Y | Y | - | - |
| 2 | `backend-api` | Y | Y | Y | - | - |
| 3 | `backend-desktop` | Y | - | - | - | - |
| 4 | `backend-fullstack` | Y | - | - | - | - |
| 5 | `backend-orm-auth` | Y | Y | Y | - | - |
| 6 | `backend-workers` | Y | Y | Y | - | - |
| 7 | `algo` | Y | Y | Y | Y | - |
| 8 | `clib` | Y | Y | Y | - | - |
| 9 | `collections-abc` | Y | Y | Y | Y | Y |
| 10 | `collections` | Y | Y | Y | Y | Y |
| 11 | `compress` | Y | Y | Y | - | - |
| 12 | `concepts-and-traits` | Y | Y | Y | Y | Y |
| 13 | `concurrency` | Y | Y | Y | Y | - |
| 14 | `decorators` | Y | Y | Y | - | - |
| 15 | `encoding` | Y | Y | Y | Y | - |
| 16 | `errors-and-exceptions` | Y | Y | Y | Y | Y |
| 17 | `exceptions` | Y | Y | Y | Y | - |
| 18 | `flowchart` | Y | Y | Y | - | - |
| 19 | `fs` | Y | Y | Y | Y | - |
| 20 | `functional-dataclasses` | Y | Y | Y | Y | - |
| 21 | `future-typing-annotations` | Y | Y | Y | Y | Y |
| 22 | `generics-and-templates` | Y | Y | Y | Y | Y |
| 23 | `hash` | Y | Y | Y | Y | - |
| 24 | `hooks` | Y | Y | Y | - | - |
| 25 | `io` | Y | Y | Y | Y | - |
| 26 | `iterators-and-algorithms` | Y | Y | Y | Y | Y |
| 27 | `mem` | Y | Y | Y | Y | Y |
| 28 | `memory-ops-and-casting` | Y | Y | Y | Y | Y |
| 29 | `memory-resources` | Y | Y | Y | Y | Y |
| 30 | `profiler` | Y | Y | Y | - | - |
| 31 | `regex` | Y | Y | Y | Y | - |
| 32 | `routines` | Y | Y | Y | Y | - |
| 33 | `serialization-and-marshal` | Y | Y | Y | Y | - |
| 34 | `stl-containers` | Y | Y | Y | Y | Y |
| 35 | `streams` | Y | Y | Y | Y | - |
| 36 | `strings-and-format` | Y | Y | Y | Y | Y |
| 37 | `sync` | Y | Y | Y | Y | Y |
| 38 | `time` | Y | Y | Y | Y | Y |
| 39 | `utilities` | Y | Y | Y | Y | - |
| 40 | `crypto-dh-ecc` | Y | Y | Y | - | - |
| 41 | `crypto-hash-kdf` | Y | Y | Y | Y | - |
| 42 | `crypto` | Y | Y | Y | - | - |
| 43 | `crypto-math-rng` | Y | Y | Y | - | - |
| 44 | `crypto-pq-protocols` | Y | Y | Y | - | - |
| 45 | `crypto-symmetric` | Y | Y | Y | - | - |
| 46 | `crypto-x509-pki` | Y | Y | Y | - | - |
| 47 | `crypto-zk-mpc-fhe` | Y | Y | Y | - | - |
| 48 | `ssl-tls` | Y | Y | Y | - | - |
| 49 | `dataframe` | Y | Y | Y | - | - |
| 50 | `db` | Y | Y | Y | - | - |
| 51 | `db-nosql` | Y | Y | Y | - | - |
| 52 | `db-orm` | Y | Y | Y | - | - |
| 53 | `db-sqlalchemy` | Y | Y | Y | - | - |
| 54 | `devtools-cli` | Y | Y | Y | Y | - |
| 55 | `devtools-firmware` | Y | - | - | - | - |
| 56 | `devtools-gui` | Y | - | - | - | - |
| 57 | `devtools` | Y | Y | - | - | - |
| 58 | `devtools-sysdev` | Y | - | - | - | - |
| 59 | `devtools-tui` | Y | - | - | - | - |
| 60 | `devtools-webui` | Y | - | - | - | - |
| 61 | `file-archive-bundle` | Y | Y | Y | - | - |
| 62 | `file-csv-tsv` | Y | Y | Y | Y | - |
| 63 | `file-excel` | Y | Y | Y | - | - |
| 64 | `file-external-store-formats` | Y | Y | Y | - | - |
| 65 | `file-json-jsonl` | Y | Y | Y | Y | - |
| 66 | `file-media-formats` | Y | - | - | - | - |
| 67 | `file-parquet-arrow` | Y | Y | Y | - | - |
| 68 | `file-pdf-docx` | Y | Y | Y | - | - |
| 69 | `file-sqlite-hdf5-binary` | Y | Y | Y | - | - |
| 70 | `file-text-markdown` | Y | Y | Y | Y | - |
| 71 | `file-xml-html` | Y | Y | Y | - | - |
| 72 | `file-yaml-toml-ini` | Y | Y | Y | Y | - |
| 73 | `disp` | Y | - | - | - | - |
| 74 | `graphics` | Y | - | - | - | - |
| 75 | `graphs-algorithms` | Y | Y | Y | - | - |
| 76 | `graph-tree` | Y | Y | Y | - | - |
| 77 | `trees-containers` | Y | Y | Y | - | - |
| 78 | `advanced-math` | Y | Y | Y | - | - |
| 79 | `advmath-calculus-limits` | Y | Y | Y | - | - |
| 80 | `advmath-combinatorics-prob` | Y | Y | Y | - | - |
| 81 | `advmath-diffeq` | Y | Y | Y | - | - |
| 82 | `advmath-geometry-fields` | Y | Y | Y | - | - |
| 83 | `advmath-roots-optimize` | Y | Y | Y | - | - |
| 84 | `advmath-series-approx` | Y | Y | Y | - | - |
| 85 | `control` | Y | Y | Y | - | - |
| 86 | `linalg-decompositions-solvers` | Y | Y | Y | - | - |
| 87 | `linalg-polynomials` | Y | Y | Y | - | - |
| 88 | `linalg-tensors` | Y | Y | Y | - | - |
| 89 | `linalg-vectors-matrices` | Y | Y | Y | - | - |
| 90 | `math` | Y | Y | Y | Y | Y |
| 91 | `matrix-tensor` | Y | Y | Y | - | - |
| 92 | `numerics` | Y | Y | Y | Y | Y |
| 93 | `signals` | Y | Y | Y | - | - |
| 94 | `transforms` | Y | Y | Y | - | - |
| 95 | `dataloader-and-tensordata` | Y | Y | Y | - | - |
| 96 | `dl-data-amp-distributions` | Y | Y | Y | - | - |
| 97 | `dl-distributed-compiler-deploy` | Y | Y | Y | - | - |
| 98 | `dl-domains-vision-text-audio` | Y | Y | Y | - | - |
| 99 | `dl-layers-functional` | Y | Y | Y | - | - |
| 100 | `dl` | Y | Y | Y | - | - |
| 101 | `dl-optimizers-schedules` | Y | Y | Y | - | - |
| 102 | `ml-eval-pipelines-datasets` | Y | Y | Y | - | - |
| 103 | `ml` | Y | Y | Y | - | - |
| 104 | `ml-linear-svm-neighbors` | Y | Y | Y | - | - |
| 105 | `ml-preprocessing-features` | Y | Y | Y | - | - |
| 106 | `ml-trees-ensembles` | Y | Y | Y | - | - |
| 107 | `ml-unsupervised-manifold` | Y | Y | Y | - | - |
| 108 | `model-format-and-serialization` | Y | Y | Y | - | - |
| 109 | `quantization-compression` | Y | Y | Y | - | - |
| 110 | `browser-scraping` | Y | - | - | - | - |
| 111 | `http-client` | Y | Y | Y | - | - |
| 112 | `net-automation` | Y | Y | - | - | - |
| 113 | `net` | Y | Y | Y | - | - |
| 114 | `science-electrical-powersystems` | Y | Y | Y | - | - |
| 115 | `science-electrodynamics` | Y | Y | Y | - | - |
| 116 | `science` | Y | Y | Y | - | - |
| 117 | `science-mechanics-kinematics` | Y | Y | Y | - | - |
| 118 | `science-optics` | Y | Y | Y | - | - |
| 119 | `science-quantum` | Y | Y | Y | - | - |
| 120 | `science-thermodynamics` | Y | Y | Y | - | - |
| 121 | `bus` | Y | - | - | - | - |
| 122 | `daemon` | Y | Y | - | - | - |
| 123 | `driver` | Y | - | - | - | - |
| 124 | `engine` | Y | - | - | - | - |
| 125 | `firmware` | Y | - | - | - | - |
| 126 | `interrupts` | Y | Y | Y | Y | Y |
| 127 | `kernel` | Y | - | - | - | - |
| 128 | `process` | Y | Y | Y | Y | - |
| 129 | `simd` | Y | Y | Y | Y | Y |

Totals per column: `full` 129, `server` 113, `container` 110, `slim` 38, `embedded` 18. The matrix is validated by the closure rule (a script of the conformance kit recomputes closures from the dependency column; results: zero violations for all five profiles).

---

# 4. Computing a Custom Subset

## 4.1 Algorithm

```text
input    images I1..In (and their locked libraries), extra std modules X (for $dynamic use), target layer, host triple
step 1   M0 = union of std modules named in META dependency tables of all images (aliases canonicalized)
step 2   M = closure(M0 U X) over the shipped dependency column
step 3   assert layer rule (no module above the target layer)
step 4   E = eager set intersect M, plus modules promoted by the boot closure rule
step 5   N = native modules in M; libraries for the host triple
step 6   D = data files used by M (certs if any crypto-x509/ssl-tls, tz if time::datetime used, locale if locale used)
step 7   emit runtime.yml, release (PROFILE=trimmed), release.sums, boot image, legal (THIRD_PARTY for D)
step 8   vre verify the result
```

The closure is a plain graph reachability problem over a table; the pure-Vetra form:

```vetra
$import: { $std::collections };

$struct: ModuleNode {
    $var: stem: string;
    $var: deps: $list[string];
}

$fn:"closure"(roots: $list[string], graph: $dict[string, ModuleNode]) -> $list[string] {
    $var: seen: $dict[string, bool] <- {};
    $var: order: $list[string] <- [];
    $var: stack: $list[string] <- roots;
    $while (stack.len() > 0) {
        $var: cur = stack.pop();
        $if (seen.contains(cur)) { continue; }
        seen.insert(cur, true);
        order.push(cur);
        $if (graph.contains(cur)) {
            $for (d in graph.get(cur).unwrap().deps) { stack.push(d); }
        }
    }
    $ret order;
}

$test: "closure_includes_transitive_dependencies" {
    $var: g: $dict[string, ModuleNode] <- {};
    g.insert("fs", ModuleNode { stem: "fs", deps: ["io", "errors"] });
    g.insert("io", ModuleNode { stem: "io", deps: ["errors"] });
    g.insert("errors", ModuleNode { stem: "errors", deps: [] });
    $var: c = closure(["fs"], g);
    assert_eq(c.len(), 3);
}
```

## 4.2 `$dynamic` and Reflection Caveat

Static analysis cannot see names computed at run time. A program using `$dynamic` ingestion or `$std::interpreter` sessions must list extra modules in the build manifest (`$runtime_extra: [..]`, **PENDING CONVENTION R6-VRE-10**) or run on a profile containing them. A trimmed runtime that lacks a dynamically requested module fails with `ERR_MOD_001` naming the profile (Section 1 rule 4), never with a crash.

## 4.3 Size Drivers (Qualitative)

| Driver | Where |
| :--- | :--- |
| native libraries | `numeric`, `secure`, `desktop`, media codecs |
| time-zone, locale, CA data | `share/` |
| the boot image | proportional to the eager closure |
| bytecode | modest: bytecode is compact (fixed 32-bit words) |

Measured sizes are a release-report item; no size is promised by this specification.

---

# 5. Headless Operation

| Aspect | Rule |
| :--- | :--- |
| No terminal | `tty` capability absent; `$std::io` console functions return the bridge's "not a terminal" result; `--color` defaults `never` |
| No display | `graphics-flow` and `desktop` set absent in `server`, `container`, `slim`, `embedded`; a program importing them fails at link time |
| No user | service accounts: `state.*` directories configured explicitly; HOME is not assumed (`VETRA_HOME` may be unset, the runtime home is found by the launcher rules) |
| Logging | to `stderr` (collected by the service manager) or `journal`/`syslog`/`eventlog`; JSON Lines for collectors |
| Signals | `SIGTERM` graceful: delivered as an `$intr` event; the program drains and exits; `--kill-after` (default `5s`) bounds it |
| Service managers | systemd unit `ExecStart=/usr/bin/vre run ...` with `Type=simple`, `KillMode=mixed`; launchd and Windows services analogous; the exit status table applies (a restart policy on `5` and `128+` only is typical, never on `65`/`67` which are configuration errors) |
| Health | `vre info --json` and `vre verify` need no program; a program health endpoint is application-defined |
| Watch mode | `--watch` is a development flag and is refused in `server`/`container` profiles |

Example unit file (as a table, no foreign-language code block):

| Directive | Value |
| :--- | :--- |
| `ExecStart` | `/usr/bin/vre run /srv/app/service.vmar --sandbox '$strict' --limit arena=2G` |
| `Environment` | `VETRA_RUNTIME_HOME=/opt/vetra/vre/1.0.0`, `VETRA_CACHE_DIR=/var/cache/vetra` |
| `User` | dedicated service user |
| `ReadOnlyPaths` | the runtime home |
| `ReadWritePaths` | `/var/cache/vetra /var/log/vetra /var/crash/vetra` |
| `MemoryMax` | above `limits.arena` plus native headroom |
| `Restart` | `on-failure` with `RestartPreventExitStatus=2 3 65 66 67` |

---

# 6. Container Deployment

## 6.1 Image Composition

| Layer | Content | Notes |
| :--- | :--- | :--- |
| base | minimal userland with the platform C library only (distroless style); native bindings need the C library | no shell required; debugging uses an ephemeral debug image |
| runtime | the `container` profile tree at `/opt/vetra/vre/<version>` | read-only |
| application | program images, lock, bundled libraries (module file Section 6.4) at `/app` | read-only |
| config | `conf/` overrides mounted or baked at `/etc/vetra` | |
| state | volumes: `/var/cache/vetra`, `/var/log/vetra` (or stdout logging), `/var/crash/vetra`, checkpoint zone | the only writable paths |

Two shapes are supported: **runtime image** (generic, program mounted at run time) and **application image** (program baked in). An application image is the preferred production shape because the image digest then identifies runtime + program together.

## 6.2 Required Settings

| Item | Value |
| :--- | :--- |
| entrypoint | `vre run /app/service.vmar` (exec form, so signals reach `vre` as PID 1 or under an init that forwards them) |
| PID 1 | `vre` handles `SIGTERM`/`SIGINT` as `$intr` events and reaps its own children (`$std::process`); in a shared PID namespace use an init |
| filesystem | `--read-only` root; writable volumes only as listed |
| user | non-root uid; `policy.allow_superuser` stays false |
| network | `net.offline: true` by default; the program's `net` grants are explicit in `capabilities.yml` |
| memory | the orchestrator sets the memory limit; `engine.host_aware` derives `limits.arena` from it (`50%` default share, tunable) |
| CPU | `cpu.max` derives `sched.threads` |
| devices | none by default; accelerators passed through by the orchestrator need the matching device add-on in the image |
| checkpoints | mount a durable volume as the checkpoint zone; `--ckpt-enable` degrades with a note when the zone is absent, or fails under `--strict` |
| healthcheck | `vre info` (cheap) |
| logs | `log.sink: [stderr]`, `log.format: json` |
| crash dumps | volume or `none`; `crash.include_memory: none` |

## 6.3 Reproducibility

An application image built from deterministic inputs is byte-reproducible: `release.sums`, boot image, `.vmar` (deterministic by construction), the archive of the runtime (sorted, zero mtime). The image digest is therefore a function of the sources and the pinned runtime `BUILD_ID`.

## 6.4 Orchestrator Notes

| Concern | Guidance |
| :--- | :--- |
| rolling update | new image, same config; side-by-side is by image, not by directory |
| autoscaling | each pod is one runtime; `--clones=auto` handles intra-process scaling; do not set `sched.threads` above the CPU limit |
| resource requests | request `limits.arena` plus native headroom; the checkpoint zone is separate storage |
| secrets | pass as files (`--env-file` or mounted files); the runtime never logs secret values; `--env` values appear in process listings, so prefer files |
| multi-tenant | one program per container; in-process multi-tenancy is the embedding model of Section 8 with `$strict` sessions |

---

# 7. Embedding the VRE (Hosting API)

## 7.1 Concept

A **host** is a process that is not `vre` but contains a VRE: a Vetra application hosting plugins, a native application scripting itself, a database loading user-defined functions, a test harness. The VRE ships `libvre-host` (layout file Section 4.10). It exposes the lifecycle of the VVM ([`../vvm/1-architecture-and-goals.md`](../vvm/1-architecture-and-goals.md) Section 6) as an API: create a runtime handle, create instances, load images or libraries, call functions, observe, destroy. The launcher itself is a client of this API (launcher file Section 1: "one launch sequence, several front doors").

## 7.2 Handles

| Handle | Meaning | Analogue |
| :--- | :--- | :--- |
| `Runtime` | one loaded VRE: a runtime home, configuration, policy, verified cache, boot image, native bindings table | `JavaVM` |
| `Instance` | one VM instance: one guest arena, one control stack, one capability set | `JNIEnv`/isolate |
| `Module` | a loaded image (state `located`..`initialized`) | loaded class |
| `Function` | a resolved function id of a module | method id |
| `Value` | a tagged host-visible value (`Value` of the interpreter document) | `jvalue` |
| `Session` | an instance with symbol table and definition history (REPL/evaluation style) | scripting engine |

An instance maps to exactly one guest arena and control stack (VVM Section 3.3); several instances may live in one `Runtime`, each in its own `task_namespace_id` tenant of the host `$vmem` controller.

## 7.3 API Surface (Vetra View)

The Vetra-side hosting module is `$std::interpreter` for sessions (existing) and a thin `$std::vre` surface for runtime and instance management (proposed, **PENDING CONVENTION R6-VRE-09**).

```vetra
$import: { $std::interpreter, $std::vre };

$struct: HostConfig {
    $var: runtime_home: string;
    $var: profile: string;
    $var: arena_mb: u32;
    $var: sandbox: string;
}

$async $fn:"run_untrusted_expression"(src: string) -> Result[f64, InterpError] {
    $var: Session s <- Session::new(SessionConfig {
        mode: EvalMode::Tiered,
        default_tier: 1,
        jit_threshold: 1000,
        sandbox: SandboxLimits {
            max_memory_mb: 64,
            timeout_ms: 250,
            max_steps: 0,
            max_stack_frames: 10000,
            capabilities: [],
            allow_foreign: false,
        },
        history_size: 10,
    });
    $var: $handle[Result[Value, InterpError]] h <- s.eval_async(src);
    $match await h {
        Result::Ok(v)  => { $ret Result::Ok(v.as_f64()); }
        Result::Err(e) => { $ret Result::Err(e); }
    }
}
```

## 7.4 API Surface (Non-Vetra Hosts), as a Table

| Operation | Semantics | Execution class | Failure |
| :--- | :--- | :--- | :--- |
| `runtime_create(config)` | find home (launcher rules), read `release`, merge configuration layers, apply policy ceiling, open log and crash sinks, map boot image | COMPUTE, once per process | configuration/home errors as the launcher table (Section 5 of the launcher file) |
| `runtime_destroy(rt)` | closes instances, unmaps | ASYNC drain | none |
| `runtime_info(rt)` | the `vre info --json` object | COMPUTE | none |
| `runtime_build_id(rt)` | `BUILD_ID` | COMPUTE | none |
| `instance_create(rt, limits, sandbox)` | creates arena and control stack, freezes the capability set | COMPUTE | `$vmem` class when the arena cannot be reserved |
| `instance_load(inst, bytes_or_path)` | loader, verifier, linker, initializer for an image | ASYNC | verifier rejection payload, `ERR_MOD_001` |
| `instance_call(inst, fn, args)` | run a function to completion or until a limit | ASYNC `$handle[Value]` | trap record, session limit codes |
| `instance_pause`, `instance_resume` | via safepoint pending word | ASYNC | none |
| `instance_checkpoint`, `instance_resume_from` | agent-interface checkpoint | ASYNC | `E8314` family |
| `instance_stats(inst)` | counters and `TierStats` | COMPUTE wait-free | none |
| `instance_destroy(inst)` | frees the arena; state `exited` | COMPUTE | none |
| `host_function_register(rt, name, class, fn)` | adds a **host service** to the native table with a capability class and signature | COMPUTE, before instances | duplicate/descriptor errors |
| `config_reload(rt)` | applies live-tunable keys | COMPUTE | refused relaxations logged |
| `log_hook(rt, fn)` | host receives log records | COMPUTE | none |

All operations return typed results; no operation aborts the host process for a guest fault (guest faults are traps inside the instance).

## 7.5 Host Functions (Native Table Extension)

A host can add services to the native table the guest sees through `CALL_NATIVE`:

| Rule | Detail |
| :--- | :--- |
| registration | before the first instance of the runtime; the table is frozen when an instance is created (same rule as the launcher's frozen module list) |
| descriptor | `id`, argument count, result count, **capability class** |
| capability | granted or not by the same policy; an ungranted host service traps with `ERR_INTERP_SANDBOX_VIOLATION` naming the capability |
| pointers | guest pointers are translated and bounds-checked by the bridge; the host never receives a raw guest pointer it can overrun, and the guest never sees a host address |
| reentrancy | a host function may call back into the *same* instance only through the API with the instance's reentrancy rule (a call from inside a native call runs on a new frame of the same control stack and counts against `limits.frames`) |
| cancellation | long host functions poll the bridge cancellation hook so timeouts (`ERR_INTERP_TIMEOUT`) can interrupt them |
| versioning | host service ids live in a host-owned id range; ids of VRE services are reserved |

## 7.6 Value Marshaling

| Direction | Rule |
| :--- | :--- |
| host to guest | scalars by value; strings and byte buffers **copied** into the guest arena (no aliasing of host memory); structured data via the serialization library formats (`$std::serialize`) |
| guest to host | scalars by value; buffers copied out; a result larger than a limit (`limits.output` family) is refused |
| zero copy | only through explicit shared regions mapped into the arena with a declared access class (design; follows the zero-copy tensor sharing idea of the import document Section 3.3) |
| errors | `InterpError` for sessions; trap records for images |

---

# 8. Embedding Scenarios

| Scenario | Profile | Instance policy | Notes |
| :--- | :--- | :--- | :--- |
| Plugin host (a Vetra service loads customer plugins) | `server` | one `$strict` instance per plugin, shared `Runtime` | plugins in a rank-4 root; limits per instance; module cache shared |
| Scripting inside a native application | `embedded` or `slim` | one instance per script context | host functions expose application services |
| User-defined functions in a database engine | `slim` | instance pool, reset between calls (`Session.reset`) | determinism flag `engine.deterministic` for replayable results |
| Test harness | `full` | `engine.deterministic: true`, Tier 1 only | the `vetra test` harness is the model |
| Evaluation of untrusted expressions | `server` | `$strict`, 250 ms budget, no capabilities | the interpreter document's `evaluate_untrusted` pattern |
| Notebook/REPL kernel | `full` | `Session` with history, `$open` policy | the REPL front end is VDK, the engine is VRE |
| Edge device firmware host | `embedded` | single instance, tiny arena | no JIT, no natives beyond host functions |

---

# 9. Threading, Lifetime and Isolation of Hosted Instances

| Aspect | Rule |
| :--- | :--- |
| thread safety of `Runtime` | thread-safe for create/destroy/info; `config_reload` serialized |
| thread safety of `Instance` | owned by one routine; requests from other threads are serialized on the session's FIFO ring (the `Session` rule); a call blocks only its own caller |
| isolation | instances share verified immutable code and the module cache, never mutable state; a trap or limit in one instance does not affect another |
| lifetime | the host owns `Runtime` and `Instance` handles; destroying a `Runtime` with live instances first closes them (state `exited`); modules are never unloaded within an instance (module file Section 11) |
| process-wide state | the host controller `$vetra_host_ctrl` is a singleton per host process; a second `Runtime` in the same process attaches to the same controller with a distinct namespace; a collision of incompatible configuration is `E8310` (singleton collision guard) |
| fork | the runtime is not fork-safe; a host that forks must create a new `Runtime` in the child before use |
| signals | the hosting library installs **no** signal handlers by default (a library must not); `runtime_create` has an option to install the crash-dump handlers for hosts that want them |
| JIT | Tier 2/3 code caches are per `Runtime`; W^X pages are process-global so the host sees executable mappings (document it for hardened hosts that forbid them: set `engine.jit: false`) |

---

# 10. Embedded and Freestanding Targets

The `embedded` profile is the VRE reduced to the `core` and `alloc` base, intended for hosts without a full OS. It is **not** a bare-metal runtime: bare-metal Vetra programs use native compilation (`$baremetal` profile and the freestanding layering of the modules document) and need no VRE. The `embedded` VRE assumes a host that can provide: a memory region for the arena, a monotonic clock (optional), and the host functions the program uses.

| Concern | `embedded` rule |
| :--- | :--- |
| allocation | one pre-reserved arena; no growth; no `$vmem` tiers beyond what the host maps |
| JIT | off (`engine.jit: false`), Tier 1 interpreter only |
| natives | none except host functions; `natives.yml` `deny_unlisted: true` |
| data files | none unless the host mounts them |
| logging | through `log_hook` |
| boot image | the 18-module closure; maps read-only |
| determinism | `engine.deterministic: true` available for replay |
| offload devices | the offload targets of [`../vetra/targets.md`](../../vetra/targets.md) are driven by native programs and device add-ons, not by an `embedded` VRE; an `embedded` runtime on an accelerator target is **not defined** (those targets are offload-only, `E9301` forbids Stage-0 self-hosting there) |

---

# 11. Pending Conventions

| Id | Topic |
| :-- | :--- |
| R6-VRE-09 | hosting API: names, C ABI, `$std::vre` surface, host function registration, marshaling, fork and signal rules |
| R6-VRE-10 | profile definitions and per-profile defaults; `$runtime_extra` manifest key |
| R6-VRE-08 | `vre-trim`, `vre-install`, `vre check-profile`, relation to `AppBundler` |
| R6-VRE-07 | BSD container and service-manager notes |

---

# 12. Cross-Links

[`1-runtime-contents-and-installed-layout.md`](1-runtime-contents-and-installed-layout.md) · [`2-launcher-command-line-and-environment.md`](2-launcher-command-line-and-environment.md) · [`5-runtime-configuration-system.md`](5-runtime-configuration-system.md) · [`3-module-discovery-resolution-and-versioning.md`](3-module-discovery-resolution-and-versioning.md) · [`4-standard-library-as-shipped.md`](4-standard-library-as-shipped.md) · [`6-memory-limits-security-policy-and-diagnostics.md`](6-memory-limits-security-policy-and-diagnostics.md) · [`7-installation-upgrade-and-distribution.md`](7-installation-upgrade-and-distribution.md) · [`9-conformance-testing-and-jre-comparison.md`](9-conformance-testing-and-jre-comparison.md) · [`../vvm/1-architecture-and-goals.md`](../vvm/1-architecture-and-goals.md) · [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) · [`../vetra/targets.md`](../../vetra/targets.md) · [`../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md)
