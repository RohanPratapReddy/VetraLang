# VRE: RUNTIME CONTENTS & INSTALLED DIRECTORY LAYOUT (THE VETRA RUNTIME ENVIRONMENT)

- **NOTE**: The VRE is the second layer of the three-product stack (VVM, VRE, VDK). It is the product you install on a machine so that Vetra programs can *run*; it is the analogue of the Java JRE. It contains the VVM plus everything a program needs around it (standard libraries in shipped form, configuration, data files, native bindings, security policy) and nothing that *authors* programs (compiler, debugger front ends, packager; those are the VDK).
- **NOTE**: Status words used in this file: **DOCUMENTED** (an existing document in `docs/` defines it), **IMPLEMENTED** (exists in `vetra/platform/vvm/interpreter` or `vetra/platform/vdk`), **DESIGN** (this platform set proposes it, source documents are silent), **PENDING CONVENTION** (an undefined convention with an id `R6-VRE-nn`).
- **NOTE**: All Vetra code follows the `$xxx` standard ([`../conventions/dunder-variables-and-special-identifiers.md`](../../conventions/dunder-variables-and-special-identifiers.md)). Directory and file names below are normative for the VRE distribution only where marked; otherwise they are the proposed convention.
- Related VRE files: [`2-launcher-command-line-and-environment.md`](2-launcher-command-line-and-environment.md), [`5-runtime-configuration-system.md`](5-runtime-configuration-system.md), [`3-module-discovery-resolution-and-versioning.md`](3-module-discovery-resolution-and-versioning.md), [`4-standard-library-as-shipped.md`](4-standard-library-as-shipped.md), [`6-memory-limits-security-policy-and-diagnostics.md`](6-memory-limits-security-policy-and-diagnostics.md), [`7-installation-upgrade-and-distribution.md`](7-installation-upgrade-and-distribution.md), [`8-slim-profiles-containers-and-embedding.md`](8-slim-profiles-containers-and-embedding.md), [`9-conformance-testing-and-jre-comparison.md`](9-conformance-testing-and-jre-comparison.md).
- VVM files this set builds on (read them for machine semantics; this file never restates them): [`../vvm/1-architecture-and-goals.md`](../vvm/1-architecture-and-goals.md), [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md).

---

# 0. COMPILATION ON THE TARGET

**Decision (default).** Where the runtime compiles on the target (`vetra run file.vtra`, `eval`, JIT of cached VBF), it uses the streaming pipeline: source -> VBF/DCVBF -> baseline/optimizing JIT -> executable memory ([compilation-engine](../../engines/compilation-engine.md) section 0). No AST is built or shipped; slim profiles may ship VBF only (no front end) or VBF plus front end. Compilation is async with `--async-compile` [`on`] and `--compile-threads` [cores minus one]; the per-function cache lives in the runtime cache directory, keyed by function hash.


## Table of Contents

