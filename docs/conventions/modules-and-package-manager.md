# END-TO-END MODULES, PACKAGE MANAGER & STANDARD LIBRARY SPECIFICATION

- **NOTE**: This specification defines the complete package management lifecycle, project manifest syntax, deterministic lockfiles, workspace monorepo management, dependency resolution algorithms, and Standard Library architecture (`$std::*`) of **Vetra**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form. Phase-0 engine-only `__xxx__` identifiers (`<=12`/`28`/`60` inner chars, zero function/class exceptions, non-exportable) and `$xxx` module metadata (`$name`, `$version`, `$file`, `$main`, `$all`) are governed by [`dunder-variables-and-special-identifiers.md`](dunder-variables-and-special-identifiers.md).
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

**Contents**: 1 manifest (1.2 full key reference, 1.3 features) · 2 lockfile & resolution (2.3 requirement grammar, 2.4 MVS, 2.5 `$patch`, 2.6 lock spec, 2.7 hermetic resolution) · 3 workspaces (3.2 semantics) · 4 standard library (4.4 versioning/layering, 4.5 name resolution) · 5 lifecycle FSMs (5.1 build, 5.2 fetch) · 6 supplemental reference · 7 registry protocol, publishing, supply-chain security · 8 `vetra pkg` command reference · 9 `ERR_PKG_*` ids, tests, cross-links · 10 directory packages (`vpi.vtra`: grammar, resolution, visibility, init order, hashing, diagnostics, comparison).

> **Execution classes**: manifest parsing, MVS and lock hashing are pure/CPU-bound. All registry, network and download operations are **ASYNC** (`$handle[...]`, completion through `$intr_cycle`); the only **SYNC-GATE** is the atomic rename + durability fence that publishes a verified cache entry (and constant-time hash comparison).

---

# 1. PACKAGE MANIFEST & DEPENDENCY CONFIGURATION ($pkg / registrar.pkg.yml)

The package manager provides hermetic, reproducible, decentralized package distribution and build management.

## 1.1 Declarative Package Manifest (registrar.pkg.yml)

- The root of every project or library contains a declarative `registrar.pkg.yml` manifest:

```vetra
$pkg: {
    $name: "telemetry-matrix-core",
    $version: "1.4.0",
    $edition: "2026",
    $authors: ["Systems Architecture Group <core@registrar.org>"],
    $license: "Apache-2.0",

    # Target build binaries
    $targets: {
        $bin: "telemetry_daemon",
        $entry: "src/main.vtra"
    },

    # Dependencies with semantic version constraints
    $dependencies: {
        "crypto-core": (version: "^2.1.0", registry: "https://pkg.registrar.org"),
        "hardware-io": (version: "~1.0.4", features: ["nvme_direct", "dpdk"]),
        "math-simd":   (path: "../shared/math-simd") # local path dependency
    },

    # Optional feature flags
    $features: {
        "default": ["hardware-io/nvme_direct"],
        "gpu_accel": ["hardware-io/cuda", "math-simd/avx512"]
    }
}
```
## 1.2 Manifest Forms and the Complete Key Reference

