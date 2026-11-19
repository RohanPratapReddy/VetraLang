# VDK: PACKAGE MANAGER, LOCK FILES, WORKSPACES & REGISTRY (`vetra pkg`, `registrar.pkg.yml`, `pkg.lock`)

- **NOTE**: This file describes the package-management part of the VDK as a product. The normative documents are [`../../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) ("the modules document": manifest, lock file, MVS, workspaces, standard-library layering, registry protocol, `ERR_PKG_*`) and Sections 3.1, 3.2 and 6.4 of [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) ("the architecture CLI document": command grammar, exit statuses, registry diagnostics). This file **cross-references them and does not redefine** them; it states what the VDK contains for packaging, how the pieces connect to the bundled runtime and to the VVM image format, and what is pending.
- **NOTE (status marks)**: **DOCUMENTED** = specified in the modules document or the CLI documents, not built (`vetra/cli/src/cmd_pkg.vtra` does not exist; there is no `registrar.pkg.yml` in the repository yet); **PLATFORM** = defined by this set; **PENDING CONVENTION** = a proposal marked as such by the modules document (`R2-A3-nn`) or by this set (`R6-VDK-nn`). Nothing in this file is implemented as a tool.
- **NOTE (naming)**: the registry service itself is called "the registrar". The manifest is `registrar.pkg.yml` in the YAML projection with `$`-sigiled keys; the Vetra-literal projection `$pkg: { ... }` parses to the same `PackageManifest` value.
- **NOTE (JDK mapping)**: manifest to `pom.xml`/`build.gradle`; lock file to `gradle.lockfile`; registry to Maven Central; `vetra pkg publish` to `mvn deploy`; `.vpkg` to a source plus metadata artifact. The standard library is **not** a dependency (Section 9).

## Table of Contents

1. [Role in the Kit](#1-role-in-the-kit)
2. [The Manifest](#2-the-manifest)
3. [Dependencies, Features and Resolution](#3-dependencies-features-and-resolution)
4. [The Lock File](#4-the-lock-file)
5. [Workspaces](#5-workspaces)
6. [Commands](#6-commands)
7. [Registry Protocol and Publishing](#7-registry-protocol-and-publishing)
8. [Supply-Chain Security](#8-supply-chain-security)
9. [The Standard Library Is Not a Package](#9-the-standard-library-is-not-a-package)
10. [Module Resolution at Build Time](#10-module-resolution-at-build-time)
11. [Fetch State Machine, Retries and Caching](#11-fetch-state-machine-retries-and-caching)
12. [Error Bands of Packages](#12-error-bands-of-packages)
13. [Diagnostics: `ERR_PKG_*` and `ERR_CLI_*`](#13-diagnostics-err_pkg_-and-err_cli_)
14. [From Packages to Images and Deployments](#14-from-packages-to-images-and-deployments)
15. [Conflicts and Gaps](#15-conflicts-and-gaps)
16. [Testing the Package Manager](#16-testing-the-package-manager)
17. [Pending Conventions](#17-pending-conventions)
18. [Cross-Links](#18-cross-links)

---

# 1. Role in the Kit

The package manager answers three questions the compiler does not: *which sources go into a build* (resolution), *can they be trusted* (hashes, signatures, audit), and *how are they shared* (publish, registry). It is part of the `vetra` executable (`vetra pkg *`, `vetra new`, `vetra init`, `vetra install`) and shares the build driver's cache and offline policy. It is deliberately **small and deterministic**: Minimal Version Selection, one lock file per workspace, no solver.

| Concern | Mechanism | Document |
| :--- | :--- | :--- |
| identity and metadata | `registrar.pkg.yml` `$package` keys | modules document Section 1.2.1 |
| dependency graph | `$dependencies`, `$dev_dependencies`, `$build_dependencies`, `$features`, `$patch`, `$sources` | Sections 1.2.3, 1.3, 2.5 |
| reproducibility | `pkg.lock`, MVS, `--locked`, `--frozen`, `--offline`, `vetra pkg vendor` | Sections 2.4 to 2.7 |
| workspaces | `$workspace`, `$members`, shared lock and artifact directory | Section 3 |
| registry | sparse HTTP index, `.vpkg` archives, tokens, yank, owners | Section 7 |
| supply chain | hashes, signatures, transparency log, audit, SBOM | Section 7.4 |

Execution class: every network operation is `ASYNC` (`$handle[Bytes]`, up to `jobs * 2` concurrent connections multiplexed over HTTP/2); the only `SYNC-GATE` is the final atomic `rename` plus durability fence that publishes a verified cache entry, and manifest commits by `pkg add`/`remove` (strict durability fence). Hash comparison is constant-time.

---

# 2. The Manifest

## 2.1 Identity and metadata (modules document Section 1.2.1)

| Key | Grammar | Required | Notes |
| :--- | :--- | :-: | :--- |
| `$name` | `[a-z][a-z0-9_-]{1,63}`, optionally `scope/name` | yes | names differing only by `-`, `_` or case are rejected as confusables (`ERR_PKG_016`) |
| `$version` | SemVer 2.0.0 | yes | `+build` ignored for precedence |
| `$edition` | year string (`"2026"`) | yes | selects the keyword set, lint defaults and `std` ABI; unsupported is `ERR_PKG_019` |
| `$min_vetra` | SemVer requirement | no | oldest toolchain that may build the package (`ERR_PKG_019`) |
| `$description`, `$license`, `$license_file`, `$readme`, `$repository`, `$homepage`, `$documentation`, `$keywords`, `$categories`, `$authors` | | for publish: description and license | listing metadata; SPDX 2.3 license expression |
| `$include`, `$exclude`, `$publish` | globs, `false` or registry list | no | archive contents; `$publish: false` blocks publishing |
| `$links` | native library name | no | at most one package per graph per name (`ERR_PKG_020`) |
| `$error_band` | band string or list | for packages declaring error enums | granted by the registrar, see Section 12 |
| `$lints`, `$metadata` | maps | no | default lint levels; free-form |

`vetra new` accepts package names matching `[a-z][a-z0-9_-]{0,63}` only, rejects reserved `$`-keywords and dunder-shaped names (`ERR_CLI_PACKAGE_NAME_INVALID`, exit `2`).

## 2.2 Targets (Section 1.2.2)

| Key | Meaning | Default location |
| :--- | :--- | :--- |
| `$targets.$lib` | the library (at most one) | `src/lib.vtra` |
| `$targets.$bin` | binaries `{ $name, $entry }` | `src/main.vtra`, `src/bin/*.vtra` |
| `$targets.$examples` | runnable examples, not published as binaries | `examples/*.vtra` |
| `$targets.$tests` | integration test binaries | `tests/*.vtra` |
| `$targets.$benches` | benchmarks | `benches/*.vtra` |
| `$targets.$fuzz` | fuzz targets | `fuzz/*.vtra` |
| `$targets.$kernels` | device kernels (GPU, TPU) | `kernels/*.vtra` |
| `$targets.$cdylib`, `$staticlib` | foreign-linkable artifacts | explicit |

Auto-discovery can be disabled per kind (`$autotests: false`). A target path escaping the package root is `ERR_PKG_014`. `vetra run --bin NAME` and `--example NAME` select among them.

## 2.3 Editions

An edition fixes the language dialect of a package: the keyword set, lint defaults and the standard-library ABI. The toolchain supports a window of editions; an older edition than the toolchain's minimum is `ERR_PKG_019`. For the bootstrap compiler the analogue is the **language level** selected by the `$lang: N;` pragma; the mapping between levels and editions is **PENDING CONVENTION (R6-VDK-19)** and the `vetra new --edition=2026` default is the CLI's.

---

# 3. Dependencies, Features and Resolution

## 3.1 Dependency forms (Section 1.2.3)

| Field | Meaning |
| :--- | :--- |
| `version` | requirement; required for registry dependencies |
| `registry` | pins the registry for this dependency (dependency-confusion defence: a name never silently falls back) |
| `path` | local package; not publishable without also giving `version` |
| `git` with `rev`, `tag` or `branch` | git source; the lock pins the resolved commit; `branch` floats only on `vetra pkg update` |
| `features`, `default_features`, `optional` | feature selection; `optional` creates an implicit feature |
| `package` | rename: two majors of one package under two aliases |
| `artifact` | depend on a built artifact (`lib`, `bin`, `staticlib`, `cdylib`) instead of the library |
| `target` | `@cfg(...)` expression: dependency only for matching targets |
| `public` | whether the dependency's types appear in this package's public API (`ERR_PKG_029` warning when `false` and they do) |

Dependency kinds: normal, `--dev` (tests, benchmarks, examples), `--build` (build scripts and `.vtramk` helper code, compiled for the host triple, `ERR_PKG_024` otherwise). A dev-dependency used from production code or a build-dependency used from target code is `ERR_PKG_017`.

## 3.2 Version requirements (Section 2.3)

| Form | Meaning |
| :--- | :--- |
| `^1.2.3` (bare `1.2.3`) | `>=1.2.3, <2.0.0`; for `0.Y.Z` `>=0.Y.Z, <0.(Y+1).0`; for `0.0.Z` exactly `=0.0.Z` |
| `~1.2.3` | `>=1.2.3, <1.3.0` |
| `=1.2.3` | exact |
| `>=1.2, <1.5` | explicit range, clauses are AND-ed; there is no OR |
| `1.*`, `1.2.*` | wildcard |
| `*` | any; rejected at publish (`ERR_PKG_016`) |

SemVer 2.0.0 precedence is normative: a pre-release is lower than its release; pre-release identifiers compare left to right, numeric before alphanumeric. Pre-release versions are never selected by `^1.0.0` unless opted into.

## 3.3 Features (Section 1.3)

| Rule | Statement |
| :--- | :--- |
| definition | a feature is a named set of features and `dep:` activations; the graph is acyclic (`ERR_PKG_012` unknown member, `ERR_PKG_013` cycle) |
| unification | the union of all requests; features are additive |
| optional | `optional: true` creates an implicit feature; `dep:name` makes it explicit |
| weak | `pkg?/feat` enables `pkg/feat` only if `pkg` is otherwise active |
| resolver separation | features requested only by build or dev dependencies are not unified into the target side (always on, no legacy resolver) |
| inspection | `vetra pkg tree -e features`, `--explain-feature pkg/feat` |

## 3.4 Minimal Version Selection (Section 2.4)

| Property | Statement |
| :--- | :--- |
| algorithm | every requirement reduces to its lower bound `L(req)`; a worklist raises `selected[q@class]` to `max(selected, L(r))`; upper bounds are verified afterwards, never searched |
| keys | `(name, compatibility class)`; class is `major` for `>=1.0.0`, `0.minor` for `0.x`, `0.0.patch` for `0.0.x`; different classes of one name coexist |
| complexity | `O(V + E)`, no backtracking |
| determinism | independent of registry order and time; a lock plus manifests reproduce the build list |
| conflicts | fail only on upper-bound conflicts, naming the edge, chosen version and requirement (`ERR_PKG_005`) |
| `update` | the only command that raises locked versions; `--precise` pins one package; `--aggressive` raises transitive packages whose constraints allow; `--breaking` crosses a compatibility class |
| `add` | picks the latest stable version and writes `^X.Y.Z` |
| `sync --minimal-versions` | resolves to the declared lower bounds only (verifies manifest lower bounds) |

Comparison: Go modules use the same minimum-version model; Cargo, uv and Dart use a SAT-class solver (worst-case exponential); Maven is nearest-wins; Gradle highest-wins; pip legacy backtracks; npm duplicates trees.

## 3.5 Overrides (Section 2.5)

`$patch` replaces a package anywhere in the graph and is honoured **only in the root manifest**; a patch that does not satisfy every requirement is `ERR_PKG_023`. `$sources` swaps a registry for a mirror or a vendored directory without changing manifests; a cycle or invalid mirror is `ERR_PKG_028`.

---

# 4. The Lock File

`pkg.lock` is deterministic text: UTF-8, LF, packages sorted by `(name, version, source)`, dependency lists sorted, no timestamps, no absolute paths, no user names (Section 2.6).

| Field | Content |
| :--- | :--- |
| `$lock_version` | bumped only for incompatible changes; a newer version is `ERR_PKG_027` |
| `$resolver` | `"mvs-1"` |
| `$name`, `$version`, `$source` | `registry+URL`, `git+URL#<full-commit>`, `path+../dir`, or vendored |
| `$checksum` | `<alg>:<lowercase hex>`; `sha256` mandatory, `blake3` optional second field; unknown algorithm is `ERR_PKG_027` |
| `$tree_hash` | canonical directory hash for path and git dependencies (sorted `(relative path, mode, content hash)` records, symlinks by target string, VCS metadata ignored) |
| `$dependencies`, `$features` | resolved dependency list and unified feature set |

Rules: one lock per workspace; a locked yanked version keeps building with one warning (`ERR_PKG_011`); each build compares the cache entry's content hash in constant time against `$checksum` and aborts on mismatch (`ERR_PKG_008`, entry quarantined); `vetra pkg lock --repair` re-sorts and re-verifies after a bad merge (a proposal). The lock is kept for applications and ignored for libraries (`--vcs=git` writes `.gitignore` accordingly).

Operations on the lock:

| Command | Effect |
| :--- | :--- |
| `vetra pkg sync` | none if in sync; otherwise resolves and writes |
| `vetra pkg sync --frozen-lockfile` / `--locked` | never writes; `ERR_PKG_007` (exit `3`) when missing or different (CLI: `ERR_CLI_LOCKFILE_WOULD_CHANGE`, `E1-923000017`, exit `3`) |
| `vetra pkg update` | raises floors, re-runs MVS |
| `vetra pkg update --dry-run` | prints the diff |
| `vetra pkg vendor <dir>` | copies all locked sources into `<dir>` with a hash manifest and prints the `$sources` block; a vendored build performs zero network access (inconsistency is `ERR_PKG_021`) |
| `vetra pkg verify [--strict-hashes]` | re-hashes the cache and vendored sources against the lock |

`--frozen` is `--locked` plus `--offline`; with `--offline` a missing cache entry is `ERR_CLI_OFFLINE_CACHE_MISS` (`E1-923000016`, exit `8`) or `ERR_PKG_009` (exit `3`), see Section 15.

---

# 5. Workspaces

| Key | Semantics (Section 3.2) |
| :--- | :--- |
| `$members` | glob list; `drivers/*` expands to every subdirectory holding a `registrar.pkg.yml` in lexical order; a missing member or one escaping the root is `ERR_PKG_014` (CLI `ERR_CLI_WORKSPACE_MEMBER_MISSING`, `E9244`, exit `3`) |
| `$exclude`, `$default_members` | removal from the expansion; packages built by a bare `vetra build` in the root |
| `$workspace_dependencies` | declared once, referenced with `{ workspace: true, features: [...] }` |
| `$workspace_package` | `$version`, `$edition`, `$license`, `$authors`, `$repository`, `$min_vetra`, inherited by members |
| `$workspace_lints` | inherited `$lints` |
| `$shared_settings` | `$opt_level`, `$vmem_policy`, root `$profiles` |

A **virtual workspace** root has no package of its own; a **rooted workspace** root is also a member. All members share one `pkg.lock`, one artifact directory, one resolver run (unified features) and the root's profiles. Duplicate member names are `ERR_PKG_015`. `vetra pkg publish --workspace` publishes members in topological order, waiting for the index to show each version.

The repository's own workspace is specified by [`../../vetra/vetra-codebase-scaffolding.md`](../../vetra/vetra-codebase-scaffolding.md) Section 1: members `engine_controls`, `compiler/*`, `cli`, `engines/*`, `std/*`, `non_std/*`, `data/*`, `bootstrap`, `tests`, `examples`; the file does not exist yet.

---

# 6. Commands

The CLI documents own the grammar; this table is the role map. Exit statuses are those of the architecture CLI document; the modules document's variant is in Section 15.

| Command | Role | Reads | Writes |
| :--- | :--- | :--- | :--- |
| `vetra new <name>`, `vetra init` | scaffold a project (templates in [`1-contents-and-installed-layout.md`](1-contents-and-installed-layout.md) Section 6) | | manifest, `src/`, `.gitignore` |
| `vetra pkg add <spec>` | add a dependency (format-preserving manifest edit) and sync | manifest, index | manifest, lock |
| `vetra pkg remove <name>` | remove and prune the lock | manifest | manifest, lock |
| `vetra pkg update [pkg...]` | raise floors | manifest, lock, index | lock |
| `vetra pkg sync` | resolve and fetch | manifest, lock | cache, optional vendor directory |
| `vetra pkg tree`, `why`, `outdated` | graph queries (`--format=text\|json\|dot\|spdx\|cyclonedx`) | manifest, lock | stdout |
| `vetra pkg audit` | integrity, advisories (OSV schema), licenses (`--licenses`) | lock, advisory database | stdout |
| `vetra pkg publish` | validate, build archive, verify, upload | manifest, sources | registry |
| `vetra pkg yank`, `owner` | hide a version, manage ownership | | registry |
| `vetra pkg login`, `logout` | credentials (OS keychain, `VETRA_REGISTRY_TOKEN`, credential provider) | | keychain |
| `vetra pkg search`, `info` | registry queries | index | stdout |
| `vetra pkg verify`, `vendor`, `fetch` | re-hash, copy sources, pre-populate the cache | lock | cache, directory |
| `vetra pkg cache <info\|clean\|gc>` | cache management | | cache |
| `vetra metadata` | machine-readable package graph for IDEs | manifest, lock | stdout |
| `vetra install`, `uninstall` | install a package's `$bin` targets into `<root>/bin`, recorded in `<root>/.install.yml` | | root |

Proposals marked PENDING by the modules document (`R2-A3-22`): the registry endpoints and `vetra pkg {yank,owner,login,logout,search,info,why,vendor,fetch,verify,sbom,metadata,outdated,lock}`, `--minimal-versions`, `--semver-check`, `$sources`, `$credential_provider`, the transparency-log design.

---

# 7. Registry Protocol and Publishing

## 7.1 Endpoints (modules document Section 7.1)

| Endpoint | Method | Purpose |
| :--- | :--- | :--- |
| `/index/config.json` | GET | `{ "dl", "api", "auth_required", "schema": 1 }`, cached with `ETag` |
| `/index/<prefix>/<name>` | GET | JSON lines, one record per version; prefix by name length (`1/`, `2/`, `3/<c>/`, `<ab>/<cd>/`); conditional GET, so a no-op sync costs one `304` per package |
| `<dl>` (`/api/v1/packages/<name>/<ver>/download`) | GET | the `.vpkg` archive (tar plus zstd), `Content-Digest: sha-256=...` |
| `/api/v1/packages/new` | PUT | publish, bearer token |
| `/api/v1/packages/<name>/<ver>/yank` | DELETE or PUT | yank or unyank; no deletion, ever |
| `/api/v1/packages/<name>/owners` | GET, PUT, DELETE | ownership |
| `/api/v1/search?q=` | GET | search |

Limits: archive up to 50 MiB (larger needs registry approval), name up to 64 characters, up to 5 keywords. Index records are never rewritten except `yanked`.

## 7.2 Resolver data flow

Index lookups read the local mirror `$VETRA_HOME/registry/index/` validated by `ETag`; `Index::manifest(key, version)` returns the dependency list from the index record, so **no archive is downloaded to resolve**; archives are fetched only for the versions in the build list; a 404 for a name is cached for 60 s; the budget is one DNS and TLS handshake per registry and `O(P)` conditional GETs for `P` packages.

## 7.3 Publishing pipeline (Section 7.3)

| Step | Check | Failure |
| :-: | :--- | :--- |
| 1 | validate manifest: required metadata, no `*` requirements, no path-only dependencies, SPDX parse, name confusability | `ERR_PKG_016` |
| 2 | build the archive deterministically: sorted entries, mtime `0`, uid and gid `0`, normalized modes, fixed zstd level | |
| 3 | verify in a sandbox: unpack to a clean directory and run `vetra build --locked --offline` with only the declared dependencies | `ERR_PKG_016` |
| 4 | API-compat check (`--semver-check`, optional): removed or changed `$pub` items require a major (or `0.minor`) bump | `ERR_PKG_016` |
| 5 | error-band check | `ERR_PKG_022` |
| 6 | upload with token authentication and `Content-Digest`; the server re-verifies and indexes | `ERR_PKG_009` unreachable |

Publishing is **immutable**: a version is never overwritten or deleted; mistakes are fixed by `yank` plus a new version. `--dry-run` runs steps 1 to 5. CLI view: rejected publication is `ERR_CLI_PUBLISH_REJECTED` (`E1-923000012`, exit `3`: path-only dependency, missing `$license`, dirty tree).

---

# 8. Supply-Chain Security

| Threat | Mitigation |
| :--- | :--- |
| tampered download or mirror | SHA-256 (optional BLAKE3) in `pkg.lock` verified before unpacking; the hash comes from the lock, not the server; the CLI adds registry index and archive signatures (`ERR_CLI_REGISTRY_SIGNATURE_MISMATCH`, `E1-923000018`, exit `8`) |
| malicious publisher update | MVS never auto-upgrades; `update` is explicit; `audit` flags new versions' new dependencies |
| dependency confusion | per-dependency `registry:` pin; scoped names; a name present in two registries without a pin is `ERR_PKG_003` |
| typosquatting | confusable-name rejection at publish (case, `-`/`_`, homoglyphs, edit distance 1 from a popular name needs review) |
| compromised build scripts | `$build_dependencies` run in the `.vtramk` sandbox: no network, read-only source tree, write only to the output directory |
| archive attacks | extraction into a staging directory with rejection of `..`, absolute paths, symlink escape and decompression bombs (`ERR_CLI_ARCHIVE_REJECTED`, `E1-923000019`, exit `8`) |
| account takeover | publisher signatures (ed25519) plus a transparency-log entry per publish; `vetra pkg verify --signatures` (`ERR_PKG_010`) |
| known vulnerabilities | `vetra pkg audit` against an OSV-schema advisory database; `--deny` turns advisories into failure (`ERR_PKG_026`; CLI `ERR_CLI_AUDIT_ADVISORY`, `E1-923000014`, exit `1`) |
| license risk | `audit --licenses` against an SPDX allow or deny policy (`ERR_PKG_025`) |
| reproducibility | deterministic archives and lock, `--deterministic` builds, `pkg verify --rebuild` |
| SBOM and provenance | `vetra pkg sbom --format=spdx\|cyclonedx`, SLSA-style provenance attestation emitted by `publish` in CI |

Credentials: tokens come from the OS keychain (`vetra pkg login`), `VETRA_REGISTRY_TOKEN` / `VETRA_REGISTRY_TOKEN_<NAME>` (CI), or a credential-provider executable; they are never echoed, never written to `pkg.lock`, and redacted from `--json` output and `-vv` traces.

---

# 9. The Standard Library Is Not a Package

| Rule (modules document Section 4.4) | Statement |
| :--- | :--- |
| part of the toolchain | `$std::*` never appears in `pkg.lock`; its version is the toolchain version selected by `$edition` and `$min_vetra` |
| no pinning | a `$dependencies` entry named `std-*` is rejected (`ERR_PKG_003`, reserved name) |
| stability | items documented in the standard library specifications are stable within an edition; `$unstable` items need `$experimental: [...]` in `$profiles` |
| layering | the proposed layers `core` (no heap, no OS), `alloc` (needs a `$vmem` allocator), `std` (hosted), selected by `@cfg(layer = "core")` (`R2-A3-23`); importing a higher layer from a lower-layer package is `ERR_MOD_001` |
| shipping | "the toolchain std is shipped as `.vlib` per module so no unused std code is compiled into the output"; `vetra build --emit=bin --gc-modules` links only reachable std items |
| non-standard libraries | the 16 `lib-*` documents (`$lib::*`, `$installed` scope) are ordinary registry packages |

In the kit the standard library lives twice, as compile-time interfaces under `lib/std` and as verified images in the bundled runtime ([`1-contents-and-installed-layout.md`](1-contents-and-installed-layout.md) Section 4.3). The standard library is excluded from the supply-chain machinery because it is part of the release being verified.

---

# 10. Module Resolution at Build Time

The package layer sits in front of the module rules of [`../../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md):

| Step | Rule |
| :-: | :--- |
| 1 | an import whose first segment is `$std` resolves in the toolchain standard library |
| 2 | a first segment equal to a key of `$dependencies` (or its `package:` alias) resolves in that dependency's `.vlib` (dev dependencies only in test, bench and fuzz targets; build dependencies only in `.vtramk`, `$comptime` and `$@derive` host code) |
| 3 | a relative path or a `$module`-declared child resolves inside the current package |
| 4 | anything else is `ERR_MOD_001` with a "did you mean the dependency `x`?" suggestion |
| 5 | transitive dependencies are **not** importable; re-export with `public: true` or declare directly |

File mapping: `a::b` resolves to `src/a/b.vtra` or the directory package `src/a/b/vpi.vtra`, never both (`ERR_PKG_VPI_FACADE_AMBIGUOUS`; the deprecated `src/a/b/mod.vtra` keeps `ERR_PKG_018`); a directory without `vpi.vtra` is a plain folder and not importable (`ERR_PKG_VPI_NOT_A_PACKAGE`); the package tree hash recorded in `pkg.lock` covers every `vpi.vtra` ([`../../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) Section 10.7); `vetra pkg publish` rejects orphans and `ERR_PKG_VPI_*` errors (`ERR_PKG_016`); `vetra pkg facades` migrates facades (PENDING); visibility modifiers `$pub`, `$pub(pkg)`, `$pub(super)`; re-exporting a package-private symbol across a public `$export` is `ERR_MOD_501`; a module import cycle is `ERR_MOD_003`; a package-level cycle is `ERR_PKG_006`.

---

# 11. Fetch State Machine, Retries and Caching

The package fetch machine (`package_fetch_fsm`, modules document Section 5.2) has the states `QUEUED`, `DOWNLOADING`, `VERIFYING`, `UNPACKING`, `CACHED`, `FAILED`, each its own `$struct: $state_fetch_*`. Transitions: a cache hit goes `QUEUED` to `VERIFYING`; a miss to `DOWNLOADING`; a transient error retries up to 5 attempts; a hash mismatch is `FAILED`; unpack ends with an atomic rename into the cache.

| Item | Rule |
| :--- | :--- |
| retry | exponential backoff with full jitter `delay = rand(0, min(30 s, 250 ms * 2^attempt))`, at most 5 attempts, honouring `Retry-After`; `4xx` (except `408` and `429`) is fatal |
| CLI configuration | `net.retries` (default `3`), `net.timeout` (default `30s`), `net.http_proxy`, `registries.<name>.index`, `registries.<name>.key` (pinned Ed25519 index-signing key) |
| cache layout | `$VETRA_HOME/registry/` index mirror and archives; `cache/` for the extracted sources and IR; `cache.max_size` default `10GiB`, `vetra pkg cache gc` |
| concurrency | two `vetra pkg sync` in one workspace serialize through `target/.vetra-lock` |
| offline | `--offline` uses lock and cache only (`ERR_PKG_009` or `ERR_CLI_OFFLINE_CACHE_MISS` when missing) |

---

# 12. Error Bands of Packages

A published package that declares error enums carries `$error_band` in its manifest: a band string or list in the grammar of the registry document (classic `E<lo>..E<hi>` inside `E20000`..`E59999`, or extended `E<ns>-<lo>..E<ns>-<hi>`). Only the **registrar** assigns a grant, when the package name is claimed (decided 2026-11-13, R3-REG-05); grants never overlap, compared as `u64` intervals over all packages and the standard registry. An unpublished application declares its own bands in namespace `3`. A band outside the grant fails publish with `ERR_PKG_022`, reported with the registry codes `E1104`, `E1105` or `E1111`. The VDK therefore requires a registrar-side service for publish step 5; offline publishing to a private registry must apply the same check against that registry's grant table.

---

# 13. Diagnostics: `ERR_PKG_*` and `ERR_CLI_*`

`ERR_PKG_001`..`029` are symbolic ordinal ids owned by the modules document Section 9.1 (names, not numeric codes). Index:

| Group | Ids |
| :--- | :--- |
| manifest | `001` unreadable or wrong type, `002` unknown key, `003` duplicate or reserved name or unpinned name in two registries, `004` bad version or requirement syntax, `019` unsupported edition or `$min_vetra` |
| resolution | `005` unsatisfiable, `006` package cycle, `012` unknown feature member, `013` feature cycle, `023` bad `$patch`, `028` source-replacement cycle |
| lock and cache | `007` lock out of sync under `--locked`, `008` checksum mismatch, `009` registry unreachable or data absent offline, `021` vendored directory inconsistent, `027` unsupported lock version or algorithm, `011` yanked locked version (warning) |
| workspace and layout | `014` path escape or missing member, `015` duplicate member, `018` ambiguous module file, `020` duplicate `$links`, `017` dev or build dependency misuse, `024` build dependency for the wrong triple |
| publish and security | `010` signature or transparency failure, `016` publish validation, `022` error band violation, `025` license policy, `026` advisory, `029` private dependency in public API (warning) |

Registry-coded CLI companions (`CliToolError`, exit statuses of the architecture CLI document Section 6.4): `ERR_CLI_PACKAGE_NAME_INVALID` (`E1-923000008`, 2), `ERR_CLI_NEW_TARGET_EXISTS` (`E1-923000009`, 2), `ERR_CLI_INSTALL_CONFLICT` (`E1-923000010`, 2), `ERR_CLI_DIRTY_TREE_REFUSED` (`E1-923000011`, 2), `ERR_CLI_PUBLISH_REJECTED` (`E1-923000012`, 3), `ERR_CLI_PKG_ADD_UNSATISFIABLE` (`E1-923000013`, 3), `ERR_CLI_AUDIT_ADVISORY` (`E1-923000014`, 1), `ERR_CLI_REGISTRY_UNREACHABLE` (`E1-923000015`, 8), `ERR_CLI_OFFLINE_CACHE_MISS` (`E1-923000016`, 8), `ERR_CLI_LOCKFILE_WOULD_CHANGE` (`E1-923000017`, 3), `ERR_CLI_REGISTRY_SIGNATURE_MISMATCH` (`E1-923000018`, 8), `ERR_CLI_ARCHIVE_REJECTED` (`E1-923000019`, 8).

---

# 14. From Packages to Images and Deployments

| Question | Answer |
| :--- | :--- |
| What does a package build produce? | native artifacts by `vetra build`, per target kind (`$bin`, `$lib`, `$cdylib`, `$staticlib`) and per `--emit` |
| How does a package become a `.vmar`? | not defined. The documents map no package to bytecode images: one module per `.vmar` today, multi-module packaging is R6-VVM-04; the VDK side is **PENDING CONVENTION R6-VDK-16** ([`4-assembler-linker-and-image-tools.md`](4-assembler-linker-and-image-tools.md) Section 12) |
| How do runtime dependencies reach a machine? | the optional runtime-side fetch tool of the VRE (`vre-pkg`) may fetch declared library roots; the VRE module path resolves them ([`../vre/3-module-discovery-resolution-and-versioning.md`](../vre/3-module-discovery-resolution-and-versioning.md)) |
| Application image with a trimmed runtime | the VRE proposes `vre-trim`; the CLI documents list `jlink` and `jpackage` as not provided (R6-VDK-16) |
| Install a tool | `vetra install <pkg>`: the package's `$bin` targets go to `<root>/bin` (default `$VETRA_HOME/bin`); collisions are `ERR_CLI_INSTALL_CONFLICT` |

---

# 15. Conflicts and Gaps

| Id | Conflict or gap | Resolution used |
| :-: | :--- | :--- |
| P-1 | audit advisories: CLI `ERR_CLI_AUDIT_ADVISORY` exit `1`, modules document `ERR_PKG_026` exit `3` | R6-VDK-10: both quoted; neither changed |
| P-2 | registry or offline failures: CLI `E1-923000015`, `E1-923000016` exit `8`; modules document `ERR_PKG_009` exit `3` | same |
| P-3 | `vetra new` flags `--template=...` (CLI) versus `--lib\|--bin` (modules) | `--template` |
| P-4 | `vetra pkg publish` flags and `audit` flags differ in the two documents (`--semver-check`, `--licenses`, `--db`, `--deny`) | the union is documented; both documents mark the extras as proposals |
| P-5 | lock extension: CLI says `pkg.lock`; the scaffolding says `pkg.lock`; the modules document names the format `$lock` YAML | `pkg.lock` |
| P-6 | no registry server specification; no mirror protocol beyond `$sources` | out of scope for the kit |
| P-7 | profile names (R6-VDK-09) apply to `$profiles` keys | see file 5 |
| P-8 | the manifest key set beyond `$name`, `$version`, `$edition`, `$authors`, `$license`, `$targets`, `$dependencies`, `$features`, `$workspace`, `$profiles` is a proposal (`R2-A3-21`) | documented as proposal |

---

# 16. Testing the Package Manager

| Test | Intent (modules document Sections 6.4 and 9.2) |
| :--- | :--- |
| determinism | `pkg.lock` identical across clean machines with `vetra pkg sync --frozen-lockfile` |
| diamond | MVS selects the maximum lower bound, not the newest (`D = 1.3.1`, not `1.4.0`) |
| features | unification builds with additive features only |
| security | checksum mismatch aborts; traversal archives are rejected; confusable names rejected |
| CLI | the parsing of `name@req`, mutual exclusion of `--dev` and `--build` (worked example in the architecture CLI document Section 3.2) |
| offline | `--offline` with a complete cache performs zero network access |
| plan 7 | every flag table of the CLI documents covered by a table-driven test; `tests/conventions` suite for the modules document (W2) |

None can run until `cmd_pkg.vtra` exists.

---

# 17. Pending Conventions

| Id | Subject |
| :--- | :--- |
| R6-VDK-10 | unification of exit statuses for audit and registry failures |
| R6-VDK-16 | package to image mapping and application image |
| R6-VDK-19 | editions versus bootstrap language levels |
| R6-VDK-02 | `vetra runtime` manager (VRE R6-VRE-08) |

Inherited from the modules document: `R2-A3-21` (manifest key set), `R2-A3-22` (registry and `pkg` subcommands), `R2-A3-23` (std layers).

---

# 18. Cross-Links

[`1-contents-and-installed-layout.md`](1-contents-and-installed-layout.md) · [`2-tool-catalog-and-command-line-reference.md`](2-tool-catalog-and-command-line-reference.md) · [`5-build-system-and-vtramk-makefiles.md`](5-build-system-and-vtramk-makefiles.md) · [`../vre/3-module-discovery-resolution-and-versioning.md`](../vre/3-module-discovery-resolution-and-versioning.md) · [`../vre/7-installation-upgrade-and-distribution.md`](../vre/7-installation-upgrade-and-distribution.md) · [`../../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) · [`../../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md) · [`../../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md)
