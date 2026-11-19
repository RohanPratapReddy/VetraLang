# VRE MODULE & LIBRARY DISCOVERY, RESOLUTION AND VERSIONING (`$std::...`, PACKAGE ROOTS, LOCK, LAZY/DYNAMIC)

- **NOTE**: Compile-time module resolution is owned by [`../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md) Sections 1-2 and the package layer by [`../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) Sections 4.4-4.5, 6.2 and 7. This file defines the **run-time counterpart**: how the VRE finds the libraries an image names, in which order, with which version rules, and what it does when it cannot. Nothing here changes the compile-time rules; where an image was built by a compiler that followed them, run-time resolution must reproduce the same bindings (the *binding equivalence rule*, Section 2.3).
- Status words: **DOCUMENTED**, **IMPLEMENTED**, **DESIGN**, **PENDING CONVENTION** as in [`1-runtime-contents-and-installed-layout.md`](1-runtime-contents-and-installed-layout.md).
- Analogue: the Java class loader hierarchy, `--module-path`, `-cp`, module layers, `ServiceLoader`.

---

## Table of Contents

1. [Why the VRE Resolves at Run Time](#1-why-the-vre-resolves-at-run-time)
2. [The Run-Time Resolution Order](#2-the-run-time-resolution-order)
3. [Search Roots and the Effective Module Search List](#3-search-roots-and-the-effective-module-search-list)
4. [The `$std` Namespace: Never Shadowed](#4-the-std-namespace-never-shadowed)
5. [Versioning: Toolchain, Edition, Runtime, Library](#5-versioning-toolchain-edition-runtime-library)
6. [Package Roots, `.vlib` and `pkg.lock`](#6-package-roots-vlib-and-pkglock)
7. [Module Names, Paths and Case Rules](#7-module-names-paths-and-case-rules)
8. [Fetching at Run Time](#8-fetching-at-run-time)
9. [Lazy, Deferred and Dynamic Ingestion at Run Time](#9-lazy-deferred-and-dynamic-ingestion-at-run-time)
10. [Foreign (`$lang`) Modules](#10-foreign-lang-modules)
11. [Module Lifecycle in the Runtime](#11-module-lifecycle-in-the-runtime)
12. [Failure Modes and Diagnostics](#12-failure-modes-and-diagnostics)
13. [Caching](#13-caching)
14. [Worked Examples](#14-worked-examples)
15. [Java Comparison](#15-java-comparison)
16. [Pending Conventions](#16-pending-conventions)
17. [Cross-Links](#17-cross-links)

---

# 1. Why the VRE Resolves at Run Time

A `.vmar` holds exactly one module. Its `META` section records a *dependency count* and names; "names resolved by the VRE module path; multi-module linking is DESIGN" ([`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) Section 1.1). The VVM linker resolves function indices, constants, globals and native descriptors **inside one module** and against the **host table**; it does not search the file system. The VRE supplies the missing half: given a dependency name, produce the verified module object. This is the same division as JVM (the VM links classes, the class loader finds them).

| Concern | Owner |
| :--- | :--- |
| parse, verify, link one image | VVM (loader, verifier, linker) |
| turn a module path into image bytes | VRE (this file) |
| decide *which version* of a library | lock file at build time, VRE at run time only to *confirm* |
| capability checks on native services | VVM native bridge with VRE policy ([`6-memory-limits-security-policy-and-diagnostics.md`](6-memory-limits-security-policy-and-diagnostics.md)) |

---

# 2. The Run-Time Resolution Order

## 2.1 Compile-Time Order (Reference)

The compile-time Module Resolution Order of [`../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md) Section 1.2:

| Rank | Scope | Notes |
| :-: | :--- | :--- |
| 1 | `$local` | relative paths, current source directory |
| 2 | `$workspace` | members of the workspace manifest |
| 3 | `$installed` | external dependencies from `pkg.lock` (MVS) |
| 4 | `$default` / `$std::*` | standard library embedded in the toolchain |
| 5 | `$lang` | foreign runtime bridge (`$translate: true`) |

and the package-level rules of the modules document Section 4.5 (a directory resolves to its `vpi.vtra` facade, Section 10; `<m>.vtra` beside `<m>/vpi.vtra` is `ERR_PKG_VPI_FACADE_AMBIGUOUS`; the run-time order of Section 2.2 is unchanged): a first segment `$std` resolves in the toolchain std; a first segment equal to a `$dependencies` key resolves in that dependency's `.vlib`; relative paths and `$module` children resolve inside the package; anything else is `ERR_MOD_001`; transitive dependencies are **not** importable.

## 2.2 Run-Time Order

At run time an image has **no source tree**, so `$local` and `$workspace` scopes collapse into *the image's own package*. The VRE order, for a dependency name `N` required by a loaded module `M`:

| Rank | Root | Searched when | Result |
| :-: | :--- | :--- | :--- |
| 1 | the loaded container's own modules (a container of images, `R6-VVM-04`) | `N` is a module of the same package | the member image |
| 2 | **`$std`** root `lib/std/<family>/` | the first segment is `$std` or the `$std:$file:...` form | the library `.vlib`; **terminal**: a miss is an error, search never continues past rank 2 for `$std` names |
| 3 | declared package roots, in lock order | the first segment equals a key of the program's recorded `$dependencies` | that dependency's `.vlib` at the locked version |
| 4 | `modules.path` / `--module-path` / `--add-library` roots | `N` is an explicitly rooted library that the program does *not* declare (for example a plugin) | first match in list order |
| 5 | the runtime package root (`modules.package_root`) | the lock names a dependency not present in rank 3's roots | fetched copy (Section 8) when allowed |
| 6 | foreign bridge cache | `N` is a `$lang` module | cached native bridge library (Section 10) |
| 7 | none | | `ERR_MOD_001` |

Rank 2 before 3 reproduces the compile-time rule 1 of the modules document ("a `$import` whose first segment is `$std` resolves in the toolchain std"). Rank 4 is a run-time-only convenience (the equivalent of adding to `-cp`); it is **never consulted for `$std` names and never for names that appear in the program's lock**, so it cannot be used to substitute a locked dependency (Section 6.3).

## 2.3 Binding Equivalence Rule

For every import the compiler resolved, the run-time resolution must yield a module with the **same content hash** that the build recorded (the lock stores content hashes: modules document Section 2.1, `pkg.lock` structure). The VRE checks:

1. the resolved module's `content_sha256` equals the hash recorded for that name in the image's dependency table (design: `META` dependency entries carry `name` and the expected `content_sha256`; the dependency table layout is `R6-VVM-04`);
2. otherwise resolution **fails** (`ERR_MOD_001` with the expected and found hashes in the note). There is no "same name, different build, hope for the best" fallback.

Standard-library modules are the exception only in *how* the hash is obtained: the expected hash of `$std::x` comes from `runtime.yml` of the **runtime the image was built against**, recorded as the `std_build_id` (the `BUILD_ID` of the toolchain's std at build time). A runtime whose own `BUILD_ID` differs but whose per-module digests for the imported modules are equal is accepted (module-level compatibility, Section 5.4).

---

# 3. Search Roots and the Effective Module Search List

The launcher builds the **effective module search list** once, before the entry function runs, and freezes it (launcher file Section 7). Construction order:

| Step | Contribution | Source |
| :-: | :--- | :--- |
| 1 | the container's member images | the program |
| 2 | the std root | `modules.std_dir` (default `lib/std`) of the runtime home |
| 3 | package roots of the lock, in lock order | `modules.lockfile` (default `pkg.lock` next to the program) + `modules.package_root` |
| 4 | `modules.path` entries | merged configuration layers (lowest first, `+path` appends) |
| 5 | `VETRA_MODULE_PATH` entries | environment (separator `:` Unix, `;` Windows) |
| 6 | `--module-path` and `--add-library` entries | command line |

Within steps 4-6, a later entry is searched **later** (first match wins), so command-line entries do not override earlier ones by being later. To *prefer* an entry the operator uses `--module-path` with `^` prefix (**PENDING CONVENTION R6-VRE-12**: prepend marker; default is append, the safe choice).

`vre info --json` prints the list as `module_path`; `vre list-modules` prints what is available under each root.

```text
effective module search list (example)
  1  container:app.vcnt                         members: main, config, handlers
  2  std:/opt/vetra/vre/1.0.0/lib/std           13 families, 129 libraries
  3  lock:/var/cache/vetra/packages             crypto-core@2.1.3, hardware-entropy@1.0.4
  4  path:/srv/app/libs                         plugins
```

A search-list entry may be a **directory of `.vlib` files**, a single `.vlib`, or a directory of `.vmar` files (loose modules, for development and tests). A directory is scanned **lazily** (file name probing by module path, never a full directory read) so a large root costs nothing until used.

---

# 4. The `$std` Namespace: Never Shadowed

| Rule | Source / rationale |
| :--- | :--- |
| `$std::*` is part of the toolchain/runtime, not of the dependency graph; it never appears in `pkg.lock`; a `$dependencies` entry named `std-*` is rejected (`ERR_PKG_003`, reserved name) | modules document Section 4.4 |
| a package cannot pin or shadow std; a third-party replacement publishes under its own name | same |
| the VRE enforces the rule at run time as well: **no root other than `modules.std_dir` is searched for a `$std` name**, even if the directory contains `lib/std`-looking files | defense against library-path injection (the analogue of refusing `java.*` classes from a user class path) |
| std items are stable within an `$edition`; `$unstable` items need `$experimental` | modules document Section 4.4 |
| a module outside `lib/std` that *declares* itself `$std::...` fails verification of its metadata (the `META` module name does not match its location) | design |

## 4.1 Std Name Forms and Where They Land

The documents use several spellings; the VRE maps all of them to one file path under `lib/std`:

| Source spelling | Example | Resolved to |
| :--- | :--- | :--- |
| `$std::<module>` | `$std::fs` | `lib/std/core/fs.vlib` |
| `$std::<module>::<sub>` | `$std::fs::nvme` | member `nvme` of `fs.vlib` |
| `$std:$file:<kind>` | `$std:$file:json` | `lib/std/file/file-json-jsonl.vlib` (kind -> library stem table in the shipped-library file) |
| alias spellings | `$std::re` for `$std::regex`, `$std::pandas` for `$std::dataframe`, `$std::networkx` for `$std::graph` | the alias table of [`../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md) Section 11 |
| dotted string form | `at $env:$path::$default <- "std.memops.dyn_cast" get { ... }` | `lib/std/core/memory-ops-and-casting.vlib` member `dyn_cast` |

The complete mapping module -> family -> file is the table of [`4-standard-library-as-shipped.md`](4-standard-library-as-shipped.md).

---

# 5. Versioning: Toolchain, Edition, Runtime, Library

## 5.1 Four Version Axes

| Axis | Identifier | Where recorded | Meaning |
| :--- | :--- | :--- | :--- |
| Toolchain | `vetra <semver> (<git-sha> <date>) <triple>` | `vetra --version`, the image `META` producer string (fixed per compiler build) | which compiler produced the image |
| Language edition | `$edition`, `$min_vetra` | `registrar.pkg.yml`, image `META` | stability promise of `$std` items |
| Image ISA | `isa_rev` (header), `profile_mask` | `.vmar` header | what the VVM must accept |
| Runtime | `VRE_VERSION`, `VVM_VERSION`, `BUILD_ID`, `STD_BUILD_ID` | `release` file | what is installed |
| Library | semver per package | `pkg.lock` | third-party code, MVS-selected |

## 5.2 Runtime Compatibility Rule

An image runs on a runtime **iff all** hold:

1. `image.isa_rev <= runtime.ISA_REV` (a loader refuses a higher revision; `0` is rejected);
2. `image.profile_mask & ~runtime.PROFILE_MASK == 0` (no profile the runtime did not build in);
3. `image.edition <= runtime.EDITION` and `runtime.VRE_VERSION >= image.min_vetra` interpreted as a *minimum runtime* (the modules document defines `$min_vetra` for the toolchain; applying it to the runtime is **PENDING CONVENTION R6-VRE-12**);
4. every `$std` module the image imports exists in the runtime (`runtime.yml` `modules`) with a compatible module digest (Section 5.4);
5. every native constant's descriptor agrees with the host table (image Section 6.3).

The failure of 1-2 is a verifier-class rejection (exit `65`), of 3-4 a link failure (`ERR_MOD_001`, exit `67`), of 5 a load rejection. The error text always names the first failing rule.

## 5.3 Version Selection Between Runtimes

A program or a deployment may be pinned to a runtime:

| Mechanism | Effect |
| :--- | :--- |
| `--runtime-home` / `VETRA_RUNTIME_HOME` | exact tree |
| a container manifest field `requires.runtime` (PENDING, `R6-VVM-04`) | the launcher selects the best installed runtime that satisfies the range, among side-by-side installs (see [`7-installation-upgrade-and-distribution.md`](7-installation-upgrade-and-distribution.md) Section 5) |
| `$VETRA_HOME/runtimes/current` symlink | the user default |

Selection among several satisfying runtimes picks the **highest `VRE_VERSION`** within the same major version; it never crosses a major version automatically (SemVer rule of the modules document Section 2.3).

## 5.4 Module-Level Compatibility of Std

Std is versioned as one unit (`STD_BUILD_ID`) but *checked per module*. The runtime accepts a program built against a different std build when the **digest of each imported std module (and of its transitive std dependencies)** is identical in both builds. This makes patch releases of the runtime (a fix in `$std::sync`) compatible with images that never import `$std::sync`, and it makes a fix in an imported module an explicit, detectable event rather than a silent behavior change. Behavior-preserving rebuilds that change a digest require the image to be re-sealed against the new runtime (`vre verify --relink` is **PENDING CONVENTION R6-VRE-12**); until then the program is rejected with the hash difference named.

## 5.5 Semantic Versioning Policy of the Runtime

| Change | Version part |
| :--- | :--- |
| new std module or new items in an existing module (additive) | minor |
| bug fix, performance, security fix without ABI change | patch |
| removal or behavior change of a stable std item, a higher `ISA_REV`, a removed profile | major |
| new `isa_rev` that still accepts all older revisions | minor |

---

# 6. Package Roots, `.vlib` and `pkg.lock`

## 6.1 Package Root Layout

```text
<modules.package_root>/
  index/                              sparse registry mirror (only if fetching is allowed)
  packages/
    crypto-core/2.1.3/
      crypto-core.vlib                the library
      package.yml                     name, version, hashes, dependencies, error band, license
    hardware-entropy/1.0.4/
      hardware-entropy.vlib
      package.yml
  by-hash/
    sha256-e3b0c442.../               content-addressed copies (hard links or copies)
```

A package archive on the registry is a `.vpkg` (tar+zstd) holding **sources** (modules document Section 7.3). The runtime package root holds only the **built** `.vlib` form, produced by the build step of the VDK or by a *runtime package bundle* (Section 6.4). The VRE never compiles a package on request (the only compilation it performs is the internal atomic materializer for sealed foreign-platform inputs, [seal/7](../seal/7-rematerialization-transaction.md)); if a package root holds only sources the lookup fails with `ERR_MOD_001` and a note "needs a build: install the VDK".

## 6.2 Using `pkg.lock`

The lock records, per dependency: name, exact version, source, and content hash (modules document Section 2.1). The runtime reads it as follows:

| Use | Rule |
| :--- | :--- |
| exact version | the root `packages/<name>/<version>/` is searched; any other version of the same name is **not** used even if present |
| hash check | the `.vlib` digest must equal the lock hash; mismatch is `ERR_MOD_001` with both hashes (the supply-chain rule: "the hash comes from the lock, not the server") |
| missing lock | a program without a lock resolves only `$std`, the container's own modules and rank 4 roots; a declared dependency with no lock is reported as `ERR_MOD_001` naming the missing lock (reproducibility is a build property, so run-time resolution refuses to guess) |
| `--locked` | always on for runtime-side resolution; there is no run-time MVS |
| `--offline` | forbids rank 5 fetching; a missing package yields `ERR_CLI_OFFLINE_CACHE_MISS` (exit `8`) when fetching was the only way to get it |

There is **no minimal version selection at run time**: MVS is a build-time activity of `vetra pkg`; the runtime consumes its result. This is the opposite of an unbounded class path scan and the reason two runs of the same program resolve the same libraries.

## 6.3 Substitution Is Not Possible Without the Lock

Rank 4 roots may add modules the lock does not know (plugins, user extensions). They may not provide a module whose name is in the lock or in `$std`; such a module in a rank 4 root is ignored with a warning (`W` level log), and with `--strict` the launch fails with `ERR_MOD_001`. This keeps "put a different jar earlier on the class path" attacks out.

**See also (VBF)**: a VBF 2.0 module has no name; the VRE finds an imported VBF module by the `core_hash` recorded in the importer's import identity table (`IMPI`) in its module store, and a module with a different `core_hash` is a different module (`ERR_COMP_LINK_UNDEFINED_SYMBOL` at load; the same lock-hash binding as above, applied to the closure). Name to `core_hash` is a build-time fact of the lock and the `.vdep` record: [`../vbf/16-libraries-modules-and-linking.md`](../vbf/16-libraries-modules-and-linking.md) Sections 2 and 4. A plugin shares no uids with its host; the VRE maps host import ordinals to plugin export ordinals at load (R14-VBF2-05, PENDING).

## 6.4 Runtime Package Bundles

To deploy a program on a machine that has no VDK and no network, the build side produces a **bundle**: the program's `.vmar`/container, the lock, and the `.vlib` files of every locked dependency, arranged as a package root. The bundle format is the container of containers of `R6-VVM-04` (**PENDING CONVENTION R6-VRE-03** for the `.vlib` internals); a bundle can be mounted as a read-only root with `--add-library` or unpacked into `modules.package_root`. The deployable "application image" of the VDK packager (see [`7-installation-upgrade-and-distribution.md`](7-installation-upgrade-and-distribution.md) Section 7) is a bundle plus a launcher stub.

## 6.5 Workspace Members at Run Time

A workspace (`$members` of the manifest) produces several images. At run time each image is a separate program; members that depend on each other resolve each other through the lock like any dependency (path dependencies are rejected at publish, but are allowed in a bundle because the bundle records the content hash). No workspace manifest is read at run time.

---

# 7. Module Names, Paths and Case Rules

| Rule | Detail |
| :--- | :--- |
| separator | `::` in names; `/` in file system paths; the launcher normalizes `\` to `/` on Windows when reading search-list entries |
| mapping | module `a::b::c` of package `p` is member `a/b/c` of `p.vlib` (the filesystem-to-module-tree rule of the modules document Section 6.2: `src/net/vpi.vtra` -> `net`; `src/net/mod.vtra` is the deprecated spelling). A directory package is one member whose interface record is the `vpi.vtra` export surface and whose initialisation entry runs once, children first by `$module` order, then the optional `$pkg_init` ([`../../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) Section 10.5) |
| directory packages at run time | the VRE sees no `vpi.vtra` source and no plain folders: a name that addresses a directory without a facade member is `ERR_MOD_001` (compile time: `ERR_PKG_VPI_NOT_A_PACKAGE`); a non-`$pub` child is not addressable from another package (the export table lists only the facade surface and `$pub $module` namespaces); two members `a/b` and `a/b/pk` never coexist (`vpi` is reserved, `ERR_PKG_VPI_RESERVED_NAME` at build time) |
| case | module names are case-sensitive; on case-insensitive file systems (default macOS, Windows) the VRE verifies the exact-case name from the `.vlib` directory table, never from the host listing, so `Net` and `net` can never alias |
| normalization | names are NFC-normalized UTF-8 identifiers per [`../conventions/strings-and-encoding.md`](../../conventions/strings-and-encoding.md); identifiers with `__` pairs are forbidden (anti-dunder, `ERR_MOD_*` family at compile time; at run time such a name fails the metadata check) |
| max length | module path up to 255 UTF-8 bytes (PENDING, folded into **R6-VRE-12**) |
| reserved first segments | `$std`, `$default`, `$lang`, `$local`, `$workspace`, `$installed` are never package names |

---

# 8. Fetching at Run Time

Fetching is **off by default** in the `container` and `slim` profiles and **optional** elsewhere (`vre-pkg`). It exists to cover one scenario: a locked package that was not shipped in the bundle.

| Aspect | Rule |
| :--- | :--- |
| Trigger | rank 5 only: the lock names a package not found in ranks 1-4, `net.offline` is `false`, the registry is in `registries.allow` |
| Protocol | the sparse HTTP protocol of the modules document Section 7.1: index record, `.vpkg` download with `Content-Digest: sha-256`, redirect to a CDN allowed, hash verified **after** redirect |
| Verification | the `.vpkg` hash must equal the lock hash; registry index signature (Ed25519, `registries.<name>.key`) must verify (`ERR_CLI_REGISTRY_SIGNATURE_MISMATCH` otherwise, exit `8`); archive rejection (`ERR_CLI_ARCHIVE_REJECTED`) for traversal or size violations |
| Build step | a fetched `.vpkg` contains sources; without a compiler the runtime can only use it if the registry also serves the prebuilt `.vlib` for the runtime's `ISA_REV`/`STD_BUILD_ID` (a *binary index*, **PENDING CONVENTION R6-VRE-12**); otherwise `ERR_MOD_001` with a note |
| Atomic publish | verified entry is renamed into place with a durability fence (the SYNC-GATE of the fetch pipeline) |
| Credentials | `VETRA_REGISTRY_TOKEN`; never logged, never in `pkg.lock` |
| Concurrency | async downloads up to `2 * jobs` connections; cache lookups are lock-free reads |
| Failure | `ERR_CLI_REGISTRY_UNREACHABLE` / `ERR_CLI_OFFLINE_CACHE_MISS`, exit `8` |

---

# 9. Lazy, Deferred and Dynamic Ingestion at Run Time

The import system defines `$lazy` and `$dynamic` ([`../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md) Sections 4.1, 4.2, 4.5). The VRE realizes them as follows.

| Form | Compile-time effect | VRE run-time behavior |
| :--- | :--- | :--- |
| eager `$import` | symbols bound; dependency named in `META` | the module is loaded, verified and linked **before** the importing module is initialized (module initialization order is the dependency DAG order, cycles forbidden at build time) |
| `$lazy` import | a lazy JIT trampoline is generated (linking phase 4) | the module is **resolved on first call of an imported symbol**: the trampoline calls the VRE resolver, verifies and links the module, patches the call site (quickening), and re-dispatches. Resolution failure at that moment is a trap with `ERR_MOD_001` at the call site (not at start-up) |
| `$dynamic` import | name computed at run time | requires `modules.allow_dynamic`; the name is resolved by the same order as Section 2.2 **minus** rank 2's right to supply non-std names; an ABI check (`$dynamic` reference of the import document) compares exported signatures with the caller's expectation; mismatch is the ABI error of that document |
| `$if` platform-gated import | the branch is chosen at build time per `@cfg` | already resolved; the run-time never re-evaluates `@cfg` |

The loading modes of the *shipped* library (eager / lazy / native) are a property of the std libraries independent of the program's own `$lazy` use: a program that imports `$std::crypto` eagerly still sees the *native* part loaded at first bound call (shipped-library file Section 3).

```vetra
$import: { $std::io };

# A plugin loaded by name at run time; allowed only when modules.allow_dynamic is true and the
# plugin lives in a rank-4 root (never in $std, never a locked name).
$fn:"load_plugin"(name: string) -> Result[bool, string] {
    $var: handle = $dynamic::load(name);
    $match handle {
        Result::Ok(h)  => { $std::io::println("plugin loaded: " + name); $ret Result::Ok(true); }
        Result::Err(e) => { $ret Result::Err("plugin refused: " + name); }
    }
}
```

---

# 10. Foreign (`$lang`) Modules

`$lang:$properties` with `$translate: true` imports a module from another language ([`../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md) Section 3). In the VRE:

| Aspect | Rule |
| :--- | :--- |
| Who builds | the translational engine at build time produces a native bridge library; the VRE never compiles foreign source (the sealed-input materializer lowers only VBF) |
| Where | `$VETRA_CACHE_DIR/.cache/$translate/<hash>/` (the persistent compilation cache of import document Section 3.4) or inside the application bundle |
| Policy | needs `allow_foreign` in the effective sandbox and `modules.allow_foreign`; the default policy denies it (`ERR_INTERP_FOREIGN_SNIPPET` when a snippet is compiled in an embedded session) |
| Capability class | a foreign call crosses the native bridge with the `ffi` capability |
| Platform | the bridge library must exist for the host triple (`lib/native/<triple>/` or the bundle) |
| Loader | same signature rule as shipped native libraries when `natives.require_signed` is true |

---

# 11. Module Lifecycle in the Runtime

The compile-time module lifecycle state machine ([`../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md) Section 8) has a run-time shadow; the VM instance states of the VVM ([`../vvm/1-architecture-and-goals.md`](../vvm/1-architecture-and-goals.md) Section 6.1) apply per *image*, and the VRE adds per-*module* resolution states:

| State | Entered by | Left by | Notes |
| :--- | :--- | :--- | :--- |
| `unresolved` | a dependency name seen in `META` or a lazy trampoline | search | no bytes read |
| `located` | a root produced candidate bytes | verifier start | file name, root, digest recorded |
| `verified` | the 13 ordered checks passed (or the verified cache hit) | link | cached by content hash |
| `linked` | functions, constants, globals, natives bound | initialization | native allow-list applied |
| `initialized` | the module's initializer ran, exactly once | none | module init order follows the DAG |
| `failed` | any step failed | none | the failure is cached for the process so a retry costs nothing and gives the same answer |

```mermaid
stateDiagram-v2
    [*] --> unresolved
    unresolved --> located: search ranks 1-6
    located --> verified: verifier
    verified --> linked: linker
    linked --> initialized: initializer
    unresolved --> failed: ERR_MOD_001
    located --> failed: verifier reject
    linked --> failed: native descriptor disagrees
    initialized --> [*]
```

Modules are **never unloaded** within a process (no class-unloading analogue): the arena model and the replay/determinism contracts of the VVM make unloading unsound, and the module count of a program is bounded by the dependency DAG (the symbol budget notes of the implemented slice). A dynamically loaded plugin stays loaded until exit.

---

# 12. Failure Modes and Diagnostics

All failures reuse existing registry entries; none is invented.

| Situation | Entry | Exit (image mode) | Message content |
| :--- | :--- | :-: | :--- |
| name not found in any root | `ERR_MOD_001` | `67` | module name, ranks searched, list of roots, "did you mean" suggestion from the lock |
| hash differs from lock / image table | `ERR_MOD_001` | `67` | both hashes, root of the found copy |
| a `$dependencies` entry named `std-*` | `ERR_PKG_003` | build time | rejected at build; at run time the same name in a lock is invalid and refused |
| export conflict between two modules | `ERR_MOD_501` (build time) | | not re-evaluated at run time |
| lazy resolution failure | `ERR_MOD_001` | trap at the call site, status `1` | caller function, pc |
| offline and fetch needed | `ERR_CLI_OFFLINE_CACHE_MISS` | `8` | package name, lock hash |
| registry signature invalid | `ERR_CLI_REGISTRY_SIGNATURE_MISMATCH` | `8` | |
| archive rejected | `ERR_CLI_ARCHIVE_REJECTED` | `8` | |
| image newer than runtime | verifier `header`/`profile` checks | `65` | `isa_rev` or profile bit named |
| native descriptor disagrees | loader rejection (image Section 6.3 text) | `67` | service id, expected and found |
| capability not granted for a native in a module | `ERR_INTERP_SANDBOX_VIOLATION` | trap `1` | capability name |

`vre run --log vre::resolver=debug` prints every search step; `vre list-modules --family F --json` lists what each root can provide; `vre check-policy` shows the native services each loaded module needs.

---

# 13. Caching

| Cache | Key | Content | Invalidation |
| :--- | :--- | :--- | :--- |
| verified-module cache | `content_sha256` | "passed verification under verifier version V" marker plus link descriptors | verifier version change, `isa_rev` change; never mtime-based |
| root scan cache | root path + directory table digest | name -> member offsets of a `.vlib` | `.vlib` digest change |
| boot image | member digests + engine ISA revision | pre-linked eager set | any member change (falls back, never wrong) |
| resolution result (per process) | module name | `located`/`failed` record | process lifetime |
| profile hints | image hash | `ICHINTS`/`OSRMAP` | LRU, `cache.max_size` |

Cache directories are under `state.cache_dir`; a read-only tree (`state.read_only_tree`) with no writable cache simply runs without caches (the boot image still helps because it is part of the tree).

---

# 14. Worked Examples

## 14.1 Resolve a std name

```text
import $std::fs::nvme            -> std root: lib/std/core/fs.vlib, member nvme   [layer std, loading eager]
import $std:$file:json           -> std root: lib/std/file/file-json-jsonl.vlib   [loading lazy]
import $std::re                  -> alias of $std::regex -> lib/std/core/regex.vlib [loading lazy]
```

## 14.2 Resolve a locked dependency and reject a substitute

```text
lock:  crypto-core 2.1.3  sha256:aa11...
roots: 3 lock:/var/cache/vetra/packages   has crypto-core/2.1.3  sha256:aa11...   -> accepted
       4 path:/srv/app/libs               has crypto-core.vlib   sha256:bb22...   -> ignored (name is in the lock), warning
```

## 14.3 A pure-Vetra resolver sketch (ranks 2, 3, 4)

```vetra
$import: { $std::fs };

$enum: Rank : u8 { Container = 1, Std = 2, Locked = 3, Path = 4, Fetched = 5, Foreign = 6 }

$struct: Found {
    $var: rank: Rank;
    $var: root: string;
    $var: digest: string;
}

$fn:"resolve"(name: string, std_root: string, locked_roots: $list[string], path_roots: $list[string], locked_names: $list[string]) -> Result[Found, string] {
    $if (name.starts_with("$std")) {
        # terminal: a std name is searched in the std root only
        $ret probe(Rank::Std, std_root, name);
    }
    $if (locked_names.contains(name)) {
        $for (r in locked_roots) {
            $var: hit = probe(Rank::Locked, r, name);
            $if (hit.is_ok()) { $ret hit; }
        }
        $ret Result::Err("module not found in locked roots");
    }
    $for (r in path_roots) {
        $var: hit = probe(Rank::Path, r, name);
        $if (hit.is_ok()) { $ret hit; }
    }
    $ret Result::Err("module not found");
}
```

---

# 15. Java Comparison

| Concern | Java | VRE |
| :--- | :--- | :--- |
| platform classes | boot class loader, `java.base` in the runtime image, cannot be replaced from the class path | `$std` root, never shadowed (Section 4) |
| application classes | app class loader, `-cp`/`--module-path` | ranks 3 and 4 |
| extension mechanism | removed (ext dirs) | none; plugins use rank 4 `$dynamic` |
| version choice | none at run time (class path order); modules require exact graph | lock hash equality; no run-time selection |
| split packages / duplicates | allowed on class path, forbidden in modules | duplicate names across roots resolved by rank; a locked name cannot come from rank 4 |
| lazy loading | classes load at first use | `$lazy` modules at first use; eager by default (initialization order is deterministic) |
| unloading | class loader GC | never unloaded |
| service discovery | `ServiceLoader` over `META-INF/services` | `$dynamic` over rank 4 roots with ABI check |
| dependency verification | none by default | hash per module, signature when policy requires |

---

# 16. Pending Conventions

| Id | Topic | Proposal |
| :-- | :--- | :--- |
| R6-VRE-12 | run-time module search details | `^` prepend marker; `$min_vetra` as minimum runtime; module path length limit; `vre verify --relink`; a binary index for prebuilt `.vlib` fetching; side-by-side selection key |
| R6-VRE-03 | `.vlib` format | see the layout file |
| R6-VVM-04 | container of containers, dependency table layout, `requires.runtime` | recorded by the VVM set; this file assumes `META` dependency entries carry name and expected `content_sha256` |

---

# 17. Cross-Links

[`1-runtime-contents-and-installed-layout.md`](1-runtime-contents-and-installed-layout.md) · [`2-launcher-command-line-and-environment.md`](2-launcher-command-line-and-environment.md) · [`5-runtime-configuration-system.md`](5-runtime-configuration-system.md) · [`4-standard-library-as-shipped.md`](4-standard-library-as-shipped.md) · [`6-memory-limits-security-policy-and-diagnostics.md`](6-memory-limits-security-policy-and-diagnostics.md) · [`7-installation-upgrade-and-distribution.md`](7-installation-upgrade-and-distribution.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) · [`../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md) · [`../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) · [`../conventions/strings-and-encoding.md`](../../conventions/strings-and-encoding.md)
