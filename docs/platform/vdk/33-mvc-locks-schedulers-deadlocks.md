# `mvc`: locks, schedulers and deadlock handling for tasks

Owner words (2026-12-05):

1. "also tell mvc executor to have this locks and deadlocks resolvers and schedulers since concurrency and async produces these, similarly queue this in
   executor and interpreter as well !!!"
2. "for locks, deadlocks and scheduling use Earliest Eligible Virtual Deadline First based approach. message mvc agent and also queue this for executor
   and interpreter as well !!!"
3. "no EEVDF + other approaches not just EEVDF !!!"

So Earliest Eligible Virtual Deadline First (EEVDF) is the basis and the default, beside other schedulers, lock protocols and deadlock methods, all
chosen by the program and combined where that is sound.

**State: design, with the library code of Section 9 written and untested** (compiled to assembly as a syntax check on 2026-12-05; never run). It is
library code in `mvc` over storage the program supplies: no heap, operating system, timer or thread of its own.

## 1. Limits that hold for everything below

| Limit | Meaning |
| :--- | :--- |
| cooperative | tasks of `mvc` have no stacks. Nothing preempts them: a poll runs until the task suspends |
| one processor | one scheduler and its tracked locks belong to one core; interrupt handlers may only call `runtime_sched_post`. What is for several cores is separate: Section 6.1 |
| no real time guarantee | EEVDF shares the processor fairly; it does not bound a response time. Priorities, deadlines and admission tests are only as good as the longest step and the declared costs |
| tracked locks only | detection and prevention know `MvcLock`. Futex mutexes, spin locks, interrupt locks, channels, hardware waits and hand written flags are invisible |
| bounds | at most 1,024 entities for each scheduler; `MVC_HOLDS` (8) locks held, and 8 maxima declared, by one entity; weights 16 to 4,096; slices 1 to 65,535 ticks |
| cost | choices, inheritance and detection scan the entity array: from linear to cubic in the number of entities. Suited to tens of tasks, not thousands |

## 2. Entities and bands

The program supplies an array of `MvcEntity` and an `MvcSched`. An entity is a task given to the scheduler, or a **synchronous context** (plain code that
is not scheduled but takes locks). The entity number is the owner identity of every lock operation, written explicitly: there is no hidden "current task".

Entities lie in bands. A higher band with something ready always runs first.

| Band | Policies (one for each scheduler) | Guarantee | Unsafe when |
| :--- | :--- | :--- | :--- |
| deadline | earliest deadline first (default), or rate monotonic | order by absolute deadline, or by period; an admission test on declared costs | a cost is declared too small or a step is long: deadlines are missed silently unless the program looks |
| priority | fixed priority 0 to 255, equal ones in turn | the highest ready priority runs | it starves every band below for as long as it is ready |
| fair | EEVDF (default), cooperative first in first out, round robin, stride, lottery, multilevel feedback | Section 3 and the table below | first in first out: a task that only yields keeps the processor |
| idle | in turn | runs when nothing else is ready | never runs on a busy system |

| Fair policy | Choice | Fairness | Extra state |
| :--- | :--- | :--- | :--- |
| `MVC_FAIR_EEVDF` | earliest virtual deadline among the eligible | by weight, bounded lag, latency by slice | virtual time, deadline, lag |
| `MVC_FAIR_FIFO` | oldest ready; stays until it waits, sleeps or ends | none | arrival number |
| `MVC_FAIR_ROUND_ROBIN` | in turn; keeps the turn for its slice of ticks | equal turns, weights ignored | turn number |
| `MVC_FAIR_STRIDE` | smallest pass; pass grows by ticks divided by weight | by weight, deterministic | pass |
| `MVC_FAIR_LOTTERY` | drawn with weights as tickets (seed from the program; **not** random enough for security) | by weight in the long run only | generator state |
| `MVC_FAIR_FEEDBACK` | lowest of 4 levels, then in turn; a used slice goes down a level and doubles the slice, a wait goes up; all rise every `MVC_BOOST` ticks | favours tasks that wait often | level |

**Refused:** `MVC_FAIR_STEALING` is named and refused by `runtime_sched_init`: one scheduler belongs to one core. Work stealing between cores is a pool of
its own (Section 6.1).

**Reservation for the lower bands.** Strict bands can starve those below. `runtime_sched_share(s, ticks, window)` keeps `ticks` of every `window` for the
fair and idle bands while they have something ready: the upper bands run first, and the lower ones are put first once what is left of the window is
only what they are still owed. Unused reservation is not carried over; the admission test of the deadline band loses the same share
(`runtime_sched_share` refuses if the declared costs no longer fit). Steps are not interrupted, so the share is only as exact as steps are short, and a
deadline closer than the reservation can be missed. 0 ticks removes it. Without a reservation nothing changes.

