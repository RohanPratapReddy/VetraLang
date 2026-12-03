# SCOPE, DECISIONS AND STATUS

- **NOTE**: Status **DESIGN**. Every decision below was taken as a default without asking the owner (documentation task of 2026-12-03). Each has an id `JD-nn` so that one place changes it; the questions they raise are in [`18-requirements-ledger-and-open-questions.md`](18-requirements-ledger-and-open-questions.md).

## 1. Goal

A Java program (source or compiled classes) is converted into an ordinary VBF module whose behaviour equals the behaviour the JLS and JVMS give the program, for the supported subset, **without a Java virtual machine at run time**. Everything outside the subset is refused with a named diagnostic before any module is written. There is no partial success, no silent change of meaning and no fallback to another mode (engine Part 24).

"Behaviour equals" means: the same values, the same output bytes of the mapped output operations, the same exception types propagated to the same handlers, the same class initialization order, and executions permitted by the Java memory model. It does **not** cover timing, garbage collection moments, identity hash values, stack trace contents, or thread scheduling order; the full list of observable differences is Section 4.

## 2. Terms

| Term | Meaning |
| :--- | :--- |
| unit | the Vetra translation unit that contains Java blocks, or a whole-program Java translation |
| class set | all classes and interfaces available to the unit (closed world) |
| platform surface | the `java.*` types and members the engine maps ([`13-standard-library-mapping.md`](13-standard-library-mapping.md)) |
| lowered | represented as VBF operations and runtime-support imports |
| refused | rejected at translation time with a `PolyglotError` member |
| runtime support | the closed set `frt_java_*` of native imports (namespace `0x46525404`) and the Vetra-written library parts linked into the module |
| level | L0 `abi_stub`, L1 `typed_core`, L2 `runtime_assisted`, L3 `sealed_payload` (engine Section 23.1) |

## 3. Decisions taken by default

| Id | Decision | Reason |
| :--- | :--- | :--- |
| JD-01 | The **primary lowering input is the verified class file**. Source is the primary user-facing form; it is compiled to class files by the pinned `javac` and then takes the same path as binary input. | the class file is a small, precisely specified, typed form; `javac` already performs lexing, parsing, attribution, definite assignment, desugaring and constant folding exactly as the JLS requires; libraries often exist only as JARs |
| JD-02 | The class-file reader and verifier are written in Vetra inside the engine. `javap` is used only as a test oracle; its text output is never parsed by the engine. | text output of a tool is not a stable format; the owner rule requires product code in `.vtra` |
| JD-03 | An own Java source front end is **not** part of the first build. Its requirements are recorded ([`2-input-forms-and-front-end.md`](2-input-forms-and-front-end.md) Section 6). | duplicating `javac` semantics is a large effort with no gain for lowering |
| JD-04 | Baseline Java SE 27, class file major up to 71. Source dialect is a feature release from 21 to 27 chosen by `$dialect`, default the pinned `javac` release. Binary dependencies may have major 52 to the dialect's major. Preview class files (minor 65535) are refused unless the block says `$preview <- allow`, which is accepted only in `$dev`. | the engine requires a JDK of at least 21; vendored libraries are commonly older; JVMS 4.1 forbids loading preview files of other releases |
| JD-05 | **No JVM at run time** in `native_transpile`. The `java_vm` provider is used only for an explicit `$mode: vm_bridge`, which is `experimental`, off by default, never chosen automatically and never a fallback. Descriptor imports of the older registry languages keep the "no JVM bridge" wording of engine Section 18. | reconciles engine Section 26.4 with Sections 4.1, 7.2 and 18.1; see OQ-J01 |
| JD-06 | **Closed world**: every class that can be referenced at run time is known at translation time. No class is loaded, defined or redefined at run time. | engine rule 6 of Section 23.1, PGX-2, PGX-3 |
| JD-07 | Java semantics are made explicit with ordinary operations. A condition that Java turns into an exception is tested by a **branch to a throw path**; the trapping operations `bounds` and `trap.if` are not used where Java would throw, because a trap cannot be caught. | `catch (ArrayIndexOutOfBoundsException e)` must work, and a caller may catch what the callee does not |
| JD-08 | Garbage collection by a precise collector over a Java arena in `$vmem`; roots are published through **explicit shadow root frames** built from ordinary VBF operations, so no new section is required. | VBF has no reference maps (Section 6) |
| JD-09 | Heap accesses of possibly shared fields and elements are lowered to atomic operations (`relaxed` for primitives, `acquire` loads and `release` or `relaxed` stores for references as specified in [`10-concurrency-and-memory-model.md`](10-concurrency-and-memory-model.md)); objects proven thread-confined use plain accesses. | a data race on a plain VBF access is a program error, while the Java memory model gives racy programs defined behaviour |
| JD-10 | JLS class initialization order is preserved with explicit guards. Initializers of a **whole-program** Java translation run lazily as the JLS says; inside a **fused block** the init phase of engine Section 21.6 triggers the exported classes first. | correct Java behaviour; engine PGX-11 stays true for fused blocks; see OQ-J04 |
| JD-11 | The `invokedynamic` and dynamic-constant bootstraps accepted are a closed list ([`11-invokedynamic-reflection-modules-and-patterns.md`](11-invokedynamic-reflection-modules-and-patterns.md) Section 2) that adds the record, pattern-switch and constant bootstraps to the two named by engine Section 26.4.1. | `javac` emits them for records and `switch` patterns (real, [`17-worked-examples.md`](17-worked-examples.md)) |
| JD-12 | Reflection is refused except **closed static class facts** that become constants (class literals, `getClass` identity, name and `isInstance`, enum constant listing, record accessors called statically). | PGX-2; VBF 32 Section 9 permits compiled constants |
| JD-13 | The platform surface is **implemented in Vetra** (or mapped to `$std` operations) and bound by a mapping table. OpenJDK class files and sources are not translated into user modules. | owner rule that code is built from the documents in `.vtra`; avoids carrying another project's license into every module; see OQ-J03 |
| JD-14 | `javac` runs with annotation processing disabled. Programs that need generated sources must vendor the generated files. | PGX-1 |
| JD-15 | New diagnostics use offsets `E1-1060..E1-1079` of `PolyglotError`, leaving `E1-1040..E1-1059` free for the C and C++ lowering. | sibling documents must not collide |
| JD-16 | Every lowered item is defined as **unified 64-bit words** (`[classifier:8 \| header:24 \| payload:32]`): existing registry words where the meaning matches, proposals in the Java sub-range otherwise. The compact `FLOW` bytes encode the same instructions. | owner rule of 2026-12-03 ([`19-unified-64-bit-words.md`](19-unified-64-bit-words.md)) |

