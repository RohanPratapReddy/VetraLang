# JDK-TO-VDK COMPARISON (KIT LAYOUT, TOOL-BY-TOOL TABLE, WORKFLOWS, BUILD AND PACKAGING)

- **NOTE**: This file maps the Java Development Kit to the Vetra Development Kit for readers who know Java: the kit as a product, every tool of the JDK `bin` directory and its Vetra counterpart, build tools (Maven, Gradle) and their Vetra counterparts, the development workflow, packaging, security and reproducibility, and the places where the two deliberately differ. It is a reading aid, not a normative specification; the normative content is in the other VDK files and in the documents they cite. JDK facts quoted are the commonly documented behaviours of recent OpenJDK releases; Vetra facts are quoted from the CLI, engine and convention documents and from the implemented slice.
- **NOTE (status marks)**: the right-hand columns use **IMPLEMENTED**, **DOCUMENTED** (specified, not built), **PLATFORM** (defined by this set), **PENDING** (undefined, with a `R6-VDK-nn` id of [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md) Section 9) and **none** (no counterpart by decision or by gap).
- **NOTE**: the VM-level comparison (JVM to VVM) is [`../vvm/15-jvm-comparison.md`](../vvm/15-jvm-comparison.md); the JRE comparison is [`../vre/9-conformance-testing-and-jre-comparison.md`](../vre/9-conformance-testing-and-jre-comparison.md). This file does not repeat them.

## Table of Contents

