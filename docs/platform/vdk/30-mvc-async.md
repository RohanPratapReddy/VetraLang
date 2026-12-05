# `mvc`: synchronous and asynchronous code together

Owner words (2026-12-05), in order:

1. "also tell mvc to be mixture of sync + async as a feature since traditional kernel, Firmware, OS, drivers ... so on are coded only in sync based
   languages and needed a new functions and structs to wrap a process async manner since vetra provides this as built in !!!! but users must take
   caution since asyncs are hyperfast and memory and timing must be controlled since no guardrails are present in mvc and slight bug in async can cause
   panics and causes complete system to crash !!!"
2. "tell mvc to add/include these keywords as well for async operations along with $await, also keep: $future, $past, $present, $promise,
   $request,... so on !!!"
3. "also add additional keywords required as well since Vetra is a 100% async runtime language !!!"
4. "I mean, compiled code will be as it is; code execution by executor and interpreter will be asynchronous that what 100% async runtime mean !!!"
5. "now add some sync keywords as well to compiler: $sync, $on, $with, $from, $to, $at, .... so on for explicitly telling executor or interpreter to
   execute these functions or containers code segments synchronously !!!"

By statement 4, native code made by `mvc` runs as written: nothing in synchronous programs changes, and `mvc` has no hidden asynchronous runtime.

**State: written, untested.** A syntax compile was made on 2026-12-05: `mvc`, compiled by the stable compiler, rebuilt itself byte for byte, and
the sources of its tests, of the libraries named here and of small probe programs were compiled to assembly or objects. **No program was run**, so
no behaviour described here is confirmed.

## 1. Warning

Asynchronous code gives the program control over memory and timing. **`mvc` adds no safety net against misuse of it. A small error can trap, corrupt
memory or stop the whole system.** In a kernel or firmware there is nothing underneath to recover.

The existing development checks stay on and cannot be disabled in development (traps of generated code, the stack limit, the null pointer test of
firmware, budgets where the program supplies the hooks). **They do not catch any of the following:**

| Fault | What happens |
| :--- | :--- |
| a task resumed from two places at once (an interrupt handler or a second core polling what the main loop polls; a task that polls itself) | its state and locals are overwritten |
| a task copied byte by byte, or its address kept (in an executor, a global, another task) after the variable that holds it has ended | a copy resumes into the original's code with other data; a dangling pointer runs whatever is there |
| a pointer or reference passed to a task whose object ends before the task; a `$promise` used after its `$future` has ended | use of dead memory; the borrow check does not model suspension |
| a reference used inside a `$defer` block and moved or ended before the block runs | the borrow check sees the block where it is written only |
| memory that is not a task given to `mvc_task_poll`, an executor or a `ptr` that names a task of another value type | a call through whatever lies at the resume address, or a result read as another type |
| a task kept by pointer and never polled again | it never finishes, and what it holds stays held |
| a lock or a disabled interrupt held across `$await`, `$yield`, `$join` or `$race` | deadlock, or interrupts off for an unbounded time |
| a step between two suspensions that runs too long; a plain `$await` on something nobody will settle | everything else stops; the time budget notices only if the program's timer interrupt still runs |
| a wake before the waiter looks, counted once; two tasks sharing one waker | lost or stolen wakes |
| a promise settled from an interrupt handler or another core while the reader runs on a weakly ordered processor; two writers racing | no ordering is guaranteed; both writers may pass the "once" test |
| data shared with an interrupt handler or another core without volatile or atomic access | races |
| stack used while polling or dropping deeply nested tasks | reported only if the stack limit test sees it |
| a trap or `$sys_exit` | no `$defer` block runs |

## 2. Words

`$` forms only. "Convention" rows take their meaning from the conventions; **"proposed" rows have no convention and wait for the owner**. The compiler
pass is asked to keep one meaning for both.

