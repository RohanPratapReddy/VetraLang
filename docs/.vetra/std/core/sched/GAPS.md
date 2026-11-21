# sched: status (vars | functions | classes)

| Name | Kind | Status | Note |
| :--- | :--- | :--- | :--- |
| `Event` | class | subset | `SchedEvent`, one `int64` argument instead of `argument` and `kwargs` |
| `scheduler` | class | subset | fixed buffer; int64 ticks (floats need the float rung); closures replace by function value plus argument |
| `.enterabs`, `.enter` | method | built | |
| `.cancel` | method | built | by sequence id |
| `.empty` | method | built | |
| `.run` | method | built | delay returned through out parameters |
| `.queue` | method | built | `sched_queue` |
| default clocks `time.monotonic`, `time.sleep` | vars | built | `sched_time_monotonic` (clock_gettime on CLOCK_MONOTONIC, nanoseconds), `sched_delay_sleep` (clock_nanosleep, resumed after a signal), `sched_init_default`; all times and delays of such a scheduler are nanoseconds; test `misc_modules/sched/real_clock` |
| `__all__` | var | out-of-scope | interpreter plumbing |

Rigorous tests later: random events, reentrancy, buffer-full.

## Container adapters (part `container`)

| Item | Status | Notes |
| :--- | :--- | :--- |
| adapters job_record, sched_event | done | round trip, truncation, hostile count, wrong schema, every bit flip refused through seal and encryption (test `sched_container`) |
| in memory model structs of the module | not touched | owner decision: the container is not the in memory representation |
| public key signature trailer, compression | not built | belongs to the container module |