1. [Product-Level Mapping](#1-product-level-mapping)
2. [Layout of the Kit](#2-layout-of-the-kit)
3. [Tool-by-Tool Table](#3-tool-by-tool-table)
4. [Build Tools: Maven and Gradle](#4-build-tools-maven-and-gradle)
5. [Packaging and Distribution](#5-packaging-and-distribution)
6. [Development Workflow Comparison](#6-development-workflow-comparison)
7. [Compilation Model](#7-compilation-model)
8. [Debugging, Profiling and Monitoring](#8-debugging-profiling-and-monitoring)
9. [Testing](#9-testing)
10. [Security, Signing and Reproducibility](#10-security-signing-and-reproducibility)
11. [Versioning and Release Model](#11-versioning-and-release-model)
12. [Concepts With No Counterpart](#12-concepts-with-no-counterpart)
13. [Terminology Glossary](#13-terminology-glossary)
14. [Where Vetra Is Behind Java](#14-where-vetra-is-behind-java)
15. [Cross-Links](#15-cross-links)

---

# 1. Product-Level Mapping

| Java | Vetra | Notes |
| :--- | :--- | :--- |
| JDK | VDK | the VDK is the VRE plus the build tools; `VETRA_HOME` plays the role of a JDK `JAVA_HOME` |
| JRE (no longer shipped separately by default) | VRE | Vetra keeps the VRE as a first-class product: servers install only the runtime |
| JVM | VVM | register machine, deterministic Tier 1, capability classes in the image |
| `javac` | `vetrac`, `vetra build` | native code is the primary output; bytecode is the portable output |
| `java` | `vetra run`, `vetra exec`, `vvm`/`vre` launcher | native binaries run without any runtime |
| `.class` | `.vmar` module | one module per image |
| `.jar` | none yet | R6-VDK-16, R6-VVM-04 |
| `rt.jar`, `java.base` | `$std::*` library family | shipped twice in the kit: compile-time interfaces and run-time images |
| Maven Central | the registrar (registry protocol of the modules document) | sparse index, `.vpkg` archives |
| `pom.xml`, `build.gradle` | `registrar.pkg.yml`, `.vtramk` | declarative manifest plus an explicit build DAG |
| JShell | `vetra repl` | needs the interpreter engine (DESIGN) |
| JDK Flight Recorder | `vetra profile`, debug-engine telemetry | DESIGN |
| JVMTI, JDWP | the VVM agent interface, DAP | DESIGN; DAP is specified |
| HotSpot C1 and C2 | VVM Tier 2 and Tier 3 JIT | DESIGN |
| GraalVM native-image | `vetra build --emit=bin` | native AOT is the default output, not an extra product |

---

# 2. Layout of the Kit

| JDK directory | Content | VDK counterpart | Status |
| :--- | :--- | :--- | :-: |
| `bin/` | `java`, `javac`, `jar`, ... | `bin/` (`vetra`, `vetrac`, `vlink`, `vmtool`, external `vetra-*`) | PLATFORM |
| `conf/` | `security/java.security`, `logging.properties`, `net.properties` | `runtimes/<v>/conf/` of the bundled VRE (`vre.yml`, `limits.yml`, `logging.yml`, `modules.yml`, `policy/`), plus `config.yml` of the toolchain | PLATFORM |
| `include/` | JNI headers (`jni.h`) | `include/interfaces/` | PENDING (R6-VDK-03) |
| `jmods/` | JMOD files for `jlink` | none: the library is shipped as `.vlib` per module | PENDING (R6-VDK-16) |
| `lib/` | `modules` runtime image, `libjvm`, `src.zip`, `ct.sym` | `lib/std`, `lib/targets`, `lib/devices`, bundled runtime `lib/` | PLATFORM |
| `lib/src.zip` | platform sources for debuggers | `lib/std/sources/`; toolchain sources optional | PENDING (R6-VDK-04) |
| `legal/` | licenses | `legal/` | PLATFORM |
| `man/` | man pages | `share/docs`, `vetra --help`, `vetra explain`, completions | PLATFORM |
| `release` | key-value release file | `release`, `vdk.yml`, `release.sums` | PLATFORM |
| `demo/`, `sample/` (old) | examples | `share/samples/`, `share/templates/` | PLATFORM |

---

# 3. Tool-by-Tool Table

## 3.1 The JDK tools

| JDK tool | Role | Vetra tool | Status | Where |
| :--- | :--- | :--- | :-: | :--- |
| `javac` | compile | `vetrac compile`, `vetra build` | DOCUMENTED; levels 0 to 1c native IMPLEMENTED | file 3 |
| `java` | launch | `vetra run`, `vetra exec`; `vvm run`, `vre` | DOCUMENTED; `vmtool run` IMPLEMENTED | file 2 |
| `javadoc` | API documentation | `vetra doc` | DOCUMENTED | file 9 |
| `jar` | create archives | none yet | PENDING (R6-VDK-16) | file 4 |
| `jarsigner` | sign archives | `vetra seal` (sign or seal a build output), `vetra seal verify`; archive signing of `.vpkg` stays R6-VDK-14 | DESIGN (R7-SEAL-02); PENDING (R6-VDK-14) | Section 3.3, file 4 |
| `javap` | disassemble | `vmtool dis` (bytecode); `vetrac emit-asm`, `emit-ir` (native); `vetra vbf dis` (portable module) | IMPLEMENTED; DOCUMENTED; DESIGN for VBF | file 4, Section 3.3 |
| `jdb` | command-line debugger | `vetra debug`; `vmtool debug` for VM images | DOCUMENTED; IMPLEMENTED | file 7 |
| `jdeps` | dependency analysis | `vetra pkg tree`, `why`, `vetra metadata`, `vetrac compile --emit=deps` | DOCUMENTED | files 5, 6 |
| `jlink` | custom runtime image | none (the CLI documents list it as not provided); VRE `vre-trim` proposal | PENDING (R6-VDK-16) | file 6 |
| `jmod` | JMOD files | none for packaging (`.vlib` per module); `vetra vbf link` merges VBF modules (a `jmod`-like role) | PENDING (R6-VDK-16); DESIGN for `vbf link` | Section 3.3 |
| `jpackage` | native installers | none (the CLI documents list it as not provided) | PENDING (R6-VDK-16) | |
| `jshell` | REPL | `vetra repl` | DOCUMENTED (engine DESIGN) | file 2 |
| `jcmd` | diagnostic commands on a running JVM | `vetra checkpoint list`, `vetra debug --attach`, `vetra env`; VVM monitor commands | DOCUMENTED | file 7 |
| `jconsole`, `jvisualvm` (old) | monitoring UI | none: telemetry through `vetra profile` and the `$tc`/`$vmem` heatmaps | DOCUMENTED | file 7 |
| `jfr` | flight recorder tool | `vetra profile -o report.vprof`, `--trace=perfetto:`, `--flamegraph` | DOCUMENTED | file 7 |
| `jinfo` | JVM configuration | `vetra env`, `vetra version --verbose`, `vre info` | DOCUMENTED | file 2 |
| `jmap` | heap dump and histogram | `vetra profile --alloc --leaks`, `vetra debug` `vmem map`, `checkpoint inspect` | DOCUMENTED | file 7 |
| `jps` | list JVM processes | none; `vetra checkpoint list` lists tasks by id | PENDING | |
| `jstack` | thread dump | `vetra debug --attach` with `bt`, `routines`, `chans` | DOCUMENTED | file 7 |
| `jstat` | GC and JIT statistics | `vetra run --time`, `vetra profile --vmem-heatmap --tc-heatmap`, `vmtool run --counters` | DOCUMENTED; counters IMPLEMENTED | file 7 |
| `jstatd` | remote stat daemon | none | none | |
| `jhsdb` | serviceability agent, core analysis | `vetra debug --core core.vcore` | DOCUMENTED | file 7 |
| `jimage` | inspect the runtime image | `vre-verify`, `vre info`, `vmtool dis` | DOCUMENTED | VRE set |
| `jdeprscan` | scan for deprecated API | `vetra lint` (deprecation rules); `vetra check` | DOCUMENTED | file 9 |
| `jrunscript`, `jwebserver` | scripting shell, simple web server | none | none | |
| `keytool` | key and certificate store | the registry credential store (`vetra pkg login`), trust files of the VRE `policy/`; `vetra keys` and `vetra vc` for seal keys and certificates | DOCUMENTED; DESIGN for `keys`, `vc` | files 6, Section 3.3 |
| `serialver` | serialization identifiers | none (no Java-style serialization identity) | none | |
| `jarsigner` verification | verify signed archives | `vetra pkg verify --signatures`; `vetra seal verify` for sealed and signed outputs; image signature verification is a VVM matter (`.vmar` `SIG`, design of the seal set) | DOCUMENTED; DESIGN; PENDING | file 6, Section 3.3 |
| `jlink --list-modules`, `java --list-modules` | list modules | `vetrac print target-list` for targets; `vre list-modules` for runtime modules | DOCUMENTED | VRE set |
| `javac -processor` | annotation processing | decorators, `$comptime`, `$@derive` | DOCUMENTED | file 9 |
| `javac -Xlint` | lint warnings | `vetra lint`, `--warn/--deny` | DOCUMENTED | file 9 |
| `javac -d` | output directory | `-o`, `--emit`, `VETRA_TARGET_DIR` | DOCUMENTED | file 2 |
| `javac --release N` | target version | `$edition`, `$min_vetra`; `--target` selects a platform, not a language level | DOCUMENTED | file 6 |
| `javac -g` | debug info | `-C debuginfo=` | DOCUMENTED | file 4 |

## 3.2 Vetra tools without a JDK counterpart

| Vetra tool | What it does | Closest analogue elsewhere |
| :--- | :--- | :--- |
| `vetrac link`, `vlink` | the linker (the JDK has none for Java) | `ld`, `lld` |
| `vetra make` | the explicit build DAG | `make`, `ninja`, `bazel` |
| `vetra fmt` | canonical formatter | `gofmt`, `rustfmt` (the JDK has none built in) |
| `vetra check` | no-codegen check with audits | `cargo check` |
| `vetra fuzz` | coverage-guided fuzzing | `cargo fuzz`, `libFuzzer`; Jazzer for Java |
| `vetra bench` | micro-benchmarks with a regression gate | JMH (a separate project for Java) |
| `vetra translate` | foreign source to Vetra | `c2rust` |
| `vetra load_from checkpoint`, `vetra checkpoint` | hot checkpoint and resume, cross-ISA migration | CRaC, CRIU |
| `vetra bootstrap` | reproducible self-hosting check | GCC `make bootstrap`, Go `cmd/dist` |
| `vetra explain` | long diagnostic text | `rustc --explain` |
| sanitizers | `--sanitize=...` | `-fsanitize` (the JDK has none) |
| `vmtool canon`, `rehash`, `verify` | image normalization, checksum repair, verification | none in the JDK |

## 3.3 Analogues of the Platform Design Sets (VBF, Seal, VC, DCVBF)

The portable-bytecode, sealing, certificate and recovery tools (all **DESIGN**) against the JDK tools they resemble. The fit is partial in every row; the last column says where it ends.

| Vetra tool | JDK analogue | Where the analogy ends |
| :--- | :--- | :--- |
| `vetra vbf dis`, `inspect` | `javap` | VBF is target-independent MIR-level SSA with canonical form and a hash identity (`core_hash`); `javap` shows a stack bytecode and no integrity value |
| `vetra vbf link` | `jlink`, `jmod` | merges modules into one module (no runtime image, no module path trimming); the trimmed-runtime half of `jlink` stays R6-VDK-16 |
| `vetra vbf strip` | `jlink --strip-debug` | removes the strippable debug and profile sections with `core_hash` unchanged; refuses a DCVBF module |
| `vetra vbf lower`, `vre rematerialize` | `jaotc` (removed), GraalVM `native-image` | lowers a **verified portable module** to a native binary per target, on the build host or on the run host inside the seal agent; the JDK has no sealed redistribution |
| `vetra seal`, `seal verify` | `jarsigner`, `jarsigner -verify` | adds encryption to recipients, a signed manifest with rollback counter, scopes and an atomic rebuild transaction; a signature alone is the `sign` mode |
| `vetra keys` | `keytool -genkeypair`, `-list`, `-exportcert`, `-importcert` | one Ed25519 key per installation held by a protected agent; no private-key export command exists |
| `vetra vc` | `keytool -certreq`, `-gencert`, `-importcert`; `openssl x509` | the VC is a compact TLV certificate with scopes and recovery constraints, not X.509; no web PKI interoperability |
| `vetra dcvbf` | none (closest: ProGuard `retrace` mapping files, .NET PDBs) | encrypted source recovery bound to a certificate; the mapping files of other platforms are plaintext |

Sealing and signing are **off by default** in the kit; the JDK has no equivalent default because `jarsigner` is a post-build step the user chooses, which is also the model of `vetra seal <artifact>`.

---

# 4. Build Tools: Maven and Gradle

| Concern | Maven or Gradle | Vetra | Notes |
| :--- | :--- | :--- | :--- |
| project descriptor | `pom.xml`, `build.gradle(.kts)` | `registrar.pkg.yml` | YAML with `$`-sigiled keys |
| coordinates | `groupId:artifactId:version` | `scope/name` plus SemVer | names differing only by `-`, `_`, case are confusables |
| dependency scopes | compile, runtime, test, provided | normal, `--dev`, `--build`; `public: true\|false` | transitive dependencies are **not** visible without `public` |
| version resolution | nearest wins (Maven), highest wins (Gradle) | Minimal Version Selection | deterministic, linear, no solver |
| lock file | `gradle.lockfile` (optional) | `pkg.lock` always | one per workspace |
| multi-module | modules, `include()` | `$workspace` with `$members` | shared lock and artifact directory |
| BOM, dependency management | `dependencyManagement`, platforms | `$workspace_dependencies`, `$patch` | |
| lifecycle phases | validate, compile, test, package, verify, install, deploy | `check`, `build`, `test`, `pkg publish --dry-run`, `install`, `pkg publish` | no fixed phase pipeline; tasks are explicit |
| plug-ins | Maven plug-ins, Gradle plug-ins | `$build_dependencies` host plug-ins, external `vetra-*` subcommands | build scripts sandboxed |
| build cache | local and remote build cache | content-addressed local and remote cache with ECC | |
| daemon | Gradle daemon | none | a native driver, no warm VM |
| profiles | Maven `-P`, Gradle build types | `$profiles`, `--profile` | names conflict (R6-VDK-09) |
| toolchains | toolchains plug-in | `$mk_toolchain` with `$vetrac_version` | |
| repositories | repositories | `registries.<name>` with pinned keys | per-dependency `registry:` pin defends against dependency confusion |
| publishing | `mvn deploy`, `maven-publish` | `vetra pkg publish` | immutable, `yank` instead of delete, deterministic archive |
| reproducible builds | `project.build.outputTimestamp`, plug-in support | `--deterministic`, `SOURCE_DATE_EPOCH`, `--remap-path-prefix`, byte-identical outputs for equal inputs | a platform invariant, not a plug-in |
| dependency vulnerability scan | OWASP dependency-check | `vetra pkg audit` | OSV schema |
| SBOM | CycloneDX plug-in | `vetra pkg sbom` | proposal |

---

# 5. Packaging and Distribution

| Java | Vetra | State |
| :--- | :--- | :-: |
| fat or uber jar | native binary (`--emit=bin`), no runtime | DOCUMENTED |
| jar plus launcher script | `.vmar` plus the VM | single module IMPLEMENTED; manifest PENDING |
| modular runtime image (`jlink`) | trimmed runtime computation | PENDING (VRE `vre-trim`, R6-VDK-16) |
| native installer (`jpackage`) | none | PENDING |
| shared library for foreign callers | `--emit=cdylib` with C ABI exports | DOCUMENTED; header generation PENDING (R6-VDK-03) |
| Python extension | `--emit=wheel` | DOCUMENTED |
| Maven artifact | `.vpkg` | DOCUMENTED |
| container image | VRE container profile (slim, container, embedded) | DOCUMENTED (VRE set) |

---

# 6. Development Workflow Comparison

| Step | Java | Vetra |
| :--- | :--- | :--- |
| scaffold | `mvn archetype:generate`, `gradle init` | `vetra new --template=app\|lib\|baremetal\|ml_dl\|server\|workspace\|plugin` |
| compile | `javac`, `mvn compile` | `vetra build`, `vetrac compile` |
| run | `java -cp ... Main`, `java Main.java` | `vetra run`, `vetra exec` |
| test | `mvn test` | `vetra test` |
| benchmark | JMH | `vetra bench` |
| package | `jar`, `mvn package` | `vetra build --profile=$release`; `.vpkg` by `pkg publish` |
| document | `javadoc` | `vetra doc` |
| debug | `jdb`, IDE | `vetra debug`, `--dap` |
| profile | JFR, async-profiler | `vetra profile` |
| format | external plug-in | `vetra fmt` |
| lint | Checkstyle, SpotBugs, Error Prone | `vetra lint`, `vetra check` |
| publish | `mvn deploy` | `vetra pkg publish` |
| CI | Maven or Gradle in a CI file | the strict gate of five `vetra --json` steps; exit statuses `1`, `4`, `5`, `9`, `10` |
| reproduce | rebuild and compare (needs plug-in support) | `vetra make --verify-determinism`, `vetra bootstrap --verify-sha256` |
| REPL | JShell | `vetra repl` |
| hot reload | JVM class redefinition | not provided: `vetra run --watch` restarts |

---

# 7. Compilation Model

| Aspect | Java | Vetra |
| :--- | :--- | :--- |
| primary output | bytecode `.class` | native executable or library; `.vmar` as the portable alternative |
| compiler written in | Java | Vetra (self-hosting, seeded from assembly) |
| linking | at run time by class loaders | ahead of time by `vlink`; no class loaders |
| optimization | JIT at run time, `javac` does almost none | ahead-of-time pass pipeline `-O0..-O3`, LTO, PGO; JIT tiers on the VM path |
| intermediate form | bytecode | VIR (SSA with block parameters) |
| incremental | per class, build-tool dependent | function-level query graph with content hashes |
| cross-compilation | n/a (bytecode is portable) | `--target`, `--sysroot`, ten-target matrix; plus portable bytecode |
| macros and annotation processors | annotation processing | hygienic decorators, `$comptime`, `$@derive` |
| generics | erased | monomorphized |
| preprocessor | none | none (`@cfg` and `$import` instead) |
| undefined behaviour | none | none in safe code; `$unsafe` traps in `$dev` |
| diagnostics | text, `-Xdiags` | registry codes, JSON Lines, SARIF, fix-its |
| determinism | not guaranteed | required: same inputs give the same bytes |
| LLVM | not used | not used (LLVM-free back end) |

---

# 8. Debugging, Profiling and Monitoring

| Java | Vetra | Difference |
| :--- | :--- | :--- |
| JDWP, `jdb` | DAP, REPL; native engine channel; GDB RSP stub | a time-travel mode is built in |
| no reverse execution | `rstep`, `rcont`, `--record-to`, `--replay` | `vmtool debug` already has reverse execution on the VM |
| JFR | `vetra profile` (sampling, PMU, GPU, Big-O, heatmaps) | a Big-O fitter and `$vmem` tier heatmaps are Vetra-specific |
| heap dumps | `--alloc`, `--leaks`, `vmem map`, encrypted checkpoint | checkpoints are encrypted and never leave the host controller |
| JMX | none | telemetry through `$tc` and `$vmem` counters |
| attach API | `vetra debug --attach` | same-user or `CAP_SYS_PTRACE` equivalent |
| core dumps | `.vcore`, `--core-on-abort` | |
| sanitizers | none | address, undefined, thread, memory, leak, `vmem`, control-flow and tag-based |

---

# 9. Testing

| Java | Vetra |
| :--- | :--- |
| JUnit, TestNG | `$test` items, `vetra test` |
| Mockito | `@mock` trait doubles |
| JMH | `$bench`, `vetra bench` with Mann-Whitney change detection and baselines |
| Jazzer | `$fuzz`, `vetra fuzz` |
| jqwik | property tests with integrated shrinking |
| Approvals, snapshot tests | `assert_snapshot` with redaction |
| JaCoCo, PIT | `--coverage`, `--mutate` |
| formal verification (KeY, OpenJML, external) | `$verify` with an SMT solver as an external process |
| Surefire reports | JUnit XML, TAP, SARIF, JSON Lines |
| `@Disabled`, `@Timeout`, `@Tag` | `@ignore`, `@timeout`, `@tags` (proposals) |

---

# 10. Security, Signing and Reproducibility

| Aspect | Java | Vetra |
| :--- | :--- | :--- |
| code signing | `jarsigner`, `keytool` | image `SIG` section designed by the seal set and not yet accepted by the implemented VVM (R6-VVM-06); sealed and signed outputs through `vetra seal`, keys and certificates through `vetra keys` and `vetra vc` (DESIGN, Section 3.3); package publisher signatures (ed25519) and a transparency log are DOCUMENTED |
| verify before run | the bytecode verifier | the 13-check verifier; there is no way to disable it |
| security manager | deprecated | capability classes in the image and a policy in the VRE |
| supply chain | checksums, Sigstore support in tools | lock hashes, per-dependency registry pins, confusable-name rejection, archive-extraction hardening, audit, SBOM |
| reproducible toolchain | OpenJDK builds are not required to be bit-identical | `sha256(stage2) == sha256(stage3)` on both ISAs plus DDC are release gates |
| trusting trust | not addressed | DDC and an assembly seed with an optional `hex0` anchor |
| build sandbox | none by default | hermetic rule execution, `--sandbox=strict` |

---

# 11. Versioning and Release Model

| Aspect | Java | Vetra |
| :--- | :--- | :--- |
| platform version | feature release number | a **platform version** naming a tested triple of VVM, VRE and VDK versions (PENDING R6-VVM-05) |
| language version | `--release N` | `$edition` (a year string) and `$min_vetra` |
| image version | class file major and minor | `isa_rev` and `profile_mask` |
| release cadence | six months, LTS | not defined (R6-VDK-11) |
| compatibility | binary compatibility of the platform | an image runs on a VVM of the same or higher `isa_rev` with the same profile bits |
| deprecation | `@Deprecated(forRemoval)` | deprecation policy PENDING (R6-VVM-05) |

Detail: [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md).

---

# 12. Concepts With No Counterpart

| Vetra concept | Java | Note |
| :--- | :--- | :--- |
| `$vmem` six-tier unified memory with logical addresses | none | tools expose tiers (`vmem map`, `--tier-budget`) |
| hot checkpoint and cross-ISA resume | CRaC (limited) | encrypted, TTL-bound slots |
| time-travel debugging built into the debugger | none | |
| `$stmac` state machines checked by the compiler (`E4001`) | none | linted and visualized by tools |
| flowchart to `$pl` and `$ppl` code generation | none | rule-book specified |
| deterministic builds as an invariant | optional | enforced by gates |
| accelerator targets in the same compiler | none | PTX, HSACO, SPIR-V, TPU-Bin, NEFF |
| ownership and borrow checking | none | `E0382`, `E0502` |
| sanitizer family | none | |
| Big-O fitting in the profiler | none | |

---

# 13. Terminology Glossary

| Java term | Vetra term |
| :--- | :--- |
| class path, module path | module path (VRE), `--module-path`, `--extern` |
| `JAVA_HOME` | `VETRA_HOME`, `VETRA_RUNTIME_HOME` |
| javac `-d`, `-cp` | `-o`, `--module-path` |
| artifact | package, `.vpkg`, image |
| Maven repository | registry (the registrar) |
| `pom.xml` | `registrar.pkg.yml` |
| profile (Maven) | profile (`$dev`, `$release`, ...) |
| JDK release | VDK version inside a platform version |
| boot JDK | Stage-0 seed and the previous verified `vetrac` |

---

# 14. Where Vetra Is Behind Java

An honest list of what the JDK has that the VDK does not have yet (specified or not):

| JDK capability | State in the VDK |
| :--- | :--- |
| a working toolchain for the full language | bootstrap compiler for levels 0 to 1c only; no CLI binary |
| `jar`, `jlink`, `jpackage` | not specified |
| IDE and language-server ecosystem | diagnostics and DAP only |
| a standard library written and tested | none of the 129 modules exists |
| a production JIT and GC | DESIGN; Tier 1 integer profile implemented |
| mature profiling tools | DESIGN |
| a published release train and long-term support | PENDING |
| signed artifacts | PENDING |

---

# 15. Cross-Links

[`1-contents-and-installed-layout.md`](1-contents-and-installed-layout.md) · [`2-tool-catalog-and-command-line-reference.md`](2-tool-catalog-and-command-line-reference.md) · [`11-development-workflow-and-editor-integration.md`](11-development-workflow-and-editor-integration.md) · [`15-versioning-compatibility-and-conformance.md`](15-versioning-compatibility-and-conformance.md) · [`../1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md) · [`../vvm/15-jvm-comparison.md`](../vvm/15-jvm-comparison.md) · [`../vre/9-conformance-testing-and-jre-comparison.md`](../vre/9-conformance-testing-and-jre-comparison.md)


---

## ADDENDUM (add-only): UNIFIED COMPUTE AND MEMORY

Unlike the JDK, which hides devices behind libraries, the platform schedules CPU and accelerator work and data placement in the runtime itself (docs 32, 31).

Set: [`30`](../vvm/30-unified-compute-and-memory-backend-targets.md) targets · [`31`](../vvm/31-unified-compute-and-memory-model.md) memory · [`32`](../vvm/32-unified-compute-and-memory-scheduler.md) scheduler · [`33`](../vvm/33-unified-compute-and-memory-command-routing.md) commands, state machines, errors `E9900..E9979` (PENDING owner confirmation) · [`34`](../vvm/34-unified-compute-and-memory-worked-example.md) example · [`35`](../vvm/35-unified-compute-and-memory-gaps.md) gaps. Status: DESIGN.
