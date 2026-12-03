# GENERATORS, COROUTINES, ASYNCIO, EXCEPTIONS AND CONTEXT MANAGERS

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md). Words: [`18-sixty-four-bit-word-binding.md`](18-sixty-four-bit-word-binding.md). Refines TE Sections 7, 23.2.4, 26.12.

## 1. Generators

### 1.1 Form

A generator function lowers to two entities and one state struct (TE 23.2.4):

| Part | Content |
| :--- | :--- |
| state struct | `i32 resume_point`, parameters, every local live across a `yield`, the delegated iterator, saved exception state, flags (`running`, `finished`) |
| constructor | allocates the state, stores the parameters, returns the handle; **no body code runs** |
| resume function | `(ptr state, Send value, ptr thrown) -> (i8 status, Yield value or Return value)`; entry `switch` on `resume_point` |

Status: 0 yielded, 1 returned, 2 raised (through the unwind edge of `invoke`). Container word of both: `0x84` kind 9, async layout bit clear for generators (`0x84_983008_…`).

Each `yield` is: store live values, set `resume_point`, `ret`; the resume label reloads. A `resume_point` reached while running raises `ValueError("generator already executing")`. The VBF `routine.yield` operation (`0xE7`) is **pending** (R8-VBF-13) and is not used; the state-struct form needs only existing operations. A generator whose consumer is a single fused loop is inlined with no struct.

`GRPH` rows are emitted only when the generator is driven as an enum state machine and a consumer needs the graph (TE 23.2.4).

### 1.2 Protocol

| Operation | Lowering |
| :--- | :--- |
| `next(g)`, `g.send(v)` | resume; the first resume must send `None` (`TypeError` otherwise) |
| `g.throw(exc)` | resume with `thrown`; the exception is raised at the suspended `yield`; if the generator has not started it raises immediately and finishes |
| `g.close()` | if suspended inside a `try` with cleanup: throw `GeneratorExit`; yielding again raises `RuntimeError("generator ignored GeneratorExit")`; a return value is returned by `close` (3.13+) |
| `return v` | status 1; `StopIteration(v)` only where observed |
| `StopIteration` escaping the body | converted to `RuntimeError("generator raised StopIteration")` (PEP 479) |
| `yield from it` | delegation loop forwarding `send`, `throw`, `close`; result is the sub-generator's return value; for a plain iterable it is a loop |
| `with`/`try` around `yield` | cleanup runs on exhaustion, `close`, or destruction |
| destruction of a suspended generator | `close` semantics at the deterministic drop point; if the generator is managed (shared) and has cleanup, it must be closed explicitly or by `with`/`contextlib.closing`, otherwise `ERR_PYL_NONDETERMINISTIC_FINALIZATION` (doc 8) |

`gi_frame`, `gi_code` and friends are refused.

## 2. Asynchronous generators