| Word | Source | Form in `mvc` | Meaning |
| :--- | :--- | :--- | :--- |
| `$async $fn` | convention | declaration | a function compiled into a resumable task |
| `$handle[T]` | convention | local variable, parameter | a task; the variable is its storage; **lazy**: runs when polled |
| `$await` | convention | `$await h`, `$await f(a)` | wait for the end and take the value; traps if the task ended without one |
| `$yield` | convention | statement in `$async` | give up the turn once |
| `$spawn` | convention | `$var: $handle[T] h <- $spawn f(a);` | start without waiting: the task is handed to the program's `mvc_spawn_task`; taken back and ended with the scope of `h`. Required form: there is no hidden scheduler to own it |
| `$defer` | convention | `$defer { }`, also in synchronous functions | run when the scope is left, last first; the block does not `$ret`, or `$break`/`$continue` a loop around it |
| `$cancel` | proposed (convention has `h.cancel()`) | `$cancel h;` | ask a `$handle` or `$request` to stop; it observes this at its next resume, runs its `$defer` blocks and ends without a value; cancelling a finished task does nothing, as `cancel` is idempotent in the conventions |
| `$join` | proposed (convention has `join()`, `join_all`) | `$join a, b;` | resume all in turn until all are finished; takes no values and does not trap on one that ended without |
| `$race` | proposed, required to wait for the first of several | `$var: usize k <- $race(a, b);` | resume in turn until one is finished; its position from 0; the others stay |
| `$future[T]` | proposed (given by the owner) | `$var: $future[T] f;`, parameter | the reading side of a value that will be ready later; declares the cell |
| `$promise[T]` | proposed (given by the owner) | `$var: $promise[T] p <- f;`, parameter | the writing side: `p <- value;` fulfils |
| `$fail` | proposed, required: a writer must be able to give up | `$fail p <- code;` | ends the future without a value; settling twice, by either form, traps |
| `$request[T]` | proposed (given by the owner) | `$var: $request[T] r <- f(a);` | an operation submitted at once with its parameters (runs to its first suspension), to await, limit or cancel |
| `$present` | proposed (given by the owner) | `$present x` is `bool` | non-blocking look: finished with a value. Never resumes, never waits |
| `$past` | proposed (given by the owner) | `$past x` is the value | the settled result of a finished operation, read only, kept in its variable (no history without storage); traps if not present |
| `$failed` | proposed, required: ask without trapping | `$failed x` is `bool` | finished without a value (cancelled, or `$fail`) |
| `$sync` | owner (statement 5); [shared page](31-async-and-sync-words.md) section 6 | the mark of a function (Section 2.1), also before `$struct`, `$union`, `$enum`, a variable, an `$extern` block, or a block | for executor and interpreter; **`mvc`'s native code is the same with and without it**, and the build says so once for clauses, blocks, containers and variables (`note[sync_native]`). In an `$async` function a `$sync` block does not suspend (`sync_suspends`) |

Refused by name (`async_unbuilt` unless noted):

| Word | Why |
| :--- | :--- |
| `$yld`, `$iter[T]` | convention (generators); not written |
| `$timeout` outside `$select`, `$deadline` | convention proposals needing a time type; use `mvc_within` over the program's timer. `$timeout` as an arm of `$select` is written (Section 2.2) |
| `$chan::new`, `ch.recv()`, `cap: 0` | a channel is a variable; `recv` answers an `Option`, which `mvc` has not (`channel_recv`); a rendezvous channel is not built (`bad_channel`) |
| `$channel`, `$stream`, `$detach`, `$shield` | recommended further words, proposals only: `$stream` a source of many values; `$detach` a spawned task that outlives its scope (needs storage that is not a local); `$shield` a region that defers cancellation |
| `~>` | convention (launches routines, which `mvc` has not) |
| `ack`, `await` without `$`, `$async name = e`, `$routine` | statement aliases and routine forms `mvc` does not take |

Other refusals: `async_call`, `async_order` (declare an awaited function above its user; so nothing awaits itself), `async_handle`, `async_operand`,
`async_parameter`, `async_attribute`, `async_assembly`, `async_position`, `defer_escapes`, `defer_suspends`, `sync_form`, `spawn_hook`.

