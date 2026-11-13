# STANDARD WORKERS, DURABLE WORKFLOWS, CACHE, SEARCH & OBSERVABILITY LIBRARY ($std::backend::workers)

- **NOTE**: This specification defines **`$std::backend::workers`** (a member module of the [`std-backend`](std-backend-library.md) package, registered in **`$default`** via `at $env:$path::$default <- "std.backend.workers" get .`).
- **NOTE**: Delivers Celery / BullMQ / Temporal-class asynchronous execution & backend platform services: durable `TaskQueue` (backed by [`$std::redis`](../db/std-db-nosql-library.md) / [`$std::psycopg`](../db/std-db-library.md) / NATS / InMemory brokers) with backoff+jitter, priority lanes, Dead Letter Queues (`DLQ`), Canvas DAGs (`chain`, `group`, `chord`), and durable crash-proof Workflow Execution (`workflow_execution_fsm`); overlap-guarded Cron + Distributed Leases (`RedisLock`); Transactional Outbox CDC relay ([`$std::sqlalchemy`](../db/std-db-sqlalchemy-library.md)); stampede-proof `SingleflightCache` + Bloom negative filter; **BM25 Full-Text & Faceted Search**; HTML/MJML Email Composer; zero-socket **`BackendTestClient`**; and **OpenTelemetry (`traceparent`) / Prometheus `/metrics` / Kubernetes `/healthz` + `/readyz` Probes**.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models (`$stmac`), every individual state MUST strictly be defined as an individual `$struct: $state_*`.

---

# 1. DISTRIBUTED TASK QUEUE, CANVAS DAGs & DURABLE WORKFLOWS (`workers::queue`, `workers::workflow`)

```vetra
$enum: QueueBrokerKind { InMemory, RedisStreams, PostgresSkipLocked, NatsJetStream }

$struct: RetryPolicy {
    u8 max_retries;
    u64 initial_delay_ms;
    float64 backoff_multiplier;
    bool jitter;
    bool send_to_dlq_on_exhaustion;
}

$class: "TaskQueue" {
    $fn:"connect"(QueueBrokerKind broker, string dsn) -> Result[TaskQueue, string];
    $fn:"enqueue_json"(&mut $self, string queue_name, string task_name, string payload_json, u8 priority, RetryPolicy retry) -> Result[string, string];
    $fn:"chain_dag"(&mut $self, $list<string> ordered_task_ids) -> Result[string, string];
    $fn:"chord_fanout_join"(&mut $self, $list<string> parallel_ids, string callback_task_name) -> Result[string, string];
    $fn:"replay_dlq_task"(&mut $self, string dlq_msg_id) -> Result[void, string];
}

# Durable Crash-Proof Workflow State Machine ($stmac)
$struct: $state_wf_scheduled   { string workflow_id; string run_id; }
$struct: $state_wf_running     { u32 active_step_idx; u32 completed_steps; }
$struct: $state_wf_sleeping    { string timer_id; u64 wake_unix_ms; }
$struct: $state_wf_retrying    { u32 attempt_num; u64 next_backoff_ms; }
$struct: $state_wf_completed   { string result_json; }
$struct: $state_wf_dlq_failed  { string final_error; bool compensated; }

$stmac: ($name <- "workflow_execution_fsm"; $model <- deterministic-finite-automaton) {
    $states: [
        $struct:$state_wf_scheduled, $struct:$state_wf_running,
        $struct:$state_wf_sleeping, $struct:$state_wf_retrying,
        $struct:$state_wf_completed, $struct:$state_wf_dlq_failed
    ];
    $init: $struct:$state_wf_scheduled;
    $transition: (from: $state_wf_scheduled, to: $state_wf_running,    on: worker_leased);
    $transition: (from: $state_wf_running,   to: $state_wf_sleeping,   on: await_timer_or_signal);
    $transition: (from: $state_wf_sleeping,  to: $state_wf_running,    on: timer_or_signal_fired);
    $transition: (from: $state_wf_running,   to: $state_wf_retrying,   on: step_transient_err);
    $transition: (from: $state_wf_retrying,  to: $state_wf_running,    on: backoff_elapsed);
    $transition: (from: $state_wf_running,   to: $state_wf_completed,  on: all_steps_committed);
    $transition: (from: $state_wf_retrying,  to: $state_wf_dlq_failed, on: max_retries_exceeded);
}
```