State struct as above with an `async` resume function: it may suspend for an `await` (propagating the suspension to the caller's task) or for a `yield` (returning the item). `asend`, `athrow`, `aclose` mirror the sync forms. `async for` drives `__anext__` and ends on `StopAsyncIteration`. The reference finalises forgotten async generators through the loop's hooks; here an async generator with cleanup must be consumed completely, wrapped in `contextlib.aclosing`, or it is `ERR_PYL_NONDETERMINISTIC_FINALIZATION`.

## 3. Coroutines and `await`

### 3.1 Form

`async def` lowers to a `fncoro` function entity (feature `ASYNC`, bit 3). A coroutine object is a suspended, not yet started computation; calling the function creates it without running it.

| Python | Lowering |
| :--- | :--- |
| `await coro()` (direct) | `call` of the coroutine entity inside the same task: no spawn |
| `await task`, `await future` | `async.await` (`0x20_12E040_010C00DB`) on the handle |
| `asyncio.create_task(c)`, `tg.create_task(c)` | `async.spawn` (`0x20_12E040_010C00DA`) onto the event loop lane |
| storing a coroutine object and awaiting later | a one-shot closure value; awaiting twice raises `RuntimeError("cannot reuse already awaited coroutine")` |
| never awaited | translation error where provable, else `RuntimeWarning` text at drop |
| `__await__` custom awaitables | only delegating forms |

### 3.2 The event loop (decision D-PY-08)

All tasks of one event loop run on **one lane**: a task runs until it suspends at an `await` that does not complete immediately. This is required for correctness, because Python code relies on the absence of preemption between `await`s. The Vetra scheduler must therefore offer a single-threaded lane per loop (requirement REQ-PY-31; the current executor does not state one).

| Property | Rule |
| :--- | :--- |
| ready queue order | FIFO, as `asyncio`; `call_soon` order preserved; timers ordered by deadline then creation |
| `await asyncio.sleep(0)` | exactly one trip through the ready queue |
| eager task factory | not supported unless stated by the program (`asyncio.eager_task_factory`) |
| context variables | each task copies the context at creation |

## 4. `asyncio` surface

| API | Vetra lowering |
| :--- | :--- |
| `run`, `Runner` | root scope on a new lane; a nested `run` raises |
| `create_task`, `Task` | spawn; task handle with `cancel`, `done`, `result`, `exception`, `add_done_callback`, name |
| `gather` | join set; results in argument order; first exception propagates, others keep running (and are not cancelled), `return_exceptions=True` collects |
| `TaskGroup` | structured scope; first failure cancels the rest; raises `ExceptionGroup` of the failures; `CancelledError` and `KeyboardInterrupt` rules as the reference |
| `wait`, `wait_for`, `as_completed`, `timeout`, `timeout_at` | runtime on timers and cancellation |
| `Task.cancel`, `uncancel`, `cancelling` | cancellation request counter; `CancelledError` raised at the next suspension; swallowing it is allowed as in the reference |
| `Queue`, `Lock`, `Event`, `Semaphore`, `Condition`, `Barrier` | single-lane primitives with FIFO wake order |
| `Future` | handle with set result or exception |
| streams, subprocess, sockets | capability bound; through the Vetra async I/O library where the ledger marks it built, else L3 |
| `to_thread`, `run_in_executor` | a worker pool; the argument must be transferable (doc 8 Section 7) |
| custom event loops, protocols, transports, policies | refused |

## 5. Cancellation, signals, `KeyboardInterrupt`

Host cancellation of a translated region arrives at `frt.poll` and suspension points as `CancelledError` (inside a task) or `KeyboardInterrupt` (TE 7). `signal.signal` handlers are refused in `native_transpile`.

## 6. Exceptions

### 6.1 Object model

| Item | Lowered |
| :--- | :--- |
| exception class | class in a closed hierarchy rooted at `BaseException`; the builtin hierarchy has fixed ids; user subclasses extend it |
| instance | managed object: class id, `args` tuple, fields, `__cause__`, `__context__`, `__suppress_context__`, notes, a compact traceback (list of `(function uid, instruction index)`) |
| `except C` | class id range test; `except (A, B)` two tests; a non-class expression after `except` must be a constant tuple |

### 6.2 `raise`

| Form | Effect |
| :--- | :--- |
| `raise E(...)` | construct, set `__context__` to the exception being handled, throw |
| `raise E` (class) | instantiate with no arguments |
| `raise X from Y` | set `__cause__ = Y`, `__suppress_context__` |
| `raise` | re-raise the active exception; none active raises `RuntimeError("No active exception to reraise")` |
| raising a non-exception | translation error |

### 6.3 Lowering of `try`

```text
 invoke body ... normal -> bb_else            unwind -> bb_dispatch(%ex)
 bb_else:      else body                      (exceptions here are NOT caught by these handlers)
 bb_dispatch:  %id = exc.class %ex  /  class tests in order  ->  handler blocks, else -> bb_final_raise
 handler:      bind name; body; drop binding  ->  bb_final
 bb_final:     finally body (duplicated per exit path or entered with an exit code)
 bb_final_raise: finally body, then resume %ex
```

Operations: `invoke` `…010C0006`, `exc.class` `0x20_02E040_010C01F3`, `resume` `…010C0008`. The common recovery item `0x02` (error shape) records the written structure.

`finally` containing `return`, `break` or `continue` discards the pending exception, as in the reference (lint).

Conditions that the reference reports as exceptions without a call (zero divisor, index out of range, unbound name) are tested explicitly and branch to a local raise block that constructs the exception and throws through the same path; no trap is used for a condition a Python program can catch. Integer overflow is not such a condition (the reference never raises it for `int` arithmetic) and traps (DIFF-1). `trap` is reserved for conditions that CPython cannot recover from either.

### 6.4 Exception groups and `except*`

`ExceptionGroup`/`BaseExceptionGroup`: managed object with a message and a tuple of exceptions; `split`, `subgroup`, `derive` implemented in the runtime. `except* T` clauses: for each clause in order, split the remaining group by the type; if the matching part is not empty, run the handler with it; collect exceptions raised by handlers; at the end combine the unhandled rest and the raised ones (`frt_py_eg_split`(+), `frt_py_eg_combine`(+), the equivalent of intrinsic `PREP_RERAISE_STAR`). A naked exception matched by `except*` is wrapped. `break`, `continue`, `return` inside `except*` are provider errors.

### 6.5 Boundaries

| Boundary | Rule |
| :--- | :--- |
| fusion boundary | no unwinding across it (TE 23.1): an escaping exception becomes `Err(ForeignError::Python{type_name, message, traceback, cause})`; the `ForeignError` range `E13400` is provisional (TE) |
| `SystemExit` | process or unit exit with the status; `KeyboardInterrupt` cancellation |
| uncaught in the entry module | traceback printed to standard error, exit status 1 |
| `sys.excepthook`, `sys.exc_info`, `sys.exception()` | `exception()` supported; hooks refused |
| `warnings` | filters fixed at translation; default filter behaviour reproduced for `warn` |
| `RecursionError` | depth counter per task, limit from the descriptor (default 1000), checked at entry of every function that can recurse (DIFF-6) |
| `MemoryError` | surfaces from allocation failure where the runtime can report it |

### 6.6 Tracebacks

With recovery data (DCVBF and a key) the traceback text is rebuilt from `RFMP` spans and `RSRC` text; carets of 3.11+ fine-grained locations come from instruction spans. Without it, frames print as function uids (DIFF-8). `traceback` module objects beyond `format_exc`/`print_exc` are refused.

## 7. Context managers from `contextlib`

| Helper | Lowering |
| :--- | :--- |
| `@contextmanager` | the generator is split at its single `yield` into enter and exit; `try` around the `yield` decides what exit does on error; two reachable yields raise `RuntimeError` |
| `@asynccontextmanager` | same, async |
| `suppress(*types)` | handler that swallows the listed classes, including the group splitting rule of 3.12+ |
| `closing`, `aclosing`, `nullcontext` | direct |
| `redirect_stdout`, `redirect_stderr`, `chdir` | runtime state swap; `chdir` needs the capability and is not task safe, as in the reference |
| `ExitStack`, `AsyncExitStack` | list of exit closures (`$ExitStackFSM`, TE 13) |
| `ContextDecorator` | wrapper closure |

## 8. Context variables

`contextvars.ContextVar`: a per-task immutable map; `Token` reset; `copy_context().run` supported. Since 3.14 tokens work as context managers.
