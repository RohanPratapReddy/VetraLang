# VVM EXCEPTIONS, TRAPS & ERROR ENUMS

- **NOTE**: This file defines how failures appear in the VVM: **traps** (machine-level, exact, reason-coded), **exceptions and panics** (language-level, unwound through `EXC` tables), **`Result` values** (the recoverable path) and the **error enums** of the registry that the VVM reuses. No error code is invented: every code below is a registry entry (`InterpError` `E9460..E9477`, `VmemFaultCode` `E8301..E8317`, `VmemEngineError` `E8340..E8355`, `ExecEngineError` `E9440..E9457`, `DebugError` `E9400..E9418`). Sources: [`../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md), [`../engines/interpreter-engine.md`](../../engines/interpreter-engine.md) Section 24.1, `docs/.vetra/platform/vvm/interpreter/spec/instruction_set.md`.
- **NOTE (status marks)**: **IMPLEMENTED**: eleven traps, exit status 1, diagnostics; **DESIGN**: `EXC` unwinding, `$defer`, `$panic`, session-level containment.
- **NOTE**: the JVM analogue is "exceptions and `Error`s": see Section 12.

## Table of Contents

1. [The Failure Taxonomy](#1-the-failure-taxonomy)
2. [Traps](#2-traps)
3. [Trap Delivery: Top Half and Bottom Half](#3-trap-delivery-top-half-and-bottom-half)
4. [Exit Status and Diagnostics](#4-exit-status-and-diagnostics)
5. [Exception Tables (`EXC`) and Handlers](#5-exception-tables-exc-and-handlers)
6. [Panic, Recover and Defer](#6-panic-recover-and-defer)
7. [Unwinding Through Tiers](#7-unwinding-through-tiers)
8. [`Result` and the Recoverable Path](#8-result-and-the-recoverable-path)
9. [The `InterpError` Enum](#9-the-interperror-enum)
10. [Other Error Enums Used by the VVM](#10-other-error-enums-used-by-the-vvm)
11. [Hardware Faults and Their Translation](#11-hardware-faults-and-their-translation)
12. [JVM Comparison](#12-jvm-comparison)
13. [Containment Rules](#13-containment-rules)
14. [Worked Examples](#14-worked-examples)
15. [Cross-Links](#15-cross-links)

---

# 1. The Failure Taxonomy

| Kind | Raised by | Recoverable in the program | Representation |
| :--- | :--- | :-: | :--- |
| Verifier rejection | loader | no (image never runs) | `ERR_INTERP_BYTECODE_VERIFY` with a payload line |
| Trap | machine, exact, by opcode or boundary | by policy (process exit in the implemented machine; routine isolation in design) | reason code 1..11, message `vetra: runtime trap (<message>)` |
| Panic | `PANIC` opcode, `$panic`, failed `unwrap`, assertion | at `$recover` boundaries only | unwinding through `EXC` tables, payload |
| Exception translation | hardware fault | yes (catchable) | structured error such as `MemoryOutOfBoundsError` |
| `Result[T, E]` | library and application code | yes (`?` operator, match) | value in registers; no machine support needed |
| Engine degrade | JIT and cache machinery | n/a (execution continues) | `ERR_INTERP_*` degrade-level values logged |

Choosing: expected failures (I/O, parse, validation) use `Result` with a band-mapped enum; violated invariants and programmer bugs panic; hardware faults go through the trap bridge. Arithmetic faults (division by zero, overflow, bad shifts) and bounds faults are panics at the language level and traps at the machine level.

---

# 2. Traps

## 2.1 The eleven reasons (ISA revision 1)

| Code | Name | Raised by | Message in `vetra: runtime trap (...)` |
| :-: | :--- | :--- | :--- |
| 1 | `div0` | `FLOORDIV_I64`, `FLOORMOD_I64`, `UDIV_I64`, `UREM_I64` with a zero divisor | arithmetic |
| 2 | `overflow` | `INT64_MIN` floor-divided or reduced by `-1` (signed) | arithmetic |
| 3 | `illegal` | `ILLEGAL`, a reserved word reached after load | illegal |
| 4 | `stack_corrupt` | return with no frame | stack |
| 5 | `shift_range` | shifts in a `CHECKED` function with a count outside `0..63` | arithmetic |
| 6 | `oob` | guest access outside the arena; store into read-only data | memory |
| 7 | `unreachable` | `DEOPT` in Tier 1 | unreachable |
| 8 | `type` | reserved: guard failure with no deopt target, bad cast | type |
| 9 | `stack_depth` | frame or register stack exhausted | stack |
| 10 | `native` | bad native pointer, range or capability | native |
| 11 | `fuel` | `--max-steps` reached; refused before the instruction runs (an addition of the implementation) | fuel |

`TRAP n` raises reason `n` (1 to 11). The design plan lists ten reasons; the eleventh (`fuel`) exists in the implemented machine and is part of revision 1 (see the conflict table of [`1-architecture-and-goals.md`](1-architecture-and-goals.md)).

## 2.2 Mapping to `InterpError`

In the design, every machine trap is reported as `ERR_INTERP_TRAP` (`E9477`) with the reason code as payload; two reasons additionally have dedicated values: `stack_depth` is reported as `ERR_INTERP_STACK_DEPTH` (`E9466`), `fuel` and the wall budget as `ERR_INTERP_TIMEOUT` (`E9464`).

## 2.3 What is exact

The implemented machine traps *before* the faulting instruction has any effect (division, memory and fuel traps are refused before execution; `TRAP`, `ILLEGAL` and `DEOPT` are terminal). The register state at the trap is the state before the instruction, which makes traps reproducible and lets the debugger present the faulting instruction as the next one.

---

# 3. Trap Delivery: Top Half and Bottom Half

| Half | Work | Class | Bound |
| :--- | :--- | :--- | :--- |
| top | record `(code, fn_id, pc, fiber)` into the trap slot; set the `TRAP` pending bit | `SYNC-GATE` | O(1) |
| bottom | classify; build the diagnostic with source span from `LINES`; unwind through `EXC` tables; quarantine the code epoch (rule IB-05); recover or terminate | `ASYNC` | none |

A fault degrades only the faulting fiber to a deterministic lock-step interpreter; other fibers and all JIT workers continue (rules IB-03, IB-05). The implemented machine has one fiber, so a trap ends the run.

---

# 4. Exit Status and Diagnostics

## 4.1 Implemented tool statuses (`vmtool`)

| Situation | Status | Output |
| :--- | :--- | :--- |
| normal exit | low 8 bits of the entry result (void: 0) | none |
| trap | `1` | `vetra: runtime trap (<message>)` on standard error; `--diag` adds `  trap=<name> fn=<function> pc=<word> op=<MNEMONIC> step=<n>[ line=<n>]` |
| verifier rejection | `65` | the payload line |
| unreadable file | `66` | |
| cannot load | `67` | |

These equal the behaviour of the natively compiled program for the shared cases (division traps print `vetra: runtime trap (arithmetic)` and exit 1).

## 4.2 Platform statuses

The `vetra` CLI family has its own table (0..11 and signal exits; `5` for a `$vmem`/ECC/power-failure trap; `134` for abort-on-panic; `124` for timeout). Mapping the VVM launcher onto that table is **PENDING CONVENTION (R6-VVM-09)**; the proposed mapping:

| VVM condition | `vetra`-family status |
| :--- | :-: |
| clean exit | entry result low 8 bits |
| machine trap in the integer profile | 1 (kept for compatibility with native programs) |
| verifier rejection | 1 (compile-class diagnostic) |
| `$vmem`, ECC or power-failure trap | 5 |
| checkpoint integrity failure | 6 |
| timeout (`--timeout`) | 124 |
| abort-on-panic | 134 |
| signal termination | 128 plus signal number |

---

# 5. Exception Tables (`EXC`) and Handlers

## 5.1 Table content

Per function: records `pc_lo, pc_hi, handler_pc, kind, depth` (Section 7.2 of the image format). Properties checked by the verifier: inside the function and on instruction starts, handlers outside their own range, kinds `0..2`, sorted by start then by end descending, properly nested, depth equal to nesting, at most 4096 entries.

## 5.2 Kinds

The three kinds are `0..2` (undefined values are rejected). The documents say that handler ranges serve exception handlers and `$defer` blocks, but they do not assign meanings to the three numeric values, so the assignment is **PENDING CONVENTION (R6-VVM-08)**.

## 5.3 Lookup

On a panic or exception at pc `p`, the unwinder searches the function's table for the innermost range containing `p` (ranges are nested, entries sorted, so the search is a scan from the innermost); on a match it transfers to `handler_pc`; otherwise it pops the frame and continues with the caller at `ret_pc`. Two-phase unwinding (search then cleanup) is the language model: phase 1 finds a handler without changing state, phase 2 runs cleanups and transfers.

---

# 6. Panic, Recover and Defer

| Construct | Semantics |
| :--- | :--- |
| `$panic` | synchronous non-returning transfer; strategies: unwind (default) or abort (`-C panic=abort`, exit 134) |
| `$recover` | traps a panic at a supervision boundary and yields a handle result; used at routine and session boundaries, not as general control flow |
| `$defer` | pushes a cleanup run on every exit of the scope, in reverse order; `HAS_DEFER` function flag, `DEFER_PUSH` opcode (P1) |
| `$drop` | deterministic destructor of owned values; may not panic across a `$vmem` free; a double panic aborts to the catastrophic fallback |
| double panic | a panic while unwinding aborts the process-level strategy (no recovery) |
| payload and hooks | panic payloads carry a message and source location; hooks may observe; the REPL prints `error_id` and the stack from `LINES` |

In the integer profile there are no panics: failures are traps and the exit status is 1.

---

# 7. Unwinding Through Tiers

| Situation | Rule |
| :--- | :--- |
| Tier 1 frames | unwound by walking the control stack and `EXC` tables |
| JIT frames | the unwinder uses unwind information registered per compiled function (call-frame information and the Windows `.pdata` equivalent); inlined frames are expanded through scope descriptors so `$defer` and `$drop` run in the right order |
| deoptimization during unwinding | a frame needing precise state is deoptimized first |
| foreign frames | exceptions, `longjmp` and panics crossing the trampoline are caught and translated (see [`8-native-interface-and-system-call-bridge.md`](8-native-interface-and-system-call-bridge.md)) |
| stack overflow | unwinding on an exhausted stack is unsafe: overflow panics then aborts the routine (`ERR_EXEC_STACK_OVERFLOW`, `E9444`) |

---

# 8. `Result` and the Recoverable Path

`Result[T, E]` and `Option[T]` need no machine support: `Result` is an ordinary two-register value (layout fixed by the ABI specification), `?` desugars to a branch and an early return. The VVM interface functions return `Result[..., InterpError]` (`Session::eval_async` and the rest of Section 24 of the interpreter document). Errors cross `$handle[T]` as the handle's completion value; the supervision strategies (restart, escalate, stop) are library-level.

---

# 9. The `InterpError` Enum

Band `E9460..E9499` (18 members used, `E9460..E9477`). Verbatim from the interpreter document:

```vetra
@error_band("E9460..E9499")
$enum: InterpError : u16 {
    ERR_INTERP_PARSE_FAILED,             # E9460
    ERR_INTERP_TYPE_MISMATCH,            # E9461
    ERR_INTERP_UNDEFINED_SYMBOL,         # E9462
    ERR_INTERP_SANDBOX_VIOLATION,        # E9463
    ERR_INTERP_TIMEOUT,                  # E9464
    ERR_INTERP_MEMORY_LIMIT,             # E9465
    ERR_INTERP_STACK_DEPTH,              # E9466
    ERR_INTERP_BYTECODE_VERIFY,          # E9467
    ERR_INTERP_JIT_COMPILE_FAILED,       # E9468
    ERR_INTERP_CODECACHE_FULL,           # E9469
    ERR_INTERP_WX_VIOLATION,             # E9470
    ERR_INTERP_DEOPT_STORM,              # E9471
    ERR_INTERP_OSR_UNSUPPORTED,          # E9472
    ERR_INTERP_ICACHE_SYNC_FAILED,       # E9473
    ERR_INTERP_FOREIGN_SNIPPET,          # E9474
    ERR_INTERP_REDEFINITION_CONFLICT,    # E9475
    ERR_INTERP_SEED_TARGET_UNSUPPORTED,  # E9476
    ERR_INTERP_TRAP                      # E9477
}
```

| Member | Class | Meaning and VVM behaviour |
| :--- | :--- | :--- |
| `PARSE_FAILED` | error | source evaluation only (front end) |
| `TYPE_MISMATCH` | error | result or operand kind mismatch in typed evaluation |
| `UNDEFINED_SYMBOL` | error | forward reference not resolvable |
| `SANDBOX_VIOLATION` | error | payload names the capability |
| `TIMEOUT` | error | wall budget or `max_steps` |
| `MEMORY_LIMIT` | error | session memory budget |
| `STACK_DEPTH` | error | frame limit; recoverable |
| `BYTECODE_VERIFY` | error | payload: check name, function, pc |
| `JIT_COMPILE_FAILED` | degrade | execution continues in the lower tier |
| `CODECACHE_FULL` | degrade | never fatal |
| `WX_VIOLATION` | fatal to the session | an attempt to make a page writable and executable at once |
| `DEOPT_STORM` | degrade | function pinned to Tier 2 |
| `OSR_UNSUPPORTED` | degrade | stay in the current tier |
| `ICACHE_SYNC_FAILED` | error | code not published |
| `FOREIGN_SNIPPET` | error | foreign compile or run failure, or disallowed |
| `REDEFINITION_CONFLICT` | error | ambiguity or const redefinition |
| `SEED_TARGET_UNSUPPORTED` | error | stage-0 seeding for an architecture without a back-end module |
| `TRAP` | error | payload: reason code |

The registry rows of `InterpError`, `DebugError` and `ExecEngineError` are in `error-handling-and-diagnostics.md` Section 8.12.

---

# 10. Other Error Enums Used by the VVM

## 10.1 Memory

| Family | Codes | Examples |
| :--- | :--- | :--- |
| `VmemFaultCode` (struct-style constants) | `E8301..E8317` | `StaleAddrRefError` E8301, `IllegalRelocatedAccessError` E8302, `AddrTransMissError` E8303, `CompactionOomExhaustedError` E8304, `ElasticRouteSaturatedError` E8305, `ForbiddenVetraGotAccessError` E8306, `ForbiddenPhysicalAddressError` E8307, `GotEpochExpiredError` E8308, `CatastrophicVmemFallbackError` E8309, `HostSingletonCollisionError` E8310, `ClonePoolExhaustedOrFaultError` E8311, `HardwareEccUncorrectableError` E8312, `CatastrophicShutdownCheckpointError` E8313, `CheckpointRestoreCorruptOrIncompatibleError` E8314, `ERR_VMEM_FROZEN_SLAB_WRITE` E8315, `ERR_VMEM_ALLOCATED_SPACE_VIOLATION` E8316, `ERR_VMEM_CHECKPOINT_QUOTA_EXCEEDED` E8317 |
| `VmemEngineError` | `E8340..E8355` | `ERR_VMEM_INVALID_ALIGNMENT` 8340, `SIZE_OVERFLOW` 8341, `TIER_UNAVAILABLE` 8342, `FALLBACK_CHAIN_EXHAUSTED` 8343, `POLICY_INVALID` 8344, `POLICY_VIOLATION` 8345, `PIN_QUOTA_EXCEEDED` 8346, `PINNED_RELOCATION` 8347, `NOT_OWNER` 8348, `PROTECTION_CONFLICT` 8349, `WX_VIOLATION` 8350, `TAG_MISMATCH` 8351, `POISONED_POINTER` 8352, `MAP_FAILED` 8353, `CHECKPOINT_NOT_FOUND` 8354, `QUARANTINED_BANK` 8355 |

## 10.2 Execution

`ExecEngineError` `E9440..E9457`: `BOOT_ARENA_EXHAUSTED` 9440, `NUMA_NODE_ABSENT` 9441, `AFFINITY_DENIED` 9442, `POOL_SATURATED` 9443, `STACK_OVERFLOW` 9444, `SPAWN_BLOCKED_IN_GATE` 9445, `TC_CONFIG_INVALID` 9446, `MISE_DIVERGENCE` 9447, `TRAP_UNHANDLED` 9448, `CKPT_INTERVAL_BELOW_FLOOR` 9449, `SHUTDOWN_IN_PROGRESS` 9450, `FOREIGN_LIB_LOAD` 9451, `GIL_VIOLATION` 9452, `DLPACK_MISMATCH` 9453, `PAGE_MIGRATE_REFUSED` 9454, `CACHE_QOS_UNSUPPORTED` 9455, `DEADLINE_EXCEEDED` 9456, `CANCELLED` 9457.

## 10.3 Debug

`DebugError` `E9400..E9418`: `ATTACH_DENIED` 9400, `ALREADY_TRACED` 9401, `NO_SUCH_TARGET` 9402, `SYMBOLS_MISSING` 9403, `BREAKPOINT_UNRESOLVED` 9404, `HW_SLOTS_EXHAUSTED` 9405, `WATCH_UNALIGNED` 9406, `CONDITION_COMPILE_FAILED` 9407, `TTD_TRACE_FULL` 9408, `TTD_DIVERGED` 9409, `UNWIND_FAILED` 9410, `REDACTED_REGION` 9411, `PROTOCOL_VIOLATION` 9412, `TARGET_RUNNING` 9413, `ARCH_UNSUPPORTED` 9414, `CORE_FORMAT` 9415, `TIMEOUT` 9416, `SANITIZER_REPORT` 9417, `READ_ONLY_SESSION` 9418 (each prefixed `ERR_DEBUG_`).

## 10.4 CLI and bootstrap

Launcher failures use `CliToolError` (`E9230..E9269`, `ERR_CLI_*`, for example `ERR_CLI_BAD_FLAG` `E9230`). The bytecode compiler's `ERR_BOOT_002` is a symbolic name (registry Section 8.9), used for "expression too deep for the register file of the bytecode" and for table-full conditions.

---

# 11. Hardware Faults and Their Translation

| Hardware event | VVM result |
| :--- | :--- |
| out-of-bounds guest access | trap `oob` (Tier 1) or guard-page fault translated to `MemoryOutOfBoundsError` (compiled tiers) |
| division fault | trap `div0` or `overflow` (Tier 1 checks explicitly; compiled code may use the hardware fault, translated to the same trap) |
| illegal instruction | trap `illegal` |
| uncorrectable ECC | `HardwareEccUncorrectableError` (`E8312`) |
| stack overflow | trap `stack_depth` (Tier 1) or guard hit `ERR_EXEC_STACK_OVERFLOW` |
| machine check, double fault | `CatastrophicVmemFallbackError` (`E8309`), contained by the write-ahead log |

The process never receives a raw signal caused by guest code (see the memory file, Section 16).

---

# 12. JVM Comparison

| Topic | JVM | VVM |
| :--- | :--- | :--- |
| throwable hierarchy | `Throwable`, `Exception`, `Error` | `Result` values for recoverable errors; panics for invariants; traps for machine faults |
| checked exceptions | in the signature | `Result[T, E]` in the signature |
| unwinding cost | table-driven | table-driven, zero cost on the happy path |
| `finally` | bytecode duplication or `jsr` historically | `$defer` and `$drop` |
| `OutOfMemoryError` | thrown | allocation `Err` of the task or `ERR_INTERP_MEMORY_LIMIT` |
| `StackOverflowError` | thrown | `ERR_INTERP_STACK_DEPTH` or trap `stack_depth` |
| `VerifyError`, `ClassFormatError` | at load | `ERR_INTERP_BYTECODE_VERIFY` with payload |
| `ArithmeticException` | `/ by zero` | trap `div0` |
| `NullPointerException` | on null dereference | no null in safe code; the null page traps `oob` for raw pointers |

---

# 13. Containment Rules

1. Any `InterpError` other than `ERR_INTERP_WX_VIOLATION` leaves the session usable.
2. A panic inside evaluated code is caught at the session boundary, printed with the error id and a stack from `LINES`, and does not end the process unless `--panic-exits` is set.
3. Partially defined declarations of a failed evaluation roll back atomically (staged in a scratch namespace).
4. A trap degrades the faulting fiber only.
5. Degrade-level conditions (`JIT_COMPILE_FAILED`, `CODECACHE_FULL`, `DEOPT_STORM`, `OSR_UNSUPPORTED`) are never fatal.

---

# 14. Worked Examples

## 14.1 Containment of a timeout

```vetra
$test: "sandbox_timeout_leaves_session_usable" {
    $var: Session s <- Session::new(SessionConfig {
        mode: EvalMode::Tiered, default_tier: 0, jit_threshold: 1000, history_size: 100,
        sandbox: SandboxLimits { max_memory_mb: 64, timeout_ms: 50, max_steps: 0, max_stack_frames: 100000, capabilities: [], allow_foreign: false }
    });
    $var: Result[Value, InterpError] r1 <- await s.eval_async("loop { }");
    assert_true(r1.err() == Option::Some(InterpError::ERR_INTERP_TIMEOUT));
    $var: Result[Value, InterpError] r2 <- await s.eval_async("40 + 2");
    assert_true(r2.unwrap().as_i64() == 42);
}
```

## 14.2 Trap shape on the command line (prose)

A program dividing by a zero variable exits with status 1 and prints `vetra: runtime trap (arithmetic)`; with `--diag` the next line reads `trap=div0 fn=<name> pc=<word> op=FLOORDIV_I64 step=<n> line=<n>`.

---

# 15. Cross-Links

[`3-instruction-set-reference.md`](3-instruction-set-reference.md) · [`4-loading-linking-verification-and-initialization.md`](4-loading-linking-verification-and-initialization.md) · [`6-memory-model-vmem-heap-stacks-and-safety.md`](6-memory-model-vmem-heap-stacks-and-safety.md) · [`12-launcher-command-line-and-environment.md`](12-launcher-command-line-and-environment.md) · [`../conventions/error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md)
