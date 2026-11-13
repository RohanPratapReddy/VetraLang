# UNIVERSAL MESSAGE QUEUES & EVENT STREAMING LIBRARY ($lib::sys::mq)

- **NOTE**: This specification defines the complete Universal Message Queues & Event Streaming Library (`$lib::sys::mq`, aliased as `$lib::sys::stream`). It provides AMQP 0-9-1 / MQTT 5 / NATS-style message queueing (exchanges, topic wildcards, acknowledgements, prefetch, dead-letter, TTL, priority, publisher confirms), Kafka-style partitioned replayable commit logs (segments, ISR replication, leader epochs, log compaction, idempotent producers, transactions), consumer group coordination (cooperative rebalancing), distributed cron scheduling, and lag-driven horizontal worker autoscaling.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct` (`E4001`).
- **NOTE (execution model, round 2)**: Vetra is Hyper-Async. Every call that touches a broker, a log segment, a replica or a timer is **`ASYNC`** and returns `$handle[Result[T, MqError]]` (completion via `$intr`/`$intr_cycle`). `COMPUTE`: pure functions (topic matching, cron next-fire computation, partitioner, autoscaler arithmetic, record batch encoding/CRC). The **strict durability fence** (`fdatasync`/`FUA` group commit on `$vmem.$tier5_storage`) is the only `SYNC-GATE` the library relies on; it is executed by the partition's flusher routine, never by the caller, so an `append` handle simply completes after the fence (`acks = Durable`) or after replication (`acks = IsrQuorum`) or immediately after the in-memory enqueue (`acks = Leader`).
- **NOTE (receivers)**: `&self` / `&mut self` receivers follow the dominant sibling spelling (owner receiver decision pending, `R2-A3-09`). Former `Result[T, string]` signatures are `Result[T, MqError]`; `$list<T>` / `$dict<K, V>` keep this file's angle form.

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::sys::mq`, package `"lib.sys.mq"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.sys.mq" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
- **Cross-links**: durable job queues/workflows in the std backend: [`$std::backend::workers`](../../std/backend/std-backend-workers-library.md); same-host low-latency lanes: [`lib-sys-ipc-library.md`](lib-sys-ipc-library.md); replication placement and consensus membership: [`lib-sys-cluster-library.md`](lib-sys-cluster-library.md), [`lib-sys-storage-distrib-library.md`](lib-sys-storage-distrib-library.md); metrics/tracing of lag and throughput: [`lib-sys-observability-security-library.md`](lib-sys-observability-security-library.md); TLS/SASL transports: [`$std::net`](../../std/net/std-net-library.md), [`$std::ssl`](../../std/crypto/std-ssl-tls-library.md); worker pools and traffic controllers: [`std-concurrency-library.md`](../../std/core/std-concurrency-library.md).

---

## Table of contents

1. Architecture & sub-namespace layout
2. Message queues & pub/sub brokers (`queue`)
3. Replayable event streaming (`stream`)
4. Distributed task scheduler & autoscaler (`sched`, `scale`)
5. Formal state machine: event stream partition (`$stmac`)
6. Multi-scale routine worker pools & pipelined consumers (`$tc` + `$pl`)
7. Export declarations (`$export`)
8. Practical ingestion & usage examples
9. Typed error model & edge cases
10. Thread-safety, ownership, execution class & complexity summary
11. Equivalent features in other languages / systems (migration table)
12. Performance & platform notes
13. Testing & benchmark guidance
14. Addendum export declarations (`$export`)

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$lib::sys::mq` manages asynchronous message delivery, replayable event logs, and worker concurrency:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$lib::sys::mq::queue`** | AMQP / MQTT / NATS queues, exchanges and topic matching, dead-letter exchanges, publish-subscribe brokers, publisher confirms | `$vmem.$tier2_dram` |
| **`$lib::sys::mq::stream`**| Partitioned append-only event logs, In-Sync Replicas (ISR), compaction/retention, idempotent + transactional producers, consumer groups | `$vmem.$tier5_storage` / `$vmem.$tier2_dram` |
| **`$lib::sys::mq::sched`** | Distributed task scheduler, cron expressions, delayed wheel timers | `$vmem.$tier2_dram` |
| **`$lib::sys::mq::scale`** | Metrics-driven autoscaler adjusting worker pool capacity based on queue lag | `$vmem.$tier0_cache` |

- Delivery guarantee matrix (what each layer can promise): **queue** `AtMostOnce` (QoS 0 / auto-ack), `AtLeastOnce` (ack after processing; redelivery on timeout/nack), `EffectivelyOnce` (consumer-side dedup on `message_id` window); **stream** `AtLeastOnce` by default (commit after process), `ExactlyOnce` only within the library for `consume -> process -> produce` loops using transactions (Section 3.5) — end-to-end exactly-once with an external sink requires an idempotent sink.

---

# 2. MESSAGE QUEUES & PUBSUB BROKERS ($lib::sys::mq::queue)

Provides unified interfaces for transient and persistent message queues:

```vetra
$struct: MessageEnvelope {
    string message_id;
    string topic_or_routing_key;
    $dict<string, string>: headers;
    $buf[u8]: payload;
    u64 timestamp_ms;
    u32 redelivery_count;
}

$enum: ExchangeKind {
    Direct,          # routing key == binding key (AMQP direct)
    Fanout,          # every bound queue
    Topic,           # wildcard bindings, Section 2.2
    Headers,         # match on header map (x-match all|any)
    ConsistentHash   # key hash over bound queues (rabbitmq-consistent-hash style)
}

$enum: QueueKind {
    Classic,         # single-node, memory + disk paging
    Quorum,          # Raft-replicated, at-least-once durable
    Stream,          # append-only log view of a stream partition set
    Lazy             # always paged to disk, minimal RAM
}

$enum: DeliveryGuarantee { AtMostOnce, AtLeastOnce, EffectivelyOnce }

$struct: QueueConfig {
    QueueKind kind;
    bool durable;                          # survives broker restart
    bool exclusive;                        # bound to the declaring connection
    bool auto_delete;                      # removed when the last consumer leaves
    Option[u64] max_length;                # messages; overflow policy below
    Option[u64] max_length_bytes;
    string overflow;                       # "drop-head" | "reject-publish" | "reject-publish-dlx"
    Option[u32] message_ttl_ms;            # per-queue TTL (per-message `expiration` header overrides lower)
    Option[u32] queue_ttl_ms;              # delete when unused this long
    Option[string] dead_letter_exchange;
    Option[string] dead_letter_routing_key;
    Option[u8] max_priority;               # 1..255; enables priority ordering (cost grows with levels, recommend <= 10)
    u32 max_redeliveries;                  # after this the message is dead-lettered; default 5, 0 = unlimited
    u32 prefetch;                          # consumer QoS window, default 64
    u32 visibility_timeout_ms;             # SQS-like: unacked after this -> redelivered; default 30000
    DeliveryGuarantee guarantee;           # default AtLeastOnce
}