### 2.1 Every function says how it runs (owner, 2026-12-05)

`mvc` refuses a function that does not say whether it runs synchronously or asynchronously (`error[unmarked_function]`; the message shows the line and
what to write). `compl` accepts unmarked code; this rule is `mvc`'s alone.

| How | Written | Reach |
| :--- | :--- | :--- |
| mark on the function | `$sync $fn: f() -> void { }`, `$async $fn: g() -> void { }`; `$sync $extern: "C" { }` marks each function of the block | that function; comes before every tag |
| tag of the file | line 1, column 1, exactly `# [$sync]: [$all]` or `# [$async]: [$all]`; `$lang: 6;` follows | every function of the file |
| tag of a part | in a file whose line 1 is a tag, a later line of exactly that form | what follows it, up to the next such line (joined units) |

* The nearest mark wins, and may be the opposite of the tag. `mvc` has no methods and no `$impl`, so no mark of a container stands between the two.
* A line 1 that begins `# [$sync]` or `# [$async]` and is written otherwise is refused (`malformed_file_tag`). In an untagged file such lines
  further down are ordinary comments. `# <SYNC::..>` is another comment and keeps its meaning.
* **An `$async` tag compiles every function of the file into a task**, as `$async $fn` does, unless the function is marked `$sync`. A foreign
  function runs as its library does: under an `$async` tag it must be written `$sync $fn` (`mark_conflict`).
* `$sync(..)` takes the clauses of the shared page, section 6.1 (`$on`, `$at`, `$from`, `$to`, `$with`, `$order`, `$timeout`); anything else, or a
  clause without parentheses, is `sync_clause`. Names after `$from`, `$to` and `$with` are not resolved.
* `$async $struct`, `$async $union`, `$async $enum` are accepted with `note[mark_without_methods]`.
* **What an executor reads:** a section that is not loaded (`.mvc.marks` in ELF, `.custom_section.mvc_marks` in `wasm`, `.mvcmk` for Windows,
  `__DATA,__mvc_marks` for Mach-O) with one line for each compiled function: `sync name`, `async name` or `unmarked name`. Routines written in
  assembly are not listed. Raw and `HEX` images have no sections and so no record.

**The named exception** (owner: "keep option A"). The command line word `--unmarked-sources=compl` accepts unmarked functions in sources that name
the unmarked `compl` or seed sources. It is never a default, is implied by no other word, is refused outside the user profile or with a chip
(`unmarked_exception`), never covers library files, and every file in which it was used is listed (`note[unmarked_sources]`). The compiler pass has
since tagged its sources, prelude and word table, so **the exception is probably no longer needed; this is unverified** (nothing was built). It stays
until a verified build or the owner removes it. `build_mvc.sh` does not use it.

**Differences from the shared page, to be settled:** natively `compl` leaves the code under an `$async` tag unchanged (warning `E1-2475`), while `mvc`
makes tasks of it, because `mvc`'s `$async` is native. `$timeout` takes a number and a unit written apart (`250 ms`), since `mvc` has no suffixed
numbers.

### 2.2 Typed channels and `$select`

**Written; syntax compiled only, no program run.** `$var: $chan[T, cap: N] name;` (module or local variable, field; a parameter is `*$chan[..]` or
`&mut $chan[..]`). `T` is a scalar or pointer of at most 8 bytes, `N` at least 1. The variable is the storage: 16 bytes of counts and `N` places;
all zero is an empty open channel; it has no initial value. A channel is shared by the tasks of one flow of control: **no interrupt handler, thread
or other processor may touch it.**

