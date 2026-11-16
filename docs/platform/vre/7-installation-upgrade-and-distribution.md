# VRE INSTALLATION, UPGRADE, ROLLBACK, SIDE-BY-SIDE VERSIONS, LICENSING AND DISTRIBUTION PACKAGING

- **NOTE**: The documents define the **toolchain** install/uninstall of *packages* (`vetra install`, `vetra uninstall`, `<root>/.install.yml`, `ERR_CLI_INSTALL_CONFLICT`: [`../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 3.6), the toolchain home `VETRA_HOME` and the distribution of *application* packages (`registrar.pkg.yml`, `.vpkg`: [`../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) Section 7). They define **no installer for the runtime itself**. The only packager text is the desktop-application `AppBundler` and updater of [`../std/devtools/std-devtools-gui-library.md`](../../std/devtools/std-devtools-gui-library.md) and [`../std/backend/std-backend-desktop-library.md`](../../std/backend/std-backend-desktop-library.md) (NSIS/MSI, `.app` replacement, Ed25519 over SHA-512 digests). This file therefore proposes the runtime distribution model by **reusing** those mechanisms and marks every new convention PENDING.
- Layout and files: [`1-runtime-contents-and-installed-layout.md`](1-runtime-contents-and-installed-layout.md). Profiles: [`8-slim-profiles-containers-and-embedding.md`](8-slim-profiles-containers-and-embedding.md).
- Analogue: JDK/JRE installers, `jlink`/`jpackage`, `update-alternatives`, SDKMAN, package-manager JRE packages.

---

## Table of Contents