$struct: PublishOptions {
    bool mandatory;                        # unroutable -> returned to publisher (ERR_MQ_TOPIC_NOT_FOUND)
    bool persistent;                       # delivery_mode 2
    Option[u8] priority;
    Option[u32] expiration_ms;
    Option[string] dedup_id;               # FIFO-style deduplication window (5 min)
    Option[string] group_id;               # per-group ordering (SQS FIFO message group)
    bool wait_confirm;                     # complete the handle only after broker confirm
}

$class: "MessageQueueClient" {
    $fn:"connect"(string broker_uri) -> $handle[Result[MessageQueueClient, MqError]];                     # ASYNC: amqp://, amqps://, mqtt://, mqtts://, nats://, tls:// URIs
    $fn:"declare_exchange"(string name, ExchangeKind kind, bool durable) -> $handle[Result[void, MqError]];  # ASYNC: idempotent when attributes match
    $fn:"declare_queue"(string name, QueueConfig config) -> $handle[Result[void, MqError]];               # ASYNC
    $fn:"bind"(string queue, string exchange, string binding_key) -> $handle[Result[void, MqError]];      # ASYNC
    $fn:"publish"(string topic, MessageEnvelope message) -> $handle[Result[void, MqError]];               # ASYNC: legacy form = publish_with(default options)
    $fn:"publish_with"(string topic, MessageEnvelope message, PublishOptions opts) -> $handle[Result[void, MqError]]; # ASYNC: confirm per opts.wait_confirm
    $fn:"subscribe"(string topic_pattern, fn(MessageEnvelope) -> bool callback) -> $handle[Result[void, MqError]];   # ASYNC: callback returns true = ack, false = nack(requeue)
    $fn:"consume"(string queue, u32 prefetch) -> $handle[Result[MessageStream, MqError]];                 # ASYNC: pull-style stream; each next() is an ASYNC read
    $fn:"acknowledge"(string message_id) -> void;                                                         # COMPUTE: enqueues ack on the connection (batched, cumulative-ack optimisation)
    $fn:"reject"(string message_id, bool requeue_to_dlq) -> void;                                         # COMPUTE: see Section 2.3
    $fn:"nack_multiple"(string up_to_message_id, bool requeue) -> void;                                   # COMPUTE: AMQP basic.nack multiple=true
    $fn:"purge_queue"(string queue) -> $handle[Result[u64, MqError]];                                     # ASYNC: returns messages dropped
    $fn:"close"() -> $handle[Result[void, MqError]];                                                      # ASYNC: flushes pending acks/confirms
}

$class: "MessageStream" {
    $fn:"next"(&mut self) -> $handle[Result[Option[MessageEnvelope], MqError]];                           # ASYNC: None = stream closed
    $fn:"cancel"(&mut self) -> $handle[Result[void, MqError]];                                            # ASYNC
}

$fn:"topic_matches"(string pattern, string subject, string dialect) -> bool;                              # COMPUTE: dialect = "amqp" | "mqtt" | "nats"
```

## 2.1 Exchange routing

| Exchange | Routing rule | Typical use |
| :--- | :--- | :--- |
| `Direct` | exact match of routing key to binding key | task queues by type |
| `Fanout` | all bound queues, key ignored | broadcast, cache invalidation |
| `Topic` | wildcard match, Section 2.2 | event routing (`orders.*.created`) |
| `Headers` | `x-match=all|any` on header map | content-based routing |
| `ConsistentHash` | `hash(key) mod sum(weights)` across bound queues | affinity sharding |

## 2.2 Topic wildcards by dialect

| Dialect | Word separator | Single-level | Multi-level | Notes |
| :--- | :-: | :-: | :-: | :--- |
| `amqp` | `.` | `*` (exactly one word) | `#` (zero or more words) | `a.#` matches `a`; keys up to 255 bytes |
| `mqtt` | `/` | `+` | `#` (must be last; matches parent too) | topics beginning `$` (e.g. `$SYS`) never match a leading wildcard; shared subs `$share/group/filter` |
| `nats` | `.` | `*` | `>` (one or more, last token) | case-sensitive; `>` needs at least one token |

- Matching is a trie walk, `O(L)` in subject length `L` (number of words), independent of the number of subscriptions; the trie is copy-on-write and read lock-free.
- MQTT retained messages: `retain=true` publish stores the last message per topic (empty payload clears); delivered to new matching subscribers with `retain=1`. Will messages (LWT) are published when a session ends without a clean disconnect (`will_delay_interval` honoured).

## 2.3 Acknowledgement, redelivery, dead-lettering

1. Delivery is bounded by `prefetch` unacked messages per consumer (credit window); a slow consumer therefore cannot receive more than `prefetch` messages (flow control without broker memory growth).
2. `acknowledge(id)` removes the message. If neither ack nor nack arrives within `visibility_timeout_ms` the message becomes visible again with `redelivery_count + 1`.
3. `reject(id, requeue_to_dlq)`: `true` routes **directly** to `dead_letter_exchange` with headers `x-death` (reason `rejected`, count, original queue/exchange/routing-key); `false` requeues to the head of the queue (original position for classic queues; at the tail for quorum queues, to prevent poison-pill head-of-line loops) and increments `redelivery_count`.
4. When `redelivery_count > max_redeliveries` the message is dead-lettered (reason `max-redeliveries`), and the stream FSM reaches `$state_stream_dlq_routed`. Other DLX reasons: `expired` (TTL), `maxlen` (overflow policy `drop-head`).
5. TTL is checked at the **head** of the queue (a message deeper in the queue expires lazily when it reaches the head or via a periodic sweep every `1 s`); per-message TTL does not reorder.
6. Publisher confirms: with `wait_confirm`, the handle completes when the broker has persisted (durable queues: after the durability fence / quorum replication) — confirms may arrive batched and out of order and are matched by internal delivery tag.
7. Ordering: per-queue FIFO for a single consumer; with `N` competing consumers ordering is lost across consumers (use `group_id` / `ConsistentHash` or a stream partition for per-key order).
8. QoS 2 semantics (MQTT) are implemented with the `PUBREC/PUBREL/PUBCOMP` handshake and a persistent packet-id store on both sides: exactly-once *delivery to the broker session*, not to application side effects.

---

# 3. REPLAYABLE EVENT STREAMING ($lib::sys::mq::stream)

Provides ordered, partitioned, durable append-only event streams:

