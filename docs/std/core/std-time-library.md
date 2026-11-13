# HIGH-RESOLUTION TIMING & HARDWARE CYCLE CLOCK STANDARD LIBRARY SPECIFICATION ($std::time)

- **NOTE**: This specification defines hardware cycle timing (`RDTSC`), nanosecond-resolution monotonic clocks, duration math, and wall-clock timestamps for `$std::time`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::time` interfaces directly with CPU hardware timestamp counters for sub-nanosecond precision timing:

| Sub-Namespace | Description | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::time::cycle`** | Direct hardware cycle counters (`RDTSC`, `RDTSCP`, ARM `CNTVCT_EL0`) | CPU Registers |
| **`$std::time::instant`** | Monotonic, non-decreasing nanosecond clock points (`Instant`) | Registers / L1 Cache |
| **`$std::time::duration`** | High-precision time intervals, arithmetic, and unit conversions | Registers |
| **`$std::time::datetime`** | Human-readable wall-clock calendar timestamps, ISO 8601 formatting | `$vmem.$tier2_dram` |

- **Hardware Timer Interrupt Bridge**: Hardware timestamp counters (`RDTSC`, `CNTVCT_EL0`) pair directly with `LocalApic::start_tsc_deadline_timer`, `RiscvClint::set_timer_cmp`, and programmable `TimerInterrupt` (`oneshot` / `periodic`) in [`$std::interrupts`](../systems/std-interrupts-library.md).

---

# 2. HARDWARE CYCLE CLOCK & CALIBRATION ($std::time::cycle)

```vetra
# Reads CPU timestamp counter directly via hardware register instruction
$fn:"read_tsc"() -> u64;

# Calibrates TSC ticks per nanosecond against invariant system timer
$fn:"calibrate_tsc_frequency"() -> f64;

$struct: CpuCycles {
    u64 count;

    $fn:"to_nanoseconds"(f64 tsc_freq_ghz) -> u64 {
        $ret (count as f64 / tsc_freq_ghz) as u64;
    }
}
```

---

# 3. MONOTONIC CLOCK & DURATION MATH ($std::time::instant & $std::time::duration)

```vetra
$struct: Duration {
    u64 secs;
    u32 nanos;

    $fn:"from_nanos"(u64 nanos) -> Duration;
    $fn:"from_millis"(u64 millis) -> Duration;
    $fn:"as_nanos"() -> u64;
    $fn:"as_micros"() -> u64;
    $fn:"as_millis"() -> u64;
}

$struct: Instant {
    u64 raw_nanos;

    $fn:"now"() -> Instant;
    $fn:"elapsed"() -> Duration;
    $fn:"duration_since"(&Instant earlier) -> Duration;
}

$fn:"sleep"(Duration duration) -> void;
$fn:"spin_wait_ns"(u64 nanoseconds) -> void;
```

---

# 4. STATE MACHINE LIFECYCLE MODEL ($stmac)

The lifecycle of high-precision timer schedulers is governed by `highres_timer_fsm`:
- **Strict Invariant**: Every individual state MUST strictly be defined as an individual `$struct`.

```vetra
# Definition of individual state structs
$struct: $state_timer_created {
    $id: 0;
    $name: "TIMER_CREATED";
}

$struct: $state_timer_calibrated {
    $id: 1;
    $name: "TIMER_CALIBRATED";
}

$struct: $state_timer_running {
    $id: 2;
    $name: "TIMER_RUNNING";
}

$struct: $state_timer_expired {
    $id: 3;
    $name: "TIMER_EXPIRED";
}

$struct: $state_timer_cancelled {
    $id: 4;
    $name: "TIMER_CANCELLED";
}

$struct: $state_timer_ntp_disciplined {
    $id: 5;
    $name: "TIMER_PTP_NTP_DISCIPLINED";
}

# State machine declaration
$stmac: ($name <- "highres_timer_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_timer_created;

    $transition: ($from <- &$state_timer_created, $to <- &$state_timer_calibrated, $guard <- (freq_calibrated == true)) {
        $current_state <- &$state_timer_calibrated;
    }

    $transition: ($from <- &$state_timer_calibrated, $to <- &$state_timer_running, $guard <- (timer_armed == true)) {
        $current_state <- &$state_timer_running;
    }

    $transition: ($from <- &$state_timer_running, $to <- &$state_timer_expired, $guard <- (target_cycle_reached == true)) {
        $current_state <- &$state_timer_expired;
    }

    $transition: ($from <- &$state_timer_running, $to <- &$state_timer_cancelled, $guard <- (disarm_invoked == true)) {
        $current_state <- &$state_timer_cancelled;
    }

    $transition: ($from <- &$state_timer_calibrated, $to <- &$state_timer_ntp_disciplined, $guard <- (ptp_sync_locked == true)) {
        $current_state <- &$state_timer_ntp_disciplined;
    }
}
```

