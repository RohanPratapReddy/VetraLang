# sched: interfaces

Facade `vpi.vtra`; import `$import: $sc::sched;`. Level 1, no allocation. Times are int64 ticks; the clock functions are function values; an event carries one int64 argument.

* Statuses: 0 ok, 1 `ERR_SCHED_FULL`, 2 `ERR_SCHED_NOT_FOUND`, 3 `ERR_SCHED_ACTION` (value in `Scheduler.action_status`).
* `scheduler`: `sched_init`, `sched_enterabs`, `sched_enter`, `sched_cancel`, `sched_empty`, `sched_len`, `sched_queue`, `sched_run`.