```vetra
$struct: StreamRecord {
    u64 offset;
    u64 timestamp;
    string key;
    $buf[u8]: value;
    $dict<string, string>: headers;
}

$enum: Acks {
    Leader,          # ack after leader's in-memory append (fastest, may lose on leader crash)
    IsrQuorum,       # ack after min_insync replicas hold it in memory (default)
    Durable          # ack after min_insync replicas fsynced (strict durability fence)
}

$enum: CleanupPolicy { Delete, Compact, DeleteAndCompact }

$struct: StreamConfig {
    u32 partitions;
    u32 replication_factor;                # default 3
    u32 min_insync_replicas;               # default 2
    CleanupPolicy cleanup;                 # default Delete
    Option[u64] retention_ms;              # default 7 days
    Option[u64] retention_bytes;           # per partition
    u64 segment_bytes;                     # default 1 GiB; roll on size or segment_ms
    u64 segment_ms;                        # default 7 days
    u32 index_interval_bytes;              # sparse offset index step, default 4096
    u64 max_message_bytes;                 # default 1 MiB
    bool unclean_leader_election;          # default false
    u64 compaction_min_lag_ms;             # records newer than this are never compacted
    u64 delete_retention_ms;               # tombstone retention, default 24 h
}

$class: "EventStreamPartition" {
    $field: string stream_name;
    $field: u32 partition_id;
    $field: u64 high_watermark;

    $fn:"append"(string key, $buf[u8] value) -> $handle[Result[u64, MqError]];                            # ASYNC: returns the assigned offset
    $fn:"append_batch"($list<StreamRecord> records, Acks acks) -> $handle[Result[u64, MqError]];          # ASYNC: returns first offset; batch is atomic within the partition
    $fn:"read_from_offset"(u64 start_offset, u32 max_records) -> $handle[Result[$list<StreamRecord>, MqError]]; # ASYNC (storage read; served from page cache in $tier2 when hot)
    $fn:"read_from_timestamp"(u64 timestamp_ms, u32 max_records) -> $handle[Result[$list<StreamRecord>, MqError]]; # ASYNC: first record with timestamp >= t (time index)
    $fn:"commit_offset"(string consumer_group, u64 offset) -> $handle[Result[void, MqError]];             # ASYNC: stored in the internal offsets stream, compacted
    $fn:"committed_offset"(string consumer_group) -> $handle[Result[Option[u64], MqError]];               # ASYNC
    $fn:"earliest_offset"(&self) -> u64;                                                                  # COMPUTE: log start offset (after retention)
    $fn:"latest_offset"(&self) -> u64;                                                                    # COMPUTE: high watermark
    $fn:"truncate_before"(u64 offset) -> $handle[Result[u64, MqError]];                                   # ASYNC: delete-records; returns new log start
}

$class: "ConsumerGroupCoordinator" {
    $fn:"join_group"(string group_id, string stream_name) -> $handle[Result[$list<u32>, MqError]];        # ASYNC: assigned partitions
    $fn:"heartbeat"(string group_id) -> $handle[Result[bool, MqError]];                                   # ASYNC: false = rebalance pending (call join_group again)
    $fn:"leave_group"(string group_id) -> $handle[Result[void, MqError]];                                 # ASYNC
    $fn:"set_assignor"(string group_id, string assignor) -> void;                                         # COMPUTE: "range" | "round_robin" | "cooperative_sticky"
    $fn:"lag"(string group_id, string stream_name) -> $handle[Result[u64, MqError]];                      # ASYNC: sum over partitions of (latest - committed)
}
```

## 3.1 Segment, index and record format

- A partition is a directory of segments `<base_offset>.log` + `<base_offset>.index` (sparse: one `(relative_offset:u32, position:u32)` entry per `index_interval_bytes`) + `<base_offset>.timeindex` (`(timestamp:u64, relative_offset:u32)`); lookup by offset is: binary search the segment list (`O(log S)`), binary search the sparse index, then a short sequential scan.
- **Record batch** (the unit of replication/CRC): `base_offset:u64 | length:u32 | leader_epoch:u32 | magic:u8 | crc32c:u32 | attributes:u16 (compression: none/lz4/zstd, timestamp type, transactional, control) | last_offset_delta:u32 | first_timestamp:u64 | max_timestamp:u64 | producer_id:i64 | producer_epoch:i16 | base_sequence:i32 | records...`; records use varint deltas (offset delta, timestamp delta) with key/value/header varint length prefixes.
- CRC32-C covers everything after the `crc32c` field; a mismatch on read -> truncate-at-corruption recovery at startup (the log is truncated to the last valid batch; the replica re-fetches from the leader).
- `high_watermark` (HW) = min log-end-offset across the ISR; consumers can only read `< HW` (or `< LSO`, last stable offset, for `read_committed` transactional reads).

## 3.2 Replication, ISR and leader epochs

- Leader appends; followers fetch with `(fetch_offset, last_fetched_epoch)`. A follower stays in the ISR while it has fetched to the leader's LEO within `replica_lag_ms` (default 30 s).
- **Leader epoch** is stored with each batch and in a checkpoint file; on leader change a follower truncates to the end offset of the largest epoch both agree on (prevents log divergence that high-watermark-only truncation allowed). `ERR_MQ_PARTITION_NOT_LEADER(leader_hint)` tells clients where to retry.
- `append` with `acks != Leader` and `|ISR| < min_insync_replicas` fails with `ERR_MQ_ISR_QUORUM_NOT_MET` (writes are *refused*, not silently degraded). `unclean_leader_election = true` trades durability for availability and is off by default.

## 3.3 Retention and compaction

- **Delete**: whole segments older than `retention_ms` / beyond `retention_bytes` are removed (never partial segments); the active segment is never deleted.
- **Compact**: the cleaner keeps the **latest record per key** in the dirty region; a record with an empty value is a *tombstone* kept for `delete_retention_ms`; compaction preserves offsets (gaps appear) and never touches records within `compaction_min_lag_ms` or at/after the HW.
- Reads of an offset below `earliest_offset` return `ERR_MQ_OFFSET_OUT_OF_RANGE(start_offset)`; an offset that falls in a compaction gap is served from the next surviving record (not an error).

## 3.4 Producers: partitioning, idempotence