---

# 5. CALENDAR DATETIME, ISO 8601 & PTP CLOCK DISCIPLINE (`$std::time::datetime`)

Implements the `$std::time::datetime` sub-namespace promised in Section 1 for human-readable wall-clock calendar timestamps, ISO 8601 / RFC 3339 formatting, timezone offsets, and IEEE 1588 PTP hardware clock drift discipline:

```vetra
$struct: TimeZoneOffset {
    $field: i16 offset_minutes;
    $field: string tz_abbrev;
}

$struct: DateTimeUtc {
    $field: i32 year;
    $field: u8  month;
    $field: u8  day;
    $field: u8  hour;
    $field: u8  minute;
    $field: u8  second;
    $field: u32 nanosecond;

    $fn:"now_utc"() -> DateTimeUtc;
    $fn:"from_unix_nanos"(i64 epoch_ns) -> DateTimeUtc;
    $fn:"to_iso8601"() -> string;
    $fn:"parse_iso8601"(string iso_str) -> Result[DateTimeUtc, string];
    $fn:"with_offset"(TimeZoneOffset tz) -> DateTimeUtc;
}

$class: "HierarchicalTimerWheel" {
    $field: u64 current_tick_ns;
    $field: u32 wheel_levels;
    $fn:"new"(u64 tick_resolution_ns) -> HierarchicalTimerWheel;
    $fn:"schedule_after"(Duration delay, u64 task_token) -> u64;
    $fn:"advance_to"(Instant now_inst) -> $list<u64>;
}

$pl: ($name <- "tsc_timer_wheel_pipeline"; $pipelining <- "serial"; $parallelism <- "SISE") {
    $stage: "rdtscp_sample"   { $nano_routine: "latch_tsc_counter"() -> void {} }
    $stage: "wheel_cascade"   { $micro_routine: "expire_timer_buckets"() -> void {} }
}
```

---

# 6. EXPORT DECLARATIONS ($export) & WORKED EXAMPLE

```vetra
$export: {
    $obj: { HierarchicalTimerWheel },
    $fn: { read_tsc, calibrate_tsc_frequency, sleep, spin_wait_ns },
    $struct: { CpuCycles, Duration, Instant, TimeZoneOffset, DateTimeUtc, $state_timer_created, $state_timer_calibrated, $state_timer_running, $state_timer_expired, $state_timer_cancelled, $state_timer_ntp_disciplined },
    $stmac: { highres_timer_fsm },
    $pl: { tsc_timer_wheel_pipeline }
}
```

```vetra
at $env:$path::$default <- "std.time" get { "Instant", "DateTimeUtc", "spin_wait_ns" }

$fn:"benchmark_nanosecond_jitter"() -> void {
    $var: Instant t0 <- Instant.now();
    spin_wait_ns(250);
    $var: Duration elapsed <- t0.elapsed();
    $var: DateTimeUtc ts <- DateTimeUtc.now_utc();
    $std::io::println("[{ts.to_iso8601()}] Spin wait elapsed: {elapsed.nanoseconds} ns");
}
```

---

# 7. EXTENDED API REFERENCE (`$std::time`)

This section completes the API surface of `$std::time` with every type, signature, parameter, return value, error, complexity bound, thread-safety guarantee and memory-ownership rule. All declarations follow the `$xxx` standard; no `__xxx__` dunders appear anywhere in user-visible API.

## 1. Clock Sources (`$std::time::clock`)