| Form | Where | Meaning |
| :--- | :--- | :--- |
| `ch.send(v)` | `$async` | wait for room; `true` when the value went in, `false` when the channel is closed (`compl` answers a `Result`) |
| `$await ch` | `$async` | wait for the oldest value; a closed channel with nothing left traps, as `recv_value` of `compl` panics |
| `ch.try_send(v)`, `ch.try_recv(&v)` | anywhere | `bool`; never wait. `try_recv` fills `v` (`compl` answers an `Option`) |
| `ch.close()`, `ch.is_closed()`, `ch.len()`, `ch.capacity()` | anywhere | as in `compl` |
| `$select { arms }` | `$async`; anywhere with `$default` | the first ready arm runs; each evaluation starts one arm further on (`compl` picks at random) |
| `case x <- ch: { }`, `case _ <- ch: { }` | arm | ready when a value waits or the channel is closed. A closed, drained channel traps for a name and is simply taken with `_` |
| `case ch <- v: { }` | arm | ready with room or when closed; sending into a closed channel traps. `v` is computed once, before waiting |
| `$timeout(d): { }`, `case $timeout(d): { }` | arm | `d` nanoseconds, or a unit apart (`ns`, `us`, `ms`, `s`). The program defines `$fn: mvc_time_now() -> uint64` (`time_hook`) |
| `$default: { }` | arm | taken when nothing is ready; excludes `$timeout` |

Refusals: `channel_wait` (waiting in a plain function), `select_arm`, `bad_channel`, `channel_recv`, `time_hook`. Waiting follows the placing rule
of `$await` (`async_position`). Files: `middle/channels.vtra`, `library/core/channel.vtra`, `library/core/selecttime.vtra`; tests `run/channels`,
cases `channel_*` of `refuse/cases.txt`.

## 3. Compared with the conventions and `compl`

| Subject | Convention and `compl` | `mvc` |
| :--- | :--- | :--- |
| start | a call starts the task and returns `$handle[T]`; a runtime runs it | nothing runs until polled (`$request` runs to the first suspension; `$spawn` hands over) |
| storage | the runtime allocates; tasks have stacks of their own | the variable is the storage, its size fixed at compile time; stackless |
| a second `$await` | a type error | answers the value again |
| failure | `Result`, `JoinError` | no such types: `$await` and `$past` trap, `$failed` and `$present` ask |
| dropping a handle | cancels | the same: the end of the scope cancels an unfinished `$handle` or `$request` and resumes it once, so its `$defer` blocks run |
| cancellation | `CancelToken`, `Deadline` parameters | `$cancel`; `CancelSource` and `cancel_source_*` functions; no deadline type |

In an `$async` function `$await` and `$race` stand as a whole statement, a whole initial value of a `$var` or a whole value of `$ret`
(`async_position`): a value computed beside them would be lost over the suspension.

## 4. Tasks and states

| Offset | Field |
| :--- | :--- |
| 0 | state, 32 bits: 1 not finished, not suspended; 2 and on: after the corresponding suspension; 0 finished |
| 4 | flags, 32 bits: 1 cancellation asked; 2 ended without a value |
| 8 | result, 8 bytes (code of a failed promise) |
| 16 | address of the resume function |
| 32 | parameters and local variables |

An `$async` function becomes `resume(task) -> bool`: it jumps to the place the state names, runs to the next suspension and answers false, or finishes
and answers true. All locals live in the task; only temporaries use the stack, and none is alive over a suspension. After every suspension, and
before the first statement, cancellation is observed. A future is a header whose resume function only looks. The change is made on the intermediate
code, so every back end carries it, with no operating system and no heap. A task is at least 32 bytes plus its locals, including the tasks of what it
awaits by call.

A `$defer` block is compiled once; each way out of its scope jumps into it and back. Its locals keep their space.

## 5. Library