```vetra
$struct: ProducerConfig {
    Acks acks;                             # default IsrQuorum
    bool idempotent;                       # default true: (producer_id, epoch, sequence) dedup at the leader
    u32 batch_bytes;                       # default 65536
    u32 linger_ms;                         # default 5
    string compression;                    # "none" | "lz4" | "zstd"
    u32 max_in_flight;                     # default 5 per partition (ordering preserved when idempotent)
    u32 retries;                           # default unbounded within delivery_timeout_ms
    u32 delivery_timeout_ms;               # default 120000
    Option[string] transactional_id;       # enables Section 3.5
}

$class: "StreamProducer" {
    $fn:"new"(string stream_name, ProducerConfig cfg) -> $handle[Result[StreamProducer, MqError]];        # ASYNC: obtains (producer_id, epoch) from the coordinator
    $fn:"send"(string key, $buf[u8] value, $dict<string, string> headers) -> $handle[Result[u64, MqError]]; # ASYNC: returns offset after the configured acks
    $fn:"partition_for"(&self, string key) -> u32;                                                        # COMPUTE: murmur2(key) & 0x7fffffff % partitions; keyless = sticky batch partitioner
    $fn:"flush"() -> $handle[Result[void, MqError]];                                                      # ASYNC
    $fn:"begin"() -> $handle[Result[void, MqError]];                                                      # ASYNC: requires transactional_id (else ERR_MQ_INVALID_CONFIG)
    $fn:"send_offsets_to_transaction"(string group_id, &EventStreamPartition source, u64 next_offset) -> $handle[Result[void, MqError]]; # ASYNC: consumed position joins the transaction
    $fn:"commit"() -> $handle[Result[void, MqError]];                                                     # ASYNC: two-phase marker write; records + offsets become visible atomically
    $fn:"abort"() -> $handle[Result[void, MqError]];                                                      # ASYNC
    $fn:"close"() -> $handle[Result[void, MqError]];                                                      # ASYNC
}
```

- Idempotence: the leader keeps the last 5 batches' `(base_sequence, last_sequence)` per `(producer_id, partition)`; a retried batch with a known sequence returns the original offset (deduplicated, no duplicate record); a sequence gap -> `ERR_MQ_OUT_OF_ORDER_SEQUENCE(expected)`; an older `producer_epoch` (zombie producer) -> `ERR_MQ_PRODUCER_FENCED`.
- Messages larger than `max_message_bytes` fail fast on the client with `ERR_MQ_MESSAGE_TOO_LARGE(size)`.

## 3.5 Transactions (consume-transform-produce)

`begin()` / `send()` to multiple partitions / `send_offsets_to_transaction(group, offsets)` / `commit()` or `abort()`; atomic across partitions via a transaction coordinator with a two-phase log (`PREPARE_COMMIT` then control markers `COMMIT`/`ABORT` written to each partition). Consumers with `isolation = read_committed` see only committed records (bounded by LSO). A transaction exceeding `transaction_timeout_ms` (default 60 s) is aborted by the coordinator; the producer's next call returns `ERR_MQ_TXN_ABORTED`. `transactional_id` fencing bumps the epoch, so a restarted instance fences its predecessor.

## 3.6 Consumer groups

- **Generation protocol**: every membership change increments the group `generation`; a member committing offsets with a stale generation gets `ERR_MQ_GROUP_GENERATION_STALE(current)`; calls during a rebalance get `ERR_MQ_REBALANCE_IN_PROGRESS`.
- **Assignors**: `range` (contiguous per topic), `round_robin`, and **`cooperative_sticky`** (default): incremental rebalance in two rounds — members keep owned partitions that are not moving, only revoked partitions pause (Section 5); minimises stop-the-world pauses compared to eager rebalancing.
- Liveness: `session_timeout_ms` (default 45 s) and `heartbeat_interval_ms` (default 3 s); `max_poll_interval_ms` (default 300 s) bounds processing time between polls (a stuck consumer is evicted).
- Offset reset policy when no committed offset exists or it is out of range: `earliest | latest | none` (`none` surfaces `ERR_MQ_OFFSET_OUT_OF_RANGE`).
- Static membership (`group.instance.id`) lets a restarting consumer rejoin within `session_timeout_ms` without triggering a rebalance.

---

# 4. DISTRIBUTED TASK SCHEDULER & AUTOSCALER ($lib::sys::mq::sched & scale)

```vetra
$enum: MisfirePolicy {
    FireOnce,        # run once for any number of missed fires (default)
    FireAll,         # catch up every missed fire (bounded by max_catchup)
    Skip             # drop missed fires
}

$struct: ScheduleJob {
    string job_id;
    string cron_expression;
    string target_topic;
    $buf[u8]: payload;
    bool is_active;
    string timezone;                       # IANA name, default "UTC"
    MisfirePolicy misfire;
    u32 max_catchup;                       # for FireAll, default 100
    Option[u32] jitter_ms;                 # uniform [0, jitter] added to each fire (thundering-herd control)
    Option[u64] start_after_ms;
    Option[u64] end_before_ms;
}

$class: "DistributedScheduler" {
    $fn:"schedule_job"(ScheduleJob job) -> $handle[Result[void, MqError]];                                # ASYNC: validated, persisted, replicated to the scheduler quorum
    $fn:"cancel_job"(string job_id) -> $handle[Result[void, MqError]];                                    # ASYNC
    $fn:"next_fire_times"(string cron_expression, string timezone, u64 from_ms, u32 count) -> Result[$list<u64>, MqError]; # COMPUTE: validation + dry run
    $fn:"schedule_delayed"(string topic, $buf[u8] payload, u64 delay_ms) -> $handle[Result[string, MqError]];  # ASYNC: hierarchical timing wheel, returns job id
    $fn:"list_jobs"() -> $handle[Result[$list<ScheduleJob>, MqError]];                                    # ASYNC
}

$struct: ScalePolicy {
    u32 min_workers;
    u32 max_workers;
    u32 target_lag_per_worker;
    u32 scale_up_cooldown_ms;              # default 30000
    u32 scale_down_cooldown_ms;            # default 300000
    f64 tolerance;                         # default 0.1: no change when |ratio-1| <= tolerance
    u32 max_step_up;                       # default: double
    u32 max_step_down;                     # default: 10% of current
}

$class: "WorkerAutoscaler" {
    $fn:"evaluate_scale"(u64 current_queue_lag, u32 current_workers, u32 target_lag_per_worker) -> u32; # Returns desired worker count   (COMPUTE)
    $fn:"evaluate_with_policy"(&mut self, ScalePolicy policy, u64 lag, u32 current_workers, u64 now_ms) -> u32; # COMPUTE: applies cooldown, tolerance, step limits, stabilisation window
}
```

## 4.1 Cron grammar and semantics

- Fields: standard 5-field (`min hour day-of-month month day-of-week`) plus optional leading **seconds** field (6-field); `*`, lists `a,b`, ranges `a-b`, steps `*/n` and `a-b/n`; names `JAN-DEC`, `SUN-SAT`; macros `@yearly @monthly @weekly @daily @hourly @every 15m`. Day-of-month and day-of-week both restricted -> **OR** semantics (Vixie cron), unless the Quartz-style `?` is used. Day-of-week `0` and `7` are Sunday. Extensions `L` (last day), `W` (nearest weekday) are provided as `L`/`15W` in day-of-month and `5#2` (second Friday) in day-of-week.
- Invalid expressions -> `ERR_MQ_INVALID_CRON_EXPR(text)` with the offending field named in the text.
- **Time zones / DST**: fires are computed in the job's zone; a local time that does not exist (spring-forward gap) fires at the first instant after the gap; an ambiguous local time (fall-back overlap) fires **once**, at its first occurrence.
- **Execution**: scheduler nodes elect a leader per shard through a lease (`lib::sys::cluster` consensus); only the leader fires; a fire publishes to `target_topic` with `x-fire-id = job_id + fire_time` so downstream consumers can deduplicate if a failover duplicates one fire (at-least-once; dedupe window 1 h).
- Delayed delivery uses a hierarchical timing wheel (`1 ms` tick, levels `256 x 64 x 64 x 64`: covers 1 ms .. ~18.6 hours before the overflow wheel), `O(1)` insert and expiry.