| Clock | Monotonic | Adjustable by NTP/PTP | Survives suspend | Typical resolution | Analogue |
| :--- | :-: | :-: | :-: | :-: | :--- |
| **`SteadyClock`** | Yes | No (slew-free view) | Platform-dependent (see §7.8) | 1 ns (TSC) / 41 ns (`CNTVCT_EL0` @ 24 MHz) | C++ `std::chrono::steady_clock`, Rust `std::time::Instant`, Python `time.monotonic_ns`, Java `System.nanoTime` |
| **`SystemClock`** | No | Yes | Yes | 1 ns nominal | C++ `system_clock`, Rust `SystemTime`, Python `time.time_ns`, Java `Instant.now()` |
| **`HighResClock`** | Yes | No | No | 1 cycle | C++ `high_resolution_clock`, Python `time.perf_counter_ns` |
| **`ProcessCpuClock`** | Yes | No | n/a | 1 ns | C `clock()`, Python `time.process_time_ns`, Rust (no std equivalent) |
| **`ThreadCpuClock`** | Yes | No | n/a | 1 ns | C `CLOCK_THREAD_CPUTIME_ID`, Python `time.thread_time_ns` |

```vetra
$trait: $Clock {
    $fn:"now_ns"() -> u64;                 # raw nanoseconds since the clock's epoch; O(1), wait-free
    $fn:"resolution_ns"() -> u64;          # smallest observable tick; O(1)
    $fn:"is_monotonic"() -> bool;          # compile-time constant per implementation
}

$struct: SteadyClock      { $fn:"now_ns"() -> u64; $fn:"resolution_ns"() -> u64; $fn:"is_monotonic"() -> bool; }
$struct: SystemClock      { $fn:"now_ns"() -> u64; $fn:"resolution_ns"() -> u64; $fn:"is_monotonic"() -> bool; }
$struct: ProcessCpuClock  { $fn:"now_ns"() -> u64; $fn:"resolution_ns"() -> u64; $fn:"is_monotonic"() -> bool; }
$struct: ThreadCpuClock   { $fn:"now_ns"() -> u64; $fn:"resolution_ns"() -> u64; $fn:"is_monotonic"() -> bool; }
```

## 2. `Duration` Full Signature Table

| Signature | Returns | Errors | Complexity |
| :--- | :--- | :--- | :-: |
| `Duration.zero()` / `Duration.max()` | `Duration` | none | O(1) |
| `Duration.from_secs(u64)` / `from_micros(u64)` / `from_nanos(u64)` / `from_millis(u64)` | `Duration` | none (secs saturate at `u64::MAX`) | O(1) |
| `Duration.from_secs_f64(f64)` | `Result[Duration, TimeError]` | `ERR_TIME_003` (negative, NaN, or overflow) | O(1) |
| `as_secs()` / `subsec_nanos()` / `subsec_micros()` / `subsec_millis()` | `u64` / `u32` | none | O(1) |
| `as_secs_f64()` / `as_secs_f32()` | `f64` / `f32` | none (rounding to nearest-even) | O(1) |
| `checked_add(Duration)` / `checked_sub(Duration)` | `Option[Duration]` | `None` on overflow/underflow | O(1) |
| `saturating_add(Duration)` / `saturating_sub(Duration)` | `Duration` | none | O(1) |
| `mul_u32(u32)` / `div_u32(u32)` | `Result[Duration, TimeError]` | `ERR_TIME_004` (overflow / divide by zero) | O(1) |
| `is_zero()` | `bool` | none | O(1) |
| `abs_diff(Duration)` | `Duration` | none | O(1) |

- **Invariant**: `nanos < 1_000_000_000` always; every constructor normalises carry from nanoseconds into seconds.
- **Ordering**: `Duration` is totally ordered (`$cmp`), hashable and `Copy` (16 bytes, register-passed).
- The existing `as_nanos()` returns `u64` and therefore saturates at roughly 584 years; use `as_nanos_u128()` for lossless conversion.

```vetra
$struct: TimeError {
    $field: u32 code;
    $field: string error_id;
    $field: string message;
}
```

## 3. `Instant` Full Signature Table

