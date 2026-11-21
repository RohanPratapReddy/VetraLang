# STANDARD WORKERS, DURABLE WORKFLOWS, CACHE, SEARCH & OBSERVABILITY LIBRARY ($std::backend::workers)

- **NOTE**: This specification defines **`$std::backend::workers`** (a member module of the [`std-backend`](std-backend-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.backend.workers" get .`).
- **NOTE**: Delivers Celery / BullMQ / Sidekiq / Temporal-class asynchronous execution & backend platform services: durable `TaskQueue` (backed by [`$std::redis`](../db/std-db-nosql-library.md) / [`$std::psycopg`](../db/std-db-library.md) / NATS / InMemory brokers) with backoff+jitter, priority lanes, rate limits, uniqueness keys, Dead Letter Queues (`DLQ`), Canvas DAGs (`chain`, `group`, `chord`, `map`, `chunks`), and durable crash-proof Workflow Execution with deterministic replay, signals, queries, timers, child workflows and sagas (`workflow_execution_fsm`); overlap-guarded Cron + Distributed Leases (`RedisLock`); Transactional Outbox CDC relay and idempotent Inbox ([`$std::sqlalchemy`](../db/std-db-orm-library.md)); stampede-proof `SingleflightCache` + Bloom negative filter + tiered L1/L2; **BM25 Full-Text & Faceted Search**; HTML/MJML Email Composer with DKIM; zero-socket **`BackendTestClient`**; and **OpenTelemetry (`traceparent`) / Prometheus `/metrics` / Kubernetes `/startupz` + `/healthz` + `/readyz` Probes**.
- **NOTE (execution model)**: Vetra is Hyper-Async, so this library is async end to end. Every operation that talks to a broker, database, network peer, mail server or the filesystem is `ASYNC` and returns `$handle[Result[T, WorkersError]]` (completion via `$intr`/`$intr_cycle`, cancellation by dropping the handle). Pure computation (retry/backoff arithmetic, cron next-fire calculation, canvas validation, BM25 scoring on an in-memory snapshot, MJML rendering from a parsed template, label sanitising) is `COMPUTE`. The **only** `SYNC-GATE`s are (a) the atomic slot commit that publishes a lease/ack state change in the in-memory broker (`__pipeline__` slot-commit class), (b) constant-time zeroization of SMTP credentials and DKIM private keys, and (c) the strict durability fence (`fsync`/`XADD` with `WAIT`) that makes a staged outbox event or workflow history append durable before the caller is told `Ok`. Section 1.1 tabulates every group. The first-round `Result[T, string]` signatures are replaced by the typed [`WorkersError`](#9-typed-error-model-workerserror) (the old string is `err.message()`).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

## Table of contents
1. Architecture, memory tiers & execution classes
2. Distributed task queue: brokers, options, retries, DLQ, results
3. Canvas DAGs (chain / group / chord / map / chunks)
4. Worker pool
5. Durable workflows (`workflow_execution_fsm`)
6. Cron scheduler, distributed locks, rate limiter
7. Transactional outbox & idempotent inbox
8. `SingleflightCache`, BM25 search, email composer
9. Typed error model (`WorkersError`)
10. Zero-socket test client, OpenTelemetry, metrics & probes
11. Unified `$export` manifest
12. Ownership, thread-safety & complexity
13. Cross-language mapping & migration tables
14. Performance & platform notes
15. Testing & benchmark guidance
16. Worked examples
17. Addendum `$export`

---

# 1. ARCHITECTURE, MEMORY TIERS & EXECUTION CLASSES

| Module | Responsibility | Memory tier / placement |
| :--- | :--- | :--- |
| `workers::queue` | `TaskQueue`, brokers, retry/DLQ, canvas | in-flight task table `$tier2_dram`; `InMemory` broker ring buffers `$tier0_cache`/`$tier2_dram` |
| `workers::pool` | `WorkerPool`, prefetch, heartbeats, graceful drain | per-worker deque in `$tier2_dram`; `$routine` stacks per `$std::concurrency` |
| `workers::workflow` | event-sourced durable workflows, timers, signals | history log append-only on `$tier5_storage` (or the Postgres/Redis broker); hot cache `$tier2_dram` |
| `workers::cron` | scheduler, leases, rate limiter | lease state in broker; next-fire heap `$tier2_dram` |
| `workers::outbox` | `TransactionalOutbox`, `InboxDeduper` | rows in the application database |
| `workers::cache` | `SingleflightCache[V]`, tiered cache | L1 `$tier2_dram` (sharded); optional L2 Redis; cold values `$tier5_storage` mmap; never `$tier3_cxl` for secrets |
| `workers::search` | `Bm25SearchIndex` | postings segments mmap-ed from `$tier5_storage`, term dictionary pinned in `$tier2_dram` |
| `workers::mail` | `EmailComposer`, SMTP, DKIM | credentials/DKIM keys in `$tier1_secure_sram` alias or mlock-ed `$tier2_dram` |
| `workers::test`, `workers::obs` | `BackendTestClient`, `OtelTelemetry`, probes | metrics counters `$tier0_cache`-padded atomics |

## 1.1 Execution class of every API group

| API group | Class | Notes |
| :--- | :--- | :--- |
| `RetryPolicy::delay_for_attempt`, `TaskOptions` builders, `CronSchedule::next_after`, canvas `validate`, `RateLimiter::peek` | `COMPUTE` | pure |
| `TaskQueue::connect/enqueue_*/ack/nack/revoke/replay_dlq_task/purge/stats` | `ASYNC` | `$handle[Result[T, WorkersError]]`; `enqueue_*` is durable (strict durability fence inside the broker round trip) when `TaskOptions.durable == true` (default) |
| `TaskHandle::status/get/wait` | `ASYNC` | `wait` suspends the routine, never an OS thread |
| `WorkerPool::run_until_shutdown`, handler execution | `ASYNC` | handlers are `$async` closures; blocking third-party calls must go through the `$std::concurrency` blocking pool |
| `WorkflowClient::start/signal/query/cancel/describe`, workflow code `$await` of activities and timers | `ASYNC` | workflow code itself is `COMPUTE`-deterministic between awaits (Section 5.3) |
| `CronScheduler::schedule/run` | `ASYNC` | lease acquire/renew ASYNC |
| `DistributedLock::acquire/release/renew` | `ASYNC` | fencing token returned |
| `TransactionalOutbox::stage_event` | `ASYNC`, durable with the caller's `DbTransaction` commit | `relay_pending_batch` ASYNC |
| `SingleflightCache::get_or_compute` | `ASYNC` (loader is `$async`); hit path is wait-free `COMPUTE` | |
| `Bm25SearchIndex::search` | `COMPUTE` on an open snapshot; `open/upsert/commit/merge` | `ASYNC` file I/O |
| `EmailComposer::render_*` | `COMPUTE`; `send_smtp` | `ASYNC` |
| `BackendTestClient` | `ASYNC` (in-process dispatch; no socket) | |
| `OtelTelemetry` record paths (counter/histogram/span) | `COMPUTE` lock-free; exporter flush `ASYNC` | |
| zeroization of credentials; atomic lease commit (InMemory); durability fences | `SYNC-GATE` | the only gates in this library |

---

# 2. DISTRIBUTED TASK QUEUE: BROKERS, OPTIONS, RETRIES, DLQ, RESULTS (`workers::queue`)

## 2.1 Brokers and delivery guarantees

```vetra
$enum: QueueBrokerKind { InMemory, RedisStreams, PostgresSkipLocked, NatsJetStream }
```

| Broker | Mechanism | Delivery | Priority lanes | Delay/ETA | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `InMemory` | lock-free MPMC rings per lane (`$tier2_dram`) | at-most-once across process crash; exactly-once in-process | N lanes (default 4: `0` highest) | timer wheel | tests, single-node tools; atomic dequeue commit = `__pipeline__` slot commit (SYNC-GATE) |
| `RedisStreams` | `XADD` / `XREADGROUP` / `XACK` / `XAUTOCLAIM` (idle > `visibility_timeout`) + sorted set for delayed tasks | at-least-once | one stream per lane | `ZADD` score = eta, promoted by a leader-leased mover | requires Redis >= 6.2; consumer-group per queue name |
| `PostgresSkipLocked` | `SELECT ... FOR UPDATE SKIP LOCKED` on a `vtra_tasks` table + `LISTEN/NOTIFY` wakeup | at-least-once; exactly-once effect with the transactional outbox pattern | `ORDER BY lane, eta, id` partial indexes | `eta` column | zero extra infrastructure; ~5-15k tasks/s per node |
| `NatsJetStream` | durable pull consumer, `AckWait`, `MaxDeliver`, `Nak(delay)` | at-least-once | subject per lane | `Nak` with delay / scheduled streams | requires JetStream-enabled server |

**Guarantee model**: every broker is **at-least-once**; handlers must be idempotent or use `TaskOptions.idempotency_key` (the queue records `(key -> result)` for `result_ttl_secs` and returns the stored result for duplicates). "Exactly-once" is only claimed for the combination *outbox + idempotent handler*. Visibility timeout (default 300 s, per task overridable) is the lease after which an un-acked task is redelivered; handlers on long tasks extend it with `TaskContext::heartbeat`.

## 2.2 Task options, retries and the DLQ

```vetra
$struct: RetryPolicy {
    u8 max_retries;
    u64 initial_delay_ms;
    float64 backoff_multiplier;
    bool jitter;
    bool send_to_dlq_on_exhaustion;
    u64 max_delay_ms <- 3600000u64;                    # cap (1 h)
    $list[string] retry_on;                            # error classes to retry; empty = all except non-retryable
    $list[string] never_retry_on;                      # e.g. "ERR_VALIDATION"
}

$enum: BackoffKind { Fixed, Exponential, ExponentialFullJitter, ExponentialDecorrelatedJitter }

$struct: TaskOptions {
    u8 priority <- 5u8;                                # 0 (highest) .. 9
    Option[u64] eta_unix_ms;                           # run not before
    Option[u64] countdown_ms;                          # relative eta
    Option[u64] expires_unix_ms;                       # drop (as ERR_WORKERS_TASK_TIMEOUT) if still queued
    Option[u64] soft_time_limit_ms;                    # cancels the task's $routine cooperatively (ctx.is_cancelled())
    Option[u64] hard_time_limit_ms;                    # worker kills the task routine; counts as a failure
    Option[string] unique_key;                         # reject duplicates while one is queued/running (ERR_WORKERS_DUPLICATE_TASK)
    Option[string] idempotency_key;                    # at-least-once -> effectively-once
    Option[string] rate_limit;                         # "100/m" | "10/s" | "5000/h", enforced cluster-wide
    u64 visibility_timeout_ms <- 300000u64;
    bool ack_late <- true;                             # ack after the handler returns (default); false = at-most-once
    bool durable <- true;                              # enqueue returns after the broker's durability point
    u64 result_ttl_secs <- 86400u64;
    Option[string] trace_parent;                       # W3C traceparent propagated into the handler context
    $map[string, string] headers;
}

$struct: QueueStats { u64 ready; u64 delayed; u64 in_flight; u64 dlq; u64 enqueued_total; u64 acked_total; u64 retried_total; float64 oldest_ready_age_secs; }

$struct: DlqEntry { string dlq_msg_id; string task_id; string task_name; string payload_json; u32 attempts; string last_error; u64 failed_at_unix_ms; }

$class: "TaskQueue" {
    $fn:"connect"(QueueBrokerKind broker, string dsn) -> $handle[Result[TaskQueue, WorkersError]];
    $fn:"enqueue_json"(string queue_name, string task_name, string payload_json, u8 priority, RetryPolicy retry) -> $handle[Result[string, WorkersError]];     # returns task id
    $fn:"enqueue_with"(string queue_name, string task_name, string payload_json, &TaskOptions opts, &RetryPolicy retry) -> $handle[Result[TaskHandle, WorkersError]];
    $fn:"enqueue_typed"[T](string queue_name, string task_name, &T payload, &TaskOptions opts, &RetryPolicy retry) -> $handle[Result[TaskHandle, WorkersError]];   # serialises via $std::serde (JSON canonical form)
    $fn:"chain_dag"($list[string] ordered_task_ids) -> $handle[Result[string, WorkersError]];
    $fn:"chord_fanout_join"($list[string] parallel_ids, string callback_task_name) -> $handle[Result[string, WorkersError]];
    $fn:"submit_canvas"(&Canvas canvas) -> $handle[Result[TaskHandle, WorkersError]];                                                                         # Section 3
    $fn:"revoke"(&string task_id, bool terminate_running) -> $handle[Result[bool, WorkersError]];
    $fn:"stats"(string queue_name) -> $handle[Result[QueueStats, WorkersError]];
    $fn:"list_dlq"(string queue_name, u32 limit, Option[string] after) -> $handle[Result[$list[DlqEntry], WorkersError]];
    $fn:"replay_dlq_task"(string dlq_msg_id) -> $handle[Result[void, WorkersError]];
    $fn:"replay_dlq_all"(string queue_name, Option[string] task_name) -> $handle[Result[u64, WorkersError]];
    $fn:"purge"(string queue_name) -> $handle[Result[u64, WorkersError]];
    $fn:"close"() -> $handle[Result[void, WorkersError]];                                                   # drains in-flight acks, then closes
}

$struct: RetryDecision { bool retry; u64 delay_ms; bool to_dlq; }
$fn:"retry_delay_ms"(&RetryPolicy p, BackoffKind kind, u8 attempt, u64 rng_state) -> RetryDecision;          # COMPUTE, deterministic given rng_state
```

**Backoff arithmetic (normative)**: `Exponential`: `d(n) = min(max_delay_ms, initial_delay_ms * multiplier^(n-1))`; `ExponentialFullJitter`: `uniform(0, d(n))` (AWS Architecture Blog "full jitter"); `ExponentialDecorrelatedJitter`: `min(max_delay_ms, uniform(initial_delay_ms, 3 * d(n-1)))`. `jitter == true` selects `ExponentialFullJitter` by default; the RNG is the task-local `$std::random` stream seeded from `(task_id, attempt)` so a replayed test is bit-reproducible. After attempt `max_retries` the task is moved to the DLQ iff `send_to_dlq_on_exhaustion`, else dropped with a failure result.

```vetra
$class: "TaskHandle" {
    $field: string task_id;
    $fn:"status"() -> $handle[Result[TaskStatus, WorkersError]];
    $fn:"wait"(Option[u64] timeout_ms) -> $handle[Result[string, WorkersError]];        # result JSON; ERR_WORKERS_TASK_TIMEOUT / TASK_REVOKED / RESULT_EXPIRED
    $fn:"get_typed"[T](Option[u64] timeout_ms) -> $handle[Result[T, WorkersError]];
    $fn:"revoke"(bool terminate_running) -> $handle[Result[bool, WorkersError]];
}

$enum: TaskStatus { Pending, Delayed, Started, Retrying, Succeeded, Failed, Revoked, MovedToDlq }
```

---

# 3. CANVAS DAGs (`workers::queue::canvas`)

```vetra
$struct: Signature { string task_name; string payload_json; TaskOptions opts; RetryPolicy retry; }

$enum: CanvasKind { Single, Chain, Group, Chord, Map, Starmap, Chunks }

$struct: Canvas {
    CanvasKind kind;
    $list[Signature] sigs;                 # members
    Option[Signature] callback;            # chord body
    u32 chunk_size <- 0u32;
}

$class: "CanvasBuilder" {
    $fn:"sig"(string task_name, string payload_json) -> Signature;
    $fn:"chain"($list[Signature] sigs) -> Canvas;                       # s1 | s2 | s3: each result is appended to the next payload as "$prev"
    $fn:"group"($list[Signature] sigs) -> Canvas;                       # parallel, results as an ordered array
    $fn:"chord"($list[Signature] header, Signature body) -> Canvas;     # group, then body(results)
    $fn:"map"(Signature task, $list[string] items_json) -> Canvas;
    $fn:"chunks"(Signature task, $list[string] items_json, u32 chunk_size) -> Canvas;
    $fn:"validate"(&Canvas c) -> Result[void, WorkersError];            # COMPUTE: cycle/empty/over-depth checks
}
```

Semantics: a `chain` of `N` tasks stops at the first failure (remaining members are marked `Revoked`, result of the chain = the error); `group` runs all members and reports the first failure after all complete unless `opts.fail_fast`; `chord` fires its callback once **all** header members have succeeded exactly once - the join counter is an atomic broker operation (`INCR` on Redis, `UPDATE ... RETURNING` on Postgres, KV revision CAS on NATS), so a redelivered header task cannot double-count (header results are stored under `(chord_id, index)`). Canvas depth is bounded (default 32) and a node count over 10 000 is rejected with `ERR_WORKERS_TASK_SERIALIZATION_FAILED("canvas too large")`. Complexity `O(V + E)` to validate; chord join `O(1)` per header completion.

---

# 4. WORKER POOL

```vetra
$struct: WorkerPoolConfig {
    u32 concurrency;                           # simultaneous handlers (default = cores * 4 for I/O-bound)
    u32 prefetch_per_worker <- 1u32;           # 1 = fair dispatch, >1 = throughput at the price of fairness
    $list[string] queues;                      # consumed in priority order with weighted round-robin
    u64 heartbeat_interval_ms <- 10000u64;
    u64 drain_timeout_ms <- 30000u64;
    u32 max_tasks_per_worker_before_recycle <- 0u32;   # 0 = never (memory-leak containment for FFI handlers)
    bool graceful_on_sigterm <- true;          # SIGTERM/SIGINT => stop fetching, finish in-flight, nack the rest
}

$struct: TaskContext {
    string task_id; string task_name; u32 attempt; Option[string] trace_parent; $map[string, string] headers;
    $fn:"heartbeat"(u64 extend_ms) -> $handle[Result[void, WorkersError]];
    $fn:"is_cancelled"() -> bool;                  # soft limit or revoke observed (wait-free load)
    $fn:"progress"(float64 fraction, string note) -> $handle[Result[void, WorkersError]];
}

$class: "WorkerPool" {
    $fn:"new"(&TaskQueue queue, u32 concurrency) -> WorkerPool;
    $fn:"with_config"(&TaskQueue queue, WorkerPoolConfig cfg) -> WorkerPool;
    $fn:"register_handler"(string task_name, $fn(string) -> Result[void, WorkersError] handler) -> void;
    $fn:"register_handler_ctx"(string task_name, $fn(&TaskContext, string) -> $handle[Result[string, WorkersError]] handler) -> void;
    $fn:"run_until_shutdown"(u64 drain_timeout_ms) -> $handle[Result[void, WorkersError]];
    $fn:"shutdown"() -> $handle[Result[void, WorkersError]];                                 # idempotent; same drain path as SIGTERM
    $fn:"inspect"() -> WorkerSnapshot;
}

$struct: WorkerSnapshot { u32 active; u32 idle; u64 processed; u64 failed; $list[string] running_task_ids; }
```

**Failure semantics**: a handler returning `Err(e)` is retried per `RetryPolicy` (`TaskStatus::Retrying`); a panic is caught at the routine boundary and treated as `Err` with class `PANIC`; a worker crash (process death) leaves the task un-acked, so it reappears after `visibility_timeout_ms` (Redis `XAUTOCLAIM`, NATS `AckWait`, Postgres `locked_until`). `ack_late == false` acks before running (at-most-once) and is rejected together with `retry.max_retries > 0` (`ERR_WORKERS_TASK_SERIALIZATION_FAILED("ack_late=false with retries")`). Unknown task names are nacked to the DLQ immediately as `ERR_WORKERS_UNKNOWN_TASK(task_name)` (never retried).

---

# 5. DURABLE WORKFLOWS (`workers::workflow`)

## 5.1 Model

A workflow is ordinary `$async` Vetra code whose progress is **event-sourced**: every nondeterministic effect (activity result, timer fire, signal, random, current time, child completion) is appended to a durable history. After a crash the worker replays the code against the history; completed effects return their recorded results instantly, and execution resumes live at the first unrecorded step. This is the Temporal / Cadence / Azure Durable Functions model, with the FSM below tracking the *run* state.

```vetra
$struct: $state_wf_scheduled   { string workflow_id; string run_id; }
$struct: $state_wf_running     { u32 active_step_idx; u32 completed_steps; }
$struct: $state_wf_sleeping    { string timer_id; u64 wake_unix_ms; }
$struct: $state_wf_retrying    { u32 attempt_num; u64 next_backoff_ms; }
$struct: $state_wf_completed   { string result_json; }
$struct: $state_wf_dlq_failed  { string final_error; bool compensated; }
$struct: $state_wf_compensating { u32 compensations_remaining; string failed_step; }
$struct: $state_wf_cancelled   { string reason; bool cleanup_ran; }

$stmac: ($name <- "workflow_execution_fsm"; $model <- finite-state-machines) {
    $states: [
        $struct:$state_wf_scheduled, $struct:$state_wf_running,
        $struct:$state_wf_sleeping, $struct:$state_wf_retrying,
        $struct:$state_wf_completed, $struct:$state_wf_dlq_failed,
        $struct:$state_wf_compensating, $struct:$state_wf_cancelled
    ];
    $init: $struct:$state_wf_scheduled;
    $transition: (from: $state_wf_scheduled,    to: $state_wf_running,      on: worker_leased);
    $transition: (from: $state_wf_running,      to: $state_wf_sleeping,     on: await_timer_or_signal);
    $transition: (from: $state_wf_sleeping,     to: $state_wf_running,      on: timer_or_signal_fired);
    $transition: (from: $state_wf_running,      to: $state_wf_retrying,     on: step_transient_err);
    $transition: (from: $state_wf_retrying,     to: $state_wf_running,      on: backoff_elapsed);
    $transition: (from: $state_wf_running,      to: $state_wf_completed,    on: all_steps_committed);
    $transition: (from: $state_wf_retrying,     to: $state_wf_compensating, on: max_retries_exceeded, if: $state_wf_retrying.attempt_num > 0u32);
    $transition: (from: $state_wf_compensating, to: $state_wf_dlq_failed,   on: compensations_done);
    $transition: (from: $state_wf_running,      to: $state_wf_cancelled,    on: cancel_requested);
    $transition: (from: $state_wf_sleeping,     to: $state_wf_cancelled,    on: cancel_requested);
}
```

The historical transition `retrying -> dlq_failed` on `max_retries_exceeded` is retained as a degenerate case of the new path: a workflow with **no registered compensations** passes through `$state_wf_compensating` with `compensations_remaining == 0` and immediately takes `compensations_done`. `on:` events are emitted by the workflow runtime (ASYNC `trigger`); user code never triggers them.

## 5.2 Client and definition API

```vetra invalid
$struct: WorkflowOptions {
    Option[string] workflow_id;                          # business key; start is idempotent per id
    WorkflowIdReusePolicy id_reuse;
    Option[u64] execution_timeout_ms;                    # whole run incl. continue-as-new chain
    Option[u64] run_timeout_ms;
    RetryPolicy retry;                                   # whole-workflow retry (rare)
    Option[string] cron_schedule;                        # recurring workflow
    $map[string, string] memo;
}

$enum: WorkflowIdReusePolicy { AllowDuplicate, AllowDuplicateFailedOnly, RejectDuplicate, TerminateIfRunning }

$struct: WorkflowDescription { string workflow_id; string run_id; string state_name; u64 history_len; u64 started_unix_ms; Option[u64] closed_unix_ms; Option[string] result_json; Option[string] failure; }

$class: "WorkflowClient" {
    $fn:"new"(&TaskQueue queue) -> WorkflowClient;
    $fn:"start"(string workflow_type, string input_json, &WorkflowOptions opts) -> $handle[Result[string, WorkersError]];     # returns run_id
    $fn:"signal"(&string workflow_id, string signal_name, string payload_json) -> $handle[Result[void, WorkersError]];
    $fn:"query"(&string workflow_id, string query_name, string args_json) -> $handle[Result[string, WorkersError]];                  # read-only, runs against replayed state
    $fn:"cancel"(&string workflow_id, string reason) -> $handle[Result[void, WorkersError]];
    $fn:"terminate"(&string workflow_id, string reason) -> $handle[Result[void, WorkersError]];                                 # no cleanup, no compensation
    $fn:"describe"(&string workflow_id) -> $handle[Result[WorkflowDescription, WorkersError]];
    $fn:"result"(&string workflow_id, Option[u64] timeout_ms) -> $handle[Result[string, WorkersError]];
}

> **PENDING CONVENTION (R2-F3-04)**: workflow bodies receive the context as a trait object; `$dyn Trait` spelling is unratified, so signatures below take `&mut WorkflowContext` (a trait used as a parameter type).

$trait: WorkflowContext {            # handed to every workflow body
    $fn:"execute_activity"(string activity, string input_json, &RetryPolicy retry, u64 start_to_close_ms) -> $handle[Result[string, WorkersError]];
    $fn:"sleep"(u64 duration_ms) -> $handle[Result[void, WorkersError]];                      # durable timer, survives restarts (days/months ok)
    $fn:"wait_signal"(string signal_name, Option[u64] timeout_ms) -> $handle[Result[Option[string], WorkersError]];
    $fn:"start_child"(string workflow_type, string input_json) -> $handle[Result[ChildHandle, WorkersError]];
    $fn:"now_ms"() -> u64;                                                                           # recorded deterministic time
    $fn:"random_u64"() -> u64;                                                                   # recorded deterministic randomness
    $fn:"uuid"() -> string;
    $fn:"get_version"(string change_id, u32 min_supported, u32 max_supported) -> u32;         # code-evolution marker (Temporal getVersion)
    $fn:"register_compensation"(string activity, string input_json) -> void;                  # saga step (LIFO on failure)
    $fn:"continue_as_new"(string new_input_json) -> $handle[Result[void, WorkersError]];      # truncate history, same workflow_id
    $fn:"set_query_handler"(string name, $fn(string) -> string handler) -> void;
}
```

## 5.3 Determinism rules (normative; checked by the replayer)

1. Workflow code may only observe the world through `WorkflowContext` (`now_ms`, `random_u64`, `uuid`, activities, timers, signals). Direct clock reads, `$std::random`, network/file I/O, `$spawn` of untracked routines, iteration over unordered `$map` without sorting, and thread-local state are **forbidden**; the sandbox lint `W_WORKFLOW_NONDETERMINISM` flags them statically and the replayer enforces it dynamically.
2. On replay, command `n` emitted by the code must equal history event `n` (type + activity name + input hash). A mismatch raises `ERR_WORKERS_WORKFLOW_NON_DETERMINISTIC("command #n: expected X got Y")` and parks the run for operator action (never silently diverges).
3. Code changes affecting an in-flight run must be wrapped in `get_version(change_id, min, max)`; the chosen version is recorded in history so old runs replay the old branch.
4. History size is bounded (default 50 000 events / 50 MiB); `continue_as_new` is mandatory before the limit (`ERR_WORKERS_WORKFLOW_TIMEOUT` is never used for size).
5. Activities are the only place side effects occur; they are at-least-once, so they must be idempotent (the activity attempt id `(workflow_id, run_id, activity_seq)` is provided as an idempotency key).

Saga rule: on unrecoverable failure the runtime executes registered compensations in LIFO order, each with its own retry policy; `compensated == true` in `$state_wf_dlq_failed` only if all succeeded.

---

# 6. CRON SCHEDULER, DISTRIBUTED LOCKS & RATE LIMITER (`workers::cron`)

```vetra
$struct: CronSchedule {
    string expression;               # 6-field: sec min hour dom mon dow (also 5-field, "@hourly", "@daily", "@every 5m")
    string timezone <- "UTC";        # IANA zone from $std::time tzdata
    MisfirePolicy misfire <- MisfirePolicy::FireOnce;
    u64 jitter_ms <- 0u64;           # spread herd start times
}

$enum: MisfirePolicy { Skip, FireOnce, FireAll }          # after downtime: ignore, run once, or run every missed tick (bounded by max_catchup)

$class: "CronScheduler" {
    $fn:"new"(string lock_backend_dsn) -> CronScheduler;                    # distributed advisory lease so only 1 replica executes
    $fn:"schedule"(string job_name, string cron_6_field, bool prevent_overlap, $fn() -> $handle[Result[void, WorkersError]] job_fn) -> void;
    $fn:"schedule_with"(string job_name, &CronSchedule sched, bool prevent_overlap, u32 max_catchup, $fn() -> $handle[Result[void, WorkersError]] job_fn) -> void;
    $fn:"run"() -> $handle[Result[void, WorkersError]];            # tick loop until shutdown
    $fn:"pause"(&string job_name) -> void;
    $fn:"trigger_now"(&string job_name) -> $handle[Result[void, WorkersError]];
}

$fn:"cron_next_after"(&CronSchedule s, u64 after_unix_ms) -> Result[u64, WorkersError];     # COMPUTE; ERR_WORKERS_CRON_PARSE on bad expression
```

**Cron semantics**: when both day-of-month and day-of-week are restricted the match is the **union** (Vixie cron behaviour), documented because Quartz uses intersection with `?`; DST: a local time that does not exist (spring-forward gap) fires at the first valid instant after the gap, an ambiguous time (fall-back) fires **once** (first occurrence); `L`, `W`, `#n` extensions (last day, nearest weekday, nth weekday) are accepted in the day fields; leap seconds are not modelled (UTC `ms` count). The scheduler computes the next fire time in `O(1)` amortised with precomputed field bitsets (`u64` per field) - no per-second polling.

```vetra
$struct: LockLease { string key; string owner_token; u64 fencing_token; u64 expires_unix_ms; }

$class: "DistributedLock" {
    $fn:"new"(string backend_dsn) -> DistributedLock;                                                        # RedisLock (SET NX PX + Lua compare-and-del) | Postgres advisory lock | etcd lease
    $fn:"acquire"(string key, u64 ttl_ms, Option[u64] wait_ms) -> $handle[Result[LockLease, WorkersError]];     # ERR_WORKERS_ADVISORY_LOCK_HELD after wait_ms
    $fn:"renew"(&LockLease lease, u64 ttl_ms) -> $handle[Result[LockLease, WorkersError]];
    $fn:"release"(LockLease lease) -> $handle[Result[bool, WorkersError]];                        # compare-and-delete by owner_token
}

$class: "RateLimiter" {
    $fn:"new"(string backend_dsn, string spec) -> RateLimiter;                                               # "100/m", GCRA algorithm
    $fn:"acquire"(&string key, u32 cost <- 1u32) -> $handle[Result[RateDecision, WorkersError]];
    $fn:"peek"(&string key) -> RateDecision;                                                          # COMPUTE on cached state
}
$struct: RateDecision { bool allowed; u64 retry_after_ms; u32 remaining; }
```

A lease is **not** a safety guarantee by itself (GC/stop-the-world pauses and clock skew can outlive a TTL); critical sections that mutate external state must pass the monotonically increasing `fencing_token` to the resource, which rejects stale tokens (Kleppmann's fencing). `release` of an expired/stolen lease returns `Ok(false)`, never an error.

---

# 7. TRANSACTIONAL OUTBOX & IDEMPOTENT INBOX (`workers::outbox`)

```vetra
$struct: OutboxEvent { u64 id; string aggregate_type; string aggregate_id; string event_type; string payload_json; u64 created_unix_ms; u32 attempts; }

$class: "TransactionalOutbox" {
    # Appends domain events inside the active DbTransaction and relays reliably via polling/CDC
    $fn:"stage_event"(&DbTransaction tx, string aggregate_type, string event_type, string payload_json) -> $handle[Result[u64, WorkersError]];
    $fn:"relay_pending_batch"(u32 max_batch, $fn(string, string) -> $handle[Result[void, WorkersError]] publisher) -> $handle[Result[u32, WorkersError]];
    $fn:"relay_forever"(RelayOptions opts, $fn(string, string) -> $handle[Result[void, WorkersError]] publisher) -> $handle[Result[void, WorkersError]];
    $fn:"prune_delivered"(u64 older_than_secs) -> $handle[Result[u64, WorkersError]];
}

$struct: RelayOptions { u32 batch_size <- 100u32; u64 poll_interval_ms <- 250u64; bool use_listen_notify <- true; u32 max_attempts <- 12u32; bool ordered_per_aggregate <- true; }

$class: "InboxDeduper" {
    $fn:"process_once"(&DbTransaction tx, &string consumer, &string message_id, $fn() -> $handle[Result[void, WorkersError]] handler) -> $handle[Result[bool, WorkersError]];   # true if handler ran, false if duplicate
}
```

**Protocol**: `stage_event` inserts the row in the **same** `DbTransaction` as the domain mutation, so the event exists iff the domain change committed. The relay claims rows `FOR UPDATE SKIP LOCKED` (multiple relays are safe), publishes with `event.id` as the idempotency key, then sets `delivered_at`. With `ordered_per_aggregate`, events of one `aggregate_id` are published strictly in `id` order (a failed head blocks only that aggregate). Delivery is at-least-once; consumers use `InboxDeduper` (unique `(consumer, message_id)` row inserted in the handler's own transaction) to obtain effectively-once processing. Capture mode `use_listen_notify` wakes relays on `NOTIFY` (< 2 ms), with polling as fallback; logical-decoding CDC (Debezium-style) is selected when the backend DSN supports a replication slot.

```vetra
$pl: ($name <- "outbox_relay_pipeline"; $threading <- SISE; $pipelining <- serial; $issue_width <- 1) {
    $stage: 1 <- $routine:"claim_pending_outbox_rows_skip_locked"(batch_size){
        # SELECT ... FOR UPDATE SKIP LOCKED batch of undelivered relay events
        $ret batch_size;
    };
    $stage: 2 <- $routine:"publish_and_mark_delivered"(batch_size){
        # Publish with idempotency key (event id) and set delivered_at in the claim transaction
        $ret TransactionalOutbox::relay_pending_batch(batch_size, publish_fn);
    };
}
```

---

# 8. `SingleflightCache`, BM25 SEARCH & EMAIL TEMPLATES (`workers::cache`, `search`, `mail`)

## 8.1 Cache

```vetra
$struct: CacheConfig {
    u64 max_entries;
    u64 max_bytes <- 0u64;                       # 0 = entry-count bound only
    bool enable_negative_bloom;
    u64 negative_ttl_secs <- 30u64;
    u64 stale_while_revalidate_secs <- 0u64;     # serve stale value while one routine refreshes
    u32 shards <- 64u32;
    EvictionPolicy eviction <- EvictionPolicy::TinyLfu;
}
$enum: EvictionPolicy { Lru, Lfu, TinyLfu, Fifo }

$class: "SingleflightCache[V]" {
    # Coalesces thundering-herd misses for identical keys + optional Bloom filter for negative keys
    $fn:"new"(u64 max_entries, bool enable_negative_bloom) -> SingleflightCache[V];
    $fn:"with_config"(CacheConfig cfg) -> SingleflightCache[V];
    $fn:"get_or_compute"(string key, u64 ttl_secs, $fn() -> $handle[Result[V, WorkersError]] loader) -> $handle[Result[V, WorkersError]];
    $fn:"get"(&string key) -> Option[V];                                # wait-free
    $fn:"put"(string key, V value, u64 ttl_secs) -> void;
    $fn:"invalidate"(&string key) -> bool;
    $fn:"invalidate_prefix"(string prefix) -> u32;
    $fn:"invalidate_tag"(string tag) -> u32;                         # entries registered via put_tagged
    $fn:"put_tagged"(string key, V value, u64 ttl_secs, &$list[string] tags) -> void;
    $fn:"stats"() -> CacheStats;
}

$struct: CacheStats { u64 hits; u64 misses; u64 coalesced_waiters; u64 evictions; u64 negative_bloom_rejects; u64 loader_failures; }
```

`get_or_compute` coalesces concurrent in-flight misses for the same `key` onto one `loader()` invocation; waiters are suspended `$handle`s (no thread blocked). A loader `Err` is delivered to every waiter and **never cached**; a loader panic is mapped to `ERR_WORKERS_SINGLEFLIGHT_LOADER_FAILED`. TTL jitter of +/-10% avoids synchronized expiry. `TinyLfu` (W-TinyLFU with a 4-bit count-min sketch and a 1%-window LRU) is the default admission policy (same family as Caffeine/Moka). The negative Bloom filter (`m/n = 10 bits/key`, 7 hashes, ~1% false positive) rejects keys known to be absent in `< 50 ns` and is rebuilt every `negative_ttl_secs`; a Bloom false positive only costs one extra loader call, never a wrong value.

## 8.2 BM25 full-text & faceted search

```vetra
$struct: SearchHit { string doc_id; float64 bm25_score; $map[string, string] highlights; }

$enum: Analyzer { Standard, Whitespace, Keyword, English, Ngram, EdgeNgram, Cjk }      # tokenizer + filter chains

$struct: FieldSpec { string name; Analyzer analyzer; bool stored; bool facet; float64 boost <- 1.0; }
$struct: Bm25Params { float64 k1 <- 1.2; float64 b <- 0.75; }
$struct: SearchOptions { u32 top_k; Option[string] facet_filter; $list[string] facets; bool fuzzy; u8 max_edits <- 2u8; bool phrase_slop <- false; u32 snippet_chars <- 160u32; }
$struct: SearchResult { $list[SearchHit] hits; $map[string, $list[(string, u64)]] facet_counts; u64 total_matches; }

$class: "Bm25SearchIndex" {
    $fn:"open"(string index_dir, $list[string] indexed_fields) -> $handle[Result[Bm25SearchIndex, WorkersError]];
    $fn:"open_with"(string index_dir, $list[FieldSpec] fields, Bm25Params params) -> $handle[Result[Bm25SearchIndex, WorkersError]];
    $fn:"upsert_document"(string doc_id, $map[string, string] fields) -> void;      # buffered in the in-memory segment
    $fn:"delete_document"(&string doc_id) -> bool;                                    # tombstone bit
    $fn:"commit"() -> $handle[Result[u64, WorkersError]];                              # flush segment, fsync, publish new snapshot (strict durability fence); returns generation
    $fn:"merge_segments"(u32 max_segments) -> $handle[Result[u32, WorkersError]];
    $fn:"search"(string query, u32 top_k, Option[string] facet_filter) -> $list[SearchHit];                       # COMPUTE on the pinned snapshot
    $fn:"search_with"(string query, &SearchOptions opts) -> Result[SearchResult, WorkersError];                    # ERR_WORKERS_SEARCH_QUERY_INVALID
    $fn:"snapshot"() -> IndexSnapshot;                                                                              # immutable reader, safe to share
}
```

**Scoring (normative)**: `score(q,d) = sum_t IDF(t) * ( f(t,d) * (k1 + 1) ) / ( f(t,d) + k1 * (1 - b + b * |d| / avgdl) )` with `IDF(t) = ln( 1 + (N - n_t + 0.5) / (n_t + 0.5) )` (the non-negative Lucene/Robertson variant), field `boost` multiplies the field's partial score. Query syntax: terms, `"phrase"`, `+must`, `-must_not`, `field:term`, `term~N` (Levenshtein automaton, `N <= max_edits`), `prefix*`. Indexing is segment-based (immutable postings with delta+varint/bitpacked blocks, skip lists every 128 docs); readers pin a snapshot so `search` never blocks writers (MVCC); a crash mid-`commit` leaves the previous generation intact (manifest swap is the atomic commit). A torn or checksum-failing segment returns `ERR_WORKERS_SEARCH_INDEX_CORRUPT(segment)` and the index opens read-only on the last good generation. Complexity: `O(sum_t postings(t))` worst case, block-max WAND pruning gives `~O(k log N)` typical for top-k.

## 8.3 Email

```vetra
$struct: SmtpConfig { string uri; bool starttls <- true; Option[string] username; Option[string] password; u64 connect_timeout_ms <- 10000u64; Option[DkimConfig] dkim; }
$struct: DkimConfig { string selector; string domain; string private_key_pem; $list[string] signed_headers <- ["from", "to", "subject", "date", "message-id"]; }
$struct: EmailAttachment { string filename; string content_type; $buf[u8] bytes; Option[string] content_id; }

$class: "EmailComposer" {
    $fn:"render_mjml_to_html"(string mjml_template, $map[string, string] vars) -> Result[(string, string), WorkersError];            # COMPUTE: (html, text); ERR_WORKERS_TEMPLATE_RENDER_FAILED
    $fn:"send_smtp"(string smtp_uri, string to_addr, string subject, string html_body, string text_body) -> $handle[Result[void, WorkersError]];
    $fn:"send_message"(&SmtpConfig cfg, &EmailMessage msg) -> $handle[Result[string, WorkersError]];                                   # returns Message-ID
}
$struct: EmailMessage { string from; $list[string] to; $list[string] cc; $list[string] bcc; string subject; string html_body; string text_body; $list[EmailAttachment] attachments; $map[string, string] headers; }
```

Vars are HTML-escaped by default (`{{var}}`), raw insertion requires `{{{var}}}` and is rejected for values from untrusted taint. Header injection (CR/LF in `subject`, addresses, header values) is rejected with `ERR_WORKERS_SMTP_DELIVERY_FAILED("header injection")` before any socket opens. `send_*` implements SMTP over TLS (implicit 465) or STARTTLS (587, with downgrade refusal), `AUTH PLAIN`/`LOGIN`/`XOAUTH2`, `8BITMIME`/`SMTPUTF8`, 4xx = retryable (use `TaskQueue` retry), 5xx = permanent. Rendering of the plain-text alternative strips tags and keeps link targets in `[text](url)` form; both parts are emitted as `multipart/alternative`.

---

# 9. TYPED ERROR MODEL (`WorkersError`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `WorkersError` -> `@error_band("E10460..E10479")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10460..E10479")
$enum: WorkersError : u16 {
    ERR_WORKERS_BROKER_UNREACHABLE(string),         # 10460
    ERR_WORKERS_TASK_SERIALIZATION_FAILED(string),  # 10461
    ERR_WORKERS_TASK_MOVED_TO_DLQ(string),          # 10462: exhausted max_retries (payload: dlq_msg_id)
    ERR_WORKERS_ADVISORY_LOCK_HELD(string),         # 10463: another replica holds the CronScheduler / DistributedLock lease
    ERR_WORKERS_OUTBOX_RELAY_FAILED(string),        # 10464
    ERR_WORKERS_SINGLEFLIGHT_LOADER_FAILED(string), # 10465
    ERR_WORKERS_SEARCH_INDEX_CORRUPT(string),       # 10466: failing segment name
    ERR_WORKERS_SMTP_DELIVERY_FAILED(string),       # 10467
    ERR_WORKERS_TASK_TIMEOUT          = 10468,      # soft/hard limit, expiry or wait() timeout
    ERR_WORKERS_TASK_REVOKED          = 10469,
    ERR_WORKERS_UNKNOWN_TASK(string),               # 10470: no registered handler (payload: task_name)
    ERR_WORKERS_RESULT_EXPIRED        = 10471,      # result_ttl_secs elapsed
    ERR_WORKERS_WORKFLOW_NON_DETERMINISTIC(string), # 10472: replay divergence description
    ERR_WORKERS_WORKFLOW_TIMEOUT      = 10473,
    ERR_WORKERS_WORKFLOW_CANCELLED    = 10474,
    ERR_WORKERS_RATE_LIMITED(u64),                  # 10475: retry_after_ms
    ERR_WORKERS_DUPLICATE_TASK(string),             # 10476: unique_key
    ERR_WORKERS_CRON_PARSE(string),                 # 10477: offending expression
    ERR_WORKERS_SEARCH_QUERY_INVALID(string),       # 10478
    ERR_WORKERS_TEMPLATE_RENDER_FAILED(string)      # 10479 (band is now fully allocated)
}

$fn:"workers_error_message"(WorkersError err) -> string;
$fn:"workers_error_is_retryable"(WorkersError err) -> bool;    # BROKER_UNREACHABLE, TASK_TIMEOUT, OUTBOX_RELAY_FAILED, SMTP_DELIVERY_FAILED(4xx), RATE_LIMITED, ADVISORY_LOCK_HELD
```

Rename table from round one: `ErrBrokerUnreachable` -> `ERR_WORKERS_BROKER_UNREACHABLE`, `ErrTaskSerializationFailed` -> `ERR_WORKERS_TASK_SERIALIZATION_FAILED`, `ErrTaskMovedToDlq` -> `ERR_WORKERS_TASK_MOVED_TO_DLQ`, `ErrAdvisoryLockHeld` -> `ERR_WORKERS_ADVISORY_LOCK_HELD`, `ErrOutboxRelayFailed` -> `ERR_WORKERS_OUTBOX_RELAY_FAILED`, `ErrSingleflightLoaderFailed` -> `ERR_WORKERS_SINGLEFLIGHT_LOADER_FAILED`, `ErrSearchIndexCorrupt` -> `ERR_WORKERS_SEARCH_INDEX_CORRUPT`, `ErrSmtpDeliveryFailed` -> `ERR_WORKERS_SMTP_DELIVERY_FAILED` (old names kept as deprecated aliases for one release). Registry (§8.12) count is 20 of 20 slots.

**Edge cases**
- `SingleflightCache.get_or_compute` coalesces concurrent in-flight misses for the same `key` onto a single `loader()` invocation; if `loader()` returns `Err`, the error is propagated to all waiting callers without caching the failure.
- `CronScheduler` acquires a TTL-bounded distributed lease (`RedisLock` or Postgres advisory lock) before invoking `job_fn`; if `prevent_overlap == true` and the previous run still holds the lease, the tick is skipped rather than queued (counted in `cron_skipped_total`).
- `TransactionalOutbox.stage_event` must be called inside the *same* `DbTransaction` as the domain mutation so the event is never lost or published without its DB commit; calling it with an already-committed transaction returns `ERR_WORKERS_OUTBOX_RELAY_FAILED("transaction closed")`.
- `BackendTestClient` supports cookie persistence across requests (`Set-Cookie` -> `Cookie`) and `with_bearer_jwt` overrides without binding any OS port.
- A `WorkerPool` that receives `SIGTERM` stops fetching immediately, lets in-flight handlers finish up to `drain_timeout_ms`, then `nack`s (re-queues without incrementing the attempt counter) whatever remains.

---

# 10. ZERO-SOCKET `BackendTestClient`, OPENTELEMETRY, METRICS & K8s PROBES (`workers::test`, `obs`)

```vetra
$struct: HealthCheck { string name; $fn() -> $handle[bool] probe; u64 timeout_ms <- 1000u64; bool critical <- true; }

$class: "BackendTestClient" {
    # Dispatches directly against ApiRouter/HttpServer without binding a TCP port; supports cookie jar + WS tests
    $fn:"for_router"(ApiRouter router) -> BackendTestClient;
    $fn:"get"(string path) -> $handle[HttpResponse];
    $fn:"post_json"[T](string path, &T body) -> $handle[HttpResponse];
    $fn:"put_json"[T](string path, &T body) -> $handle[HttpResponse];
    $fn:"delete"(string path) -> $handle[HttpResponse];
    $fn:"with_bearer_jwt"(string token) -> void;
    $fn:"with_header"(string name, string value) -> void;
    $fn:"cookie"(&string name) -> Option[string];
    $fn:"connect_ws"(string path) -> $handle[Result[TestWebSocket, WorkersError]];
}

$struct: MetricSample { string name; $map[string, string] labels; float64 value; }

$class: "OtelTelemetry" {
    $fn:"init_otlp_exporter"(string service_name, string grpc_endpoint) -> $handle[Result[void, WorkersError]];
    $fn:"counter"(string name, string help) -> Counter;                                                    # COMPUTE: lock-free sharded atomics
    $fn:"histogram"(string name, string help, &$list[float64] buckets) -> Histogram;
    $fn:"gauge"(string name, string help) -> Gauge;
    $fn:"start_span"(string name, Option[string] parent_traceparent) -> Span;                              # W3C traceparent 00-<trace32>-<span16>-<flags>
    $fn:"export_prometheus_text"() -> string;                                                              # OpenMetrics-compatible text exposition
    $fn:"mount_k8s_health_probes"(&mut ApiRouter router, $fn() -> bool readiness_check) -> void;           # /healthz & /readyz
    $fn:"mount_probes"(&mut ApiRouter router, &$list[HealthCheck] checks) -> void;                         # /startupz /healthz /readyz /metrics
    $fn:"flush"() -> $handle[Result[void, WorkersError]];
}
```

**Probe semantics**: `/startupz` returns 200 once startup hooks (migrations check, cache warm) completed; `/healthz` (liveness) reports only that the event loop is responsive (never depends on downstream services - a dependency outage must not restart pods); `/readyz` runs `critical` checks concurrently with their own `timeout_ms`, returning 503 with a JSON body listing failed check names (not error details). Metrics follow Prometheus naming: `_total` counters, `_seconds` histograms, base units; worker/queue metrics exported by default: `vtra_tasks_enqueued_total{queue}`, `vtra_tasks_duration_seconds{task,status}`, `vtra_queue_ready{queue}`, `vtra_queue_oldest_age_seconds{queue}`, `vtra_dlq_depth{queue}`, `vtra_cache_hits_total`, `vtra_outbox_pending`, `vtra_workflow_replay_seconds`. Label cardinality is bounded (max 1000 series per metric; excess collapses into `__overflow__`). Trace context is propagated through `TaskOptions.trace_parent`, workflow history and outbox headers so one trace spans request -> enqueue -> worker -> publish.

```vetra
$test: "workers_singleflight_cache_and_test_client" {
    $var: u32 loader_calls <- 0u;
    $var: SingleflightCache[string] cache <- SingleflightCache[string]::new(128u64, true);
    $var: string v1 <- $await cache.get_or_compute("user:1", 60u64, $async || { loader_calls <- loader_calls + 1u; Ok("Ada") })?;
    $var: string v2 <- $await cache.get_or_compute("user:1", 60u64, $async || { loader_calls <- loader_calls + 1u; Ok("Ada") })?;
    assert_eq(v1, "Ada");
    assert_eq(v2, "Ada");
    assert_eq(loader_calls, 1u);
}
```

---

# 11. UNIFIED `$export` MANIFEST

```vetra
$export: {
    QueueBrokerKind, RetryPolicy, BackoffKind, TaskOptions, TaskStatus, QueueStats, DlqEntry,
    TaskQueue, TaskHandle, Signature, CanvasKind, Canvas, CanvasBuilder,
    WorkerPoolConfig, TaskContext, WorkerSnapshot,
    CronSchedule, MisfirePolicy, CronScheduler, LockLease, DistributedLock, RateLimiter, RateDecision,
    TransactionalOutbox, OutboxEvent, RelayOptions, InboxDeduper,
    CacheConfig, EvictionPolicy, CacheStats, SingleflightCache,
    SearchHit, Analyzer, FieldSpec, Bm25Params, SearchOptions, SearchResult, Bm25SearchIndex,
    SmtpConfig, DkimConfig, EmailAttachment, EmailMessage, EmailComposer,
    WorkflowOptions, WorkflowIdReusePolicy, WorkflowDescription, WorkflowClient, WorkflowContext,
    HealthCheck, MetricSample, BackendTestClient, OtelTelemetry,
    workflow_execution_fsm, outbox_relay_pipeline,
    $state_wf_scheduled, $state_wf_running, $state_wf_sleeping,
    $state_wf_retrying, $state_wf_completed, $state_wf_dlq_failed,
    $state_wf_compensating, $state_wf_cancelled
};
```

`WorkersError`, `WorkerPool`, `retry_delay_ms`, `cron_next_after` and the error helpers are exported by the additive block in Section 17.

---

# 12. OWNERSHIP, THREAD-SAFETY & COMPLEXITY

| Type | Send | Sync | Ownership | Time Complexity | Class |
| :--- | :-: | :-: | :--- | :--- | :-: |
| `TaskQueue` | yes | yes (pooled broker client) | Owns broker connection pool | `O(1)` enqueue; `O(V + E)` DAG chain | ASYNC |
| `WorkerPool` | yes | no (`run` is a mutating operation) | Owns handler table + routines | `O(1)` dispatch | ASYNC |
| `WorkflowClient` / runtime | yes | yes | Owns history cache (LRU by run) | `O(history)` replay on cache miss; `O(1)` append | ASYNC |
| `CronScheduler` | yes | no | Owns next-fire heap + lease | `O(log J)` per tick (`J` jobs) | ASYNC |
| `DistributedLock` | yes | yes | Backend client | `O(1)` | ASYNC |
| `SingleflightCache[V]` | yes | yes (sharded mutex + atomic waiters) | Owns TinyLFU entries + Bloom filter | `O(1)` lookup/coalesce | COMPUTE hit / ASYNC miss |
| `Bm25SearchIndex` | yes | yes (snapshot readers + single writer) | Owns segments | `O(Q * log D)` BM25 top-k (WAND) | COMPUTE search |
| `BackendTestClient` | yes | no | Owns in-memory cookie jar & router | `O(1)` route dispatch | ASYNC |
| `OtelTelemetry` | yes | yes (lock-free metrics/spans) | Process-global OTel provider | `O(1)` span/counter record | COMPUTE |

Memory: task payloads are `$buf[u8]` JSON blobs capped at `max_payload_bytes` (default 1 MiB, `ERR_WORKERS_TASK_SERIALIZATION_FAILED` above); larger data must be passed by reference (object-store key). Search postings are mmap-ed read-only; RSS is bounded by the term dictionary plus hot blocks. The `InMemory` broker allocates rings once (`lanes * capacity * slot_size` in `$tier2_dram`) and never reallocates on the hot path.

---

# 13. CROSS-LANGUAGE MAPPING & MIGRATION TABLES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Distributed Task Queue | none (`hiredis`-based hand-rolled) | Celery / Dramatiq / RQ | `apalis` / `fang` / `sidekiq-rs` | Spring Batch / JobRunr / Quartz | `TaskQueue`, `WorkerPool` |
| Canvas (chain/group/chord) | none | Celery canvas | none | Spring Integration | `CanvasBuilder` |
| Durable Workflows | Temporal C++ core | Temporal Python SDK / DBOS | Temporal / Restate / `durable-rs` | Temporal Java SDK / Camunda | `workflow_execution_fsm`, `WorkflowClient` |
| Cron | `libcron`, `croncpp` | APScheduler / Celery beat | `tokio-cron-scheduler` / `cron` | Quartz | `CronScheduler`, `CronSchedule` |
| Distributed lock | `redlock-cpp` | `redis-py` Lock / `redlock-py` | `redlock-rs` | Redisson / ShedLock | `DistributedLock` |
| Rate limiter | none | `limits` / `slowapi` | `governor` | Bucket4j / Resilience4j | `RateLimiter` (GCRA) |
| Outbox / Inbox | none | custom / Debezium | custom / `outbox-pattern` | Debezium outbox / Axon | `TransactionalOutbox`, `InboxDeduper` |
| Singleflight Cache | none | `cachetools` + lock | `moka` / `singleflight` | Caffeine `LoadingCache` | `SingleflightCache[V]` |
| BM25 Full-Text Search | Xapian / Lucene++ | Whoosh / Tantivy-py | `tantivy` | Apache Lucene | `Bm25SearchIndex` |
| Email composition + SMTP | `libcurl` SMTP / vmime | `smtplib` + `email` / `mjml-python` | `lettre` + `mrml` | Jakarta Mail + MJML | `EmailComposer` |
| In-memory TestClient | none | FastAPI `TestClient` | `axum::test` / `tower::ServiceExt` | `MockMvc` | `BackendTestClient` |
| Telemetry | `opentelemetry-cpp` | `opentelemetry-python` / `prometheus_client` | `opentelemetry` / `metrics` | Micrometer / OTel Java | `OtelTelemetry` |

**Not provided (consciously)**: a global interpreter lock-style thread-pool executor (`concurrent.futures`) - concurrency is `$routine`-based; `pickle` task serialisation (code execution on deserialisation) - only the typed JSON path exists; Celery's `acks_on_failure_or_timeout` quirks - `ack_late` + explicit retry is the only model; Kafka-style partitioned logs as a task broker (use the dedicated MQ library under `non-std/`).

| Celery / Temporal / Quartz construct | Vetra |
| :--- | :--- |
| `@app.task(bind=True, autoretry_for=..., retry_backoff=True)` | `register_handler_ctx` + `RetryPolicy{backoff via BackoffKind}` |
| `task.apply_async(countdown=..., eta=...)` | `TaskOptions.countdown_ms` / `eta_unix_ms` |
| `chain(a.s(), b.s())` / `group` / `chord` | `CanvasBuilder::chain/group/chord` |
| Temporal `workflow.execute_activity` | `WorkflowContext::execute_activity` |
| Temporal `workflow.sleep` / `wait_condition` | `WorkflowContext::sleep` / `wait_signal` |
| Temporal `patched()` / `getVersion` | `WorkflowContext::get_version` |
| Quartz `CronTrigger` misfire instructions | `MisfirePolicy` |

---

# 14. PERFORMANCE & PLATFORM NOTES

- **`PostgresSkipLocked`**: Uses `SELECT ... FOR UPDATE SKIP LOCKED` with `LISTEN/NOTIFY` wakeup for zero-polling latency (`< 2 ms`) when Redis/NATS are not deployed; partial index `(lane, eta) WHERE state = 'ready'` keeps claim `O(log n)`; vacuum pressure is limited by moving completed rows to a partition dropped daily.
- **`RedisStreams`**: batch `XREADGROUP COUNT` equal to `prefetch_per_worker * concurrency`; `XAUTOCLAIM` sweeper runs every `visibility_timeout / 3` under a leader lease; 100-200k tasks/s per shard on a modern core with pipelined `XADD`.
- **Negative Bloom Filter**: `enable_negative_bloom: true` in `SingleflightCache` absorbs cache-penetration attacks (random non-existent IDs) in `< 50 ns` without touching the backing DB.
- **Search**: block-max WAND skips > 90% of postings on top-10 queries for common terms; segment merges are tiered (merge factor 10) on a low-priority `$tc` class so they cannot starve foreground queries; `ARM64` NEON / `x86-64` AVX2 accelerate postings bit-unpacking (SIMD-BP128).
- **Workflow replay**: history events are decoded lazily; replay cost is dominated by deserialisation (~1-2 us per event); cache the last 10 000 runs hot.
- **Platform**: all brokers behave identically except `InMemory` durability; Windows uses the same code paths (IOCP-backed async I/O); the Unix-signal graceful drain maps to `CTRL_BREAK_EVENT`/service stop control on Windows.

---

# 15. TESTING & BENCHMARK GUIDANCE

- Test `workflow_execution_fsm` crash recovery by killing a `WorkerPool` mid-step and verifying the replacement worker resumes from `active_step_idx` without duplicating committed steps; run the replayer against golden histories to catch non-determinism (`ERR_WORKERS_WORKFLOW_NON_DETERMINISTIC`).
- Test `SingleflightCache` under 100 concurrent `$routine`s requesting an uncached key and assert `loader_calls == 1`.
- Benchmark `TaskQueue.enqueue_json` throughput (tasks/s) across `InMemory`, `RedisStreams`, and `PostgresSkipLocked`.
- Mandatory test matrix: (1) visibility-timeout redelivery after worker kill, (2) retry backoff sequence equals `retry_delay_ms` for a fixed seed, (3) DLQ replay round trip, (4) chord counter exactly-once under redelivery, (5) unique_key/idempotency_key duplicate suppression, (6) cron DST gap/overlap, (7) lease fencing rejects stale token, (8) outbox ordered-per-aggregate under 4 concurrent relays, (9) BM25 scores equal a reference implementation within 1e-9 on a fixed corpus, (10) SMTP header-injection rejection, (11) `/readyz` reports a failed critical check without leaking error text.
- Deterministic simulation: the `InMemory` broker plus the `$std::time` manual clock runs a 24-hour cron/retry scenario in milliseconds with `$test:` determinism.

```vetra
$test: "retry_backoff_is_deterministic" {
    $var: RetryPolicy p <- RetryPolicy(max_retries: 5, initial_delay_ms: 250u64, backoff_multiplier: 2.0, jitter: false,
                                       send_to_dlq_on_exhaustion: true, max_delay_ms: 3600000u64, retry_on: [], never_retry_on: []);
    assert_eq(retry_delay_ms(&p, BackoffKind::Exponential, 1u8, 0u64).delay_ms, 250u64);
    assert_eq(retry_delay_ms(&p, BackoffKind::Exponential, 4u8, 0u64).delay_ms, 2000u64);
    assert_true(retry_delay_ms(&p, BackoffKind::Exponential, 6u8, 0u64).to_dlq);
}

$bench: "taskqueue_enqueue_inmemory" {
    $var: TaskQueue q <- $await TaskQueue::connect(QueueBrokerKind::InMemory, "mem://")?;
    $var: RetryPolicy r <- RetryPolicy(max_retries: 0, initial_delay_ms: 0u64, backoff_multiplier: 1.0, jitter: false,
                                       send_to_dlq_on_exhaustion: false, max_delay_ms: 0u64, retry_on: [], never_retry_on: []);
    $await q.enqueue_json("bench", "noop", "{}", 5u8, r)?;
}
```

---

# 16. WORKED EXAMPLES

## 16.1 Durable workflow + OTel + K8s probes

```vetra
at $env:$path::$default <- "std.backend.workers" get {
    "TaskQueue", "QueueBrokerKind", "RetryPolicy", "OtelTelemetry", "WorkersError"
}

$async $fn:"setup_workers_and_probes"(ApiRouter &mut router) -> Result[TaskQueue, WorkersError] {
    $var: TaskQueue q <- $await TaskQueue::connect(QueueBrokerKind::PostgresSkipLocked, "postgres://localhost/app")?;
    OtelTelemetry::mount_k8s_health_probes(router, $lambda: $true);
    $var: RetryPolicy retry <- RetryPolicy(
        max_retries: 5, initial_delay_ms: 250u64,
        backoff_multiplier: 2.0, jitter: true, send_to_dlq_on_exhaustion: true,
        max_delay_ms: 3600000u64, retry_on: [], never_retry_on: []
    );
    $await q.enqueue_json("emails", "send_welcome", "{\"user_id\":42}", 10u8, retry)?;
    $ret Ok(q);
}
```

## 16.2 Order saga with compensation and a durable timer

```vetra
$async $fn:"order_workflow"(&mut WorkflowContext ctx, string order_json) -> Result[string, WorkersError] {
    $var: RetryPolicy act_retry <- RetryPolicy(max_retries: 3, initial_delay_ms: 500u64, backoff_multiplier: 2.0, jitter: true,
                                               send_to_dlq_on_exhaustion: false, max_delay_ms: 60000u64, retry_on: [], never_retry_on: ["ERR_VALIDATION"]);
    $var: string reservation <- $await ctx.execute_activity("reserve_stock", order_json, &act_retry, 30000u64)?;
    ctx.register_compensation("release_stock", reservation);

    $var: string payment <- $await ctx.execute_activity("charge_card", order_json, &act_retry, 60000u64)?;
    ctx.register_compensation("refund_card", payment);

    # wait up to 48 h for the warehouse signal; the timer is durable and survives restarts
    $var: Option[string] shipped <- $await ctx.wait_signal("shipped", Some(172800000u64))?;
    $match: shipped {
        Some(tracking) => { $ret Ok(tracking); },
        None => { $ret Err(WorkersError::ERR_WORKERS_WORKFLOW_TIMEOUT); }   # triggers LIFO compensations: refund_card, release_stock
    }
}
```

## 16.3 Cached lookup with tagged invalidation and BM25 search

```vetra
$async $fn:"find_articles"(Bm25SearchIndex idx, SingleflightCache[$list[SearchHit]] cache, string q) -> Result[$list[SearchHit], WorkersError] {
    $ret $await cache.get_or_compute("q:" + q, 30u64, $async || { Ok(idx.search(q, 10u32, None)) });
}
```

---

# 17. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { WorkersError };
    $obj: { WorkerPool };
    $fn: { workers_error_message, workers_error_is_retryable, retry_delay_ms, cron_next_after }
}
```


## Additional source libraries: distributed compute (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `pyspark` | cluster dataframe and sql engine | workers module (jobs, stages) plus dataframe module |
| `dagster` | asset based orchestration | workflow part of the workers module (dependency graphs with `graphlib`) |
| `apache-airflow` | scheduled dag orchestration | workers module scheduling with `sched` and `graphlib` |
| `luigi` | dependency resolution for batch jobs | `graphlib` ordering plus workers |

## Container adapters

Each record is one sequential struct of the unified value container (docs/conventions/unified-value-container-format.md): first child the schema name (text), second the version (uint 1), then the fields in the order shown. Statuses are the container statuses (ERR_VALUE_CONTAINER_*). Seal or encrypt the written bytes with the envelope (seal_value, encrypt_value of secure_transport, or the value_container envelope).

| Record (schema name) | Functions | Fields after the schema name and version |
| :--- | :--- | :--- |
| `job_payload` | `backend_workers_container_job_payload_encode` / `_decode` | task (text), job (text), args (bytes), attempt (uint), eta (uint), priority (uint) |
| `job_result` | `backend_workers_container_job_result_encode` / `_decode` | job (text), status (uint), value (bytes), error_code (int) |
