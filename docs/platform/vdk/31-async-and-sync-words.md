# Asynchronous and synchronous words: shared meanings, `compl` state, executor requirements

Shared language page for `compl` and `mvc` ([`30-mvc-async.md`](30-mvc-async.md) follows it for meanings). Conventions are not changed by this
page: a meaning marked **proposed** waits for the owner.

**State of everything marked "written": untested.** It was compiled (compiler sources, and small programs as a syntax check); no program was run.

## 1. Owner rulings (2026-12-05)

| Ruling | Words |
| :--- | :--- |
| words for asynchronous work | "add/include these keywords as well for async operations along with $await, also keep: $future, $past, $present, $promise, $request,... so on !!!" and "also add additional keywords required as well since Vetra is a 100% async runtime language !!!" |
| what "100% asynchronous runtime" means | "I mean, compiled code will be as it is; code execution by executor and interpreter will be asynchronous that what 100% async runtime mean !!!" |
| synchronous marks | "now add some sync keywords as well to compiler: $sync, $on, $with, $from, $to, $at, .... so on for explicitly telling executor or interpreter to execute these functions or containers code segments synchronously !!!" |
| `mvc` only | marked code is mandatory for `mvc`; `compl` keeps accepting unmarked code, and accepts `$sync $fn` and `$async $fn` so that shared sources compile |
| `$race` and the `mvc` word meanings (decided 2026-12-05, "follow recommended") | `$race` cancels the losing tasks, one meaning for `mvc` and `compl`; written in `mvc` ([`30-mvc-async.md`](30-mvc-async.md)) |

So: **native code runs exactly as written** (an ordinary function is not made asynchronous). **The executor and the interpreter run code
asynchronously**, except where it is marked synchronous. Where native code writes `$async`, it behaves as described below.

## 2. Warning

Asynchronous code leaves memory and timing to the program. `compl` keeps its safety rules (nothing here removes a check), but they do not find a
lock or permit held across a wait that nobody releases, a routine that never gives its turn back, or a value nobody ever settles (a program whose
routines are all blocked stops with a deadlock panic; one that spins does not). The kernel preset refuses the asynchronous features.

## 3. Words the conventions define

| Word | `compl` | Note |
| :--- | :--- | :--- |
| `$async $fn`, `$handle[T]` | accepted | the call starts a routine at once and answers the handle; when it never waits, the handle already holds the value |
| `$await`, `await` | accepted | handle, channel, a structure with a `poll` function; now also `$future` and `$request` (written) |
| `$yield` | accepted | gives other routines a turn |
| `$yld` | accepted | generator values; unrelated to scheduling |
| `$spawn`, `~>`, `$async name = e` | accepted | |
| `$routine`, `$micro_routine`, `$nano_routine`, `$pico_routine` | accepted as spellings | differs: every routine is a task with a stack of its own; the four sizes of the convention are not built |
| `$chan[T]`, `$select` with `$timeout` and `$default` | accepted | |
| `handle.cancel()`, `task_cancelled()` | accepted | cooperative: waits return early |
| `$defer` | accepted | |
| `ack name;` | accepted, does nothing by itself | completion is signalled by the handle; stated here so that it is not read as more |
| `# <SYNC::..>` tag, `$kernels` regions | partly | see [`../../conventions/sync-regions.md`](../../conventions/sync-regions.md); it **changes native code** (it waits and joins) |
| `Deadline` and `CancelToken` trailing parameters | not compiler | library convention; not part of the compiler's library |
| `$shared_handle`, `join_all`, `$timeout(handle, d)`, `.cancel_on_timeout`, `JoinError` | missing | `handle.wait_ns(n)` is the time limit that exists |
| `$tc`, `$worker_pool`, `$par_for` lanes, `$pl` scheduling, `$async $mtd` | not probed or not built | no claim is made |

## 4. New words (meanings proposed for the owner)