## 4.2 Autoscaling formula

`desired = ceil(current_workers * metric / target)` with `metric = lag / current_workers` and `target = target_lag_per_worker`, i.e. `ceil(lag / target_lag_per_worker)` (the Kubernetes HPA / KEDA ratio rule); clamped to `[min_workers, max_workers]`; no change inside the `tolerance` band; scale-up and scale-down obey separate cooldowns, and scale-down uses the **maximum** desired value over a stabilisation window (default 5 min) to avoid flapping. Partition-bound consumers cannot usefully exceed the partition count (`max_workers <= partitions` for stream consumers; the autoscaler caps it and reports `capped_by_partitions = true`).

---

# 5. FORMAL STATE MACHINE: EVENT STREAM PARTITION ($stmac)

The lifecycle of an event record traversing a partitioned stream is modeled by **`event_stream_partition_fsm`**.
- **Strict Invariant**: In all state machine models, **every individual state MUST strictly be defined as an individual `$struct`**.

```vetra
# Definition of individual state structs
$struct: $state_stream_partition_created {
    $id: 0;
    $name: "PARTITION_CREATED";
    $desc: "Stream partition log allocated on storage tier; ISR initialized";
}

$struct: $state_stream_record_appended {
    $id: 1;
    $name: "RECORD_APPENDED";
    $desc: "New record written to leader segment log; offset assigned";
}

$struct: $state_stream_isr_replicated {
    $id: 2;
    $name: "ISR_REPLICATED";
    $desc: "Record propagated to in-sync replica followers; high watermark advanced";
}

$struct: $state_stream_consumer_committed {
    $id: 3;
    $name: "CONSUMER_COMMITTED";
    $desc: "Consumer group read record and committed processed offset";
}

$struct: $state_stream_rebalance_paused {
    $id: 4;
    $name: "REBALANCE_PAUSED";
    $desc: "Consumer group rebalancing active; partition processing paused";
}

$struct: $state_stream_dlq_routed {
    $id: 5;
    $name: "DLQ_ROUTED";
    $desc: "Poison message exceeded max redelivery count; routed to dead-letter queue";
}

# State machine declaration
$stmac: ($name <- "event_stream_partition_fsm"; $model <- "event-streaming") {
    $current_state: &$state_stream_partition_created;

    $transition: ($from <- &$state_stream_partition_created, $to <- &$state_stream_record_appended, $guard <- (record_written == true)) {
        $current_state <- &$state_stream_record_appended;
    }

    $transition: ($from <- &$state_stream_record_appended, $to <- &$state_stream_isr_replicated, $guard <- (replicas_synced == true)) {
        $current_state <- &$state_stream_isr_replicated;
    }

    $transition: ($from <- &$state_stream_isr_replicated, $to <- &$state_stream_consumer_committed, $guard <- (offset_committed == true)) {
        $current_state <- &$state_stream_consumer_committed;
    }

    $transition: ($from <- &$state_stream_consumer_committed, $to <- &$state_stream_rebalance_paused, $guard <- (consumer_joined_or_left == true)) {
        $current_state <- &$state_stream_rebalance_paused;
    }

    $transition: ($from <- &$state_stream_rebalance_paused, $to <- &$state_stream_isr_replicated, $guard <- (rebalance_done == true)) {
        $current_state <- &$state_stream_isr_replicated;
    }

    $transition: ($from <- &$state_stream_isr_replicated, $to <- &$state_stream_dlq_routed, $guard <- (max_redeliveries_exceeded == true)) {
        $current_state <- &$state_stream_dlq_routed;
    }

    $transition: ($from <- &$state_stream_dlq_routed, $to <- &$state_stream_consumer_committed, $guard <- (dlq_publish_confirmed == true)) {
        $current_state <- &$state_stream_consumer_committed;
    }
}
```

- Round-2 fix: the original machine declared `$state_stream_dlq_routed` but had no edge into it (the poison-message path in Section 2.3 / 9 therefore could not be expressed). The two added edges model *poison record -> DLQ publish confirmed -> offset committed past the poison record*, so the partition keeps advancing.
- The machine models one **record's** path through the partition; per-partition replication state (leader/follower, ISR membership) is an internal controller of `EventStreamPartition` and is surfaced through `ERR_MQ_PARTITION_NOT_LEADER` / `ERR_MQ_ISR_QUORUM_NOT_MET`, not as FSM states.

---

# 6. MULTI-SCALE ROUTINE WORKER POOLS & PIPELINED CONSUMERS (`$tc` + `$pl`)

Connects `EventStreamPartition` and `WorkerAutoscaler` directly to elastic `$worker_pool` instances hosting `$routine`, `$micro_routine`, and `$nano_routine` stages over serial or parallel pipelines:

## 6.1 Elastic Partition Consumer Topology (`StreamRoutineTopology`)
- **`EventStreamPartition` -> `$nano_routine` Header Filter -> `$micro_routine` Deserializer -> `$worker_pool` Sink**.
- `WorkerAutoscaler` monitors `$tc` queue depth (`$high_watermark` / `$low_watermark`) and scales resident `$micro_routine` count from tens to hundreds of thousands dynamically across SMT hyperthreads without reallocating OS threads.

```vetra
$struct: StreamRoutineTopology {
    u32 partition_id;
    string worker_pool_ref;
    string pipeline_mode;     # "none" | "serial" | "parallel"
    u8 issue_width;
}

$fn:"launch_partition_pipeline"(EventStreamPartition part, WorkerAutoscaler scaler) -> StreamRoutineTopology {
    $ret StreamRoutineTopology(
        partition_id: part.partition_id,
        worker_pool_ref: "stream_consume_pool",
        pipeline_mode: "parallel",
        issue_width: 8
    );
}
```

- Ordering guarantee: parallel pipeline mode preserves **per-key** order by hashing the record key to a fixed lane (`lane = murmur2(key) % issue_width`); commit advances to the minimum fully-processed offset across lanes (a *low-water-mark commit*), so a crash replays at most the in-flight window and never skips a record.
- Backpressure: when the sink's `$tc` queue crosses `$high_watermark` the partition fetcher pauses fetching (`pause(partition)`), keeps heartbeating, and resumes at `$low_watermark`, so slow processing can never trigger `max_poll_interval_ms` eviction unless the sink is truly stuck.

