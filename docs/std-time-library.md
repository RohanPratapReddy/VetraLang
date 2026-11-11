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
}
```

---

# 5. EXPORT DECLARATIONS ($export)

```vetra
$export: {
    $fn: { read_tsc, calibrate_tsc_frequency, sleep, spin_wait_ns },
    $struct: { CpuCycles, Duration, Instant, $state_timer_created, $state_timer_calibrated, $state_timer_running, $state_timer_expired, $state_timer_cancelled },
    $stmac: { highres_timer_fsm }
}
```
