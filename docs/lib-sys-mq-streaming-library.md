# UNIVERSAL MESSAGE QUEUES & EVENT STREAMING LIBRARY ($lib::sys::mq)

- **NOTE**: This specification defines the complete Universal Message Queues & Event Streaming Library (`$lib::sys::mq`, aliased as `$lib::sys::stream`). It provides AMQP / MQTT / NATS message queueing, Kafka-style partitioned replayable commit logs, consumer group coordination, distributed cron scheduling, and horizontal worker autoscaling.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

- **PACKAGE SCOPE**: Non-standard ecosystem library (`$lib::sys::mq`, package `"lib.sys.mq"`), installed via `registrar.pkg.yml` and ingested under **`$installed`** scope (`at $env:$path::$installed <- "lib.sys.mq" get ...`), separate from the compiler-embedded `$default` (`$std::*`) standard libraries.
---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$lib::sys::mq` manages asynchronous message delivery, replayable event logs, and worker concurrency:

| Sub-Namespace | Core Responsibilities | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$lib::sys::mq::queue`** | AMQP / MQTT / NATS queues, dead-letter exchanges, publish-subscribe brokers | `$vmem.$tier2_dram` |
| **`$lib::sys::mq::stream`**| Partitioned append-only event logs, In-Sync Replicas (ISR), consumer groups | `$vmem.$tier5_storage` / `$vmem.$tier2_dram` |
| **`$lib::sys::mq::sched`** | Distributed task scheduler, cron expressions, delayed wheel timers | `$vmem.$tier2_dram` |
| **`$lib::sys::mq::scale`** | Metrics-driven autoscaler adjusting worker pool capacity based on queue lag | `$vmem.$tier0_cache` |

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

$class: "MessageQueueClient" {
    $fn:"connect"(string broker_uri) -> Result<MessageQueueClient, string>;
    $fn:"publish"(string topic, MessageEnvelope message) -> Result<void, string>;
    $fn:"subscribe"(string topic_pattern, fn(MessageEnvelope) -> bool callback) -> Result<void, string>;
    $fn:"acknowledge"(string message_id) -> void;
    $fn:"reject"(string message_id, bool requeue_to_dlq) -> void;
}
```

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

$class: "EventStreamPartition" {
    $field: string stream_name;
    $field: u32 partition_id;
    $field: u64 high_watermark;

    $fn:"append"(string key, $buf[u8] value) -> Result<u64, string>;
    $fn:"read_from_offset"(u64 start_offset, u32 max_records) -> $list<StreamRecord>;
    $fn:"commit_offset"(string consumer_group, u64 offset) -> Result<void, string>;
}

$class: "ConsumerGroupCoordinator" {
    $fn:"join_group"(string group_id, string stream_name) -> $list<u32>; # Assigned partitions
    $fn:"heartbeat"(string group_id) -> bool;
    $fn:"leave_group"(string group_id) -> void;
}
```

---

# 4. DISTRIBUTED TASK SCHEDULER & AUTOSCALER ($lib::sys::mq::sched & scale)

```vetra
$struct: ScheduleJob {
    string job_id;
    string cron_expression;
    string target_topic;
    $buf[u8]: payload;
    bool is_active;
}

$class: "DistributedScheduler" {
    $fn:"schedule_job"(ScheduleJob job) -> Result<void, string>;
    $fn:"cancel_job"(string job_id) -> Result<void, string>;
}

$class: "WorkerAutoscaler" {
    $fn:"evaluate_scale"(u64 current_queue_lag, u32 current_workers, u32 target_lag_per_worker) -> u32; # Returns desired worker count
}
```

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
}
```

---

# 6. MULTI-SCALE ROUTINE WORKER POOLS & PIPELINED CONSUMERS (`$tc` + `$pl`)

Connects `EventStreamPartition` and `WorkerAutoscaler` directly to elastic `$worker_pool` instances hosting `$routine`, `$micro_routine`, and `$nano_routine` stages over serial or parallel pipelines:

## 1. Elastic Partition Consumer Topology (`StreamRoutineTopology`)
- **`EventStreamPartition` -> `$nano_routine` Header Filter -> `$micro_routine` Deserializer -> `$worker_pool` Sink**.
- `WorkerAutoscaler` monitors `$tc` queue depth (`$high_watermark` / `$low_watermark`) and scales resident `$micro_routine` count from tens to hundreds of thousands dynamically across SMT hyperthreads without reallocating OS threads.

```vetra
$struct: StreamRoutineTopology {
    $partition_id: uint32;
    $worker_pool_ref: string;
    $pipeline_mode: string;   # "none" | "serial" | "parallel"
    $issue_width: uint8;
}

$fn:"launch_partition_pipeline"(EventStreamPartition part, WorkerAutoscaler scaler) -> StreamRoutineTopology {
    ret StreamRoutineTopology {
        $partition_id: part.partition_id;
        $worker_pool_ref: "stream_consume_pool";
        $pipeline_mode: "parallel";
        $issue_width: 8;
    };
}
```


---

# 7. EXPORT DECLARATIONS ($export)

Public APIs conforming to the 22-category taxonomy:

```vetra
$export: {
    $obj: {
        MessageQueueClient,
        EventStreamPartition,
        ConsumerGroupCoordinator,
        DistributedScheduler,
        WorkerAutoscaler
    };
    $struct: {
        MessageEnvelope,
        StreamRecord,
        ScheduleJob,
        $state_stream_partition_created,
        $state_stream_record_appended,
        $state_stream_isr_replicated,
        $state_stream_consumer_committed,
        $state_stream_rebalance_paused,
        $state_stream_dlq_routed,
        StreamRoutineTopology
    };
    $stmac: {
        event_stream_partition_fsm
    };
    $fn: {
        launch_partition_pipeline
    }
}
```

---

# 8. PRACTICAL INGESTION & USAGE EXAMPLES

## 1. Partitioned Event Log Appending & Consuming
```vetra
at $env:$path::$installed <- "lib.sys.mq" get { "EventStreamPartition", "StreamRecord" }

$fn:"produce_order_events"(string order_id, $buf[u8] order_data) -> void {
    $var: EventStreamPartition orders_stream <- EventStreamPartition(stream_name: "orders", partition_id: 0, high_watermark: 0);

    $var: Result<u64, string> append_res <- orders_stream.append(order_id, order_data);
    $match (append_res) {
        Ok(offset) -> $std::io::println("Appended order event at log offset: {offset}"),
        Err(err)    -> $std::io::println("Failed to append event: {err}")
    }
}
```