| Word | Meaning | `compl` |
| :--- | :--- | :--- |
| `$future[T]` | the reading side of a value that is ready later | written: `$await f`, `is_ready()`, `wait_ns(n)`, `take()` |
| `$promise[T]` | the writing side: fulfils or fails the value exactly once (a second time panics) | written: `$promise[T]::new()`, `future()`, `fulfil(v)`, `fail(kind, payload)` |
| `$present f` | a look that does not wait: is the value there, and where | written: `f.present()` answers `Option[&T]` |
| `$past f`, `$past[T]` | the settled result of a finished operation, read only | written: `f.past()` answers `Option[$past[T]]`; `failed()`, `value()`, `error_kind()`, `error_payload()` |
| `$request[T]` | a submitted operation with a handle to await, to wait for within a time, or to cancel | written: `$request[T]::submit(handle)`, `$await r`, `wait_ns(n)`, `cancel()` |

### 4.1 Further words an asynchronous runtime language needs

| Need | Reason | Taken | `compl` |
| :--- | :--- | :--- | :--- |
| spawn | start work beside the caller | `$spawn`, `~>` (exist) | accepted |
| join | no work outlives its owner | a sync region joins; `$await` takes one result | `$join` as a statement refused by name |
| task group or scope | one owner for several routines, errors collected | the sync region is the scope | `$task_group` refused by name |
| select, any | first of several | `$select` (channels) | accepted; `$any` of handles not written |
| all | every result | await each, or a region | not written as a word (`$all` keeps its meanings) |
| race | first result wins, losers are cancelled | proposed `$race` | refused by name |
| yield | fairness without threads | `$yield` | accepted |
| cancel | stop work that is no longer wanted | `handle.cancel()` | `$cancel` as a statement refused by name |
| shield | a clean up step must not be cancelled half way | proposed `$shield`; today `$cancel:$defer` of a region | refused by name |
| defer | clean up on every exit | `$defer` | accepted |
| timeout, deadline | a wait needs a bound | `wait_ns(n)`, `$timeout` arm, region budget | `$timeout`, `$deadline` statements refused by name |
| sleep, interval | time without busy waiting; ticks that do not drift | `sleep_ns(n)`; `$interval::new(period_ns)`, `tick()` | `$interval` written |
| channel | pass values between routines | `$chan[T]` | accepted |
| backpressure | a fast writer must slow down | a channel with a capacity | `$backpressure` refused by name |
| stream, asynchronous iteration | consume values as they arrive; `$stream` already means redundant instruction streams (`operations.md`) | proposed spelling `$for $await x in s` | refused by name |
| lock, semaphore | limit and exclude across waits (a thread lock held across a wait blocks everybody) | `$semaphore::new(n)`; one permit is a lock; `acquire()`, `try_acquire()`, `release()`, `close()` | written |
| detach | work that intentionally outlives a scope must say so | `$spawn:$detach` in a region | `$detach` statement refused by name |
| asynchronous drop | closing may need a wait | proposed `$async_drop` | refused by name; `drop()` does not wait |

## 5. Runtime pieces in `compl`: library code, memory stated

All of it is Vetra source in `compl`'s library (`prelude.vtra`).

| Piece | How | Memory |
| :--- | :--- | :--- |
| scheduler (executor of native routines) | cooperative, one thread; ready queue | one page for its state |
| routine | a coroutine with a stack of its own | one mapping each. A routine that finishes before its first wait is released at once; **one that had to wait keeps its mapping until the program ends** |
| wakers | wait queues of the thing waited for | nodes from 4 KiB blocks, reused, never returned |
| cancellation | a flag in the routine, seen at its waits | none |
| timers | a sleep queue, monotonic clock | the queue nodes above |
| promise cells | generation checked: a side used after the value was taken panics | 64 KiB blocks per size (128 to 1024 bytes), reused, never returned; a value larger than 960 bytes is refused with a panic |
| semaphore | permits and a wait queue | one mapping, returned by `close()` |