---

# 2. CRON SCHEDULER, DISTRIBUTED LOCKS & TRANSACTIONAL OUTBOX (`workers::cron`, `workers::outbox`)

```vetra
$class: "CronScheduler" {
    $fn:"new"(string lock_backend_dsn) -> CronScheduler; # Uses distributed advisory lease so only 1 replica executes
    $fn:"schedule"(&mut $self, string job_name, string cron_6_field, bool prevent_overlap, $fn() -> Result[void, string] job_fn) -> void;
}

$class: "TransactionalOutbox" {
    # Appends domain events inside the active DbTransaction and relays reliably via polling/CDC
    $fn:"stage_event"(DbTransaction &tx, string aggregate_type, string event_type, string payload_json) -> Result[u64, string];
    $fn:"relay_pending_batch"(u32 max_batch, $fn(string, string) -> Result[void, string] publisher) -> Result[u32, string];
}
```

---

# 3. `SingleflightCache`, BM25 SEARCH & EMAIL TEMPLATES (`workers::cache`, `search`, `mail`)

```vetra
$class: "SingleflightCache<V>" {
    # Coalesces thundering-herd misses for identical keys + optional Bloom filter for negative keys
    $fn:"new"(u64 max_entries, bool enable_negative_bloom) -> SingleflightCache<V>;
    $fn:"get_or_compute"(&mut $self, string key, u64 ttl_secs, $fn() -> Result[V, string] loader) -> Result[V, string];
    $fn:"invalidate_prefix"(&mut $self, string prefix) -> u32;
}

$struct: SearchHit { string doc_id; float64 bm25_score; $map<string, string> highlights; }

$class: "Bm25SearchIndex" {
    $fn:"open"(string index_dir, $list<string> indexed_fields) -> Result[Bm25SearchIndex, string];
    $fn:"upsert_document"(&mut $self, string doc_id, $map<string, string> fields) -> void;
    $fn:"search"($self_ref, string query, u32 top_k, Option<string> facet_filter) -> $list<SearchHit>;
}

$class: "EmailComposer" {
    $fn:"render_mjml_to_html"(string mjml_template, $map<string, string> vars) -> Result[(string, string), string]; # (html, text)
    $fn:"send_smtp"(string smtp_uri, string to_addr, string subject, string html_body, string text_body) -> Result[void, string];
}
```

---

# 4. ZERO-SOCKET `BackendTestClient`, OPENTELEMETRY & K8s PROBES (`workers::test`, `obs`)

```vetra
$class: "BackendTestClient" {
    # Dispatches directly against ApiRouter/HttpServer without binding a TCP port; supports cookie jar + WS tests
    $fn:"for_router"(ApiRouter router) -> BackendTestClient;
    $fn:"get"(&mut $self, string path) -> HttpResponse;
    $fn:"post_json<T>"(&mut $self, string path, &T body) -> HttpResponse;
    $fn:"with_bearer_jwt"(&mut $self, string token) -> void;
}

$class: "OtelTelemetry" {
    $fn:"init_otlp_exporter"(string service_name, string grpc_endpoint) -> Result[void, string];
    $fn:"export_prometheus_text"() -> string;
    $fn:"mount_k8s_health_probes"(&mut ApiRouter router, $fn() -> bool readiness_check) -> void; # /healthz & /readyz
}

$test: "workers_singleflight_cache_and_test_client" {
    $var: u32 loader_calls <- 0u;
    $var: SingleflightCache<string> cache <- SingleflightCache<string>::new(128u64, true);
    $var: string v1 <- cache.get_or_compute("user:1", 60u64, || { loader_calls <- loader_calls + 1u; Ok("Ada") })?;
    $var: string v2 <- cache.get_or_compute("user:1", 60u64, || { loader_calls <- loader_calls + 1u; Ok("Ada") })?;
    assert_eq(v1, "Ada");
    assert_eq(v2, "Ada");
    assert_eq(loader_calls, 1u);
}
```