0. [COMPILATION ON THE TARGET](#0-compilation-on-the-target)
1. [Definition and Boundaries](#1-definition-and-boundaries)
2. [What the VRE Contains](#2-what-the-vre-contains)
3. [Reference Layout of an Installed Runtime](#3-reference-layout-of-an-installed-runtime)
4. [Directory-by-Directory Specification](#4-directory-by-directory-specification)
5. [Per-Platform Layouts](#5-per-platform-layouts)
6. [Runtime Home Discovery](#6-runtime-home-discovery)
7. [The Runtime Manifest and Release File](#7-the-runtime-manifest-and-release-file)
8. [Writable State: Cache, Logs, Crash Dumps, Data](#8-writable-state-cache-logs-crash-dumps-data)
9. [Integrity of an Installed Tree](#9-integrity-of-an-installed-tree)
10. [Implemented Versus Design](#10-implemented-versus-design)
11. [Pending Conventions](#11-pending-conventions)
12. [Cross-Links](#12-cross-links)

---

# 1. Definition and Boundaries

## 1.1 Definition

**VRE = VVM + the standard libraries and supporting files needed to run Vetra programs.**

| Term | Meaning | Java analogue |
| :--- | :--- | :--- |
| VVM | loader, verifier, interpreter, JIT tiers, memory manager, scheduler, native bridge, agent interface ([`../vvm/1-architecture-and-goals.md`](../vvm/1-architecture-and-goals.md) Section 3) | HotSpot (`libjvm`) |
| VRE | VVM, launcher, shipped standard libraries (`$std::*`), module path machinery, configuration, data files, native binding libraries, security policy files | JRE (`java`, `lib/modules`, `conf`, `lib/security`) |
| VDK | compiler, debugger front ends, profiler front end, build system, packager, installer authoring | JDK (`javac`, `jdb`, `jlink`, `jpackage`) |
| runtime home | the root directory of one installed VRE version | `JAVA_HOME` |
| program | one or more `.vmar` images (or a container of images) plus the library set they need | an application jar plus its class path |

A machine that only *runs* programs installs the VRE. A developer machine installs the VDK, which depends on a VRE (the VDK ships its own copy of the same runtime tree under its home so that `vetra run` works without a second install; see [`7-installation-upgrade-and-distribution.md`](7-installation-upgrade-and-distribution.md) Section 3).

## 1.2 Inclusion Rule

An item belongs to the VRE if and only if a *verified, already-built* program can fail to start or fail to behave identically without it. An item belongs to the VDK if it only matters while *producing* an image.

| Item | VRE | VDK | Reason |
| :--- | :-: | :-: | :--- |
| VVM loader, verifier, interpreter, JIT, scheduler | yes | no | executes images |
| Standard library `.vlib` bytecode (`$std::*`) | yes | no | linked at load (see [`4-standard-library-as-shipped.md`](4-standard-library-as-shipped.md)) |
| Standard library **source** (`docs/std` specs, `.vtra` sources) | no | yes | needed only to compile against or to debug into |
| Lexer, parser, semantic analysis, VIR, bytecode generator | no | yes | authoring tools ([`../vvm/1-architecture-and-goals.md`](../vvm/1-architecture-and-goals.md) Section 1.2) |
| `vetra run`, `vre` launcher | yes | yes | launching is a runtime function |
| `vetra build`, `vetra make`, `vetra check`, `vetra fmt`, `vetra lint`, `vetra pkg publish` | no | yes | authoring |
| `vetra pkg` *fetch/sync* of runtime dependencies | optional (`vre pkg`) | yes | a runtime may need to fetch library roots; see [`3-module-discovery-resolution-and-versioning.md`](3-module-discovery-resolution-and-versioning.md) Section 8 |
| Debugger front ends (`vetra debug` REPL, DAP server) | no | yes | VVM exposes only the agent interface |
| Agent interface inside the VVM (breakpoints, checkpoints, sampling) | yes | no | part of the VVM; disabled unless enabled by policy |
| Crash-dump writer | yes | no | diagnostics of a production run |
| `$std::interpreter` session API (embedding, REPL engine) | yes | no | embedding is a runtime function |
| `vetra repl` front end | optional | yes | the engine is VRE, the console front end is VDK |
| Certificates, locale, time-zone data | yes | no | needed by `$std::ssl`, `$std::time`, `$std::strings` |

## 1.3 What the VRE Is Not

| Not VRE | Where |
| :--- | :--- |
| a second execution engine | the VVM is the only execution engine in the VRE; native ahead-of-time binaries (`ELF64`, `PE32+`, `Mach-O` from `vetra build`) run without a VRE except for the optional shared native bindings (Section 4.7) |
| a package registry client for development | VDK, [`../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) Section 7 |
| the host operating system | reached through the VVM native bridge only |
| a hypervisor or container manager | the VRE can be *placed* in a container (see [`8-slim-profiles-containers-and-embedding.md`](8-slim-profiles-containers-and-embedding.md)) but does not manage containers |

---

# 2. What the VRE Contains

| # | Component | Form in the installed tree | Source of truth |
| :-: | :--- | :--- | :--- |
| 1 | VVM | one shared engine library plus the launcher executable (`bin/`, `lib/`) | `../vvm/*.md` |
| 2 | Launcher | executable `vre` (also reachable as `vetra run` through the unified CLI) | [`2-launcher-command-line-and-environment.md`](2-launcher-command-line-and-environment.md) |
| 3 | Standard libraries | 129 documented library specifications shipped as bytecode `.vlib` archives grouped by family | [`4-standard-library-as-shipped.md`](4-standard-library-as-shipped.md) |
| 4 | Prelude and boot set | the always-loaded `$default` modules (eager set) and their pre-verified cache | Section 4.4 |
| 5 | Native bindings | per-platform shared libraries (`.so`, `.dylib`, `.dll`) that implement `CALL_NATIVE` services for the standard libraries marked native | [`../vvm/8-native-interface-and-system-call-bridge.md`](../vvm/8-native-interface-and-system-call-bridge.md) (VVM set) |
| 6 | Configuration | `vre.yml`, `limits.yml`, `logging.yml`, `modules.yml` | [`5-runtime-configuration-system.md`](5-runtime-configuration-system.md) |
| 7 | Security policy | `policy/` files: capability grants, trust anchors, signer list | [`6-memory-limits-security-policy-and-diagnostics.md`](6-memory-limits-security-policy-and-diagnostics.md) |
| 8 | Certificates | CA bundle for `$std::ssl` / `$std::certifi` | Section 4.8 |
| 9 | Locale data | message catalogs, collation, number/date formats for `$std::strings::locale` | Section 4.9 |
| 10 | Time-zone data | compiled zone database for `$std::time::datetime` | Section 4.9 |
| 11 | Licensing | `legal/` license texts and third-party notices | [`7-installation-upgrade-and-distribution.md`](7-installation-upgrade-and-distribution.md) Section 8 |
| 12 | Runtime manifest | `release` file and `runtime.yml` listing components, hashes, supported ISA revision, profile mask | Section 7 |
| 13 | Diagnostics support | crash-dump writer, `vre` diagnostic subcommands (`vre info`, `vre verify`, `vre list-modules`) | [`6-memory-limits-security-policy-and-diagnostics.md`](6-memory-limits-security-policy-and-diagnostics.md) |
| 14 | Hosting library | the embedding API library and headers for non-Vetra hosts | [`8-slim-profiles-containers-and-embedding.md`](8-slim-profiles-containers-and-embedding.md) |

## 2.1 What Each Component Needs From the Host

| Component | Host requirement |
| :--- | :--- |
| VVM interpreter (Tier 1) | a 64-bit little-endian CPU, an address-space reservation of the guest arena (default `128 MiB`, `arena_hint` of the image is a hint), no JIT permission needed |
| VVM JIT tiers (Tier 2, Tier 3; DESIGN) | permission to create writable-then-executable memory under W^X rules (`mprotect` on Linux/BSD, `MAP_JIT` plus `pthread_jit_write_protect_np` on macOS, `VirtualProtect` on Windows) as already required by [`../vetra/targets.md`](../../vetra/targets.md) per-target gate lists; when absent the VVM stays at Tier 1 |
| Native bindings | the platform C library and the dynamic loader |
| Certificates | none at run time; read from `share/certs` |
| Crash-dump writer | a writable directory (Section 8) |

**See also (VBF)**: a runtime that rebuilds sealed binaries for the local OS and CPU needs a lowering component (VBF 2.0 reader and verifier including the VLZ decoder and the import identity resolver, back end for the local target, assembler, linker); it is proposed as a VRE component in [`../vbf/15-cross-platform-recompilation-procedure.md`](../vbf/15-cross-platform-recompilation-procedure.md) Section 2 (**R8-VBF-24**). The runtime layout above does not yet list it.

---

# 3. Reference Layout of an Installed Runtime

The reference layout is the **Unix-style** layout; every other platform is a mapping of it (Section 5).

```text
<runtime-home>/                         (example: /opt/vetra/vre/1.0.0)
  bin/
    vre                                 launcher (also installed as `vetra-run`)
    vre-info                            diagnostics: prints release, limits, policy, module path
    vre-verify                          verifies an installed tree against `release.sums`
    vre-pkg                             optional: fetch runtime library roots (offline when absent)
  lib/
    libvvm.so                           the VVM engine (shared form)
    libvre-host.so                      the embedding (hosting) API
    std/
      core/        *.vlib               family `core` (33 module libraries)
      math/        *.vlib               family `math` (17)
      ml-dl/       *.vlib               family `ml-dl` (15)
      db/          *.vlib               family `db` (5)
      file/        *.vlib               family `file` (12)
      crypto/      *.vlib               family `crypto` (9)
      net/         *.vlib               family `net` (4)
      graphs/      *.vlib               family `graphs` (3)
      graphics-flow/ *.vlib             family `graphics-flow` (2)
      science/     *.vlib               family `science` (7)
      systems/     *.vlib               family `systems` (9)
      backend/     *.vlib               family `backend` (6)
      devtools/    *.vlib               family `devtools` (7)
    native/
      linux-x86_64/   *.so              native-binding libraries for this host triple
      (other triples appear only in multi-target runtimes)
    boot/
      boot.vimg                         pre-verified, pre-linked eager set (the boot image)
      boot.vimg.sum                     digest of the boot image
  conf/
    vre.yml                             main runtime configuration
    limits.yml                          memory and resource limits
    logging.yml                         logging and diagnostics
    modules.yml                         module path, package roots, allowed registries
    policy/
      capabilities.yml                  capability grants by program identity
      trust.yml                         trusted signers and trust anchors
      sandbox-profiles.yml              named sandbox profiles
      natives.yml                       allow-list of native services
  share/
    certs/
      ca-bundle.pem                     trust anchors for `$std::ssl`
      revoked.txt                       distrust list
    locale/                             locale catalogs (per language-region)
    tz/                                 compiled time-zone database
    schemas/                            JSON schemas of the configuration files
    completions/                        shell completions for `vre`
  legal/
    LICENSE
    NOTICE
    THIRD_PARTY.txt
  release                               key=value release descriptor (Section 7)
  runtime.yml                           component manifest (Section 7)
  release.sums                          SHA-256 of every file in the tree
  var/                                  default location of writable state when the tree is user-owned
    cache/                              verified-module cache, JIT profile hints
    log/                                logs
    crash/                              crash dumps
    run/                                pid and lock files
```

Rules:

1. Everything outside `var/` is **immutable after installation**: it can be placed on a read-only file system or an image layer.
2. `var/` is a convenience default; production installations point writable state elsewhere through `VETRA_CACHE_DIR` and the `state.*` keys of `vre.yml` (see [`5-runtime-configuration-system.md`](5-runtime-configuration-system.md)).
3. A runtime home is **relocatable**: no absolute path is baked in; every path is resolved relative to the home found by the launcher (Section 6).
4. The set of family directories under `lib/std` is exactly the 13 groups of `docs/std`; an installation without a family (slim profile) omits the directory and records the omission in `runtime.yml`.

---

# 4. Directory-by-Directory Specification

## 4.1 `bin/`

| File | Purpose | Notes |
| :--- | :--- | :--- |
| `vre` | the runtime launcher (see [`2-launcher-command-line-and-environment.md`](2-launcher-command-line-and-environment.md)) | single executable; statically linked against `libvvm` in the *static* distribution form |
| `vre-info` | prints the effective runtime facts (release, ISA revision, profile mask, active config layers, module path, limits) | equals `vre info`; kept as a separate small executable so health checks need no argument parsing |
| `vre-verify` | verifies `release.sums`, the boot image digest and every `.vlib` digest | exits `0` on success, `6`-class integrity failures are mapped in the launcher file |
| `vre-pkg` | optional runtime-side fetch of declared library roots | omitted from the slim and container profiles; the runtime then works offline only |

The unified `vetra` executable of the VDK is *not* part of the VRE; `vetra run` of the VDK execs the same VVM through the same hosting library. See the CLI documents [`../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) Section 1.

## 4.2 `lib/libvvm`

The VVM engine as a shared library, versioned by the **VVM engine version** and the **ISA revision** it accepts (`isa_rev` of the image header, [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 2). Two engines of different ISA revisions can live side by side only in different runtime homes (Section 5 of [`7-installation-upgrade-and-distribution.md`](7-installation-upgrade-and-distribution.md)).

The engine library exports no symbol other than the hosting API (Section 4.10); all internal symbols are hidden so that two VRE versions loaded into one host process do not collide.

## 4.3 `lib/std/<family>/*.vlib`

The standard library as shipped. Each module spec in `docs/std/<family>/` becomes **one `.vlib` archive** (the modules document already states that "the toolchain std is shipped as `.vlib` per module" in [`../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) Section 4.4). A `.vlib` here is a bytecode library: a set of `.vmar` modules, an export table and a manifest. Its exact container is **PENDING CONVENTION (R6-VRE-03)** because the image document defines a single-module container and leaves "container of containers" open (`R6-VVM-04` in [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 12).

| Property | Rule |
| :--- | :--- |
| Name | `<spec-stem-without-std-prefix>.vlib` where the spec file is `std-<stem>-library.md` (for example `std-fs-library.md` -> `fs.vlib`) |
| Content | bytecode only; no source, no debug sections by default (the `HAS_DEBUG` flag clear), `LINES` retained for trap diagnostics |
| Integrity | each contained image keeps its `crc32c`, `code_sha256` and `content_sha256`; the `.vlib` adds a manifest digest listed in `release.sums` |
| Verification | verified once at install time (`vre-verify`) and again, with caching, by the VVM verifier the first time a module is loaded in a process (the 13 ordered checks) |
| Native counterpart | when the module is marked native in the shipped-library table, a same-named library exists in `lib/native/<host-triple>/` |

## 4.4 `lib/boot/`

The **boot image** is the pre-linked, pre-verified union of the *eager* set: the modules every program may touch (`$std::errors`, `$std::sync`, `$std::time`, `$std::io`, `$std::strings`, `$std::format`, `$std::collections`, `$std::stl`, `$std::memops`, `$std::numerics`, `$std::process`, ... see the loading column of the shipped-library table). Rationale and analogue: the Java class-data-sharing archive (CDS) that maps pre-parsed core classes at start-up.

| Property | Rule |
| :--- | :--- |
| Producer | the installer or `vre-verify --rebuild-boot`; never the program |
| Consumer | the VVM loader, which maps it read-only and skips re-verification of each member (digest check of the whole file only) |
| Staleness | the boot image records the digests of its member `.vlib` files and the engine's ISA revision; any mismatch makes the loader ignore it and fall back to per-module loading (slower, never wrong) |
| Determinism | byte-identical for identical inputs (same rule as `.vmar`, [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 10) |

## 4.5 `lib/native/<host-triple>/`

Native bindings for the standard-library modules whose loading mode is *native*. The directory name is the canonical triple of [`../vetra/targets.md`](../../vetra/targets.md) Section 1 (for example `x86_64-unknown-linux-gnu`, `aarch64-apple-darwin`). Each library implements a set of `CALL_NATIVE` service ids with the capability class recorded in the shipped-library table, and each is loaded only when a loaded module's native constants name one of its services. The loader compares descriptors with the host table and refuses disagreement before execution (image format Section 6.3).

| Rule | Detail |
| :--- | :--- |
| Allow-list | `conf/policy/natives.yml` lists the services a deployment permits; an unlisted service is not bound |
| Signing | every native library carries a detached signature checked against `conf/policy/trust.yml` when policy `natives.require_signed` is `true` (default `true` in the `server` and `container` profiles); signature format is **PENDING CONVENTION (R6-VRE-17)** |
| Absence | a missing native library for a *required* binding makes the importing module fail to link with `ERR_MOD_001`; an *optional* binding degrades to the bytecode fallback where the module spec defines one |
| Accelerator offload | device libraries (`PTX`, `HSACO`, `SPIR-V`, `NEFF`, `TPU-Bin`, per [`../vetra/targets.md`](../../vetra/targets.md)) are **not** part of the base VRE; they are optional *device add-ons* in `lib/native/<device-target>/` |

**Design for the signature format (R6-VRE-17, code sealing set)**: a native library carries a **detached signature** `<library>.vsig`: a seal container in `sign` mode with one `EXTERNAL_REF` section holding the SHA-256 of the library file, Ed25519 pure signature, verified strictly against a signer of `trust.yml` that has scope `native`; the check is bound to the opened file descriptor, not the path, before the path is handed to the system loader. Libraries loaded only by the VRE's own loader may be fully sealed (encrypted). Format: [`../seal/3-container-format.md`](../seal/3-container-format.md) Sections 5 and 8.2; trust: [`../seal/4-keys-trust-and-distribution.md`](../seal/4-keys-trust-and-distribution.md) Section 4. The runtime also gains, when sealing is installed, an agent identity, a private `SEALROOT` state tree and the policy file `conf/policy/seal.yml` ([`../seal/5-cli-commands-and-toggles.md`](../seal/5-cli-commands-and-toggles.md) Section 6); these are DESIGN and are not part of the reference layout above.

## 4.6 `conf/`

Configuration files, all YAML with the layer-merge semantics of the CLI `config.yml` ([`../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 6.2). Contents are specified in [`5-runtime-configuration-system.md`](5-runtime-configuration-system.md) and [`6-memory-limits-security-policy-and-diagnostics.md`](6-memory-limits-security-policy-and-diagnostics.md). Files in `conf/` are *system layer* defaults and are replaced on upgrade only if unmodified (Section 6 of [`7-installation-upgrade-and-distribution.md`](7-installation-upgrade-and-distribution.md)).

## 4.7 `conf/policy/`

| File | Content |
| :--- | :--- |
| `capabilities.yml` | grants by program identity (image `content_sha256`, signer, or path glob): the capability classes of the native bridge (`fs`, `net`, `process`, `ffi`, `env` as enumerated by the interpreter sandbox, [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Section 23.5) |
| `trust.yml` | trusted signer public keys and the revocation list, for signed images (`SIGNED` flag) and signed native libraries |
| `sandbox-profiles.yml` | named profiles (`$strict`, `$default`, `$open`) expressed with the `SandboxLimits` fields |
| `natives.yml` | allow-list of native service ids and the capability class each requires |

## 4.8 `share/certs/`

| File | Content |
| :--- | :--- |
| `ca-bundle.pem` | PEM bundle of root CAs consumed by `$std::ssl`, `$std::certifi`, `$std::net::tls` ([`../std/crypto/std-crypto-secure-transport-library.md`](../../std/crypto/std-crypto-secure-transport-library.md)) |
| `revoked.txt` | distrust list (hash of SubjectPublicKeyInfo per line) applied on top of the bundle |

The bundle is **data owned by the distribution**, replaceable by the operator (`ssl.ca_bundle` key). The source of the shipped bundle and its update cadence are **PENDING CONVENTION (R6-VRE-13)**.

## 4.9 `share/locale/` and `share/tz/`

| Directory | Used by | Notes |
| :--- | :--- | :--- |
| `share/locale/<lang>-<REGION>/` | `$std::strings::locale`, `$std::format` | message catalogs, collation tailoring, number/date patterns; the fallback chain is `lang-REGION` then `lang` then `C` (the POSIX-like `C` locale is always present) |
| `share/tz/` | `$std::time::datetime` ([`../std/core/std-time-library.md`](../../std/core/std-time-library.md)) | compiled zone database with a `version` file (an IANA-style version string); when the host provides a newer system database and policy `time.use_system_tz` is `true`, the host database wins |

The on-disk forms of both data sets are **PENDING CONVENTION (R6-VRE-14)**.

## 4.10 Hosting library (`lib/libvre-host`)

Exports the embedding API described in [`8-slim-profiles-containers-and-embedding.md`](8-slim-profiles-containers-and-embedding.md). Header files for C hosts ship in the VDK, not the VRE (a runtime-only machine has no need to compile hosts); the VRE ships only the library.

## 4.11 `legal/`

License text, notices and third-party attributions; see [`7-installation-upgrade-and-distribution.md`](7-installation-upgrade-and-distribution.md) Section 8.

---

# 5. Per-Platform Layouts

The supported host targets are the ten of [`../vetra/targets.md`](../../vetra/targets.md). That document is read-only for this set and lists `ELF64`, `PE32+` and `Mach-O` as the host binary formats; it does **not** list any BSD target. BSD layouts below are therefore **PENDING CONVENTION (R6-VRE-07)**: they follow the Unix reference layout and are listed so that the layout is complete if a BSD target is added.

## 5.1 Which Targets Carry a VRE

| # | Target ID | Role for the VRE | VRE host? |
| :-: | :--- | :--- | :-: |
| 1 | `x86_64` (`x86_64-unknown-linux-gnu`, `x86_64-pc-windows-msvc`) | Host runtime | yes |
| 2 | `ARM_64` (`aarch64-unknown-linux-gnu`) | Server/edge runtime | yes |
| 3 | `NVIDIA_GPU` | offload device; driven by a host VRE | no (device add-on) |
| 4 | `AMD_GPU` | offload device | no (device add-on) |
| 5 | `INTEL_GPU` | offload device | no (device add-on) |
| 6 | `GOOGLE_TPU` | offload device | no (device add-on) |
| 7 | `AWS_TRAINIUM_INFERENTIA` | offload device | no (device add-on) |
| 8 | `QUALCOMM_SNAPDRAGON` | heterogeneous SoC host | yes (Linux-style layout on `ELF64`) |
| 9 | `INTEL_APPLE_CHIP` (`x86_64-apple-darwin`) | legacy Mac host | yes |
| 10 | `APPLE_SILICON` (`aarch64-apple-darwin`) | Apple M-series host (16 KiB pages) | yes |

The page size of the host is a property of the VVM arena, not of the layout; `APPLE_SILICON` requires `16384`-byte alignment ([`../vetra/targets.md`](../../vetra/targets.md) Section 4, `E9302`), which the engine library honors independently of image alignment (`.vmar` sections are 16-byte aligned).

## 5.2 Linux (x86_64, ARM_64, Snapdragon)

| Concern | Path |
| :--- | :--- |
| System install | `/opt/vetra/vre/<version>/` with a stable symlink `/opt/vetra/vre/current`; `/usr/bin/vre` symlink optional |
| Distribution package install | `/usr/lib/vetra/<version>/` (read-only tree), `/etc/vetra/` (conf, `conf/` is a symlink target), `/usr/share/vetra/` (share), `/var/cache/vetra/`, `/var/log/vetra/`, `/var/crash/vetra/` |
| User install | `~/.vetra/runtimes/<version>/` (matches the toolchain default `VETRA_HOME=~/.vetra` of [`../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 5.1) |
| Native libraries | `lib/native/x86_64-unknown-linux-gnu` or `lib/native/aarch64-unknown-linux-gnu`; file suffix `.so` |
| Writable state | `$XDG_CACHE_HOME/vetra` / `/var/cache/vetra`; logs to the journal or `/var/log/vetra`; crash dumps to `/var/crash/vetra` |
| JIT W^X | `mmap` + `mprotect`; if a security module forbids it, the VVM stays at Tier 1 and records a note (`ERR_CLI_STRICT_*` family applies only with `--strict`) |
| Snapdragon extras | `lib/native/aarch64-qualcomm-snapdragon/` may carry FastRPC stubs for Hexagon offload (device add-on) |

## 5.3 macOS (INTEL_APPLE_CHIP, APPLE_SILICON)

| Concern | Path |
| :--- | :--- |
| System install | `/Library/Vetra/VRE/<version>/` (bundle-style; `bin/vre` linked in `/usr/local/bin`) |
| User install | `~/.vetra/runtimes/<version>/` |
| Bundle form | `Vetra VRE.framework` containing the same tree under `Versions/<version>/` with `Versions/Current` |
| Native libraries | `lib/native/aarch64-apple-darwin` / `x86_64-apple-darwin`; suffix `.dylib`; `Mach-O` code signature required for every dylib and for `bin/vre` (notarization for distributed installers) |
| Writable state | `~/Library/Caches/Vetra`, `~/Library/Logs/Vetra`, `~/Library/Logs/DiagnosticReports` for crash dumps (system crash reporter integration optional) |
| JIT | `MAP_JIT` regions with `pthread_jit_write_protect_np(0/1)` toggling, as in the target gate lists; the hardened-runtime entitlement for JIT is required on distributed binaries |
| Page size | `16 KiB` on Apple silicon; arena sizes are rounded up to it |
| Time zone / certificates | the system database and keychain trust may be selected by `time.use_system_tz` and `ssl.use_system_store`; the bundled copies are the fallback |

## 5.4 Windows (x86_64-pc-windows-msvc)

| Concern | Path |
| :--- | :--- |
| System install | `%ProgramFiles%\Vetra\VRE\<version>\` |
| User install | `%LOCALAPPDATA%\Vetra\runtimes\<version>\` (matches `VETRA_HOME` = `%LOCALAPPDATA%\Vetra`) |
| Layout mapping | `bin\vre.exe`, `bin\vvm.dll` (the engine), `lib\std\<family>\*.vlib`, `lib\native\x86_64-pc-windows-msvc\*.dll`, `conf\`, `share\`, `legal\` |
| Writable state | `%LOCALAPPDATA%\Vetra\cache`, `%LOCALAPPDATA%\Vetra\log`, crash dumps in `%LOCALAPPDATA%\Vetra\crash` (optionally registered with Windows Error Reporting local dumps) |
| PATH handling | the installer adds `bin\` to `PATH` for the scope chosen (user or machine); `vre.exe` never rewrites `PATH` at run time |
| JIT | `VirtualAlloc`/`VirtualProtect` RW -> RX flips; Control Flow Guard compatible stubs |
| Path semantics | module paths use `/` internally; the launcher accepts both separators and normalizes (Section 7 of the module file); case-insensitive file systems are handled by exact-case verification of module file names |
| Signals | `Ctrl-C` and `Ctrl-Break` map to `$intr` events; exit statuses follow the CLI table where `128+signo` is replaced by the native exception code mapping in the launcher file |

## 5.5 BSDs (PENDING CONVENTION R6-VRE-07)

| Concern | FreeBSD / NetBSD / OpenBSD (proposed) |
| :--- | :--- |
| System install | `/usr/local/vetra/vre/<version>/`; ports/pkgsrc packages use `/usr/local/lib/vetra`, `/usr/local/etc/vetra` |
| Native libraries | `lib/native/<triple>/*.so`; triples are not in the target matrix |
| JIT W^X | OpenBSD enforces W^X strictly (no simultaneous RW and X, `mprotect` flips only); NetBSD PaX MPROTECT requires an explicit exemption; FreeBSD permits flips |
| Entropy, time zone, certificates | `getentropy`, `/usr/share/zoneinfo`, the system certificate store may be selected by the same `use_system_*` keys |
| Status | no BSD target exists in `docs/vetra/targets.md`; a BSD VRE needs a target-matrix row first. Until then only the layout above is reserved |

## 5.6 Layout Equivalence Table

| Reference (Unix) | Linux package | macOS | Windows |
| :--- | :--- | :--- | :--- |
| `bin/vre` | `/usr/bin/vre` | `/usr/local/bin/vre` | `bin\vre.exe` |
| `lib/libvvm.so` | `/usr/lib/vetra/<v>/libvvm.so` | `lib/libvvm.dylib` | `bin\vvm.dll` |
| `lib/std/**/*.vlib` | `/usr/lib/vetra/<v>/std/` | `lib/std/` | `lib\std\` |
| `lib/native/<triple>/` | `/usr/lib/vetra/<v>/native/` | `lib/native/<triple>/*.dylib` | `lib\native\<triple>\*.dll` |
| `conf/` | `/etc/vetra/` | `/Library/Preferences/Vetra/` | `%ProgramData%\Vetra\conf\` |
| `share/` | `/usr/share/vetra/` | `share/` | `share\` |
| `var/cache` | `/var/cache/vetra/` | `~/Library/Caches/Vetra/` | `%LOCALAPPDATA%\Vetra\cache\` |
| `var/log` | `/var/log/vetra/` | `~/Library/Logs/Vetra/` | `%LOCALAPPDATA%\Vetra\log\` |
| `var/crash` | `/var/crash/vetra/` | `~/Library/Logs/DiagnosticReports/` | `%LOCALAPPDATA%\Vetra\crash\` |

---

# 6. Runtime Home Discovery

The launcher finds its runtime home in this order (first hit wins), mirroring the way `java` finds its own `JAVA_HOME` from the location of the executable:

| Rank | Source | Notes |
| :-: | :--- | :--- |
| 1 | `--runtime-home <dir>` | explicit; validated against `release` (Section 7) |
| 2 | `VETRA_RUNTIME_HOME` environment variable | **PENDING CONVENTION (R6-VRE-01)**: the CLI documents define `VETRA_HOME` as the *toolchain* root; the VRE-only name is proposed |
| 3 | the parent of the directory that contains the running `vre` executable, if it holds a `release` file | the relocatable default; symlinks are resolved first |
| 4 | `$VETRA_HOME/runtimes/current` | the toolchain root default of the CLI documents |
| 5 | the platform system location of Section 5 | `/opt/vetra/vre/current`, `/Library/Vetra/VRE/Current`, `%ProgramFiles%\Vetra\VRE\current` |

If no candidate has a valid `release` file the launcher exits with the CLI configuration class (`3`-class "missing build/manifest file" is reserved for projects; the launcher reuses `ERR_CLI_BAD_FLAG`, exit `2`, for an invalid explicit path and `ERR_CLI_EXEC_BINARY_INVALID`, exit class of the CLI table, when the found tree is not a VRE; the full launcher mapping is in [`2-launcher-command-line-and-environment.md`](2-launcher-command-line-and-environment.md) Section 5).

```vetra
$import: { $std::fs, $std::process };

$struct: RuntimeHome {
    $var: root: string;
    $var: version: string;
    $var: isa_rev: u16;
    $var: source: string;      # "flag", "env", "exe-parent", "toolchain", "system"
}

$fn:"find_runtime_home"(flag: string) -> Result[RuntimeHome, string] {
    $if (flag != "") {
        $ret read_release(flag, "flag");
    }
    $var: env_root = $std::process::env_get("VETRA_RUNTIME_HOME");
    $if (env_root.is_some()) {
        $ret read_release(env_root.unwrap(), "env");
    }
    $var: exe_parent = $std::fs::parent($std::fs::parent($std::process::current_exe()));
    $if ($std::fs::exists($std::fs::join(exe_parent, "release"))) {
        $ret read_release(exe_parent, "exe-parent");
    }
    $ret Result::Err("no runtime home found");
}
```

---

# 7. The Runtime Manifest and Release File

## 7.1 `release`

A flat `key=value` file readable without a YAML parser (so a shell script or a monitoring agent can read it, analogue of the JDK `release` file).

| Key | Example | Meaning |
| :--- | :--- | :--- |
| `VRE_VERSION` | `1.0.0` | semantic version of the runtime distribution |
| `VVM_VERSION` | `1.0.0` | version of the engine library |
| `ISA_REV` | `1` | highest `isa_rev` the engine accepts (image header, `0` is rejected) |
| `PROFILE_MASK` | `0x0001` | profiles built in: bit 0 P0, 1 P1, 2 P2, 3 PF ([`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 9); the implemented engine builds only the integer profile |
| `EDITION` | `2026` | language edition the shipped `$std` is stable under (see [`../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) Section 4.4) |
| `HOST_TRIPLE` | `x86_64-unknown-linux-gnu` | triple the native libraries were built for |
| `STD_FAMILIES` | `core,math,...` | families present (a slim profile lists fewer) |
| `PROFILE` | `full` | distribution profile name (`full`, `server`, `slim`, `container`, `embedded`) |
| `BUILD_ID` | content hash | hash of `release.sums`; stable across rebuilds of identical inputs |
| `TOOLCHAIN` | `vetra 1.0.0` | toolchain that produced the standard-library bytecode |

No timestamp, host name or path enters `release` (reproducible builds, Section 3.8 of [`../conventions/directives-and-build-profiles.md`](../../conventions/directives-and-build-profiles.md)).

## 7.2 `runtime.yml`

```yaml
runtime:
  version: 1.0.0
  engine: { isa_rev: 1, profile_mask: 1 }
  host_triple: x86_64-unknown-linux-gnu
  profile: full
  families: [core, math, ml-dl, db, file, crypto, net, graphs, graphics-flow, science, systems, backend, devtools]
  modules:
    fs:      { family: core,   layer: std,   loading: eager,  native: false, digest: "sha256:..." }
    crypto:  { family: crypto, layer: alloc, loading: native, native: true,  digest: "sha256:..." }
  boot:
    image: lib/boot/boot.vimg
    members: [errors, sync, time, io, strings, collections]
  data:
    certs: { path: share/certs/ca-bundle.pem, version: "..." }
    tz:    { path: share/tz, version: "..." }
```

`runtime.yml` is the machine-readable twin of the shipped-library table in [`4-standard-library-as-shipped.md`](4-standard-library-as-shipped.md); a conformance check (see [`9-conformance-testing-and-jre-comparison.md`](9-conformance-testing-and-jre-comparison.md)) compares the two.

---

# 8. Writable State: Cache, Logs, Crash Dumps, Data

| Kind | Default directory (Unix reference) | Content | Lifetime | Safe to delete |
| :--- | :--- | :--- | :--- | :-: |
| Verified-module cache | `var/cache/modules/` | content-hash keyed marks that a `.vmar` passed verification, plus pre-linked descriptors (design: image document Section 6.1 "cached by content hash") | until `cache.max_size` (default `10 GiB`, the CLI key `cache.max_size`) | yes |
| Profile hints | `var/cache/profile/` | `ICHINTS`/`OSRMAP` hints from earlier runs, keyed by image hash (flag `HAS_PROFILE_DATA`) | LRU | yes |
| Translation cache | `$VETRA_CACHE_DIR/.cache/$translate` | native libraries of `$translate` snippets (only when policy allows foreign snippets, `allow_foreign`) | per policy | yes |
| Checkpoints | the `$boot_hot_ckpt_zone` provisioned by the host, not a VRE directory | slots of `--ckpt-enable` runs | TTL `24h` default, `30m..7d` bounds, deleted on clean exit ([`../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) Section 1.3) | no (needed to resume) |
| Logs | `var/log/` | `vre.log` plus rotated files (see the diagnostics file) | rotation policy | yes |
| Crash dumps | `var/crash/` | one directory per crash (see the diagnostics file) | `crash.keep` count / age | yes after reporting |
| Locks and pids | `var/run/` | single-instance guards for the runtime cache, the `$vetra_host_ctrl` singleton collision guard (`E8310`) is a *host* guard, not a file | process lifetime | n/a |

**Rule**: the VRE never writes outside `var/`, the configured state directories, the program's own directories and the paths a program was granted; the installed tree is opened read-only after installation, which is what lets a container run with `--read-only`.

---

# 9. Integrity of an Installed Tree

| Mechanism | Covers | Checked by |
| :--- | :--- | :--- |
| `release.sums` | every file in the tree except `var/` and `conf/` files marked `config` | `vre-verify` |
| `BUILD_ID` | the sums file | `vre info`, the hosting API `runtime_build_id` |
| per-image `crc32c`, `code_sha256`, `content_sha256` | each `.vmar` inside a `.vlib` | the VVM verifier |
| native library signature | each native library | the loader when policy requires (Section 4.5) |
| installer signature | the distribution archive | the installer and package managers ([`7-installation-upgrade-and-distribution.md`](7-installation-upgrade-and-distribution.md)) |

An installed tree failing `vre-verify` is **not repaired at run time**; the launcher refuses to start in `--strict` mode and runs with a warning otherwise (the module-level verifier still runs on every module, so an altered `.vlib` cannot execute unverified).

---

# 10. Implemented Versus Design

| Item | Status | Evidence |
| :--- | :--- | :--- |
| Engine (integer profile), verifier, container, tool `vmtool run`/`exec`/`verify` | IMPLEMENTED | [`../vvm/1-architecture-and-goals.md`](../vvm/1-architecture-and-goals.md) Section 9.1 |
| Launcher exit statuses `65`, `66`, `67` for the implemented tool | IMPLEMENTED | VVM architecture Section 6.3 |
| Unified `vetra run` CLI contract (flags, env, exit codes) | DOCUMENTED | `docs/cli` |
| `.vlib` per module, `--gc-modules` trimming | DOCUMENTED (statement only) | modules document Section 4.4 |
| Installed layout, boot image, `release`, `runtime.yml`, `conf/`, `share/`, `policy/` | DESIGN | this set |
| Standard library compiled to `.vmar` | DESIGN: the implemented compiler reaches the integer profile only; the library bodies need the richer dialect (Track B of the capability ladder) | VVM architecture Section 9.3 |

---

# 11. Pending Conventions

| Id | Topic | Proposal in this set |
| :-- | :--- | :--- |
| R6-VRE-01 | runtime home variable and discovery | `VETRA_RUNTIME_HOME`, order of Section 6 |
| R6-VRE-03 | `.vlib` container format | archive of `.vmar` plus manifest and export table |
| R6-VRE-07 | BSD targets and layouts | Section 5.5; needs target-matrix rows |
| R6-VRE-13 | CA bundle source and cadence | distribution-owned, operator replaceable |
| R6-VRE-14 | locale and time-zone data formats | catalogs plus compiled zone database with a version file |
| R6-VRE-17 | native library signature format | detached signature checked against `trust.yml` |
| R6-VRE-18 | DCVBF acceptance and `dcvbf.*` policy keys | VRE reads DCVBF like VBF; launcher never back-converts; see `5` Section 4.7 and `6` Section 6.6 |

The remaining ids (R6-VRE-02, 04..06, 08..12, 15, 16) are defined in the sibling files that own the topic; `R6-VRE-18` (DCVBF acceptance and `dcvbf.*` keys) is defined in `vre/5` Section 4.7 and `vre/6` Section 6.6.

`R6-VRE-17` has a design in the code sealing set (detached `.vsig` of native libraries against `trust.yml` scope `native`); the seal ids are `R7-SEAL-01` to `R7-SEAL-21` (`R7-SEAL-07`, the VBF integration contract, is resolved by the VBF set) ([`../seal/10-conformance-failure-modes-and-pending.md`](../seal/10-conformance-failure-modes-and-pending.md) Section 6).

---

# 12. Cross-Links

[`../vvm/1-architecture-and-goals.md`](../vvm/1-architecture-and-goals.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) · [`2-launcher-command-line-and-environment.md`](2-launcher-command-line-and-environment.md) · [`5-runtime-configuration-system.md`](5-runtime-configuration-system.md) · [`3-module-discovery-resolution-and-versioning.md`](3-module-discovery-resolution-and-versioning.md) · [`4-standard-library-as-shipped.md`](4-standard-library-as-shipped.md) · [`6-memory-limits-security-policy-and-diagnostics.md`](6-memory-limits-security-policy-and-diagnostics.md) · [`7-installation-upgrade-and-distribution.md`](7-installation-upgrade-and-distribution.md) · [`8-slim-profiles-containers-and-embedding.md`](8-slim-profiles-containers-and-embedding.md) · [`9-conformance-testing-and-jre-comparison.md`](9-conformance-testing-and-jre-comparison.md) · [`../vetra/targets.md`](../../vetra/targets.md) · [`../cli/vetra-debug-execute-and-checkpoint-cli.md`](../../cli/vetra-debug-execute-and-checkpoint-cli.md) · [`../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md)
