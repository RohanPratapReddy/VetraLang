# VRE CONFORMANCE, COMPATIBILITY RULES, TESTING THE RUNTIME DISTRIBUTION, AND JRE-TO-VRE COMPARISON

- **NOTE**: This file closes the VRE set. It defines (1) what it means for an installed tree to be a *conforming VRE*, (2) the compatibility rules between images, runtimes and libraries, (3) how a runtime **distribution** is tested before release and after install, and (4) a comprehensive comparison with the Java Runtime Environment. The machine-level conformance of the VVM itself (verifier rejection set, determinism, tier equivalence, differential execution) belongs to the VVM set; the test layers of the implemented slice (`tables machine arithmetic verifier container fuzz determinism selfcheck differential random_programs bytecode_compiler debugger`, [`../vvm/1-architecture-and-goals.md`](../vvm/1-architecture-and-goals.md) Section 9.1) are **reused**, not duplicated. General test and benchmark conventions: [`../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md).
- Status words as in [`1-runtime-contents-and-installed-layout.md`](1-runtime-contents-and-installed-layout.md). The conformance suite itself is **PENDING CONVENTION (R6-VRE-15)**: no document defines a runtime conformance kit; this file specifies its required content.

---

## Table of Contents

1. [What Conformance Means](#1-what-conformance-means)
2. [Conformance Levels](#2-conformance-levels)
3. [Compatibility Rules](#3-compatibility-rules)
4. [Test Strategy for a Runtime Distribution](#4-test-strategy-for-a-runtime-distribution)
5. [Test Layers and Cases](#5-test-layers-and-cases)
6. [Per-Platform Test Matrix](#6-per-platform-test-matrix)
7. [Standard Library Shipping Tests](#7-standard-library-shipping-tests)
8. [Security and Policy Tests](#8-security-and-policy-tests)
9. [Performance and Footprint Gates](#9-performance-and-footprint-gates)
10. [Release Gates and Reporting](#10-release-gates-and-reporting)
11. [Certification Statement](#11-certification-statement)
12. [JRE-to-VRE Comparison](#12-jre-to-vre-comparison)
13. [Implemented Versus Design Map of the VRE Set](#13-implemented-versus-design-map-of-the-vre-set)
14. [Cross-Document Conflicts and Gaps](#14-cross-document-conflicts-and-gaps)
15. [Pending Convention Register](#15-pending-convention-register)
16. [Cross-Links](#16-cross-links)

---

# 1. What Conformance Means

A tree is a **conforming VRE of version V** if and only if all of the following hold:

| # | Requirement | How checked |
| :-: | :--- | :--- |
| 1 | the engine accepts exactly the images defined by the image format and ISA revision it claims (`ISA_REV`, `PROFILE_MASK`), and rejects every other input at the verifier with the documented first failure | VVM verifier suite plus reject corpus |
| 2 | the engine's results are identical across the tiers it ships (tier equivalence), and across repeated runs in deterministic mode (determinism) | VVM differential and determinism layers |
| 3 | the launcher honors the option, environment, configuration-precedence and exit-code contracts of [`2-launcher-command-line-and-environment.md`](2-launcher-command-line-and-environment.md) and the CLI documents | launcher tests (Section 5.2) |
| 4 | the tree contains exactly the modules listed in `runtime.yml`, the layer and closure rules hold, and each module loads in its stated mode | shipping tests (Section 7) |
| 5 | limits, policy and sandbox are enforced as specified, with the registry codes of the owning components | security tests (Section 8) |
| 6 | the tree verifies against `release.sums` and carries the legal files | `vre-verify` |
| 7 | module resolution follows the order and rules of [`3-module-discovery-resolution-and-versioning.md`](3-module-discovery-resolution-and-versioning.md) | resolution tests |
| 8 | the standard-library behavior of each shipped module conforms to its `docs/std` specification | per-module test packs (Section 7) |

Requirements 1 and 2 are the VVM's; 3 to 7 are the VRE's; 8 is the library's and is checked *as shipped* (the compiled bytecode, not the sources).

---

# 2. Conformance Levels

| Level | Meaning | Contains |
| :--- | :--- | :--- |
| **L0 Engine** | the VVM conforms; no standard library needed | requirements 1, 2 with the integer profile images of the conformance kit |
| **L1 Core runtime** | `embedded` profile conforms | L0 plus launcher/config/limits/policy plus the 18 `embedded` modules |
| **L2 Hosted runtime** | `slim` conforms | L1 plus the 38-module profile and file/process/I-O behavior |
| **L3 Server runtime** | `server` / `container` conforms | L2 plus `secure`, `network`, `data`, `server-app` sets, signed natives, container behavior |
| **L4 Full runtime** | `full` conforms | L3 plus desktop, device and tooling sets where the host provides capabilities |

Level claims are per host triple and per profile: "VRE 1.0.0 L3 `server` on `x86_64-unknown-linux-gnu`". A runtime may not claim a level whose prerequisite level fails.

The implemented slice reaches a subset of L0 (integer profile, 55 opcodes, verifier with 149 reject cases, determinism, differential layers); every other level is **DESIGN** pending the compiler rungs that can compile the standard library (capability ladder Track B, VVM Section 9.3).

---

# 3. Compatibility Rules

## 3.1 Image to Runtime (Forward Compatibility of Programs)

| Rule | Statement |
| :--- | :--- |
| C1 | an image valid on runtime `R` is valid on every runtime `R'` of the same major version with `R'.VRE_VERSION >= R.VRE_VERSION` |
| C2 | `image.isa_rev <= runtime.ISA_REV`; the loader refuses a higher revision and `0` |
| C3 | `image.profile_mask` is a subset of `runtime.PROFILE_MASK` |
| C4 | for every imported std module, `runtime` provides a module with the same digest, or a declared compatible digest (module file Section 5.4) |
| C5 | for every native constant, the descriptor (`argc`, `nret`, capability class) agrees with the host table |
| C6 | `image.edition <= runtime.EDITION` |
| C7 | experimental names recorded in the image are provided by the runtime |

## 3.2 Runtime to Runtime (Behavioral Compatibility)

| Rule | Statement |
| :--- | :--- |
| B1 | a program's observable results (stdout bytes, exit status, files written) are identical on two conforming runtimes of the same major version, provided the program does not read the runtime version or a host-dependent fact (time, entropy, environment, threads count) |
| B2 | in `engine.deterministic: true` mode, B1 also holds for scheduling-dependent outputs |
| B3 | performance may differ; results may not |
| B4 | numeric kernels may differ between native and bytecode fallback only within each module's documented tolerance; modules that promise bit-exactness (stated in their spec) keep it |
| B5 | resource-limit outcomes (trap versus `Err`) are the same for equal limits and equal inputs, though *where* a limit trips may move by a safepoint interval |

## 3.3 Library Compatibility

| Rule | Statement |
| :--- | :--- |
| L1 | locked libraries resolve to the locked content hash or fail (no silent substitution) |
| L2 | a library built for edition `E` runs on runtimes whose `EDITION >= E` |
| L3 | semantic-versioning rules of the package manager govern library upgrades; the runtime never performs version selection |

## 3.4 Configuration and CLI Compatibility

| Rule | Statement |
| :--- | :--- |
| K1 | configuration valid for `X.Y` loads on `X.Z`, `Z >= Y`; unknown keys warn |
| K2 | `vre` flags and exit codes are append-only within a major version; existing meanings never change |
| K3 | `vre info --json` keys are append-only |
| K4 | crash dump files gain fields, never lose or rename them |

## 3.5 Breaking-Change Classification

| Change | Breaking? | Needs |
| :--- | :-: | :--- |
| new std module | no | minor |
| new item in a std module | no | minor |
| tighter default limit | yes (behavioral) | major, or a policy note if only in a new profile |
| new capability class defaulting to denied | no | minor |
| removed std item | yes | major |
| higher minimum `ISA_REV` | yes | major |
| changed exit code meaning | yes | major |
| changed default sandbox profile ceiling toward more permissive | yes (security) | major |
| digest change of a std module with identical behavior | no for behavior, yes for image re-sealing | minor with compatible digest declaration |

---

# 4. Test Strategy for a Runtime Distribution

A runtime distribution is tested **three times**, because three different things can be wrong.

| Stage | Subject | Environment | Goal |
| :--- | :--- | :--- | :--- |
| **Build-time** | engine, libraries, tree assembly | CI on the build host | produce a correct tree: reproducible, verified, complete |
| **Package-time** | archive, package, installer | clean VM/container per target | install, run, upgrade, rollback, uninstall behave |
| **Site-time** | the installed runtime on the real machine | operator | the host provides what is needed: W^X, entropy, certificates, cgroups |

Principles reused from the repository's test conventions: tests are pure Vetra programs (`$test:`) plus table-driven corpora; external oracles are used where independent agreement is the point (the implemented slice cross-checks digests with `sha256sum`); no wall-clock or random input in assertions; temporary files are cleaned; tests that need a capability the host lacks **skip with a reason** rather than fail (the repository rule for bare-metal-only tests).

Testing a *distribution* adds what a VM test suite lacks: **the packaging is part of the product**. A test that passes against a developer build tree but fails against the installed archive is a distribution bug.

---

# 5. Test Layers and Cases

## 5.1 Layer Overview

| Layer | Name | Subject | Reuses |
| :-: | :--- | :--- | :--- |
| 0 | `engine` | VVM behavior for the claimed ISA revision and profile mask | the implemented layers `tables machine arithmetic verifier container fuzz determinism selfcheck differential random_programs` |
| 1 | `launcher` | options, environment, exit codes, signals, streams | CLI test guidance ([`../cli/vetra-cli-architecture-and-commands.md`](../../cli/vetra-cli-architecture-and-commands.md) Section 5.6, run CLI Section 10.2) |
| 2 | `config` | layers, merge, ceiling, validation, reload | CLI `merge_layers` tests |
| 3 | `resolve` | search order, `$std` never shadowed, lock hash, lazy/dynamic | new |
| 4 | `stdlib` | shipped table, loading modes, per-module packs | new (Section 7) |
| 5 | `limits` | every limit of the configuration catalog | new |
| 6 | `policy` | capability grants, natives allow-list, signatures | new (Section 8) |
| 7 | `diag` | logs, crash dump, counters | new |
| 8 | `install` | archive, package, upgrade, rollback, uninstall, side-by-side | new |
| 9 | `embed` | hosting API lifecycle, host functions, isolation | new |
| 10 | `profile` | each profile closure and behavior | new |
| 11 | `container` | OCI image behavior | new |
| 12 | `soak` | long-running stability, leak and fragmentation | `vetra profile` leak detection model |

## 5.2 Launcher Layer Cases (Normative List)

| # | Case | Expected |
| :-: | :--- | :--- |
| 1 | `vre run ok.vmar` | exit `0` |
| 2 | entry returns `7` | exit `7`, `exit_origin=program` in `--json` |
| 3 | unknown flag | `ERR_CLI_BAD_FLAG`, exit `2` |
| 4 | flag given twice | exit `2` (except `-v`) |
| 5 | `--` forwards `--x ""` verbatim | argv received exactly |
| 6 | corrupt image (flip one byte) | verifier/CRC rejection, exit `65` |
| 7 | missing file | exit `66` |
| 8 | structurally unloadable image | exit `67` |
| 9 | `--timeout=1s` on an infinite loop | exit `124` |
| 10 | `SIGINT` then second `SIGINT` within `2s` | `130`; second escalates to kill |
| 11 | trap (division by zero in the image) | exit `1`, message `vetra: runtime trap (<reason>)` |
| 12 | fatal `$vmem` condition simulation | exit `5` |
| 13 | `--strict` with `--coexec=gpus` and no device | `ERR_CLI_STRICT_DEVICE_ABSENT`, exit `1` |
| 14 | `--ckpt-interval=100ms` | `ERR_CLI_CKPT_INTERVAL_BELOW_FLOOR`, exit `2` |
| 15 | `--clones=2000` | `ERR_CLI_CLONES_OUT_OF_RANGE`, exit `2` |
| 16 | `--tc-qos=50:25:15` | `ERR_CLI_TC_QOS_INVALID`, exit `2` |
| 17 | `--cwd` missing | `ERR_CLI_CWD_INVALID`, exit `2` |
| 18 | source file given | `ERR_CLI_EXEC_BINARY_INVALID`, exit `2` |
| 19 | `--clear-env` | child sees only `VETRA_*` runtime variables and explicit `--env` |
| 20 | `vre info --json` | all keys of the schema, stable order not required, additions allowed |
| 21 | `--print-config` | every key with its layer; secrets absent |
| 22 | `--dry-run` | resolves, verifies, links, does not execute the entry |
| 23 | program stdout byte-exactness | launcher writes nothing to `stdout` |
| 24 | runtime home discovery | each rank of the order, including relocation of the tree to another path |
| 25 | external subcommand fallback `vre-foo` | runs; built-in names cannot be shadowed |

```vetra
$test: "launcher_exit_codes_table" {
    $var: cases: $list[$tuple[string, i32]] <- [
        ("corrupt_image", 65),
        ("missing_file", 66),
        ("unloadable_image", 67),
        ("timeout", 124),
        ("sigint", 130),
        ("bad_flag", 2),
    ];
    $for (c in cases) {
        $var: status = run_case_and_get_status(c.0);
        assert_eq(status, c.1);
    }
}
```

## 5.3 Config and Policy Layer Cases (Selection)

| # | Case | Expected |
| :-: | :--- | :--- |
| 1 | `+path` append across layers | list order preserved lowest to highest |
| 2 | scalar replace, map merge | per merge rules |
| 3 | unknown key in a file | warning, ignored |
| 4 | unknown key via `--config` | `ERR_CLI_BAD_FLAG`, exit `2` |
| 5 | user layer lowers `limits.arena` | accepted |
| 6 | user layer raises a ceiling key | refused with warning, ceiling kept |
| 7 | `--strict` and a refused relaxation | exit `2` |
| 8 | `sched.tc_qos` not summing to `100` | exit `2` |
| 9 | live-tunable reload on `SIGHUP` | restricted values applied, relaxed refused |
| 10 | policy never widens at runtime | frozen capability set unchanged after reload |

## 5.4 Resolution Layer Cases (Selection)

| # | Case | Expected |
| :-: | :--- | :--- |
| 1 | `$std::fs` | from the std root |
| 2 | a `lib/std`-shaped directory in `modules.path` | ignored for `$std` names |
| 3 | locked name present in a rank-4 root with a different hash | ignored with warning; strict: `ERR_MOD_001` |
| 4 | lock hash mismatch in rank 3 | `ERR_MOD_001`, both hashes in the note |
| 5 | missing dependency, offline | `ERR_CLI_OFFLINE_CACHE_MISS`, exit `8` |
| 6 | `$lazy` import of an absent module | trap at first call, `ERR_MOD_001` |
| 7 | `$dynamic` with `allow_dynamic: false` | refused |
| 8 | case-insensitive host, names differing by case | exact-case rule, never aliased |
| 9 | alias spelling `$std::re` | same digest as `$std::regex` |
| 10 | search list frozen | environment changed after start has no effect |

---

# 6. Per-Platform Test Matrix

Every row is run on the listed targets of [`../vetra/targets.md`](../../vetra/targets.md). `S` = skip with reason when the host lacks the capability.

| Test group | Linux x86_64 | Linux ARM_64 | Snapdragon | Windows x86_64 | macOS Intel | macOS Apple silicon |
| :--- | :-: | :-: | :-: | :-: | :-: | :-: |
| engine (Tier 1) | run | run | run | run | run | run |
| JIT tiers (when built) | run | run | run | run | run (`MAP_JIT`) | run (`MAP_JIT`, 16 KiB pages) |
| launcher signals | run | run | run | Ctrl-C/Break mapping | run | run |
| layout and relocation | `/opt`, package, user | same | same | `%ProgramFiles%`, `%LOCALAPPDATA%` | `/Library`, framework, user | same |
| case-insensitive FS rule | S | S | S | run | run (default FS) | run |
| native bindings load | `.so` | `.so` | `.so` | `.dll` | `.dylib` signed | `.dylib` signed |
| code signing and notarization | n/a | n/a | n/a | Authenticode | required | required |
| cgroup/job limits | cgroup v1/v2 | cgroup v1/v2 | cgroup | job objects | S | S |
| `$std::fs::nvme` | io_uring | io_uring | S | S | S | S |
| W^X refusal fallback | simulate | simulate | simulate | simulate | simulate | simulate |
| system certificate store | optional | optional | optional | optional | keychain | keychain |
| container profile | run | run | S | S | S | S |
| device add-ons | GPU/NPU if present | same | Hexagon/Adreno if present | GPU if present | Metal if present | ANE/AGX if present |
| BSD | PENDING (`R6-VRE-07`) | | | | | |

The 16 KiB page-size row matters: arena rounding, `.vmar` section alignment of 16 bytes (independent), and `Mach-O` segment alignment `E9302` are verified on Apple silicon.

---

# 7. Standard Library Shipping Tests

## 7.1 Table Conformance

| # | Test | Method |
| :-: | :--- | :--- |
| 1 | the shipped set equals the table | compare `runtime.yml` `modules` with the 129 rows of [`4-standard-library-as-shipped.md`](4-standard-library-as-shipped.md) (full profile) or the profile column |
| 2 | every `docs/std` document has exactly one `.vlib` | list `docs/std` recursively (129 `*-library.md`), compare stems |
| 3 | loading modes | for each module, load in a fresh process and observe `eager` (already mapped), `lazy` (resolved on first use), `native` (library bound at first bound call) |
| 4 | layer rule | no module imports a higher layer |
| 5 | no hard cycles | dependency graph check |
| 6 | closure of each profile | zero violations (recomputed by the kit) |
| 7 | native libraries | each native module has a library for every shipped triple; descriptors agree with the host table |
| 8 | digests | `.vlib` digests equal `release.sums` and `runtime.yml` |
| 9 | aliases | every alias of the import document resolves to the canonical digest |
| 10 | `$std:$file:<kind>` | all twelve kinds resolve to their module |
| 11 | no source in the tree | scan for `.vtra` files |
| 12 | data files | certs, tz, locale present exactly when the profile requires them |

## 7.2 Per-Module Test Packs

Each module document contains `$test:` blocks and test guidance. The conformance kit **compiles those tests against the shipped `.vlib`** (not against sources) and runs them on the runtime under test, so a defect introduced by packaging (stripped symbol, wrong digest, missing native) is caught. The pack for a module is addressed by its stem; a module with no `$test:` blocks fails the table check (a documentation defect).

## 7.3 Cross-Module Scenarios

| Scenario | Modules exercised |
| :--- | :--- |
| read CSV, aggregate, write JSON | `file-csv-tsv`, `dataframe`, `file-json-jsonl`, `fs`, `io` |
| HTTPS GET with certificate verification against the bundle | `http-client`, `net`, `ssl-tls`, `crypto-*` |
| AEAD encrypt/decrypt round trip with known-answer vectors | `crypto-symmetric`, `crypto-hash-kdf`, `crypto-math-rng` |
| concurrent producers/consumers with channels | `concurrency`, `routines`, `sync` |
| linear algebra native versus bytecode fallback within tolerance | `linalg-vectors-matrices`, `matrix-tensor`, `simd` |
| time-zone conversion against the shipped database | `time` (datetime), `share/tz` |
| locale formatting | `strings-and-format`, `share/locale` |
| process spawn with restricted grants | `process`, policy |
| DB wire protocol against a fixture server | `db`, `net` |
| checkpoint and resume | engine + `ckpt.*` |

## 7.4 Known-Answer and Cross-Check Rules

Cryptographic modules are verified by **known-answer tests** (`$kat` directive of the directives document Section 11.2) with vectors from public standards, and by differential comparison between the native binding and an independent reference where one exists. Numeric kernels are compared against the bytecode reference within the module's tolerance. Hashing of the tree itself is cross-checked with an external digest tool (the oracle approach of the implemented container layer).

---

# 8. Security and Policy Tests

| # | Test | Expected |
| :-: | :--- | :--- |
| 1 | image requests `fs` not granted | `ERR_INTERP_SANDBOX_VIOLATION`, capability named, trap exit `1` |
| 2 | global `deny` beats a grant | denied |
| 3 | native service not in `natives.yml` | module fails to link, `ERR_MOD_001` naming the service |
| 4 | unsigned native with `require_signed` | refused |
| 5 | tampered `.vlib` | verifier rejects; `vre-verify` reports the file |
| 6 | tampered `release.sums` | `vre-verify` fails; strict launch refused |
| 7 | arena exhaustion | allocation `Err`, instance intact |
| 8 | stack exhaustion | trap, no crash |
| 9 | step budget exhausted | trap `fuel` |
| 10 | output cap exceeded | sandbox violation trap |
| 11 | `--verify off` without policy | refused, `cached` used, warning |
| 12 | untrusted session runs no Tier 3, blinds constants | verified through `TierStats` |
| 13 | `$translate` snippet in a `$strict` session | `ERR_INTERP_FOREIGN_SNIPPET` |
| 14 | token never in logs/dumps | scan outputs of runs with `-vv` |
| 15 | crash dump permissions | owner-only |
| 16 | crash during dump writing | original exit status, dump marked `INCOMPLETE` |
| 17 | relaxation of a ceiling key by a user layer | refused |
| 18 | hostile `modules.path` root contains `$std`-named module | ignored |
| 19 | agent attach with `agent.enable` off | refused |
| 20 | host function without grant | `ERR_INTERP_SANDBOX_VIOLATION` |

Fuzzing: the implemented slice has a verifier fuzzer (`vmtool fuzz`); the distribution adds fuzz targets for the configuration parsers, the `.vlib` reader, the policy file loader, the launcher argument parser and the hosting API (`vetra fuzz` model, crash artifacts exit class `10`).

---

# 9. Performance and Footprint Gates

No absolute number is promised by this specification (the repository rule: never claim a measurement that was not made). Gates are **relative** and recorded per release:

| Gate | Measure | Rule |
| :--- | :--- | :--- |
| start-up | time from `exec` to first instruction of an empty entry, with and without boot image | with boot image must not be slower; regression against previous release within a documented tolerance |
| module load | cold and verified-cache-hit load per module family | no regression beyond tolerance |
| verification throughput | bytes verified per second | no regression beyond tolerance |
| steady-state | the benchmark set of `vetra bench` over representative programs, per tier | no regression beyond tolerance |
| memory | resident set of an empty program per profile; arena reservation overhead | recorded; growth needs a release note |
| tree size | bytes per profile, per family | recorded; growth needs a release note |
| install time | archive to ready, including `vre-verify` and boot rebuild | recorded |
| JIT warm-up (when built) | time to Tier 2 on the standard microbenchmarks | recorded |

Benchmarks follow the repository's benchmark conventions (warm-up, repetitions, no wall-clock-dependent assertions in correctness tests).

---

# 10. Release Gates and Reporting

A runtime release is publishable when:

1. all layers 0 to 11 pass on every claimed (triple, profile) pair; soak (layer 12) has run for the documented duration without leaks or degradation;
2. `vre-verify` passes on freshly installed archives and packages on clean machines;
3. the reproducibility check passes (two independent builds yield identical `release.sums`);
4. the SBOM and `legal/` contents are complete and the license policy check passes;
5. signatures and provenance are attached;
6. the compatibility rules of Section 3 are checked against the previous release (images and configurations of the previous release's kit run unchanged);
7. the conformance report is published with the release.

**Conformance report** (machine-readable JSON plus human text) lists: runtime version, `BUILD_ID`, triple, profile, claimed level, per-layer counts of pass/fail/skip with skip reasons, module table digest, gates measured, known deviations (each with an id referencing the pending-convention register).

---

# 11. Certification Statement

A distributor that ships a VRE under the Vetra name states: the level (Section 2), the host triples, the profiles, the `ISA_REV` and `PROFILE_MASK`, and attaches the conformance report. A distribution that modifies the tree after the report (adds or removes modules, changes policy ceilings, patches natives) must not reuse the `BUILD_ID` and must publish its own report. The `release` file carries `BUILD_ID` precisely so that "which runtime is this" has one answer.

---

# 12. JRE-to-VRE Comparison

## 12.1 Component Comparison

| Concern | JRE | VRE |
| :--- | :--- | :--- |
| execution engine | HotSpot: interpreter, C1, C2 | VVM: Tier 1 (implemented), Tier 2 and Tier 3 JIT (design) |
| executable unit | `.class`, `.jar`, `jimage` | `.vmar` (one module), `.vlib` (library), container (design) |
| entry point | `Main-Class` + `main` | `entry_fn_id` of the header, `$main` |
| verification | bytecode verifier (split verifier with stack maps) | 13 ordered checks over the whole module, register kind lattice |
| standard library | `java.base` + `java.*` modules in `lib/modules` | 129 libraries in `lib/std/<family>/*.vlib` |
| module system | JPMS | `$std` + lock + package roots; module paths `a::b::c` |
| class path / module path | `-cp`, `--module-path` | `--module-path`, `--add-library`, lock |
| class loaders | boot, platform, app, custom | one resolver with ranked roots; no user-defined loaders (a plugin root and `$dynamic` replace them) |
| launcher | `java` | `vre` (and `vetra run`) |
| config | `conf/*.properties`, `java.security`, `JAVA_TOOL_OPTIONS` | `conf/*.yml` layers, `VETRA_RUNTIME_OPTIONS` |
| security policy | security manager (removed), policy files | capability policy with ceiling, sandbox profiles |
| certificates | `lib/security/cacerts` | `share/certs/ca-bundle.pem` |
| time-zone data | `tzdb.dat` | `share/tz` |
| locale data | CLDR in `jdk.localedata` | `share/locale` |
| native libs | `lib/*.so`, JNI | `lib/native/<triple>/`, `CALL_NATIVE` with capability classes |
| runtime image | `jlink` | profiles, `vre-trim` |
| class-data sharing | CDS/AppCDS | boot image, `HAS_PROFILE_DATA` hints |
| diagnostics | `jcmd`, JFR, `hs_err` | `vre info`, counters/metrics, agent, crash dump directory |
| embedding | JNI Invocation API, JVMCI/Graal `Context` | `libvre-host`, `Session` |
| installers | OS packages, vendor installers, SDKMAN | archives, packages, `vre-install`, `vetra runtime` |
| side by side | multiple `JAVA_HOME`s, `update-alternatives` | versioned homes, `current` link, front-door `vre` |
| versioning | feature releases, update releases | SemVer + `ISA_REV` + edition + `BUILD_ID` |
| licensing | GPL+CPE (OpenJDK), vendor licenses | Apache-2.0 with NOTICE |

## 12.2 Behavioral Differences That Matter

| Topic | JRE | VRE |
| :--- | :--- | :--- |
| memory model | managed heap with GC | one guest arena over `$vmem`; ownership-first design with a collector for `$shared` data (design); no heap tuning menu |
| class unloading | possible | never |
| lazy loading | default for classes | eager by default for imports, `$lazy` opt-in, plus shipped lazy library modules |
| verification off | removed | allowed only under signed/local policy |
| exceptions vs traps | exceptions | traps for machine faults; `$panic` and `Result` in the language |
| threads | OS threads | green fibers on carriers; worker pools |
| JIT code | any thread, writable-executable toggling hidden | W^X sealed publish |
| native crash | JVM crash and `hs_err` | crash is a defect; crash dump directory |
| determinism | not a goal | contract (deterministic mode, replay) |
| default sandbox | none (after security manager removal) | `$strict` unless granted |
| configuration changes at run time | mostly start-only flags, some manageable | start-only, live-tunable, policy-frozen classes |

## 12.3 Features the VRE Does Not Provide (With Reason)

| JRE feature | Why not |
| :--- | :--- |
| `-Xmx`-style heap and GC selection | no generational heap to tune; limits are arena/tier based |
| user class loaders | resolution order is fixed and auditable; plugins use rank-4 roots |
| class unloading | arena and replay contracts |
| dynamic bytecode weaving agents by default | the agent interface exists but is off by default and policy-gated |
| security manager | replaced by capability policy; there is no in-process permission-check API for arbitrary code |
| `jmod`/jar signing tools in the runtime | signing belongs to the VDK/packager |

## 12.4 Features the VRE Adds

| Feature | Detail |
| :--- | :--- |
| capability ceiling | restrict-only lower layers |
| deterministic mode | replayable runs |
| content-hash verified cache | never mtime-based |
| tier budgets over memory tiers | `limits.tier_budget` |
| hardware ECC and checkpointing | `hw.ecc`, `ckpt.*` |
| device add-ons | accelerator targets driven from the host runtime |
| per-module digest compatibility | explicit instead of implicit |

---

# 13. Implemented Versus Design Map of the VRE Set

| Item | Status |
| :--- | :--- |
| engine integer profile, verifier, container, `vmtool` tool, determinism, differential testing | IMPLEMENTED |
| launcher exit statuses `65`, `66`, `67`, trap `1` | IMPLEMENTED (tool) |
| unified CLI contract, environment variables, configuration layers | DOCUMENTED |
| `$std` never in the lock, `.vlib` per module, `--gc-modules` | DOCUMENTED (statement) |
| installed layout, boot image, `release`, `runtime.yml` | DESIGN |
| `vre` launcher, `vre-*` tools | DESIGN |
| runtime configuration files and policy files | DESIGN |
| profiles, `vre-trim`, side-by-side manager | DESIGN |
| hosting API | DESIGN, over the documented `Session` API |
| crash dump format | DESIGN |
| standard library in bytecode | DESIGN (needs compiler rungs beyond the integer profile) |
| conformance kit | DESIGN |
| JIT tiers, signed images, `$vmem` tiers, scheduler | DESIGN (VVM set) |

---

# 14. Cross-Document Conflicts and Gaps

Conflicts found while writing the set, with the resolution used:

| # | Sources | Conflict | Resolution |
| :-: | :--- | :--- | :--- |
| 1 | CLI exit-code table vs implemented tool | CLI reserves `64`-`78` and says `vetra` never emits them; the tool emits `65`, `66`, `67` | both kept, scoped per front door (launcher file) |
| 2 | CLI `vetra exec` vs `vmtool exec` | native binary only vs compile and run | `vre run` takes images only |
| 3 | `VETRA_HOME` meaning | toolchain root in CLI documents | runtime home is a separate concept `VETRA_RUNTIME_HOME` (`R6-VRE-01`) |
| 4 | module document `core`/`alloc`/`std` layers vs `docs/std` | layers proposed (`R2-A3-23`), not assigned per module | assignment in the shipped table (`R6-VRE-11`) |
| 5 | CLI `$VETRA_HOME/config.yml` vs this set's `conf/` | the CLI defines user and project layers only | `conf/` added as layer 1 below them; layers 2 to 6 are the CLI's |
| 6 | memory-safety document (generational GC) vs implemented bump arena | recorded as VVM conflict #1 | operator view documents arena sizing; collector is internal |
| 7 | image format: no container of containers | `.vlib` needs one | `R6-VRE-03` / `R6-VVM-04` |
| 8 | targets matrix has no BSD | BSD layout requested | reserved only (`R6-VRE-07`) |
| 9 | interpreter sandbox lists five classes | VRE needs `thr`, `tty`, `gpu`, `dev`, `clock`, `rng` groupings | `R6-VRE-05` |
| 10 | package manager has no runtime install | `vetra install` installs package binaries | runtime installer proposed (`R6-VRE-08`) |

Gaps (nothing to reconcile, nothing defined): runtime LTS window, EULA wording, CA-bundle source, locale/tz data formats, dump format, hosting C ABI, conformance kit definition.

---

# 15. Pending Convention Register

| Id | Topic | Owner file |
| :-- | :--- | :--- |
| R6-VRE-01 | runtime home variable and discovery order | layout, launcher |
| R6-VRE-02 | `vre` launcher spelling, runtime-only flags/variables, status overlap | launcher |
| R6-VRE-03 | `.vlib` container format | layout, module, shipped library |
| R6-VRE-04 | runtime configuration file names and keys (including `engine.host_aware`) | configuration, memory/security |
| R6-VRE-05 | capability groupings, policy file schemas, trust levels, superuser and agent policy | memory/security, shipped library |
| R6-VRE-06 | crash dump format, audit sink | memory/security |
| R6-VRE-07 | BSD targets and layouts | layout, install, slim/embedding |
| R6-VRE-08 | installer formats and tools (`vre-install`, `vetra runtime`, `vre-trim`, `AppBundler` payload) | install, slim/embedding |
| R6-VRE-09 | hosting API names, C ABI, host functions | slim/embedding |
| R6-VRE-10 | profile definitions and defaults, `$runtime_extra` | slim/embedding, memory/security |
| R6-VRE-11 | std layer names and loading-mode assignment | shipped library |
| R6-VRE-12 | run-time module search details, runtime range, binary index | module |
| R6-VRE-13 | certificate bundle source and cadence | layout, install |
| R6-VRE-14 | locale and time-zone data formats | layout, install |
| R6-VRE-15 | runtime conformance kit | this file |
| R6-VRE-16 | licensing wording beyond Apache-2.0, LTS windows, export notices | install |
| R6-VRE-17 | native library signature format | layout |
| R6-VRE-18 | DCVBF acceptance and `dcvbf.*` policy keys | launcher, configuration, security policy |

---

# 16. Cross-Links

[`1-runtime-contents-and-installed-layout.md`](1-runtime-contents-and-installed-layout.md) · [`2-launcher-command-line-and-environment.md`](2-launcher-command-line-and-environment.md) · [`5-runtime-configuration-system.md`](5-runtime-configuration-system.md) · [`3-module-discovery-resolution-and-versioning.md`](3-module-discovery-resolution-and-versioning.md) · [`4-standard-library-as-shipped.md`](4-standard-library-as-shipped.md) · [`6-memory-limits-security-policy-and-diagnostics.md`](6-memory-limits-security-policy-and-diagnostics.md) · [`7-installation-upgrade-and-distribution.md`](7-installation-upgrade-and-distribution.md) · [`8-slim-profiles-containers-and-embedding.md`](8-slim-profiles-containers-and-embedding.md) · [`../vvm/1-architecture-and-goals.md`](../vvm/1-architecture-and-goals.md) · [`../vvm/2-bytecode-and-vmar-image-format.md`](../vvm/2-bytecode-and-vmar-image-format.md) · [`../engines/testing-and-benchmarking.md`](../../engines/testing-and-benchmarking.md) · [`../vetra/targets.md`](../../vetra/targets.md)