## 3. EEVDF

| Notion | Here |
| :--- | :--- |
| weight `w` | share asked for; 1,024 is the ordinary weight |
| virtual time of an entity `v` | grows by ticks used times 1,024 times 1,024 divided by `w` |
| virtual time of the queue `V` | weighted mean of `v` over the ready fair entities |
| lag | `V - v`: positive means the entity is owed service |
| eligible | `v <= V`, tested as `key * W <= S` with sums, without division |
| slice `r` | ticks requested at a time; a smaller slice gives earlier deadlines, so sooner and shorter turns |
| virtual deadline | `v + r` in virtual units; renewed when `v` reaches it |
| choice | earliest virtual deadline among the eligible |
| leave (wait, sleep, end) | the lag is saved, limited to two slices either way |
| join (start, wake) | placed at `V` minus the saved lag, scaled for its own weight in the new mean: sleeping gains nothing and forgives nothing beyond the limit |

**Arithmetic** is integer only (no floating point). Virtual time is 64 bits and wraps; every comparison is of distances from a moving reference, placed
2^34 units below the mean, so wrapping does not disturb the order. Weight, slice and charge bounds keep all sums inside 64 bits.

**Simplifications against kernel implementations:** negative lag is not kept by leaving a sleeper in the queue; it is saved and limited. Choice is a
linear scan, not a tree.

**A slice in a cooperative world** is a measure of accounting, not an interruption: a task that overruns is charged for all it used (up to 65,535 ticks
for one step) and waits longer afterwards. **Time** comes from a clock function of the program; without one every poll counts as one tick, and sleep and
time limits are counted in polls.

**Preemption** needs stacks to switch, which tasks do not have:

| Target | What preemption would need |
| :--- | :--- |
| firmware (AVR, Cortex-M, RISC-V, Xtensa) | a timer interrupt and a context switch between stacked threads, written by the program |
| kernel | `library/kernel/context` and a timer handler; `runtime_sched_pick` and `runtime_sched_charge` can drive such threads. The kernel library's own round robin scheduler is not changed |
| user programs | threads are scheduled by the operating system; this scheduler does not schedule them |
| `wasm32` | not available |

## 4. Locks

### 4.1 Tracked locks (sync and async code)

One type, `MvcLock`, holds units; a request takes some of them.

| Kind | Capacity | Notes |
| :--- | :--- | :--- |
| mutex | 1 | one owner; taking it again is refused |
| reader writer, in order | 65,535 | a reader takes 1, a writer all; waiters served in order, so writers are not passed |
| reader writer, readers first | 65,535 | readers pass a waiting writer: **writers can starve** |
| reader writer, writers first | 65,535 | writers go before readers: readers can starve |
| semaphore | chosen | units taken and returned by the holder that took them |

* `runtime_lock_acquire` (`$async`) waits by suspending: the scheduler does not poll a waiter. `runtime_lock_try` never waits. `runtime_lock_acquire_sync`, for
  plain code, runs other tasks until the units arrive; it answers `MVC_SYNC_STALLED` when nothing can run. It nests the stack and charges the caller's
  step with their time.
* Release hands the units to the next waiter directly: no barging.
* **Order of waiters** (per lock): the scheduler's order (default) or arrival. The scheduler's order is: band; deadline or priority inside the upper
  bands; under EEVDF those owed service first, then the earlier virtual deadline they would have if they joined now; else arrival. In the fair and idle
  bands a waiter passed 16 times goes first.
* A cancelled waiter leaves the queue; units granted but not yet seen are returned. Units **held** are returned only by the task's own code: write
  `$defer { runtime_lock_release(..); }` after every successful acquire.

| Protocol (per lock) | Effect | Cost and limit |
| :--- | :--- | :--- |
| none | | priority inversion is possible |
| inheritance | holders take the best band, priority, deadline, period and the largest weight of their waiters, through chains; under EEVDF an earlier virtual deadline is passed on too | recomputed on each change; the weight is the largest, not the sum |
| ceiling | whoever holds it runs in the priority band at least at the lock's ceiling | the program must set the ceiling to the highest user; too low protects nothing |

### 4.2 Other locks, not tracked

