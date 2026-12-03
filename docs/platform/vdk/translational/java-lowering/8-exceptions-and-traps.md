# EXCEPTIONS AND TRAPS

- **NOTE**: Status **DESIGN**. VBF rules: [`../../../vbf/5-function-bodies-ssa-and-control-flow.md`](../../../vbf/5-function-bodies-ssa-and-control-flow.md) (invoke, unwind edge, pads), [`../../../vbf/32-polyglot-sections-and-foreign-lowering.md`](../../../vbf/32-polyglot-sections-and-foreign-lowering.md) (`exc.class`). Words: `jw.invoke` `0x20_030000_01040022`, `jw.resume` `0x20_030000_01040023`, `jw.exc_class` `0x20_030000_01040033`, `$switch` `0x20_030000_00010026` ([`19-unified-64-bit-words.md`](19-unified-64-bit-words.md)).

## 1. Throwable objects

A throwable is an ordinary object. The value carried by unwinding is its pointer. Fields: detail message, cause, suppressed list, stack trace (always the empty array). `fillInStackTrace` is a no-operation returning `this`. Creating an exception costs one allocation and the constructor chain.

## 2. Throwing

| Source | Lowering |
| :--- | :--- |
| `athrow` outside any protected range | null test, then `resume ex` |
| `athrow` inside a protected range | null test, then `br` to the dispatch block of that range with `ex` |
| a call that throws | the call is an `invoke` when it lies in a protected range; otherwise a plain `call`, through which unwinding passes |
| implicit exception (Section 5) | a branch to a throw block that calls a generated helper (`invoke` inside a protected range); the helper allocates, constructs and ends in `resume`; the block after the call ends in `unreachable` |

Whether a runtime-support function that throws is called with `call` or `invoke` follows the same rule: every call can unwind.

## 3. Handlers

For each distinct list of exception table entries that covers some instruction (in table order, which is the priority order):

```text
bb_call:   invoke ... callee ... normal bb_next, unwind bb_pad
bb_pad(%ex):                      # reached only by unwind edges; exactly one parameter
           br bb_dispatch
bb_dispatch:                      # parameters: the exception and the live local slots (derived)
           exc.class %id <- %ex
           switch %id, default bb_outer, <class id> -> bb_handler ...
bb_outer:  br <dispatch of the next enclosing range>   or   resume %ex
```

| Rule | Statement |
| :--- | :--- |
| pads | one pad per `invoke` when the live values differ between sites; pads that would receive identical values are shared |
| entry state | on handler entry the operand stack holds only the exception; locals are the intersection of the states at all throwing sites, as the stack map frame says |
| class match | the switch lists every class of the closed set that is a subtype of a caught type, mapped to the first matching handler; when more than 64 classes match, a subtype test on the class record is used instead (same result) |
| `catch_type` 0 (`finally` and monitor release) | unconditional branch to the handler |
| self-covering ranges | legal; the handler's instructions get their own dispatch, which may be the same block (a loop in the graph) |
| root frames | the first operation of every dispatch block restores this function's root frame as the top (file 9 Section 4) |
| unused entries | entries covering no instruction that can throw are dropped |

`exc.class` yields the `FTYP` `fclass` index plus 1; every throwable class of the module therefore has an `fclass` row. A value 0 (an exception of unknown class) cannot arise from Java code; the default edge handles it by `resume`.

## 4. `finally`, try-with-resources, `synchronized`

`javac` duplicates `finally` blocks on every exit and adds a catch-all entry; nothing else is needed. Try-with-resources is explicit `close` calls with `addSuppressed`. `synchronized` blocks carry catch-all entries that execute `monitorexit`; `ACC_SYNCHRONIZED` methods get a synthesized catch-all around the whole body that exits the monitor and executes `resume`.

## 5. Implicit exceptions

| Throwable | Condition | Instructions |
| :--- | :--- | :--- |
| `NullPointerException` | null receiver, array, monitor or thrown value | `NP` sites |
| `ArrayIndexOutOfBoundsException` | `index unsigned>= length` | array access |
| `NegativeArraySizeException` | negative count | array creation |
| `ArithmeticException` | integer divisor 0 | `idiv`, `ldiv`, `irem`, `lrem` |
| `ClassCastException` | failed type test | `checkcast` |
| `ArrayStoreException` | incompatible reference store | `aastore`, `arraycopy` |
| `IncompatibleClassChangeError` | interface not implemented | `invokeinterface` |
| `ExceptionInInitializerError`, `NoClassDefFoundError` | class initialization | guards (file 4) |
| `IllegalMonitorStateException` | `wait`, `notify` without ownership | runtime support |
| `OutOfMemoryError` | arena limit | thrown by `frt_java_new` with a preallocated instance when no memory remains |
| `MatchException` | exhaustive `switch` or record pattern failure | explicit in bytecode |
| `InterruptedException` | interruption at an interruptible point | runtime support |
| `StackOverflowError` | - | **not produced**: stack exhaustion is the VVM `stack_depth` trap (gap `JG-05`) |
| `AssertionError`, `LinkageError` of a bootstrap | explicit or translation time | |

Exception messages: the helpers produce the messages that the platform specifies; detailed "helpful null pointer" texts are not reproduced.

## 6. Boundaries

| Boundary | Rule |
| :--- | :--- |
| fused block to Vetra | the stub invokes the Java entry; an unwind lands in a pad that converts the throwable to `Err(ForeignError::Managed{type_name, message})`; no unwind crosses a block boundary (engine rule 3 of Section 23.1) |
| Vetra callback into Java | a Vetra `Err` becomes a `java.lang.RuntimeException` subtype carrying the error code; a Vetra trap is not catchable |
| routine entry (`Thread.run`) | an escaping throwable goes to the uncaught exception handler; the thread ends |
| main entry | prints class name, message and cause chain to standard error; status 1 |
| C ABI export (L0) | the stub returns an error status; it never unwinds into C |
| `frt.enter` / `frt.leave` | balanced on both normal and unwind paths (`V19.20`); head words `0x20_230000_01040030` and `0x20_230000_01040031` |

## 7. Traps

A lowered Java program traps only for conditions that Java does not turn into exceptions: stack exhaustion, an internal consistency failure (`unreachable`, `0x20_020000_00000134`), or exceeding a sandbox limit. Traps are not catchable by Java handlers or `finally` blocks.

## 8. Cost and debugging

No cost on the non-throwing path beyond the explicit checks; unwinding follows the back end's table scheme. Recovery records store the `throws` clauses (`RFRC` `exception_spec`) and the handler ranges needed to print the original `try` structure.
