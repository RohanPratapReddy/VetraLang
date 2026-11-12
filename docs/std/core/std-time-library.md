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
        ret (count as f64 / tsc_freq_ghz) as u64;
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
    $fn:"parse_iso8601"(string iso_str) -> Result<DateTimeUtc, string>;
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