## 4. Observable differences from a JVM

| Item | JVM | Lowered module |
| :--- | :--- | :--- |
| stack traces | frames, file and line | not captured: `getStackTrace` returns an empty array, `printStackTrace` prints the class name, message and causes only (no stack walking by name) |
| `StackOverflowError` | catchable | stack exhaustion is the VVM `stack_depth` trap, not catchable (gap `JG-05`) |
| identity hash codes and `Object.toString` | implementation values | a per-process allocation sequence number mixed by a fixed function; reproducible in a deterministic single-worker run |
| `System.gc`, GC notifications, memory beans | present | `System.gc` is a hint; management beans refused |
| `finalize()` | deprecated for removal, may run | never invoked (engine rule); a class that overrides it gets a warning, and an error under `$strict` |
| thread scheduling, priorities, daemon timing | JVM and OS | Vetra scheduler; priorities map to lanes as hints |
| `System.exit`, `Runtime.halt` | terminate the VM | refused in a fused block; in a whole-program translation `System.exit` runs shutdown hooks and returns the status from the entry function; `halt` refused |
| `OutOfMemoryError` | thrown | thrown by `frt_java_new` when the arena limit is reached; no recovery guarantee |
| class loaders, `ClassLoader.getResource` | dynamic | refused, except resources vendored into the module as `DATA` and named by constant strings |
| system properties and environment | open | a fixed allow-list resolved at translation time or by capability |

## 5. Differences from engine Section 26.4 (to be confirmed)

| Engine text | This folder | Default |
| :--- | :--- | :--- |
| 26.4.1 and 26.4.3: every array access is `bounds`; 26.4.9 test `java_array_bounds_traps` expects trap `oob` | explicit compare and branch that throws `ArrayIndexOutOfBoundsException`; at the boundary the uncaught exception becomes `Err(ForeignError::Managed{..})` | JD-07 |
| 26.4.3: `idiv` zero lowered as `trap.if` div0 converted at the boundary | explicit branch and throw | JD-07 |
| 26.4.1: only `LambdaMetafactory` and `StringConcatFactory` bootstraps | closed list of JD-11 | JD-11 |
| 26.4.3: arrays are `struct { int32 length; elements }` | the array struct starts with the object header ([`7-objects-types-dispatch-strings-and-arrays.md`](7-objects-types-dispatch-strings-and-arrays.md) Section 3) | required for `Object` array methods, monitors and type tests |
| 26.4.2: minimum major 65 | 65 is the minimum **dialect** of compiled source; vendored binaries may be 52 or newer | JD-04 |
| 26.4.2: "`javap -c -p` available (class-file reader)" | the reader is Vetra code; the `javap` capability is optional and used by tests | JD-02 |
| 26.4.7 PGX-11: static initializers run only in the init phase | lazy JLS order in whole-program mode | JD-10 |

