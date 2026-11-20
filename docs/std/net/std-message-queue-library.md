# MESSAGE QUEUE LIBRARY ($std::net::message_queue)

- **NOTE**: One function module for queue client semantics. Source libraries merged: Kafka clients (confluent-kafka, kafka-go, sarama, kafkajs, rdkafka), NATS (nats.go, nats.py, JetStream), RabbitMQ clients (pika, amqp, lapin), SQS style queues (boto3 `sqs`), Celery and RQ and Dramatiq broker use, ZeroMQ patterns, Redis lists and streams, bullmq, Java JMS. Wire protocols and network transport are `std-net-library.md`; this module is the delivery state machine all of them share.
- **NOTE**: Snake_case, no brand names in identifiers. Pure `COMPUTE` over caller buffers; the clock is an argument.

## 1. Purpose and internals
At least once delivery: a message is published, received (hidden for a visibility timeout, the lease), then acknowledged or negatively acknowledged; if the lease expires the broker redelivers; after a delivery limit the message goes to a dead letter queue. Reference mappings of the lease: SQS `VisibilityTimeout`, RabbitMQ unacked messages returned on channel close, NATS `AckWait` and `MaxDeliver`, Kafka offset commit (no per message lease; commit position instead), Celery `visibility_timeout`. Ordering: the oldest ready message first.

## 2. Mapping
| Source operation | Vetra |
| :--- | :--- |
| `send_message`, `basic_publish`, `producer.send`, `nc.publish`, `LPUSH` | `mq_publish(&q, payload, &id)` |
| `receive_message`, `basic_get`/consume, `consumer.poll`, JetStream `fetch`, `BRPOPLPUSH` | `mq_receive(&q, now, &id, out, &len)` |
| `delete_message`, `basic_ack`, `msg.ack()`, `commit` | `mq_ack(&q, id)` |
| `change_message_visibility(0)`, `basic_nack(requeue)`, `msg.nak()` | `mq_nack(&q, id)` |
| `MaxDeliveryCount`, `x-delivery-limit`, `MaxDeliver`, redrive policy, dead letter exchange | `max_attempts` in `mq_init`; dead letters counted by `mq_count(&q, MQ_DEAD)` |
| `ApproximateNumberOfMessages`, queue depth, consumer lag | `mq_count(&q, state)` with `MQ_READY`, `MQ_INFLIGHT`, `MQ_DEAD`, `MQ_DONE` |
| delivery count header, `redelivered` flag | `mq_attempts(&q, id)` |
| topics, partitions, consumer groups, offsets, rebalancing, exchanges and routing keys, subjects with wildcards, priorities, delayed delivery, ordering keys, transactions, exactly once producers, connection and channel management, schema registry, streams with replay | stubs (GAPS.md): routing and partitioning layers over several queues |
## 3. Error band
`ERR_MQ_FULL` 1, `ERR_MQ_EMPTY` 2, `ERR_MQ_NOT_FOUND` 3.
## 4. Design in Vetra code format
```vetra
$fn:"mq_receive"(&MessageQueue q, int64 now, &uint64 id, &[uint8] out, &uint64 len) -> int64;
$class: "Consumer" { $method: "poll"(Duration timeout) -> Result[Delivery, MqError]; $method: "commit"(&Delivery d) -> Result[void, MqError]; }   # later, over a network transport
```
## 5. Edge cases and notes
A message whose lease expired is delivered again with `attempts + 1`; acking a message that is no longer in flight fails (the late ack of a redelivered message). Ids are positions and are never reused. Idempotent consumers are required: redelivery is by design. Payloads are copied; buffers bound memory.
## 6. Test plan
`tests/stdlib/misc_modules/message_queue_basic`: order, lease expiry, ack, nack, dead letters, full queue, bad ack. Later: randomized publish/receive/ack interleavings against a model, 10000 messages.

## Container adapters

The unified value container (`docs/conventions/unified-value-container-format.md`) is the common format for sending and storing the messages of this module. Part `container` adds adapters; the public API above is unchanged. Each record is one sequential struct: schema name (text), version (uint 1), then the fields. Decoding verifies the whole value with the limits of the receiver first; wrong schema, wrong field kind, truncation and trailing children are refused. Sealing and encryption use the envelope of the container (`seal_value`, `open_value`, `encrypt_value`, `decrypt_value` in `std/crypto/secure_transport`).

| Functions | Schema | Fields in order |
| :--- | :--- | :--- |
| `message_queue_container_message_encode` / `_decode` | `message_queue_message` version 1 | state (uint), attempts (uint), visible_at (int), payload (bytes) |