A program that names none of these carries none of their code (checked for a trivial program: its output is byte for byte the one made before they
were added). **Kernel preset:** refused. A runtime over storage that the program supplies is not written.

## 6. Marks: file tags and `$sync`

### 6.0 The tag of a file (owner, 2026-12-05)

```text
# [$sync]: [$all]
# [$async]: [$all]
```

| Rule | Meaning |
| :--- | :--- |
| place | line 1, column 1, alone (trailing blanks allowed); `$lang: 6;` follows. It is a comment: every stage that does not know it reads the file unchanged |
| reach | marks everything in the file for the executor and the interpreter |
| later lines | in a file whose line 1 is a tag, a later line of exactly the same form marks what follows it up to the next such line; in a file without a tag on line 1 such a line is an ordinary comment |
| precedence | the nearest mark wins: the mark on a function, then the mark on its struct, class or `$impl` block (the block's before the struct's), then the tag line above it. A mark may be of the opposite kind to the tag |
| a struct's mark | covers its methods, including those of `$impl` blocks that carry no mark of their own. A struct without methods has no code: the mark then says nothing about its data, layout or the functions that use it |
| other selectors | only `[$all]` is defined; a line 1 that starts as a tag and is written otherwise is refused |
| not the sync tag | `# <SYNC::..>` is a different comment, keeps its meaning and changes native code |
| native code in `compl` | unchanged. `$sync` says what native code does, so nothing is said; an `$async` tag (and any tag when VBF or DCVBF is asked for) is answered with the warning `E1-2475` |
| `$async $struct`, `$async $cls`, `$async $impl` | accepted as marks of the container, with the same warning; they make no method a task natively. `$async $fn` and `$async $mtd` written on the function itself behave as before |
| joined units | the builder (`vcmd/build_compl.sh`) writes a tag as line 1 of the unit, every part keeps its own tag line, and a part without one gets the unit's tag so that it does not inherit the part before it |

All sources of `compl`, its prelude and its word table are tagged `$sync`.

### 6.1 Grammar

```text
mark     = "$sync" [ "(" [ clause { "," clause } ] ")" ] target ;
clause   = "$on" ":" ( "$task" | "$worker" | "$process" )
         | "$at" ":" ( "$entry" | "$exit" | "$each" )
         | "$from" ":" name | "$to" ":" name | "$with" ":" name
         | "$order" ":" ( "$program" | "$seqcst" | "$fenced" )
         | "$timeout" ":" duration ;
target   = function | method | class | struct | variable or container declaration | block | "$main" ;
```

| Place | Targets accepted |
| :--- | :--- |
| module level | `$fn` (also after `$unsafe`, `$const_time`, `$comptime`, `$extern`, decorators), `$cls`, `$struct`, `$impl`, `$var`, `$global`, `$main` |
| class or `$impl` body | `$mtd`, `$method`, `$fn`, `$static`, `$unsafe`, decorators |
| inside a body | a block `{ }`, `$var`, `$global` |

One thing is marked `$sync` or `$async`, never both at once (refused). Anything else after `$sync` is refused by name.

### 6.2 Meanings (all proposed)