## 6. What the current compiler, VBF and VVM cannot express

State on 2026-12-03, from [`../../../dcvbf/26-compl-implementation-decisions.md`](../../../dcvbf/26-compl-implementation-decisions.md), the VBF set and the VVM set.

| Id | Gap | Layer | Consequence | Bridging design in this folder |
| :--- | :--- | :--- | :--- | :--- |
| JG-01 | No Java front end, class-file reader or translator exists. | engine | nothing here runs | build order, file 18 |
| JG-02 | The reference compiler writes no `PGLM`, `FTYP`, `FRIT`, `FPAY` or `EMHT` section and none of the extension opcodes `FE 1F0..1F4`; verifier check 19 is not built. | compiler, VBF tools | a Java module cannot be produced or verified as polyglot | VBF 32 must be built first (proposal order, file 18) |
| JG-03 | VBF has no reference maps or stack maps: it cannot state which values are managed references. The VVM `REFMAP` exists only in the `.vmar` design and the integer profile has all-zero maps. | VBF, VVM | no precise collector from VBF alone | shadow root frames (file 9); proposal `JP-01` |
| JG-04 | No garbage collector is implemented anywhere (VVM Section 7 of the memory model file is design). | VVM, runtime | allocation-only until the collector exists | `frt_java_new` plus an arena; collector later |
| JG-05 | Stack exhaustion is a trap; there is no catchable form. | VVM | no `StackOverflowError` handlers | refuse `catch (StackOverflowError)` clauses with a warning that they never run |
| JG-06 | Monitors, `wait` and `notify`, thread interruption and parking have no VBF operation. | VBF | runtime-support calls | `frt_java_monitor` and proposals `JP-03` |
| JG-07 | `chan.send`, `chan.recv`, `routine.spawn`, `routine.yield` are **PENDING CONVENTION (R8-VBF-13)**. | VBF | thread lowering depends on a pending item | used as listed; operand typing as in VBF 6 Section 14 |
| JG-08 | The VVM object profile (P1: fields, virtual calls, inline caches) is design; only the integer profile is implemented. | VVM | interpreted execution of object code needs P1 or the VBF interpreter's general memory operations | the lowering uses only plain memory operations and `call.ind`, which need no P1 instruction |
| JG-09 | No module initializer convention (R6-VVM-12) and no implicit class initialization. | VBF, VVM | initialization must be explicit code | guards, file 4 |
| JG-10 | Uid assignment (VBF 4 Section 7.3) discovers entities from instruction references only; a method referenced only from a vtable relocation in `DATA` would count as dead. | VBF | virtual methods could not be numbered | mark such functions `KEEP`; proposal `JP-05` asks to add data relocations to the discovery scan |
| JG-11 | `PGLM` allows 4096 blocks and a block text of 4 MiB; large applications have more classes. | VBF | size limit of one module | one block per top-level class, several modules, then `JP-06` |
| JG-12 | The reference compiler keeps **one** global data image and its exceptions carry an `int64` kind through a hidden global; it has no object model, no virtual dispatch, no typed exception objects. | compiler | its internals are not a producer for Java | the Java lowering is a separate producer of the VBF core; it only shares the writer, verifier and back ends |
| JG-13 | No libm-exact `StrictMath` operations in the base operation set. | VBF | `sin`, `log`, `pow` must be library code | implement the fdlibm algorithms in `.vtra` |
| JG-14 | `DBGS` byte layout is pending (R14-VBF2-11). | VBF | no local variable scopes in plain debug sections | variable names go to DCVBF only |
| JG-15 | The back end supports x86-64 Linux; other targets are round-trip verified only. | compiler | Java modules run natively only there | VBF stays portable |
| JG-16 | The 64-bit word format has no words for several VBF operations and no operand words; no section kind holds a word run; the reference compiler emits compact bytes only. | VBF, registry, compiler | a Java word run cannot be fully expressed with allocated words | file 19 proposals `JP-W1` to `JP-W3` |
