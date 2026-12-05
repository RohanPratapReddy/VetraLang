# `mvc`: synchronous and asynchronous code together

Owner words (2026-12-05): "also tell mvc to be mixture of sync + async as a feature since traditional kernel, Firmware, OS, drivers ... so on are
coded only in sync based languages and needed a new functions and structs to wrap a process async manner since vetra provides this as built in !!!!
but users must take caution since asyncs are hyperfast and memory and timing must be controlled since no guardrails are present in mvc and slight bug
in async can cause panics and causes complete system to crash !!!"

**State: written, untested.** Nothing described here has been built, compiled or run.

## 1. Warning

Asynchronous code gives the program control over memory and timing. **`mvc` adds no safety net against misuse of it. A small error can trap, corrupt
memory or stop the whole system.** In a kernel or firmware there is nothing underneath to recover.

The existing development checks stay on and cannot be disabled in development (traps of generated code, the stack limit, the null pointer test of
firmware, budgets where the program supplies the hooks). **They do not catch any of the following:**

| Fault | What happens |
| :--- | :--- |
| a task resumed from two places at once (an interrupt handler or a second core polling what the main loop polls; a task that polls itself) | its state and locals are overwritten |
| a task copied byte by byte, or its address kept after the variable that holds it has ended | the copy resumes into the original's code with other data; a dangling pointer runs whatever is there |
| a pointer or reference passed to a task whose object ends before the task | use of dead memory across a suspension; the borrow check looks at one function's flow and does not model suspension |
| memory that is not a task given to `mvc_task_poll` or an executor, or a damaged task | a call through whatever lies at the resume address |
| a task that is never polled again | it never finishes, and what it holds (locks, buffers, hardware) stays held |
| a lock or a disabled interrupt held across `$await` or `$yield` | deadlock, or interrupts off for an unbounded time |
| a step between two suspensions that runs too long; a plain `$await` on something only another task can complete | everything else stops; the time budget notices only if the program's timer interrupt still runs |
| a wake before the waiter looks, counted once; two tasks sharing one waker | lost or stolen wakes |
| data shared with an interrupt handler or another core without volatile or atomic access | races |
| stack used while polling deeply nested tasks | reported only if the stack limit test sees it |

## 2. Forms

Taken from [`struct,classes-and-functions.md`](../../conventions/struct,classes-and-functions.md) (Sections 3 and 3.5). `mvc` takes the `$` forms
only.

```vetra
$import: core/async;                       # wakers, cancellation, executor (optional)

$async $fn: read_byte(*Device d) -> uint32 {
    $await mvc_woken(&d.ready);            # suspends until the interrupt handler wakes it
    $ret read_volatile(&d.data);
}

$fn: main() -> int64 {
    $var: $handle[uint32] byte <- read_byte(&device);    # the task: a variable here; nothing runs yet
    $var: uint32 v <- $await byte;                       # plain function: polls until finished
    $ret v as int64;
}
```

| Form | In an `$async` function | In a plain function |
| :--- | :--- | :--- |
| `$var: $handle[T] h <- f(args);` | the task lives inside the caller's task | the task is a local variable |
| `$await h`, `$await f(args)` | suspends until finished; answers the result | resumes the task in a loop: blocks |
| `$yield;` | suspends once | refused (`async_position`) |
| `h` | the pointer to the task (`ptr`) | the same |

Differences from the convention and from `compl`, stated rather than hidden:

| Subject | Convention and `compl` | `mvc` |
| :--- | :--- | :--- |
| start | a call starts the task and returns `$handle[T]`; a runtime runs it | nothing runs until polled: there is no hidden scheduler |
| storage | the runtime allocates; tasks have stacks of their own | the `$handle` variable is the storage, its size fixed at compile time; stackless |
| `await`, `ack` without `$` | statement aliases | not taken |
| `$spawn`, `~>`, `$async name = e`, `$select`, `$chan`, `$yld`, `ack`, `$routine`, async methods, sync tags | built or specified | refused as constructs `mvc` does not have |
| cancellation | `CancelToken`, `Deadline` trailing parameters | `CancelSource` and `cancel_source_*` functions (no methods in `mvc`); no deadline type: wake from the program's timer |

Where `await` may stand in an `$async` function: the whole statement, the whole initial value of a `$var`, the whole value of `$ret`. Anywhere else
(`x <- $await f();`, `a + $await f()`, a condition) a value computed beside it would be lost over the suspension: `async_position`.

Other refusals: `async_call` (an `$async` function called or used as a value), `async_order` (declare the awaited function above its user; so no
function awaits itself, directly or around a circle), `async_handle`, `async_operand`, `async_parameter` (slices, extended floats; results are scalars
of at most 8 bytes), `async_attribute` (`@naked`, `@interrupt`, `@abi`, `main`), `async_assembly`.

## 3. Tasks and states

| Offset | Field |
| :--- | :--- |
| 0 | state, 32 bits: 1 not started; 2 and on: after the corresponding suspension; 0 finished |
| 4 | reserved flags |
| 8 | result, 8 bytes |
| 16 | address of the resume function |
| 32 | parameters and local variables |

The compiler turns the function into `resume(task) -> bool`: it jumps to the place the state names, runs to the next suspension and answers false, or
finishes and answers true. All locals live in the task; only temporaries use the stack, and none is alive over a suspension. The change is made on the
intermediate code, so every back end carries it, with no operating system and no heap. A task is at least 32 bytes plus its locals, which includes the
tasks of everything it awaits by call; locals of sibling blocks share space.

## 4. Library

| File | Contents |
| :--- | :--- |
| `library/core/task.vtra` (added by `mvc`) | `MvcTask`, `mvc_task_poll`, `mvc_task_done`, `mvc_task_result` |
| `library/core/async.vtra` (imported) | `MvcWaker`, `mvc_wake`, `mvc_woken`, `mvc_woken_times`; `CancelSource`, `cancel_source_new`, `_cancel`, `_is_cancelled`; `MvcExecutor`, `mvc_executor_init`, `_add`, `_poll` over an array of task pointers of the program |

**Executor and wakers.** The executor polls every unfinished task once per round; a waker is a byte that a waiting task tests when it is polled.
Between rounds the program decides: wait for an interrupt, feed a watchdog, stop. There is no queue of ready tasks.

**Interrupt handlers** may call `mvc_wake` and `cancel_source_cancel` (one volatile byte). They must not poll, add or start tasks that other code
polls. On processors with more than one core, volatile bytes order nothing: use atomics (kernel profile).

**Cancellation** is cooperative: the task asks its source between steps. Not polling a task again abandons it without releasing anything.

**Blocking.** Plain `$await` blocks the caller. Inside a task, anything blocking blocks every task that shares its poller.

## 5. Targets

Written for every target of `mvc` at the level of the intermediate code; `wasm32` needed its function signature adjusted. None built or run. The user
profile has no asynchronous input and output: tasks there are cooperative state machines like anywhere else.

## 6. Written and untested

`middle/tasks.vtra`; the parser, lowering, borrow and `nano-debug` walker lines for `$async`, `$handle`, `$await`, `$yield`; `back/wasm/function.vtra`
(signature); `library/core/task.vtra`, `library/core/async.vtra`; test `tests/vdk/tools/mvc/run/async_tasks.vtra`. Not written: refusal cases for the
`async_*` codes, debug information for tasks, a leak or reentrancy check (none is planned: Section 1).