---

# 7. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        MessageQueueClient,
        MessageStream,
        EventStreamPartition,
        StreamProducer,
        ConsumerGroupCoordinator,
        DistributedScheduler,
        WorkerAutoscaler
    };
    $struct: {
        MessageEnvelope,
        QueueConfig,
        PublishOptions,
        StreamRecord,
        StreamConfig,
        ProducerConfig,
        ScheduleJob,
        ScalePolicy,
        $state_stream_partition_created,
        $state_stream_record_appended,
        $state_stream_isr_replicated,
        $state_stream_consumer_committed,
        $state_stream_rebalance_paused,
        $state_stream_dlq_routed,
        StreamRoutineTopology
    };
    $enum: {
        ExchangeKind,
        QueueKind,
        DeliveryGuarantee,
        Acks,
        CleanupPolicy,
        MisfirePolicy
    };
    $stmac: {
        event_stream_partition_fsm
    };
    $fn: {
        launch_partition_pipeline,
        topic_matches
    }
}
```

---

# 8. PRACTICAL INGESTION & USAGE EXAMPLES

## 8.1 Partitioned Event Log Appending & Consuming
```vetra
at $env:$path::$installed <- "lib.sys.mq" get { "EventStreamPartition", "StreamRecord", "MqError" }

$async $fn:"produce_order_events"(string order_id, $buf[u8] order_data) -> Result[$void, MqError] {
    $var: EventStreamPartition orders_stream <- EventStreamPartition(stream_name: "orders", partition_id: 0, high_watermark: 0);

    $var: Result[u64, MqError] append_res <- await orders_stream.append(order_id, order_data);       # ASYNC: completes after the default acks
    $match (append_res) {
        Ok(offset) -> { $std::io::println("Appended order event at log offset: {offset}"); },
        Err(err)   -> { $std::io::println("Failed to append event: {mq_error_message(err)}"); }
    }
    $ret Ok($void);
}
```

## 8.2 Exactly-once consume-transform-produce loop (transactions + cooperative group)
```vetra
at $env:$path::$installed <- "lib.sys.mq" get {
    "StreamProducer", "ProducerConfig", "Acks", "ConsumerGroupCoordinator", "EventStreamPartition", "MqError"
}

$async $fn:"enrich_orders"(EventStreamPartition input, string out_stream) -> Result[$void, MqError] {
    $var: ConsumerGroupCoordinator grp <- ConsumerGroupCoordinator();
    grp.set_assignor("enricher", "cooperative_sticky");
    $var: $list<u32> parts <- await grp.join_group("enricher", "orders")?;

    $var: StreamProducer prod <- await StreamProducer.new(out_stream, ProducerConfig(
        acks: Acks.IsrQuorum, idempotent: true, batch_bytes: 65536, linger_ms: 5, compression: "zstd",
        max_in_flight: 5, retries: 2147483647, delivery_timeout_ms: 120000, transactional_id: Some("enricher-0")
    ))?;

    $var: u64 next <- (await input.committed_offset("enricher")?).unwrap_or(input.earliest_offset());
    while (true) {
        $var: $list<StreamRecord> batch <- await input.read_from_offset(next, 500)?;     # ASYNC
        if (batch.is_empty()) { await grp.heartbeat("enricher")?; continue; }
        await prod.begin()?;
        for (rec in batch) {
            await prod.send(rec.key, enrich(rec.value), {})?;
        }
        await prod.send_offsets_to_transaction("enricher", input, next + batch.len() as u64)?;
        await prod.commit()?;                                                             # records + offset commit become visible atomically
        next <- next + batch.len() as u64;
    }
    $ret Ok($void);
}
```

## 8.3 Dead-lettering and cron scheduling
```vetra
at $env:$path::$installed <- "lib.sys.mq" get {
    "MessageQueueClient", "QueueConfig", "QueueKind", "DeliveryGuarantee", "DistributedScheduler",
    "ScheduleJob", "MisfirePolicy", "MqError"
}

$async $fn:"setup_billing_pipeline"(string broker) -> Result[$void, MqError] {
    $var: MessageQueueClient mq <- await MessageQueueClient.connect(broker)?;
    await mq.declare_queue("billing.dlq", QueueConfig(kind: QueueKind.Quorum, durable: true, exclusive: false, auto_delete: false,
        max_length: None, max_length_bytes: None, overflow: "reject-publish", message_ttl_ms: None, queue_ttl_ms: None,
        dead_letter_exchange: None, dead_letter_routing_key: None, max_priority: None, max_redeliveries: 0,
        prefetch: 16, visibility_timeout_ms: 30000, guarantee: DeliveryGuarantee.AtLeastOnce))?;
    await mq.declare_queue("billing.invoices", QueueConfig(kind: QueueKind.Quorum, durable: true, exclusive: false, auto_delete: false,
        max_length: Some(1000000), max_length_bytes: None, overflow: "reject-publish-dlx", message_ttl_ms: Some(86400000), queue_ttl_ms: None,
        dead_letter_exchange: Some(""), dead_letter_routing_key: Some("billing.dlq"), max_priority: None, max_redeliveries: 5,
        prefetch: 64, visibility_timeout_ms: 60000, guarantee: DeliveryGuarantee.AtLeastOnce))?;

    $var: DistributedScheduler sched <- DistributedScheduler();
    await sched.schedule_job(ScheduleJob(
        job_id: "invoice-run", cron_expression: "0 2 1 * *", target_topic: "billing.invoices", payload: $buf[u8].new(0),
        is_active: true, timezone: "Europe/Berlin", misfire: MisfirePolicy.FireOnce, max_catchup: 1,
        jitter_ms: Some(30000), start_after_ms: None, end_before_ms: None
    ))?;                                                                                   # 02:00 local time on the 1st of each month
    $ret Ok($void);
}
```

---

# 9. TYPED ERROR MODEL & EDGE CASES (`$lib::sys::mq`)

> **Convention (`ERR-RANGE`)**: Every error `$enum` in this library carries a mandatory band annotation: `MqError` -> `@error_band("E10740..E10759")`. Variants are `ERR_<LIB>_*` and numbered sequentially from the band start; band grammar and the full registry are normative in [`error-handling-and-diagnostics.md`](../../conventions/error-handling-and-diagnostics.md) §8. The band is full (20 of 20).

```vetra
@error_band("E10740..E10759")
$enum: MqError : uint16 {
    ERR_MQ_BROKER_DISCONNECTED(string),     # 10740: connection lost / refused (legacy ErrBrokerDisconnected)
    ERR_MQ_TOPIC_NOT_FOUND(string),         # 10741: unknown exchange/queue/stream, or unroutable mandatory publish (legacy ErrTopicNotFound)
    ERR_MQ_PARTITION_NOT_LEADER(u32),       # 10742: carries leader hint; partition moved during rebalance (legacy ErrPartitionNotLeader)
    ERR_MQ_OFFSET_OUT_OF_RANGE(u64),        # 10743: requested offset compacted/deleted or > high_watermark; carries log start (legacy ErrOffsetOutOfRange)
    ERR_MQ_ISR_QUORUM_NOT_MET,              # 10744: in-sync replicas < min.insync.replicas (legacy ErrIsrQuorumNotMet)
    ERR_MQ_INVALID_CRON_EXPR(string),       # 10745: cron parse error (legacy ErrInvalidCronExpr)
    ERR_MQ_MAX_REDELIVERIES_DLQ(string),    # 10746: poison message dead-lettered; carries message_id (legacy ErrMaxRedeliveriesDlq)
    ERR_MQ_PRODUCER_FENCED,                 # 10747: producer epoch superseded (zombie / transactional-id takeover)
    ERR_MQ_OUT_OF_ORDER_SEQUENCE(u32),      # 10748: idempotent sequence gap; carries expected sequence
    ERR_MQ_REBALANCE_IN_PROGRESS,           # 10749: group is rebalancing; rejoin
    ERR_MQ_GROUP_GENERATION_STALE(u32),     # 10750: commit with an old generation; carries current
    ERR_MQ_MESSAGE_TOO_LARGE(u64),          # 10751: size > max_message_bytes
    ERR_MQ_QUEUE_FULL(string),              # 10752: overflow policy reject-publish
    ERR_MQ_TXN_ABORTED,                     # 10753: transaction aborted by coordinator/timeout
    ERR_MQ_NOT_AUTHORIZED(string),          # 10754: ACL/SASL failure (resource name)
    ERR_MQ_PUBLISH_NACKED(string),          # 10755: broker negative confirm (reason)
    ERR_MQ_NOT_SUPPORTED,                   # 10756: protocol feature unsupported by broker/dialect
    ERR_MQ_INVALID_CONFIG(string),          # 10757: bad QueueConfig/StreamConfig/ScalePolicy
    ERR_MQ_TIMEOUT,                         # 10758: request/delivery/session timeout
    ERR_MQ_CANCELLED                        # 10759: handle dropped
}