| File | Contents |
| :--- | :--- |
| `library/core/task.vtra` (added by `mvc`) | `MvcTask`; `mvc_task_poll`, `_done`, `_present`, `_failed`, `_result`, `_cancel`, `_drop` |
| `library/core/async.vtra` (imported) | `MvcWaker`, `mvc_wake`, `mvc_woken`, `mvc_woken_times`; `CancelSource`; `MvcExecutor` (`_init`, `_add`, `_poll`, `_remove`) over an array of task pointers of the program; `mvc_within` (time limit counted in wakes of the program's timer); `MvcChannel` (`_init`, `_close`, `_try_send`, `_try_receive`, `_send`, `_receive`) over bytes of the program |
| `library/core/spawn.vtra` (imported) | `mvc_spawn_use`, `mvc_spawn_task`, `mvc_spawn_end` over an executor; a spawn without one, or into a full one, traps. A program may define its own two functions instead |
| `library/core/pace.vtra` (imported; the program defines `mvc_time_now`) | for `$semaphore`, `sleep_ns`, `$interval` and a deadline of the shared page: `MvcSemaphore` (`mvc_semaphore_init`, `_try_acquire`, `_acquire`, `_release`, `_close`), `mvc_sleep_ns`, `MvcInterval` (`mvc_interval_init`, `_tick`), `mvc_deadline`. These are library names, not the words; one flow of control. Syntax compiled only (test `run/pace`, not run) |
| `library/core/channel.vtra`, `selecttime.vtra` (added by `mvc`) | what Section 2.2 needs at run time |

**Executor and wakers.** The executor polls every unfinished task once per round; a waker is a byte that a waiting task tests when it is polled.
Between rounds the program decides: wait for an interrupt, feed a watchdog, stop. There is no queue of ready tasks.

**Interrupt handlers** may call `mvc_wake`, `cancel_source_cancel` and settle a promise they alone write (single core). They must not poll, add or
start tasks that other code polls, and must not use `MvcChannel`. On processors with more than one core nothing here orders memory: use atomics
(kernel profile).

**Blocking.** Plain `$await`, `$join` and `$race` block the caller. Inside a task, anything blocking blocks every task that shares its poller.

**Debug information (`-g`, ELF on the 64 bit targets).** Beside the line table a section that is not loaded, `.mvc.tasks`, holds text lines:
`task NAME bytes N`; `state NAME NUMBER FILE:LINE`, followed by `awaits OFFSET` when a task made by `$await f(a)` lives there;
`local NAME VARIABLE OFFSET SIZE FILE:LINE`. Offsets count from the start of the task, whose first 4 bytes are the state (0 finished, 1 not
finished and not suspended, 2 and on as listed). With a memory dump or a debugger script this says where a task stands and where its values are.
It is not DWARF: no debugger reads it by itself, and the program cannot read it while running. **Written, untested.**

## 6. Targets

Written for every target of `mvc` at the level of the intermediate code; `wasm32` needed its function signature adjusted. None built or run. The user
profile has no asynchronous input and output: tasks there are cooperative state machines like anywhere else.

## 7. Written and untested

All of it: `middle/tasks.vtra`, `middle/defers.vtra`; the parser, lowering, borrow and `nano-debug` walker lines; `back/wasm/function.vtra`;
`library/core/{task,async,spawn}.vtra`; tests `run/async_tasks`, `run/async_words` and the `async_*` and `sync_*` cases of `refuse/cases.txt`
(never run). Also written and untested: the strict marks, file and part tags, clauses of `$sync`, the exception and the marks section
(`middle/marks.vtra`, lines in `front/syntax.vtra` and `command/main.vtra`); the tag on the sources of `mvc`, its libraries, `vlib/mvc` and the
tests; the refusal cases `unmarked_*` and `sync_*`. `tests/vdk/tools/mvc/{bootstrap.sh,subset.sh,run_tests.sh}` are not tracked and were not
updated. Also written and untested: the `-g` record of tasks (`back/debug.vtra`, test `run/task_debug`); typed channels and `$select`
(Section 2.2). Not written: generators, time types, DWARF types and variables (for tasks and plain functions), a leak or re-entrancy check (none is planned:
Section 1). Locks, schedulers and deadlock handling: [`33-mvc-locks-schedulers-deadlocks.md`](33-mvc-locks-schedulers-deadlocks.md).