| Word | Meaning for the executor and the interpreter | Why it is needed |
| :--- | :--- | :--- |
| `$sync` | run the marked thing synchronously: each operation it starts is complete before its next statement, and its steps are not run ahead of or beside each other; for a container, every operation on it completes before the next | the default there is asynchronous |
| `$on` | what is held while it runs: the task (default), the worker, the process (the strength order of the sync tag's `$wait`) | blocking a worker is a different cost from parking a task |
| `$at` | where completion is required: on entry, on exit, or after each statement | a segment may only need its results at its end |
| `$from` | the named handle, channel or mark must be complete before the marked thing starts | ordering between segments without a wait written in the code |
| `$to` | the named reader sees all of its effects complete when it ends | the other end of `$from` |
| `$with` | the named resource (lock, semaphore) is held for its whole duration and released on every exit | exclusion that follows the segment |
| `$order` | memory order of its effects | seen by other workers |
| `$timeout` | bound of each synchronous wait | a synchronous wait without a bound can stop everything |

Further words (a barrier of all marked tasks, an "until" condition) are not defined; writing them is refused.

### 6.3 What the marks do in native code

**Nothing.** Native code already runs as written. The compiler reads and checks the mark, says so with the warning `E1-2475` (once for each file),
and generates the same code. `$sync $async` and unknown clauses are errors. Names after `$from`, `$to` and `$with` are not resolved yet. Code that
needs native waiting and joining uses the sync tag `# <SYNC::..>`.

**VBF and DCVBF:** the record below is not written yet, so a request for either (`--emit-vbf`, `--emit-dcvbf`) with a `$sync` mark in the
program is refused: a mark is never dropped silently. A file tag is not recorded either; it is answered with the warning, not refused, because
the library carries one.

### 6.4 Clashes with existing uses (all stay valid)

| Existing use | Why it does not meet the mark |
| :--- | :--- |
| `$sync` the operator word (`<->`) | stands between two expressions; the mark begins a declaration or statement |
| "`$sync` types or wrappers" for shared data | a type position; not at the start of a statement |
| the `# <SYNC::..>` tag, its axes `$wait`, `$order`, `$timeout` | a comment; its meaning and effect are unchanged |
| `$with` as a context scope | a statement; the clause stands only inside `$sync( )` with `:` |
| `$from`, `$to` in `$transition` and elsewhere (`$from <- x`) | other parentheses; here only inside `$sync( )` with `:` |
| `$on` of state machine transitions | inside `$stmac`; same rule |
| `$timeout` arms of `$select` | after `case` |
| `$process` (start a process) | here only as the value of `$on:` |
| `$at` | not used before |

## 7. What compiled VBF and DCVBF must carry for the executor

Requirements only; the executor is held and is not the compiler's work. None of this is written yet. Rows and numbers are **pending registry rows**.

| Requirement | Content | Why |
| :--- | :--- | :--- |
| suspension points | every instruction that may suspend (await and take, channel send and receive, select, sleep, yield, semaphore acquire, join), by function and instruction ordinal, with its kind | today they are ordinary calls of library functions; an executor must not have to guess them from names |
| safe points | loop back edges and calls where the executor may switch away, and the guarantee that every live value is then in the frame | switching without damaging a computation |
| task identity | each start site: function, ordinal, whether the caller waits; at run time a task number, its parent and its scope | cancellation, errors and joins need the tree |
| blocking calls | every system or foreign call that may block, marked blocking; a foreign call counts as blocking unless declared otherwise | a blocking call must not stop the other tasks of a worker |
| asynchronous functions | the function flag (and the feature bit) for `$async` | callers must know a handle comes back |
| sync marks | proposed as rows of the core section of the sync tag ([`../vbf/36-sync-region-lowering.md`](../vbf/36-sync-region-lowering.md), kind 23) with a new form value `3` (mark): function, first instruction, count, region, flags (whole function), wait (`$on`), axis mask (`$at`, `$order`, `$timeout`), and name references for `$from`, `$to`, `$with` | the executor honours the mark without the source |
| file tags | the effective mark of every function after the precedence of Section 6.0, so that the executor needs no source | a tag is a comment and is lost with the source text |
| DCVBF | the written mark text with its extent, tag lines included | recovery of the source form |

**Meaning is fixed:** the executor may only reorder or run beside each other what the program's meaning allows. Effects of one task keep their
order, a value is complete before its first use, and a program computes under the executor what it computes natively; where a program has several
routines, only interleavings at suspension and safe points are allowed.

## 8. Questions for the owner

| Question | Taken until answered |
| :--- | :--- |
| the meanings of Sections 4 and 6.2 | as proposed |
| whether the library trees outside `compl` that `compl` compiles are to carry tags | their owners' work |
| whether a native warning for marks is wanted, or silence with only this page | warning, once per file |
