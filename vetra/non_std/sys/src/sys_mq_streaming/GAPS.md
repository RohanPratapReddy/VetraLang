# sys_mq_streaming: status

Rigorous tests still to write: wildcard tables per dialect (mqtt `$` rules, nats `>` edge cases), cron corpus (names, ranges, steps, day field rules, invalid texts), autoscale clamps.

| Section | Status | Notes |
| :--- | :--- | :--- |
| 2 queues, exchanges, brokers | blocked | needs sockets, async, dictionaries; only topic matching and the redelivery decision are built |
| 2.3 ack, visibility, dead letter | subset | decision function only |
| 3 streaming, ISR, transactions, groups | blocked | not built |
| 4.1 cron | subset | five and six fields, lists, ranges, steps; names, time zones, next fire time blocked |
| 4.2 autoscale | done | integer formula |
| 4 timing wheel, scheduler leases | blocked | not built |
| 5 state machine, 6 pipelines | blocked | not built |

Added in `rich.vtra` (`$lang: 9`): next fire time `mq_cron_next` with a civil calendar, `MqHandler` trait and `mq_deliver`, closure autoscale hook `mq_scale_with`, typed results. Still blocked: brokers, streaming, timing wheel, cron names and time zones. Stubs removed: 3.
