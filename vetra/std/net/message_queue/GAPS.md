# message_queue: status (vars | functions | classes)

| Name (source) | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| publish, receive, ack, nack, lease expiry, delivery limit, depth counts | functions | built | `mq_*` |
| producer and consumer clients (Kafka, NATS, AMQP, SQS, ZeroMQ, Redis streams, jobs queues) | classes | stub | network transport |
| topics, partitions, consumer groups, offsets, rebalancing | functions | stub | layers over several queues |
| exchanges, routing keys, wildcards subjects, priorities, delayed delivery, transactions | functions | stub | |
| schema registry, serialization hooks | functions | stub | serialization module |