---

# 5. DISTRIBUTED OUTBOX RELAY PIPELINE & UNIFIED `$export` MANIFEST

```vetra
$@Hod: "vmem_tier"($tier2_ram)
$fn: "relay_transactional_outbox_pipeline"(u32 batch_size, $fn(string, string) -> Result[void, string] publish_fn) -> Result[u32, string] {
    $pl: (serial, SISE) {
        $stage: "claim_pending_outbox_rows_skip_locked" {
            # SELECT ... FOR UPDATE SKIP LOCKED batch of uncommitted relay events
        }
        $stage: "publish_and_mark_delivered" {
            # Publish with idempotency key and mark delivered_at timestamp
        }
    }
    $ret TransactionalOutbox::relay_pending_batch(batch_size, publish_fn);
}

$export: {
    QueueBrokerKind, RetryPolicy, TaskQueue, CronScheduler,
    TransactionalOutbox, SingleflightCache, SearchHit, Bm25SearchIndex,
    EmailComposer, BackendTestClient, OtelTelemetry, workflow_execution_fsm,
    $state_wf_scheduled, $state_wf_running, $state_wf_sleeping,
    $state_wf_retrying, $state_wf_completed, $state_wf_dlq_failed,
    relay_transactional_outbox_pipeline
};
```

---

# 6. TYPED ERROR MODEL, WORKER POOL & EDGE CASES (`$std::backend::workers`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `WorkersError` -> `@error_band("E10460..E10479")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8.

```vetra
@error_band("E10460..E10479")
$enum: WorkersError {
    ErrBrokerUnreachable(string),
    ErrTaskSerializationFailed(string),
    ErrTaskMovedToDlq(string),  # Exhausted max_retries
    ErrAdvisoryLockHeld(string),# Another replica holds CronScheduler lease
    ErrOutboxRelayFailed(string),
    ErrSingleflightLoaderFailed(string),
    ErrSearchIndexCorrupt(string),
    ErrSmtpDeliveryFailed(string)
}

$class: "WorkerPool" {
    $fn:"new"(TaskQueue &queue, u32 concurrency) -> WorkerPool;
    $fn:"register_handler"(&mut WorkerPool self, string task_name, $fn(string) -> Result[void, string] handler) -> void;
    $fn:"run_until_shutdown"(&mut WorkerPool self, u64 drain_timeout_ms) -> Result[void, WorkersError];
}

$fn:"workers_error_message"(WorkersError err) -> string;
```

**Edge cases**:
- `SingleflightCache.get_or_compute` coalesces concurrent in-flight misses for the same `key` onto a single `loader()` invocation; if `loader()` returns `Err`, the error is propagated to all waiting callers without caching the failure.
- `CronScheduler` acquires a TTL-bounded distributed lease (`RedisLock` or Postgres advisory lock) before invoking `job_fn`; if `prevent_overlap == true` and the previous run still holds the lease, the tick is skipped rather than queued.
- `TransactionalOutbox.stage_event` must be called inside the *same* `DbTransaction` as the domain mutation so the event is never lost or published without its DB commit.
- `BackendTestClient` supports cookie persistence across requests (`Set-Cookie` -> `Cookie`) and `with_bearer_jwt` overrides without binding any OS port.

---

# 7. THREAD-SAFETY, OWNERSHIP & COMPLEXITY SUMMARY

