# VVM NATIVE INTERFACE & SYSTEM-CALL BRIDGE

- **NOTE**: This file defines how bytecode reaches the outside world: the `CALL_NATIVE` instruction and the native table (the VVM's system-call bridge, analogous to JNI plus the JDK's native method layer), capability classes, pointer translation at the boundary, the foreign-language bridge (`$translate: true`), zero-copy tensor exchange and the contracts of foreign calls. Normative sources: `docs/.vetra/platform/vvm/interpreter/spec/instruction_set.md` (natives), `spec/verifier.md` (native check), [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Section 11, [`../engines/execution-engine.md`](../../engines/execution-engine.md) Section 8, [`../engines/translational-engine.md`](../../engines/translational-engine.md).
- **NOTE (status marks)**: **IMPLEMENTED**: six natives with three capability classes; **DESIGN**: open native table, foreign bridge, DLPack; **PLATFORM**: the registration and naming rules of Section 8.
- **NOTE**: the pointer rule is absolute: **no host pointer ever enters a guest register**; the bridge translates guest addresses after a range check.

## Table of Contents

1. [Why a Bridge](#1-why-a-bridge)
2. [`CALL_NATIVE` and the Native Descriptor](#2-call_native-and-the-native-descriptor)
3. [The Implemented Natives](#3-the-implemented-natives)
4. [Capability Classes](#4-capability-classes)
5. [Pointer Translation and Argument Marshalling](#5-pointer-translation-and-argument-marshalling)
6. [The Language-Level System-Call Intrinsics](#6-the-language-level-system-call-intrinsics)
7. [Foreign Code Bridge (`$translate: true`)](#7-foreign-code-bridge-translate-true)
8. [Extending the Native Table (Platform Rules)](#8-extending-the-native-table-platform-rules)
9. [Replay, Determinism and Natives](#9-replay-determinism-and-natives)
10. [Failure Model](#10-failure-model)
11. [JNI Comparison](#11-jni-comparison)
12. [Worked Examples](#12-worked-examples)
13. [Cross-Links](#13-cross-links)

---

# 1. Why a Bridge

The VVM has no instruction for files, networks, clocks or processes. Everything outside arithmetic and the arena goes through the bridge, which gives three guarantees: (1) every external effect has a declared capability class; (2) arguments are validated and translated at one place; (3) results can be logged and replayed. The bridge is the *only* place where guest and host memory meet.

---

# 2. `CALL_NATIVE` and the Native Descriptor

## 2.1 The instruction

`CALL_NATIVE Bx` plus an `XCALL` word `{W, nret, flags=0}`. `Bx` is a constant-pool index of kind 11. Arguments are the registers from window `W` upward; results land at `W .. W+nret-1`. The same window discipline as `CALL_DIRECT` applies: registers at and above `W` are clobbered.

## 2.2 The descriptor (constant kind 11)

| Field | Meaning |
| :--- | :--- |
| `aux` | native id |
| `cap_class` | capability class required |
| `argc` | argument count |
| `nret` | result count (0 to 2) |

## 2.3 Load-time agreement

The verifier's `consts` check compares each descriptor with the host table (`native descriptor argc, nret or capability class disagrees with the host table`; unknown id: `native descriptor names an unknown id`). The `native` check (12) then rejects any native whose capability class the session does not grant (`--caps`, default all). The classes are therefore checked **before** execution *and* again at call time with the actual arguments (needed for scoped capabilities such as paths).

---

# 3. The Implemented Natives

| Id | Name | Signature | Class | Result |
| :-: | :--- | :--- | :--- | :--- |
| 0 | `open` | `open(path, flags, mode)` | files (1) | descriptor or negative error |
| 1 | `read` | `read(fd, buf, n)` | files (1) | bytes read or negative error |
| 2 | `write` | `write(fd, buf, n)` | files (1) | bytes written or negative error |
| 3 | `close` | `close(fd)` | files (1) | 0 or negative error |
| 4 | `mmap` | `mmap(len)` | memory (2) | guest address of a page-aligned block; `-22` for `len <= 0`; `-12` when the arena is exhausted |
| 5 | `exit` | `exit(code)` | exit (3) | does not return; status is the low 8 bits |

Notes: descriptors 0, 1, 2 are the three standard streams; in the debugger descriptor 0 is the file given with `--stdin` (or empty). `mmap` is *arena-internal*: it never calls the host `mmap`. `exit` ends the program, not the host process (important for embedded sessions). A bad pointer or range in any native is trap `native`.

The `vmtool verify --caps LIST` and `run --caps LIST` option takes a comma list of `none all fs mem exit`; the fuzzer denies files.

---

# 4. Capability Classes

## 4.1 Classes

| Class number | Name | Natives (implemented) | Designed scope grammar |
| :-: | :--- | :--- | :--- |
| 1 | files (`fs`) | open, read, write, close | `fs:read:/data`, `fs:write:/tmp/out` |
| 2 | memory (`mem`) | mmap | internal to the arena |
| 3 | exit | exit | whole-program termination |
| design | network (`net`) | none yet | `net:connect:*.example.org:443` |
| design | process | none yet | `process:spawn:/usr/bin/cc` |
| design | foreign (`ffi`) | none yet | `ffi:*` |
| design | environment (`env`) | none yet | `env:read:HOME` |

The designed grammar is `kind[:action[:scope...]]` with kinds `fs, net, process, ffi, env`. `$allow_io: true` expands to *all capabilities the host granted the session*, never more.

## 4.2 Rules

| Rule | Detail |
| :--- | :--- |
| immutability | a capability set is immutable for the session lifetime |
| derivation | derived sessions and snippets may only narrow (set intersection) |
| path scopes | canonicalised by the host before comparison (resolving `..` and symbolic links of an existing prefix); glob matching is anchored (`/data` does not grant `/database`) |
| fd ownership | read, write and close apply to descriptors the session opened or to the three standard descriptors |
| enforcement points | (1) descriptor class at load by the `native` check; (2) call time against actual arguments; (3) foreign import needs `allow_foreign` and the process capability for the compiler; (4) environment reads only through session natives |

Security discussion: [`10-security-sandboxing-and-capabilities.md`](10-security-sandboxing-and-capabilities.md).

---

# 5. Pointer Translation and Argument Marshalling

| Step | Rule |
| :-: | :--- |
| 1 | the guest passes a guest address `p` and length `n` in registers |
| 2 | the bridge checks `p >= 0x1000` and `p - 0x1000 <= len - n` (one unsigned compare) |
| 3 | on success the host address is `arena_base + (p - 0x1000)` for the duration of the call only |
| 4 | the native runs; results are integers (guest addresses for `mmap`) |
| 5 | a failure of step 2 is trap `native`; nothing is written |

In compiled tiers the arena base lives in a pinned register and the check is a fused compare and branch; where the arena is reserved with a guard region, offsets may use a guard-page check. Tier 3 hoists range guards out of loops (`GUARD_RANGE`). For multi-tier `$vmem` the bridge resolves logical coordinates through the translation table with an epoch pin, never physical addresses (`E8307`).

---

# 6. The Language-Level System-Call Intrinsics

The first language level (Vetra-0) exposes six intrinsics, `$sys_open`, `$sys_read`, `$sys_write`, `$sys_close`, `$sys_mmap`, `$sys_exit`, which the bytecode compiler lowers to `CALL_NATIVE` with native ids 0 to 5. The standard library (`$std::io`, `$std::fs`, `$std::process`, `$std::time`, ...) sits above them in the VRE; the design plan adds a raw system-call intrinsic for the native backend only (not for bytecode). Programs targeting the VVM must use the bridge natives; direct host system calls are not expressible in bytecode.

---

# 7. Foreign Code Bridge (`$translate: true`)

## 7.1 Mechanism

A source import with `$translate: true` compiles the foreign snippet (C, C++, Rust, Python, CUDA, ...) into a cached native library; the call goes through a zero-overhead trampoline.

```vetra
$import: "matrix_ops.cpp" as $cpp_ops {
    $translate: true;
    $target: "native";
}

$var: Result[Tensor[f32], InterpError] res <- $cpp_ops.fast_gemm(mat_a, mat_b);
```

## 7.2 Steps and failures

| Step | Class | Failure |
| :--- | :--- | :--- |
| snippet hash lookup in the translate cache | COMPUTE | cache integrity failure: recompile (`ERR_TRN_CACHE_INTEGRITY`) |
| foreign compile (child process) | ASYNC | `ERR_INTERP_FOREIGN_SNIPPET` (`E9474`) |
| stub publication into the code cache | COMPUTE plus seal gate | `ERR_INTERP_WX_VIOLATION`, `ERR_INTERP_ICACHE_SYNC_FAILED` |
| call into foreign code | COMPUTE on the caller's lane; Python callee bracketed by the GIL rule | foreign failure: `ERR_INTERP_TRAP` with a foreign-error payload |

A session with foreign code disallowed rejects every `$translate: true` import with `ERR_INTERP_SANDBOX_VIOLATION` (`E9463`, payload `"foreign"`); snippets inherit the session capability set and never gain file or network access the session lacks. (`SessionConfig.allow_foreign` is PENDING CONVENTION R2-AFIX-03 in the engine document.)

## 7.3 Calling contract

| Item | Rule |
| :--- | :--- |
| carrier replacement | a foreign call runs on a carrier thread so blocking foreign code cannot stall a worker; from the caller it is `ASYNC` (`$handle[T]`); the carrier-replacement rule applies after `$syscall_handoff_us` (default 20 us) |
| ABI | the trampoline marshals per the target ABI (System V AMD64, Win64, AAPCS64) and saves callee-saved registers |
| foreign exception, `longjmp`, panic | caught at the trampoline, converted to `ERR_EXEC_FOREIGN_LIB_LOAD` (`E9451`) or the translated error of the originating language |
| library load | cached artifact of the translational engine; missing symbol or ABI hash mismatch: `ERR_EXEC_FOREIGN_LIB_LOAD` |
| Python | `$gil: release` brackets the call with save and restore of the interpreter lock; `$gil: isolate` runs in a private sub-interpreter; violation: `ERR_EXEC_GIL_VIOLATION` (`E9452`) |

## 7.4 Zero-copy tensor contract (DLPack)

| Aspect | Rule |
| :--- | :--- |
| struct | versioned managed tensor preferred; legacy accepted read-only |
| device | CPU, CUDA, ROCm, oneAPI, Vulkan, Metal map to `$tier2_dram` or `$tier1_vram` views; a device without a processing unit: `ERR_EXEC_DLPACK_MISMATCH` (`E9453`) |
| dtype | floats 16/32/64, bfloat16, ints and unsigned 8-64, bool, complex 64/128 |
| strides | element strides; non-contiguous views need identical declared strides or an inserted contiguous copy flagged as copied |
| read-only flag | a mutable binding is rejected |
| lifetime | the deleter runs exactly once when the last native view drops |
| synchronisation | producer stream waited before first access; consumer fence signalled on drop |

Zero-copy binding keeps data in place; only an inserted copy is `ASYNC`. The reference semantics are in the translational engine; the VVM only provides the carrier and capability checks.

## 7.5 Trust

Foreign code is outside the VVM's safety proof: a foreign snippet can corrupt its own memory. The mitigations are the capability set, process isolation of the compiler child, the cache integrity check and running untrusted evaluation with foreign code disabled.

---

# 8. Extending the Native Table (Platform Rules)

The implemented table is closed (six natives). The platform needs an open, versioned table so that the VRE can add `time`, `net`, `process` and similar services without changing the ISA. The rules below are the proposed contract.

| Rule | Statement | Status |
| :--- | :--- | :-: |
| ids | native ids are stable and never reused; id ranges are reserved per owner (VVM core `0..255`, VRE `256..`) | **PENDING CONVENTION (R6-VVM-07)** |
| descriptor | `(id, class, argc, nret)` is part of the interface; changing any is a new id | R6-VVM-07 |
| classes | a new capability class needs an entry in the class table of Section 4.1 and a verifier update (the `native` check) | R6-VVM-07 |
| registry | the host publishes its table at start-up; a module naming an id the host lacks is rejected at link time, not at call time | R6-VVM-07 |
| versioning | the native table has its own revision number carried in `META` and compared like `isa_rev` | R6-VVM-07 and [`14-versioning-and-compatibility.md`](14-versioning-and-compatibility.md) |
| replay | every native declares whether its result is loggable (deterministic replay support) | R6-VVM-07 |

No registry error code is added: failures reuse `ERR_INTERP_BYTECODE_VERIFY` (descriptor mismatch at verification), trap `native` (call-time failure), `ERR_INTERP_SANDBOX_VIOLATION` (capability) and `ERR_EXEC_FOREIGN_LIB_LOAD`.

---

# 9. Replay, Determinism and Natives

The machine logs the results of the file natives (including the bytes a read delivered) in a bounded log (16 MiB; replay window default 1,000,000 steps). During replay natives return the logged results without touching the host, so output is not repeated and input is not consumed twice. A native that cannot be logged breaks reverse execution beyond it; the rule of Section 8 requires each native to declare loggability. Natives with side effects outside the logged set (network, process) require recording in the time-travel debugger's own format.

---

# 10. Failure Model

| Event | Result |
| :--- | :--- |
| bad pointer, range or class at call | trap `native` (code 10, message `native`) |
| native returns an error value | negative integer in the result register (errno-style for the implemented natives) |
| capability not granted | rejected at verification; at call time `ERR_INTERP_SANDBOX_VIOLATION` (payload names the capability) |
| host table mismatch | verifier rejection |
| foreign failure | `ERR_INTERP_TRAP` with payload, or `ERR_EXEC_FOREIGN_LIB_LOAD` |
| hung native call | interrupted through the bridge cancellation hook at `$timeout_ms`; `ERR_INTERP_TIMEOUT` (`E9464`) |

---

# 11. JNI Comparison

| Topic | JNI | VVM bridge |
| :--- | :--- | :--- |
| declaration | `native` method plus library name | native descriptor constant in the image |
| resolution | symbol lookup at first call | by id against the host table at verification |
| memory | `GetPrimitiveArrayCritical`, pinned arrays, direct buffers | guest addresses translated after a range check; no pointers escape |
| safety | native code can crash the JVM | the closed native table cannot; foreign `$translate` code can only harm itself (carrier isolation) |
| permissions | `SecurityManager` (deprecated) | capability classes checked twice |
| modern alternative | Foreign Function and Memory API | `$translate: true` and the typed `$unsafe` FFI handles |

---

# 12. Worked Examples

## 12.1 Reading a file under a narrowed capability set

A program that opens and reads a configuration file: Under a session granting only `fs:read:/etc/app`, a path outside that scope fails at call time with `ERR_INTERP_SANDBOX_VIOLATION`; a session granting no `fs` class rejects the image at verification when the image contains an `open` native.

## 12.2 Tool-level view (prose)

`vmtool verify --caps none image.vmar` accepts an image that contains no native calls and rejects an image that calls `open`, `read`, `write` or `close`; `vmtool run --caps fs,exit image.vmar` accepts those and rejects an image that calls `mmap`.

---

# 13. Cross-Links

[`10-security-sandboxing-and-capabilities.md`](10-security-sandboxing-and-capabilities.md) · [`4-loading-linking-verification-and-initialization.md`](4-loading-linking-verification-and-initialization.md) · [`9-exceptions-traps-and-error-enums.md`](9-exceptions-traps-and-error-enums.md) · [`../engines/translational-engine.md`](../../engines/translational-engine.md) · [`../engines/execution-engine.md`](../../engines/execution-engine.md)
