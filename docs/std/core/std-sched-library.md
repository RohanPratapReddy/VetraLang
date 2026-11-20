# SCHED LIBRARY ($std::sched)

- **NOTE**: Covers Python `sched` (public constants, functions, classes only): `scheduler` and the `Event` record. Pure `COMPUTE` plus the two injected clock functions (`SYNC-GATE` only through them).
- **NOTE**: Snake_case, no dunder names. Reference: CPython `Lib/sched.py` (a heap of `Event(time, priority, sequence, action, argument, kwargs)` ordered by that key, a lock around the queue, `run` loop).

## 1. Purpose, layering, internals

A generic event scheduler. Depends on `std-time-library.md` only for the default clocks (`time_now_monotonic`, `time_sleep`); the built module takes both as function values so tests use a scripted clock. How the reference works: `enterabs` pushes an `Event` with a fresh increasing `sequence`, so ties on time and priority run in insertion order; `cancel` removes the event (ValueError when absent) and re-heapifies; `run` peeks the earliest event, if its time is in the future it either returns the remaining delay (`blocking=False`) or calls `delayfunc(delay)`, otherwise pops it, calls `action(*argument, **kwargs)` and then `delayfunc(0)` to let other threads run. The lock is released while an action runs, so actions may schedule more events.

## 2. Python-to-Vetra mapping

### 2.1 Variables and classes
| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `Event` (namedtuple `time, priority, sequence, action, argument, kwargs`) | `SchedEvent { time, priority, sequence, action, arg }` | `argument` and `kwargs` collapse into one `int64 arg` (closures with captured state arrive with the closure rung) |
| `__all__ = ["scheduler"]` | export list | |
| `DEFAULT_...` | none | the module has no public constant |

### 2.2 Class scheduler
| Python | Vetra (built) | Notes |
| :--- | :--- | :--- |
| `scheduler(timefunc, delayfunc)` | `sched_init(&Scheduler, events buffer, timefunc, delayfunc)` | function values `$fn() -> int64`, `$fn(int64) -> int64`; times are int64 ticks (float time arrives with floats) |
| `enterabs(time, priority, action, argument, kwargs)` | `sched_enterabs(&s, time, priority, action, arg, &id)` | `id` is the event sequence number (the handle); `ERR_SCHED_FULL` when the buffer is full |
| `enter(delay, priority, action, argument, kwargs)` | `sched_enter(&s, delay, priority, action, arg, &id)` | `timefunc() + delay` |
| `cancel(event)` | `sched_cancel(&s, id) -> int64` | `ERR_SCHED_NOT_FOUND` (Python `ValueError`) |
| `empty()` | `sched_empty(&s) -> bool` | |
| `run(blocking=True)` | `sched_run(&s, blocking, &delay, &has_delay) -> int64` | `has_delay` true plus `delay` replaces the returned delay of `blocking=False`; an action returning non zero stops the run with `ERR_SCHED_ACTION` and `s.action_status` (Python: the exception propagates, rest stays queued) |
| `queue` (property, sorted list of events) | `sched_queue(&s, out) -> count` | copy in run order |
| (extra) `len(queue)` | `sched_len(&s)` | |
| `_lock`, `_queue`, `_sequence_generator`, `_time_func`, `_delay_func`, `_threading` | internal | the queue is the buffer; thread safety: wrap calls in the sync library mutex |

## 3. Error band
Band `SchedError`: `ERR_SCHED_FULL` 1, `ERR_SCHED_NOT_FOUND` 2, `ERR_SCHED_ACTION` 3 (numbers assigned by the registry tool).

## 4. Reverse engineered design in Vetra code format
```vetra
$class: "Scheduler" {
    $fn:"new"($fn() -> Instant timefunc, $fn(Duration) -> void delayfunc) -> Scheduler;
    $method: "enterabs"(Instant time, int64 priority, Closure[() -> void] action) -> EventHandle;
    $method: "enter"(Duration delay, int64 priority, Closure[() -> void] action) -> EventHandle;
    $method: "cancel"(EventHandle e) -> Result[void, SchedError];
    $method: "empty"() -> bool;
    $method: "run"(bool blocking) -> Result[Option[Duration], SchedError];
    $method: "queue"() -> $list[Event];
}
```
The built level keeps the same shape over a fixed buffer, `int64` ticks and an `int64` argument; selection of the minimum is a scan (the reference heap is a speed detail; order is identical: time, priority, sequence).

## 5. Edge cases, platform and security notes
Events with equal time and priority run in insertion order. An event whose time is in the past runs immediately. A cancelled event is removed at once. Actions run with the queue consistent, so they can call `sched_enter`. `delayfunc` precision is the injected clock's; no platform dependence. A bounded buffer prevents unbounded growth from untrusted schedulers.

## 6. Test plan
Known answers from CPython with a scripted clock (`tests/stdlib/misc_modules/sched_basic`): queue order, cancel, not-due delay, partial and blocking run, action failure. Later: 1000 random events versus a sorted reference, reentrant scheduling from actions, buffer-full.

## Container adapters

Records of this module that cross a process, node or storage boundary are encoded as unified value container values (`docs/conventions/unified-value-container-format.md`, section 15): one sequential struct per record, never an in memory dump. Part `container` of the module; statuses are the `ERR_VALUE_CONTAINER_*` band; seal and encrypt with the crypto facing `seal_value` and `encrypt_value` of `std/crypto/secure_transport` before transfer.

| Functions | Record | Layout |
| :--- | :--- | :--- |
| `sched_container_job_record_encode` / `_decode` | record `job_record` | schema text `job_record`, version 1, then the fields in parameter order |
| `sched_container_sched_event_encode` / `_decode` | record `sched_event` | schema text `sched_event`, version 1, then the fields in parameter order |
