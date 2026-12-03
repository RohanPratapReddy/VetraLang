# 4. GOROUTINES, CHANNELS AND THE MEMORY MODEL

- **NOTE**: Status **DESIGN**. Index: [`0-index.md`](0-index.md).

# 4.1 Mapping

| Go | Vetra target form | Interim form (today's compiler) |
| :--- | :--- | :--- |
| `go f(x, y)` | arguments evaluated in the caller, copied into a record, `routine.spawn` | prelude task spawn on own stack |
| unbuffered and buffered `chan T` | `$chan[T, cap: N]`; `chan.send`, `chan.recv` | prelude channel runtime |
| `close`, receive from closed, send on closed (panic), nil channel (blocks forever) | runtime calls with Go rules | same |
| `select` | `frt_go_select` over a case array, then `switch` on the chosen index | same |
| `time.Sleep`, timers, tickers | timer wheel; channels of timers are unbuffered (1.23, 1.27) | same |

VBF `chan.*` and `routine.*` operand typing is pending (R8-VBF-13), so lowered code calls runtime functions (`rt:chan_send`, `rt:chan_recv`, `rt:go`) until it is closed; the canonical operations replace them without a change of meaning. VBF has no `select` operation; selection is a runtime call in both forms.

# 4.2 Scheduling (default: serial domain)

| Topic | Rule |
| :--- | :--- |
| workers | all goroutines of a translated domain share one Vetra worker (`runtime.GOMAXPROCS` reports 1) |
| switch points | blocking operations, `runtime.Gosched`, system capability calls, and `frt.poll` on loop back edges and function entry (preemption of tight loops, like Go's asynchronous preemption) |
| run queue | FIFO with the "most recently readied runs next" slot disabled in deterministic mode |
| blocking host calls | ASYNC operations; the goroutine parks, the worker continues |
| deadlock | when no goroutine can run and no timer or host operation is pending: fatal error "all goroutines are asleep - deadlock!", exit status 2 |
| program end | return from `main.main` ends the domain; deferred calls of other goroutines do not run |
| `runtime.Goexit` | runs deferred calls of the goroutine, then ends it |
| `LockOSThread` | accepted, no effect in a serial domain |

**Parallel mode** (descriptor choice, PROPOSED): goroutines spread over workers only when the translator proves that all cross-goroutine accesses are synchronised or atomic (conservative escape and lock analysis); otherwise `ERR_GOL_PARALLEL_UNPROVEN`. This keeps the engine rule that an unsynchronised shared write is not allowed to run in parallel.

# 4.3 `select`

Evaluation: channel operands and send values are evaluated on entry in source order; if one or more cases can proceed, one is chosen by uniform pseudo-random choice (seeded and recorded in deterministic mode); with `default` and none ready, `default`; otherwise park on all, dequeue from the others on wake. Receive assignments happen only for the chosen case.

# 4.4 The memory model

Go gives data-race-free programs sequential consistency and bounds the damage of races (word-sized reads observe some written value; larger values may be corrupted). Vetra's rule that non-atomic races are errors is met as follows.

| Go edge (synchronised before) | Provided by |
| :--- | :--- |
| `go` statement before the goroutine starts | spawn is release, entry is acquire |
| goroutine exit | no edge |
| send before the matching receive completes; close before a receive that returns because closed; unbuffered receive before the send completes; the k-th receive before the completion of the (k+C)-th send | channel runtime orderings (release and acquire) |
| `Mutex`, `RWMutex`, `Once`, `WaitGroup`, `Cond`, `Pool`, `sync.Map` | translated from the pinned library over Vetra parking and atomics |
| `sync/atomic` | `atomic.load`, `atomic.store`, `atomic.rmw.*`, `atomic.cmpxchg`, all `seqcst` |
| package initialisation | sequential before `main` |
| finalisers and cleanups | edge from the registration to the call |

In a serial domain a racy program still executes: every interleaving it sees is one of the sequentially consistent ones at switch points, which the Go model permits. `go test -race` findings are not reproduced. In parallel mode plain accesses lower to plain `load` and `store` because race freedom was proven.

# 4.5 Cancellation and the boundary

`context` is ordinary translated library code. A Vetra caller of a Go export gets a `$handle`; cancelling it cancels the context passed in (when the signature has one) and otherwise only detaches. Goroutines left running when an export returns remain in the domain until it is closed; closing cancels them at their next poll.