| Type | Send | Sync | Ownership | Time Complexity |
| :--- | :-: | :-: | :--- | :--- |
| `TaskQueue` | yes | yes (pooled broker client) | Owns broker connection pool | `O(1)` enqueue; `O(V + E)` DAG chain |
| `SingleflightCache<V>` | yes | yes (sharded mutex + atomic waiters) | Owns LRU/LFU entries + Bloom filter | `O(1)` lookup/coalesce |
| `Bm25SearchIndex` | yes | yes (reader-writer index lock) | Owns inverted index segments | `O(Q * log D)` BM25 top-k |
| `BackendTestClient` | yes | no | Owns in-memory cookie jar & router | `O(1)` route dispatch |
| `OtelTelemetry` | yes | yes (lock-free metrics/spans) | Process-global OTel provider | `O(1)` span/counter record |

---

# 8. EQUIVALENT FEATURES IN OTHER STANDARD LIBRARIES

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Distributed Task Queue | none | Celery / Dramatiq / RQ | `apalis` / `fang` | Spring Batch / JobRunr | `TaskQueue`, `WorkerPool` |
| Durable Workflows | Temporal C++ SDK | Temporal Python SDK | Temporal / Restate | Temporal Java SDK | `workflow_execution_fsm` |
| Singleflight Cache | none | `cachetools` + lock | `moka` / `singleflight` | Caffeine `LoadingCache` | `SingleflightCache<V>` |
| BM25 Full-Text Search | Xapian / Lucene++ | Whoosh / Tantivy-py | `tantivy` | Apache Lucene | `Bm25SearchIndex` |
| In-memory TestClient | none | FastAPI `TestClient` | `axum::test` / `tower::ServiceExt` | `MockMvc` | `BackendTestClient` |

---

# 9. PERFORMANCE & PLATFORM NOTES

- **`PostgresSkipLocked`**: Uses `SELECT ... FOR UPDATE SKIP LOCKED` with `LISTEN/NOTIFY` wakeup for zero-polling latency (`< 2 ms`) when Redis/NATS are not deployed.
- **Negative Bloom Filter**: `enable_negative_bloom: true` in `SingleflightCache` absorbs cache-penetration attacks (random non-existent IDs) in `< 50 ns` without touching the backing DB.

---

# 10. TESTING & BENCHMARK GUIDANCE

- Test `workflow_execution_fsm` crash recovery by killing a `WorkerPool` mid-step and verifying the replacement worker resumes from `active_step_idx` without duplicating committed steps.
- Test `SingleflightCache` under 100 concurrent `$routine`s requesting an uncached key and assert `loader_calls == 1`.
- Benchmark `TaskQueue.enqueue_json` throughput (tasks/s) across `InMemory`, `RedisStreams`, and `PostgresSkipLocked`.

---

# 11. PRACTICAL EXAMPLE: DURABLE WORKFLOW + OTEL + K8s PROBES

```vetra
at $env:$path::$default <- "std.backend.workers" get {
    "TaskQueue", "QueueBrokerKind", "RetryPolicy", "OtelTelemetry"
}

$fn:"setup_workers_and_probes"(ApiRouter &mut router) -> Result[TaskQueue, string] {
    $var: TaskQueue q <- TaskQueue::connect(QueueBrokerKind::PostgresSkipLocked, "postgres://localhost/app")?;
    OtelTelemetry::mount_k8s_health_probes(router, ($fn() -> bool { $ret true; }));
    $var: RetryPolicy retry <- RetryPolicy(
        max_retries: 5, initial_delay_ms: 250u64,
        backoff_multiplier: 2.0, jitter: true, send_to_dlq_on_exhaustion: true
    );
    q.enqueue_json("emails", "send_welcome", "{\"user_id\":42}", 10u8, retry)?;
    $ret Ok(q);
}
```

---

# 12. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { WorkersError };
    $obj: { WorkerPool };
    $fn: { workers_error_message }
}
```