| Signature | Returns | Errors | Notes |
| :--- | :--- | :--- | :--- |
| `Instant.now()` | `Instant` | none | Backed by `SteadyClock`; never decreases across threads (global fence-ordered `RDTSCP`) |
| `elapsed()` | `Duration` | none | `now() - self`, saturating at zero |
| `duration_since(&Instant)` | `Duration` | none | Saturates to zero if `earlier` is later (Rust ≥ 1.60 semantics) |
| `checked_duration_since(&Instant)` | `Option[Duration]` | `None` if `earlier` is later | |
| `checked_add(Duration)` / `checked_sub(Duration)` | `Option[Instant]` | `None` on overflow | |
| `saturating_duration_since(&Instant)` | `Duration` | none | |

## 4. Sleeping, Deadlines & Timeouts

```vetra
$fn:"sleep_until"(Instant deadline) -> void;                  # absolute-deadline sleep; immune to cumulative drift
$fn:"sleep_precise"(Duration d) -> void;                      # sleep to ~50 us, then spin the remainder
$fn:"yield_now"() -> void;                                    # relinquish the scheduler quantum

$struct: Deadline {
    $field: Instant at;
    $fn:"after"(Duration d) -> Deadline;
    $fn:"expired"() -> bool;
    $fn:"remaining"() -> Duration;                            # zero once expired
}
```

- **Rule**: loops that wake periodically MUST use `sleep_until(next += period)` rather than `sleep(period)` to avoid drift accumulation (analogue: Go `time.Ticker`, Java `ScheduledExecutorService.scheduleAtFixedRate`).
- `sleep(Duration)` may wake early only when the executing thread receives a cancellation `$interrupt`; it never wakes early spuriously.

## 5. Calendar, Formatting & Parsing

| API | Description | Analogue |
| :--- | :--- | :--- |
| `DateTimeUtc.to_rfc3339()` | `2026-11-12T19:42:26.000000000Z` | Rust `chrono::DateTime::to_rfc3339`, Java `Instant.toString` |
| `DateTimeUtc.format(string pattern)` | strftime-style pattern (`%Y %m %d %H %M %S %f %z`) → `Result[string, TimeError]` (`ERR_TIME_005` on unknown specifier) | C `strftime`, Python `datetime.strftime` |
| `DateTimeUtc.parse(string text, string pattern)` | `Result[DateTimeUtc, TimeError]` (`ERR_TIME_006` on mismatch) | Python `strptime` |
| `DateTimeUtc.weekday()` / `ordinal_day()` / `is_leap_year()` | `u8` / `u16` / `bool` | C `tm_wday`, `tm_yday` |
| `DateTimeUtc.add_days(i64)` / `add_months(i32)` | `DateTimeUtc` (month overflow clamps to end of month) | Java `plusMonths` |
| `DateTimeUtc.to_unix_nanos()` | `i64` | Python `datetime.timestamp` |

## 6. Error Codes (`ERR_TIME_001`–`ERR_TIME_008`)