$fn:"mq_error_message"(MqError err) -> string;
$fn:"mq_error_is_retryable"(MqError err) -> bool;   # true: BROKER_DISCONNECTED, PARTITION_NOT_LEADER, ISR_QUORUM_NOT_MET, REBALANCE_IN_PROGRESS, TIMEOUT, QUEUE_FULL; false: FENCED, TOO_LARGE, NOT_AUTHORIZED, INVALID_*
```

**Edge cases**:
- `EventStreamPartition.read_from_offset` returns `ERR_MQ_OFFSET_OUT_OF_RANGE` if `start_offset` has already been deleted by log retention/compaction, allowing consumers to seek to earliest/latest.
- `MessageQueueClient.reject(id, true)` increments `redelivery_count` and routes to the dead-letter exchange once `redelivery_count > max_redeliveries`, transitioning `event_stream_partition_fsm` to `$state_stream_dlq_routed`.
- `ConsumerGroupCoordinator` pauses partition consumption (`$state_stream_rebalance_paused`) during group rebalance and resumes only after `commit_offset` / generation sync completes, preventing duplicate unacked delivery.
- **Retry hazard**: a *non-idempotent* producer retrying after `ERR_MQ_TIMEOUT` can duplicate; the default producer is idempotent, and `idempotent = false` requires `max_in_flight = 1` to preserve order (validated at construction -> `ERR_MQ_INVALID_CONFIG`).
- **Zombie consumer**: after `ERR_MQ_GROUP_GENERATION_STALE`, the consumer must discard in-flight processed-but-uncommitted work for revoked partitions (it may have been reprocessed by the new owner); idempotent sinks make this safe.
- **Clock skew**: record `timestamp` is `CreateTime` (producer clock) unless the stream is configured `LogAppendTime`; time-indexed reads and retention by time use the broker's `LogAppendTime` when skew exceeds `max_timestamp_skew_ms` (default 1 h).
- **Large fan-out**: a `Fanout` exchange with `B` bound queues copies the envelope by *reference* (payload shared, headers copy-on-write), so memory is `O(1)` in `B` per message plus `O(B)` per-queue index entries.
- Empty `key` records are legal in streams; with no key the sticky partitioner fills a batch on one partition then rotates (avoids tiny batches).

---

# 10. THREAD-SAFETY, OWNERSHIP, EXECUTION CLASS & COMPLEXITY SUMMARY

| Type | Send | Sync | Exec class | Ownership | Time Complexity |
| :--- | :-: | :-: | :-: | :--- | :--- |
| `MessageQueueClient` | yes | yes (pooled broker session) | ASYNC | Owns broker TCP/TLS connection | `O(1)` publish/ack |
| `MessageStream` | yes | no (single consumer of the stream) | ASYNC | Owns delivery window | `O(1)` next |
| `EventStreamPartition` | yes | yes (append-only segment lock) | ASYNC | Owns partition segment handle | `O(1)` sequential append; `O(log S)` offset seek |
| `StreamProducer` | yes | yes (per-partition batch queues) | ASYNC | Owns batches + producer id/epoch | `O(1)` amortised send |
| `ConsumerGroupCoordinator` | yes | yes | ASYNC | Owns group heartbeat & assignment | `O(P)` partition rebalance (`P` partitions) |
| `DistributedScheduler` | yes | yes | ASYNC / COMPUTE next-fire | Owns replicated job table + timing wheel | `O(1)` timer insert; `O(log J)` job lookup |
| `WorkerAutoscaler` | yes | yes (stateless) | COMPUTE | Stateless lag calculator (policy variant keeps cooldown state) | `O(1)` |

---

# 11. EQUIVALENT FEATURES IN OTHER LANGUAGES / SYSTEMS (MIGRATION TABLE)

| Capability | C / C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- |
| AMQP 0-9-1 / NATS / MQTT | `librabbitmq` / `nats.c` / `libmosquitto` | `aio-pika` / `nats-py` / `paho-mqtt` | `lapin` / `async-nats` / `rumqttc` | RabbitMQ Java / NATS Java / Paho | `MessageQueueClient` |
| Exchanges + topic wildcards | RabbitMQ semantics | `pika` | `lapin` | Spring AMQP | `ExchangeKind`, `topic_matches` |
| NATS JetStream (streams, durable/pull consumers, KV) | `nats.c` | `nats-py` js | `async-nats` jetstream | `jnats` | `EventStreamPartition` + `consume` (KV: not provided) |
| Partitioned Commit Log | `librdkafka` | `confluent-kafka` | `rdkafka` | Apache Kafka Client | `EventStreamPartition` |
| Idempotent/transactional producer | `librdkafka` | `confluent-kafka` | `rdkafka` | `KafkaProducer` | `StreamProducer` |
| Consumer groups (cooperative-sticky) | `librdkafka` | `confluent-kafka` | `rdkafka` | `KafkaConsumer` | `ConsumerGroupCoordinator` |
| Pulsar subscription types (shared/key_shared/failover) | `pulsar-client-cpp` | `pulsar-client` | `pulsar-rs` | `pulsar-client` | shared = competing `MessageStream` consumers; key_shared = `ConsistentHash` / partition key; failover = group leader |
| Redis Streams (`XADD`/`XREADGROUP`/`XACK`/`XCLAIM`) | `hiredis` | `redis-py` | `redis-rs` | `Jedis` | `append`/`consume`/`acknowledge`; XCLAIM = visibility timeout redelivery |
| SQS/SNS (visibility timeout, FIFO dedup, DLQ) | AWS SDK | `boto3` | `aws-sdk-sqs` | AWS SDK | `QueueConfig.visibility_timeout_ms`, `PublishOptions.dedup_id/group_id` |
| Cron scheduling | `croncpp` | `APScheduler` / `croniter` | `cron` / `tokio-cron-scheduler` | Quartz / Spring `@Scheduled` | `DistributedScheduler` |
| Lag-based Autoscaler | KEDA (ext) | custom | custom | KEDA | `WorkerAutoscaler` |
| ZeroMQ patterns (PUB/SUB, PUSH/PULL, REQ/REP) | `libzmq` | `pyzmq` | `zmq` | JeroMQ | `Fanout` (PUB/SUB), competing consumers (PUSH/PULL); brokerless sockets: use [`lib-sys-ipc-library.md`](lib-sys-ipc-library.md) |

Not provided: AMQP 1.0 link-level transfer settle modes, Kafka Streams/ksqlDB DSLs, Pulsar geo-replication & tiered offload (use the storage replication library), NATS KV/object-store buckets, MQTT-SN, JMS XA two-phase commit across brokers.

---

# 12. PERFORMANCE & PLATFORM NOTES

- **Zero-Copy Segment Append**: `EventStreamPartition` batches writes into page-aligned append buffers and uses `fdatasync` / `io_uring` group commit (`$vmem.$tier5_storage`), sustaining `> 1M` msgs/s per partition (64 B-1 KiB records, `acks = IsrQuorum`; `Durable` is bounded by device fsync rate: one fence per `linger_ms` group commit amortises it over the batch).
- **Zero-copy reads**: consumers read through `sendfile`/`io_uring` splice from the page cache (plain, non-TLS, uncompressed batches), bypassing user-space copies; compressed batches are decompressed on the consumer, not the broker (batch stays compressed end to end).
- **Pipeline Scaling**: `launch_partition_pipeline` scales `$micro_routine` consumers horizontally across SMT cores without OS thread churn.
- **Batching**: `batch_bytes = 64 KiB`, `linger_ms = 5` is the throughput/latency knee on 10 GbE; p99 produce latency ~ `linger_ms + RTT + fence`.
- **Index memory**: sparse indexes are mmapped in `$tier2`; 1 GiB segment at `index_interval_bytes = 4096` has `262144` index entries x 8 B = 2 MiB.
- **CRC**: batches use hardware CRC32-C (SSE4.2 / ARMv8 CRC); `zstd`/`lz4` compression runs on the producer's `$worker_pool`, never on the partition's append path.

---

# 13. TESTING & BENCHMARK GUIDANCE

- Mandatory test matrix: (1) `append` -> `read_from_offset` -> `commit_offset` round-trip, (2) `ERR_MQ_OFFSET_OUT_OF_RANGE` after retention truncation, (3) `reject(..., true)` DLQ routing after max redeliveries, (4) consumer group rebalance pause/resume (cooperative: only moved partitions pause), (5) idempotent retry produces exactly one record, (6) producer fencing after `transactional_id` takeover, (7) transaction abort invisible to `read_committed`, (8) log compaction keeps last value per key and honours tombstone retention, (9) leader failover truncates divergent suffix by epoch, (10) cron DST gap/overlap cases, (11) autoscaler hysteresis (no flapping with oscillating lag).
- Benchmark append throughput (MB/s and msgs/s) and end-to-end produce-to-consume p99 latency (ms).

```vetra
$test: "cron_spring_forward_gap_fires_after_gap" {
    $var: $list<u64> fires <- DistributedScheduler.next_fire_times("30 2 * * *", "Europe/Berlin", ts("2027-03-27T00:00:00Z"), 2).unwrap();
    # 2027-03-28 02:30 local does not exist (02:00 -> 03:00): fires at 03:00 local = 01:00Z
    assert_eq(fires[0], ts("2027-03-28T01:00:00Z"));
}

