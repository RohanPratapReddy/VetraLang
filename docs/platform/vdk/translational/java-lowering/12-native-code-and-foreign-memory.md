# NATIVE METHODS, FOREIGN FUNCTION AND MEMORY API, AND THE VM BRIDGE

- **NOTE**: Status **DESIGN**. Exploit-class rules PGX of engine Part 24 apply.

## 1. `native` methods and JNI

JNI code receives a `JNIEnv` whose functions are reflective access to the whole VM. It is not provided.

| Case | Treatment |
| :--- | :--- |
| `native` method of a platform class | implemented by the mapped library (file 13); never JNI |
| user `native` method with an explicit pin-file binding to a C symbol whose prototype takes only primitives, pointers and lengths (no `JNIEnv`, no `jobject`) | level L0 `abi_stub`: an `IMPI` import (`0x83` word with `IKIND` 5 foreign native, `BIND` 4 FFI direct, `SEC` `IMPI`: `0x83_B21308_80000001` for `IMPI` row 1) and a marshaling stub; primitive arrays are pinned for the duration of the call; the capability of the target library must be granted |
| any other `native` method | `ERR_TRANSLATE_JAVA_NATIVE_METHOD_UNBOUND` |
| `System.load`, `System.loadLibrary` with a constant name that matches the binding | no operation (linking is static); any other use refused |
| JNI libraries inside a jmod or JAR | never loaded |
| invocation API (C creating a VM) | not provided |
| C calling Java | only through exported static methods as C ABI symbols with the same type restrictions; the stub attaches the thread and converts exceptions to status codes |

## 2. Foreign Function and Memory API (`java.lang.foreign`)

The supported subset is static: everything that determines the call must be known at translation.

| API | Lowering |
| :--- | :--- |
| `Linker.nativeLinker().downcallHandle(symbol, descriptor)` stored in a `static final` field, symbol from `defaultLookup().find("constant")` or a constant library lookup bound by the pin file | an L0 stub; invocation is a direct `call` of the import |
| non-constant symbol, descriptor or lookup | `ERR_TRANSLATE_JAVA_FOREIGN_DESCRIPTOR_NOT_CONSTANT`; runtime-string lookup is forbidden (PGX) |
| `FunctionDescriptor`, `MemoryLayout`, `ValueLayout` constants | evaluated at translation into `repr(C)` layouts |
| `Arena.ofConfined`, `ofShared`, `ofAuto`, `global` | `$vmem` regions: confined (owner check), shared (liveness flag with a closing handshake), collector-released, never released |
| `MemorySegment` | object holding base, byte size, scope: every access checks bounds, liveness, confinement and alignment and throws the specified exceptions |
| `MemorySegment.ofAddress`, `reinterpret` (restricted methods) | refused unless the unit grants `$unsafe`; default refused |
| `upcallStub` | only for a constant method handle; the stub is an exported C ABI function |
| heap segments over arrays | the array is pinned while in a downcall marked critical; otherwise copied |
| `VarHandle` from a layout | constant paths only |

This API requires `MethodHandles` evaluation (file 11 Section 3, OQ-J06): without it the whole section is unavailable and the member diagnostic is `ERR_TRANSLATE_JAVA_LIBRARY_MEMBER_UNMAPPED`. The ledger currently marks `java.lang.foreign` out of scope; that conflict is OQ-J08.

## 3. `Unsafe` and internal APIs

`sun.misc.Unsafe`, `jdk.internal.*`, `--add-opens` style access: refused.

## 4. The `vm_bridge` mode

`$mode: vm_bridge` runs the Java block on a pinned `java` launcher (`tool_id` 7) in a sandboxed child process. It is `experimental`, off by default, never selected automatically and never a fallback of a failed lowering (JD-05). No Java code is lowered in this mode: the class bytes are sealed payload (`FPAY` kind 6, level L3), run by `pay.run` (proposed word `jw.pay_run`, `0x20_120000_01040034`), with values copied across `frt_java_vm_call` (ASYNC) and `0x04` block words carrying `MODE` = `11` (`0x04_0C1000_00010001` for class input). The sandbox has no network, a read-only class path of pinned hashes, and resource limits; a missing `java` is `ERR_TRANSLATE_FRONTEND_MISSING`. Whether this mode is kept at all is OQ-J01.
