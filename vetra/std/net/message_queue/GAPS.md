# message_queue: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| publish, receive, ack, nack, lease expiry, delivery limit, depth counts | functions | built | `mq_*` |
| producer and consumer clients (Kafka, NATS, AMQP, SQS, ZeroMQ, Redis streams, jobs queues) | classes | stub | network transport |
| topics, partitions, consumer groups, offsets, rebalancing | functions | stub | layers over several queues |
| exchanges, routing keys, wildcards subjects, priorities, delayed delivery, transactions | functions | stub | |
| schema registry, serialization hooks | functions | stub | serialization module |

## Container adapters (part `container`)

| Topic | Status | Notes |
| :--- | :--- | :--- |
| adapters (message) | done | flat field lists over `value_container/record`; first children schema name and version |
| seal and encryption | done | through the value container envelope; tests flip every bit |
| adapters taking the offset based structs of this module directly | subset | the adapters take logical fields; callers pass slices of their buffers |
| streaming of bodies above the struct body limit (2^24 bits) | specified | refused with `ERR_VALUE_CONTAINER_LIMIT_EXCEEDED`; chunked bodies are for a later extension |
