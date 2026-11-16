# sys_mq_streaming: interfaces

Facade `../sys_mq_streaming.vtra`, parts `errors`, `topic`, `cron`. Import `$import: $ns::sys_mq_streaming;` (compile with `--root ns=<vetra>/non_std/sys/src`). Status is `int64`: 0 success, else the MqError number (10740 .. 10759).

| Document spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Result[T, MqError]` | status `int64` plus out arguments | payload enums and generics |
| dialect strings | `uint64` constants `MQ_AMQP`, `MQ_MQTT`, `MQ_NATS` | enums |
| `CronSchedule` | `MqCron` bit masks | records with lists |

Functions: `mq_topic_match`, `mq_redelivery_action`, `mq_cron_parse`, `mq_cron_match`, `mq_autoscale`.

Part `rich`/`swim` (language level 9): generic Option and Result enums, traits and closures; importers compile at `--lang 9` (`$lang: 9;` in the unit).