| Lock | Where | Note |
| :--- | :--- | :--- |
| futex mutex | `library/user/lock` | operating system threads; sleeps in the system |
| ticket spin lock | `library/kernel/spinlock` | order of arrival, several cores; never across a suspension |
| blocking mutex and semaphore of kernel tasks | `library/kernel/waiting` | for stacked kernel tasks |
| interrupt lock | `MvcIrqLock` (`library/core/executor`) | single core: the program supplies save and restore of the interrupt state; works where there are no atomics (firmware); never across a suspension; no protection from other cores or from non maskable interrupts |
| lock free | `library/core/ring` and volatile single writer flags | one writer and one reader only |

| queue (MCS) lock | `MvcQueueLock`, `MvcQueueNode` (`library/core/queuelocks`) | several cores or threads (atomics: kernel and user profiles); each waiter spins on its own node, order of arrival; `runtime_queue_try` |
| sequence lock | `MvcSequence` (`library/core/queuelocks`) | readers never block the writer and read again; writers need a lock of their own; data read while written must be volatile or relaxed atomic |
| ticket lock of the job pool | `MvcTicket` (`library/core/cores`) | as the kernel library's spin lock, without a processor hint |

Tracked locks across cores and read copy update are in Sections 6.3 and 6.4. Lock free structures with several writers are **not written**.

## 5. Deadlocks

The program selects any combination in `runtime_sched_deadlocks`, except wait die together with wound wait, which is refused.

| Method | Flag | Guarantee | Needs | Cost, limits, unsafe cases |
| :--- | :--- | :--- | :--- | :--- |
| declared lock order | `MVC_DEAD_ORDER` | no cycle among ranked locks: a request for a rank not above every rank held is refused | a rank other than 0 on every lock | constant; refuses safe programs that take out of order |
| detection | `MVC_DEAD_DETECT` (default) | finds, when a request has to wait, every set of waiters that no running holder can release, counted units and queue order included | nothing | quadratic to cubic; assumes every entity that is not waiting will release; sees tracked locks only |
| avoidance (banker) | `MVC_DEAD_BANKER` | units are granted only if every declared maximum can still be met in some order | `runtime_lock_claim` for every lock an entity will take | cubic at each grant; delays safe requests; useless against untracked waits |
| wait die | `MVC_DEAD_WAIT_DIE` | an entity younger than one it would wait for (a holder, or a waiter in front) is refused instead of waiting, so no cycle | the refused releases all and retries; its age is kept | needless refusals; a retry loop without a pause is a livelock |
| wound wait | `MVC_DEAD_WOUND_WAIT` | an older requester marks younger holders; a marked one is refused at its wait or next request | marked entities release when refused | never forces: a marked holder that asks for nothing more simply finishes |
| time limit | argument of a request | a wait ends with `MVC_SYNC_TIMEOUT` | a clock, or polls as ticks | says nothing about the cause; also fires without deadlock |

### 5.1 Resolution of a detected deadlock

| Resolution | What happens | Safety |
| :--- | :--- | :--- |
| `MVC_RESOLVE_STOP` (default) | the program's report function is called, then the program stops with a trap, so a development build shows the lines | safe: nothing is broken. In firmware and kernels the system stops |
| `MVC_RESOLVE_REFUSE` | the request that closed the cycle answers `MVC_SYNC_DEADLOCK` | safe; the requester must release and may retry |
| `MVC_RESOLVE_WITHDRAW` | a chosen victim's wait ends with `MVC_SYNC_DEADLOCK` at its suspension point | safe if the victim's code releases on that answer |
| `MVC_RESOLVE_CANCEL` | the victim's task is cancelled; its `$defer` blocks run | **unsafe** if data under a lock is half changed, or the locks are not released in `$defer`: a task that ends holding units is reported and stops the program |
| `MVC_RESOLVE_HANDLER` | the program's function names the victim among the deadlocked (then withdrawn); another answer stops as above | the program's responsibility |

**A lock is never broken or taken away.** **Victim choice:** among the deadlocked, fewest times chosen before; then the lowest band; then the least lag
(has had more than its share); then the later virtual or absolute deadline; then the youngest.

**What to change:** `runtime_sync_advice(code)` answers a sentence for each code. **Source lines:** in a development build `mvc` writes
`runtime_lock_line(s, me, "path:line")` before each `runtime_lock_acquire`, `runtime_lock_acquire_sync` and `runtime_lock_try` whose scheduler and entity operands are
names, fields or addresses of them (other operands: no line). A report function reads `line` of an entity (its latest request) and of its holds. The
program may name its own place with `runtime_lock_site`; the trap's call chain gives lines too.

### 5.2 Starvation and livelock