The manifest file `registrar.pkg.yml` is a YAML 1.2 document whose keys are `$`-sigiled. The `$pkg: { ... }` literal of Section 1.1 is the **Vetra-literal projection** of the same data model (used by `$comptime` manifests and by tools that emit manifests programmatically); both parse to one `PackageManifest` value and are interchangeable. Unknown keys are an error (`ERR_PKG_002`), never silently ignored (parity with Cargo's unused-manifest-key warning promoted to an error; Python `pyproject.toml` ignores unknown tables, Maven warns).

> **PENDING CONVENTION (R2-A3-21)**: the manifest key set below beyond the keys already shown in Sections 1.1, 6.2 and the `GAP-CONV-05` example (`$name`, `$version`, `$edition`, `$authors`, `$license`, `$targets`, `$dependencies`, `$dev_dependencies`, `$build_dependencies`, `$features`, `$workspace`, `$profiles`) is a proposal; no manifest schema is defined in `docs/conventions/` other than these. The dual `$package:` (YAML) / `$pkg:` (Vetra literal) spelling is retained as found.

### 1.2.1 `$package` identity and metadata

| Key | Type / grammar | Required | Semantics | Cargo / Maven / Gradle / PEP 621 / npm analogue |
| :--- | :--- | :-: | :--- | :--- |
| `$name` | `[a-z][a-z0-9_-]{1,63}`, optionally `scope/name` (scope = registrar account or org) | yes | unique per registry; `-` and `_` are *distinct* characters but names differing only by `-`/`_`/case are rejected at publish as confusables (`ERR_PKG_016`) | `package.name`, `groupId:artifactId`, `project.name`, `name` |
| `$version` | SemVer 2.0.0 `MAJOR.MINOR.PATCH[-pre][+build]` | yes | `+build` ignored for precedence and for resolution | `package.version`, `<version>`, `version` |
| `$edition` | year string (`"2026"`) | yes | selects the language edition (keyword set, lint defaults, `std` ABI); an edition older than the toolchain's minimum is `ERR_PKG_019` | `edition`, `maven.compiler.release`, `requires-python` |
| `$min_vetra` | SemVer requirement | no | oldest toolchain that may build the package (`ERR_PKG_019` when violated) | `rust-version`, `maven-enforcer requireJavaVersion` |
| `$description` | string, 1-300 chars | for publish | registry listing text | `description` |
| `$authors` | list of `Name <email>` | no | informational | `authors` |
| `$license` | SPDX 2.3 expression (`MIT OR Apache-2.0`) | for publish (or `$license_file`) | validated against the SPDX list; drives `vetra pkg audit --licenses` | `license`, `<licenses>`, `project.license` |
| `$license_file` | path | alt. | non-SPDX license text | `license-file` |
| `$readme`, `$repository`, `$homepage`, `$documentation` | path / URL | no | listing metadata | same |
| `$keywords` | up to 5 strings `[a-z0-9-]{1,20}` | no | search | `keywords` |
| `$categories` | closed registry list | no | browse | `categories` |
| `$include` / `$exclude` | glob lists | no | files in the published archive (`.vetraignore` and VCS-ignored files are excluded by default; `registrar.pkg.yml`, `src/`, license files are always included) | `package.include/exclude`, `maven-assembly` |
| `$publish` | `false` or list of registry names | no | `false` blocks `vetra pkg publish` (private package) | `publish` |
| `$links` | native library name | no | at most one package in the graph may declare the same `$links` name (`ERR_PKG_020`) so two copies of one native library never link | `links` |
| `$metadata` | free-form map | no | ignored by Vetra; for third-party tools | `package.metadata` |
| `$error_band` (the `error_band` key) | band string or list of band strings, grammar of Section 1.2.7 | for packages that declare error enums | the package's registrar-granted `@error_band` range(s): compact `E20000..E59999` or extended `E<u32>-<u32>`; see Section 1.2.7 and [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) Sections 8.5.4-8.5.6, 8.10, 8.14 (`E1105` if exceeded) | n/a |
| `$lints` | map `lint-name: level` | no | default lint levels for the package (Section 3.5 of the error doc) | `[lints]` |

### 1.2.2 Targets

| Key | Meaning | Default location |
| :--- | :--- | :--- |
| `$targets.$lib` | the library (`{ $name; $path }`); at most one | `src/lib.vtra` if present |
| `$targets.$bin` | list of binaries `{ $name, $entry }` | `src/main.vtra`, `src/bin/*.vtra` |
| `$targets.$examples` | runnable examples (not published as binaries) | `examples/*.vtra` |
| `$targets.$tests` | integration test crates, each its own `$test` binary | `tests/*.vtra` |
| `$targets.$benches` | benchmarks (`$bench`) | `benches/*.vtra` |
| `$targets.$fuzz` | fuzz targets | `fuzz/*.vtra` |
| `$targets.$kernels` | device kernels for GPU/TPU targets | `kernels/*.vtra` |
| `$targets.$cdylib`, `$staticlib` | foreign-linkable artifacts (see `--emit` in [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md) Section 3.3.1) | explicit |

Auto-discovery can be disabled per kind (`$autotests: false`). A target path that escapes the package root is `ERR_PKG_014`.

### 1.2.3 Dependency declaration forms

Every entry of `$dependencies`, `$dev_dependencies`, `$build_dependencies` accepts a bare requirement string or a record:

| Field | Type | Meaning |
| :--- | :--- | :--- |
| `version` | requirement (Section 2.3) | version constraint; required for registry deps |
| `registry` | registry name or URL | pins the registry for *this dependency only* (dependency-confusion defence: a name never silently falls back to another registry) |
| `path` | relative path | local package; not publishable without also giving `version` |
| `git` + one of `rev` / `tag` / `branch` | URL + selector | git source; the lockfile pins the resolved 40/64-hex commit; `branch` floats only on `vetra pkg update` |
| `features` | list | features to enable on the dependency |
| `default_features` | bool (`true`) | `false` disables the dependency's `default` feature |
| `optional` | bool | dependency is compiled only if a feature enables it; creates an implicit feature of the same name |
| `package` | real package name | rename: `alias: { package: "crypto-core", version: "^2" }` (two majors of one package under two aliases) |
| `artifact` | `lib` / `bin` / `staticlib` / `cdylib` | depend on a built artifact instead of the library (tools in `$build_dependencies`) |
| `target` | `@cfg(...)` expression | dependency only for matching targets (`@cfg(target_os = "linux")`, existing guard form) |
| `public` | bool (`false`) | whether the dependency's types appear in this package's public API (drives the semver checker and `ERR_PKG_029` "private dependency in public API" warning) |

```yaml
$package:
  $name: "telemetry/matrix-core"
  $version: "1.4.0"
  $edition: "2026"
  $min_vetra: "^1.0"
  $license: "Apache-2.0 OR MIT"
  $description: "Matrix kernels with $vmem-tier aware tiling"
  $links: "openblas"
  $error_band: ["E20100..E20199", "E4-1..E4-65535"]   # a compact grant and an extended-namespace grant

$dependencies:
  crypto-core: { version: "^2.1.0", registry: "registrar", features: ["aead"], default_features: false }
  hardware-io: { version: "~1.0.4", features: ["nvme_direct", "dpdk"] }
  math-simd:   { path: "../shared/math-simd", version: "^0.3" }
  tls-edge:    { git: "https://git.registrar.org/net/tls-edge", tag: "v0.9.2" }
  zstd_v1:     { package: "zstd", version: "^1.5" }          # alias for one major
  zstd_v2:     { package: "zstd", version: "^2.0" }          # alias for another major
  winio:       { version: "^0.4", target: '@cfg(target_os = "windows")' }

$features:
  default: ["nvme"]
  nvme: ["hardware-io/nvme_direct"]
  gpu_accel: ["hardware-io/cuda", "math-simd/avx512", "dep:cuda-rt"]
  simd?: ["math-simd?/avx512"]                              # weak: enable math-simd/avx512 only if math-simd is already active

$profiles:
  $dev:     { opt_level: 0, debug_assertions: true,  overflow_checks: true,  panic: "unwind", lto: "off",  codegen_units: 256 }
  $release: { opt_level: 3, debug_assertions: false, overflow_checks: false, panic: "unwind", lto: "thin", codegen_units: 16 }
  $bootstrap: { opt_level: 2, panic: "abort", lto: "off", codegen_units: 1, deterministic: true }
```

### 1.2.4 Profiles and the key mapping to `vetrac` flags

`$profiles` keys map one-to-one to the `-C` options of [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md) Section 3.3.2 (`opt_level` -> `opt-level`, `overflow_checks` -> `overflow-checks`, `codegen_units` -> `codegen-units`, ...). A profile may `inherits` another; `$dev`, `$release`, `$bootstrap`, `$baremetal`, `$realtime`, `$size_opt` are built-ins. In a workspace only the **root** manifest's `$profiles` apply (parity with Cargo; member overrides would make one package compile differently per build).

### 1.2.5 Key mapping from other ecosystems

| Concept | `registrar.pkg.yml` | Cargo.toml | Maven `pom.xml` | Gradle (Kotlin) | `pyproject.toml` (PEP 621) | npm `package.json` | Conan / vcpkg |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Identity | `$name`, `$version` | `[package]` | `groupId/artifactId/version` | `group`, `version` | `[project]` | `name`, `version` | `name`, `version` |
| Runtime deps | `$dependencies` | `[dependencies]` | `<dependencies>` (compile/runtime) | `implementation`, `api` | `dependencies` | `dependencies` | `requires` / `dependencies` |
| Test deps | `$dev_dependencies` | `[dev-dependencies]` | `<scope>test</scope>` | `testImplementation` | `[project.optional-dependencies]`/groups | `devDependencies` | `test_requires` |
| Build-time deps | `$build_dependencies` | `[build-dependencies]` | plugins | `buildscript` | `[build-system].requires` | n/a | `tool_requires` / host deps |
| Optional features | `$features` | `[features]` | profiles (approximate) | feature variants | extras | `peerDependenciesMeta` (approx.) | options |
| Local dep | `path:` | `path =` | `systemPath`/reactor | `includeBuild` | editable `-e` | `file:` | `exports_sources` |
| Git dep | `git:` + `rev` | `git =` | n/a | `sourceControl` | `pkg @ git+...` | `github:` | n/a |
| Override | `$patch` | `[patch]` | `dependencyManagement` | `constraints`/`resolutionStrategy` | constraints file | `overrides` | `override` |
| Workspace | `$workspace` | `[workspace]` | modules / reactor | `include(...)` | uv workspace | `workspaces` | `conanws` |
| Toolchain min | `$min_vetra` | `rust-version` | enforcer | `toolchain` | `requires-python` | `engines` | `settings` |
| Lockfile | `pkg.lock` | `Cargo.lock` | none (BOM) | `gradle.lockfile` | `uv.lock` | `package-lock.json` | `conan.lock` / baseline |

### 1.2.6 Package-spec grammar (for `vetra pkg add`, `$patch`, diagnostics)

```ebnf
pkgspec    = [ scope "/" ] name [ "@" version-req ] ;
scope      = lower { lower | digit | "-" } ;
name       = lower { lower | digit | "-" | "_" } ;
```

### 1.2.7 `$error_band`: Error-Code Bands of a Package (Owner decision R3)

This section replaces the earlier proposal for the package-band mechanism.

- **Key**: `$error_band` (the `error_band` key; manifest keys carry the `$` sigil like every other key of Section 1.2.1). Required for a package that declares any error `$enum` and is published; absent means the package declares no error enums (an unpublished application uses its own namespace `3` instead, see below).
- **Value grammar**: a band string or a list of band strings; each is the `band_lit` of the `@error_band` grammar ([`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) Section 8.5.1) without the attribute: `"E<lo>..E<hi>"` (classic, inside `E20000`-`E59999`) or `"E<ns>-<lo>..E<ns>-<hi>"` where `<ns>` is `u24` (`0..16777215`) and `<lo>`, `<hi>` are `u32` — the 56-bit error band `(0x00 << 56) | (ns:u24 << 32) | num:u32` under MSB classifier `0x00`, shown `E<u24>-<u32>`, classic `E8301` being `E0-8301`. Both ends of one string share the namespace. A whole namespace is written `"E<ns>-1..E<ns>-4294967295"`.
- **Who assigns it**: only the **registrar service**. A package name receives its grant when the name is claimed (or at the first `vetra pkg publish`); the author copies the granted string(s) into the manifest, and the registrar's record is authoritative. Granted namespaces are `4..16777214` (Section 8.2.1 of the error document); a compact grant lies in `E20000`-`E59999`. The grant is stable for the life of the package name and never reassigned.
- **Uniqueness**: grants never overlap, compared as 56-bit `u64` intervals over all packages and over the standard registry (`E20100` and `E0-20100` are one code). Two packages therefore cannot emit the same code.
- **Conflicts at publish** (step 5 of Section 7.3): a manifest value that is not (a subset of) the registrar grant, an `@error_band` or `overflow:` band outside it, or a band in a namespace the package does not own (`0`-`2`, another package's, or `16777215`) fails with `ERR_PKG_022`, reported with `E1105` (unregistered band), `E1111` (namespace not granted) or `E1104` (overlap). Namespace `3` is reserved for **users' custom errors and exceptions of an application** and is rejected in a published package. A full band is extended by requesting another band from the registrar (the overflow mirror of namespace `1` belongs to the standard registry only).
- **User custom errors**: an application (not published) declares `@error_band("E3-1..E3-99")` for its own errors/exceptions; no manifest key is needed, uniqueness is checked over the build closure.

**Decided 2026-11-13 (R3-REG-05).** The registrar grants a compact `E20000`–`E59999` band while that range is free, and an extended namespace afterwards or on request; the grant is made when the package name is claimed (not at the first publish); a namespace belongs to one package or one publisher organisation.

- **Dynamic VBF/DCVBF Conversion Wire Words (`CLS = 0x82`, `0x83`, `0x84`)**: For Pure Vetra, Mixed (Vetra + Foreign), and Pure Foreign units lowered to VBF/DCVBF (`operational-bytecodes-v14.xlsx` `VBF & DCVBF Spec` Tables 10–12), used entities are indexed dynamically per compilation unit or task execution using `1B MSB Classifier + 3B Header + 4B Dynamic ID`:
  - **`0x82` (Packages & Management)**: `PKG_ORIGIN[55:53]`, `PKG_OP[52:50]`, `UNIT_COMP[49:48]`, `LANG_ID[47:42]`, `TARGET_FMT[41:40]`, `TRUST_POLICY[39:36]`, `SCOPE_FLAGS[35:32]` + 32-bit `[pkg_slot_id:15 | feature_or_ver_idx:16]` or `META`/`PGLM` index.
  - **`0x83` (Imports & Symbol Bindings)**: `IMP_KIND[55:53]`, `BIND_MODE[52:50]`, `UNIT_COMP[49:48]`, `LANG_ID[47:42]`, `VIS_SCOPE[41:40]`, `VBF_SEC_REF[39:36]`, `LINK_FLAGS[35:32]` (dead-import elimination) + 32-bit `[pkg_slot_id:11 | sym_ordinal:20]` or `IMPI`/`FRIT`/`RIMP` row index.
  - **`0x84` (Modules & Dynamic Containers)**: `CONTAINER_KIND[55:52]` (`$mod`, `$struct`, `$cls`, `$fn`/`$mtd`/`$lambda`, `$trait`, `$impl`, `$enum`/`$union`, `$stmac`, `$pl`/`$ppl`, `$iter`/`$async`, collections/tensors, `$const`, `$comptime`/`$@`, foreign `PGLM`/`GPUM` blocks, generics, task containers), `UNIT_COMP[51:50]`, `VIS_EXPORT[49:48]`, `LANG_ID[47:42]`, `EXEC_LAYOUT[41:40]`, `VBF_SEC_TGT[39:36]`, `CONV_FLAGS[35:32]` + 32-bit `[module_slot:11 | entity_uid:20]` or `ENTY`/`TYPS`/`INOD`/`FREC` row index.

## 1.3 Optional Dependencies and Features (Normative Semantics)

1. A **feature** is a named set of other features and `dep:`-activations; the feature graph must be acyclic (`ERR_PKG_012` for an unknown member, `ERR_PKG_013` for a cycle).
2. Unification: when several packages in the graph depend on the same package, the features enabled on it are the **union** of all requests (features are additive, Section 6.2 rule 2). A feature that *removes* functionality is not allowed (`vetra pkg publish` runs a heuristic additivity check on `@cfg(feature = ...)` that gates `$pub` removal).
3. `optional: true` on a dependency creates an implicit feature of the dependency's name; writing `dep:name` in any feature list makes the activation explicit and suppresses the implicit feature (so `crate/feature` and `dep:crate` do not leak a public feature name).
4. Weak syntax `pkg?/feat` enables `pkg/feat` only if `pkg` is activated by something else.
5. Resolver separation: features requested only by `$build_dependencies` or `$dev_dependencies` (host / test side) are **not** unified into the target-side build of the same package (Cargo resolver `2` behaviour, always on; there is no legacy resolver in Vetra).
6. `default_features: false` on any dependent only removes `default` from *its own* request; another dependent may still request it (union).
7. `vetra pkg tree -e features` prints the final unified set per package, and `--explain-feature pkg/feat` prints the chain of requesters.


---

# 2. DETERMINISTIC LOCKFILES & HERMETIC BUILDS (pkg.lock)

To prevent supply-chain attacks and guarantee 100% reproducible builds, the package manager generates a cryptographic `pkg.lock` file.

## 2.1 Lockfile Structure & Content Hashing

- Every resolved dependency is recorded with its exact resolved version and SHA-256 binary hash:

```vetra
$lock: {
    $package: "crypto-core",
    $version: "2.1.3",
    $source: "registry+https://pkg.registrar.org",
    $checksum: "sha256:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
    $dependencies: [
        "hardware-entropy: 1.0.1"
    ]
}
```

## 2.2 Minimal Version Selection (MVS) Summary

> The full algorithm, operations, worked example and resolver comparison are in Section 2.4; the complete lock format is Section 2.6.

- Instead of greedy or NP-hard SAT-solving algorithms, the package manager utilizes **Minimal Version Selection (MVS)**:
  - If package $A$ requires `dep v1.2.0` and package $B$ requires `dep v1.3.1`, MVS selects the minimal version satisfying both constraints: `v1.3.1`.
  - Guarantees deterministic, reproducible dependency trees across development, CI/CD, and production hardware nodes.
## 2.3 Version Requirement Grammar and SemVer Ordering

```ebnf
req        = clause { "," clause } | "*" ;           (* "," is logical AND; there is no OR operator *)
clause     = [ op ] version ;
op         = "^" | "~" | "=" | ">" | ">=" | "<" | "<=" ;
version    = major [ "." minor [ "." patch ] ] [ "-" prerelease ] [ "+" build ] ;
```

| Form | Meaning | Examples |
| :--- | :--- | :--- |
| `^1.2.3` (also bare `1.2.3`) | `>=1.2.3, <2.0.0`; for `0.Y.Z` `>=0.Y.Z, <0.(Y+1).0`; for `0.0.Z` exactly `=0.0.Z` | `^0.3.4` = `>=0.3.4, <0.4.0` |
| `~1.2.3` | `>=1.2.3, <1.3.0`; `~1.2` = `>=1.2.0, <1.3.0`; `~1` = `>=1.0.0, <2.0.0` | |
| `=1.2.3` | exact | |
| `>=1.2, <1.5` | explicit range (clauses AND-ed) | |
| `1.*` / `1.2.*` | wildcard = `>=1.0.0, <2.0.0` / `>=1.2.0, <1.3.0` | |
| `*` | any version; **rejected by `vetra pkg publish`** (`ERR_PKG_016`) because a published manifest must bound its dependencies | |

SemVer 2.0.0 precedence (normative): compare `major.minor.patch` numerically; a version *with* a pre-release is lower than the same without; pre-release identifiers compare left to right, numeric identifiers numerically and lower than alphanumeric ones, alphanumerics ASCII-lexically, a longer set wins if all preceding are equal (`1.0.0-alpha < 1.0.0-alpha.1 < 1.0.0-alpha.beta < 1.0.0-beta < 1.0.0-beta.2 < 1.0.0-beta.11 < 1.0.0-rc.1 < 1.0.0`); `+build` metadata is ignored. A requirement matches a pre-release only if some clause names a pre-release with the **same** `major.minor.patch` (so `^1.0.0` never selects `1.1.0-rc.1`, Section 6.3).

Equivalents elsewhere: Maven ranges `[1.0,2.0)`; PEP 440 `~=1.2`, `==1.2.*`, `!=`; npm `^`, `~`, `||` and `x` ranges; Conan `[>=1.0 <2]`; Go modules use a *minimum* only (`v1.2.3`) - the same model as Vetra's MVS with `>=` semantics; Gradle `1.+`/`[1.0,2.0)`/`strictly`. Vetra deliberately has **no** `||` (disjunctive) requirements and **no** dynamic `latest`/`+` selectors: both make resolution depend on registry state and defeat reproducible builds.

```vetra
$struct: Version { $field: uint64 major; $field: uint64 minor; $field: uint64 patch; $field: Vec[str] pre; $field: str build; }

$fn:"cmp_version"(&Version a, &Version b) -> int32 {
    $if (a.major != b.major) { $ret $std::cmp::cmp_u64(a.major, b.major); }
    $if (a.minor != b.minor) { $ret $std::cmp::cmp_u64(a.minor, b.minor); }
    $if (a.patch != b.patch) { $ret $std::cmp::cmp_u64(a.patch, b.patch); }
    $if (a.pre.is_empty() && b.pre.is_empty()) { $ret 0; }
    $if (a.pre.is_empty()) { $ret 1; }                      # release > pre-release
    $if (b.pre.is_empty()) { $ret -1; }
    for ($var: usize i in 0..$std::cmp::min(a.pre.len(), b.pre.len())) {
        $var: int32 c <- cmp_pre_ident(&a.pre[i], &b.pre[i]);    # numeric < alphanumeric
        $if (c != 0) { $ret c; }
    }
    $ret $std::cmp::cmp_usize(a.pre.len(), b.pre.len());
}
```

## 2.4 Minimal Version Selection: Algorithm, Operations and Worked Example

**Inputs**: the root manifest(s) and, for every package version reachable, its declared requirements. Every requirement is reduced to its **lower bound** `L(req)` (the smallest version satisfying it); upper bounds are *checked* afterwards, never *searched*.

**Algorithm (build list)** — `O(V + E)` over the reachable `(package@major, version)` pairs, no backtracking:

1. Start with `selected[root_deps] = L(req)` for every direct dependency.
2. Worklist: for each package `p` at selected version `v`, read the manifest of `p@v` from the index/cache; for each dependency `q` with requirement `r`, set `selected[q@major(r)] = max(selected[q@major(r)], L(r))` and, if it increased, re-enqueue `q`.
3. Packages are keyed by `(name, SemVer-compatibility-class)` where the class is `major` for `>=1.0.0`, `0.minor` for `0.x`, and `0.0.patch` for `0.0.x`; two different classes of one name coexist as distinct nodes (types are different types).
4. Termination: each `selected[...]` only increases and is bounded by the finite set of published versions, so the worklist ends.
5. Verification pass: for every edge `(p -> q, r)` check `selected[q]` satisfies **all** clauses of `r` (including the upper bound). If not, resolution fails with `ERR_PKG_005` naming the edge, the chosen version, and the requirement (this happens only when upper bounds conflict, e.g. `<1.5` vs a transitive `>=1.7`).
6. The chosen versions are written to `pkg.lock`. An existing lock is only changed by `vetra pkg update`.

**Properties**: *deterministic* (same inputs, same build list, independent of registry order and time); *high-fidelity* (the selected version is one that some package author actually named, i.e. tested against); *no SAT/NP-hard solving*; *upgrade monotonic* (adding a dependency never lowers another selected version).

**Worked diamond** (`A -> B ^1.2.0, C ^1.0.0`; `B 1.2.0 -> D ^1.2.0`; `C 1.0.0 -> D ^1.3.1`; published `D`: `1.2.0, 1.3.1, 1.4.0`): selected `D = max(1.2.0, 1.3.1) = 1.3.1`, **not** `1.4.0` (which a newest-first resolver such as Cargo/pip/npm would pick without a lock). Verification: `1.3.1` satisfies `^1.2.0` and `^1.3.1`. Build list: `B 1.2.0, C 1.0.0, D 1.3.1`.

`PkgError` below is a struct carrying the symbolic ordinal id of Section 9.1 (`id: "ERR_PKG_005"`, `detail`, `edge`); per [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) Section 8.9 ordinal ids are names, not numeric registry codes, so it needs no `@error_band`.

```vetra
$struct: PkgError { $field: str id; $field: String detail; }

$fn:"mvs_build_list"(&Index idx, &Vec[Requirement] roots) -> Result[Vec[Selected], PkgError] {
    $var: HashMap[PkgKey, Version] sel <- HashMap::new();
    $var: Vec[PkgKey] work <- Vec::new();
    for ($var: usize i in 0..roots.len()) { bump(&mut sel, &mut work, &roots[i]); }
    while (!work.is_empty()) {
        $var: PkgKey k <- work.pop().unwrap();
        $var: Manifest m <- idx.manifest(&k, sel[&k])?;                # ASYNC fetch when not cached (Section 7.2)
        for ($var: usize j in 0..m.dependencies.len()) { bump(&mut sel, &mut work, &m.dependencies[j]); }
    }
    $ret verify_upper_bounds(idx, &sel);                                # ERR_PKG_005 on conflict
}

$fn:"bump"(&mut HashMap[PkgKey, Version] sel, &mut Vec[PkgKey] work, &Requirement r) -> void {
    $var: PkgKey k <- r.key();                                          # (name, compat class)
    $var: Version lo <- r.lower_bound();
    $if (!sel.contains(&k) || cmp_version(&lo, &sel[&k]) > 0) { sel.insert(k, lo); work.push(k); }
}
```

Operations:

| Command | Effect on the lock | Notes |
| :--- | :--- | :--- |
| `vetra pkg sync` | none if in sync; otherwise resolves and writes | |
| `vetra pkg sync --frozen-lockfile` (`--locked`) | never writes; fails `ERR_PKG_007` (exit `3`) when the lock is missing or differs from the manifests | CI default |
| `vetra pkg update` | raises the lock floor of every direct dependency (or the named ones) to the newest published version that satisfies its requirement, then re-runs MVS; transitive versions rise only as those floors force them | the only operation that moves versions |
| `vetra pkg update -p name@ver` / `--precise` | sets one package to exactly `ver` (must satisfy all requirers) | |
| `vetra pkg update --dry-run` | prints the diff, writes nothing | |
| `vetra pkg add name` | picks the latest stable version, writes `^X.Y.Z` | |
| `vetra pkg sync --minimal-versions` | resolves to the *declared* lower bounds only (verifies that manifest lower bounds really compile; CI job) | Cargo `-Z minimal-versions`, `uv --resolution lowest` |
| `$patch` | substitutes a package version/source graph-wide (Section 2.5) | |

Comparison with other resolvers:

| Property | MVS (Vetra, Go) | PubGrub (Cargo-like, uv, Dart) | Maven nearest-wins | Gradle highest-wins | pip legacy / backtracking | npm |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Complexity | linear | worst-case exponential (SAT) | linear | linear | exponential | heuristic |
| Needs registry state to reproduce | no (lock + manifests) | yes without lock | no | yes (dynamic versions) | yes | yes |
| Conflict failure | only upper-bound conflicts | frequent, with explanations | silent mismatch possible | silent upgrade | late failure | duplicated trees |
| Multiple majors | coexist | coexist | no | no | no | coexist (dedup. tree) |

## 2.5 `$patch` / `$replace` and Source Replacement

`$patch` replaces a package (by name and compat class) anywhere in the graph, **in the root manifest only** (a dependency's `$patch` is ignored, with a warning; parity with Cargo `[patch]`):

```yaml
$patch:
  crypto-core:
    - { git: "https://git.registrar.org/sec/crypto-core", rev: "9f3c2a1" }     # temporary fix before upstream release
  hardware-io: { path: "../forks/hardware-io" }
```

A patch must satisfy every requirement on the patched package or it is rejected (`ERR_PKG_023`); a patch that is never used is a warning. **Source replacement** (`$sources`) swaps a registry for a mirror or a vendored directory without changing manifests: `registrar: { replace_with: "mirror" }` / `{ replace_with: "vendored" }` (cycles are `ERR_PKG_028`). Checksums in `pkg.lock` are those of the *original* source, so a mirror cannot substitute different bytes.

## 2.6 Lockfile Specification (Complete)

```yaml
$lock_version: 1
$resolver: "mvs-1"
$packages:
  - $name: "crypto-core"
    $version: "2.1.3"
    $source: "registry+https://pkg.registrar.org"      # or git+URL#<full-commit>, path+../dir, vendored
    $checksum: "sha256:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
    $dependencies: ["hardware-entropy 1.0.1 (registry+https://pkg.registrar.org)"]
    $features: ["aead"]                                 # unified feature set that was resolved
  - $name: "math-simd"
    $version: "0.3.4"
    $source: "path+../shared/math-simd"
    $tree_hash: "blake3:7d1f..."                        # content hash of the directory (path/git deps have no registry checksum)
```

Rules:
1. **Deterministic text**: UTF-8, LF, packages sorted by `(name, version, source)`, dependency lists sorted, no timestamps, no absolute paths, no user names; the file is byte-identical across machines for equal inputs (it is itself hashed by `vetra pkg audit`).
2. **Checksum algorithm agility**: `$checksum` is `<alg>:<lowercase hex>`; `sha256` is mandatory in every lock, `blake3` may be added as a second field (`$checksum_alt`); an unknown algorithm prefix is an error (`ERR_PKG_027` for an unsupported lock/alg version).
3. **Path and git dependencies** carry `$tree_hash` (canonical directory hash: sorted `(relative path, mode, content hash)` records, symlinks hashed by target string, ignoring VCS metadata) so a modified local dependency changes the lock (and invalidates caches), unlike Cargo which records no hash for path deps.
4. **Lock version**: `$lock_version` is bumped only for incompatible format changes; a toolchain refuses a newer version (`ERR_PKG_027`) and migrates older ones in memory (writes only on `update`).
5. **Merge friendliness**: the format is line-oriented and sorted so concurrent edits merge textually; `vetra pkg lock --repair` re-sorts and re-verifies after a bad merge.
6. **Workspace**: one lock at the workspace root covers every member.
7. **Yanked versions**: a locked yanked version keeps building (reported once as a warning, `ERR_PKG_011`); a fresh resolution never selects a yanked version.
8. **Verification**: on every build the cache entry's content hash is compared (constant-time) against `$checksum` before unpacking; mismatch aborts with `ERR_PKG_008` and the entry is quarantined, never reused (`vetra pkg audit --strict-hashes` re-verifies the whole cache).

## 2.7 Reproducible and Hermetic Resolution

`--locked` (lock must match, may not change), `--offline` (use cache only; missing entry is `ERR_PKG_009`), `--frozen` (both). `vetra pkg vendor <dir>` copies all locked sources into `<dir>` with a manifest of hashes and prints the `$sources` replacement block; a vendored build performs **zero** network access. Cache layout: `$VETRA_HOME/registry/{index,cache,src}/<registry-hash>/...`; the `cache` tier is `$vmem.$tier5_storage`, an optional read-through RAM tier uses `$vmem.$tier2_dram` for index files.


---

# 3. WORKSPACE MONOREPO ARCHITECTURE

For enterprise and multi-component platforms, Vetra supports first-class **Workspaces**.

## 3.1 Workspace Manifest Configuration

- A workspace root coordinates multiple sub-packages, sharing a single unified lockfile and build output target directory:

```vetra
$workspace: {
    $members: [
        "core/runtime",
        "drivers/nvme",
        "drivers/network",
        "tools/debugger_daemon"
    ],
    $shared_settings: {
        $opt_level: aggressive,
        $vmem_policy: strict_safety
    }
}
```
## 3.2 Workspace Semantics (Complete)

| Key | Type | Semantics | Cargo / Maven / Gradle / uv / npm |
| :--- | :--- | :--- | :--- |
| `$members` | glob list | packages in the workspace; `drivers/*` expands to every subdirectory that holds a `registrar.pkg.yml` (lexical order); a member path that does not exist or escapes the root is `ERR_PKG_014` | `members` / `<modules>` / `include()` / `members` / `workspaces` |
| `$exclude` | glob list | removed from `$members` expansion | `exclude` |
| `$default_members` | list | packages built by a bare `vetra build` in the root | `default-members` |
| `$shared_settings` | map | existing: `$opt_level`, `$vmem_policy`; the root's `$profiles` also live here conceptually | `[profile]` at root |
| `$workspace_dependencies` | dependency table | declared once, referenced by members with `{ workspace: true, features: [...] }` (member features are unioned with the declared ones) | `[workspace.dependencies]`, Maven `dependencyManagement`, Gradle version catalogs |
| `$workspace_package` | `$version`, `$edition`, `$license`, `$authors`, `$repository`, `$min_vetra` | members inherit with `$version: { workspace: true }` | `[workspace.package]` |
| `$workspace_lints` | `$lints` table | inherited with `$lints: { workspace: true }` | `[workspace.lints]` |

- A **virtual workspace** root has no `$package` of its own; a **rooted workspace** root is also a member.
- All members share **one** `pkg.lock`, one `build/` artifact directory (`__mk_artifact_dir__`), one resolver run (unified features, Section 1.3), and one set of `$profiles` (root only).
- Path dependencies on directories inside the workspace are implicit members; a path dependency outside it is allowed but not a member (it does not share the lock section unless added).
- Duplicate member names (two members with the same `$name`) are `ERR_PKG_015`.
- Commands: `vetra build --workspace`, `vetra test -p <name>`, `vetra build --exclude <name>`; `vetra pkg add --workspace-dep name` writes into `$workspace_dependencies`.
- Publishing from a workspace publishes members individually in dependency order (`vetra pkg publish --workspace` computes the topological order and waits for the index to show each version before the next).

```yaml
$workspace:
  $members: ["core/*", "drivers/*", "tools/debugger_daemon"]
  $exclude: ["drivers/experimental"]
  $default_members: ["core/runtime"]
  $workspace_package: { $version: "1.4.0", $edition: "2026", $license: "Apache-2.0" }
  $workspace_dependencies:
    crypto-core: { version: "^2.1.0", default_features: false }
    math-simd:   { path: "libs/math-simd", version: "^0.3" }

# member drivers/nvme/registrar.pkg.yml
$package: { $name: "drv-nvme", $version: { workspace: true }, $edition: { workspace: true } }
$dependencies:
  crypto-core: { workspace: true, features: ["aead"] }
```

## 3.3 Monorepo Practice and Cross-Ecosystem Comparison

| Concern | Vetra `$workspace` | Cargo `[workspace]` | Maven reactor | Gradle multi-project | npm/pnpm workspaces | Bazel |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Single lock | yes | yes | no (BOM) | per-project lockfiles optional | one lock | `MODULE.bazel.lock` |
| Shared build dir | yes | yes | per module `target/` | per project `build/` | per package | `bazel-out` |
| Selective build | `-p`, `--exclude`, `$default_members` | same | `-pl`, `-amd` | `:proj:task` | `--filter` | labels |
| Affected-only | `vetra make` content-hash cache + `vetra pkg why` | cache | `-amd` | build cache | `--filter ...[HEAD]` | native |
| Version inheritance | `$workspace_package` | `workspace.package` | parent POM | `gradle.properties` | n/a | n/a |


---

# 4. STANDARD LIBRARY ARCHITECTURE ($std::\*)

Vetra provides a bare-metal, modular, zero-cost Standard Library structured under the `$std` namespace.

## 4.1 Modular Standard Library Layout

| Namespace                               | Module Name                      | Primary Responsibilities                                                                                                                                                                            | Memory Tier Binding           |
| :-------------------------------------- | :------------------------------- | :-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | :---------------------------- |
| **`$std::io`**                          | Direct Input/Output              | Console I/O, Python `io` (`IOBase`/`BytesIO`/`StringIO`/`TextIOWrapper`), `mmap.MmapRegion`, `selectors.DefaultSelector`, `io_uring`/`IOCP` | `$vmem.$tier2_dram`           |
| **`$std::math`**                        | Advanced Mathematics             | Floating-point functions (`sin`, `cos`, `sqrt`), matrix linear algebra, FFT                                                                                                                         | `$vmem.$tier0_cache`          |
| **`$std::advmath`** (`pkg: std-advmath`)| **7-File** Higher Math & SciPy Pkg | Limits/L'Hôpital/Wynn, Forward/Reverse Auto-Diff (`scipy.differentiate`), `GK21`/`quad`/`qmc_quad`/`cubature`, Area/Volume & Vector Fields + `scipy.spatial` (`KDTree`/`Delaunay`/`Voronoi`/`ConvexHull`/`distance`/`Rotation`/`Slerp`), ODE/`BDF`/`Radau`/`solve_ivp`/`solve_bvp`/`PDE`/`SDE`, `BrentQ`/`Aberth` + `scipy.optimize` (`minimize`/`milp`/`curve_fit`) + `scipy.odr`, `Taylor`/`Maclaurin`/Faulhaber + `scipy.interpolate` + `scipy.special`, Permutations/`scipy.stats` (`rv_continuous`/`discrete`/`qmc`/tests) + `scipy.cluster` (`vq`/`hierarchy`) (`$default`) | `$tier0_cache` / `$tier1_vram` / `$pl` |
| **`$std::linalg`** (`pkg: std-linalg` / `$std::numpy` / `$std::torch`)  | **5-File** NumPy, PyTorch Tensor & Matrix Pkg | Full NumPy `NDArray`/`UFunc`/`ma`/`strings`/`memmap`/`random.Generator` (36 dists), PyTorch Tensor & Matrix engine (`TorchTensor`/`UntypedStorage`/`TypedStorage`/`TensorDevice`/`TensorDType`/`AcceleratorStream`/`TensorAutograd`/`vmap`, excluding `torch.nn`/`torch.optim`), Vectors (`dot`/`cross`/metric), Matrices (`expm`/`logm`/`sqrtm`/`funm`/`toeplitz`/`hadamard`) + `TorchMatrixOps` (`bmm`/`tensordot`/`einsum`) + `scipy.sparse` (7 formats) + `TorchSparseTensorOps` (COO/CSR/CSC/BSR/BSC) + `scipy.sparse.csgraph`, `scipy.linalg` + `interpolative` + `sparse.linalg` + batched `TorchLinAlg` (`cholesky`/`qr`/`lu`/`ldl`/`eig`/`svd`/`solve`/`lstsq`/`pinv`), Tensors (`einsum`/`t-Product`/`CP`/`HOSVD`/`TT` + `scipy.ndimage` + `TorchTensorOps`/`NestedTensor`/`MaskedTensor`/`NamedTensor`/`TensorQuantOps`), and full `numpy.polynomial` (`$default`) | `$tier0_cache` / `$tier1_vram` / AMX |
| **`$std::science`** (`pkg: std-science`)| **7-File** Physics, EE & Quantum Pkg | CODATA SI Units/`Quantity`, Kinematics (distance/speed/accel/**jerk**/force/momentum/kinetic+pot energy), Rotational (inertia tensor/torque/Euler/angular momentum), Electrodynamics (Coulomb/Lorentz/Biot–Savart/Maxwell `FDTD`), Thermodynamics (EOS/Enthalpy/Helmholtz/**Gibbs Free Energy $G$**/statmech), Machines/Power Systems/Switchgear (Transformers/IM/SM/Load Flow/Cassie–Mayr Arc/IDMT Relays), Optics (Lenses/Mirrors/`ABCD`/Fresnel/Fabry–Pérot), Quantum (`Uncertainty`/`TISE`/`TDSE`/Perturbation/`WKB`/`Dirac`/QED/Qubits) (`$default`) | `$tier0_cache` / `$tier1_vram` / `$stmac` |
| **`$std::devtools`** (`pkg: std-devtools`)| **7-File** Frontend & SysDev Pkg | Web UI/UX (Signals/VDOM/SSR/CSSOM/Tokens/WCAG/HMR), TUI (`termios`/ConPTY/Diff `CellBuffer`/Kitty/Widgets), CLI (`$@Cli`/Completions/`MultiProgress`/REPL), Firmware (LD/ELF/`SVD`/UF2/MCUboot/SWD/`RTT`/`WCET`), SysDev (`daemon`/`kernel`/`engine`/`driver` Inspectors/Fuzzers/QEMU/`VirtPCI`), GUI (Retained/IMGUI/Inspector/UIA/SSIM) (`$default`) | `$tier0_cache` / `$stmac` / PTY / Probe |
| **`$std::backend`** (`pkg: std-backend`)  | **6-File** Backend & Full-Stack Pkg | HTTP/1.1–3 + TLS/Middleware/`DiContainer`, Next.js/React App-Router + `RSC` Flight + `$@ServerAction` + `ISR`/`PPR`, FastAPI Extractors + OpenAPI 3.1/GraphQL/gRPC/WS, Django `$@Model` ORM/AST Migrations/Argon2/JWT/OIDC/RBAC+ABAC/`AdminSite`, `TaskQueue`/Workflows/Cron/`SingleflightCache`/BM25/`TestClient`/OTel, Desktop Webview IPC + Capability ACL/`KeychainVault`/AutoUpdater (`$default`) | `$tier0_cache` / `$stmac` / SQLite / QUIC |
| **`$std::transforms`**                  | Signal, System & Integral Xforms | Continuous Fourier Series & CTFT/ICTFT/DTFT, DFT/FFT/IDFT/IFFT/STFT/CZT/NTT, Continuous/Discrete Laplace & Talbot/Stehfest/Weeks Inv-Laplace, Complex Z & Inv-Z (ROC/Jury/Contour), DCT/MDCT/DST/FWHT/DWT/CWT/Hilbert/Radon (`$default`) | `$tier0_cache` / `$tier1_vram` |
| **`$std::signals`**                     | Signals, Filters, State-Space & ADC/DAC | Arbitrary-order Butterworth/Chebyshev/Elliptic/Bessel/Linkwitz-Riley LP/HP/BP/BS/SOS/SVF & Remez/CIC/SavGol FIR, Windows, Nyquist & Resampling, Linear/Circular/OLS/OLA/UPOLS/NUPOLS/Volterra Convolve, State-Space (CCF/OCF/Modal/LQR) & Non-Linear Localization (Taylor/LPV/Lie/EKF/UKF/DF) + `$stmac`, ADCs/DACs (`ENOB`/`SFDR`), Welch/Bode (`$default`) | `$tier0_cache` / `$pl` / `$std::bus` |
| **`$std::control`** (`pkg: std-control`) | **Control Systems** Package (`$std::control`) | Depends on `std-transforms`/`std-signals`/`std-linalg`/`std-advmath`: SISO/MIMO `TransferFunction`/`ZeroPoleGain`/`FRD`/`pade`/`lft`/`MasonGainEngine`, Laplace/$Z$ $\leftrightarrow$ State-Space (`CCF`/`OCF`/`Modal`/`Jordan`/`Gilbert`/`Balanced`/`Wolovich`/`dss`/`markov_to_ss`/`c2d`/`d2c`), `routh_hurwitz`/`jury`/`kharitonov`/`bode`/`nyquist`/`nichols`/`rlocus`/`allmargin`/`h2_norm`/`hinfinity_norm`/`rga`, 1-DOF/2-DOF Anti-Windup `PidController` & 8 `PidTuner` rules + `SmithPredictor`/`IMC`, State-Feedback (`acker`/`place_kn`/`lqr`/`dlqr`/`lqi`) & Observers (`Luenberger`/`ReducedOrder`/`DOB`/`ESO`/`KalmanFilterSS`/`lqg`/`lqg_ltr`), `balred`, `hinfsyn`/`mussv`, `MPC`/`NMPC`, `SMC`/`MRAC`/`CLF-CBF-QP`, `N4SID`/`ERA`/`SINDy` (`$default`) | `$tier0_cache` / `$pl` / `$stmac` |
| **`$std::ml`** (`pkg: std-ml` / `$std::sklearn`) | **6-File** Scikit-Learn ML Package | Core (`BaseEstimator`/`TransformerMixin`/`ClassifierMixin`/`RegressorMixin`/`ClusterMixin`/`MetaEstimatorMixin`/`OutlierMixin`/`MlEstimatorLifecycleStateMachine`), Preprocessing/Impute/Features (`StandardScaler`/`OneHotEncoder`/`ColumnTransformer`/`SimpleImputer`/`KNNImputer`/`IterativeImputer`/`TfidfVectorizer`/`SelectKBest`/`RFE`/`RFECV`), Linear/SVM/Neighbors/Bayes/GP (`LinearRegression`/`Ridge`/`Lasso`/`ElasticNet`/`LogisticRegression`/`SGDClassifier`/`SVC`/`SVR`/`KNeighborsClassifier`/`GaussianNB`/`LinearDiscriminantAnalysis`/`GaussianProcessRegressor`/`PLSRegression`), Trees/Ensembles/NN (`DecisionTreeClassifier`/`RandomForestClassifier`/`HistGradientBoostingClassifier`/`BaggingClassifier`/`VotingClassifier`/`StackingClassifier`/`IsolationForest`/`MLPClassifier`/`OneVsRestClassifier`), Unsupervised/Manifold (`KMeans`/`DBSCAN`/`HDBSCAN`/`OPTICS`/`AgglomerativeClustering`/`SpectralClustering`/`GaussianMixture`/`PCA`/`NMF`/`TruncatedSVD`/`FastICA`/`UMAP`-parity `TSNE`/`Isomap`/`LLE`), Pipelines/Eval/Datasets (`Pipeline`/`make_pipeline`/`GridSearchCV`/`RandomizedSearchCV`/`HalvingGridSearchCV`/`StratifiedKFold`/`TimeSeriesSplit`/`CalibratedClassifierCV`/all `sklearn.metrics` & `sklearn.datasets`) (`$default`) | `$tier0_cache` / `$pl` / `$stmac` |
| **`$std::dl`** (`pkg: std-dl` / `$std::torch::dl` / `$std::tf` / `$std::keras`) | **6-File** PyTorch & TensorFlow/Keras DL Pkg | Reuses `$std::linalg` matrix/tensor ops without duplication and executes via the native [`autograd-engine.md`](../adv-math-calc/calculus/grad/autograd-engine.md) (`E6006` `GradientOverflowNanError`, `E6007` `SyntheticGradDivergenceError`, Phase-0 `__autograd_*__` startup JIT & tiered `$vmem` offload); enforces the **9-member Parametric Container Family (`$param`, `$pbuf`, `$preg`, `$plist`, `$pdict`, `$pshard`, `$pslice`, `$parray`, `$ppl` / `$parampipeline`)** with strict gradient/updation exclusivity (`ERR_NON_PARAMETRIC_GRAD_CONTAINER`) & forced-`$static` capture inside `$ppl` (`ERR_PPL_NON_STATIC_CONTAINER`) so LLM/Transformer/MoE gradients never sever: Core (`Module`/`Sequential`/`ParamPipelineContainer`/`ModuleList`/`TfVariable`/`GradientTape`/`TfFunction`/`KerasModel`/`GradientFlowAuditor`/`ReversibleResidualBlock`/`SyntheticGradientCritic`/`FeedbackAlignmentBridge`/`ForwardForwardTrainer`/`DlTrainingLifecycleStateMachine`), Layers/Losses/Init (`Linear`/`Dense`/`Conv1d..3d`/`GroupedQueryAttention`/`MixtureOfExpertsLayer`/15 Padding/29 Activations/41 Losses/15 Initializers/`NNInit`/`NNUtils`), Optimizers/Schedules/Callbacks/Metrics (`SGD`/`AdamW`/`Muon`/`SAMOptimizer`/`SophiaG`/`AdaptiveGradClipper`/`OneCycleLR`/`AveragedModel`/Callbacks/`Metric`s), Data/AMP/Distributions (`DataLoader`/`TfDataset`/`AutocastGuard`/`GradScaler`/`ActivationCheckpoint`/`SelectiveCheckpointPlan`/37 Distributions/19 Bijectors), Distributed/Compile/Deploy (`DDP`/`FSDP`/`DTensor`/`PipelineStage`/`Schedule1F1B`/`ScheduleZBVZeroBubble`/`torch.compile`/`FxTracer`/`AoQuantization`/`TFLiteConverter`), Domain Ops & Trainer (`VisionOps`/`VisionBackbones`/`AudioDlTransforms`/`DecoderOnlyLLM`/`MoETransformerLM`/`HybridMoETransformerLM`/`DlTrainer`) + collision-free Hybrid ML+DL `$ppl` lanes (`ml::*`/`dl::*`/`bridge::*`, `E6004`/`E6005`) (`$default`) | `$tier1_vram` / `$tier0_cache` / `$ppl` / `$pl` |
| **`$std::data`** (`pkg: std-data` / `$std::tensordata` / `$std::torch::data` / `$std::tf::data`) | **Exhaustive DataLoader & TensorData Pkg** | Full PyTorch `torch.utils.data` (`Dataset`/`IterableDataset`/`TensorDataset`/`NamedTensorDataset`/`StackDataset`/`ConcatDataset`/`ChainDataset`/`Subset`/`random_split`/all Samplers/`DistributedDynamicBatchSampler`/`EpochResumeSampler`/`DataLoader`/`WorkerInfo`/`default_collate`/`packed_llm_sequence_collate`), `torchdata` `DataPipe` (`|>` streaming), TensorFlow `tf.data.Dataset` + `DatasetOptions`/`AUTOTUNE`, zero-copy `$vmem` `io_uring` `SQPOLL` + `Origin ± Delta` prefetching across `MemoryMappedTensorStore`/`TokenizedMemmapDataset`/`ParquetTensorDataset`/`ArrowIpcTensorDataset`/`SafetensorsShardDataset`/`Hdf5TensorDataset`/`LmdbKvDataset`/`WebDatasetTarStream`/`TfRecordShardStream`/`ImageFolderDataset`/`AudioClipDataset`/`TabularTensorDataset`, resumable single-slot hot checkpointing (`E8314`), and `E8401..E8408` (`$default`) | `$vmem` (`$tier1_vram` / `$tier2_dram` / `$tier5_storage`) |
| **`$std::model`** (`pkg: std-model` / `$std::model::io` / `$std::model::bridge`) | **Vetra Native Model, Pipeline, Graph & FSM Format Pkg** | Zero-copy, no-arbitrary-code-exec 64B/4KiB-aligned formats: `.vts` (Tensor Safe), `.vtm` (Trained Model), `.vml` (ML Artifact), `.vtg` (Traced Graph), `.vckpt` (Hypercompressed AEAD Checkpoint), `.vtd` (`Origin ± Delta` LoRA/PEFT), `.vpl` (`$pl`/`$ppl`/`$flowchart` pipeline archive), `.vgr`/`.vtr` (`$graph`/`$trees`), `.vsm` (`$stmac` FSM archive) + `transfer_artifact` & `ERR_MDL_001..024` (`$default`) | `$vmem` (`$tier1_vram` / `$tier2_dram` / `$tier5_storage`) |
| **`$std::quant`** (`pkg: std-quant` / `torchao` / `bnb` / `awq` / `gptq` / `exl2` / `gguf` / `peft` / `optimum` / `quanto` / `inc` / `modelopt` / `ort`) | **Quantization & Low-Bit Compression Pkg** | `torchao` (`INT8`/`INT4`/`FP8`/`UIntx`/2:4 sparsity), `bitsandbytes` (`LLM.int8`/`NF4`/`PagedAdamW8bit`), `AutoAWQ`, `AutoGPTQ`, `ExLlamaV2` (`EXL2` mixed `bpw`), `GGUF` k/i-quants + `imatrix`, `PEFT`/QLoRA (`.vtd`), `Optimum`/`Quanto`, `Intel Neural Compressor`, `NVIDIA ModelOpt` (`NVFP4`/`FP8`), `ONNX Runtime` QDQ, `SmoothQuant`/`SpinQuant`/KV-cache, `$QuantLifecycleFSM` & `ERR_QNT_001..024` (`$default`) | `$vmem` (`$tier1_vram` / `$tier0_cache` / MPU) |
| **`$std::serialize`** (`pkg: std-serialize` / `$std::marshal` / `$std::serialize::wire` / `$std::serialize::zerocopy` / `$std::serialize::bridge`) | **Vetra Object Serialization, Zero-Copy Arena & Code Marshal Pkg** | Zero-arbitrary-code-exec 64B/4KiB-aligned `.vobj` (object graphs + cyclic `ObjectId` + closed `TypeRegistry`), `.vmar` (deterministic bytecode/AST/const-pool marshal), `.vzbuf` (relocatable `RelPtr`/`RelSlice` `$vmem` arena), `Serialize`/`Deserialize`/`Marshal`/`ZeroCopyView` traits, `$@derive`/`$@ser`, wire codecs (`VBW`/CBOR/MsgPack/BSON/Protobuf/FlatBuf), `$ObjectSerializeFSM` & `ERR_SER_001..024` (`$default`) | `$vmem` (`$tier1_vram` / `$tier2_dram` / `$tier3_cxl`) |
| **`$std:$file:stores`** (`pkg: std-file-stores` / `$std:$file:stores::ml` / `schema` / `sci` / `convert`) | **External & Polyglot Store Formats Pkg** | Sandboxed zero-arbitrary-code-exec reader, `$vmem` mapper & bidirectional Vetra converter for `.pt`/`.pth`/`.ptl`, `.safetensors` (single + sharded `index.json`), `.joblib`, `.pkl`/`.dill`/`.pyc`, `.gguf`, `.onnx`, `.keras`/`.tflite`/`SavedModel`, `.pmml`/`.mlmodel`, `.proto`/`.pb`/`.pbtxt`, `.fbs`/`.capnp`, `.avro`/`.thrift`/`.ion`, `.mat`/`.rds`/`.sst`, `$ExternalStoreFSM` & `ERR_EXT_001..024` (`$default`) | `$vmem` (`$tier1_vram` / `$tier2_dram` / `$tier5_storage`) |
| **`$std::fs`**                          | File System & NVMe               | Python `pathlib.Path`/`PurePath`, `glob`/`fnmatch`, `shutil`, `tempfile` (`NamedTemporaryFile`), `FileLock`, direct NVMe I/O, atomic swaps                                                         | `$vmem.$tier5_storage`        |
| **`$std::net`**                         | Low-Level Sockets, `Twisted` & `Scapy` | Raw `socket`/`socketserver` TCP/UDP/Unix sockets & `getaddrinfo`, TLS 1.2/1.3 & QUIC (`TlsConnector`/`TlsAcceptor`), event-driven `Twisted` (`Deferred`/`Reactor`/`Protocol`/`Endpoint`), `Scapy` (`Ether`/`IP`/`TCP`/`UDP`/`DNS`/`ICMP`/`AsyncSniffer`/`sr`/`sniff`/PCAP), DPDK rings (`$default`) | `$vmem.$tier2_dram`           |
| **`$std::ssl`** (`std-ssl-tls`, `$std::openssl`, `$std::certifi`) | **Python `ssl` & `pyOpenSSL` Library** | Full Python `ssl` (`SSLContext`/`SSLSocket`/`SSLObject`/`MemoryBIO`/`SSLSession`/flags/`create_default_context`/`match_hostname`) + `pyOpenSSL` (`OpenSSL.SSL`, `OpenSSL.crypto`, `OpenSSL.rand` — SNI/ALPN/OCSP/DTLS/keylog/`export_keying_material`/`OpenSslX509*`/`PKCS12`/`PKCS7`) + `Certifi` (`$default` `#109`) | `$vmem.$tier2_dram` / `mlock` |
| **`$std::http`** (`std-http-client`, `requests`/`httpx`/`urllib3`/`curl_cffi`) | **HTTP Clients, Pooling & TLS Impersonation** | Sync `Requests` (`Session`/`HTTPAdapter`/`PreparedRequest`/Auth/Cookies), Async/HTTP/2 `HTTPX` (`HttpxClient`/`AsyncClient`/`MockTransport`/`ASGITransport`/`WSGITransport`), `urllib3` (`PoolManager`/`ProxyManager`/`Retry`), browser TLS/JA3/HTTP2 fingerprint spoofing `curl_cffi` (`CurlCffiSession`/`CurlCffiAsyncSession`/`CurlWebsocket`) (`$default` `#110`) | `$vmem.$tier2_dram` / `$vmem.$tier0_cache` |
| **`$std::browser`** (`std-browser-scraping`, `playwright`/`selenium`/`scrapy`/`crawlee`) | **Browser Automation & Web Crawling** | Headless `Playwright` (`Page`/`Locator`/`BrowserContext`/`Route`/`CDPSession`/`Tracing`), `Selenium` (`WebDriver`/`WebElement`/`ActionChains`/`WebDriverWait`), high-volume `Scrapy` (`Spider`/`LinkExtractor`/`ItemPipeline`/`CrawlerProcess`), `Crawlee` (`PlaywrightCrawler`/`BeautifulSoupCrawler`/`RequestQueue`/`CrawleeDataset`/`SessionPool`) (`$default` `#111`) | `$vmem.$tier2_dram` |
| **`$std::net::automation`** (`std-net-automation`, `paramiko`/`netmiko`/`napalm`) | **SSH2, SFTP & Multi-Vendor NetOps** | `Paramiko` (`SSHClient`/`SSHTransport`/`SFTPClient`/host keys/`SSHConfig`), `Netmiko` (`ConnectHandler`/`BaseConnection`/`SSHDetect`/`NetmikoFileTransfer`), `NAPALM` (`NetworkDriver`/`get_network_driver`/commit-rollback), `Nornir` (`NornirRunner`/`Inventory`), `ncclient` NETCONF, `Scrapli`, `TextFSM`, `IpNetwork` (`$default` `#112`) | `$vmem.$tier2_dram` / `mlock` |
| **`$std::sync`**                        | Concurrency Primitives           | Atomic variables, lock-free ring buffers, barriers, channels                                                                                                                                        | `$vmem.$tier0_cache`          |
| **`$std::time`**                        | High-Resolution Timing           | Hardware cycle timers (`RDTSC`), nanosecond timestamps, sleep routines                                                                                                                              | Register / Cache              |
| **`$std::simd`**                        | Explicit Vectorization           | 128/256/512-bit explicit vector types (`f32x16`, `i64x8`), shuffle masks                                                                                                                            | CPU/GPU Vector Regs           |
| **`$std::crypto`** (`pkg: std-crypto`) | **8-File** Cryptography & PKI Package | `$const_time`/`ConstantTime.bytes_eq`/`Zeroizing`/PyCA exceptions (`E7001..E7011`), `CtBigUint`/`F_p`/`NTT`/CSPRNGs/`Secrets`, `Hash`/`Hashlib`/`XOFHash`/`SHA2`/`SHA3`/`BLAKE2`/`BLAKE3`/`HMAC`/`CMAC`/`KMAC`/`HKDF`/`Argon2id`/`PBKDF2HMAC`/`KBKDF`/`HOTP`/`TOTP`, `Fernet`/`MultiFernet`/streaming `Cipher`/`Mode` (`CBC`/`CTR`/`GCM`/`XTS`)/AEADs/`PKCS7`/`KeyWrap`, `DH`/`ECDH`/`ECDSA` (18 curves)/`Ed25519`/`Ed448`/`X25519`/`X448`/`BLS12-381`/`BN254`/`MuSig2`/`FROST`, `RSA`/`DSA`/`ML-KEM`/`ML-DSA`/`FN-DSA`/`SLH-DSA`/Noise/`TLS 1.3`, full `X.509` Cert/CSR/CRL/`OCSP`/`PKCS12`/`PKCS7`/PEM-DER-SSH `serialization`/`PolicyBuilder` & `ServerVerifier`, `Groth16`/`PLONK`/`STARK`/`MPC`/`BFV`/`TFHE`/`CKKS` (`$default`) | `$tier1_secure_sram` / `mlock` |
| **`$std::routines`**                    | Multi-Scale Routines & Pipelines | `$routine`/`$micro_routine`/`$nano_routine`, `$chan`, `$select`, serial/parallel `$pl`/`$pipeline`, `$worker_pool`, `$tc`, `$@` decorators (`$default`)                                              | `$vmem.$tier0_cache` / Regs   |
| **`$std::flowchart`**                   | Executable Flowcharts & Graphs   | Mermaid v11 parity + collision-free DSL (`->>`, `=>>`, `-?[guard]->>`, `-!>`, `<<-`), inbuilt `$if`/`$for`/`$switch`/`$jump`/`$try`, passed-in objects/`$stmac`, RCU swap, `$ppl`/`$parampipeline` differentiable lowering (`$default` dep of `$pipeline`/`$pl`/`$ppl`) | `$tier0_cache` / `$ppl` / `$pl` |
| **`$std::graphics`**                    | 2D/3D Graphics, Ray & Path Trace | Bézier/NURBS curves, Pineda/MSDF rasterization, Marching Squares/Cubes & Dual Contouring, SAH/MBVH ray tracing, GGX/Disney MIS/ReSTIR path tracing, SVGF, NVIDIA DLSS/OFA/Reflex & AMD FSR 3.1/4 WMMA/Anti-Lag 2 Variable Frame Gen, IK/DQS/Spring/XPBD anim (`$default`) | `$tier1_vram` / SIMD / `$pl`  |
| **`$std::decorators`**                  | Custom Decorator Builder         | Simple flat `$dec` blocks, 1-line `dec_from_*` builders (`fn`/`class`/`struct`/`stmac`/`pipeline`/`container`), combinators (`$default`)                                                            | Compile-time / `$tier0_cache` |
| **`$std::profiler`**                    | Code Profiling & Complexity      | CPU/GPU usage, RAM/VRAM tracking, sub-sampling Big-O estimator & extrapolation, leak/efficiency audit (`$default`)                                                                                  | `$tier0_cache` / PMU / GPU    |
| **`$std::stl`**                         | STL Containers & Adaptors        | Sequence, ordered/unordered associative, adaptors, `$bitset`, `$span` (`<vector>`..`<span>`, `$default`)                                                                                            | `$vmem.$tier0_cache` / Regs   |
| **`$std::iter`, `$std::algorithms`**    | Iterators, Algorithms & Exec     | Iterator tags/adaptors, sorting/searching/numeric/parallel execution policies (`<iterator>`, `<algorithm>`, `<numeric>`, `<execution>`, `$default`)                                                 | `$vmem.$tier0_cache` / Regs   |
| **`$std::strings`, `$std::format`**     | Strings, CharConv & Format       | SSO strings, non-owning string views, locale-free `$charconv`, `$format`, `$regex` bridge (`$default`)                                                                                              | `$vmem.$tier0_cache`          |
| **`$std::streams`**                     | I/O Streams & Print              | Formatted/unformatted streams, `$fstream`, `$sstream`, `$iomanip`, `$syncstream`, fast `$print` (`$default`)                                                                                        | OS Page Cache / Buffers       |
| **`$std::numerics`**                    | Numerics, Complex & PRNG         | `<cmath>` routines, `$complex`, `$random` engines/distributions, `$valarray`, `$ratio`, `$numbers` constants (`$default`)                                                                           | FPU / SIMD / Regs             |
| **`$std::concurrency`**                 | Threads, Sync & Atomics          | `$jthread`/`$thread`, `$mutex`/`$shared_mutex`, `$atomic`, `$future`/`$async`, `$semaphore`, `$latch`, `$barrier` (`$default`)                                                                      | Kernel Futex / Cache Coherent |
| **`$std::memory`**                      | Memory, Allocators & PMR         | `$unique_ptr`/`$shared_ptr`, placement `$new`, polymorphic `$memory_resource`, `$scoped_allocator` (`$default`)                                                                                     | `$vmem.$tier0_cache`          |
| **`$std::memops`, `$std::cast`**        | Memory Ops & Safety Casts        | Bulk/crypto wipe, `MaybeUninit`, `Layout`, strict provenance, `Pin`, `$vmem` DMA/MPK/MTE, checked/`Pod`/`bit_cast`/`$dyn_cast`/`$transmute` (`$default`)                                            | All `$vmem` Tiers / Regs      |
| **`$std::except`**                      | Exceptions & System Error        | `$exception` hierarchy, `$stdexcept`, `$error_code`/`$error_condition`, stack unwind (`$default`)                                                                                                   | Thread Unwind Table           |
| **`$std::errors`**                      | Errors, Exceptions & Handling    | Full algebraic `Result`/`Option`/`Expected`, error chains, backtraces, POSIX/`$vmem` errors, `$try`/`$catch`/`$finally`/`$defer`, `$unwind`, hardware traps, resilience, custom errors (`$default`) | `$tier0_cache` / Unwind ABI   |
| **`$std::util`**                        | Vocabulary, Chrono & Functional  | `$pair`, `$tuple`, `$optional`, `$variant`, `$any`, `$expected`, `$chrono`, `$function`/`$bind`, `$source_location` (`$default`)                                                                    | Stack / Registers             |
| **`$std::traits`, `$std::concepts`**    | Type Traits, RTTI & Concepts     | Compile-time `$type_traits`, `$type_info`/`$type_index`, `$concepts` constraints (`$default`)                                                                                                       | Compile-time / `.rodata`      |
| **`$std::generics`, `$std::templates`** | Generics & Templates             | Type/NTTP/lifetime/HKT/GAT params, `$spec`, `if $comptime`, variadics/folds, `$template`, CRTP, `dyn Trait`, `TypeList` (`$default`)                                                                | Compile-time / `.rodata`      |
| **`$std::future`, `$std::annotations`, `$std::typing`, `$std::types`** (`pkg: std-typing`) | **Language Feature Flags, Annotations & Typing Pkg** | `FutureFeature` (`annotations`/`deferred_annotations`/`division`/`generators`/etc.), `AnnotationFormat`/`ForwardRef`/`get_annotations`, `TypeVar`/`ParamSpec`/`TypeVarTuple`/`Generic`/`Protocol`/`TypedDict`/`NamedTuple`/`NewType`/`TypeAliasType`/`TypeGuard`/`TypeIs`/`override`/`overload`/`dataclass_transform`/`SimpleNamespace`/`MappingProxyType` (`$default`) | `$vmem.$tier2_dram` / `$comptime` |
| **`$std::collections`, `$std::collections::abc`** (`pkg: std-collections`) | **High-Level Collections & ABC Traits Pkg** | `Counter`, `OrderedDict`, `defaultdict`, `ChainMap`, `namedtuple`, `BoundedDeque`, `UserDict`, `UserList`, `UserString`, and all 26 `collections::abc` traits (`Container`, `Iterable`, `Iterator`, `Generator`, `Sequence`, `MutableSequence`, `Set`, `MutableSet`, `Mapping`, `MutableMapping`, `Awaitable`, `Coroutine`, `AsyncGenerator`, `Buffer`) backed by SwissTable & `$vmem` (`$default`) | `$vmem.$tier2_dram`           |
| **`$std::dataclasses`, `$std::enum`, `$std::functools`, `$std::itertools`, `$std::contextlib`, `$std::abc`, `$std::copy`, `$std::weakref`, `$std::inspect`** (`pkg: std-functional-dataclasses`) | **Functional, Dataclasses & Introspection Pkg** | `@dataclass`/`field`/`asdict`/`replace`, `Enum`/`IntEnum`/`StrEnum`/`Flag`/`IntFlag`/`auto`/`@unique`, `partial`/`lru_cache`/`cache`/`singledispatch`/`wraps`/`reduce`/`total_ordering`, all 20+ `itertools` (`count`/`cycle`/`batched`/`chain`/`groupby`/`islice`/`tee`/`product`/`permutations`/`combinations`), `contextmanager`/`ExitStack`/`AsyncExitStack`/`suppress`, `ABC`/`@abstractmethod`, `copy`/`deepcopy`, `WeakRef`/`WeakKeyDictionary`/`WeakValueDictionary`/`finalize`, `Signature`/`Parameter`/`signature`/`getmembers` (`$default`) | `$vmem.$tier2_dram` / `$comptime` |
| **`$std::clib`**                        | C Standard Library Bridge        | C-compatibility headers `<cstdint>`..`<csignal>` with `$borrow_checker` FFI safety bounds (`$default`)                                                                                              | Stack / FFI Boundary          |
| **`$std:$file:csv`**                    | CSV / TSV / Fixed-Width Files    | Python `csv` (`DictReader`/`DictWriter`/`Sniffer`/`DialectRegistry`/`QUOTE_*`), RFC 4180, SIMD indexing, FWF, schema infer, formula guard (`$default`)                                               | Stream / `$vmem` mmap         |
| **`$std:$file:json`**                   | JSON / JSONL / JSON5 / GeoJSON   | Python `json` (`load`/`dump`/`JSONDecoder`/`JSONEncoder`), `ijson` SAX events, SIMD tape DOM, `.jsonl` tailer, RFC 6901/6902, Draft-2020-12 Schema (`$default`)                                     | Stream / `$vmem` mmap         |
| **`$std:$file:excel`**                  | Excel / ODS Spreadsheets         | `openpyxl` (`Workbook`/`Worksheet`/`Cell`/styles/charts/tables/filters), `xlsxwriter` streaming, `xlrd`/`.xlsb`/`.ods`, formula DAG (`$default`)                                                   | Stream / Heap                 |
| **`$std:$file:textdoc`**                | Plain Text, Logs & Markdown      | `fileinput`/`linecache`/`difflib` (`SequenceMatcher`/`Differ`/`HtmlDiff`/`unified_diff`), `chardet`, `LogTailer`, CommonMark+GFM AST (`$default`)                                                   | Stream / Heap                 |
| **`$std:$file:config`**                 | YAML, TOML, INI, Env & Props     | `PyYAML`/`ruamel.yaml` (`SafeLoader`/YAML 1.2/Billion-Laughs cap), `tomllib`/`tomli_w` CST round-trip, `configparser`, `dotenv` `$secret` (`$default`)                                               | Heap                          |
| **`$std:$file:markup`**                 | XML, HTML5, SVG, RSS & Plist     | `ElementTree`/`XMLPullParser`/`defusedxml` XXE lockout, `lxml` XPath/XSLT/XSD, `HTMLParser`/`BeautifulSoup4`/`Selectolax`/`Trafilatura`/CSS selectors, `plistlib`, XSS sanitizer (`$default`) | Stream / Heap                 |
| **`$std:$file:columnar`**               | Parquet, Arrow, Feather & ORC    | `pyarrow` (`RecordBatch`/`ArrowTable`/`ArrowSchema`/IPC/`feather`/`orc`/`DatasetScanner`), RowGroup/min-max/Bloom pruning, VRAM DMA (`$default`)                                                    | `$vmem` / `$tier1_vram`       |
| **`$std:$file:office`**                 | PDF, DOCX, PPTX & RTF            | `pypdf` (`PdfReader`/`PdfWriter`/`PageObject`/AcroForm/AES-256), `pdfplumber` BBox/`PdfRedactor`, `python-docx`, `python-pptx` (`$default`)                                                          | Stream / Heap                 |
| **`$std:$file:archive`**                | ZIP64, TAR, GZ, ZST & XZ         | Python `zipfile` (`ZipFile`/`ZipInfo`), `tarfile` (`TarFile`/`TarInfo`/PEP 706 filters), `shutil` archives, Zip-Slip canonicalizer, bomb ratio guard (`$default`)                                     | Stream                        |
| **`$std:$file:binaryfmt`**              | SQLite, `shelve`/`dbm`, NPY & HDF5 | Python `sqlite3` DB-API 2.0/WAL/`SqliteBlob`/`aggregate`/`window_function`, `dbm`/`shelve` (`Shelf`/`DbfilenameShelf`/`shelve_open`/`dbm_open`), `struct`, `pickle`/`RestrictedUnpickler`, `h5py`, `safetensors` & `.npy`/`.npz` -> VRAM (`$default`) | `$vmem` / `$tier1_vram`       |
| **`$std::db`** (`pkg: std-db`, `sqlalchemy`/`orm`/`nosql`) | **4-File Database, DB-API 2.0, ORM & NoSQL Package** | PEP 249 DB-API 2.0 SQL drivers (`Psycopg2/3`, `asyncpg`, `PyMySQL`, `mysqlclient`, `mysql-connector-python`, `python-oracledb`, `pyodbc`, `$std::sqlite`/`$std::shelve`), **SQLAlchemy 2.x** Core+ORM (`Engine`/`AsyncEngine`/`Table`/`select`/`DeclarativeBase`/`Session`/`AsyncSession`/`Alembic`), **Peewee / Tortoise / Pony / SQLObject** (+ expanded **Django ORM**), & **NoSQL/KV/Graph** (`PyMongo`/`MongoEngine`/`redis-py`/`cassandra-driver`/`neo4j`) (`$default` `#113`–`#116`) | `$vmem.$tier2_dram` / `$vmem.$tier0_cache` |
| **`$std:$file:media`**                  | Image, Audio & Video Formats     | `Pillow` (`ImageBuffer`/`ImageDraw`/filters/EXIF scrub), Python `wave` (`WaveFileCodec`), `soundfile`/`mutagen`, ISO-BMFF MP4/MKV demux (`$default`)                                                | Stream / `$vmem` mmap         |
| **`$std::dataframe`** (`$std::pandas`)  | Tabular DataFrame & Series Engine | Exhaustive Pandas-compatible `DataFrame`, `Series`, 8 `Index` classes, `Loc`/`Iloc`, `.str`/`.dt`/`.cat`/`.sparse`, `GroupBy`, `Rolling`/`Expanding`/`EWM`, `Resampler`, `DateOffset`, `Styler` (`$default`) | Columnar Heap / Arrow `$vmem` |

## 4.2 Standard Library Ingestion Example

```vetra
# Importing specific Standard Library modules & Tensor Engine operators
$import: $std::io;
$import: $std::math::matrix;
$import: $std::simd::f32x16;

$fn:"compute_eigenvalues"(matrix.Mat4x4 input) -> f32x16 {
    $var: Vec[float32] lams <- $eigval(input); # Uses Tensor Engine eigensolver
    $ret matrix.solve_eigen(input);
}

$fn:"tensor_algebra_pipeline"($mat[f32, 64, 64] A, $mat[f32, 64, 64] B, $vec[f32, 64] v) -> $mat[f32, 64, 64] {
    $var: C <- A @ B;                                        # Matrix multiplication
    $var: D <- $diagconv(v);                                 # Zero-memory virtual diagonal
    $var: R <- $einsum("ij,jk->ik", C, D);                   # Regex-parsed einsum contraction
    $var: p <- $poly[f32][1.0, 0.0, -1.0];                   # x^2 - 1
    $var: R_poly <- p(R);                                    # Matrix polynomial evaluation P(R)
    $ret R_poly;
}
```

## 4.3 Core Standard Libraries (`std-*` / `$default`) vs. Non-Standard Package Libraries (`lib-*` / `$installed`)

- **Core Standard Libraries (`std-*-library.md`, `$std::*` / `$std:$file:*`, `$default` scope — 129 specs in 13 folders (before the library merges listed in docs/std/merge-map.md))**: Built directly into the compiler toolchain (`std-advanced-math`, `std-algo`, `std-backend`, `std-backend-api`, `std-backend-desktop`, `std-backend-fullstack`, `std-backend-orm-auth`, `std-backend-workers`, `std-bus`, `std-clib`, `std-collections`, `std-compress`, `std-concepts-and-traits`, `std-concurrency`, `std-crypto`, `std-crypto-dh-ecc`, `std-crypto-hash-kdf`, `std-crypto-math-rng`, `std-crypto-pq-protocols`, `std-crypto-symmetric`, `std-crypto-zk-mpc-fhe`, `std-daemon`, `std-dataframe`, `std-decorators`, `std-devtools`, `std-devtools-cli`, `std-devtools-firmware`, `std-devtools-gui`, `std-devtools-sysdev`, `std-devtools-tui`, `std-devtools-webui`, `std-disp`, `std-driver`, `std-encoding`, `std-engine`, `std-errors-and-exceptions`, `std-exceptions`, `std-file-archive-bundle`, `std-file-csv-tsv`, `std-file-excel`, `std-file-external-store-formats`, `std-file-json-jsonl`, `std-file-media-formats`, `std-file-parquet-arrow`, `std-file-pdf-docx`, `std-file-sqlite-hdf5-binary`, `std-file-text-markdown`, `std-file-xml-html`, `std-file-yaml-toml-ini`, `std-firmware`, `std-flowchart`, `std-fs`, `std-generics-and-templates`, `std-graphics`, `std-hash`, `std-io`, `std-iterators-and-algorithms`, `std-kernel`, `std-linalg-decompositions-solvers`, `std-linalg-polynomials`, `std-linalg-tensors`, `std-linalg-vectors-matrices`, `std-math`, `std-matrix-tensor`, `std-mem`, `std-memory-ops-and-casting`, `std-memory-resources`, `std-net`, `std-numerics`, `std-process`, `std-profiler`, `std-regex`, `std-routines`, `std-science`, `std-science-electrical-powersystems`, `std-science-electrodynamics`, `std-science-mechanics-kinematics`, `std-science-optics`, `std-science-quantum`, `std-science-thermodynamics`, `std-serialization-and-marshal`, `std-signals`, `std-simd`, `std-stl-containers`, `std-streams`, `std-strings-and-format`, `std-sync`, `std-time`, `std-transforms`, `std-utilities`).
- **Non-Standard Infrastructure & Domain Package Libraries (`lib-*-library.md`, `$lib::*`, `$installed` scope — 16 specs)**: Server-derived networking, distributed systems, and hardware/software virtualization packages distributed via `registrar.pkg.yml`:
  - **Networking & Distributed Design (`8` specs)**: `lib-net-edge`, `lib-net-nat`, `lib-sys-cluster`, `lib-sys-ipc`, `lib-sys-mq-streaming`, `lib-sys-observability-security`, `lib-sys-proc-sandbox`, `lib-sys-storage-distrib`.
  - **Hardware & Software Virtualization / Isolation (`8` specs)**: `lib-virt-cgroup`, `lib-virt-container`, `lib-virt-enclave`, `lib-virt-hypervisor`, `lib-virt-memory`, `lib-virt-sandbox`, `lib-virt-virtio`, `lib-virt-wasm`.
## 4.4 Standard-Library Versioning, Layering and Freestanding Builds

- **`$std::*` is part of the toolchain, not of the dependency graph.** It never appears in `pkg.lock`; its version is the toolchain version, selected by `$edition` + `$min_vetra`. A package therefore cannot pin or shadow `std-*`; a `$dependencies` entry named `std-*` is rejected (`ERR_PKG_003`: reserved name). Third-party packages that want to replace a std module publish under their own name and are imported by `$import` (no implicit override of `$default`).
- **ABI and stability**: items documented in `std-*-library.md` are stable within an `$edition`; items marked `$unstable` require `$experimental: ["name"]` in `$profiles` (no `-Z`-style nightly toolchain exists).
- **Layering for freestanding targets** (`$baremetal`, `$bootstrap`, firmware, GPU kernels): the library is consumed in three nested layers so a target without OS or allocator can still link what it needs.

| Layer | Namespaces (examples) | Requires | Typical profile |
| :--- | :--- | :--- | :--- |
| `core` | `$std::sync` atomics, `$std::time` (cycle counter), `$std::simd`, `$std::numerics`, `$std::traits`/`$std::concepts`, `$std::generics`, `$std::errors` (`Result`, `Option`, `Error`), `$std::memops`/`$std::cast`, `$std::iter` | nothing (no heap, no OS) | `$baremetal`, kernels |
| `alloc` | `$std::stl` containers, `$std::strings`, `$std::collections`, `$std::memory`, `$std::format`, `AnyError`, `$std::serialize` | a `$vmem` allocator (any tier) | `$bootstrap`, firmware with heap |
| `std` (hosted) | `$std::io`, `$std::fs`, `$std::net`, `$std::process`, `$std::routines` worker pools, `$std::db`, `$std::crypto` (OS entropy), `$std::backend`, devtools, ML/DL | OS services or the Vetra runtime | `$dev`, `$release`, `$realtime` |

  `@cfg(layer = "core")` (existing `@cfg` guard form) selects code per layer; importing an `alloc`/`std` module from a package built for a lower layer is a resolution error (`ERR_MOD_001`) with a note naming the missing layer.

> **PENDING CONVENTION (R2-A3-23)**: the `core`/`alloc`/`std` layer names and the `layer` cfg key are proposed (Rust `core`/`alloc`/`std`, C freestanding vs hosted, Java `java.base` module trimming by `jlink` are the upstream analogues); `docs/conventions/` defines profiles but not std layers.

- **Module trimming**: `vetra build --emit=bin --gc-modules` links only reachable std items (like `jlink`, `-ffunction-sections --gc-sections`); the toolchain std is shipped as `.vlib` per module so no unused std code is compiled into the output.
- **Memory-tier column legend** for the table in Section 4.1: variant tier names are aliases of the six canonical tiers (`$tier0_cache`, `$tier1_vram`, `$tier2_dram`, `$tier3_cxl`, `$tier4_zram`, `$tier5_storage`); `$tier1_secure_sram` denotes the secure region of `$tier1_vram` (alias table in [`containers-and-constants.md`](containers-and-constants.md)).

## 4.5 Name Resolution Summary (Pointer to the Authoritative Rules)

> **Directory packages**: step 3 below resolves a directory to its `vpi.vtra` facade (Section 10); a directory without `vpi.vtra` is a plain folder and not importable as a package.

The authoritative module-resolution order, `$default`/`$installed` scopes, relative paths, git/url ingestion and wildcard rules are in [`imports-and-exports.md`](imports-and-exports.md) Sections 1-2; this document adds the **package-level** layer in front of them:

1. A `$import` whose first segment is `$std` resolves in the toolchain std.
2. A first segment equal to a key of `$dependencies` (or its `package:` alias) resolves in that dependency's `.vlib` (visible only if the dependency is declared for the *current target kind*: `$dev_dependencies` only in `$test`/`$bench`/`$fuzz`, `$build_dependencies` only in `.vtramk`/`$comptime`/`$@derive` host code).
3. A relative path (relative file/directory ingestion, [`imports-and-exports.md`](imports-and-exports.md) Section 2.3) or a `$module`-declared child resolves inside the current package per Section 6.2 (filesystem-to-module tree).
4. Anything else is `ERR_MOD_001` (not found) with a "did you mean the dependency `x`?" suggestion computed from the manifest.
5. Transitive dependencies are **not** importable: depending on `A` which depends on `B` does not make `B` visible (unlike Python's flat `site-packages`, Maven compile-scope transitivity, or Node's hoisting); use `public: true` re-exports or declare `B` directly.


---

# 5. PACKAGE BUILD LIFECYCLE STATE MACHINE ($stmac)

## 5.1 Package Build Lifecycle FSM

The compilation and package assembly pipeline is governed by a state machine driver:

- **Strict Invariant**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_unresolved {
    $id: 0;
    $name: "UNRESOLVED";
}

$struct: $state_resolved {
    $id: 1;
    $name: "RESOLVED";
}

$struct: $state_built {
    $id: 2;
    $name: "BUILT";
}

$struct: $state_checksum_verified {
    $id: 3;
    $name: "CHECKSUM_VERIFIED";
    $sha256_ok: bool;
}

$struct: $state_artifact_cached {
    $id: 4;
    $name: "ARTIFACT_CACHED";
    $cache_path: str;
}

$struct: $state_published {
    $id: 5;
    $name: "PUBLISHED";
    $registry_url: str;
}

# Package resolution state machine
$stmac: ($name <- "package_builder_fsm"; $model <- "finite-state-machines"){
    $current_state: &$state_unresolved;

    $transition: ($from <- &$state_unresolved, $to <- &$state_resolved, $guard <- (lockfile_verified == true)){
        $current_state <- &$state_resolved;
    }

    $transition: ($from <- &$state_resolved, $to <- &$state_checksum_verified, $guard <- (hash_matched == true)){
        $current_state <- &$state_checksum_verified;
    }

    $transition: ($from <- &$state_checksum_verified, $to <- &$state_built, $guard <- (compilation_success == true)){
        $current_state <- &$state_built;
    }

    $transition: ($from <- &$state_built, $to <- &$state_artifact_cached, $guard <- (cached_ok == true)){
        $current_state <- &$state_artifact_cached;
    }

    $transition: ($from <- &$state_artifact_cached, $to <- &$state_published, $guard <- (publish_signed == true)){
        $current_state <- &$state_published;
    }
}
```

## 5.2 Package Fetch / Install FSM (Every State Its Own `$struct`)

The resolver output (Section 2.4) is turned into on-disk sources by a second state machine, driven per package; all packages of a build run it concurrently.

```vetra
$struct: $state_fetch_queued   { $id: 0; $name: "QUEUED";       $source: str; }
$struct: $state_fetch_download { $id: 1; $name: "DOWNLOADING";  $bytes_done: uint64; $bytes_total: uint64; $attempt: uint8; }
$struct: $state_fetch_verify   { $id: 2; $name: "VERIFYING";    $sha256_ok: bool; $sig_ok: bool; }
$struct: $state_fetch_unpack   { $id: 3; $name: "UNPACKING";    $files: uint32; }
$struct: $state_fetch_cached   { $id: 4; $name: "CACHED";       $cache_path: str; }
$struct: $state_fetch_failed   { $id: 5; $name: "FAILED";       $err_id: str; $retryable: bool; }

$stmac: ($name <- "package_fetch_fsm"; $model <- "finite-state-machines"){
    $current_state: &$state_fetch_queued;

    $transition: ($from <- &$state_fetch_queued,   $to <- &$state_fetch_download, $guard <- (cache_miss == true)){ $current_state <- &$state_fetch_download; }
    $transition: ($from <- &$state_fetch_queued,   $to <- &$state_fetch_verify,   $guard <- (cache_hit == true)){ $current_state <- &$state_fetch_verify; }
    $transition: ($from <- &$state_fetch_download, $to <- &$state_fetch_verify,   $guard <- (download_complete == true)){ $current_state <- &$state_fetch_verify; }
    $transition: ($from <- &$state_fetch_download, $to <- &$state_fetch_download, $guard <- (transient_error == true && attempt < 5)){ $current_state <- &$state_fetch_download; }
    $transition: ($from <- &$state_fetch_verify,   $to <- &$state_fetch_unpack,   $guard <- (hash_matched == true && sig_ok == true)){ $current_state <- &$state_fetch_unpack; }
    $transition: ($from <- &$state_fetch_verify,   $to <- &$state_fetch_failed,   $guard <- (hash_matched == false)){ $current_state <- &$state_fetch_failed; }
    $transition: ($from <- &$state_fetch_unpack,   $to <- &$state_fetch_cached,   $guard <- (atomic_rename_ok == true)){ $current_state <- &$state_fetch_cached; }
    $transition: ($from <- &$state_fetch_download, $to <- &$state_fetch_failed,   $guard <- (attempt >= 5 || fatal_error == true)){ $current_state <- &$state_fetch_failed; }
}
```

Retry policy: exponential backoff with full jitter `delay = rand(0, min(30 s, 250 ms * 2^attempt))`, at most `5` attempts, honouring `Retry-After`; `4xx` (except `408`/`429`) is fatal, `5xx`/network errors are retryable. Resume uses HTTP `Range` and re-hashes the whole file at the end (partial hashes are not trusted).


---

# 6. SUPPLEMENTAL REFERENCE: MODULE RESOLUTION, MVS SEMANTICS & CROSS-LANGUAGE COMPARISON

## 6.1 Cross-Language Module & Package Comparison

| Feature | Vetra | C | C++ (C++20) | Python | Rust | Java |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Manifest file | `registrar.pkg.yml` | None (`Makefile`/`meson`) | `CMakeLists.txt`/`vcpkg.json` | `pyproject.toml` | `Cargo.toml` | `pom.xml` / `build.gradle` |
| Lockfile | `pkg.lock` (SHA-256) | None | `conan.lock` | `uv.lock` / `poetry.lock` | `Cargo.lock` | `gradle.lockfile` |
| Resolution algorithm | Minimal Version Selection (MVS) | Manual | SAT / version ranges | Backtracking (`resolvelib`) | PubGrub / SemVer | Nearest-wins (Maven) / highest (Gradle) |
| Module declaration | `$pkg` / `$module` + `$export` / `$import` | `#include` text inclusion | `export module` / `import` | File/dir + `__init__.py` | `mod` / `use` / `pub` | `package` + `module-info.java` |
| Standard library prefix | `$std::*` (`$default`) | `<stdio.h>` | `std::*` | built-in stdlib | `std::*` / `core::*` | `java.*` |
| Monorepo support | `$workspace` | Subprojects | CMake subdirs | uv/pdm workspaces | `[workspace]` | Multi-module Maven/Gradle |
| Version of the *same* package twice | allowed across compat classes (aliases) | n/a | n/a | not possible | allowed across majors | not possible (nearest-wins) |
| Transitive visibility | none (declare it) | n/a | n/a | flat environment | none | compile-scope transitive |
| Dynamic selectors (`latest`, `+`) | forbidden | n/a | n/a | `latest` accepted | none | `LATEST`/`RELEASE`, `1.+` |

Additional ecosystems for reference: **Go modules** (`go.mod` minimum versions + `go.sum`: same MVS model, no upper bounds, semantic import versioning `/v2`), **npm/pnpm** (`package.json` + `package-lock.json`, `^`/`~`/`||`, nested `node_modules` duplicates), **Conan/vcpkg** (C/C++ recipes + binary caches, `conan.lock`/baseline commit), **uv/pip** (PEP 440 specifiers, resolvelib/PubGrub, `uv.lock`), **Gradle** (`strictly`/`prefer`/`reject` constraints, dependency locking, version catalogs). Vetra intentionally takes Go's resolution model, Cargo's manifest/feature/workspace model, npm/Cargo-style sparse registry indexing, and Bazel-style hermetic builds.

## 6.2 SemVer Constraints & MVS Resolution Rules

> The normative requirement grammar and SemVer precedence are in Section 2.3; the list below is the summary kept for cross-reference.
1. **Constraint Operators**:
   - `^X.Y.Z` (caret): compatible with `>= X.Y.Z, < (X+1).0.0` (or `< 0.(Y+1).0` when `X == 0`).
   - `~X.Y.Z` (tilde): patch-level updates `>= X.Y.Z, < X.(Y+1).0`.
   - `=X.Y.Z`: exact pin.
   - `path: "../..."`: local workspace/filesystem dependency (bypasses registry lookup; still recorded in `pkg.lock` with directory content hash).
2. **Additive Features**: Feature flags in `$features` MUST be strictly additive so unifying features requested by two dependents never disables functionality needed by either.
3. **Cyclic Dependencies**: Package-level dependency cycles in `registrar.pkg.yml` are rejected before compilation (`ERR_PKG_006`; the cycle path is printed).
4. **Frozen Builds**: `vetra pkg sync --frozen-lockfile` fails with exit `3` (`ERR_PKG_007`) if `pkg.lock` is missing or out of sync with `registrar.pkg.yml`.

### Filesystem-to-Module Tree Mapping & Scoped Visibility (`GAP-CONV-04`)

1. **Directory & File Resolution**:
   - Package entry points are `src/lib.vtra` (library) and `src/main.vtra` (binary).
   - A submodule `a::b` resolves to either `src/a/b.vtra` OR `src/a/b/mod.vtra` (never both simultaneously; having both `b.vtra` and `b/mod.vtra` is a fatal ambiguity error, `ERR_PKG_018`). **Update**: the directory facade is now `src/a/b/vpi.vtra` (Section 10); `mod.vtra` is the deprecated spelling (`WARN_PKG_VPI_LEGACY_FACADE`), and `b.vtra` beside `b/vpi.vtra` is `ERR_PKG_VPI_FACADE_AMBIGUOUS`. The `mod.vtra` names in the example below are the transitional form of `vpi.vtra`.
   - Parent modules declare child modules explicitly with `$module: b;` (or `$pub $module: b;`).
2. **Scoped Visibility Modifiers**:
   - **Unqualified / `_name`**: Private to the defining module file (and its inline child modules).
   - **`$pub`**: Public across package boundaries (exported when surfaced via `$export`).
   - **`$pub(pkg)`**: Package-private — visible to all modules within the same `registrar.pkg.yml` package, invisible to external consumers.
   - **`$pub(super)`**: Parent-scoped — visible only to the immediate parent module (`super`) and its sibling submodules.
   - **Visibility Leak Guard**: Attempting to re-export a `$pub(pkg)` or `$pub(super)` symbol through a public `$export: { ... }` block raises `ERR_MOD_501`.

```vetra
# File: src/net/mod.vtra
$pkg: my_service;
$module: codec;          # Resolves to src/net/codec.vtra or src/net/codec/mod.vtra

# File: src/net/codec.vtra
$pub(pkg) $fn: "decode_frame"(bytes: &[uint8]) -> Result[Frame, CodecError] {
    $ret parse_header(bytes);
}

$pub(super) $fn: "reset_decoder_ring"() -> void {
    # Callable only from src/net/mod.vtra and sibling src/net/* modules
}
```

### Dev-Dependencies & Build-Dependencies in `registrar.pkg.yml` (`GAP-CONV-05`)

`registrar.pkg.yml` separates normal runtime/library dependencies from test-only and host-build-only dependencies:

| Manifest Section | Scope & Target | Transitive to Consumers? | Linked into `vetra build`? |
| :--- | :--- | :--- | :--- |
| **`$dependencies`** | Library & binary runtime (`src/`) | Yes | Yes |
| **`$dev_dependencies`** | `$test`, `$bench`, `$fuzz`, `$kat` targets only | No (strictly local) | No (only `vetra test` / `vetra bench`) |
| **`$build_dependencies`** | `.vtramk` scripts & `$comptime` / `$@derive` host plugins | No | Host-only during Phase-0 / codegen |

- **Edge Cases**: Referencing a `$dev_dependencies` package from production `src/` code outside `$test`/`$bench` blocks fails module resolution (`ERR_PKG_017`, with `ERR_MOD_001` at the import site). Under cross-compilation (`--target aarch64-unknown-linux`), `$build_dependencies` are always compiled for the **host** triple.

```yaml
$package:
  $name: "vetra_edge_router"
  $version: "0.4.0"

$dependencies:
  std_net: "^1.2.0"

$dev_dependencies:
  test_fixtures: "^0.3.1"
  criterion_bench: "~0.8.0"

$build_dependencies:
  protobuf_codegen: "=2.1.0"
```

### Canonical Engine Driver Module Paths (`ENG-API-SIG`)

Programmatic compiler, memory, runtime, debugger, and testing driver APIs are exposed through five canonical `$std::*` module paths (while Phase-0 `__xxx__` singletons remain strictly top-level declarative configuration):

| Canonical Module Path | Engine Domain | Representative Exported Surface |
| :--- | :--- | :--- |
| **`$std::compiler`** | Compiler & `$comptime` driver | Target ISA queries, diagnostic emission, JIT/AOT pass hooks |
| **`$std::vmem`** | Unified Virtual Memory (`$vmem`) | Tier telemetry, NUMA node pinning, slab/ECC/checkpoint queries |
| **`$std::runtime`** | Executor (`$tc`) & `$routine` scheduler | Worker pool metrics, cooperative yield, panic/unwind hooks |
| **`$std::debug`** | Debugger & Time-Travel (`__dbg_ttd__`) | Trace ring snapshots, reverse-step control, symbolication |
| **`$std::testing`** | Test & benchmark harness | `assert_eq`, `assert_ne`, `assert_true`, `assert_close`, `$fail` |

```vetra
$import: $std::vmem::{tier_stats, current_numa_node};
$import: $std::runtime::{active_routines, yield_now};
$import: $std::testing::{assert_eq, assert_close};
```

## 6.3 Edge Cases & Security Guarantees
- **Checksum Mismatch**: Any downloaded or cached crate whose SHA-256 differs from `pkg.lock` aborts the build immediately (`ERR_PKG_008`; `vetra pkg audit --strict-hashes` re-verifies the whole cache).
- **Pre-release Isolation**: Pre-release versions (`1.2.0-rc.1`) are never selected by `^1.0.0` unless explicitly opted into.
- **Dunder Export Ban**: Exporting any `__xxx__` Phase-0 dunder or `__xxx` internal symbol across a module boundary is a fatal error (`ERR_MOD_501`).

## 6.4 Performance, Platform & Testing Guidance
- **Performance**: MVS runs in $O(V + E)$ without backtracking; resolved packages are cached in `$vmem.$tier5_storage` and indexed by SHA-256.
- **Platform Targets**: Target-conditional dependencies use `@cfg(target_os = "linux")` / `@cfg(target_arch = "aarch64")` guards in `registrar.pkg.yml`.
- **Testing**: Test `pkg.lock` determinism across clean machines (`vetra pkg sync --frozen-lockfile`), diamond-dependency MVS selection, and feature-unification builds.

---

# 7. REGISTRY PROTOCOL, PUBLISHING & SUPPLY-CHAIN SECURITY

## 7.1 Registry Index and Download Protocol (Sparse, HTTP)

| Endpoint | Method | Purpose | Notes |
| :--- | :--- | :--- | :--- |
| `/index/config.json` | GET | `{ "dl": "<template>", "api": "<url>", "auth_required": bool, "schema": 1 }` | cached with `ETag` |
| `/index/<prefix>/<name>` | GET | JSON-lines, one record per published version | prefix = `1/`, `2/`, `3/<c>/`, `<ab>/<cd>/` by name length (Cargo sparse layout); conditional GET (`If-None-Match`) so a no-op sync costs one `304` per package |
| `<dl>` (`/api/v1/packages/<name>/<ver>/download`) | GET | the `.vpkg` archive (tar+zstd) | `Content-Digest: sha-256=...`; redirects to a CDN allowed (hash verified after) |
| `/api/v1/packages/new` | PUT | publish | bearer token; body = metadata JSON + archive |
| `/api/v1/packages/<name>/<ver>/yank` (`DELETE`) / `unyank` (`PUT`) | | yank | no deletion, ever |
| `/api/v1/packages/<name>/owners` | GET/PUT/DELETE | ownership | |
| `/api/v1/search?q=` | GET | search | |

Index record (one JSON object per line, never rewritten except `yanked`):

```json
{"name":"crypto-core","vers":"2.1.3","deps":[{"name":"hardware-entropy","req":"^1.0.1","features":[],"optional":false,"default_features":true,"target":null,"kind":"normal","registry":null,"package":null}],"cksum":"sha256:e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855","features":{"aead":["dep:aead-impl"]},"yanked":false,"min_vetra":"1.0","links":null,"v":1}
```

Full-text and size limits: archive `<= 50 MiB` (larger needs registry approval), name `<= 64` chars, `<= 5` keywords. Auth: `Authorization: Bearer <token>`; tokens come from the OS keychain (`vetra pkg login`), the `VETRA_REGISTRY_TOKEN` env var (CI), or a credential-provider executable (`$credential_provider` in config); tokens are never written to `pkg.lock`, logs, or the archive.

**Execution class**: every network operation is **ASYNC** (`$handle[Bytes]`; up to `jobs * 2` concurrent connections multiplexed over HTTP/2); the only SYNC-GATE is the final atomic `rename` + durability fence (`fsync` of the file and parent directory) that publishes a verified cache entry; hash comparison is constant-time.

## 7.2 Resolver Data Flow and Caching

1. Index lookups are read from `$VETRA_HOME/registry/index/` (a sparse local mirror keyed by URL hash) and validated with `ETag`; with `--offline` only the local mirror is used (`ERR_PKG_009` when a needed record is missing).
2. `Index::manifest(key, version)` returns the dependency list from the index record - **no archive is downloaded to resolve**; archives are fetched only for the build list's versions (Section 5.2).
3. A negative result for a name (404) is cached for `60 s` to avoid hammering a registry during typo storms.
4. Resolution time budget: one DNS+TLS handshake per registry (connection reuse), `O(P)` conditional GETs for `P` packages in the graph.

## 7.3 Publishing Pipeline (`vetra pkg publish`)

| Step | Check | Failure id |
| :--- | :--- | :--- |
| 1. Validate manifest | required metadata (`$description`, `$license`/`$license_file`), `*` requirements, `path`-only deps, SPDX parse, name confusability | `ERR_PKG_016` |
| 2. Build archive | deterministic `.vpkg` (sorted entries, mtime `0`, uid/gid `0`, modes normalised, zstd level fixed) | |
| 3. Verify in sandbox | unpack to a clean temp dir and run `vetra build --locked --offline` with only the declared dependencies (catches files missing from `$include`) | `ERR_PKG_016` |
| 4. API-compat check (optional, `--semver-check`) | public-API diff against the previously published version: removed/changed `$pub` items require a major (or `0.minor`) bump | `ERR_PKG_016` |
| 5. Error-band check | every `@error_band` (and `overflow:` band) of the package lies inside the registrar grant recorded in `$error_band`; no namespace-`3` (user-local) band; the grant is still valid and unique at the registrar | `ERR_PKG_022` |
| 6. Upload | token auth, `Content-Digest`; server re-verifies and indexes | `ERR_PKG_009` (unreachable) |

Publishing is **immutable**: a version is never overwritten or deleted; mistakes are fixed by `vetra pkg yank <name>@<ver>` (hides it from new resolutions; locked users keep building) and a new version. `--dry-run` runs steps 1-5 only.

## 7.4 Supply-Chain Security Model

| Threat | Mitigation | Upstream parity |
| :--- | :--- | :--- |
| Tampered download / mirror | SHA-256 (optional BLAKE3) in `pkg.lock`, verified before unpacking; hash comes from the lock, not the server | Cargo/npm integrity fields, pip `--require-hashes` |
| Malicious publisher update | MVS never auto-upgrades; `update` is explicit and shows the diff; `vetra pkg audit` flags new versions' new dependencies | Go MVS, lockfiles |
| Dependency confusion | per-dependency `registry:` pin; scoped names; a name present in two configured registries without an explicit pin is `ERR_PKG_003` | npm scopes, Maven group ids |
| Typosquatting | confusable-name rejection at publish (`-`/`_`, case, homoglyphs, edit distance 1 from a popular name needs review) | PyPI/crates.io policies |
| Compromised build scripts | `$build_dependencies` and build scripts run in the `.vtramk` sandbox: no network, read-only source tree, write only to `OUT_DIR` (strict mode default for non-workspace packages) | Bazel sandbox, `cargo-vet`/`cargo-crev` ideas |
| Account takeover | publisher signatures (ed25519) + transparency log entry per publish; `vetra pkg verify --signatures` checks the log | sigstore/npm provenance, Go checksum DB |
| Known vulnerabilities | `vetra pkg audit` against an advisory database (OSV schema); `--deny` turns advisories into `ERR_PKG_026` | `cargo audit`, `npm audit`, OWASP dependency-check |
| License risk | `vetra pkg audit --licenses` against an allow/deny SPDX policy file | `cargo deny`, `license-maven-plugin` |
| Reproducibility | deterministic archives, deterministic lock, `--deterministic` builds, `vetra pkg verify --rebuild` rebuilds from source and compares with the published artifact hash | reproducible-builds.org, Bootstrappable Builds |
| SBOM / provenance | `vetra pkg sbom --format=spdx|cyclonedx`, SLSA-style provenance attestation emitted by `publish` in CI | Syft, `cargo-cyclonedx` |

> **PENDING CONVENTION (R2-A3-22)**: the registry endpoints, `vetra pkg {yank,owner,login,logout,search,info,why,vendor,fetch,verify,sbom,metadata,outdated,lock}` subcommands, `--minimal-versions`, `--semver-check`, `$sources`, `$credential_provider` and the transparency-log design are proposals; [`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md) lists only `new`, `init`, `pkg {add,remove,update,sync,publish,tree,audit}`; its owner must adopt the additional commands.

---

# 8. `vetra pkg` COMMAND REFERENCE

| Command | Flags (selected) | Effect | Exit codes |
| :--- | :--- | :--- | :--- |
| `vetra new <name> [--lib\|--bin] [--edition 2026]` | `--vcs none` | scaffold manifest + `src/` | `0`, `2` |
| `vetra init` | | create manifest in CWD | `0`, `2` |
| `vetra pkg add <spec>...` | `--dev`, `--build`, `--optional`, `--features a,b`, `--no-default-features`, `--git URL --rev/--tag/--branch`, `--path P`, `--rename ALIAS`, `--registry R`, `--target '@cfg(...)'`, `--workspace-dep` | edit manifest (formatting and comments preserved) and sync | `0`, `2`, `3` |
| `vetra pkg remove <name>` | `--dev`, `--build` | edit manifest, prune lock | `0`, `2` |
| `vetra pkg update [-p spec]` | `--precise V`, `--dry-run`, `--aggressive` | raise floors (Section 2.4) | `0`, `3` |
| `vetra pkg sync` | `--frozen-lockfile`, `--locked`, `--offline`, `--minimal-versions` | resolve + fetch | `0`, `3` |
| `vetra pkg tree` | `-i NAME` (invert), `-e features`, `--duplicates`, `--depth N`, `--prefix none\|indent\|depth`, `--format '{p} {f}'` | print dependency tree | `0` |
| `vetra pkg why <name>` | | shortest path(s) from the root to a package | `0`, `1` |
| `vetra pkg audit` | `--strict-hashes`, `--licenses`, `--deny`, `--json` | integrity + advisories + licenses | `0`, `3` |
| `vetra pkg publish` | `--dry-run`, `--no-verify`, `--semver-check`, `--workspace` | Section 7.3 | `0`, `3` |
| `vetra pkg yank <name>@<ver>` / `--undo` | | Section 7.3 | `0`, `3` |
| `vetra pkg vendor <dir>` | `--versioned-dirs` | copy locked sources | `0`, `3` |
| `vetra pkg verify` | `--signatures`, `--rebuild` | re-hash cache / verify signatures / rebuild | `0`, `3` |
| `vetra pkg metadata` | `--format-version 1` | machine-readable resolve graph (JSON) for IDEs | `0` |
| `vetra pkg outdated` | | newest compatible vs locked | `0` |
| `vetra pkg sbom` | `--format spdx\|cyclonedx` | emit SBOM | `0` |

Exit code `2` = usage error; `3` = manifest/lockfile/resolution failure (matches [`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md) §5.3).

## 8.1 Migration Table (Other Ecosystems -> `registrar.pkg.yml`)

| Source | Action | Vetra |
| :--- | :--- | :--- |
| `cargo add serde --features derive` | | `vetra pkg add serde --features derive` |
| `Cargo.lock` | | not imported; run `vetra pkg sync` (MVS yields different, lower versions by design) |
| Maven `<dependency>` with `<scope>test</scope>` | | `$dev_dependencies` |
| Maven BOM / `dependencyManagement` | | `$workspace_dependencies` + `$patch` |
| Gradle `implementation` / `api` | | `$dependencies` with `public: false` / `true` |
| Python `requirements.txt` pins | | `$dependencies` with `^` requirements, then lock |
| `pip install -e .` | | `path:` dependency / workspace member |
| `npm install --save-dev` | | `vetra pkg add --dev` |
| CMake `find_package(Foo REQUIRED)` | | `$dependencies: { foo: "^X" }` (for native libraries: `$links` + `$translate: true` foreign module, see [`imports-and-exports.md`](imports-and-exports.md) Section 3) |
| vcpkg `vcpkg.json` / Conan `conanfile.txt` | | native C/C++ libs via `$translate: true`; Vetra packages via `$dependencies` |
| Go `go.mod` `require` lines | | direct mapping (both are minimum-version); `go mod tidy` ~ `vetra pkg sync` |

---

# 9. PACKAGE ERROR IDS (`ERR_PKG_*`)

Symbolic ordinal ids in the sense of [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) Section 8.9: names, not numeric registry codes (no `@error_band`); the prefix `ERR_PKG` is defined only in this document. They are the user-visible ids of `vetra pkg` / `vetra build` package-resolution diagnostics; `ERR_MOD_*` ids (module resolution) remain in [`imports-and-exports.md`](imports-and-exports.md).

## 9.1 Table

| Id | Exit | Severity | Condition |
| :--- | :-: | :-: | :--- |
| `ERR_PKG_001` | `3` | fatal | manifest unreadable, invalid YAML, or a value of the wrong type |
| `ERR_PKG_002` | `3` | fatal | unknown manifest key |
| `ERR_PKG_003` | `3` | fatal | duplicate dependency name in one table; a reserved `std-*` name; or a package name present in two registries without a `registry:` pin |
| `ERR_PKG_004` | `3` | fatal | invalid version or requirement syntax (Section 2.3) |
| `ERR_PKG_005` | `3` | fatal | resolution failure: no published version satisfies a requirement, or upper bounds conflict (edge, chosen version and requirement are printed) |
| `ERR_PKG_006` | `3` | fatal | package-level dependency cycle (the cycle path is printed) |
| `ERR_PKG_007` | `3` | fatal | `pkg.lock` missing or out of sync under `--locked`/`--frozen-lockfile` |
| `ERR_PKG_008` | `3` | fatal | checksum / tree-hash mismatch (cache entry quarantined) |
| `ERR_PKG_009` | `3` | fatal | registry unreachable, or needed data absent under `--offline` |
| `ERR_PKG_010` | `3` | fatal | signature, transparency-log or provenance verification failed |
| `ERR_PKG_011` | `0` | warning | a locked version has been yanked |
| `ERR_PKG_012` | `3` | fatal | a feature lists an unknown feature, dependency or `dep:` member |
| `ERR_PKG_013` | `3` | fatal | feature cycle |
| `ERR_PKG_014` | `3` | fatal | path escapes the package or workspace root, missing workspace member, or target path outside the package |
| `ERR_PKG_015` | `3` | fatal | duplicate workspace member name or path |
| `ERR_PKG_016` | `3` | fatal | publish validation failed (metadata, `*` requirement, path-only dependency, confusable name, forbidden file, semver-check) |
| `ERR_PKG_017` | `3` | fatal | `$dev_dependencies` package used from production (`src/`) code, or `$build_dependencies` used from target code |
| `ERR_PKG_018` | `3` | fatal | ambiguous module file: both `a/b.vtra` and `a/b/mod.vtra` exist (Section 6.2); the `vpi.vtra` successors are the `ERR_PKG_VPI_*` ids of Section 10.8 |
| `ERR_PKG_019` | `3` | fatal | `$edition` or `$min_vetra` not supported by this toolchain |
| `ERR_PKG_020` | `3` | fatal | two packages declare the same `$links` native library |
| `ERR_PKG_021` | `3` | fatal | vendored directory inconsistent with `pkg.lock` |
| `ERR_PKG_022` | `3` | fatal | package `@error_band` outside or overlapping its granted `$error_band`, a namespace-`3` band in a published package, or a manifest value that differs from the registrar's grant (reported with `E1104`, `E1105` or `E1111`) |
| `ERR_PKG_023` | `3` | fatal | `$patch` target not in the graph, or patch version does not satisfy the requirements |
| `ERR_PKG_024` | `3` | fatal | `$build_dependencies` artifact compiled for the wrong (non-host) triple |
| `ERR_PKG_025` | `3` | fatal | licence policy violation (`audit --licenses`) |
| `ERR_PKG_026` | `3` | fatal | advisory match under `audit --deny` |
| `ERR_PKG_027` | `3` | fatal | `$lock_version` or checksum algorithm unsupported by this toolchain |
| `ERR_PKG_028` | `3` | fatal | source-replacement cycle or invalid mirror definition |
| `ERR_PKG_029` | `0` | warning | a `public: false` dependency's types appear in this package's public API |

Section 6.2's references to "`ERR_MOD_*`" for cyclic package dependencies, `b.vtra`/`b/mod.vtra` ambiguity and dev-dependency misuse are these ids (`ERR_PKG_006`, `ERR_PKG_018`, `ERR_PKG_017`); import-cycle between *modules* stays `ERR_MOD_003`, unresolved import `ERR_MOD_001`, dunder export `ERR_MOD_501`.

## 9.2 Tests and Benchmarks

```vetra
$test: "mvs_diamond_selects_max_of_minimums" {
    $var: idx <- TestIndex::new()
        .publish("d", ["1.2.0", "1.3.1", "1.4.0"])
        .publish("b", ["1.2.0"], [dep("d", "^1.2.0")])
        .publish("c", ["1.0.0"], [dep("d", "^1.3.1")]);
    $var: bl <- mvs_build_list(&idx, &[req("b", "^1.2.0"), req("c", "^1.0.0")]).unwrap();
    assert_eq(bl.version_of("d"), "1.3.1");               # not 1.4.0
}

$test: "semver_prerelease_ordering" {
    $var: ordered <- ["1.0.0-alpha", "1.0.0-alpha.1", "1.0.0-alpha.beta", "1.0.0-beta", "1.0.0-beta.2", "1.0.0-beta.11", "1.0.0-rc.1", "1.0.0"];
    for ($var: usize i in 0..ordered.len() - 1) {
        assert_true(cmp_version(&parse_version(ordered[i]), &parse_version(ordered[i + 1])) < 0);
    }
}

$test: "lock_is_byte_identical_across_runs" {
    $var: a <- sync_fixture("workspace_a", []).lock_bytes();
    $var: b <- sync_fixture("workspace_a", []).lock_bytes();
    assert_eq(a, b);
}

$test: "pre_release_not_selected_by_caret" {
    $var: idx <- TestIndex::new().publish("x", ["1.0.0", "1.1.0-rc.1"]);
    assert_eq(mvs_build_list(&idx, &[req("x", "^1.0.0")]).unwrap().version_of("x"), "1.0.0");
}

$bench: "mvs_10k_packages_branching_4"(iterations: 50, warmup: 5) {
    $var: idx <- synthetic_index(10_000, 4);
    $std::bench::black_box(mvs_build_list(&idx, &[req("p0", "^1.0.0")]));
}
```

Complexity targets: `10,000` packages / `40,000` edges resolve in `< 25 ms` from a warm index (single lane); lock write `O(P log P)` for the sort; tree hashing `O(bytes)`.

## 9.3 Cross-Links
- Module `$import` & `$export` syntax: [`imports-and-exports.md`](imports-and-exports.md)
- CLI package commands (`vetra pkg`): [`vetra-cli-architecture-and-commands.md`](../cli/vetra-cli-architecture-and-commands.md)
- Build system (`.vtramk`): [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md)
- Error registry, `@error_band`, third-party band allocation (`$error_band`): [`error-handling-and-diagnostics.md`](error-handling-and-diagnostics.md) Sections 8.10, 8.14
- Directives, `@cfg`, profiles: [`directives-and-build-profiles.md`](directives-and-build-profiles.md)
- Build driver (`vetra make`, cache, sandbox): [`vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md)

---

# 10. DIRECTORY PACKAGES: THE `vpi.vtra` FACADE FILE

This section is the normative definition of **`vpi.vtra`**, the directory-package file of Vetra. It plays the role of Python's `__init__.py` and Rust's `mod.rs`: a directory that contains a file named `vpi.vtra` is a **directory package**; the file is its facade, its declaration list, its package-level scope and its public surface. It is the single mechanism by which source trees are grouped into packages at any depth: in user code, in `std/`, `non_std/` and `platform/`, in tests, examples and generated trees.

Terminology: a **manifest package** is the unit described by `registrar.pkg.yml` (Sections 1 to 3); a **directory package** is a directory with a `vpi.vtra`. A manifest package contains a tree of directory packages below its source root. The two layers do not replace each other (Section 10.6).

## 10.1 Definition and Rules in Brief

1. A directory `D` is a directory package if and only if `D/vpi.vtra` exists. Directories without `vpi.vtra` are **plain folders**: they hold files and further folders, they are never importable as packages, and they never become a package by accident (no auto-discovery, no namespace packages).
2. `$import: pkg::dir` and the path form `at $env:$path <- "./dir" get ...` resolve a directory package to `dir/vpi.vtra`. Importers receive the **export surface of `vpi.vtra`** and nothing else; the files inside the directory are private implementation (Section 10.4).
3. `vpi.vtra` **declares** its children (files and nested directory packages) with the existing `$module` statement, holds package-level declarations, and re-publishes the public surface with `$export` / `$reexport` (Section 10.2).
4. Nesting is unbounded except by the path-length limit of the VRE (255 UTF-8 bytes, [`../platform/vre/3-module-discovery-resolution-and-versioning.md`](../platform/vre/3-module-discovery-resolution-and-versioning.md) Section 7).
5. The file name is exactly `vpi.vtra` (lowercase, no digits, no hyphen, as required by [`naming-and-identifiers.md`](naming-and-identifiers.md)). `vpi` is a **reserved module name**: a child named `vpi` cannot be declared, and a file named `vpi.vtra` is always a facade, never an ordinary module.
6. `vpi.vtra` replaces `mod.vtra` and `index.vtra` as the directory facade name (Section 10.3 rule 5 states the transition). The file-plus-folder form `<m>.vtra` beside `<m>/` is kept as the **transitional form** (Section 10.3 rule 3).

## 10.2 The `vpi.vtra` File

### 10.2.1 Grammar

`vpi.vtra` is an ordinary Vetra source file with a restricted head and the full item grammar below it. Nothing new is added to the import or export grammar of [`imports-and-exports.md`](imports-and-exports.md) Section 2.8; the productions below only name which existing statements appear and in which order.

```ebnf
pk_file        = [ pk_header ] { pk_member } ;
pk_header      = "$pkg" ":" ident ";" ;                       (* optional; see rule 1 *)
pk_member      = module_decl | import_stmt | export_stmt | item | pkg_init ;
module_decl    = [ visibility ] "$module" ":" ident ";" ;     (* existing statement, Section 6.2 *)
visibility     = "$pub" [ "(" ( "pkg" | "super" ) ")" ] ;
item           = (* any module-level declaration: $const, $static, $fn, $struct, $enum, $trait, ... *) ;
pkg_init       = "$pkg_init" ":" "{" { stmt } "}" ;           (* PENDING owner confirmation, rule 4 *)
```

Rules:

1. **Header**: `$pkg: name;` is optional. In the facade of a manifest source root it must equal the manifest `$name` (otherwise `ERR_PKG_VPI_HEADER_MISMATCH`); in a nested `vpi.vtra` it is not allowed (the name of a nested package is its directory name).
2. **Children**: `$module: x;` declares the child `x`, which is `x.vtra` or the directory package `x/vpi.vtra` in the same directory (resolution in Section 10.3). `$pub $module: x;` additionally makes the namespace `<package>::x` addressable from outside; without `$pub` the child is internal and reachable only through what `vpi.vtra` re-exports. `$pub(pkg)` and `$pub(super)` follow Section 6.2.
3. **Imports and exports**: `$import`, `at $env:$path ...`, `$export`, `$reexport` and the additive `$export` blocks of [`imports-and-exports.md`](imports-and-exports.md) Sections 5 and 13.2 behave exactly as in any module. Re-exporting from a child uses an import of the child followed by `$reexport`: `$import: ./codec::{decode_frame}; $reexport: { decode_frame }`. `$export: $all` in `vpi.vtra` exports the declarations of `vpi.vtra` itself (never the children's items implicitly).
4. **Package initialisation** (Section 10.5): module-level `$const` and `$static` items of `vpi.vtra` are initialised as for any module. The optional `$pkg_init: { ... }` block holds statements that run once, after every child and every import of the package is initialised. **PENDING (owner confirmation)**: the keyword `$pkg_init` is the only new syntax in this section; without it, `$static` initialisers are the only package-level initialisation and everything else in this section stays valid.
5. **Orphans**: a `.vtra` file or directory package that sits in a package directory but is not declared by `$module` in its `vpi.vtra` (and is not a test, example or generated-data folder) is not part of the build: `WARN_PKG_VPI_ORPHAN_FILE` (an error under `--deny warnings` and in `vetra pkg publish`). There is no auto-discovery by directory listing (Rust-style explicit declaration, not Python-style implicit discovery).
6. **Encoding**: UTF-8, LF, final newline, like every source file; `vetra fmt` orders members as header, `$module` lines (declaration order is semantic, Section 10.5), imports, declarations, `$pkg_init`, `$export` blocks.

### 10.2.2 Source root of a manifest package

The source root of a manifest package is `src/`. Its facade is `src/lib.vtra` (library) or `src/main.vtra` (binary), **or** `src/vpi.vtra` for a library: `src/vpi.vtra` is exactly `src/lib.vtra` with the directory-package rules of this section. Having both `src/lib.vtra` and `src/vpi.vtra` is `ERR_PKG_VPI_FACADE_AMBIGUOUS`. A binary keeps `src/main.vtra` as its entry; it declares children with `$module` and may sit beside a `src/vpi.vtra` only when the manifest has a `$lib` target (the library facade).

## 10.3 Resolution Rules

Given an import path `s1::s2::...::sn` evaluated after the package layer of Section 4.5 selected a **start directory** (the dependency's source root, the current package's directory for a relative or `$module`-declared first segment, or the `.vlib` member path at run time):

1. **Walk**: for each segment `s` in directory `D` the candidates are the file module `D/s.vtra` and the directory package `D/s/vpi.vtra`. The segment must be declared by `$module: s;` in the facade of `D` (or be reachable by a relative path from inside the same package, rule 6). Exactly one candidate may exist; if the candidate is a directory package the walk continues in `D/s/`.
2. **Last segment**: after the last module segment, a remaining name selects a symbol of that module's export surface (`ERR_MOD_002` if not exported). A name that is both a child module and an exported symbol resolves to the module, as in [`imports-and-exports.md`](imports-and-exports.md) Section 2.7 rule 2; write `$import: a::b::{b}` for the symbol.
3. **Precedence of `<name>.vtra` beside `<name>/`**: the default is **no precedence, no guessing**:
   - only `<name>.vtra` exists (with or without a plain folder `<name>/` holding its parts): that file is the module. This is the **file-plus-folder transitional form** (the std/platform facade-plus-parts convention): the children declared in `<name>.vtra` resolve inside `<name>/`, which stays a plain folder as long as it holds no `vpi.vtra`;
   - only `<name>/vpi.vtra` exists: that directory package is the module;
   - both `<name>.vtra` and `<name>/vpi.vtra` exist: **`ERR_PKG_VPI_FACADE_AMBIGUOUS`** (fatal, both paths printed, fix-it "merge `<name>.vtra` into `<name>/vpi.vtra` and delete it"). No silent winner, no fall-through to a later resolution scope (consistent with [`imports-and-exports.md`](imports-and-exports.md) Section 1.4 step 2);
   - `<name>/` exists without `vpi.vtra`, no `<name>.vtra`, and the import addresses `<name>` as a module: **`ERR_PKG_VPI_NOT_A_PACKAGE`** with the note "add `<name>/vpi.vtra` to make this directory a package".
4. **Path form**: `at $env:$path <- "../shared/linear_algebra" get ...` and the short form `$import: ./linear_algebra::X` apply rule 3 to the last path component (`linear_algebra.vtra` or `linear_algebra/vpi.vtra`). The short form `.` names the facade of the current directory (`./vpi.vtra`), `..` the facade of the parent directory.
5. **Legacy spellings** (transition): when `<name>/vpi.vtra` is absent, `<name>/mod.vtra` and then `<name>/index.vtra` are still recognised as the directory facade and raise `WARN_PKG_VPI_LEGACY_FACADE`; if one of them coexists with `vpi.vtra` the result is `ERR_PKG_VPI_FACADE_AMBIGUOUS` (this is the successor of `ERR_PKG_018`, which remains the id for the `b.vtra` plus `b/mod.vtra` case in trees that have not migrated). `vetra pkg facades --to-vpi` (PENDING, Section 10.10) rewrites the tree.
6. **Encapsulation of the inside**: a file inside a directory package can be reached from **outside that directory** only through the package's facade. A relative path or `$module`-style import that names an inner file or an undeclared child from outside the package is `ERR_PKG_VPI_BYPASS_FACADE`. Inside the package, siblings import each other by `./name`, and a child imports the package-level declarations of its facade by `.` (Section 10.5 explains why this is not a cycle).
7. **Case and normalisation**: segment comparison is byte-wise on NFC names, as in [`imports-and-exports.md`](imports-and-exports.md) Section 13.2; two directory entries differing only in case are ambiguous on case-insensitive file systems.
8. **Run time**: a directory package `a/b/c` of manifest package `p` is the member `a/b/c` of `p.vlib`; the facade is stored as the member's interface record (`.vdep`) and its initialisation entry. The VRE never reads `vpi.vtra` source; the rule table of [`../platform/vre/3-module-discovery-resolution-and-versioning.md`](../platform/vre/3-module-discovery-resolution-and-versioning.md) Section 7 applies unchanged.

## 10.4 Visibility Rules

| Item | Visible to |
| :--- | :--- |
| declaration in `vpi.vtra`, no modifier or `_name` | `vpi.vtra` only (and its inline modules) |
| `$pub(super)` declaration in a child | the child's facade (`vpi.vtra`) and the child's siblings |
| `$pub(pkg)` declaration | every module of the same manifest package (never exported) |
| `$pub` declaration plus `$export` / `$reexport` in `vpi.vtra` | every importer of the directory package |
| `$pub $module: x;` | the namespace `<package>::x` is addressable by importers; they still see only `x`'s own export surface |
| `$module: x;` without `$pub` | internal; importers cannot name `x` (`ERR_PKG_VPI_BYPASS_FACADE`) |

- The export surface of a directory package is exactly its `vpi.vtra` `$export` blocks (additive blocks merged, duplicates `ERR_MOD_501`). A symbol that exists in a child but is not re-exported by `vpi.vtra` is not exported by the package (`ERR_MOD_002`, with the nearest candidates and the note "declared in child `x`, not re-exported").
- Re-exporting a `$pub(pkg)` or `$pub(super)` symbol through the facade is the visibility leak `ERR_MOD_501`.
- The reserved-name rules of [`imports-and-exports.md`](imports-and-exports.md) Section 7 (`__xxx`, `__xxx__`, `_private`) apply to the facade exports unchanged.

## 10.5 Initialisation Order, Declaration Order and Cycles

The compiler models each directory package as **two nodes** of the import DAG ([`imports-and-exports.md`](imports-and-exports.md) Section 1.4 step 5):

- the **declaration node**: the items declared in `vpi.vtra` (`$const`, `$static`, functions, types) and its imports;
- the **export node**: the `$export` / `$reexport` surface, which depends on the children it re-publishes.

Edges: export node -> declaration node; export node -> every re-exported child; child -> declaration node (when the child imports the facade with `.`); there is **no** edge from a declaration node to a child. Consequently a child using the package's own declarations is not a cycle, while a facade whose *declarations* need a child's items is rejected as an unresolved name (`ERR_MOD_001`; use `$pkg_init` or a function body, which are not initialisers).

Initialisation proceeds in this order, entirely at compile time for `$const` and before `$main` in dependency order for `$static` ([`imports-and-exports.md`](imports-and-exports.md) Section 1.4 step 8; Vetra modules still have no import-time side effects):

1. the packages and modules that the directory package imports (every edge leaving the package's nodes), in topological order of the DAG;
2. the declaration node of `vpi.vtra`, items in dependency order, ties broken by source order;
3. the children, in topological order among siblings; ties are broken by the **order of the `$module` lines in `vpi.vtra`**, so the order is deterministic and visible in the source;
4. the `$pkg_init` block (PENDING keyword), once, after rule 3;
5. the parent package continues.

Each package initialises exactly once per image; a `$lazy` import of a directory package defers the whole sequence to the first access (trampoline of [`imports-and-exports.md`](imports-and-exports.md) Section 4). Cycles: two siblings that import each other, a child that imports a sibling that re-imports it through the facade's export node, or a cycle between two directory packages is `ERR_MOD_003` with the shortest cycle printed (each package prints as `dir/vpi.vtra`). A cyclic dependency between `$static` initialisers inside one declaration node is `ERR_PKG_VPI_INIT_CYCLE`. Package-level (manifest) cycles stay `ERR_PKG_006`.

## 10.6 Interaction With `registrar.pkg.yml`, Workspaces and Roots

| Question | Rule |
| :--- | :--- |
| manifest root versus package root | the **manifest root** is the directory holding `registrar.pkg.yml`; the **source root** is `src/` below it; `vpi.vtra` roots are the directories below the source root. A `vpi.vtra` next to `registrar.pkg.yml` (outside any source root) is not a facade: `WARN_PKG_VPI_OUTSIDE_SOURCE_ROOT` |
| nested manifests | a directory below a source root that holds its own `registrar.pkg.yml` is a separate manifest package; a `vpi.vtra` never spans it, and an inner `$module` that points across it is `ERR_PKG_VPI_ROOT_NESTED_MANIFEST` |
| workspace members | members are found only by `registrar.pkg.yml` ([Section 3.2](#32-workspace-semantics-complete)); a lone `vpi.vtra` never makes a workspace member |
| dependency imports | `$import: dep::dir::Item` selects the dependency's `.vlib` (Section 4.5 step 2), then walks its directory packages by Section 10.3; the first segment after the dependency name is a child of the dependency's source-root facade |
| path dependencies | `path: "../x"` resolves `x/registrar.pkg.yml`, then `x/src/lib.vtra` or `x/src/vpi.vtra` as the root facade |
| test, bench, fuzz, example targets | each target root (`tests/`, `benches/`, `fuzz/`, `examples/`) may contain directory packages with the same rules; they are separate from the library tree and see it only through `$import: <own_package>::...` |
| std, non_std, platform trees | one manifest per module folder as in [`../vetra/vetra-codebase-scaffolding.md`](../vetra/vetra-codebase-scaffolding.md) Section 2.1; the module's facade is its `vpi.vtra` (going forward) |
| `vetra new --template lib` | scaffolds `src/vpi.vtra` (declaring no children and one `$export` block) in place of `src/lib.vtra` once the toolchain implements this section (PENDING, Section 10.10) |

## 10.7 Lockfile and Cache Hashing of the Package Tree

- A source tree is hashed as a **Merkle-style sorted tree**: entries are the relative paths (NFC, `/` separators) of every file that belongs to the manifest package, sorted bytewise, each with its SHA-256; the tree hash is the SHA-256 of the sorted `path NUL file_hash` records. `vpi.vtra` files are ordinary entries, so adding, removing or renaming a facade (including moving `m.vtra` to `m/vpi.vtra`) changes the hash. This is the hash recorded for path dependencies and verified for registry archives (`ERR_PKG_008` on mismatch).
- The tree hash input includes no host metadata (no mtime, no mode, no owner); an empty directory contributes nothing, so a directory package is identified by its `vpi.vtra` file alone.
- `pkg.lock` needs **no new key**: the `$checksum` of a dependency already covers the whole tree. `vetra pkg sync --frozen-lockfile` fails (`ERR_PKG_007`) if the tree changed.
- **Interface hash** of a directory package (`.vdep` key): SHA-256 over the export surface of `vpi.vtra` and, in `$module` declaration order, the interface hashes of the re-exported children. A change to a child body that leaves every exported signature unchanged does not change the package's interface hash, so importers of the package are not recompiled (incremental rules of [`../engines/compilation-engine.md`](../engines/compilation-engine.md) Section 17.3).
- The build-rule cache key of [`../cli/vetra-makefile-and-build-system.md`](../cli/vetra-makefile-and-build-system.md) includes the content hash of every `vpi.vtra` in the import closure of the compilation unit.
- `vetra pkg publish` validates the tree before archiving: no orphan files, no unresolved `$module`, no `ERR_PKG_VPI_*` error (reported as `ERR_PKG_016`).

**Package surface (add-only).** Every `vpi.vtra` exports its package surface, like Python `__init__.py`: importers use `$import: $x::pkg;` or `$import: $x::pkg::{name};` and never go into part files. Selection rule: all struct, enum, trait and type names, error-code constants (`ERR_*`), the public constants and the entry functions documented in the module `INTERFACES.md` (never a name starting with an underscore or an internal `*_impl`) go in `$export: { ... };`; a package under 25 public names uses `$export: $all;`; a group package re-exports only the main names (types and entry points, a few per child) of its child packages in `$reexport: { ... };`. A `vpi.vtra` without `$export` or `$reexport` gets the warning `WARN_PKG_VPI_NO_EXPORT`. `vetra/platform/vdk/tools/gen_vpi_exports.sh` writes the marked block `# exports: begin` .. `# exports: end` after the `$module` lines (`--apply`, `--check`).

## 10.8 Diagnostics

Symbolic ids in the sense of Section 9: names, not registry numbers; the ordinal of each id is **PENDING** (the numeric tail is assigned by the registrar when the family is adopted; until then the names are the contract). They live in the `ERR_PKG` / `WARN_PKG` namespace, exit status `3` for fatal ids (as for `ERR_PKG_018`); module-level failures keep `ERR_MOD_001`, `ERR_MOD_002`, `ERR_MOD_003` and `ERR_MOD_501` of [`imports-and-exports.md`](imports-and-exports.md).

| Id | Severity | Condition | Notes printed |
| :--- | :-: | :--- | :--- |
| `ERR_PKG_VPI_FACADE_AMBIGUOUS` | fatal | `<m>.vtra` and `<m>/vpi.vtra` both exist; or `vpi.vtra` coexists with `mod.vtra` / `index.vtra` in one directory; or `src/lib.vtra` and `src/vpi.vtra` both exist | both paths, fix-it to merge |
| `ERR_PKG_VPI_NOT_A_PACKAGE` | fatal | an import addresses a directory as a module but it has no `vpi.vtra` and no sibling `<m>.vtra` | "add `<dir>/vpi.vtra`" |
| `ERR_PKG_VPI_MODULE_MISSING` | fatal | `$module: x;` and neither `x.vtra` nor `x/vpi.vtra` exists | searched paths, nearest names |
| `ERR_PKG_VPI_MODULE_DUPLICATE` | fatal | the same child declared twice in one `vpi.vtra` | both lines |
| `ERR_PKG_VPI_BYPASS_FACADE` | fatal | importing an inner file or an undeclared or non-`$pub` child from outside the package by path | the facade to import instead |
| `ERR_PKG_VPI_RESERVED_NAME` | fatal | `$module: vpi;` or an import that names `vpi` as a module | rule 5 of Section 10.1 |
| `ERR_PKG_VPI_HEADER_MISMATCH` | fatal | `$pkg:` differs from the manifest `$name`, or appears in a nested `vpi.vtra` | both names |
| `ERR_PKG_VPI_INIT_CYCLE` | fatal | `$static` initialisers of one `vpi.vtra` depend on each other | the cycle |
| `ERR_PKG_VPI_ROOT_NESTED_MANIFEST` | fatal | a `$module` or relative import crosses into a directory that has its own `registrar.pkg.yml` | both manifest paths |
| `WARN_PKG_VPI_ORPHAN_FILE` | warning | a `.vtra` file or package directory is not declared by its `vpi.vtra` | the line to add |
| `WARN_PKG_VPI_LEGACY_FACADE` | warning | `mod.vtra` or `index.vtra` used as the directory facade | `vetra pkg facades --to-vpi` |
| `WARN_PKG_VPI_OUTSIDE_SOURCE_ROOT` | warning | `vpi.vtra` beside `registrar.pkg.yml` or outside every source root | the roots |

## 10.9 Worked Example

```text
net_kit/
  registrar.pkg.yml                 # $package: { $name: "net_kit" ... }
  src/
    vpi.vtra                         # root facade of the package (library)
    net/
      vpi.vtra                       # directory package `net`
      codec.vtra                    # file module
      wire/
        vpi.vtra                     # nested directory package `net::wire`
        frame.vtra
        checksum.vtra
    scratch/                        # plain folder: no vpi.vtra, not importable
      notes.vtra
```

```vetra
# File: src/vpi.vtra
$pkg: net_kit;
$pub $module: net;
$import: ./net::{decode_frame, Frame};
$reexport: { decode_frame, Frame }
```

```vetra
# File: src/net/vpi.vtra  (package net)
$module: codec;                     # internal child
$pub $module: wire;                 # namespace net::wire is addressable
$import: ./codec::{decode_frame};
$import: ./wire::{Frame};
$const: usize:max_frame_len <- 65536;           # package-level declaration, private to net
$pub(super) $fn: "limit"() -> usize { $ret max_frame_len; }
$reexport: { decode_frame, Frame }

# File: src/net/codec.vtra
$import: .::{limit};                # child reads its facade's $pub(super) item
$import: ./wire::{Frame};           # sibling directory package, through its facade
$pub $fn: "decode_frame"(bytes: &[uint8]) -> Result[Frame, CodecError] { $ret parse(bytes, limit()); }

# File: src/net/wire/vpi.vtra  (package net::wire)
$module: frame;
$module: checksum;
$import: ./frame::{Frame};
$reexport: { Frame }
```

Consumer in another package that declared `net_kit` in `$dependencies`:

```vetra
$import: net_kit::net::{decode_frame};      # resolves net_kit .vlib -> net/vpi.vtra
$import: net_kit::net::wire::{Frame};       # nested package
# $import: net_kit::net::codec::decode_frame;   -> ERR_PKG_VPI_BYPASS_FACADE (codec is not $pub)
# $import: net_kit::scratch::notes::X;           -> ERR_PKG_VPI_NOT_A_PACKAGE (plain folder)
```

Initialisation order inside `net_kit::net`: imports of `net` (none external), declaration node (`max_frame_len`, `limit`), children in `$module` order: `codec` (needs `wire`, so `wire` initialises first by topological order, its own `frame` before `checksum` by declaration order unless `frame` imports `checksum`), then the export node.

## 10.10 Comparison and Pending Items

| Aspect | Vetra `vpi.vtra` | Python `__init__.py` | Rust `mod.rs` |
| :--- | :--- | :--- | :--- |
| marker of a package | `vpi.vtra` required; plain folders are not packages | optional since PEP 420 (namespace packages) | none required; the `mod` declaration, not the folder, defines a module |
| file or folder form | `<m>/vpi.vtra`; `<m>.vtra` beside `<m>/` is the transitional form; both together is an error | package directory only (a module file `m.py` and package `m/` clash silently by search order) | `m/mod.rs` or `m.rs` plus `m/`; both together is an error |
| declares children | yes, `$module` (explicit, orphans warned) | no (any file in the directory is importable) | yes, `mod x;` |
| re-export surface | `$export` / `$reexport`; importers see only it | `from .x import y` and `__all__` (importers can still reach submodules) | `pub use`, `pub mod` |
| private by default | yes; `$pub`, `$pub(pkg)`, `$pub(super)` | no (`_x` convention) | yes; `pub`, `pub(crate)`, `pub(super)` |
| runs code on import | no import-time side effects; `$static` initialisers and optional `$pkg_init` in a defined order | arbitrary statements, at first import | none |
| initialisation order | dependencies, facade declarations, children by `$module` order, `$pkg_init` | execution order of imports at run time | not applicable |
| cycles | rejected (`ERR_MOD_003`); a child may use its facade's declarations without a cycle | allowed (partial initialisation) | allowed inside a crate |
| lazy import | `$lazy` import of the package | `importlib` / lazy loaders | not applicable |
| nesting | any depth | any depth | any depth |
| hashing and locking | whole source tree in the Merkle tree hash; per-package interface hash | wheel hash | `Cargo.lock` per crate |

**PENDING owner confirmation**: (1) the `$pkg_init` keyword (Section 10.2.1 rule 4); (2) whether `src/vpi.vtra` should become the default library facade in `vetra new --template lib` and whether `src/lib.vtra` is then retired after one edition; (3) the `vetra pkg facades --to-vpi [--check]` migration command (CLI document Section 3.2); (4) the numeric ordinals of the `ERR_PKG_VPI_*` ids; (5) whether a `$module: $all;` shorthand (declare every sibling in lexical order) is wanted for very large generated packages; the default here is explicit declaration only.