| Code | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_TIME_001` | `TSC_NOT_INVARIANT` | CPU lacks invariant TSC; `calibrate_tsc_frequency` falls back to the OS clock |
| `ERR_TIME_002` | `CLOCK_UNAVAILABLE` | Requested clock not exposed by the platform |
| `ERR_TIME_003` | `DURATION_INVALID_FLOAT` | negative / NaN / overflowing seconds |
| `ERR_TIME_004` | `DURATION_ARITH_OVERFLOW` | multiplication or division failure |
| `ERR_TIME_005` | `FORMAT_UNKNOWN_SPECIFIER` | bad `format` pattern |
| `ERR_TIME_006` | `PARSE_MISMATCH` | input does not match pattern |
| `ERR_TIME_007` | `DATETIME_OUT_OF_RANGE` | year outside `[-262143, 262142]` or invalid month/day/hour |
| `ERR_TIME_008` | `TZ_OFFSET_INVALID` | `offset_minutes` outside `[-1439, 1439]` |

## 7. Thread-Safety & Memory Ownership

- All clock reads are **wait-free and thread-safe**; no allocation occurs.
- `Duration`, `Instant`, `Deadline`, `CpuCycles`, `TimeZoneOffset` are plain-old-data `Copy` values with no ownership.
- `DateTimeUtc.to_iso8601`, `format` return **owned** `string` values allocated from the caller's current `$std::mem` allocator.
- `HierarchicalTimerWheel` is **not** internally synchronised: `Send` but not `Sync`. Wrap in `$std::sync::Mutex` or drive from a single owning `$routine`.

## 8. Platform Notes

| Platform | `SteadyClock` source | Suspend behaviour | Notes |
| :--- | :--- | :--- | :--- |
| Linux x86_64 | `CLOCK_MONOTONIC` / invariant `RDTSCP` | stops during suspend (use `CLOCK_BOOTTIME` via `BootClock`) | vDSO call ≈ 20 ns |
| Linux aarch64 | `CNTVCT_EL0` | stops | frequency from `CNTFRQ_EL0` |
| macOS | `mach_continuous_time` | continues | |
| Windows | `QueryPerformanceCounter` | continues | |
| Bare-metal / `$baremetal` profile | `RDTSC`/`CNTVCT_EL0` only, no `SystemClock` unless an RTC driver is bound | n/a | `SystemClock.now_ns` returns `Err(ERR_TIME_002)` |

## 9. Performance Notes

- `Instant.now()` ≈ 8–25 ns on x86_64 with invariant TSC; batch measurements using `$std::time::cycle::read_tsc` and convert once at the end.
- Prefer `Instant` over `DateTimeUtc` for interval measurement; calendar conversion costs ≈ 60–120 ns (civil-from-days algorithm, branch-free).
- Avoid `spin_wait_ns` above 100 µs; use `sleep_precise`.

## 10. Testing & Benchmark Guidance

- Inject a `MockClock` (implements `$Clock`) with `advance(Duration)` so time-dependent logic is deterministic.
- Benchmark clock overhead by calling `Instant.now()` in a 1 000 000-iteration loop and dividing the total elapsed `CpuCycles`.
- Property tests: `a.checked_add(b).unwrap().checked_sub(b) == Some(a)`; `Duration.from_secs_f64(d.as_secs_f64())` round-trips within 1 ns for `d < 2^53 ns`.

```vetra
$struct: MockClock {
    $field: u64 current_ns;
    $fn:"advance"(Duration d) -> void { $cslf.current_ns <- $cslf.current_ns + d.as_nanos(); }
    $fn:"now_ns"() -> u64 { $ret $cslf.current_ns; }
    $fn:"resolution_ns"() -> u64 { $ret 1u; }
    $fn:"is_monotonic"() -> bool { $ret true; }
}
```

## 11. Cross-Language Mapping

| Concept | C | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Monotonic instant | `clock_gettime(CLOCK_MONOTONIC)` | `steady_clock::now` | `time.monotonic_ns` | `Instant::now` | `System.nanoTime` | `Instant.now()` |
| Wall clock | `time`, `clock_gettime(REALTIME)` | `system_clock::now` | `time.time_ns` | `SystemTime::now` | `Instant.now` | `SystemClock.now_ns()` |
| Duration | `struct timespec` | `chrono::duration` | `timedelta` | `Duration` | `java.time.Duration` | `Duration` |
| Sleep | `nanosleep` | `this_thread::sleep_for` | `time.sleep` | `thread::sleep` | `Thread.sleep` | `sleep` |
| Cycle counter | `__rdtsc` | `__rdtsc` | – | `core::arch::x86_64::_rdtsc` | – | `read_tsc` |
| Formatting | `strftime` | `std::format("{:%F}")` | `strftime` | `chrono` (external) | `DateTimeFormatter` | `DateTimeUtc.format` |

## 12. Worked Example: Drift-Free Periodic Task with Deadline

```vetra
at $env:$path::$default <- "std.time" get { "Instant", "Duration", "Deadline", "sleep_until" }

$fn:"run_every_10ms"(u32 iterations) -> void {
    $var: Duration period <- Duration.from_millis(10u);
    $var: Instant next <- Instant.now();
    $var: u32 i <- 0u;
    while (i < iterations) {
        next <- next.checked_add(period).unwrap();
        sleep_until(next);
        $var: Duration late <- Instant.now().duration_since(&next);
        $std::io::println("tick {i} late by {late.as_micros()} us");
        i <- i + 1u;
    }
}
```