| Case | Handling | Left to the program |
| :--- | :--- | :--- |
| fair entities | EEVDF, stride and turns do not starve | first in first out can |
| strict bands | none | a ready upper band starves the rest; `runtime_sched_starved` names a ready entity not run for a given time |
| lock waiters | a waiter passed 16 times goes first (fair and idle bands) | readers first and writers first starve the other side |
| repeated victims | the fewest times chosen is preferred | back off (sleep) before a retry |
| livelock (all run, none progresses) | **not detected** | watchdog over the program's own progress |

### 5.3 What cannot be detected

Waits on untracked or hand written synchronisation, channels and futures that nobody will settle, hardware that never answers, interrupt handlers,
other cores and other processes, a sleeping holder that wakes only to wait for the waiter outside a lock, a holder further down the stack of nested
synchronous waits (the inner wait ends with `MVC_SYNC_STALLED`), and a holder in an endless step.

## 6. Interrupts and cores

An interrupt handler calls only `runtime_sched_post` (a byte the scheduler consumes to wake a parked entity) and the single writer functions of
[`30-mvc-async.md`](30-mvc-async.md). It takes no tracked lock. Data shared with handlers needs `MvcIrqLock` or volatile single writer rules.

### 6.1 Several cores (`library/core/cores`)

Needs atomics (kernel and user profiles). The program makes the cores or threads.

| Object | Meaning |
| :--- | :--- |
| `MvcCores` over `MvcCoreQueue[n]` and `n * capacity` words | one queue for each core. `runtime_cores_submit(c, core, job, task)`; at most `capacity` jobs are unfinished at once, so a queue can always take its job back |
| `runtime_cores_run_one(c, core)`, `runtime_cores_run` | resume the core's oldest job, else **steal** the oldest of another core; unfinished jobs go to the queue of the core that ran them |
| `MvcJob`, `runtime_job_done`, `runtime_job_wait`, `runtime_job_cancel` | a submitted task is touched by nothing else until done; cancellation is a request the next core passes on |
| `MvcPostBox`, `runtime_post_remote`, `runtime_post_deliver` | another core asks for a post to an entity below 32; the scheduler's core delivers |

Limits: nothing sleeps, so cores spin while jobs only wait; a queue lock is a spin lock (a preempted user thread holding it stalls the others); no
priorities or fairness between queues; `MvcSched`, `MvcLock`, channels, futures and promises stay single core.

### 6.2 Stacked kernel tasks (`library/kernel/adapter`)

`runtime_kernel_task_add` makes a stacked task of the kernel scheduler that drives one asynchronous task, yielding at each of its suspensions;
`runtime_kernel_await` does the same inside a stacked task; `runtime_kernel_wait` lets an asynchronous task wait for a stacked one. Cooperative, one core.
Tracked locks are not shared between the two schedulers.

### 6.3 Tracked locks across cores (`library/core/crosslocks`)

Written 2026-12-05, compiled only. Needs atomics with fetch and add (kernel and user profiles; refused by the compiler on Xtensa and SPARC).

| Item | Meaning |
| :--- | :--- |
| `MvcCrossDomain` over `MvcCrossOwner[n]` | owners are numbers, one for each context that takes locks; 8 locks held by an owner |
| `MvcCrossLock` | a mutex, handed to the longest waiter; a rank for ranked domains |
| `runtime_cross_acquire` (`$async`), `runtime_cross_acquire_sync` (spins), `runtime_cross_try`, `runtime_cross_release` | a limit in polls or spins, 0 without |
| prevention | a ranked domain refuses a request whose rank is not above every rank held (`MVC_SYNC_ORDER`) |
| detection | every request that has to wait follows holder and wait of each owner; a cycle among the locks of the domain answers `MVC_SYNC_DEADLOCK`, or stops (`MVC_RESOLVE_STOP`) |

Limits: one ticket lock guards a whole domain; mutexes only, no inheritance, no scheduler order; a waiting task is polled; cycles through
`MvcLock`, another domain, a spin lock or any other wait are not seen; not for interrupt handlers.

### 6.4 Read copy update (`library/core/rcu`)

Written 2026-12-05, compiled only. Readers mark entry and exit in a slot of their own (`runtime_rcu_read_begin`, `runtime_rcu_read_end`, nesting
allowed); a writer publishes the address of a new copy (`runtime_rcu_publish`), begins a grace period (`runtime_rcu_start`) and reuses the old storage
once `runtime_rcu_elapsed` answers true (`runtime_rcu_synchronize` spins, `runtime_rcu_wait` suspends). Nothing tests that each context has its own slot,
that data is reached only inside through the fetched address, that writers keep each other out, or that no reader stays inside for good. There
are no deferred release callbacks and nothing is released. Memory ordering has been reasoned about only, never exercised.