$test: "topic_wildcards_follow_dialects" {
    assert(topic_matches("orders.*.created", "orders.eu.created", "amqp"));
    assert(topic_matches("orders.#", "orders", "amqp"));
    assert(!topic_matches("sensors/+/temp", "sensors/a/b/temp", "mqtt"));
    assert(!topic_matches("#", "$SYS/broker/uptime", "mqtt"));
    assert(topic_matches("a.>", "a.b.c", "nats"));
    assert(!topic_matches("a.>", "a", "nats"));
}

$test: "autoscaler_respects_tolerance_and_cooldown" {
    $var: WorkerAutoscaler sc <- WorkerAutoscaler();
    $var: ScalePolicy p <- ScalePolicy(min_workers: 2, max_workers: 64, target_lag_per_worker: 1000,
        scale_up_cooldown_ms: 30000, scale_down_cooldown_ms: 300000, tolerance: 0.1, max_step_up: 64, max_step_down: 6);
    assert_eq(sc.evaluate_with_policy(p, 10500, 10, 0u64), 10u32);       # ratio 1.05 inside tolerance
    assert_eq(sc.evaluate_with_policy(p, 50000, 10, 1000u64), 50u32);    # scale up
    assert_eq(sc.evaluate_with_policy(p, 90000, 50, 5000u64), 50u32);    # still inside scale-up cooldown
}

$bench: "stream_append_batch_1kib"(iterations: 100, warmup: 10) {
    $var: EventStreamPartition part <- bench_partition(acks: Acks.IsrQuorum);
    $var: $list<StreamRecord> batch <- make_records(500, 1024);
    black_box(part.append_batch(batch, Acks.IsrQuorum).await_blocking_in_test());
}
```

---

# 14. ADDENDUM EXPORT DECLARATIONS ($export)

> **Convention (`GAP-EXPORT-002`)**: Additive `$export: { ... }` blocks per module are normatively permitted under [`imports-and-exports.md`](../../conventions/imports-and-exports.md); duplicate symbol exports trigger `ERR_MOD_501`.

```vetra
$export: {
    $enum: { MqError };
    $fn: { mq_error_message, mq_error_is_retryable }
}
```
