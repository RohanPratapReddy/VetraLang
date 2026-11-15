# JVM-TO-VVM COMPARISON

- **NOTE**: This file maps every major concept of the Java Virtual Machine to its VVM counterpart, and states where the two deliberately differ. It is a reading aid for people who know Java, not a normative specification; the normative content is in the other files in `vvm/`. JVM facts quoted are the commonly documented behaviours of HotSpot and the JVM specification; Vetra facts are quoted from the engine documents and the implemented slice.
- **NOTE (status marks)**: the right-hand column states **IMPLEMENTED**, **DESIGN** or **none** (no counterpart by decision).
- **NOTE**: product-level mapping (JRE to VRE, JDK to VDK) is in [`1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md).

## Table of Contents

1. [Architecture Mapping](#1-architecture-mapping)
2. [Image and Class-File Mapping](#2-image-and-class-file-mapping)
3. [Instruction Set Comparison](#3-instruction-set-comparison)
4. [Loading, Linking, Verification, Initialization](#4-loading-linking-verification-initialization)
5. [Execution and JIT](#5-execution-and-jit)
6. [Memory](#6-memory)
7. [Threads and Concurrency](#7-threads-and-concurrency)
8. [Native Interface](#8-native-interface)
9. [Exceptions and Errors](#9-exceptions-and-errors)
10. [Security](#10-security)
11. [Tooling](#11-tooling)
12. [Launcher, Options, Environment](#12-launcher-options-environment)
13. [Versioning and Conformance](#13-versioning-and-conformance)
14. [Concepts With No Counterpart](#14-concepts-with-no-counterpart)
15. [Terminology Glossary](#15-terminology-glossary)
16. [Cross-Links](#16-cross-links)

---

# 1. Architecture Mapping

| JVM concept | VVM counterpart | Status |
| :--- | :--- | :-: |
| Java Virtual Machine | VVM | IMPLEMENTED (integer profile) |
| Java Runtime Environment | VRE | see `vre/` |
| Java Development Kit | VDK | see `vdk/` |
| class loader subsystem | loader plus linker; no user-visible loader objects | IMPLEMENTED (single module) |
| bytecode verifier | 13-check verifier | IMPLEMENTED |
| runtime data areas (heap, method area, stacks, PC registers) | guest arena (data, globals, heap, register stack) plus control stack; `$vmem` tiers in design | IMPLEMENTED / DESIGN |
| execution engine (interpreter, JIT, GC) | Tier 1 machine, Tier 2/3 JIT, collector only for `$shared` | IMPLEMENTED / DESIGN |
| native method interface (JNI) | `CALL_NATIVE` plus `$translate` bridge | IMPLEMENTED / DESIGN |
| JVMTI, JDWP, JFR | agent interface, `DebugSession`, sampling | DESIGN (hooks implemented) |
| HotSpot tiered compilation (C1, C2) | Tier 2 copy-and-patch, Tier 3 sea-of-nodes | DESIGN |
| GraalVM Truffle AST interpreter | Tier 0 AST/VIR evaluator | DESIGN |
| CDS, AppCDS | `.vmar` with profile data and verification cache | DESIGN |
| JShell | REPL over `Session` | DESIGN |

---

# 2. Image and Class-File Mapping

| Java | VVM | Note |
| :--- | :--- | :--- |
| `.class` file | `.vmar` module | one module holds many functions; a class file holds one class |
| magic `0xCAFEBABE` | magic `56 4D 41 52 0D 0A 1A 00` | the VVM magic detects text-mode corruption (PNG-style) |
| minor and major version | `isa_rev` and `profile_mask` | single integer plus feature bits |
| constant pool | `CONSTS` fixed 16-byte records plus `STRTAB` and `DATA` | no symbolic references to classes in the integer profile |
| `Code` attribute | function body in `CODE` plus `FUNCS` entry | 16-byte aligned |
| `max_locals`, `max_stack` | `nregs` (registers) | register machine, no operand stack |
| `LineNumberTable` | `LINES` | delta-encoded |
| `LocalVariableTable` | `DBGSCOPE` | opaque today |
| `StackMapTable` | the verifier recomputes typestate; `REFMAP` is checked equal | no producer-supplied type frames |
| exception table | `EXC` | per function, nested ranges |
| `SourceFile` | `SRC` (optional) | opaque today |
| `.jar` | none yet (R6-VVM-04) | module path and manifest pending |
| `jlink` runtime image | none yet | pending |
| `jarsigner` | `SIG` section | rejected by the implemented build |

---

# 3. Instruction Set Comparison

| Aspect | JVM | VVM |
| :--- | :--- | :--- |
| model | stack machine | register machine |
| instruction width | variable (1 to many bytes) | fixed 32-bit words (`ABC`, `ABx`, `Ax`) plus extension words |
| opcode space | 256 slots, about 200 defined | 256 slots, 133 defined rows in revision 1 |
| operand types | typed opcodes (`iadd`, `ladd`, `fadd`, `dadd`) | untagged 64-bit registers; opcode names carry the type (`ADD_I64`); kinds tracked by the verifier |
| widening | `wide` prefix for locals above 255 | `WIDE` prefix for registers above 254 (16-bit fields) |
| invocation | `invokevirtual`, `invokespecial`, `invokestatic`, `invokeinterface`, `invokedynamic` | `CALL_DIRECT` (P0), `CALL_INDIR`, `CALL_METHOD`, `TAILCALL`, `CALL_NATIVE`; closures via `CLOSURE_NEW` (P1) |
| argument passing | operand-stack pop and push | overlapping call windows, zero copy |
| branches | compare-and-branch pairs, `tableswitch`, `lookupswitch` | `JMP`, `JMP_COND`, fused `CMP_*_JMP`, `SWITCH_TABLE` (P1) |
| object creation | `new`, `newarray` | `NEW_STRUCT`, `NEW_CLS` (P1), `ALLOC` (P1), `VALLOC` (P2) |
| field access | `getfield`, `putfield` with constant-pool refs | `GETFIELD`, `SETFIELD` with inline caches (P1); integer profile uses indexed memory access |
| exceptions | `athrow` | `PANIC` (P1), traps |
| synchronization | `monitorenter`, `monitorexit` | none; atomics and fences (P2) |
| arithmetic overflow | wraps silently | wraps in P0; checked forms `ADD_I64_CHK` etc. (P1) |
| division by zero | `ArithmeticException` | trap `div0` |
| shift count | masked to 5 or 6 bits | masked to 6 bits; trap in `CHECKED` functions |
| floating point | `fadd`, `dadd`, strictfp history | PF profile rows, bit-identical across tiers |
| safepoints | implicit at back edges and returns | explicit `SAFEPOINT` and `OSR_ENTRY` markers |
| internal opcodes | quickened bytecodes inside HotSpot only | `0xD0..0xD7`, `BKPT`: never legal in an image |
| illegal opcode | `breakpoint 0xCA`, `impdep1/2` reserved | `ILLEGAL 0xFE` always traps |
| tensors, vectors, polynomials | none (Vector API in library) | P2 opcodes (`TENSOR_GEMM`, `VEC_ADD_F32X8`, `POLY_DIV`) |
| state machines, pipelines, channels | none | P2 opcodes |

---

# 4. Loading, Linking, Verification, Initialization

| JVM phase | VVM phase | Difference |
| :--- | :--- | :--- |
| loading | load (container parse) | no class-name based lookup; modules by path |
| verification (type-inference or StackMapTable) | 13 ordered checks | the producer supplies no proof; the verifier computes it; the reference maps are *checked*, not trusted |
| preparation | initialization step 3 (globals laid out) | data-initialized globals |
| resolution | link | eager in the closed module |
| initialization (`<clinit>`) | none in the integer profile; optional initializer (R6-VVM-12) | no implicit class-initialization semantics and no initialization-order hazards |
| lazy loading | not provided | closed module |
| class unloading | session release | no loader-bound unloading |
| `-Xverify:none` | none | the verifier cannot be disabled |

---

# 5. Execution and JIT

| Topic | HotSpot | VVM design |
| :--- | :--- | :--- |
| interpreter | template interpreter (generated assembly) | Tier 1: decision tree today; direct-threaded or tail-call-threaded target |
| tiers | levels 0 to 4 (interpreter, C1 variants, C2) | Tier 0 AST, Tier 1 bytecode, Tier 2 copy-and-patch, Tier 3 sea-of-nodes |
| thresholds | `Tier3InvocationThreshold=200`, `Tier4InvocationThreshold=5000`, back-edge `Tier4BackEdgeThreshold=40000` | `heat > 10`, `>= 1000`, `>= 10000` with `heat = invocations + 8 * back_edges` |
| profiling | interpreter and C1 collect MDO profiles | counters on every execution, feedback vectors, 1-in-8 sampling above 10x |
| OSR | yes | yes, at `OSR_ENTRY` back-edge markers with a verified `OSRMAP` |
| deoptimization | uncommon traps with debug info | guards with scope descriptors; resume at the failing instruction in Tier 1 |
| compile threads | C1 and C2 compiler threads | background JIT workers; the executing routine never waits |
| code cache | `-XX:ReservedCodeCacheSize`, segmented | `$code_cache` default 128 MB, hot, warm and cold-stub segments |
| W^X | `MAP_JIT` on macOS, otherwise RWX-style pages | strict W^X everywhere, `memfd` dual mapping on Linux |
| inline caches | monomorphic, bimorphic, megamorphic | `MONO`, `POLY` (up to 4), `MEGA` with epoch invalidation |
| inlining | `MaxInlineSize=35`, `FreqInlineSize=325` | same numbers: 35 bytes hot, 325 bytes frequent, depth 4 |
| escape analysis | C2 | Tier 3 with virtual objects rematerialized at deopt |
| vectorization | C2 superword, Vector API | Tier 3 auto-vectorization, AVX2, AVX-512, NEON, SVE |
| AOT | GraalVM Native Image, Leyden | the compilation engine produces native code from the same front end |
| warm-up persistence | CDS archives, JIT caches (Leyden) | profile data section, verification cache |
| `-Xint` | interpreter only | bytecode only mode |
| determinism | none | Tier 1 deterministic by construction; deterministic tiering mode for tests |

---

# 6. Memory

| Topic | JVM | VVM |
| :--- | :--- | :--- |
| address space | managed heap, off-heap via `Unsafe`, direct buffers | guest arena (implemented); `$vmem` six tiers with logical coordinates (design) |
| allocation | `new`, TLABs | ownership-based allocation; bump arena; typed `$vmem` API |
| reclamation | tracing GC for everything | compile-time ownership first (more than 90 percent), precise generational collector only for `$shared` graphs |
| collector choices | Serial, Parallel, G1, ZGC, Shenandoah | one design (nursery plus old, concurrent mark-compact) for `$shared` arenas |
| pause target | `-XX:MaxGCPauseMillis`, ZGC under 1 ms | `$gc_pause_target_us` default 200 microseconds (root hand-off only) |
| compaction | region evacuation; ZGC and Shenandoah with load barriers | concurrent `$dfrag` through address translation, no load barrier |
| barriers | card marking, SATB, load barriers | card marking and SATB only while marking |
| references | strong, soft, weak, phantom | `$ref`, `$mut_ref`, `Shared[T]`, `Weak[T]` |
| finalization | `finalize` (deprecated), `Cleaner` | deterministic `$drop`; resurrection-free finalizer lane for `$shared` |
| null | `null` references | no null in safe code; the null page traps for raw pointers |
| out-of-memory | `OutOfMemoryError` | allocation `Err` of the task; `ERR_INTERP_MEMORY_LIMIT` in sessions |
| memory model | JMM | ownership proves race freedom; atomics and fences |
| stack | thread stacks, `-Xss` | register stack plus control stack; routine stacks from slabs |
| bounds checks | array bounds exceptions | every guest access checked; hoisted by the JIT |
| relocation | moving collectors | translation tables with epoch; logical coordinates invariant |
| ECC and checkpoint | none | scrubbing, ECC failover, hot checkpoint (design) |
| heap flags | `-Xmx`, `-Xms`, many `-XX` | none; `--arena-mb`, `--vmem-limit`, tier budgets |

---

# 7. Threads and Concurrency

| Java | VVM |
| :--- | :--- |
| `Thread`, platform threads | worker threads (carriers) hidden from programs |
| virtual threads | routines on green fibers (the default) |
| `synchronized`, monitors | none; ownership, channels, `$atomic[T]`, library mutex |
| `java.util.concurrent` | `$std` concurrency library; `$chan`, `$select`, `$pl` |
| `Future`, `CompletableFuture` | `$handle[T]` and `await` |
| thread priority | `$tc` lanes `$p0`, `$p1`, `$p2` with weights |
| `ForkJoinPool` work stealing | Chase-Lev deques with hierarchical stealing |
| memory visibility | ownership and atomics |
| no global lock | no GIL (contrast with CPython) |

Details: [`7-threading-async-pipelines-and-scheduling.md`](7-threading-async-pipelines-and-scheduling.md).

---

# 8. Native Interface

| JNI and Panama | VVM |
| :--- | :--- |
| `native` methods resolved by name | native descriptors by id against a host table |
| `JNIEnv` function table | closed table of natives; no host pointers in guest registers |
| direct byte buffers | guest addresses translated after a range check |
| Panama FFM downcalls and upcalls | `$translate: true` imports through a trampoline; typed `$unsafe` FFI handles |
| unrestricted native code | capability classes checked at load and at call |
| crash on native bug | foreign code can fail only itself; process isolation of compiler children |

---

# 9. Exceptions and Errors

| Java | VVM |
| :--- | :--- |
| `Throwable` hierarchy | `Result[T, E]`, panics, traps |
| checked exceptions | `Result` in the signature |
| `try/catch/finally` | `$try`, `$recover`, `$defer`, `$drop` |
| `StackOverflowError` | `ERR_INTERP_STACK_DEPTH`, trap `stack_depth` |
| `OutOfMemoryError` | allocation errors, `ERR_INTERP_MEMORY_LIMIT` |
| `VerifyError` | `ERR_INTERP_BYTECODE_VERIFY` with payload |
| `ArithmeticException` | trap `div0`, `overflow` |
| stack traces | `LINES`-based traces; inlined frames expanded through scope descriptors |
| uncaught exception exit code 1 | trap exit status 1; panic with abort strategy 134 |

---

# 10. Security

| Java | VVM |
| :--- | :--- |
| bytecode verifier | verifier with recomputed maps |
| `SecurityManager` (removed path) | capability classes and sessions |
| module system, strong encapsulation | tenants and sessions; ownership |
| signed JARs | signature chain (design) |
| sandbox for applets (historic) | reduced-trust sessions |
| JIT security | strict W^X, constant blinding, layout randomization, landing pads |
| `Unsafe` | `$unsafe` blocks with `$safety:` audit strings |

---

# 11. Tooling

| Java | VVM |
| :--- | :--- |
| `javac` | VDK compiler |
| `javap` | `dis` |
| `jar`, `jlink`, `jpackage` | VDK packager (design) |
| `jdb`, JDWP | `vmtool debug` monitor; `DebugSession`; DAP |
| JFR, JMC | sampling profiler and counters |
| `jcmd`, `jstack`, `jmap` | agent interface queries and dumps |
| `jshell` | REPL |
| JUnit, JMH | `$test`, `$bench`, `$fuzz` |
| `jlink --add-modules` runtime image | VRE image (design) |

---

# 12. Launcher, Options, Environment

See [`12-launcher-command-line-and-environment.md`](12-launcher-command-line-and-environment.md) Section 14 for the option-by-option table.

---

# 13. Versioning and Conformance

| Java | VVM |
| :--- | :--- |
| JVM specification editions | the VVM set plus engine documents |
| TCK | VVM conformance suite (proposed) |
| class-file versioning | `isa_rev` plus profiles |
| `UnsupportedClassVersionError` | header-check rejection |
| LTS releases | not defined (R6-VVM-05) |

---

# 14. Concepts With No Counterpart

| Java concept | Why the VVM has none |
| :--- | :--- |
| reflection over classes at run time | no run-time class objects in the integer profile; meta-programming is compile time (`$cmplreval`) and session-level evaluation |
| class loaders as objects | modules resolved by the VRE |
| object headers and identity hash codes | values are untagged; ownership gives identity by address within the arena |
| `Object.wait`/`notify` | channels and handles |
| `finalize` | `$drop` |
| `sun.misc.Unsafe` global escape | `$unsafe` with audit |
| JNI global references | handles with ownership |
| `System.exit` hooks (shutdown hooks) | supervisors and `$defer` at routine level (library) |
| bytecode instrumentation agents rewriting classes | not provided; the debugger patches only through its own engine |

And the reverse: concepts the VVM has that Java lacks: time-travel debugging built into the machine, single-slot checkpoints with AEAD, tiered `$vmem`, a deterministic mode, capability classes in the image, tensor and state-machine opcodes.

---

# 15. Terminology Glossary

| Java term | Vetra term |
| :--- | :--- |
| JVM | VVM |
| JRE | VRE |
| JDK | VDK |
| bytecode | bytecode (registers, 32-bit words) |
| class file | `.vmar` module |
| JAR | none yet |
| classpath, module path | module path (VRE) |
| heap | arena, `$vmem` |
| GC | `$gc` for `$shared` only |
| JIT | Tier 2 and Tier 3 |
| `main` | entry function |
| native method | native descriptor, `CALL_NATIVE` |
| JVMTI | agent interface |
| exception | trap, panic, `Result` error |

---

# 16. Cross-Links

[`1-platform-overview-and-layering.md`](../1-platform-overview-and-layering.md) · [`1-architecture-and-goals.md`](1-architecture-and-goals.md) · [`3-instruction-set-reference.md`](3-instruction-set-reference.md) · [`6-memory-model-vmem-heap-stacks-and-safety.md`](6-memory-model-vmem-heap-stacks-and-safety.md) · [`0-index.md`](../0-index.md)