### 6.5 Structures for several writers (`library/core/many`)

Written 2026-12-05, compiled only; kernel and user profiles on targets with compare and swap (refused on ARMv6-M and SPARC V8).

| Structure | Behaviour | Limit |
| :--- | :--- | :--- |
| `MvcManyQueue` | bounded queue of values of one size, several writers and readers, the program's memory; put and take answer false and never wait | no lock, but not lock free in the strict sense: a writer stopped between claiming a cell and publishing it holds back the readers at that cell |
| `MvcSlotStack` | lock free stack of slot numbers (at most 65535), the free list of a pool | a head that left and came back goes unnoticed after exactly a multiple of 65536 changes between one reader's look and its swap; a number pushed twice is not detected |

## 7. Storage

| Object | Supplied by | Size |
| :--- | :--- | :--- |
| `MvcSched` | program | one record |
| `MvcEntity[n]` | program | a few hundred bytes each (8 holds, 8 maxima); large for the smallest chips, where `core/async` remains |
| `MvcLock` | program | one record each |
| tasks | the program's `$handle` variables | as before |

## 8. Use

```text
$import: core/executor;

$var: Arr[MvcEntity:8] entities;
$var: MvcSched sched;
$var: MvcLock table_lock;

$async $fn: worker(*MvcSched s, usize me) -> void {
    $var: uint32 got <- $await runtime_lock_acquire(s, me, &table_lock, 1, 0);
    $if (got != MVC_SYNC_OK) { $ret; }
    $defer { runtime_lock_release(s, me, &table_lock, 1); }
    $yield;
}

$sync $fn: main() -> int32 {
    runtime_sched_init(&sched, &entities[0], 8, MVC_FAIR_EEVDF, MVC_UPPER_EDF);
    runtime_lock_init(&table_lock, MVC_LOCK_MUTEX, 1);
    $var: usize first <- runtime_sched_reserve(&sched);
    $var: $handle[void] a <- worker(&sched, first);
    runtime_sched_start(&sched, first, a);
    runtime_sched_run(&sched);
    $ret 0;
}
```

An entity number is reserved before the task is made, so that the task can be given it.

## 9. Written and untested

| File (`library/core/`) | Contents |
| :--- | :--- |
| `synctypes.vtra` | constants, `MvcHold`, `MvcLock`, `MvcEntity`, `MvcSched`, the stop |
| `fairness.vtra` | EEVDF arithmetic: sums, join, leave, charge, choice, lag |
| `sched.vtra` | setup, entities, bands, all policies of Section 2, admission test (`runtime_sched_set_timing` takes the numbers in a record; `runtime_sched_set_deadline` is absent on AVR, which cannot pass that many arguments) |
| `flags.vtra` | the posted and held bytes: volatile without an operating system, atomic without ordering in a user program |
| `deadlock.vtra` | order of waiters, detection, banker safety, victim choice, advice |
| `locks.vtra` | requests, grants, release, inheritance and ceiling, wait die and wound wait, resolution |
| `executor.vtra` | the run loop, clock, sleep, periods, time limits, cancellation, async and sync acquire, `MvcIrqLock` |

Added later on 2026-12-05: `cores.vtra`, `queuelocks.vtra`, `library/kernel/adapter.vtra`, the reservation, `runtime_lock_line` and the compiler's
lines (`middle/words.vtra`). Syntax compiled only (probes in the kernel and firmware profiles; test `run/lock_cores`, not run). Memory ordering
between cores has been reasoned about only, never exercised.

Then `crosslocks.vtra` and `rcu.vtra` (Sections 6.3, 6.4; test `run/cross_core_sync`, not run), and `many.vtra` (Section 6.5; test
`run/many_writers`, one flow of control only, not run). Not written: unbounded lock free structures (they need a way to reclaim nodes), tests
run of the schedulers and tracked locks.

## 10. Executor and interpreter (`vdk/vre/vvm`)

Queued with their asynchronous execution; held, and not written here. The meanings of Sections 2 to 5 are meant to hold there; their tasks have frames
the executor controls, so preemption at the safe points of [the shared page](31-async-and-sync-words.md), Section 7, becomes possible there.

## 11. Questions of this page: decided

Owner, 2026-12-05 ("for all previous questions you asked follow recommended"): the defaults below are accepted as built.

| Question | Decided |
| :--- | :--- |
| default deadlock handling | detection, then report and stop |
| bounds of Section 1 | as listed |
| reservations so that fair tasks cannot be starved by upper bands | written, off unless the program asks (`runtime_sched_share`) |
