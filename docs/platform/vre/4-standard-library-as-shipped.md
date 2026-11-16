# VRE STANDARD LIBRARY AS SHIPPED: EVERY `docs/std` FAMILY AND MODULE, LOADING MODE, DEPENDENCIES AND PLATFORM NEEDS

- **NOTE**: The standard library is specified, module by module, in `docs/std` (13 family folders, **135 module specifications**). This file is the **shipping view** of those specifications: for each module, what the VRE installs, in which form, how it is loaded, what it needs from the host and from other modules. It never restates module APIs; the module documents own them.
- **NOTE**: The classification columns (layer, loading mode, capabilities, runtime dependencies) are **derived from each module's specification** (its title, its `$std::` imports and its stated host needs) and are the *proposed shipping convention*: **PENDING CONVENTION (R6-VRE-11)** for the layer names (`core`/`alloc`/`std`, which the modules document already proposes as `R2-A3-23`) and for the loading-mode assignments. A conformance check compares this table with `runtime.yml` ([`9-conformance-testing-and-jre-comparison.md`](9-conformance-testing-and-jre-comparison.md)).
- Status of the artifacts: the standard-library bodies are **DESIGN** for the bytecode form (the implemented compiler reaches the integer profile only; see [`../vvm/1-architecture-and-goals.md`](../vvm/1-architecture-and-goals.md) Section 9). The *table of what ships* is normative for the distribution regardless of how far the compiler has come.
- Related: [`1-runtime-contents-and-installed-layout.md`](1-runtime-contents-and-installed-layout.md) (where files go), [`3-module-discovery-resolution-and-versioning.md`](3-module-discovery-resolution-and-versioning.md) (how names are found), [`8-slim-profiles-containers-and-embedding.md`](8-slim-profiles-containers-and-embedding.md) (subsets).

---

## Table of Contents