1. [Distribution Artifacts](#1-distribution-artifacts)
2. [Installation Scopes and Targets](#2-installation-scopes-and-targets)
3. [Relation of the VRE to the VDK Install](#3-relation-of-the-vre-to-the-vdk-install)
4. [Installation Procedure](#4-installation-procedure)
5. [Side-by-Side Versions and Selection](#5-side-by-side-versions-and-selection)
6. [Upgrade](#6-upgrade)
7. [Rollback and Uninstall](#7-rollback-and-uninstall)
8. [Licensing, Notices and SBOM](#8-licensing-notices-and-sbom)
9. [Packaging an Application With a Runtime](#9-packaging-an-application-with-a-runtime)
10. [Signing, Provenance and Reproducibility](#10-signing-provenance-and-reproducibility)
11. [Release Channels, Support Policy and Version Numbering](#11-release-channels-support-policy-and-version-numbering)
12. [Post-Install Verification](#12-post-install-verification)
13. [Pending Conventions](#13-pending-conventions)
14. [Cross-Links](#14-cross-links)

---

# 1. Distribution Artifacts

| Artifact | Contents | Audience |
| :--- | :--- | :--- |
| **Runtime archive** `vre-<version>-<triple>-<profile>.tar.zst` (Windows: `.zip`) | the tree of the layout file, one host triple, one profile | operators, container builders |
| **Runtime package** (`.deb`, `.rpm`, `.pkg`, `.msi`) | the same tree placed per platform (layout file Section 5) plus maintainer scripts | system installs |
| **Universal std bundle** `vre-std-<version>.tar.zst` | the 129 `.vlib` files and `runtime.yml`, no native libraries, no engine | tooling that composes a runtime from parts (slim builder, Section 9) |
| **Native add-on** `vre-native-<version>-<triple>.tar.zst` | `lib/native/<triple>/` only | split distribution |
| **Device add-on** `vre-device-<target>-<version>.tar.zst` | device libraries (`PTX`, `HSACO`, `SPIR-V`, `NEFF`, `TPU-Bin`) for the targets of [`../vetra/targets.md`](../../vetra/targets.md) | GPU/TPU hosts |
| **Container base image** | runtime tree on a minimal base, see the slim-profile file | orchestrated deployments |
| **Application image** | program + libraries + (optionally) a trimmed runtime (Section 9) | end users |
| **Source and docs** | not part of the VRE; VDK | developers |

Archive naming uses the canonical triples (`x86_64-unknown-linux-gnu`, `aarch64-unknown-linux-gnu`, `x86_64-pc-windows-msvc`, `x86_64-apple-darwin`, `aarch64-apple-darwin`, `aarch64-qualcomm-snapdragon`) and the profile names `full`, `server`, `slim`, `container`, `embedded`. Archives are **deterministic** (sorted entries, mtime `0`, uid/gid `0`, normalized modes, fixed zstd level), the rule of the package archive publishing pipeline (modules document Section 7.3) applied to runtime artifacts.

---

# 2. Installation Scopes and Targets

| Scope | Location | Needs privilege | PATH effect |
| :--- | :--- | :-: | :--- |
| user | `~/.vetra/runtimes/<version>/` (Windows `%LOCALAPPDATA%\Vetra\runtimes\<version>\`) | no | symlink `~/.vetra/bin/vre` -> `runtimes/current/bin/vre` |
| machine | `/opt/vetra/vre/<version>/` (and the OS-conventional locations of layout Section 5) | yes | `/usr/local/bin/vre` or `/usr/bin/vre` link |
| application-local | a directory inside an application (Section 9) | no | none; the app launcher passes `--runtime-home` |
| ephemeral | an unpacked archive in a build or CI workspace | no | none |

The host target matrix of [`../vetra/targets.md`](../../vetra/targets.md) decides which archives exist: host runtimes for targets 1, 2, 8, 9, 10; offload targets 3 to 7 receive **device add-ons**, not runtimes.

---

# 3. Relation of the VRE to the VDK Install

| Question | Answer |
| :--- | :--- |
| Does the VDK need a VRE? | yes: `vetra run`, tests and the REPL execute programs, so the VDK **bundles a copy of the same runtime tree** under `$VETRA_HOME/runtimes/<version>/` (the toolchain default home of the CLI documents) |
| Is a separate VRE install needed on a developer machine? | no; only on machines that run programs without the VDK |
| Can the VDK use a different runtime? | yes: `--runtime-home` / `VETRA_RUNTIME_HOME`; a VDK build declares the **minimum** runtime it can drive (ISA revision, `PROFILE_MASK`) |
| Does installing the VRE install any VDK file? | no |
| Version coupling | the VDK produces images with `isa_rev <= its bundled runtime ISA_REV`; a VDK may emit older revisions on request for deployment to older runtimes (cross-version deployment) |
| `vetra install` | installs *package binaries* into `<root>/bin` (CLI Section 3.6); it does not install runtimes. A runtime is installed by the mechanism of this file (archive, package, or `vetra runtime install`, below) |

`vetra runtime {install,list,use,remove,verify}` is proposed as the VDK-side manager of runtimes under `$VETRA_HOME/runtimes` (analogue of `rustup toolchain`, `sdk install java`): **PENDING CONVENTION (R6-VRE-08)**; the CLI documents do not define it. The equivalent runtime-only tool is `vre-install` (below).

---

# 4. Installation Procedure

## 4.1 From an Archive

```text
1  verify archive signature and SHA-256 against the published digest
2  unpack into <scope>/<version>.partial/ (never into the final directory)
3  vre-verify --runtime-home <scope>/<version>.partial     (release.sums, boot image, every .vlib)
4  (re)build the boot image if the profile requires it and the archive omitted it
5  write conf/ from defaults unless an existing system conf is kept (Section 6)
6  atomic rename: <version>.partial -> <version>
7  update the 'current' link only if requested (--set-default); never implicitly on a machine install
8  record the install in <scope>/.install.yml
```

Steps 2 and 6 give **atomicity**: either the complete tree appears, or nothing does; a crash leaves only a `.partial` directory that the next install removes. The record format of `.install.yml` is the one used by `vetra install` (CLI Section 3.6), extended with `runtime: { version, build_id, profile, triple }`.

## 4.2 `.install.yml` Entry

```yaml
runtimes:
  - version: 1.0.0
    build_id: "sha256:..."
    profile: server
    triple: x86_64-unknown-linux-gnu
    root: /opt/vetra/vre/1.0.0
    installed_by: archive          # archive | package | vdk | container
    default: true
    files: release.sums
```

## 4.3 Conflicts

| Conflict | Behavior |
| :--- | :--- |
| the same version and the same `build_id` already installed | no-op, success |
| the same version with a different `build_id` | refused with `ERR_CLI_INSTALL_CONFLICT` (same-version different-content is never silently replaced) unless `--force` |
| a binary name collision of the `vre` link with a non-VRE file | `ERR_CLI_INSTALL_CONFLICT` |
| insufficient privileges for the machine scope | exit `2` with the scope and the missing privilege named |

## 4.4 Package-Manager Installs

| Platform | Package | Notes |
| :--- | :--- | :--- |
| Debian family | `vetra-vre-<major>` (versioned name enables side-by-side), `vetra-vre` meta package (depends on the latest major) | files under `/usr/lib/vetra/<version>/`; `update-alternatives` manages `/usr/bin/vre`; maintainer script runs `vre-verify --rebuild-boot` |
| RPM family | `vetra-vre-<major>` | same; `%config(noreplace)` for `conf/` |
| macOS | signed and notarized `.pkg` installing `/Library/Vetra/VRE/<version>`; Homebrew formula equivalent | hardened-runtime entitlements for JIT |
| Windows | `.msi` per machine, per user via `msiexec` or the NSIS-style installer of the desktop updater text | adds `bin\` to `PATH` for the chosen scope; registers an uninstall entry |
| BSD | port/pkgsrc (`R6-VRE-07`) | |

## 4.5 Installation Key and Seal Agent Creation (design)

When code sealing is installed, the installer additionally: checks entropy health; creates the protected service identity of the seal agent; generates the per-installation Ed25519 key pair (64-byte `seed || public` secret form, checked on load) through the best available OS key store backend; writes the public bundle and a first `trust.yml` entry; prints the fingerprint; and keeps all of it across upgrades (the key survives in-place and side-by-side upgrades and is removed only on an explicit `--purge-keys`). The key is owned by and known only to Vetra: it is never shown or exported in clear. Steps and failure behavior: [`../seal/4-keys-trust-and-distribution.md`](../seal/4-keys-trust-and-distribution.md) Section 3; storage backends and their real guarantees: [`../seal/8-hardening-and-key-stores.md`](../seal/8-hardening-and-key-stores.md) Section 2. Uninstall without `--purge-keys` leaves the key store entry and lists it as orphaned.

---

# 5. Side-by-Side Versions and Selection

Several runtime versions may coexist on one machine; **a runtime home is the unit of isolation**: nothing is shared between homes except the user cache directory, whose entries are content-addressed and therefore safe to share (verified-cache entries record the verifier version they were produced under).

| Mechanism | Detail |
| :--- | :--- |
| directory per version | `<scope>/<version>/` |
| `current` link | selects the default for the scope; changed only by explicit command |
| explicit pin | `--runtime-home`, `VETRA_RUNTIME_HOME`, or a container manifest `requires.runtime` range (module file Section 5.3) |
| automatic selection | if the program records a runtime range (`R6-VVM-04`), the `vre` front-door script searches installed homes and runs the highest satisfying version of the same major; if none satisfies, exit `2` naming the range and the installed versions |
| `vre` multiplexer | `/usr/bin/vre` is a tiny **front door** that resolves a home and `exec`s that home's `bin/vre`; it carries no engine, so upgrading the engine never changes the front door |
| cache sharing | `state.cache_dir` is keyed by `build_id`/verifier version for the parts that depend on the runtime; image-hash keyed parts (profile hints) are shared |
| configuration | system `conf/` is per home; user and project layers are shared across homes (a key unknown to an older home is a warning, never an error, because unknown file keys warn) |
| image compatibility | the rule of module file Section 5.2: ISA revision, profile mask, edition, imported std module digests, native descriptors |
| removal | a home can be removed independently (Section 7) |

Typical situations:

| Situation | Behavior |
| :--- | :--- |
| a new minor runtime is installed, old programs continue | old images run unchanged (ISA revisions are cumulative: a loader accepts all revisions up to its own) |
| a program built with a newer ISA revision meets the old runtime | rejected at load (`isa_rev` higher), named; install the newer runtime |
| a patch runtime fixes `$std::sync` | programs importing `$std::sync` need the digest check to pass: patch runtimes are shipped with *compatible digest declarations* when the fix is behavior-preserving, otherwise the program is re-sealed (module file Section 5.4) |
| two services need different majors | each service pins its home |

---

# 6. Upgrade

## 6.1 In-Place Versus Side-By-Side

**Default is side-by-side**: an upgrade installs the new version next to the old one and moves the `current` link; nothing in the old home is modified. In-place upgrade of a home does not exist (it is the cause of mixed trees). A package manager that installs a "new version of the same package" for a distro layout still uses the versioned directory name (`/usr/lib/vetra/<version>/`), and removes the old version only when the operator allows it (`--purge-old`).

## 6.2 Configuration Handling

| File class | On upgrade |
| :--- | :--- |
| `conf/*.yml` and `conf/policy/*.yml` unmodified (digest equals the previous release's `release.sums` entry) | replaced by the new defaults |
| modified by the operator | kept; the new default is written as `<name>.new`; `vre config diff` shows added, removed and changed keys against the shipped defaults |
| keys removed in the new release | warning `W_CLI_UNKNOWN_CONFIG` at first start, ignored |
| keys whose meaning changed | listed in the release notes and by `vre config diff`; a changed *default* never overrides an explicit operator value |
| policy files | **never** modified automatically; a new release that adds a capability class ships it denied |

## 6.3 State Handling

| State | On upgrade |
| :--- | :--- |
| verified cache | entries from older verifier versions are ignored and aged out (never reused) |
| profile hints | kept (keyed by image hash; hints are advisory) |
| crash dumps, logs | kept |
| checkpoints | **not portable across engine versions** unless the checkpoint header says so; a resume under a different `build_id` is refused with exit `6` (integrity class) and the checkpoint is retained until TTL |
| boot image | rebuilt for the new home |

## 6.4 Upgrade Procedure

```text
1  install new home side by side (Section 4)
2  run: vre --runtime-home <new> verify
3  canary: vre --runtime-home <new> run --dry-run <program>        (resolve, verify, link; do not run)
4  canary: vre --runtime-home <new> run <program>  (staging)
5  switch: vre-install --set-default <version>      (moves 'current')
6  keep the old home for the rollback window
7  after the window: vre-install --remove <old-version>
```

`--dry-run` makes step 3 cheap, and it is the only step that needs no production data.

## 6.5 Compatibility Promise (Proposed)

| Axis | Promise within a major version |
| :--- | :--- |
| images | any image valid on `X.Y` runs on `X.Z`, `Z >= Y`, if it was valid for the *edition* |
| std API | stable items unchanged (stable within an `$edition`) |
| config | files valid for `X.Y` load on `X.Z` (unknown keys only warn) |
| native ABI | the native table is append-only; descriptors of existing services never change |
| `vre` CLI | flags and exit codes are only added |
| checkpoint | not promised across `build_id` |
| crash dump | additive fields only |

A **major** version may remove deprecated std items and raise minimum ISA revisions; the previous major keeps receiving security fixes for the support window of Section 11.

---

# 7. Rollback and Uninstall

## 7.1 Rollback

Because upgrade is side by side, rollback is **moving the `current` link back** (`vre-install --set-default <old>`) plus restarting the services. Rollback never needs the network. Preconditions: the old home still exists; no program resumed from a checkpoint created by the new version in the meantime (those checkpoints belong to the new `build_id`; rolling back with such checkpoints in the zone makes `load_from checkpoint` fail with exit `6`, and the checkpoints can be exported/inspected with the new home, as in the checkpoint management subcommands `list`, `inspect`, `verify`, `prune`, `export`, `import` of the run CLI).

| Step | Command |
| :--- | :--- |
| point services back | `vre-install --set-default 0.9.4` |
| confirm | `vre info --json` shows the old `version` and `build_id` |
| checkpoints created by the new version | `vetra checkpoint list` (VDK CLI) then `prune` or keep until TTL |
| remove the failed version | `vre-install --remove 1.0.0` |

## 7.2 Uninstall

| Step | Behavior |
| :--- | :--- |
| remove the home directory | via `.install.yml` file list (`release.sums`); files not in the list (operator additions) are reported, not deleted, unless `--purge` |
| remove links | `/usr/bin/vre` and the `current` link if they point into the removed home |
| remove state | not by default; `--purge-state` removes caches, logs, crash dumps of that home |
| unknown package | `vre-install --remove unknown` fails with `ERR_CLI_INSTALL_CONFLICT` (the CLI rule: uninstall of an unknown package) |

## 7.3 Transactionality

Every operation that changes more than one filesystem object (`install`, `set-default`, `remove`) is **journaled**: a journal file in `<scope>/.vre-journal` records the intended steps; a crash during the operation is repaired by the next invocation (complete or undo). The durability rule of the cache publish path (atomic `rename` plus `fsync` of file and parent directory) applies to the final rename and to link updates.

---

# 8. Licensing, Notices and SBOM

## 8.1 License of the Runtime

The Vetra repository carries `LICENSE` (Apache License 2.0) and `NOTICE` ("Vetra Programming Language (.vtra)", SPDX identifier `Apache-2.0`, notice file pursuant to Section 4(d) of the license). The runtime distribution **includes both files verbatim** in `legal/` and sets the SPDX identifier `Apache-2.0` in `release` metadata (`LICENSE_SPDX=Apache-2.0`) and in the package metadata. If the license of any shipped component differs, the packager lists it in `legal/THIRD_PARTY.txt` with its SPDX id; a distribution with a copyleft component that would change the redistribution terms of the runtime is **rejected by the packager** (policy `license.deny: [GPL-3.0-only, AGPL-3.0-only]` by default, an operator-visible SPDX allow/deny policy as `vetra pkg audit --licenses`).

| Item | Rule |
| :--- | :--- |
| `legal/LICENSE`, `legal/NOTICE` | verbatim copies; checked by `vre-verify` against the digests in `release.sums` |
| `legal/THIRD_PARTY.txt` | name, version, SPDX id, copyright, source URL for every bundled third-party artifact (certificate bundle, time-zone data, locale data, any bundled codec) |
| Certificate bundle | its source license and any attribution requirement are recorded (`R6-VRE-13`) |
| Time-zone and locale data | public-domain or permissively licensed sources recorded the same way (`R6-VRE-14`) |
| Native libraries | built from sources whose licenses are listed; static linking of a copyleft library into `libvvm` is forbidden by the packager policy |
| Standard library | each shipped `.vlib` carries the license of its source package in its manifest (`$license`, SPDX 2.3 expression, as in the package manifest) |
| Redistribution | allowed under Apache-2.0 terms; the distributor must keep notices; modified distributions must say so (Apache 2.0 Section 4(b)) |

The legal wording of end-user license agreements, trademark rules and export-control notices beyond the Apache-2.0 text and the NOTICE file are not defined by any document: **PENDING CONVENTION (R6-VRE-16)**.

## 8.2 SBOM

Each distribution ships an SBOM in `legal/sbom.spdx.json` (and optionally `sbom.cdx.json`) produced with the package manager's SBOM mechanism (`vetra pkg sbom --format=spdx|cyclonedx`, proposed in the modules document, `R2-A3-22`): components are the engine, the 129 libraries (each with its digest), native libraries, data sets and bundled third-party items. `release.sums` and the SBOM reference the same digests.

---

# 9. Packaging an Application With a Runtime

Two ways, both analogues of Java options.

| Option | What is packaged | Size | Update model | Analogue |
| :--- | :--- | :--- | :--- | :--- |
| **dependent app** | program images and libraries only; needs a machine runtime satisfying the program's recorded range | smallest | runtime updated by the OS | an application jar needing an installed JRE |
| **bundled app** | program + bundle of libraries + a **trimmed runtime** containing only the modules the program's dependency closure needs | medium | app updated as a whole | `jpackage` with a `jlink` runtime image |

## 9.1 Trimmed Runtime Computation (`vre-trim`, proposed)

```text
input   program images + lock + optional extra modules (for $dynamic use)
step 1  collect imported std modules from every image's META dependency table
step 2  compute the transitive closure over the shipped dependency column
step 3  add the eager set (boot image) for the chosen layer
step 4  add native libraries for every native module in the closure, for the target triple only
step 5  add data files used by the closure (certs only if ssl closure, tz only if time::datetime, locale only if locale)
step 6  generate runtime.yml, release (PROFILE=trimmed), release.sums, boot image
output  <app>/runtime/ (a normal runtime home, loadable by the same launcher)
```

The build-side counterpart is `vetra build --emit=bin --gc-modules` ("links only reachable std items, like `jlink`", modules document Section 4.4); `vre-trim` operates on **images and libraries** and produces a runtime tree, while `--gc-modules` operates on **sources** and produces native binaries. The two do not overlap: native binaries need no VRE at all.

The `AppBundler` of `$std::devtools::gui` is the existing packaging facility for desktop applications ("Packaging: `cpack`, ... `jpackage`, `jlink` -> `AppBundler`", GUI library migration table); a bundled application uses `AppBundler` for installer generation and `vre-trim` output as the runtime payload. The relationship is **PENDING CONVENTION (R6-VRE-08)**: no document defines the bundler's runtime-payload parameter.

## 9.2 Application Auto-Update

Desktop applications use the updater of `$std::backend::desktop` (`AutoUpdater::check_download_and_verify`: Ed25519 over the SHA-512 digest of the downloaded installer, verified before the state machine moves to `$state_upd_ready_restart`; Windows applies via NSIS/MSI, macOS replaces the `.app` atomically). A bundled runtime updates *with* the application; a dependent app never replaces the machine runtime.

---

# 10. Signing, Provenance and Reproducibility

| Mechanism | Rule |
| :--- | :--- |
| reproducible archives | same inputs produce byte-identical archives (sorted, zero mtime, fixed compression); `BUILD_ID` is a hash of `release.sums` and does not depend on build time |
| archive signature | detached Ed25519 signature over the SHA-512 or SHA-256 digest (as the updater text); signer key listed in `trust.yml` for runtime-side verification of downloaded add-ons; algorithm list is **PENDING** with `R6-VVM-06` |
| package signature | distro-native signing (APT/RPM repository keys, Authenticode, Apple Developer ID) |
| transparency | each release publishes its digest to the registry transparency log (modules document Section 7.4 `vetra pkg verify --signatures` model) |
| rebuild check | `vre-verify --rebuild` rebuilds `lib/boot/` and compares digests; a full rebuild of `.vlib` files needs the VDK and the sources (`vetra pkg verify --rebuild` model) |
| provenance | SLSA-style attestation produced by the release CI (the modules document names it for package publish) accompanies each archive |
| SBOM | Section 8.2 |

**See also (VBF)**: libraries and sealed binaries may be distributed as VBF modules (compact, canonical, nameless, identified by a `core_hash` that includes the import closure: a rebuilt dependency makes a different importer, so side-by-side installs keep old importers running); the `core_hash` is the natural content identity for provenance and rebuild checks of lowered results: [`../vbf/10-integrity-hashes-and-seal-binding.md`](../vbf/10-integrity-hashes-and-seal-binding.md) and [`../vbf/16-libraries-modules-and-linking.md`](../vbf/16-libraries-modules-and-linking.md).

**Design for the algorithm list (code sealing set)**: the archive signature algorithm is Ed25519 pure (RFC 8032, strict verification) over the SHA-256 digest recorded in `release.sums`, in the container conventions of [`../seal/2-cryptographic-design.md`](../seal/2-cryptographic-design.md); the signer is a `trust.yml` entry with scope `image` or `native`; revocation and rollback counters apply as in [`../seal/4-keys-trust-and-distribution.md`](../seal/4-keys-trust-and-distribution.md) Section 8. The pending status of `R6-VVM-06` is unchanged until the seal ids are accepted.

---

# 11. Release Channels, Support Policy and Version Numbering

| Item | Proposal |
| :--- | :--- |
| numbering | `MAJOR.MINOR.PATCH` (SemVer, as the package manager defines for packages); `VRE_VERSION` and `VVM_VERSION` normally equal; the `ISA_REV` is a separate integer |
| channels | `stable`, `lts`, `preview`; a preview may carry a higher `isa_rev` that stable runtimes reject |
| LTS window | a major version receives security fixes for a documented window (the number of months is not defined by any document: **PENDING CONVENTION R6-VRE-16**) |
| deprecation | an item deprecated in `N.x` is removed no earlier than `N+1.0` (same policy as `$edition` stability) |
| security advisories | published in the OSV schema (the modules document's advisory format) and consumable by `vetra pkg audit` for libraries and by `vre-verify --advisories` for the runtime |
| version string | `vre --version` prints `vre <semver> (<build-id>) <host-triple>` mirroring the `vetra --version` format |

---

# 12. Post-Install Verification

| Check | Command | Passes when |
| :--- | :--- | :--- |
| tree integrity | `vre-verify` | all digests in `release.sums` match |
| boot image | `vre-verify` | digest matches and members are current |
| facts | `vre info` | `PROFILE_MASK`, `ISA_REV`, families as expected |
| smoke test | `vre run <smoke.vmar>` (shipped in the conformance kit, not in the runtime) | exit `0` |
| native | `vre check-policy <smoke.vmar>` | requested natives are grantable |
| configuration | `vre config validate` | exit `0` |
| permissions | operator check | tree read-only for the service user; state directory writable only for it |

---

# 13. Pending Conventions

| Id | Topic |
| :-- | :--- |
| R6-VRE-08 | installer formats and tools (`vre-install`, `vetra runtime`, `vre-trim`), `.install.yml` runtime entries, relation to `AppBundler` |
| R6-VRE-12 | runtime range recorded in programs, side-by-side selection key |
| R6-VRE-16 | licensing wording beyond Apache-2.0 text and NOTICE, LTS windows, trademark and export notices |
| R6-VRE-13, R6-VRE-14 | certificate, time-zone and locale data sources and licenses |
| R6-VVM-06 | signature algorithms and certificate chain |

The code sealing set adds `R7-SEAL-01` to `R7-SEAL-21` (`R7-SEAL-07`, the VBF integration contract, is resolved by the VBF set) ([`../seal/10-conformance-failure-modes-and-pending.md`](../seal/10-conformance-failure-modes-and-pending.md) Section 6); `R7-SEAL-06` (agent identity per OS) and `R7-SEAL-08` (the internal materializer component) touch installation and packaging of the runtime.

---

# 14. Cross-Links

[`1-runtime-contents-and-installed-layout.md`](1-runtime-contents-and-installed-layout.md) · [`2-launcher-command-line-and-environment.md`](2-launcher-command-line-and-environment.md) · [`5-runtime-configuration-system.md`](5-runtime-configuration-system.md) · [`3-module-discovery-resolution-and-versioning.md`](3-module-discovery-resolution-and-versioning.md) · [`4-standard-library-as-shipped.md`](4-standard-library-as-shipped.md) · [`8-slim-profiles-containers-and-embedding.md`](8-slim-profiles-containers-and-embedding.md) · [`9-conformance-testing-and-jre-comparison.md`](9-conformance-testing-and-jre-comparison.md) · [`../vetra/targets.md`](../../vetra/targets.md) · [`../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) · [`../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) · [`../std/devtools/std-devtools-gui-library.md`](../../std/devtools/std-devtools-gui-library.md) · [`../std/backend/std-backend-desktop-library.md`](../../std/backend/std-backend-desktop-library.md)