1. [How to Read the Table](#1-how-to-read-the-table)
2. [Shipping Forms and Loading Modes](#2-shipping-forms-and-loading-modes)
3. [The Eager Set and the Boot Image](#3-the-eager-set-and-the-boot-image)
4. [Complete Table of the 135 Shipped Modules](#4-complete-table-of-the-135-shipped-modules)
5. [Family Summary](#5-family-summary)
6. [Per-Family Notes](#6-per-family-notes)
7. [Capability Legend and Platform Availability](#7-capability-legend-and-platform-availability)
8. [Dependency Rules and the Layer Graph](#8-dependency-rules-and-the-layer-graph)
9. [Name Forms, Aliases and the `$std:$file` Kinds](#9-name-forms-aliases-and-the-stdfile-kinds)
10. [Non-Standard Libraries (`lib-*`)](#10-non-standard-libraries-lib-)
11. [Stability, Edition and Unstable Items](#11-stability-edition-and-unstable-items)
12. [Verification of the Table](#12-verification-of-the-table)
13. [Pending Conventions](#13-pending-conventions)
14. [Cross-Links](#14-cross-links)

---

# 1. How to Read the Table

| Column | Meaning |
| :--- | :--- |
| # | row number, 1 to 135 |
| family | the `docs/std/<family>` folder, which is also the directory `lib/std/<family>/` of an installed runtime |
| module | the specification stem, linked to the module document; the shipped archive is `<stem without std- prefix>.vlib` |
| namespace | the `$std::...` namespace(s) the specification defines (spelled as in the document title) |
| layer | `core` (no heap, no OS), `alloc` (needs a `$vmem` allocator), `std` (hosted: OS services or the Vetra runtime), as proposed in the modules document Section 4.4 |
| ships as | `.vlib` = bytecode archive only; `.vlib + native` = bytecode wrapper plus a native binding library in `lib/native/<host-triple>/` |
| loading | `eager`, `lazy` or `native` (Section 2) |
| capabilities | host capabilities the module needs when it runs (legend in Section 7) |
| runtime dependencies | other shipped modules it imports at run time (spec stems without the `std-` prefix); transitive closure is computed by `vre list-modules --deps` |

---

# 2. Shipping Forms and Loading Modes

## 2.1 Shipping Forms

| Form | Content | Used for |
| :--- | :--- | :--- |
| `.vlib` (bytecode) | one archive of `.vmar` modules, export table, manifest (`R6-VRE-03`) | every module (135 of 135) |
| native binding | a shared library implementing `CALL_NATIVE` services declared by the module's native constants | the 26 modules marked `native`: the hot numeric kernels, cryptographic primitives, compression, device and network accelerators, graphics |
| data files | `share/certs`, `share/locale`, `share/tz` | `$std::ssl` family, `$std::strings::locale`, `$std::time::datetime` |

Source and documentation are **not** shipped in the VRE (VDK only).

## 2.2 Loading Modes

| Mode | Count | Meaning | Load trigger | Analogue |
| :--- | :-: | :--- | :--- | :--- |
| **eager** | 26 | part of the boot set; pre-verified and pre-linked in `lib/boot/boot.vimg`; mapped read-only at VM creation before the image's entry runs | every program, always | classes in the CDS archive |
| **lazy** | 77 | resolved on first use through a `$lazy`-style trampoline: located, verified (or verified-cache hit), linked, patched, call re-dispatched | first imported symbol use (or first static initializer) | classes loaded on demand |
| **native** | 26 | the bytecode wrapper loads lazily like any other; in addition a native library is **bound at the first `CALL_NATIVE` to one of its services**; the descriptor and capability class are checked against the host table and policy first | first bound native call | `System.loadLibrary` on first use |

Rules:

1. A module's mode is a *default*. The operator may override with `loading.force` (configuration file, Section 7), except that a module with a native part and no bytecode fallback cannot be forced to avoid its native library, and an eager module may be demoted to lazy only if the boot image is rebuilt (`vre verify --rebuild-boot`).
2. A program's own `$import` kind (eager import versus `$lazy` import) decides *when the program asks*; the mode decides *what resolving costs*. An eager import of a lazy module resolves the module before the importer initializes; a `$lazy` import of an eager module is free (already mapped).
3. Loading is **idempotent and process-wide**: a module is verified, linked and initialized once per VM instance group sharing a verified cache; separate VM instances in one process share verified, immutable code but never mutable state (VVM Section 3.3).
4. A module that fails to load fails **for every importer** with the same diagnostic (the failed state is cached; module file Section 11).

---

# 3. The Eager Set and the Boot Image

## 3.1 Eager Modules

The 26 eager modules are those a typical program touches at start-up or in its first calls, or that other eager modules need: the error model, synchronization, time, I/O, strings, containers, memory operations, interrupts, process, numerics.

`collections-abc`, `collections`, `concepts-and-traits`, `concurrency`, `encoding`, `errors-and-exceptions`, `exceptions`, `fs`, `functional-dataclasses`, `future-typing-annotations`, `generics-and-templates`, `hash`, `io`, `iterators-and-algorithms`, `mem`, `memory-ops-and-casting`, `memory-resources`, `routines`, `stl-containers`, `strings-and-format`, `sync`, `time`, `utilities`, `numerics`, `interrupts`, `process`


## 3.2 Boot Image Rules

| Rule | Detail |
| :--- | :--- |
| Closure | the boot image contains the eager set **and** every module they import at run time; a lazy module imported by an eager one is promoted into the closure at image-build time and reported by `vre verify` (so that "eager" never means "eager plus a surprise lazy load") |
| Layer | the eager set is the `core` and `alloc` base plus the hosted modules a CLI program needs; a freestanding runtime (profile `embedded`, see the slim-profile file) boots from the `core` layer only |
| Size budget | the boot image of the `full` profile is a small fraction of the shipped library; its measured size is a conformance report item, not a promised constant |
| Rebuild | `vre verify --rebuild-boot` regenerates it from the installed `.vlib` files; the installer does so at install time |
| Fallback | stale or absent boot image: per-module loading of the same set (slower start, identical behavior) |

## 3.3 Start-up Cost Model

| Phase | Cost driver | Mitigation |
| :--- | :--- | :--- |
| map boot image | one read-only mapping, one digest check | none needed |
| verify the program's own image | `O(image size)`, 13 ordered checks | verified cache by `content_sha256` |
| first use of a lazy module | locate + verify + link + initialize | verified cache; `engine.profile_hints` seeds Tier policy |
| first native call | `dlopen`/`LoadLibrary` + descriptor check | `natives.yml` allow-list restricts what is even considered |

---

# 4. Complete Table of the 135 Shipped Modules

All rows below correspond one-to-one to the files returned by listing `docs/std` recursively (135 `std-*-library.md` files).

| # | family | module | namespace | layer | ships as | loading | capabilities | runtime dependencies |
| :-: | :--- | :--- | :--- | :-: | :--- | :-: | :--- | :--- |
| 1 | `backend` | [`std-backend`](../../std/backend/std-backend-library.md) | `$std::backend` | std | `.vlib` | lazy | net, fs, proc, thr, rng | backend-api, backend-orm-auth, backend-workers, crypto, http-client, db |
| 2 | `backend` | [`std-backend-api`](../../std/backend/std-backend-api-library.md) | `$std::backend::api` | std | `.vlib` | lazy | net, thr | backend, net, encoding, serialization-and-marshal |
| 3 | `backend` | [`std-backend-desktop`](../../std/backend/std-backend-desktop-library.md) | `$std::backend::desktop` | std | `.vlib` | lazy | proc, fs, gpu, tty | process, fs, disp, devtools-gui |
| 4 | `backend` | [`std-backend-fullstack`](../../std/backend/std-backend-fullstack-library.md) | `$std::backend::fullstack` | std | `.vlib` | lazy | net, fs, thr | backend, sync, process, devtools-webui |
| 5 | `backend` | [`std-backend-orm-auth`](../../std/backend/std-backend-orm-auth-library.md) | `$std::backend::orm, auth, admin` | std | `.vlib` | lazy | net, fs, rng | db-sqlalchemy, crypto, backend |
| 6 | `backend` | [`std-backend-workers`](../../std/backend/std-backend-workers-library.md) | `$std::backend::workers` | std | `.vlib` | lazy | net, thr, clock, rng | concurrency, time, backend |
| 7 | `core` | [`std-algo`](../../std/core/std-algo-library.md) | `$std::algo` | alloc | `.vlib` | lazy | none | collections, numerics |
| 8 | `core` | [`std-clib`](../../std/core/std-clib-library.md) | `$std::clib` | std | `.vlib` | lazy | ffi, fs, clock | strings-and-format, time, process |
| 9 | `core` | [`std-collections-abc`](../../std/core/std-collections-abc-library.md) | `$std::collections::abc` | alloc | `.vlib` | eager | none | collections, sync |
| 10 | `core` | [`std-collections`](../../std/core/std-collections-library.md) | `$std::collections` | alloc | `.vlib` | eager | none | collections-abc, stl-containers |
| 11 | `core` | [`std-compress`](../../std/core/std-compress-library.md) | `$std::compress` | std | `.vlib` + native | native | fs | io, streams |
| 12 | `core` | [`std-concepts-and-traits`](../../std/core/std-concepts-and-traits-library.md) | `$std::traits, $std::concepts` | core | `.vlib` | eager | none | generics-and-templates |
| 13 | `core` | [`std-concurrency`](../../std/core/std-concurrency-library.md) | `$std::concurrency` | std | `.vlib` | eager | thr, clock | sync, routines |
| 14 | `core` | [`std-debug`](../../std/core/std-debug-library.md) | `$std::debug` | std | `.vlib` | lazy | tty, fs, clock | hooks, errors-and-exceptions, io, profiler |
| 15 | `core` | [`std-decorators`](../../std/core/std-decorators-library.md) | `$std::decorators` | alloc | `.vlib` | lazy | none | hooks, routines |
| 16 | `core` | [`std-encoding`](../../std/core/std-encoding-library.md) | `$std::encoding` | alloc | `.vlib` | eager | none | hash, strings-and-format |
| 17 | `core` | [`std-errors-and-exceptions`](../../std/core/std-errors-and-exceptions-library.md) | `$std::errors` | core | `.vlib` | eager | none | interrupts |
| 18 | `core` | [`std-exceptions`](../../std/core/std-exceptions-library.md) | `$std::except` | alloc | `.vlib` | eager | none | errors-and-exceptions, interrupts |
| 19 | `core` | [`std-flowchart`](../../std/core/std-flowchart-library.md) | `$std::flowchart` | alloc | `.vlib` | lazy | thr | hooks, ml, dl |
| 20 | `core` | [`std-fs`](../../std/core/std-fs-library.md) | `$std::fs` | std | `.vlib` | eager | fs, dev | io, errors-and-exceptions |
| 21 | `core` | [`std-functional-dataclasses`](../../std/core/std-functional-dataclasses-library.md) | `$std::dataclasses, enum, functools, itertools, contextlib` | alloc | `.vlib` | eager | none | iterators-and-algorithms |
| 22 | `core` | [`std-future-typing-annotations`](../../std/core/std-future-typing-annotations-library.md) | `$std::future, annotations, typing, types` | core | `.vlib` | eager | none | concepts-and-traits |
| 23 | `core` | [`std-generics-and-templates`](../../std/core/std-generics-and-templates-library.md) | `$std::generics` | core | `.vlib` | eager | none | concepts-and-traits |
| 24 | `core` | [`std-hash`](../../std/core/std-hash-library.md) | `$std::hash` | alloc | `.vlib` | eager | none | crypto-hash-kdf |
| 25 | `core` | [`std-hooks`](../../std/core/std-hooks-library.md) | `$std::hooks` | alloc | `.vlib` | lazy | none | routines |
| 26 | `core` | [`std-io`](../../std/core/std-io-library.md) | `$std::io` | std | `.vlib` | eager | fs, tty, thr | errors-and-exceptions, sync |
| 27 | `core` | [`std-iterators-and-algorithms`](../../std/core/std-iterators-and-algorithms-library.md) | `$std::iter, $std::algorithms` | core | `.vlib` | eager | none | concepts-and-traits |
| 28 | `core` | [`std-lint-and-analysis`](../../std/core/std-lint-and-analysis-library.md) | `$std::lint, $std::analysis` | std | `.vlib` | lazy | fs | errors-and-exceptions, regex, io, fs |
| 29 | `core` | [`std-mem`](../../std/core/std-mem-library.md) | `$std::mem` | alloc | `.vlib` | eager | dev | memory-ops-and-casting |
| 30 | `core` | [`std-memory-ops-and-casting`](../../std/core/std-memory-ops-and-casting-library.md) | `$std::memops` | core | `.vlib` | eager | none | mem |
| 31 | `core` | [`std-memory-resources`](../../std/core/std-memory-resources-library.md) | `$std::memory` | alloc | `.vlib` | eager | none | mem, sync |
| 32 | `core` | [`std-profiler`](../../std/core/std-profiler-library.md) | `$std::profiler` | std | `.vlib` | lazy | clock | hooks, mem, time |
| 33 | `core` | [`std-profiling-and-inspection`](../../std/core/std-profiling-and-inspection-library.md) | `$std::profiler::inspect` | std | `.vlib` | lazy | clock, fs, proc, dev | profiler, hooks, mem, time |
| 34 | `core` | [`std-regex`](../../std/core/std-regex-library.md) | `$std::regex, $std::re` | alloc | `.vlib` | lazy | none | strings-and-format |
| 35 | `core` | [`std-routines`](../../std/core/std-routines-library.md) | `$std::routines` | std | `.vlib` | eager | thr, clock | time, sync |
| 36 | `core` | [`std-serialization-and-marshal`](../../std/core/std-serialization-and-marshal-library.md) | `$std::serialize, $std::marshal` | alloc | `.vlib` | lazy | none | encoding, memory-ops-and-casting |
| 37 | `core` | [`std-stl-containers`](../../std/core/std-stl-containers-library.md) | `$std::stl` | alloc | `.vlib` | eager | none | memory-resources |
| 38 | `core` | [`std-streams`](../../std/core/std-streams-library.md) | `$std::streams` | std | `.vlib` | lazy | fs, tty | io |
| 39 | `core` | [`std-strings-and-format`](../../std/core/std-strings-and-format-library.md) | `$std::strings, $std::format` | alloc | `.vlib` | eager | none | memory-resources |
| 40 | `core` | [`std-sync`](../../std/core/std-sync-library.md) | `$std::sync` | core | `.vlib` | eager | thr | time |
| 41 | `core` | [`std-syntax-highlighting`](../../std/core/std-syntax-highlighting-library.md) | `$std::highlight` | std | `.vlib` | lazy | tty, fs | lint-and-analysis, regex, strings-and-format |
| 42 | `core` | [`std-testing`](../../std/core/std-testing-library.md) | `$std::testing` | std | `.vlib` | lazy | clock, fs, thr | errors-and-exceptions, hooks, io, fs, time, routines |
| 43 | `core` | [`std-time`](../../std/core/std-time-library.md) | `$std::time` | core | `.vlib` | eager | clock | none |
| 44 | `core` | [`std-utilities`](../../std/core/std-utilities-library.md) | `$std::util` | alloc | `.vlib` | eager | clock | time, errors-and-exceptions |
| 45 | `crypto` | [`std-crypto-dh-ecc`](../../std/crypto/std-crypto-dh-ecc-library.md) | `$std::crypto::dh, ecc` | alloc | `.vlib` + native | native | rng | crypto-math-rng, crypto-hash-kdf |
| 46 | `crypto` | [`std-crypto-hash-kdf`](../../std/crypto/std-crypto-hash-kdf-library.md) | `$std::crypto::hash, mac, kdf` | alloc | `.vlib` + native | native | none | hash |
| 47 | `crypto` | [`std-crypto`](../../std/crypto/std-crypto-library.md) | `$std::crypto` | alloc | `.vlib` + native | native | rng, dev | crypto-hash-kdf, crypto-symmetric, crypto-dh-ecc |
| 48 | `crypto` | [`std-crypto-math-rng`](../../std/crypto/std-crypto-math-rng-library.md) | `$std::crypto::math, rng` | alloc | `.vlib` + native | native | rng | numerics |
| 49 | `crypto` | [`std-crypto-pq-protocols`](../../std/crypto/std-crypto-pq-protocols-library.md) | `$std::crypto::pq, pki, protocols` | alloc | `.vlib` + native | native | rng, net | crypto-dh-ecc, crypto-x509-pki |
| 50 | `crypto` | [`std-crypto-symmetric`](../../std/crypto/std-crypto-symmetric-library.md) | `$std::crypto::cipher` | alloc | `.vlib` + native | native | rng | crypto-hash-kdf |
| 51 | `crypto` | [`std-crypto-x509-pki`](../../std/crypto/std-crypto-x509-pki-library.md) | `$std::crypto::x509, serialization` | std | `.vlib` | lazy | fs, net, clock | crypto-dh-ecc, crypto-hash-kdf |
| 52 | `crypto` | [`std-crypto-zk-mpc-fhe`](../../std/crypto/std-crypto-zk-mpc-fhe-library.md) | `$std::crypto::zk, mpc, fhe` | alloc | `.vlib` + native | native | rng, thr | crypto-math-rng, crypto-hash-kdf |
| 53 | `crypto` | [`std-ssl-tls`](../../std/crypto/std-ssl-tls-library.md) | `$std::ssl, $std::net::tls, $std::openssl, $std::certifi` | std | `.vlib` + native | native | net, fs, rng, clock | net, crypto-x509-pki |
| 54 | `db` | [`std-dataframe`](../../std/db/std-dataframe-library.md) | `$std::dataframe` | std | `.vlib` | lazy | fs, thr | linalg-vectors-matrices, regex |
| 55 | `db` | [`std-db`](../../std/db/std-db-library.md) | `$std::db` | std | `.vlib` | lazy | net, fs | time, net, ssl-tls |
| 56 | `db` | [`std-db-nosql`](../../std/db/std-db-nosql-library.md) | `$std::nosql` | std | `.vlib` | lazy | net | db, net |
| 57 | `db` | [`std-db-orm`](../../std/db/std-db-orm-library.md) | `$std::orm` | std | `.vlib` | lazy | net, fs | db |
| 58 | `db` | [`std-db-sqlalchemy`](../../std/db/std-db-sqlalchemy-library.md) | `$std::sqlalchemy` | std | `.vlib` | lazy | net, fs | db |
| 59 | `devtools` | [`std-devtools-cli`](../../std/devtools/std-devtools-cli-library.md) | `$std::devtools::cli` | std | `.vlib` | lazy | tty, env, proc | io |
| 60 | `devtools` | [`std-devtools-firmware`](../../std/devtools/std-devtools-firmware-library.md) | `$std::devtools::firmware` | std | `.vlib` | lazy | dev, fs | firmware, crypto-pq-protocols |
| 61 | `devtools` | [`std-devtools-gui`](../../std/devtools/std-devtools-gui-library.md) | `$std::devtools::gui` | std | `.vlib` | lazy | gpu, tty | disp, graphics, backend-desktop |
| 62 | `devtools` | [`std-devtools`](../../std/devtools/std-devtools-library.md) | `$std::devtools` | std | `.vlib` | lazy | tty, fs | devtools-cli |
| 63 | `devtools` | [`std-devtools-sysdev`](../../std/devtools/std-devtools-sysdev-library.md) | `$std::devtools::sysdev` | std | `.vlib` | lazy | dev, proc | daemon, profiler |
| 64 | `devtools` | [`std-devtools-tui`](../../std/devtools/std-devtools-tui-library.md) | `$std::devtools::tui` | std | `.vlib` | lazy | tty, net | io, time |
| 65 | `devtools` | [`std-devtools-webui`](../../std/devtools/std-devtools-webui-library.md) | `$std::devtools::webui` | std | `.vlib` | lazy | net, fs | fs, http-client |
| 66 | `file` | [`std-file-archive-bundle`](../../std/file/std-file-archive-bundle-library.md) | `$std:$file:archive` | std | `.vlib` | lazy | fs | fs, compress |
| 67 | `file` | [`std-file-csv-tsv`](../../std/file/std-file-csv-tsv-library.md) | `$std:$file:csv` | std | `.vlib` | lazy | fs | fs, encoding |
| 68 | `file` | [`std-file-excel`](../../std/file/std-file-excel-library.md) | `$std:$file:excel` | std | `.vlib` | lazy | fs | dataframe |
| 69 | `file` | [`std-file-external-store-formats`](../../std/file/std-file-external-store-formats-library.md) | `$std:$file:stores` | std | `.vlib` | lazy | fs, net | serialization-and-marshal |
| 70 | `file` | [`std-file-json-jsonl`](../../std/file/std-file-json-jsonl-library.md) | `$std:$file:json` | std | `.vlib` | lazy | fs | serialization-and-marshal |
| 71 | `file` | [`std-file-media-formats`](../../std/file/std-file-media-formats-library.md) | `$std:$file:media` | std | `.vlib` + native | native | fs | graphics |
| 72 | `file` | [`std-file-parquet-arrow`](../../std/file/std-file-parquet-arrow-library.md) | `$std:$file:columnar` | std | `.vlib` | lazy | fs | dataframe, compress |
| 73 | `file` | [`std-file-pdf-docx`](../../std/file/std-file-pdf-docx-library.md) | `$std:$file:office` | std | `.vlib` | lazy | fs | fs |
| 74 | `file` | [`std-file-sqlite-hdf5-binary`](../../std/file/std-file-sqlite-hdf5-binary-library.md) | `$std:$file:binaryfmt` | std | `.vlib` + native | native | fs | serialization-and-marshal |
| 75 | `file` | [`std-file-text-markdown`](../../std/file/std-file-text-markdown-library.md) | `$std:$file:textdoc` | std | `.vlib` | lazy | fs | fs |
| 76 | `file` | [`std-file-xml-html`](../../std/file/std-file-xml-html-library.md) | `$std:$file:markup` | std | `.vlib` | lazy | fs | fs |
| 77 | `file` | [`std-file-yaml-toml-ini`](../../std/file/std-file-yaml-toml-ini-library.md) | `$std:$file:config` | std | `.vlib` | lazy | fs, env | fs |
| 78 | `graphics-flow` | [`std-disp`](../../std/graphics-flow/std-disp-library.md) | `$std::disp` | std | `.vlib` + native | native | gpu, tty, dev | graphics |
| 79 | `graphics-flow` | [`std-graphics`](../../std/graphics-flow/std-graphics-library.md) | `$std::graphics` | std | `.vlib` + native | native | gpu | disp |
| 80 | `graphs` | [`std-graphs-algorithms`](../../std/graphs/std-graphs-algorithms-library.md) | `$std::graph::algo, gen` | alloc | `.vlib` | lazy | none | graph-tree |
| 81 | `graphs` | [`std-graph-tree`](../../std/graphs/std-graph-tree-library.md) | `$std::graph` | alloc | `.vlib` | lazy | fs | trees-containers |
| 82 | `graphs` | [`std-trees-containers`](../../std/graphs/std-trees-containers-library.md) | `$std::tree` | alloc | `.vlib` | lazy | none | collections |
| 83 | `math` | [`std-advanced-math`](../../std/math/std-advanced-math-library.md) | `$std::advmath` | alloc | `.vlib` | lazy | none | math |
| 84 | `math` | [`std-advmath-calculus-limits`](../../std/math/std-advmath-calculus-limits-library.md) | `$std::advmath::limits, diff, integrate` | alloc | `.vlib` | lazy | none | advanced-math |
| 85 | `math` | [`std-advmath-combinatorics-prob`](../../std/math/std-advmath-combinatorics-prob-library.md) | `$std::advmath::combinatorics_prob` | alloc | `.vlib` | lazy | rng | advanced-math |
| 86 | `math` | [`std-advmath-diffeq`](../../std/math/std-advmath-diffeq-library.md) | `$std::advmath::diff_eq` | alloc | `.vlib` | lazy | none | advanced-math |
| 87 | `math` | [`std-advmath-geometry-fields`](../../std/math/std-advmath-geometry-fields-library.md) | `$std::advmath::geometry_measure, spatial, fields` | alloc | `.vlib` | lazy | none | advanced-math |
| 88 | `math` | [`std-advmath-roots-optimize`](../../std/math/std-advmath-roots-optimize-library.md) | `$std::advmath::roots, optimize` | alloc | `.vlib` | lazy | none | advanced-math |
| 89 | `math` | [`std-advmath-series-approx`](../../std/math/std-advmath-series-approx-library.md) | `$std::advmath::series_expansions, approx, special` | alloc | `.vlib` | lazy | none | advanced-math |
| 90 | `math` | [`std-control`](../../std/math/std-control-library.md) | `$std::control` | alloc | `.vlib` | lazy | none | transforms, signals |
| 91 | `math` | [`std-linalg-decompositions-solvers`](../../std/math/std-linalg-decompositions-solvers-library.md) | `$std::linalg::decompositions, systems` | alloc | `.vlib` + native | native | thr | matrix-tensor |
| 92 | `math` | [`std-linalg-polynomials`](../../std/math/std-linalg-polynomials-library.md) | `$std::linalg::poly` | alloc | `.vlib` | lazy | none | matrix-tensor |
| 93 | `math` | [`std-linalg-tensors`](../../std/math/std-linalg-tensors-library.md) | `$std::linalg::tensors` | alloc | `.vlib` + native | native | thr, gpu | matrix-tensor |
| 94 | `math` | [`std-linalg-vectors-matrices`](../../std/math/std-linalg-vectors-matrices-library.md) | `$std::linalg::vectors, matrices` | alloc | `.vlib` + native | native | thr | matrix-tensor, simd |
| 95 | `math` | [`std-math`](../../std/math/std-math-library.md) | `$std::math` | core | `.vlib` + native | native | none | numerics |
| 96 | `math` | [`std-matrix-tensor`](../../std/math/std-matrix-tensor-library.md) | `$std::linalg, $std::numpy, $std::torch` | alloc | `.vlib` + native | native | thr, gpu | simd, numerics |
| 97 | `math` | [`std-numerics`](../../std/math/std-numerics-library.md) | `$std::numerics` | core | `.vlib` | eager | rng | simd |
| 98 | `math` | [`std-signals`](../../std/math/std-signals-library.md) | `$std::signals` | alloc | `.vlib` | lazy | none | transforms |
| 99 | `math` | [`std-transforms`](../../std/math/std-transforms-library.md) | `$std::transforms` | alloc | `.vlib` + native | native | thr | numerics |
| 100 | `ml-dl` | [`std-dataloader-and-tensordata`](../../std/ml-dl/std-dataloader-and-tensordata-library.md) | `$std::data, $std::tensordata` | std | `.vlib` | lazy | fs, thr | matrix-tensor, io |
| 101 | `ml-dl` | [`std-dl-data-amp-distributions`](../../std/ml-dl/std-dl-data-amp-distributions-library.md) | `$std::dl::data, amp` | std | `.vlib` | lazy | fs, thr, gpu | dl, dataloader-and-tensordata |
| 102 | `ml-dl` | [`std-dl-distributed-compiler-deploy`](../../std/ml-dl/std-dl-distributed-compiler-deploy-library.md) | `$std::dl::distributed` | std | `.vlib` | lazy | net, gpu, thr | dl, hooks |
| 103 | `ml-dl` | [`std-dl-domains-vision-text-audio`](../../std/ml-dl/std-dl-domains-vision-text-audio-library.md) | `$std::dl::vision, audio, text` | std | `.vlib` | lazy | fs, gpu | dl, transforms |
| 104 | `ml-dl` | [`std-dl-layers-functional`](../../std/ml-dl/std-dl-layers-functional-library.md) | `$std::dl::nn, functional` | alloc | `.vlib` | lazy | gpu, thr | dl, linalg-tensors |
| 105 | `ml-dl` | [`std-dl`](../../std/ml-dl/std-dl-library.md) | `$std::dl, $std::tf, $std::keras` | std | `.vlib` | lazy | gpu, thr | ml, matrix-tensor |
| 106 | `ml-dl` | [`std-dl-optimizers-schedules`](../../std/ml-dl/std-dl-optimizers-schedules-library.md) | `$std::dl::optim, lr_scheduler` | alloc | `.vlib` | lazy | gpu | dl |
| 107 | `ml-dl` | [`std-ml-eval-pipelines-datasets`](../../std/ml-dl/std-ml-eval-pipelines-datasets-library.md) | `$std::ml::pipeline, model_selection, metrics` | std | `.vlib` | lazy | fs | ml |
| 108 | `ml-dl` | [`std-ml`](../../std/ml-dl/std-ml-library.md) | `$std::ml, $std::sklearn` | alloc | `.vlib` | lazy | thr | matrix-tensor, dataframe |
| 109 | `ml-dl` | [`std-ml-linear-svm-neighbors`](../../std/ml-dl/std-ml-linear-svm-neighbors-library.md) | `$std::ml::linear_model, svm, neighbors` | alloc | `.vlib` | lazy | thr | ml |
| 110 | `ml-dl` | [`std-ml-preprocessing-features`](../../std/ml-dl/std-ml-preprocessing-features-library.md) | `$std::ml::preprocessing, feature_extraction` | alloc | `.vlib` | lazy | none | ml, simd |
| 111 | `ml-dl` | [`std-ml-trees-ensembles`](../../std/ml-dl/std-ml-trees-ensembles-library.md) | `$std::ml::tree, ensemble` | alloc | `.vlib` | lazy | thr | ml |
| 112 | `ml-dl` | [`std-ml-unsupervised-manifold`](../../std/ml-dl/std-ml-unsupervised-manifold-library.md) | `$std::ml::cluster, manifold` | alloc | `.vlib` | lazy | thr | ml |
| 113 | `ml-dl` | [`std-model-format-and-serialization`](../../std/ml-dl/std-model-format-and-serialization-library.md) | `$std::model` | std | `.vlib` | lazy | fs | ml, serialization-and-marshal |
| 114 | `ml-dl` | [`std-quantization-compression`](../../std/ml-dl/std-quantization-compression-library.md) | `$std::quant` | std | `.vlib` | lazy | gpu, fs | dl |
| 115 | `net` | [`std-browser-scraping`](../../std/net/std-browser-scraping-library.md) | `$std::browser, $std::playwright, $std::selenium` | std | `.vlib` | lazy | net, proc, gpu | http-client, process |
| 116 | `net` | [`std-http-client`](../../std/net/std-http-client-library.md) | `$std::http, $std::requests, $std::httpx` | std | `.vlib` | lazy | net | net, ssl-tls |
| 117 | `net` | [`std-net-automation`](../../std/net/std-net-automation-library.md) | `$std::net::automation, $std::ssh` | std | `.vlib` | lazy | net | net, crypto |
| 118 | `net` | [`std-net`](../../std/net/std-net-library.md) | `$std::net` | std | `.vlib` + native | native | net, dev | io, ssl-tls |
| 119 | `science` | [`std-science-electrical-powersystems`](../../std/science/std-science-electrical-powersystems-library.md) | `$std::science::circuits, powersystems` | alloc | `.vlib` | lazy | none | science |
| 120 | `science` | [`std-science-electrodynamics`](../../std/science/std-science-electrodynamics-library.md) | `$std::science::electrodynamics` | alloc | `.vlib` | lazy | none | science |
| 121 | `science` | [`std-science`](../../std/science/std-science-library.md) | `$std::science` | alloc | `.vlib` | lazy | none | math, matrix-tensor |
| 122 | `science` | [`std-science-mechanics-kinematics`](../../std/science/std-science-mechanics-kinematics-library.md) | `$std::science::kinematics, mechanics` | alloc | `.vlib` | lazy | none | science |
| 123 | `science` | [`std-science-optics`](../../std/science/std-science-optics-library.md) | `$std::science::optics` | alloc | `.vlib` | lazy | none | science |
| 124 | `science` | [`std-science-quantum`](../../std/science/std-science-quantum-library.md) | `$std::science::quantum` | alloc | `.vlib` | lazy | none | science |
| 125 | `science` | [`std-science-thermodynamics`](../../std/science/std-science-thermodynamics-library.md) | `$std::science::thermodynamics, statmech` | alloc | `.vlib` | lazy | none | science |
| 126 | `systems` | [`std-bus`](../../std/systems/std-bus-library.md) | `$std::bus` | std | `.vlib` + native | native | dev | driver, signals |
| 127 | `systems` | [`std-daemon`](../../std/systems/std-daemon-library.md) | `$std::daemon` | std | `.vlib` | lazy | proc, dev, fs | process, io |
| 128 | `systems` | [`std-driver`](../../std/systems/std-driver-library.md) | `$std::driver` | std | `.vlib` + native | native | dev | mem, interrupts |
| 129 | `systems` | [`std-engine`](../../std/systems/std-engine-library.md) | `$std::engine` | std | `.vlib` + native | native | dev, thr | routines, interrupts |
| 130 | `systems` | [`std-firmware`](../../std/systems/std-firmware-library.md) | `$std::firmware` | std | `.vlib` + native | native | dev | driver |
| 131 | `systems` | [`std-interrupts`](../../std/systems/std-interrupts-library.md) | `$std::interrupts` | core | `.vlib` | eager | dev | errors-and-exceptions |
| 132 | `systems` | [`std-kernel`](../../std/systems/std-kernel-library.md) | `$std::kernel` | std | `.vlib` + native | native | dev | interrupts, mem |
| 133 | `systems` | [`std-process`](../../std/systems/std-process-library.md) | `$std::process` | std | `.vlib` | eager | proc, env, thr | io, errors-and-exceptions |
| 134 | `systems` | [`std-ring0-synchronizers`](../../std/systems/std-ring0-synchronizers-library.md) | `$std::systems::supervisor_sync` | core | `.vlib` | lazy | dev | sync, interrupts |
| 135 | `systems` | [`std-simd`](../../std/systems/std-simd-library.md) | `$std::simd` | core | `.vlib` + native | native | none | memory-ops-and-casting |

Counts: 135 modules; layers `core` 13, `alloc` 56, `std` 66; loading `eager` 26, `lazy` 83, `native` 26.

---

# 5. Family Summary

| family | modules | eager | lazy | native |
| :--- | :-: | :-: | :-: | :-: |
| `backend` | 6 | 0 | 6 | 0 |
| `core` | 38 | 23 | 14 | 1 |
| `crypto` | 9 | 0 | 1 | 8 |
| `db` | 5 | 0 | 5 | 0 |
| `devtools` | 7 | 0 | 7 | 0 |
| `file` | 12 | 0 | 10 | 2 |
| `graphics-flow` | 2 | 0 | 0 | 2 |
| `graphs` | 3 | 0 | 3 | 0 |
| `math` | 17 | 1 | 10 | 6 |
| `ml-dl` | 15 | 0 | 15 | 0 |
| `net` | 4 | 0 | 3 | 1 |
| `science` | 7 | 0 | 7 | 0 |
| `systems` | 10 | 2 | 2 | 6 |
| **total** | **135** | **26** | **83** | **26** |

| family | shipped directory | typical use | slim-profile role (see the slim-profile file) |
| :--- | :--- | :--- | :--- |
| `core` | `lib/std/core` | every program | base of every profile |
| `math` | `lib/std/math` | numeric programs | `numeric` add-on |
| `ml-dl` | `lib/std/ml-dl` | machine learning | `ml` add-on (pulls `math`, `db` dataframe) |
| `db` | `lib/std/db` | database access, dataframes | `data` add-on |
| `file` | `lib/std/file` | file formats | `data` add-on, per-kind selection |
| `crypto` | `lib/std/crypto` | cryptography and TLS | `secure` add-on, required by `net` TLS |
| `net` | `lib/std/net` | sockets, HTTP, SSH | `network` add-on |
| `graphs` | `lib/std/graphs` | graphs and trees | standalone add-on over `core` |
| `graphics-flow` | `lib/std/graphics-flow` | display and graphics | `desktop` add-on (needs `gpu`/`tty`) |
| `science` | `lib/std/science` | physical sciences | `numeric` add-on |
| `systems` | `lib/std/systems` | processes, interrupts, drivers, kernels, SIMD | `process` and `device` add-ons |
| `backend` | `lib/std/backend` | servers, ORMs, workers | `server` add-on |
| `devtools` | `lib/std/devtools` | CLI/TUI/GUI/web tooling libraries | `tooling` add-on (libraries, not the VDK tools) |

---

# 6. Per-Family Notes

## 6.1 `core` (38)

| Topic | Notes |
| :--- | :--- |
| Layers | eight `core`-layer modules (`concepts-and-traits`, `errors-and-exceptions`, `future-typing-annotations`, `generics-and-templates`, `iterators-and-algorithms`, `memory-ops-and-casting`, `sync`, `time`; five more `core`-layer modules live in `math` and `systems`: `math`, `numerics`, `interrupts`, `supervisor_sync`, `simd`): freestanding builds link these without an allocator |
| Overlap | `std-errors-and-exceptions` (`$std::errors`) and `std-exceptions` (`$std::except`) both ship; `$std::errors` is the `core` model (`Result`, `Option`, traps), `$std::except` the hosted hierarchy and system errors layered on it; both are eager |
| Memory trio | `mem` (allocators, smart pointers, DMA diagnostics), `memory-resources` (`$std::memory`, scoped allocators), `memory-ops-and-casting` (`$std::memops`); all eager, because the VVM native bridge pointer rules sit under them |
| Native | `compress` is the only `core` native module (codec kernels) |
| Hosted and lazy | `profiler`, `profiling-and-inspection`, `lint-and-analysis`, `syntax-highlighting`, `streams`, `clib`, `debug`, `testing` need clocks, files, a terminal or an FFI bridge and are lazy (`debug`, `testing`, `lint-and-analysis`, `profiling-and-inspection` and `syntax-highlighting` are not in the `$default` prelude and are absent from `$release` images unless imported) |
| `$default` prelude | `$std::routines`, `$std::decorators`, `$std::profiler` are part of the `$default` prelude of the import document Section 11 (eager `routines`, lazy decorators and profiler: the prelude *names* resolve at start, the lazy bodies load on use) |

## 6.2 `math` (17) and `science` (7)

| Topic | Notes |
| :--- | :--- |
| Native kernels | `math`, `linalg-*`, `matrix-tensor`, `transforms` are native (vectorized kernels over `$std::simd`); a bytecode reference implementation exists for every native service so the interpreter tier runs everywhere (the *native fallback rule*, Section 8.3) |
| `advmath` package | 7 documents (`advanced-math` plus six members) ship as one family cluster: loading any member loads `advanced-math` first |
| `science` | pure bytecode over `math`/`linalg`; the physical-constants and units tables are data inside the `.vlib` |

## 6.3 `ml-dl` (15)

All lazy bytecode: the heavy compute is delegated to `math` native kernels and, when present, to device add-ons (`NVIDIA_GPU`, `AMD_GPU`, `INTEL_GPU`, `GOOGLE_TPU`, `AWS_TRAINIUM_INFERENTIA` per [`../vetra/targets.md`](../../vetra/targets.md)). Without a device add-on the same programs run on CPU (graceful degradation, `--coexec` rules of the run CLI Section 1.5). `dl-distributed-compiler-deploy` needs `net`; `quantization-compression` needs file access for weights.

## 6.4 `db` (5) and `file` (12)

| Topic | Notes |
| :--- | :--- |
| DB drivers | protocol drivers are written in Vetra over `$std::net` and `$std::ssl`; no vendor client library is shipped |
| `file` natives | `media-formats` and `sqlite-hdf5-binary` carry native codecs/engines; all other file kinds are bytecode |
| Formats | the twelve `file` modules are addressed by the `$std:$file:<kind>` form (Section 9) |

## 6.5 `crypto` (9)

| Topic | Notes |
| :--- | :--- |
| Native | eight of nine are native: constant-time primitives and big-integer/field kernels must not run as interpreted bytecode in security contexts (the constant-time rules of [`../engines/security-and-cryptography.md`](../../engines/security-and-cryptography.md)); the interpreter's reduced-JIT-trust and constant-blinding rules apply to the bytecode wrappers |
| Entropy | OS entropy is a capability (`rng`); the native bridge exposes it, never `/dev/urandom` paths directly |
| No fallback | a crypto module without its native library **fails to load** (`ERR_MOD_001`); there is no insecure bytecode fallback |
| Data | `ssl-tls` consumes `share/certs/ca-bundle.pem` |

## 6.6 `net` (4)

`net` is native (sockets, optional DPDK/XDP acceleration is a *device add-on* and never required); `http-client`, `net-automation`, `browser-scraping` are lazy bytecode. `browser-scraping` additionally needs an external browser process (`proc` capability) which the VRE does not ship.

## 6.7 `graphs` (3), `graphics-flow` (2)

`graphs` is pure bytecode over `core`. `graphics-flow` (`$std::disp`, `$std::graphics`) is native and needs `gpu`/`tty` capabilities; headless and container profiles omit it.

## 6.8 `systems` (9)

| Module | Notes |
| :--- | :--- |
| `interrupts`, `process` | eager: `$intr` events and process control are used by the launcher itself (signals are delivered to programs as `$intr`) |
| `simd` | native `core`-layer intrinsics wrapper; the VVM's vector profile (P2) backs it when built, otherwise scalar bytecode |
| `bus`, `driver`, `engine`, `firmware`, `kernel` | native, `dev` capability (privileged device access); **disabled by default in every sandbox profile** and absent from the `server`, `slim` and `container` profiles |
| `daemon` | lazy; process orchestration; `proc`, `dev`, `fs` |

## 6.9 `backend` (6) and `devtools` (7)

Lazy hosted libraries. The `devtools` family is a **library** family (CLI parser, TUI/GUI/web UI toolkits, firmware and sysdev helper libraries). It is shipped in the VRE because *programs* use it at run time (the VDK's own `vetra` executable is built on `$std::devtools::cli`); the VDK tools themselves are not in the VRE.

---

# 7. Capability Legend and Platform Availability

## 7.1 Capability Legend

| Code | Capability class | Granted through |
| :-: | :--- | :--- |
| `fs` | read/write files and directories | native bridge `fs` class; narrowing as `fs:read:/data` |
| `net` | open sockets, resolve names | `net` class, as `net:connect:*.example.org:443` |
| `proc` | spawn/signal processes | `process` class |
| `env` | read/write environment | `env` class |
| `ffi` | foreign calls, `$translate` bridge | `ffi` class |
| `clock` | high-resolution and wall clocks | always granted (read-only); cycle counters need the host to expose them |
| `rng` | OS entropy | always granted unless the profile is `deterministic` |
| `thr` | create worker threads beyond the carrier | within `limits.threads` |
| `tty` | interactive terminal | stdio binding |
| `gpu` | accelerator or display device | optional device add-on |
| `dev` | privileged device, MMIO, DMA, kernel-level services | **never** granted by default; needs an explicit policy entry and, on most hosts, elevated privileges |
| `none` | pure computation | n/a |

The first five are the capability classes enumerated by the interpreter sandbox (`$allow_io`: `fs`, `net`, `process`, `ffi`, `env`); `thr`, `tty`, `gpu`, `dev`, `clock`, `rng` are shipping-level groupings of host services that the VVM native interface set names under its own classes (see `../vvm/8-native-interface-and-system-call-bridge.md`, `../vvm/10-security-sandboxing-and-capabilities.md`). The mapping of each grouping to the exact class ids is **PENDING CONVENTION (R6-VRE-05)**.

## 7.2 Availability by Host Target

Legend: Y = available, P = partial, N = not available, D = device add-on required.

| Capability / feature | x86_64 Linux | ARM_64 Linux | Snapdragon | x86_64 Windows | Intel macOS | Apple silicon |
| :--- | :-: | :-: | :-: | :-: | :-: | :-: |
| `fs`, `net`, `proc`, `env`, `clock`, `rng`, `thr`, `tty` | Y | Y | Y | Y | Y | Y |
| native direct NVMe (`$std::fs::nvme`) | Y (io_uring) | Y | P | P (DirectStorage class) | N | N |
| `$std::net` XDP/DPDK acceleration | D | D | N | N | N | N |
| `gpu` display + compute | D | D | D (Adreno) | D | D (Metal) | D (AGX Metal) |
| NPU offload | D | D | D (Hexagon) | D | N | D (ANE) |
| `dev` privileged services | P | P | P | P | N | N |
| JIT W^X | Y | Y | Y | Y | Y (`MAP_JIT`) | Y (`MAP_JIT`, 16 KiB pages) |
| `$std::simd` widest unit | AVX2/AVX-512, AMX | NEON/SVE2/SME | NEON | AVX2/AVX-512 | AVX2 | NEON, AMX |

A module whose required capability is *N* on the host is still installed; importing it fails at link time with `ERR_MOD_001` and a note naming the missing capability, never at an arbitrary later call. A module whose capability is *P* or *D* degrades or errors per its own specification; the run CLI degradation rules (Section 1.5) apply to devices.

---

# 8. Dependency Rules and the Layer Graph

## 8.1 Layer Rule

A module of layer `L` may import only modules of layer `L` or lower (`core` < `alloc` < `std`). The shipped dependency column obeys the rule; `vre verify` re-checks it from the `.vlib` import tables. A package built for a lower layer importing a higher one fails with `ERR_MOD_001` and a note naming the missing layer (modules document Section 4.4).

```text
 std    io fs net process routines concurrency backend db ml dl ... (hosted)
  ^
 alloc  collections stl strings format memory serialize encoding ... (needs $vmem allocator)
  ^
 core   sync time numerics-core traits generics errors memops iter simd (no heap, no OS)
```

## 8.2 Dependency Closure

The closure of a module is computed from the dependency column; examples of closures that matter for slim profiles:

| Module | Transitive closure (shipped stems) |
| :--- | :--- |
| `fs` | `fs`, `io`, `errors-and-exceptions`, `interrupts`, `sync`, `time` |
| `http-client` | `http-client`, `net`, `ssl-tls`, `io`, `crypto-x509-pki`, `crypto-dh-ecc`, `crypto-hash-kdf`, `hash`, `crypto-math-rng`, `numerics`, `simd`, `memory-ops-and-casting`, `mem`, `sync`, `time`, `errors-and-exceptions`, `interrupts` |
| `dataframe` | `dataframe`, `linalg-vectors-matrices`, `matrix-tensor`, `simd`, `numerics`, `regex`, `strings-and-format`, `memory-resources`, `mem` |
| `ml` | `ml`, `matrix-tensor`, `dataframe`, and their closure |
| `process` | `process`, `io`, `errors-and-exceptions`, `interrupts`, `sync`, `time` |

Cycles between *shipped* modules are forbidden; where specifications mention each other symmetrically (for example `ssl-tls` and `net`, or `devtools-gui`, `disp`, `graphics`, `backend-desktop`), the shipped dependency column lists the **direction that exists at run time**, and the reverse mention is a documentation cross-reference or a `$lazy` import whose first use happens after both modules are initialized. `vre verify` rejects an installed set with a hard (eager) cycle.

## 8.3 Native Fallback Rule

| Module class | Native library missing |
| :--- | :--- |
| numeric kernels (`math`, `linalg-*`, `transforms`, `simd`, `matrix-tensor`) | bytecode reference implementation runs (slower, same results within the documented tolerance; bit-exactness is guaranteed only where the module states it) |
| compression, media, sqlite/hdf5 | no fallback for engines; codecs with a bytecode reference run, others fail to bind |
| crypto family | **no fallback** (Section 6.5) |
| net, display, graphics | no fallback |
| systems device modules | no fallback; `dev` is denied unless granted |

---

# 9. Name Forms, Aliases and the `$std:$file` Kinds

| Spelling | Family | Resolves to module |
| :--- | :--- | :--- |
| `$std:$file:archive` | `file` | `std-file-archive-bundle` |
| `$std:$file:csv` | `file` | `std-file-csv-tsv` |
| `$std:$file:excel` | `file` | `std-file-excel` |
| `$std:$file:stores` | `file` | `std-file-external-store-formats` |
| `$std:$file:json` | `file` | `std-file-json-jsonl` |
| `$std:$file:media` | `file` | `std-file-media-formats` |
| `$std:$file:columnar` | `file` | `std-file-parquet-arrow` |
| `$std:$file:office` | `file` | `std-file-pdf-docx` |
| `$std:$file:binaryfmt` | `file` | `std-file-sqlite-hdf5-binary` |
| `$std:$file:textdoc` | `file` | `std-file-text-markdown` |
| `$std:$file:markup` | `file` | `std-file-xml-html` |
| `$std:$file:config` | `file` | `std-file-yaml-toml-ini` |

Aliases listed in the import document (examples; the document's Section 11 table is authoritative): `$std::re` -> `$std::regex`; `$std::pandas` -> `$std::dataframe`; `$std::networkx`/`$std::igraph`/`$std::graphs` -> `$std::graph`; `$std::numpy`/`$std::torch` -> the matrix/tensor package; `$std::sklearn` -> `$std::ml`; `$std::tf`/`$std::keras` -> `$std::dl`; `$std::requests`/`$std::httpx`/`$std::urllib` -> `$std::http`; `$std::playwright`/`$std::selenium` -> `$std::browser`. Aliases are resolved by the **runtime alias table** inside `runtime.yml`; a program that names an alias binds to the canonical module (same digest) so alias and canonical spelling can be mixed.

---

# 10. Non-Standard Libraries (`lib-*`)

Libraries documented under `docs/non-std` (`lib-*-library.md`, `$lib::*`, scope `$installed`) are **not part of the VRE**. They are ordinary packages delivered through package roots (module file Section 6) or bundled into an application. A `$lib::*` import that the program's lock does not name and no root provides is `ERR_MOD_001`.

---

# 11. Stability, Edition and Unstable Items

| Rule | Source |
| :--- | :--- |
| items documented in a module spec are stable within an `$edition` | modules document Section 4.4 |
| `$unstable` items need `$experimental: ["name"]` in the build profile; the image's `META` records the experimental names | same |
| the runtime refuses an image that records an experimental name the runtime does not provide | module file Section 5.2 |
| a runtime may ship *additional* items beyond the documented set; such items are not callable from verified images unless the image records them (no accidental dependence) | design |

---

# 12. Verification of the Table

| Check | Method |
| :--- | :--- |
| the table has exactly the modules present in `docs/std` | list `docs/std` recursively and compare stems with column 3; the count must be 135 |
| every row's family equals the folder of the document | path check |
| `runtime.yml` modules equal the table rows | `vre verify --manifest` |
| layer rule holds | dependency column + `.vlib` import tables |
| eager closure holds | boot image member list |
| every native module has a library for each shipped triple | `lib/native/<triple>/` directory listing against the `native` rows |

---

# 13. Pending Conventions

| Id | Topic |
| :-- | :--- |
| R6-VRE-11 | layer names (`core`/`alloc`/`std`, shared with `R2-A3-23`), loading-mode assignment, capability groupings |
| R6-VRE-05 | mapping of shipping-level capability groupings to VVM capability class ids; policy file schema |
| R6-VRE-03 | `.vlib` container |

---

# 14. Cross-Links

[`1-runtime-contents-and-installed-layout.md`](1-runtime-contents-and-installed-layout.md) · [`3-module-discovery-resolution-and-versioning.md`](3-module-discovery-resolution-and-versioning.md) · [`6-memory-limits-security-policy-and-diagnostics.md`](6-memory-limits-security-policy-and-diagnostics.md) · [`8-slim-profiles-containers-and-embedding.md`](8-slim-profiles-containers-and-embedding.md) · [`9-conformance-testing-and-jre-comparison.md`](9-conformance-testing-and-jre-comparison.md) · [`../conventions/modules-and-package-manager.md`](../../conventions/modules-and-package-manager.md) · [`../conventions/imports-and-exports.md`](../../conventions/imports-and-exports.md) · [`../vetra/targets.md`](../../vetra/targets.md)
