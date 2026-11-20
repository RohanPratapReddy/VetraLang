# HIGH-RESOLUTION TIMING & HARDWARE CYCLE CLOCK STANDARD LIBRARY SPECIFICATION ($std::time)

- **NOTE**: This specification defines hardware cycle timing (`RDTSC`/`CNTVCT_EL0`), nanosecond-resolution monotonic clocks, duration math, wall-clock timestamps, the proleptic-Gregorian civil calendar, IANA time zones, formatting/parsing (ISO 8601 / RFC 3339 / RFC 2822 / HTTP-date / `strftime`), timer wheels, intervals, timeouts and PTP/NTP clock discipline for `$std::time`.
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard. Traditional dunder syntax is strictly forbidden and converted to the `$xxx` form.
- **NOTE**: In all state machine models, every individual state MUST strictly be defined as an individual `$struct`.
- **NOTE (execution classes)**: Clock reads, duration/calendar arithmetic, formatting and parsing are `COMPUTE` (pure-local, wait-free, no allocation unless a `string` is returned). Everything that waits (`sleep`, `sleep_until`, `Interval::tick`, `timeout_handle`, TSC calibration, `Deadline`-bound waits, clock adjustment syscalls) is `ASYNC`: it returns a `$handle[T]`, parks only the awaiting `$routine`, and completes through a `$tc`-owned timer-wheel entry and `$intr`/`$intr_cycle`. `spin_wait_ns` is `COMPUTE` (a bounded busy-wait that burns the caller's own cycles; it parks nothing). There is **no** `SYNC-GATE` in this library other than the top-half `TimerInterrupt` acknowledge owned by [`$std::interrupts`](../systems/std-interrupts-library.md).
- **NOTE (syntax)**: associated functions use the `Type::name(...)` form (`Duration::from_millis(5u)`, `Instant::now()`), methods use `value.name(...)`; the pre-existing dot-call form for associated functions in earlier drafts (`Instant.now()`) is retired.

---

## TABLE OF CONTENTS

1. Architecture & sub-namespace layout
2. Hardware cycle clock & calibration
3. Monotonic clock & duration math
4. State machine lifecycle model (`$stmac`)
5. Calendar, civil date-time, time zones, formatting & parsing
6. Export declarations & worked example
7. Extended API reference (clocks, `Duration`, `Instant`, sleeping, calendar, errors, ownership, platforms, performance, testing)
8. Timer wheel, intervals, timeouts & delay queues
9. Clock discipline (NTP/PTP), leap seconds & clock bridging
10. Cross-language mapping & migration
11. Worked examples

---

# 1. ARCHITECTURE & SUB-NAMESPACE LAYOUT

`$std::time` interfaces directly with CPU hardware timestamp counters for sub-nanosecond precision timing:

| Sub-Namespace | Description | Memory Tier Binding |
| :--- | :--- | :--- |
| **`$std::time::cycle`** | Direct hardware cycle counters (`RDTSC`, `RDTSCP`, ARM `CNTVCT_EL0`, RISC-V `rdcycle`/`rdtime`), TSC-to-nanosecond conversion | CPU Registers |
| **`$std::time::instant`** | Monotonic, non-decreasing nanosecond clock points (`Instant`) | Registers / L1 Cache |
| **`$std::time::duration`** | High-precision time intervals (`Duration`, `SignedDuration`), arithmetic, and unit conversions | Registers |
| **`$std::time::clock`** | Clock sources and the `$Clock` trait (`SteadyClock`, `SystemClock`, `BootClock`, `UtcClock`, `TaiClock`, ...) | Registers / vDSO page (`$tier2_dram`, read-only) |
| **`$std::time::datetime`** | Human-readable wall-clock calendar timestamps, ISO 8601 formatting, `Date`, `TimeOfDay`, `CivilDateTime`, `OffsetDateTime`, `ZonedDateTime`, `Period` | `$vmem.$tier2_dram` |
| **`$std::time::tz`** | IANA time-zone database (`TzDatabase`, `TimeZone`, TZif parsing, gap/overlap resolution) | `$vmem.$tier2_dram` (shared read-only database) |
| **`$std::time::format`** | `strftime`-style formatting/parsing, RFC 3339/2822/HTTP-date, ISO 8601 durations | `$vmem.$tier2_dram` |
| **`$std::time::timer`** | `HierarchicalTimerWheel`, `Interval`, `DelayQueue[T]`, `timeout_handle` | `$vmem.$tier0_cache` (buckets) / `$tier2_dram` |
| **`$std::time::discipline`** | PTP hardware clocks, NTP/`adjtimex` discipline, leap-second table | `$vmem.$tier2_dram` |

- **Hardware Timer Interrupt Bridge**: Hardware timestamp counters (`RDTSC`, `CNTVCT_EL0`) pair directly with `LocalApic::start_tsc_deadline_timer`, `RiscvClint::set_timer_cmp`, and programmable `TimerInterrupt` (`oneshot` / `periodic`) in [`$std::interrupts`](../systems/std-interrupts-library.md).
- **Relation to `$std::util::chrono`**: [`std-utilities-library.md`](std-utilities-library.md) Section 4.2 offers the C++-style `ChronoDuration[Rep, Period]` / `TimePoint[Clock, Dur]` / `YearMonthDay` facade; every facade type converts losslessly to the native types here (`to_native()`/`from_native()`); this document is the single source of truth for clock behaviour.
- **Relation to `Deadline`/`CancelToken`**: `Deadline` is defined here (Section 7.4); `CancelToken` in [`std-sync-library.md`](std-sync-library.md) Section 7.1; together they implement the trailing-parameter convention of [`language-keywords-and-state-machines-reference.md`](../../conventions/language-keywords-and-state-machines-reference.md) Section 15.2.

---

# 2. HARDWARE CYCLE CLOCK & CALIBRATION ($std::time::cycle)

```vetra
# Reads CPU timestamp counter directly via hardware register instruction (COMPUTE, wait-free, not serialised)
$fn:"read_tsc"() -> u64;

# Reads the counter after earlier instructions retire (RDTSCP on x86-64 -> also returns the core id; ISB + CNTVCT_EL0 on AArch64)
$fn:"read_tscp"() -> (u64, u32);

# Serialised read for benchmarking: LFENCE;RDTSC (x86-64) / ISB;MRS CNTVCT_EL0 (AArch64) / fence;rdcycle (RISC-V)
$fn:"read_tsc_ordered"() -> u64;

# Calibrates TSC ticks per nanosecond against invariant system timer (ASYNC: ~10-50 ms on first use; result cached for the process)
$fn:"calibrate_tsc_frequency"() -> $handle[Result[f64, TimeError]];

# Cached TSC frequency in GHz (COMPUTE): CPUID.15H when present, else the calibrated value; Err(ERR_TIME_TSC_NOT_INVARIANT) if the TSC is not invariant
$fn:"tsc_frequency_ghz"() -> Result[f64, TimeError];

# Architectural counter frequency: CNTFRQ_EL0 (AArch64), CPUID.15H/16H (x86-64), `timebase-frequency` DT property (RISC-V)
$fn:"counter_frequency_hz"() -> u64;

$struct: CpuCycles {
    u64 count;

    $fn:"to_nanoseconds"(f64 tsc_freq_ghz) -> u64 {
        $ret (count as f64 / tsc_freq_ghz) as u64;
    }
}

# Fixed-point conversion snapshot published through a SeqLock (see std-sync-library.md Section 6.2); ns = ns0 + ((tsc - tsc0) * mult) >> shift
$struct: TscSnapshot {
    $field: u64 tsc0;
    $field: u64 ns0;
    $field: u32 mult;      # 2^shift / (tsc_hz / 1e9), rounded; 32-bit multiplier, 128-bit intermediate product
    $field: u32 shift;     # chosen so mult has >= 30 significant bits (error < 1 ppb)
}

$impl: TscSnapshot {
    $fn:"to_nanos"(u64 tsc) -> u64;                # O(1): one 64x32->96-bit multiply + shift; saturating if tsc < tsc0 (CPU migration glitch)
    $fn:"from_frequency"(f64 tsc_hz, u64 tsc0, u64 ns0) -> TscSnapshot;
}
```

- **Invariant TSC**: `CPUID.80000007H:EDX[8]` ("Invariant TSC": constant rate across P/C/T-states and synchronised across cores of a package on modern parts). `calibrate_tsc_frequency` uses, in order: `CPUID.15H` (`TSC/crystal ratio * crystal Hz`, exact when the crystal field is non-zero), `CPUID.16H` (nominal base MHz, approximate), then measurement against `CLOCK_MONOTONIC_RAW` over `>= 10 ms` with a best-of-5 median (error `< 50 ppm`), then a refinement against the PTP/NTP-disciplined clock in the background. A non-invariant TSC returns `ERR_TIME_TSC_NOT_INVARIANT`; `SteadyClock` then falls back to the OS clock and never uses raw TSC.
- **AArch64**: `CNTVCT_EL0` is a fixed-frequency system counter (typically `1`-`50` MHz; `24` MHz on Apple, `1` GHz architectural max on `FEAT_ECV`); `CNTFRQ_EL0` reports the frequency; `read_tsc_ordered` inserts `ISB` before `MRS` (`FEAT_ECV` allows self-synchronising `CNTVCTSS_EL0`). **RISC-V**: `rdtime` (constant-frequency, `timebase-frequency`) for wall-ordered ticks, `rdcycle` (core cycles, not constant under DVFS: never used for time conversion).
- **Virtualisation**: under KVM/Hyper-V the guest TSC is scaled and offset by the hypervisor (`TSC scaling`, `kvm-clock`/`Hyper-V reference TSC page`); `TscSnapshot` is re-read through the paravirtual clock page when `CPUID.40000000H` reports it, so live migration does not break monotonicity.
- **Multi-socket**: TSCs of different sockets are synchronised only when the firmware says so (`tsc_reliable`); otherwise `read_tscp` core ids are used to detect cross-core reads and `Instant::now` serialises through the OS clock.
- **Execution class**: `read_tsc*`, `tsc_frequency_ghz`, `counter_frequency_hz`, `to_nanos`: COMPUTE. `calibrate_tsc_frequency`: ASYNC (it must wait `>= 10 ms` without blocking its worker).
- **Complexity/cost**: `RDTSC` ~`18-25` cycles, `RDTSCP` ~`30-40`, `LFENCE;RDTSC` ~`40-60`; `CNTVCT_EL0` ~`10-30` cycles; the conversion adds one multiply.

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

# ASYNC: parks only the awaiting routine; wakes via the $tc timer wheel
$fn:"sleep"(Duration duration, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, TimeError]];

# COMPUTE: bounded busy-wait on the caller (never parks); use only for waits below ~100 us
$fn:"spin_wait_ns"(u64 nanoseconds) -> $void;
```

- `Duration` is an unsigned `{secs: u64, nanos: u32}` pair with the invariant `nanos < 1_000_000_000`; it is `Copy`, 16 bytes, register-passed, totally ordered and hashable. The signed counterpart is `SignedDuration` (Section 7.2).
- `Instant` is a monotonically non-decreasing point in the `SteadyClock` domain; the epoch is unspecified (boot or arbitrary), so an `Instant` has no calendar meaning and is not serialisable across processes or reboots. Use `SystemTime`/`DateTimeUtc` for that.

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

    $transition: ($from <- &$state_timer_expired, $to <- &$state_timer_running, $guard <- (periodic_rearm == true)) {
        $current_state <- &$state_timer_running;
    }

    $transition: ($from <- &$state_timer_ntp_disciplined, $to <- &$state_timer_calibrated, $guard <- (sync_lost == true)) {
        $current_state <- &$state_timer_calibrated;
    }
}
```

---

# 5. CALENDAR, CIVIL DATE-TIME, TIME ZONES, FORMATTING & PARSING (`$std::time::datetime`, `::tz`, `::format`)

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
    $fn:"parse_iso8601"(string iso_str) -> Result[DateTimeUtc, TimeError];
    $fn:"with_offset"(TimeZoneOffset tz) -> DateTimeUtc;
}

$class: "HierarchicalTimerWheel" {
    $field: u64 current_tick_ns;
    $field: u32 wheel_levels;
    $fn:"new"(u64 tick_resolution_ns) -> HierarchicalTimerWheel;
    $fn:"schedule_after"(Duration delay, u64 task_token) -> u64;
    $fn:"advance_to"(Instant now_inst) -> $list[u64];
}

$pl: ($name <- "tsc_timer_wheel_pipeline"; $pipelining <- "serial"; $parallelism <- "SISE") {
    $stage: "rdtscp_sample"   { $nano_routine: "latch_tsc_counter"() -> void {} }
    $stage: "wheel_cascade"   { $micro_routine: "expire_timer_buckets"() -> void {} }
}
```

- The `DateTimeUtc` type above is the flat, allocation-free UTC representation (calendar fields in the proleptic Gregorian calendar, no leap seconds: `second` is `0..=59`; a leap second `23:59:60` is representable only on the `UtcClock` path, Section 9.3). Sections 5.1-5.7 add the full civil family around it.

## 5.1 Calendar Enumerations and Constants

```vetra
$enum: Weekday : u8 { Monday = 1, Tuesday = 2, Wednesday = 3, Thursday = 4, Friday = 5, Saturday = 6, Sunday = 7 }   # ISO 8601 numbering
$enum: Month   : u8 { January = 1, February = 2, March = 3, April = 4, May = 5, June = 6, July = 7, August = 8, September = 9, October = 10, November = 11, December = 12 }

$impl: Weekday {
    $fn:"succ"() -> Weekday;
    $fn:"pred"() -> Weekday;
    $fn:"num_days_from_monday"() -> u8;      # 0..6
    $fn:"num_days_from_sunday"() -> u8;      # 0..6
}
$impl: Month {
    $fn:"length"(i32 year) -> u8;          # 28..31
    $fn:"succ"() -> Month;
    $fn:"pred"() -> Month;
}

$const: i64 SECS_PER_MIN  <- 60;
$const: i64 SECS_PER_HOUR <- 3600;
$const: i64 SECS_PER_DAY  <- 86400;
$const: i64 DAYS_PER_400Y <- 146097;              # 400 Gregorian years: 97 leap days
$const: i32 MIN_YEAR      <- -262143;
$const: i32 MAX_YEAR      <- 262142;
```

## 5.2 Civil Types: `Date`, `TimeOfDay`, `CivilDateTime`, `Period`

All civil types are `Copy`, allocation-free, totally ordered (`$cmp`) and hashable. They carry **no** time zone: a `CivilDateTime` is a "local clock reading" (Java `LocalDateTime`, chrono `NaiveDateTime`, Python naive `datetime`, C++ `local_time`).

```vetra
$struct: Date {
    $field: i32 year;
    $field: u8 month;
    $field: u8 day;
}

$impl: Date {
    $fn:"from_ymd"(i32 year, u8 month, u8 day) -> Result[Date, TimeError];                # ERR_TIME_DATETIME_OUT_OF_RANGE
    $fn:"from_ordinal"(i32 year, u16 ordinal) -> Result[Date, TimeError];                 # 1..=366
    $fn:"from_iso_week"(i32 iso_year, u8 week, Weekday wd) -> Result[Date, TimeError];    # ISO 8601 week date
    $fn:"from_unix_days"(i64 days) -> Result[Date, TimeError];                            # days since 1970-01-01 (civil_from_days)
    $fn:"to_unix_days"() -> i64;                                                     # days_from_civil, branch-free
    $fn:"weekday"() -> Weekday;
    $fn:"ordinal"() -> u16;                                                          # 1..=366
    $fn:"iso_week"() -> (i32, u8);                                                   # (iso_year, week 1..=53)
    $fn:"is_leap_year"() -> bool;
    $fn:"days_in_month"() -> u8;
    $fn:"add_days"(i64 n) -> Result[Date, TimeError];
    $fn:"add_months"(i32 n) -> Result[Date, TimeError];                            # day clamps to month end (Jan 31 + 1 month = Feb 28/29)
    $fn:"add_years"(i32 n) -> Result[Date, TimeError];                             # Feb 29 + 1 year = Feb 28
    $fn:"days_until"(&Date other) -> i64;
    $fn:"months_until"(&Date other) -> i64;                                        # whole months (Java ChronoUnit.MONTHS.between)
    $fn:"first_day_of_month"() -> Date;
    $fn:"last_day_of_month"() -> Date;
    $fn:"next_weekday"(Weekday wd) -> Date;                                        # strictly after `$cslf` (TemporalAdjusters.next)
    $fn:"previous_or_same_weekday"(Weekday wd) -> Date;
    $fn:"nth_weekday_of_month"(i32 year, Month m, Weekday wd, i8 n) -> Result[Date, TimeError];   # n = 1..5, or -1 for the last (C++ year_month_weekday_last)
}

$struct: TimeOfDay {
    $field: u8 hour;
    $field: u8 minute;
    $field: u8 second;
    $field: u32 nanosecond;
}

$impl: TimeOfDay {
    $fn:"from_hms_nano"(u8 h, u8 m, u8 s, u32 nano) -> Result[TimeOfDay, TimeError];
    $fn:"midnight"() -> TimeOfDay;
    $fn:"nanos_of_day"() -> u64;
    $fn:"from_nanos_of_day"(u64 n) -> Result[TimeOfDay, TimeError];
    $fn:"add"(SignedDuration d) -> (TimeOfDay, i64);                               # wraps; second value = day carry (C++ hh_mm_ss + duration)
}

$struct: CivilDateTime {
    $field: Date date;
    $field: TimeOfDay time;
}

$impl: CivilDateTime {
    $fn:"new"(Date d, TimeOfDay t) -> CivilDateTime;
    $fn:"add"(SignedDuration d) -> Result[CivilDateTime, TimeError];               # wall-clock arithmetic: ignores zone rules
    $fn:"signed_duration_since"(&CivilDateTime other) -> SignedDuration;
    $fn:"to_unix_nanos_assuming_utc"() -> i128;
    $fn:"at_offset"(TimeZoneOffset off) -> OffsetDateTime;
    $fn:"in_zone"(&TimeZone tz, Disambiguation d) -> Result[ZonedDateTime, TimeError];
}

$struct: Period {                                  # calendar-based amount (Java Period, jiff Span without time units)
    $field: i32 years;
    $field: i32 months;
    $field: i32 days;
}

$impl: Period {
    $fn:"of"(i32 y, i32 m, i32 d) -> Period;
    $fn:"between"(&Date a, &Date b) -> Period;     # normalised so months < 12 and |days| < 31, sign-consistent
    $fn:"normalized"() -> Period;
    $fn:"apply_to"(&Date d) -> Result[Date, TimeError];   # years/months first (end-of-month clamp), then days
}
```

- **Civil-from-days / days-from-civil** (Howard Hinnant's algorithm, proleptic Gregorian): `z <- days + 719468; era <- floor(z / 146097); doe <- z - era * 146097; yoe <- (doe - doe/1460 + doe/36524 - doe/146096) / 365; y <- yoe + era * 400; doy <- doe - (365*yoe + yoe/4 - yoe/100); mp <- (5*doy + 2) / 153; d <- doy - (153*mp + 2)/5 + 1; m <- mp < 10 ? mp + 3 : mp - 9`; branch-free, `~60-120 ns` per conversion pair, exact over `[MIN_YEAR, MAX_YEAR]`.
- **Leap year**: divisible by 4 and (not by 100 or by 400). Calendar is proleptic (year `0` exists; ISO 8601 astronomical numbering; the 1582 Gregorian reform is ignored: use `$std::time::calendar::Julian` for historic dates).
- **ISO week**: week 1 is the week with the first Thursday; `iso_week()` returns the ISO year (may differ from `year` in late December/early January).

## 5.3 Offset and Zoned Date-Times

```vetra
$struct: OffsetDateTime {                          # a CivilDateTime with a fixed UTC offset: identifies one instant (RFC 3339)
    $field: CivilDateTime local;
    $field: TimeZoneOffset offset;
}

$impl: OffsetDateTime {
    $fn:"from_instant"(&SystemTime t, TimeZoneOffset off) -> OffsetDateTime;
    $fn:"to_system_time"() -> SystemTime;
    $fn:"to_utc"() -> DateTimeUtc;
    $fn:"with_offset_same_instant"(TimeZoneOffset off) -> OffsetDateTime;
    $fn:"with_offset_same_local"(TimeZoneOffset off) -> OffsetDateTime;
    $fn:"to_rfc3339"() -> string;
    $fn:"parse_rfc3339"(string s) -> Result[OffsetDateTime, TimeError];
}

$enum: Disambiguation : u8 {
    Compatible = 0,    # gap: shift forward by the gap length (later); overlap: earlier offset (Java/Temporal/chrono default)
    Earlier    = 1,
    Later      = 2,
    Reject     = 3     # ERR_TIME_LOCAL_NONEXISTENT / ERR_TIME_LOCAL_AMBIGUOUS
}

$struct: ZonedDateTime {                           # instant + IANA zone: the only type that knows DST rules
    $field: SystemTime instant;
    $field: TimeZone zone;
}

$impl: ZonedDateTime {
    $fn:"now"(&TimeZone tz) -> ZonedDateTime;
    $fn:"from_local"(&CivilDateTime local, &TimeZone tz, Disambiguation d) -> Result[ZonedDateTime, TimeError];
    $fn:"local"() -> CivilDateTime;           # civil reading in `zone` at `instant`
    $fn:"offset"() -> TimeZoneOffset;
    $fn:"is_dst"() -> bool;
    $fn:"add_calendar"(&Period p) -> Result[ZonedDateTime, TimeError];             # civil arithmetic then re-resolve (keeps wall-clock time across DST)
    $fn:"add_exact"(SignedDuration d) -> Result[ZonedDateTime, TimeError];         # instant arithmetic (adds real elapsed time)
    $fn:"in_zone"(&TimeZone other) -> ZonedDateTime;                               # same instant, different zone
    $fn:"start_of_day"() -> Result[ZonedDateTime, TimeError];                        # midnight may not exist (e.g. America/Sao_Paulo 2018): returns first valid instant of the day
    $fn:"to_rfc9557"() -> string;             # 2026-11-12T19:42:26+01:00[Europe/Berlin]
}
```

## 5.4 Time-Zone Database (`TzDatabase`, `TimeZone`)

```vetra
$class: "TzDatabase" {
    $fn:"load_system"() -> Result[Shared[TzDatabase], TimeError];             # /usr/share/zoneinfo, $ZONEINFO, macOS /var/db/timezone, Windows CLDR windowsZones mapping
    $fn:"load_dir"(str path) -> Result[Shared[TzDatabase], TimeError];
    $fn:"from_bundle"(&[u8] tzif_archive) -> Result[Shared[TzDatabase], TimeError];     # bundled copy for $baremetal / containers without zoneinfo
    $fn:"version"() -> str;                                                         # e.g. "2025b"
    $fn:"zone_names"() -> $iter[str];
    $fn:"get"(str name) -> Result[TimeZone, TimeError];                           # ERR_TIME_TZ_UNKNOWN
    $fn:"links"() -> $iter[(str, str)];                                             # backward-compatible aliases (US/Eastern -> America/New_York)
}

$class: "TimeZone" {
    $fn:"utc"() -> TimeZone;
    $fn:"fixed"(TimeZoneOffset off) -> TimeZone;
    $fn:"named"(str iana_name) -> Result[TimeZone, TimeError];                           # uses the process default TzDatabase
    $fn:"system"() -> Result[TimeZone, TimeError];                                       # $TZ, /etc/localtime, Windows registry, macOS
    $fn:"name"() -> str;
    $fn:"offset_at"(&SystemTime t) -> TimeOffsetInfo;                             # COMPUTE: binary search over the transition table, then POSIX-footer rule
    $fn:"resolve_local"(&CivilDateTime local, Disambiguation d) -> Result[SystemTime, TimeError];
    $fn:"next_transition"(&SystemTime after) -> Option[ZoneTransition];
    $fn:"transitions_between"(&SystemTime from, &SystemTime to) -> $iter[ZoneTransition];
}

$struct: TimeOffsetInfo {
    $field: TimeZoneOffset offset;     # total offset (standard + DST)
    $field: i16 dst_minutes;           # 0 when not in DST
    $field: bool is_dst;
}

$struct: ZoneTransition {
    $field: SystemTime at;
    $field: TimeOffsetInfo before;
    $field: TimeOffsetInfo after;
}
```

- **TZif parsing**: files start with `TZif`, version `2`/`3`/`4`; the v2+ body uses 64-bit transition times (`timecnt`, `typecnt`, `charcnt`, `leapcnt`, `isstdcnt`, `isutcnt`); times after the last explicit transition are derived from the **POSIX TZ footer** (`CET-1CEST,M3.5.0,M10.5.0/3`), evaluated lazily, so dates in `2100` do not require stored transitions. Lookup is `O(log T)` for stored transitions, `O(1)` for the footer; a per-zone 64-entry cache keyed by year makes repeated calls `O(1)`.
- **Gap/overlap handling** (`Disambiguation`): a *gap* (spring-forward) has no instant for a local time; an *overlap* (fall-back) has two. `Compatible` mirrors Java `ZonedDateTime.ofLocal`, Temporal and chrono `LocalResult::earliest/latest` defaults (gap: shift forward by the gap length; overlap: earlier offset); `Reject` returns `ERR_TIME_LOCAL_NONEXISTENT` / `ERR_TIME_LOCAL_AMBIGUOUS`. C++20 `zoned_time` throws `nonexistent_local_time`/`ambiguous_local_time` by default (= `Reject`).
- **Windows**: CLDR `windowsZones.xml` maps `"W. Europe Standard Time"` to IANA `Europe/Berlin`; the bundle ships the mapping so no registry parsing is needed for IANA names.
- **Execution class**: all lookups are `COMPUTE`; `load_system`/`load_dir` perform file I/O and are `ASYNC` internally but expose a synchronous `Result` only at process start (they run before the `$tc` starts or on the blocking pool via `$await TzDatabase::load_system_async()`), so a `$baremetal` image uses `from_bundle`.
- **Shared database**: `Shared[TzDatabase]` is immutable after load (`Send + Sync`); zones are cheap handles (`Shared` pointer + index).
- **Leap seconds in TZif**: the `leapcnt` table is honoured only by the `right/` database flavour (UTC with leap seconds, TAI-like); the default `posix/` flavour ignores leap-second records (POSIX time).

## 5.5 `SystemTime` (Unix-Epoch Wall Time)

```vetra
$struct: SystemTime {
    $field: i64 unix_secs;       # seconds since 1970-01-01T00:00:00Z, POSIX time (leap seconds not counted)
    $field: u32 nanos;           # 0..999_999_999, always a forward fraction (negative times: secs floors toward -inf)
}

$const: SystemTime UNIX_EPOCH <- SystemTime { unix_secs: 0, nanos: 0u };

$impl: SystemTime {
    $fn:"now"() -> SystemTime;                                                           # COMPUTE: SystemClock read (vDSO)
    $fn:"from_unix_nanos"(i128 ns) -> Result[SystemTime, TimeError];
    $fn:"to_unix_nanos"() -> i128;
    $fn:"duration_since"(&SystemTime earlier) -> Result[Duration, TimeError];     # ERR_TIME_CLOCK_WENT_BACKWARDS when earlier > `$cslf` (clocks are not monotonic)
    $fn:"signed_duration_since"(&SystemTime other) -> SignedDuration;
    $fn:"checked_add"(Duration d) -> Option[SystemTime];
    $fn:"checked_sub"(Duration d) -> Option[SystemTime];
    $fn:"elapsed"() -> Result[Duration, TimeError];
    $fn:"to_datetime_utc"() -> DateTimeUtc;
    $fn:"to_rfc3339"() -> string;
}
```

## 5.6 Formatting and Parsing (`$std::time::format`)

| Specifier | Meaning | Specifier | Meaning |
| :-- | :-- | :-- | :-- |
| `%Y` / `%C` / `%y` | year (>=4 digits, sign for negative) / century / year mod 100 | `%H` / `%I` / `%p` / `%P` | hour 00-23 / 01-12 / `AM`/`PM` / `am`/`pm` |
| `%m` / `%B` / `%b` (`%h`) | month 01-12 / full name / abbreviation | `%M` / `%S` | minute / second 00-60 (`60` only for leap seconds) |
| `%d` / `%e` / `%j` | day 01-31 / space-padded day / ordinal 001-366 | `%f` / `%.f` / `%.3f` `%.6f` `%.9f` | nanoseconds (9 digits) / variable digits / fixed digits |
| `%a` / `%A` / `%u` / `%w` | weekday abbreviation / name / 1-7 (Mon=1) / 0-6 (Sun=0) | `%z` / `%:z` / `%::z` | offset `+0100` / `+01:00` / `+01:00:00` |
| `%U` / `%W` / `%V` / `%G` / `%g` | week of year (Sun/Mon first) / ISO week / ISO year / ISO year mod 100 | `%Z` / `%s` | zone abbreviation / Unix seconds |
| `%F` / `%T` / `%D` / `%R` / `%r` | `%Y-%m-%d` / `%H:%M:%S` / `%m/%d/%y` / `%H:%M` / `%I:%M:%S %p` | `%c` / `%x` / `%X` | locale date-time / date / time (invariant `C` locale unless a `Locale` is passed) |
| `%n` / `%t` / `%%` | newline / tab / percent | `%-d` `%_d` `%0d` | pad modifiers: none / space / zero |

```vetra
$fn:"format_datetime"(&OffsetDateTime dt, str pattern, Option[Locale] locale <- Option::None) -> Result[string, TimeError];      # ERR_TIME_FORMAT_UNKNOWN_SPECIFIER
$fn:"parse_datetime"(str text, str pattern) -> Result[OffsetDateTime, TimeError];                                                  # ERR_TIME_PARSE_MISMATCH
$fn:"parse_rfc3339"(str text) -> Result[OffsetDateTime, TimeError];            # accepts `T`/`t`/space, `Z`/`z`, fractional seconds up to 9 digits, `24:00:00` rejected
$fn:"parse_rfc2822"(str text) -> Result[OffsetDateTime, TimeError];            # Tue, 12 Nov 2026 19:42:26 +0100
$fn:"parse_http_date"(str text) -> Result[SystemTime, TimeError];              # IMF-fixdate; obsolete RFC 850 and asctime forms accepted on input only
$fn:"to_http_date"(&SystemTime t) -> string;                                   # Thu, 12 Nov 2026 18:42:26 GMT
$fn:"parse_iso8601_duration"(str text) -> Result[Duration, TimeError];         # P1DT2H3M4.5S; Y/M components rejected for exact Duration (use Period::parse)
$fn:"format_iso8601_duration"(Duration d) -> string;                           # PT1H30M
$fn:"parse_human_duration"(str text) -> Result[Duration, TimeError];           # "1h 30m 15s", "250ms", "3d" (humantime syntax)
$fn:"format_human_duration"(Duration d) -> string;
```

- Formatting appends into a caller-supplied `$buf[u8]` in the `*_into` variants (zero allocation); the `string`-returning forms allocate once from the caller's `$std::mem` allocator.
- `%f` is chrono-style **nanoseconds** (9 digits), not Python's microseconds; `%.6f` gives microseconds.
- Parsing is strict (no silent field defaults except an optional leading weekday name that is validated against the date, and optional fractional seconds); it never reads past the input; two-digit years follow POSIX `%y` pivot (`69-99 -> 1969-1999`, `00-68 -> 2000-2068`) only when `%y` is used.
- RFC 3339 profile: `2026-11-12T19:42:26.123456789+01:00`; lower-case `t`/`z` accepted on input, upper-case produced on output; negative zero offset `-00:00` means "unknown local offset" and parses as `+00:00` with `OffsetDateTime::offset.tz_abbrev == "-00:00"`.

## 5.7 Calendar Systems and Locale Notes

- Only the proleptic Gregorian calendar and the ISO week date are built in. `$std::time::calendar::{Julian, Hijri(UmmAlQura, Tabular), Hebrew, Persian, Buddhist, Japanese(Era)}` are optional packages that convert to/from `Date` via Julian Day Number (`Date::to_jdn() -> i64`, `from_jdn`), mirroring Java `java.time.chrono`.
- Month/weekday names and `%c/%x/%X` layouts come from the active `Locale` (CLDR data in `$std::fmt::locale`); the default is the invariant `C` locale (English names, `%x = %m/%d/%y`, `%X = %H:%M:%S`).
- Week-year/week-number families (`%U/%W/%V`) follow the `C`/ISO definitions regardless of locale.

---

# 6. EXPORT DECLARATIONS ($export) & WORKED EXAMPLE

```vetra
$export: {
    $obj: { HierarchicalTimerWheel, TzDatabase, TimeZone, Interval, DelayQueue, PtpClock, ClockDiscipline, LeapSecondTable },
    $fn: { set_system_time, adjust_system_time, clock_cast, steady_to_system, clock_resolution, clock_names, read_tsc, read_tscp, read_tsc_ordered, calibrate_tsc_frequency, tsc_frequency_ghz, counter_frequency_hz, sleep, sleep_until, sleep_precise, yield_now, spin_wait_ns, timeout_handle, format_datetime, parse_datetime, parse_rfc3339, parse_rfc2822, parse_http_date, to_http_date, parse_iso8601_duration, format_iso8601_duration, parse_human_duration, format_human_duration },
    $enum: { TimeError, Weekday, Month, Disambiguation, MissedTickBehavior, ClockId, DisciplineState, DisciplineAction },
    $trait: { $Clock },
    $struct: { Stopwatch, TimePointNs, UtcWithLeap, DelayKey, PtpCaps, DisciplineConfig, CpuCycles, TscSnapshot, Duration, SignedDuration, Instant, SystemTime, Deadline, TimeZoneOffset, TimeOffsetInfo, ZoneTransition, DateTimeUtc, Date, TimeOfDay, CivilDateTime, OffsetDateTime, ZonedDateTime, Period, SteadyClock, SystemClock, HighResClock, ProcessCpuClock, ThreadCpuClock, BootClock, MonotonicRawClock, CoarseClock, TaiClock, GpsClock, UtcClock, MockClock, $state_timer_created, $state_timer_calibrated, $state_timer_running, $state_timer_expired, $state_timer_cancelled, $state_timer_ntp_disciplined },
    $const: { UNIX_EPOCH, SECS_PER_MIN, SECS_PER_HOUR, SECS_PER_DAY, DAYS_PER_400Y, MIN_YEAR, MAX_YEAR },
    $stmac: { highres_timer_fsm },
    $pl: { tsc_timer_wheel_pipeline }
}
```

```vetra
at $env:$path::$default <- "std.time" get { "Instant", "DateTimeUtc", "spin_wait_ns" }

$fn:"benchmark_nanosecond_jitter"() -> $void {
    $var: Instant t0 <- Instant::now();
    spin_wait_ns(250u);
    $var: Duration elapsed <- t0.elapsed();
    $var: DateTimeUtc ts <- DateTimeUtc::now_utc();
    $std::io::println("[{ts.to_iso8601()}] Spin wait elapsed: {elapsed.as_nanos()} ns");
}
```

---

# 7. EXTENDED API REFERENCE (`$std::time`)

This section completes the API surface of `$std::time` with every type, signature, parameter, return value, error, complexity bound, thread-safety guarantee and memory-ownership rule. All declarations follow the `$xxx` standard; no `__xxx__` dunders appear anywhere in user-visible API.

## 7.1 Clock Sources (`$std::time::clock`)

| Clock | Monotonic | Adjustable by NTP/PTP | Survives suspend | Typical resolution | Analogue |
| :--- | :-: | :-: | :-: | :-: | :--- |
| **`SteadyClock`** | Yes | No (slew-free view) | Platform-dependent (see §7.8) | 1 ns (TSC) / 41 ns (`CNTVCT_EL0` @ 24 MHz) | C++ `std::chrono::steady_clock`, Rust `std::time::Instant`, Python `time.monotonic_ns`, Java `System.nanoTime` |
| **`SystemClock`** | No | Yes | Yes | 1 ns nominal | C++ `system_clock`, Rust `SystemTime`, Python `time.time_ns`, Java `Instant.now()` |
| **`HighResClock`** | Yes | No | No | 1 cycle | C++ `high_resolution_clock`, Python `time.perf_counter_ns` |
| **`ProcessCpuClock`** | Yes | No | n/a | 1 ns | C `clock()`, Python `time.process_time_ns`, Rust (no std equivalent) |
| **`ThreadCpuClock`** | Yes | No | n/a | 1 ns | C `CLOCK_THREAD_CPUTIME_ID`, Python `time.thread_time_ns` |
| **`BootClock`** | Yes | No (slewed only via NTP rate in some kernels) | Yes (includes suspend) | 1 ns | Linux `CLOCK_BOOTTIME`, Windows interrupt-time incl. sleep |
| **`MonotonicRawClock`** | Yes | No (never slewed) | No | 1 ns | Linux `CLOCK_MONOTONIC_RAW` |
| **`CoarseClock`** | Yes | Yes | No | 1-4 ms (~4 ns read) | Linux `CLOCK_MONOTONIC_COARSE` / `CLOCK_REALTIME_COARSE` |
| **`UtcClock`** | No | Yes | Yes | 1 ns | C++20 `utc_clock` (counts leap seconds: Section 9.3) |
| **`TaiClock`** | Yes | Yes (via TAI-UTC offset) | Yes | 1 ns | C++20 `tai_clock`, Linux `CLOCK_TAI` |
| **`GpsClock`** | Yes | Yes | Yes | 1 ns | C++20 `gps_clock` (`TAI - 19 s`, epoch 1980-01-06) |

```vetra
$trait: $Clock {
    $fn:"now_ns"() -> u64;                 # raw nanoseconds since the clock's epoch; O(1), wait-free, COMPUTE
    $fn:"resolution_ns"() -> u64;          # smallest observable tick; O(1)
    $fn:"is_monotonic"() -> bool;          # compile-time constant per implementation
}

$struct: SteadyClock         { $fn:"now_ns"() -> u64; $fn:"resolution_ns"() -> u64; $fn:"is_monotonic"() -> bool; $fn:"now"() -> Instant; }
$struct: SystemClock         { $fn:"now_ns"() -> u64; $fn:"resolution_ns"() -> u64; $fn:"is_monotonic"() -> bool; $fn:"now"() -> SystemTime; }
$struct: HighResClock        { $fn:"now_ns"() -> u64; $fn:"resolution_ns"() -> u64; $fn:"is_monotonic"() -> bool; }
$struct: ProcessCpuClock     { $fn:"now_ns"() -> u64; $fn:"resolution_ns"() -> u64; $fn:"is_monotonic"() -> bool; }
$struct: ThreadCpuClock      { $fn:"now_ns"() -> u64; $fn:"resolution_ns"() -> u64; $fn:"is_monotonic"() -> bool; }
$struct: BootClock           { $fn:"now_ns"() -> u64; $fn:"resolution_ns"() -> u64; $fn:"is_monotonic"() -> bool; }
$struct: MonotonicRawClock   { $fn:"now_ns"() -> u64; $fn:"resolution_ns"() -> u64; $fn:"is_monotonic"() -> bool; }
$struct: CoarseClock         { $fn:"now_ns"() -> u64; $fn:"resolution_ns"() -> u64; $fn:"is_monotonic"() -> bool; }
$struct: UtcClock            { $fn:"now_ns"() -> u64; $fn:"resolution_ns"() -> u64; $fn:"is_monotonic"() -> bool; $fn:"now"() -> SystemTime; $fn:"now_with_leap"() -> UtcWithLeap; }
$struct: TaiClock            { $fn:"now_ns"() -> u64; $fn:"resolution_ns"() -> u64; $fn:"is_monotonic"() -> bool; }
$struct: GpsClock            { $fn:"now_ns"() -> u64; $fn:"resolution_ns"() -> u64; $fn:"is_monotonic"() -> bool; }

$fn:"clock_resolution"(ClockId id) -> Result[Duration, TimeError];          # clock_getres
$fn:"clock_names"() -> $list[str];                                           # platform clocks actually present
```

- `now_ns` of `SystemClock`/`UtcClock`/`TaiClock` is nanoseconds since their own epoch (Unix 1970 / UTC-with-leap / TAI 1970); values below `2^64 ns` hold until year `2554`; for wider ranges use `SystemTime` (i64 seconds).
- **Clock-ID mapping (Linux)**: `SystemClock = CLOCK_REALTIME(0)`, `SteadyClock = CLOCK_MONOTONIC(1)`, `ProcessCpuClock = CLOCK_PROCESS_CPUTIME_ID(2)`, `ThreadCpuClock = CLOCK_THREAD_CPUTIME_ID(3)`, `MonotonicRawClock = CLOCK_MONOTONIC_RAW(4)`, `CoarseClock = CLOCK_*_COARSE(5/6)`, `BootClock = CLOCK_BOOTTIME(7)`, `TaiClock = CLOCK_TAI(11)`. All except the CPU clocks go through the vDSO (`~20 ns`, no syscall).

## 7.2 `Duration` and `SignedDuration` Full Signature Tables

| Signature | Returns | Errors | Complexity |
| :--- | :--- | :--- | :-: |
| `Duration::zero()` / `Duration::max()` | `Duration` | none | O(1) |
| `Duration::from_secs(u64)` / `from_micros(u64)` / `from_nanos(u64)` / `from_millis(u64)` | `Duration` | none (secs saturate at `u64::MAX`) | O(1) |
| `Duration::from_mins(u64)` / `from_hours(u64)` / `from_days(u64)` / `from_weeks(u64)` | `Result[Duration, TimeError]` | `ERR_TIME_DURATION_ARITH_OVERFLOW` | O(1) |
| `Duration::from_secs_f64(f64)` / `from_secs_f32(f32)` | `Result[Duration, TimeError]` | `ERR_TIME_DURATION_INVALID_FLOAT` (negative, NaN, or overflow) | O(1) |
| `as_secs()` / `subsec_nanos()` / `subsec_micros()` / `subsec_millis()` | `u64` / `u32` | none | O(1) |
| `as_millis_u128()` / `as_micros_u128()` / `as_nanos_u128()` | `u128` | none (lossless) | O(1) |
| `as_secs_f64()` / `as_secs_f32()` | `f64` / `f32` | none (rounding to nearest-even) | O(1) |
| `checked_add(Duration)` / `checked_sub(Duration)` | `Option[Duration]` | `None` on overflow/underflow | O(1) |
| `saturating_add(Duration)` / `saturating_sub(Duration)` | `Duration` | none | O(1) |
| `mul_u32(u32)` / `div_u32(u32)` | `Result[Duration, TimeError]` | `ERR_TIME_DURATION_ARITH_OVERFLOW` (overflow / divide by zero) | O(1) |
| `mul_f64(f64)` / `div_f64(f64)` | `Result[Duration, TimeError]` | `ERR_TIME_DURATION_INVALID_FLOAT` | O(1) |
| `div_duration_f64(Duration)` | `f64` | none (`+inf` for zero divisor) | O(1) |
| `is_zero()` | `bool` | none | O(1) |
| `abs_diff(Duration)` | `Duration` | none | O(1) |
| `round_to(Duration unit)` / `floor_to` / `ceil_to` | `Duration` | none (`unit` zero returns `$cslf`) | O(1) |
| operators `+` `-` `*` `/` | `Duration` | `$panic` on overflow/underflow (as Rust); use `checked_*`/`saturating_*` for total forms | O(1) |
| `to_signed()` | `Result[SignedDuration, TimeError]` | `ERR_TIME_DURATION_ARITH_OVERFLOW` above `i64::MAX` secs | O(1) |
| `Duration::parse(str)` / `to_string_human()` | `Result[Duration, TimeError]` / `string` | `ERR_TIME_PARSE_MISMATCH` | O(n) |

- **Invariant**: `nanos < 1_000_000_000` always; every constructor normalises carry from nanoseconds into seconds.
- **Ordering**: `Duration` is totally ordered (`$cmp`), hashable and `Copy` (16 bytes, register-passed).
- The existing `as_nanos()` returns `u64` and therefore saturates at roughly 584 years; use `as_nanos_u128()` for lossless conversion.

```vetra
$struct: SignedDuration {                          # signed amounts for differences; sign applies to both fields (they always have the same sign)
    $field: i64 secs;
    $field: i32 nanos;                             # -999_999_999..=999_999_999
}

$impl: SignedDuration {
    $fn:"from_secs"(i64 s) -> SignedDuration;
    $fn:"from_nanos_i128"(i128 ns) -> Result[SignedDuration, TimeError];
    $fn:"as_nanos_i128"() -> i128;
    $fn:"abs"() -> SignedDuration;
    $fn:"neg"() -> SignedDuration;
    $fn:"signum"() -> i8;
    $fn:"checked_add"(SignedDuration o) -> Option[SignedDuration];
    $fn:"checked_sub"(SignedDuration o) -> Option[SignedDuration];
    $fn:"to_unsigned"() -> Result[Duration, TimeError];            # ERR_TIME_DURATION_ARITH_OVERFLOW for negative values
    $fn:"as_secs_f64"() -> f64;
}
```

- `TimeError` is the band-mapped enum defined in Section 7.6 (it replaces the earlier `{code, error_id, message}` struct).

## 7.3 `Instant` Full Signature Table

| Signature | Returns | Errors | Notes |
| :--- | :--- | :--- | :--- |
| `Instant::now()` | `Instant` | none | Backed by `SteadyClock`; never decreases across threads (global fence-ordered `RDTSCP`) |
| `elapsed()` | `Duration` | none | `now() - $cslf`, saturating at zero |
| `duration_since(&Instant)` | `Duration` | none | Saturates to zero if `earlier` is later (Rust >= 1.60 semantics) |
| `checked_duration_since(&Instant)` | `Option[Duration]` | `None` if `earlier` is later | |
| `checked_add(Duration)` / `checked_sub(Duration)` | `Option[Instant]` | `None` on overflow | |
| `saturating_duration_since(&Instant)` | `Duration` | none | |
| `signed_duration_since(&Instant)` | `SignedDuration` | none | exact signed difference |
| `Instant::from_raw_nanos(u64)` / `raw_nanos()` | `Instant` / `u64` | none | for serialisation within one boot only |

## 7.4 Sleeping, Deadlines & Timeouts

```vetra
$fn:"sleep_until"(Instant deadline, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, TimeError]];   # ASYNC; absolute-deadline sleep; immune to cumulative drift
$fn:"sleep_precise"(Duration d, Option[CancelToken] cancel <- Option::None) -> $handle[Result[$void, TimeError]];       # ASYNC: sleeps to ~50 us before the deadline, then spins the remainder on the caller (COMPUTE tail)
$fn:"yield_now"() -> $void;                                   # COMPUTE: `$yield`: relinquish the scheduler quantum (never a SYNC-GATE)

$struct: Deadline {
    $field: Instant at;
    $fn:"after"(Duration d) -> Deadline;
    $fn:"at"(Instant t) -> Deadline;
    $fn:"none"() -> Deadline;                                 # never expires (at = Instant::max)
    $fn:"expired"() -> bool;
    $fn:"is_expired"() -> bool;                               # alias of expired(), name used by the language manual Section 15.2
    $fn:"remaining"() -> Duration;                            # zero once expired
    $fn:"min"(&Deadline other) -> Deadline;                   # the tighter of two deadlines
}

$fn:"timeout_handle"[T]($handle[T] h, Duration d, Option[CancelToken] cancel <- Option::None) -> $handle[Result[T, TimeError]];   # ASYNC: completes with ERR_TIME_TIMED_OUT when `d` elapses first; the underlying handle keeps running unless cancelled (language reference `JoinError::TimedOut`, R2-A3-19)
```

- **Rule**: loops that wake periodically MUST use `sleep_until(next += period)` rather than `sleep(period)` to avoid drift accumulation (analogue: Go `time.Ticker`, Java `ScheduledExecutorService.scheduleAtFixedRate`).
- `sleep(Duration)` completes early only when the supplied `CancelToken` is cancelled (`ERR_TIME_CANCELLED`, surfaced as `CancelledError`); it never wakes early spuriously and never oversleeps by more than the timer-wheel tick (`default 1 ms`; `sleep_precise` reaches `~50 us`).
- `sleep(Duration::zero())` is `yield_now()`. `Deadline` and `CancelToken` implement the trailing `deadline`/`cancel` convention used by every blocking-looking `$std::*` API (`R2-A1-*`/`GAP-SD-04`).
- **Cost**: each pending sleep is one intrusive timer-wheel node (`48` bytes) owned by the `$tc`; arming `O(1)`, cancelling `O(1)`.

## 7.5 Calendar, Formatting & Parsing (quick reference)

| API | Description | Analogue |
| :--- | :--- | :--- |
| `DateTimeUtc.to_rfc3339()` | `2026-11-12T19:42:26.000000000Z` | Rust `chrono::DateTime::to_rfc3339`, Java `Instant.toString` |
| `DateTimeUtc.format(string pattern)` | strftime-style pattern (Section 5.6) -> `Result[string, TimeError]` (`ERR_TIME_FORMAT_UNKNOWN_SPECIFIER` on unknown specifier) | C `strftime`, Python `datetime.strftime` |
| `DateTimeUtc.parse(string text, string pattern)` | `Result[DateTimeUtc, TimeError]` (`ERR_TIME_PARSE_MISMATCH` on mismatch) | Python `strptime` |
| `DateTimeUtc.weekday()` / `ordinal_day()` / `is_leap_year()` | `Weekday` / `u16` / `bool` | C `tm_wday`, `tm_yday` |
| `DateTimeUtc.add_days(i64)` / `add_months(i32)` | `DateTimeUtc` (month overflow clamps to end of month) | Java `plusMonths` |
| `DateTimeUtc.to_unix_nanos()` | `i64` | Python `datetime.timestamp` |
| `DateTimeUtc.to_system_time()` / `from_system_time(&SystemTime)` | `SystemTime` / `DateTimeUtc` | Rust `From<SystemTime> for DateTime<Utc>` |
| `DateTimeUtc.to_zoned(&TimeZone)` | `ZonedDateTime` | Java `atZone`, Python `astimezone` |

## 7.6 Error Codes (`TimeError`, `ERR_TIME_001`-`ERR_TIME_008` and extensions)

All errors of `$std::time` are the band-mapped enum `TimeError` (band `E13920..E13939`, core-std tail block; registry request `R2-C1-01`). The legacy ordinal ids `ERR_TIME_001`..`ERR_TIME_008` are documented aliases (symbolic ordinal ids are names, never numeric codes: registry Section 8.9). Because `TimeError` is a plain `$enum`, it is allocation-free; context (`format` offending specifier, parse position) is reported through `TimeErrorDetail` when requested with `*_detailed` variants.

```vetra
@error_band("E13920..E13939")
$enum: TimeError : uint16 {
    ERR_TIME_TSC_NOT_INVARIANT        = 13920,   # legacy ERR_TIME_001
    ERR_TIME_CLOCK_UNAVAILABLE        = 13921,   # legacy ERR_TIME_002
    ERR_TIME_DURATION_INVALID_FLOAT   = 13922,   # legacy ERR_TIME_003
    ERR_TIME_DURATION_ARITH_OVERFLOW  = 13923,   # legacy ERR_TIME_004
    ERR_TIME_FORMAT_UNKNOWN_SPECIFIER = 13924,   # legacy ERR_TIME_005
    ERR_TIME_PARSE_MISMATCH           = 13925,   # legacy ERR_TIME_006
    ERR_TIME_DATETIME_OUT_OF_RANGE    = 13926,   # legacy ERR_TIME_007
    ERR_TIME_TZ_OFFSET_INVALID        = 13927,   # legacy ERR_TIME_008
    ERR_TIME_TZ_UNKNOWN               = 13928,
    ERR_TIME_TZ_DATA_CORRUPT          = 13929,
    ERR_TIME_LOCAL_NONEXISTENT        = 13930,
    ERR_TIME_LOCAL_AMBIGUOUS          = 13931,
    ERR_TIME_CLOCK_WENT_BACKWARDS     = 13932,
    ERR_TIME_TIMED_OUT                = 13933,
    ERR_TIME_CANCELLED                = 13934,
    ERR_TIME_PERMISSION_DENIED        = 13935,   # setting a clock without CAP_SYS_TIME
    ERR_TIME_TIMER_CAPACITY           = 13936,   # timer wheel / delay queue full
    ERR_TIME_LEAP_TABLE_EXPIRED       = 13937,
    ERR_TIME_CALENDAR_FIELD_INVALID   = 13938
}
```

| Legacy id | Name | Trigger |
| :--- | :--- | :--- |
| `ERR_TIME_001` | `ERR_TIME_TSC_NOT_INVARIANT` | CPU lacks invariant TSC; `calibrate_tsc_frequency` falls back to the OS clock |
| `ERR_TIME_002` | `ERR_TIME_CLOCK_UNAVAILABLE` | Requested clock not exposed by the platform |
| `ERR_TIME_003` | `ERR_TIME_DURATION_INVALID_FLOAT` | negative / NaN / overflowing seconds |
| `ERR_TIME_004` | `ERR_TIME_DURATION_ARITH_OVERFLOW` | multiplication or division failure |
| `ERR_TIME_005` | `ERR_TIME_FORMAT_UNKNOWN_SPECIFIER` | bad `format` pattern |
| `ERR_TIME_006` | `ERR_TIME_PARSE_MISMATCH` | input does not match pattern |
| `ERR_TIME_007` | `ERR_TIME_DATETIME_OUT_OF_RANGE` | year outside `[-262143, 262142]` or invalid month/day/hour |
| `ERR_TIME_008` | `ERR_TIME_TZ_OFFSET_INVALID` | `offset_minutes` outside `[-1439, 1439]` |
| - | `ERR_TIME_TZ_UNKNOWN` | IANA name not in the database |
| - | `ERR_TIME_TZ_DATA_CORRUPT` | TZif header/count mismatch, non-monotonic transitions, bad POSIX footer |
| - | `ERR_TIME_LOCAL_NONEXISTENT` | `Disambiguation::Reject` and the local time falls in a DST gap |
| - | `ERR_TIME_LOCAL_AMBIGUOUS` | `Disambiguation::Reject` and the local time occurs twice |
| - | `ERR_TIME_CLOCK_WENT_BACKWARDS` | `SystemTime::duration_since` with `earlier > $cslf` (wall clock stepped back) |
| - | `ERR_TIME_TIMED_OUT` | `timeout_handle` or a `Deadline`-bound wait expired (maps to `TimeoutError`) |
| - | `ERR_TIME_CANCELLED` | `CancelToken` fired during a sleep/tick (maps to `CancelledError`) |
| - | `ERR_TIME_PERMISSION_DENIED` | `set_system_time`/PTP adjust without privilege |
| - | `ERR_TIME_TIMER_CAPACITY` | wheel/queue at configured capacity |
| - | `ERR_TIME_LEAP_TABLE_EXPIRED` | `LeapSecondTable` expiry timestamp passed while converting a future UTC instant (Section 9.3) |
| - | `ERR_TIME_CALENDAR_FIELD_INVALID` | field outside its calendar range (`month = 13`, `hour = 24`, `second = 61`) |

## 7.7 Thread-Safety & Memory Ownership

- All clock reads are **wait-free and thread-safe**; no allocation occurs.
- `Duration`, `SignedDuration`, `Instant`, `SystemTime`, `Deadline`, `CpuCycles`, `TimeZoneOffset`, `Date`, `TimeOfDay`, `CivilDateTime`, `OffsetDateTime`, `Period`, `TscSnapshot` are plain-old-data `Copy` values with no ownership.
- `ZonedDateTime` holds a `Shared` handle to its `TimeZone` (atomic reference count, `Send + Sync`).
- `DateTimeUtc.to_iso8601`, `format` return **owned** `string` values allocated from the caller's current `$std::mem` allocator.
- `HierarchicalTimerWheel` is **not** internally synchronised: `Send` but not `Sync`. Wrap in `$std::sync::Mutex` or drive from a single owning `$routine`. `DelayQueue[T]` and `Interval` are the `Sync` wrappers used by general code (the `$tc` owns one wheel per worker).
- `TzDatabase`/`TimeZone` are immutable after load: `Send + Sync`; `TimeZone::offset_at` is lock-free.

## 7.8 Platform Notes

| Platform | `SteadyClock` source | Suspend behaviour | Notes |
| :--- | :--- | :--- | :--- |
| Linux x86_64 | `CLOCK_MONOTONIC` / invariant `RDTSCP` | stops during suspend (use `CLOCK_BOOTTIME` via `BootClock`) | vDSO call ~ 20 ns |
| Linux aarch64 | `CNTVCT_EL0` | stops | frequency from `CNTFRQ_EL0` |
| macOS | `mach_continuous_time` | continues | `BootClock` same; `mach_absolute_time` (stops) is `MonotonicRawClock` |
| Windows | `QueryPerformanceCounter` | continues | `SystemClock` via `GetSystemTimePreciseAsFileTime` (100 ns units, epoch 1601); timer resolution via `NtSetTimerResolution`/`timeBeginPeriod(1)` only when `sleep_precise` is used |
| FreeBSD | `CLOCK_MONOTONIC_PRECISE` | stops | `CLOCK_UPTIME` = `MonotonicRawClock` |
| Bare-metal / `$baremetal` profile | `RDTSC`/`CNTVCT_EL0` only, no `SystemClock` unless an RTC driver is bound | n/a | `SystemClock.now_ns` returns `Err(ERR_TIME_CLOCK_UNAVAILABLE)` |

## 7.9 Performance Notes

- `Instant::now()` ~ 8-25 ns on x86_64 with invariant TSC; batch measurements using `$std::time::cycle::read_tsc` and convert once at the end.
- Prefer `Instant` over `DateTimeUtc` for interval measurement; calendar conversion costs ~ 60-120 ns (civil-from-days algorithm, branch-free).
- Avoid `spin_wait_ns` above 100 us; use `sleep_precise`.
- Time-zone lookup: `~40-100 ns` (cached year) / `~200-400 ns` (binary search); formatting an RFC 3339 timestamp `~150 ns`, parsing `~200 ns` (hand-written fixed-position fast path).
- Timer wheel: schedule/cancel `O(1)` (~15 ns), per-tick work proportional to expired timers plus one cascade bucket.

## 7.10 Testing & Benchmark Guidance

- Inject a `MockClock` (implements `$Clock`) with `advance(Duration)` so time-dependent logic is deterministic. `$std::time::testing::pause()` freezes the `$tc` timer wheel (all `sleep`/`Interval` wake only on `advance`), `auto_advance` jumps to the next pending timer when all routines are idle (tokio `start_paused`).
- Benchmark clock overhead by calling `Instant::now()` in a 1 000 000-iteration loop and dividing the total elapsed `CpuCycles`.
- Property tests: `a.checked_add(b).unwrap().checked_sub(b) == Some(a)`; `Duration::from_secs_f64(d.as_secs_f64())` round-trips within 1 ns for `d < 2^53 ns`; `Date::from_unix_days(d.to_unix_days()) == d` over the full range; `format -> parse` round-trip for every RFC 3339 value; DST property: for every transition in the bundled database, `offset_at(at - 1ns) != offset_at(at)` and `resolve_local` of the gap start returns `Reject` error.
- Fuzz: `$fuzz: "parse_rfc3339"` must never panic and must reject all non-conforming strings; `$fuzz: "tzif"` feeds random bytes to the TZif parser (`ERR_TIME_TZ_DATA_CORRUPT`, no out-of-bounds read).

```vetra
$struct: MockClock {
    $field: u64 current_ns;
    $fn:"advance"(Duration d) -> $void { $cslf.current_ns <- $cslf.current_ns + d.as_nanos(); }
    $fn:"now_ns"() -> u64 { $ret $cslf.current_ns; }
    $fn:"resolution_ns"() -> u64 { $ret 1u; }
    $fn:"is_monotonic"() -> bool { $ret true; }
}

$test: "duration_arithmetic_invariants" {
    $var: Duration a <- Duration::from_millis(1500u);
    assert_eq(a.as_secs(), 1u);
    assert_eq(a.subsec_nanos(), 500_000_000u);
    assert_eq(a.checked_sub(Duration::from_secs(2u)), Option::None);
    assert_eq(Duration::from_secs_f64(-1.0), Err(TimeError::ERR_TIME_DURATION_INVALID_FLOAT));
}

$test: "civil_roundtrip_and_leap_rules" {
    $var: Date d <- Date::from_ymd(2024, 2u8, 29u8).unwrap();
    assert_true(d.is_leap_year());
    assert_eq(d.add_years(1).unwrap(), Date::from_ymd(2025, 2u8, 28u8).unwrap());
    assert_eq(Date::from_ymd(1970, 1u8, 31u8).unwrap().add_months(1).unwrap(), Date::from_ymd(1970, 2u8, 28u8).unwrap());
    assert_eq(Date::from_ymd(1970, 1u8, 1u8).unwrap().to_unix_days(), 0);
    assert_eq(Date::from_ymd(2021, 1u8, 1u8).unwrap().weekday(), Weekday::Friday);
    assert_eq(Date::from_ymd(2020, 12u8, 31u8).unwrap().iso_week(), (2020, 53u8));
}

$test: "dst_gap_and_overlap" {
    $var: TimeZone berlin <- TimeZone::named("Europe/Berlin").unwrap();
    $var: CivilDateTime gap <- CivilDateTime::new(Date::from_ymd(2026, 3u8, 29u8).unwrap(), TimeOfDay::from_hms_nano(2u8, 30u8, 0u8, 0u32).unwrap());
    assert_eq(berlin.resolve_local(&gap, Disambiguation::Reject), Err(TimeError::ERR_TIME_LOCAL_NONEXISTENT));
    assert_true(berlin.resolve_local(&gap, Disambiguation::Compatible).is_ok());      # 03:30 CEST
    $var: CivilDateTime overlap <- CivilDateTime::new(Date::from_ymd(2026, 10u8, 25u8).unwrap(), TimeOfDay::from_hms_nano(2u8, 30u8, 0u8, 0u32).unwrap());
    assert_eq(berlin.resolve_local(&overlap, Disambiguation::Reject), Err(TimeError::ERR_TIME_LOCAL_AMBIGUOUS));
}

$bench: "instant_now"(iterations: 10_000_000, warmup: 100_000) {
    $std::bench::black_box(Instant::now());
}

$bench: "date_from_unix_days"(iterations: 10_000_000, warmup: 100_000) {
    $std::bench::black_box(Date::from_unix_days(19_700).unwrap());
}
```

---

# 8. TIMER WHEEL, INTERVALS, TIMEOUTS & DELAY QUEUES (`$std::time::timer`)

## 8.1 `HierarchicalTimerWheel` (full API)

A hashed hierarchical timing wheel (Varghese & Lauck): `wheel_levels` levels of `64` slots; level `L` has slot width `tick_resolution_ns * 64^L`; a timer is placed in the lowest level whose range contains its remaining delay and cascades down as time advances. Linux `timer_list` uses the same structure (8 levels x 64 slots, `HZ=1000`).

```vetra
$impl: HierarchicalTimerWheel {
    $fn:"with_levels"(u64 tick_resolution_ns, u32 levels) -> Result[HierarchicalTimerWheel, TimeError];   # levels 1..=11; range = tick * 64^levels
    $fn:"schedule_at"(Instant when, u64 task_token) -> Result[u64, TimeError];                         # returns a cancel handle; ERR_TIME_TIMER_CAPACITY
    $fn:"cancel"(u64 handle) -> bool;                                                       # O(1) via intrusive doubly linked list
    $fn:"reschedule"(u64 handle, Duration new_delay) -> bool;
    $fn:"next_expiry"() -> Option[Instant];                                                       # lower bound; used to program the one-shot hardware timer
    $fn:"len"() -> u64;
    $fn:"clear"() -> $list[u64];
}
```

- `new(tick_resolution_ns)` defaults to `6` levels (range `tick * 64^6`; `~2.18 years` at `1 ms`). `schedule_after`: `O(1)`; timers beyond the top-level range go to an overflow list re-examined at each top-level rotation.
- `advance_to(now)`: processes every tick between `current_tick_ns` and `now`; each tick visits one slot of level 0 (expiring its timers) and, when the level-0 index wraps, cascades one slot of level 1 down (and so on). Amortised `O(1)` per timer, worst-case one cascade of `O(64)` timers per level per rotation. A `now` earlier than `current_tick_ns` is ignored (monotonic input required).
- Timers fire **no earlier than** their deadline and no later than deadline + one tick (`tick_resolution_ns`), at levels above 0 the rounding is absorbed by the cascade (no coarse-level timer fires late: it is re-inserted at a finer level before expiry).
- Memory: `64 * levels` slot heads (`8` bytes each, `~3 KiB` for 6 levels) plus `32`-byte timer nodes from a slab; zero allocation on the hot path.
- Hardware integration: the `$tc` programs the next one-shot via `TimerInterrupt` / TSC-deadline to `next_expiry()`; a periodic tick is only used while timers are within one tick (tickless idle, Linux `NO_HZ`).
- The `tsc_timer_wheel_pipeline` (`$pl`, Section 5) models the sample/cascade stages: stage 1 latches `RDTSCP`, stage 2 expires buckets.

## 8.2 `Interval`, `MissedTickBehavior`, `Stopwatch`

```vetra
$enum: MissedTickBehavior : u8 {
    Burst = 0,    # fire immediately for every missed tick until caught up (default for `$std::time`, tokio default)
    Delay = 1,    # next tick is `period` after the late tick completed (drifts)
    Skip  = 2     # skip missed ticks, resume on the original schedule's next multiple
}

$class: "Interval" {
    $fn:"new"(Duration period, MissedTickBehavior behaviour <- MissedTickBehavior::Burst) -> Result[Interval, TimeError];    # period must be > 0
    $fn:"starting_at"(Instant first, Duration period, MissedTickBehavior b) -> Result[Interval, TimeError];
    $fn:"tick"(Option[CancelToken] cancel <- Option::None) -> $handle[Result[Instant, TimeError]];              # ASYNC: completes at the next scheduled tick; the first tick is immediate
    $fn:"reset"() -> $void;                                                                                       # next tick one period from now
    $fn:"period"() -> Duration;
}

$struct: Stopwatch {
    $field: Instant started;
    $field: Duration accumulated;
    $field: bool running;
    $fn:"start"() -> Stopwatch;
    $fn:"stop"() -> Duration;
    $fn:"resume"() -> $void;
    $fn:"elapsed"() -> Duration;
    $fn:"lap"() -> Duration;
}
```

- `Interval` schedules from the *intended* tick time (`start + n*period`), not from completion time, so it is drift-free (Go `time.Ticker`, tokio `interval`; unlike Python `threading.Timer` chains).
- `Stopwatch` is `COMPUTE`; it reads `SteadyClock` only.

## 8.3 `DelayQueue[T]`

```vetra
$class: "DelayQueue"[T] {
    $fn:"new"() -> DelayQueue[T];
    $fn:"insert"(T value, Duration delay) -> DelayKey;                 # O(log n) heap; or O(1) when backed by the wheel (DelayQueue::with_wheel)
    $fn:"insert_at"(T value, Instant when) -> DelayKey;
    $fn:"remove"(DelayKey key) -> Option[T];
    $fn:"reset"(DelayKey key, Duration delay) -> bool;
    $fn:"next"(Option[CancelToken] cancel <- Option::None) -> $handle[Option[T]];   # ASYNC: yields the next expired element, None when empty
    $fn:"len"() -> u64;
    $fn:"peek_deadline"() -> Option[Instant];
}
```

---

# 9. CLOCK DISCIPLINE (NTP/PTP), LEAP SECONDS & CLOCK BRIDGING (`$std::time::discipline`)

## 9.1 PTP Hardware Clocks and Discipline

```vetra
$class: "PtpClock" {
    $fn:"open"(str device_path) -> $handle[Result[PtpClock, TimeError]];                       # ASYNC (/dev/ptpN, Linux `PTP_CLOCK_GETCAPS`); ERR_TIME_PERMISSION_DENIED / CLOCK_UNAVAILABLE
    $fn:"now"() -> SystemTime;                                                              # COMPUTE: `clock_gettime(FD_TO_CLOCKID(fd))`
    $fn:"cross_timestamp"() -> Result[(SystemTime, SystemTime), TimeError];               # (system, device) pair via PTP_SYS_OFFSET_PRECISE / EXTENDED
    $fn:"adjust_frequency_ppb"(i64 ppb) -> $handle[Result[$void, TimeError]];           # ASYNC; clamps to the device `max_adj`
    $fn:"step"(SignedDuration offset) -> $handle[Result[$void, TimeError]];
    $fn:"capabilities"() -> PtpCaps;                                                        # max_adj, n_alarm, n_ext_ts, n_per_out, pps
}

$class: "ClockDiscipline" {
    $fn:"new"(DisciplineConfig cfg) -> ClockDiscipline;
    $fn:"observe"(SignedDuration offset_from_reference, Duration path_delay) -> DisciplineAction;   # PLL/FLL step: returns Slew(ppb) | Step(SignedDuration) | Hold
    $fn:"state"() -> DisciplineState;
}

$enum: DisciplineState : u8 { Unsynchronised = 0, Acquiring = 1, Locked = 2, Holdover = 3 }
```

- **IEEE 1588**: `offsetFromMaster = ((t2 - t1) - (t4 - t3)) / 2`, `meanPathDelay = ((t2 - t1) + (t4 - t3)) / 2` (symmetric-path assumption); hardware timestamping (`SO_TIMESTAMPING`, `PHC`) gives sub-microsecond accuracy, software timestamps `~10-100 us`.
- **Policy**: offsets above `128 ms` are **stepped**; smaller offsets are **slewed** by `adjust_frequency_ppb` bounded to `+-500 ppm` (Linux `adjtimex` limit `MAXFREQ`); `Locked` when the 8-sample moving RMS offset is `< 1 us` (PTP) / `< 1 ms` (NTP). The `highres_timer_fsm` transitions to `$state_timer_ntp_disciplined` while `Locked` (guard `ptp_sync_locked`).
- **Slew-free views**: `SteadyClock`/`MonotonicRawClock` are never affected by discipline; `SystemClock` is. Steps never run `SteadyClock` backwards.
- **Privilege**: stepping/adjusting needs `CAP_SYS_TIME` (Linux) / `SeSystemtimePrivilege` (Windows); otherwise `ERR_TIME_PERMISSION_DENIED`.
- Execution class: reads `COMPUTE`; adjustments `ASYNC` (syscalls run on the blocking pool).

## 9.2 System Time Setting

```vetra
$fn:"set_system_time"(SystemTime t) -> $handle[Result[$void, TimeError]];                       # ASYNC; clock_settime(CLOCK_REALTIME)
$fn:"adjust_system_time"(SignedDuration delta, Option[i64] freq_ppb) -> $handle[Result[$void, TimeError]];   # adjtimex(ADJ_OFFSET | ADJ_FREQUENCY)
```

## 9.3 Leap Seconds, UTC vs TAI vs GPS

- **POSIX time** (`SystemTime`) is UTC *without* leap seconds: during a leap second the POSIX value repeats (or the OS slews: Google/AWS "leap smear" over 24 h). `UtcClock` (C++20 `utc_clock`) counts leap seconds explicitly: `UtcWithLeap { SystemTime posix; bool in_leap_second }` and formats `23:59:60`.
- **Offsets**: `TAI = UTC + 37 s` since `2017-01-01`; `GPS = TAI - 19 s` (epoch `1980-01-06T00:00:00Z`); Linux `CLOCK_TAI` requires the kernel TAI offset be set (by `adjtimex(ADJ_TAI)`/`chrony`/`ntpd`), otherwise it equals `CLOCK_REALTIME` (`ERR_TIME_CLOCK_UNAVAILABLE` is not raised; `TaiClock::is_calibrated()` reports it).
- **Leap table**: `LeapSecondTable { entries: [(SystemTime when, i16 tai_minus_utc)], expires: SystemTime }` loaded from `leap-seconds.list` (IERS/IETF, NTP-epoch `1900-01-01` timestamps; convert by subtracting `2208988800`), TZif `right/` files or the kernel. A conversion of an instant after `expires` returns `ERR_TIME_LEAP_TABLE_EXPIRED` instead of silently assuming no leap second. No leap second has been inserted since `2016-12-31`; CGPM Resolution 4 (2022) plans to discontinue leap seconds by `2035`.
- `to_tai(&SystemTime) -> Result[SystemTime, TimeError]`, `from_tai`, `to_gps`, `from_gps` are `COMPUTE` table lookups (`O(log n)`, 28 entries).

## 9.4 Clock Bridging (`clock_cast`)

```vetra
$fn:"clock_cast"[From, To](&TimePointNs t) -> Result[TimePointNs, TimeError];     # C++20 clock_cast: SystemClock <-> UtcClock <-> TaiClock <-> GpsClock; steady <-> system by sampling both clocks
$fn:"steady_to_system"(Instant i) -> SystemTime;                                  # best-effort: now_system - (now_steady - i); error grows with wall-clock steps
```

## 9.5 Supporting Types

```vetra
$enum: ClockId : u8 { Realtime = 0, Monotonic = 1, ProcessCpu = 2, ThreadCpu = 3, MonotonicRaw = 4, RealtimeCoarse = 5, MonotonicCoarse = 6, Boottime = 7, Tai = 11 }   # Linux clock ids; other platforms map the nearest equivalent

$struct: TimePointNs { $field: i128 ns_since_epoch; $field: ClockId clock; }          # typed point used by clock_cast; epoch per clock (Section 7.1)
$struct: UtcWithLeap { $field: SystemTime posix; $field: bool in_leap_second; }
$struct: DelayKey    { $field: u64 slot; $field: u64 generation; }                     # generation defeats stale-key reuse (ABA)
$struct: PtpCaps     { $field: i32 max_adj_ppb; $field: i32 n_alarm; $field: i32 n_ext_ts; $field: i32 n_per_out; $field: bool pps; $field: bool cross_timestamping; }
$struct: DisciplineConfig { $field: Duration step_threshold <- Duration::from_millis(128u); $field: i64 max_slew_ppb <- 500000; $field: u32 lock_window <- 8u; $field: Duration lock_rms <- Duration::from_micros(1u); }

$enum: DisciplineAction {
    Slew(i64),                    # frequency adjustment in ppb
    Step(SignedDuration),
    Hold
}

$class: "LeapSecondTable" {
    $fn:"load_file"(str path) -> $handle[Result[LeapSecondTable, TimeError]];             # IERS/IETF leap-seconds.list
    $fn:"from_kernel"() -> Result[LeapSecondTable, TimeError];                            # adjtimex TAI offset (current value only)
    $fn:"tai_minus_utc"(&SystemTime t) -> Result[i16, TimeError];                  # ERR_TIME_LEAP_TABLE_EXPIRED past `expires`
    $fn:"expires"() -> SystemTime;
    $fn:"to_tai"(&SystemTime t) -> Result[SystemTime, TimeError];
    $fn:"from_tai"(&SystemTime t) -> Result[SystemTime, TimeError];
}
```

`Locale` (formatting) is the `$std::fmt::locale::Locale` handle of [`std-strings-and-format-library.md`](std-strings-and-format-library.md); `ErrorCode`/`AnyError` bridges to `TimeError` are in [`std-errors-and-exceptions-library.md`](std-errors-and-exceptions-library.md) (`TimeError` implements `Error`, `is_transient() == false` except `ERR_TIME_TIMER_CAPACITY` and `ERR_TIME_CLOCK_UNAVAILABLE`).

---

# 10. CROSS-LANGUAGE MAPPING & MIGRATION

| Concept | C | C++ | Python | Rust | Java | Vetra |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Monotonic instant | `clock_gettime(CLOCK_MONOTONIC)` | `steady_clock::now` | `time.monotonic_ns` | `Instant::now` | `System.nanoTime` | `Instant::now()` |
| Wall clock | `time`, `clock_gettime(REALTIME)` | `system_clock::now` | `time.time_ns` | `SystemTime::now` | `Instant.now` | `SystemTime::now()` / `SystemClock.now_ns()` |
| Duration | `struct timespec` | `chrono::duration` | `timedelta` | `Duration` | `java.time.Duration` | `Duration` / `SignedDuration` |
| Sleep | `nanosleep` | `this_thread::sleep_for` | `time.sleep` | `thread::sleep` | `Thread.sleep` | `await sleep(d)` (ASYNC) |
| Cycle counter | `__rdtsc` | `__rdtsc` | - | `core::arch::x86_64::_rdtsc` | - | `read_tsc` |
| Formatting | `strftime` | `std::format("{:%F}")` | `strftime` | `chrono` (external) | `DateTimeFormatter` | `format_datetime` / `DateTimeUtc.format` |
| Civil date | `struct tm` | `year_month_day` | `datetime.date` | `chrono::NaiveDate`, `time::Date` | `LocalDate` | `Date` |
| Civil date-time | `struct tm` | `local_time<seconds>` | naive `datetime` | `NaiveDateTime` | `LocalDateTime` | `CivilDateTime` |
| Offset date-time | `struct tm` + `tm_gmtoff` | `sys_time` + offset | aware `datetime` + `timezone` | `DateTime<FixedOffset>` | `OffsetDateTime` | `OffsetDateTime` |
| Zoned date-time | `localtime_r` | `zoned_time` | `datetime` + `zoneinfo` | `chrono_tz`, `jiff::Zoned` | `ZonedDateTime` | `ZonedDateTime` |
| Calendar span | - | `years`/`months` durations | `dateutil.relativedelta` | `chrono::Months`, `jiff::Span` | `Period` | `Period` |
| Time zone db | `tzset`, `/usr/share/zoneinfo` | `tzdb` (C++20) | `zoneinfo` | `chrono-tz` | `ZoneRulesProvider` | `TzDatabase` / `TimeZone` |
| Parse RFC 3339 | none | `parse("%FT%T%Ez")` | `datetime.fromisoformat` | `DateTime::parse_from_rfc3339` | `OffsetDateTime.parse` | `parse_rfc3339` |
| Periodic timer | `timer_create` / `timerfd` | `asio::steady_timer` | `sched` / `asyncio.call_later` | `tokio::time::interval` | `ScheduledExecutorService` | `Interval` |
| Timeout wrapper | `poll(timeout)` | `future.wait_for` | `asyncio.wait_for` | `tokio::time::timeout` | `Future.get(timeout)` | `timeout_handle(h, d)` |
| Leap-second aware clock | none | `utc_clock` / `tai_clock` / `gps_clock` | none | none | none | `UtcClock` / `TaiClock` / `GpsClock` |
| Clock stepping/slewing | `clock_settime` / `adjtimex` | none | none | none | none | `set_system_time` / `adjust_system_time` / `ClockDiscipline` |

Not provided (with reason): **`time_t` as a 32-bit type** (always 64-bit seconds; Y2038-safe); **`clock()` CPU-time macros `CLOCKS_PER_SEC`** (use `ProcessCpuClock`); **Python `time.sleep` in the event loop** (all sleeping is async); **mutable global time-zone state (`tzset`, `TZ` rewriting)** (`TimeZone::system()` snapshots once; changes need an explicit reload); **`gmtime`/`localtime` static buffers** (value-returning, reentrant); **Java `Date`/`Calendar`/`SimpleDateFormat`** (legacy mutable API; `java.time` model only).

---

# 11. WORKED EXAMPLES

## 11.1 Drift-Free Periodic Task with Deadline

```vetra
at $env:$path::$default <- "std.time" get { "Instant", "Duration", "Deadline", "sleep_until" }

$async $fn:"run_every_10ms"(u32 iterations) -> $void {
    $var: Duration period <- Duration::from_millis(10u);
    $var: Instant next <- Instant::now();
    $var: u32 i <- 0u;
    while (i < iterations) {
        next <- next.checked_add(period).unwrap();
        await sleep_until(next, Option::None);
        $var: Duration late <- Instant::now().duration_since(&next);
        $std::io::println("tick {i} late by {late.as_micros()} us");
        i <- i + 1u;
    }
}
```

## 11.2 Scheduling Across a DST Transition

```vetra
$fn:"next_business_day_9am"(&ZonedDateTime now) -> Result[ZonedDateTime, TimeError] {
    $var: Date d <- now.local().date;
    $var: Date next <- d.add_days(1)?;
    while (next.weekday() == Weekday::Saturday || next.weekday() == Weekday::Sunday) {
        next <- next.add_days(1)?;
    }
    $var: CivilDateTime nine <- CivilDateTime::new(next, TimeOfDay::from_hms_nano(9u8, 0u8, 0u8, 0u32)?);
    # wall-clock 09:00 in the user's zone, whatever the offset is on that date
    $ret ZonedDateTime::from_local(&nine, &now.zone, Disambiguation::Compatible);
}
```

## 11.3 Interval With Cancellation and Timeout

```vetra
$async $fn:"heartbeat"(CancelToken cancel) -> Result[$void, TimeError] {
    $var: Interval iv <- Interval::new(Duration::from_secs(1u), MissedTickBehavior::Skip)?;
    while (!cancel.is_cancelled()) {
        match (await iv.tick(Option::Some(cancel.clone()))) {
            case Ok(t):  { $std::io::println("beat at {t.raw_nanos()}"); }
            case Err(TimeError::ERR_TIME_CANCELLED): { $ret Ok($void); }
            case Err(e): { $ret Err(e); }
        }
    }
    $ret Ok($void);
}

$async $fn:"fetch_with_budget"($handle[Bytes] pending) -> Result[Bytes, TimeError] {
    $ret await timeout_handle(pending, Duration::from_millis(250u), Option::None);
}
```

---

# ADDENDUM: PYTHON `datetime`, `zoneinfo`, `calendar`, `time`, `sched` PARITY (add-only)

Only names missing from the sections above are listed. Error names below are PENDING numbers in the existing `TimeError` family (registry owner assigns).

## A.1 datetime: `tzinfo`

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `tzinfo` | `$trait TzInfo` | abstract base; `$std::time::tz::TimeZone` implements it |
| `tzinfo.utcoffset(dt)` | `utc_offset(&CivilDateTime dt) -> Option[SignedDuration]` | `None` = naive |
| `tzinfo.dst(dt)` | `dst_offset(&CivilDateTime dt) -> Option[SignedDuration]` | |
| `tzinfo.tzname(dt)` | `tz_name(&CivilDateTime dt) -> Option[str]` | |
| `tzinfo.fromutc(dt)` | `from_utc(&CivilDateTime dt) -> Result[CivilDateTime, TimeError]` | default algorithm from offset+dst |

## A.2 zoneinfo

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `ZoneInfo(key)` | `ZoneInfo::new(str key) -> Result[ZoneInfo, TimeError]` | cached by key; `ERR_TIME_ZONE_NOT_FOUND` |
| `ZoneInfo.no_cache(key)` | `ZoneInfo::no_cache(str key)` | fresh instance |
| `ZoneInfo.from_file(fobj, key)` | `ZoneInfo::from_file(&Read f, Option[str] key)` | TZif |
| `ZoneInfo.clear_cache(only_keys)` | `ZoneInfo::clear_cache(Option[slice[str]] only_keys)` | |
| `ZoneInfo.key` | `$method: "key"() -> Option[str]` | |
| `utcoffset dst tzname fromutc` | via `TzInfo` | |
| `available_timezones()` | `available_timezones() -> $set[str]` | scans `TZPATH` plus bundled data |
| `TZPATH` | `$const TZPATH: slice[str]` | |
| `reset_tzpath(to)` | `reset_tzpath(Option[slice[str]] to) -> Result[void, TimeError]` | `ERR_TIME_BAD_TZPATH` for relative entries |
| `ZoneInfoNotFoundError` | `ERR_TIME_ZONE_NOT_FOUND` | a `LookupError` subclass in the exception tree |
| `InvalidTZPathWarning` | `Warning` subclass `InvalidTzPathWarning` | |

## A.3 calendar

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `MONDAY`..`SUNDAY`, `Day` | `Weekday` enum values | already section 5.1; `Day` is its alias |
| `JANUARY`..`DECEMBER`, `Month` | `Month` enum | alias |
| `mdays`, `day_name`, `day_abbr`, `month_name`, `month_abbr` | `$const` tables | locale override via `LocaleTextCalendar` |
| `isleap(year)` | `is_leap(int32 year) -> bool` | |
| `leapdays(y1, y2)` | `leap_days(int32 y1, int32 y2) -> int32` | |
| `weekday(y, m, d)` | `weekday_of(int32 y, uint8 m, uint8 d) -> Result[Weekday, TimeError]` | `ERR_TIME_BAD_MONTH` / `ERR_TIME_BAD_WEEKDAY` |
| `monthrange(y, m)` | `month_range(int32 y, uint8 m) -> Result[(Weekday, uint8), TimeError]` | first weekday, day count |
| `monthcalendar(y, m)` | `month_calendar(int32 y, uint8 m) -> Result[$list[[uint8; 7]], TimeError]` | zero for out-of-month |
| `setfirstweekday`, `firstweekday` | `set_first_weekday(Weekday)`, `first_weekday() -> Weekday` | process-wide default |
| `weekheader`, `format`, `formatstring`, `calendar`, `c`, `month`, `week`, `prcal`, `prmonth`, `prweek` | `week_header month_text year_text month_text_print ...` | text renderers over `TextCalendar` |
| `timegm(tuple)` | `time_gm(&CivilDateTime dt) -> int64` | |
| `Calendar(firstweekday)` | `Calendar` class | `iter_weekdays iter_month_dates iter_month_days iter_month_days_with_weekday iter_month_dates_full month_dates_calendar month_days_calendar month_days_with_weekday_calendar year_dates_calendar year_days_calendar year_days_with_weekday_calendar` (Python `iterweekdays itermonthdates itermonthdays itermonthdays2 itermonthdays3 itermonthdays4 monthdatescalendar monthdayscalendar monthdays2calendar yeardatescalendar yeardayscalendar yeardays2calendar`), property `first_weekday` |
| `TextCalendar` | class | `format_day format_weekday format_week_header format_month_name format_week format_month format_year print_week print_month print_year` |
| `HTMLCalendar` | class | same plus `format_year_page`, `css_classes`, `css_class_month_head`, `css_class_month`, `css_class_year`, `css_class_year_head`, `css_noday` |
| `LocaleTextCalendar`, `LocaleHTMLCalendar` | classes taking a locale name | std locale library |
| `IllegalMonthError`, `IllegalWeekdayError` | `ERR_TIME_BAD_MONTH`, `ERR_TIME_BAD_WEEKDAY` | |
| `main` CLI | out of scope | |

## A.4 time (module-level functions and constants)

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `process_time()`, `process_time_ns()` | `process_cpu_time() -> Duration`, `process_cpu_time_ns() -> uint64` | user+system CPU of the process |
| `thread_time()`, `thread_time_ns()` | `thread_cpu_time() -> Duration`, `thread_cpu_time_ns() -> uint64` | |
| `mktime(struct_time)` | `make_time(&CivilDateTime local) -> Result[int64, TimeError]` | local to epoch seconds; ambiguous/gap per fold rule |
| `get_clock_info(name)` | `get_clock_info(ClockName name) -> Result[ClockInfo, TimeError]` | `ClockName`: `Monotonic PerfCounter ProcessTime ThreadTime Time` |
| `struct_time` | `CivilDateTime` plus `gmt_offset`, `zone_name` accessors | |
| `altzone daylight timezone tzname` | `tz_alt_offset() tz_has_dst() tz_offset() tz_names()` | read local zone |
| `tzset()` | `tz_reload() -> void` | |
| `asctime ctime gmtime localtime strftime strptime sleep time time_ns monotonic monotonic_ns perf_counter perf_counter_ns` | existing clocks/format APIs | verified present |
| `clock_gettime clock_gettime_ns clock_settime clock_settime_ns clock_getres pthread_getcpuclockid` | `clock_get clock_get_ns clock_set clock_set_ns clock_resolution thread_cpu_clock_id` | `CLOCK_*` constants become `ClockId` enum; settime needs privilege (`ERR_TIME_PERMISSION`) |

`ClockInfo`: `$struct { str implementation; bool monotonic; bool adjustable; Option[float64] resolution; uint64 resolution_ns; }` (float field float gate; `resolution_ns` always set).

## A.5 sched

| Python | Vetra | Notes |
| :--- | :--- | :--- |
| `scheduler(timefunc, delayfunc)` | `Scheduler::new(Fn clock, Fn delay)` | defaults to monotonic clock and sleep |
| `.enter(delay, priority, action, argument)` | `enter(Duration delay, int32 priority, Fn action) -> EventHandle` | |
| `.enterabs(time, priority, action, argument)` | `enter_abs(Instant at, int32 priority, Fn action) -> EventHandle` | missing before |
| `.cancel(event)` | `cancel(EventHandle) -> Result[void, TimeError]` | `ERR_TIME_EVENT_NOT_FOUND` |
| `.empty() .run(blocking) .queue` | `is_empty() run(bool blocking) -> Option[Duration] queue() -> $list[SchedEvent]` | |
| `Event` | `SchedEvent { Instant time; int32 priority; uint64 sequence; Fn action }` | ordered by time, priority, sequence |

Tests: `month_range` known answers (including leap February), `is_leap` century rules, `month_calendar` shape, `available_timezones` includes `UTC`, `ZoneInfo` cache identity vs `no_cache`, `get_clock_info` fields, `enter_abs` ordering with priorities, `cancel` of a missing event.


## Additional source libraries: date time libs (add-only mapping rows)

Libraries of the same function that were not yet named in this document. Each maps to the existing public names of this module family; no new module is created.

| Source library | What it does | Vetra equivalent |
| :--- | :--- | :--- |
| `python-dateutil` | relative deltas, recurrence rules, parsing | `time` module `Period`, `add_months`, parsing functions; recurrence rules stub |
| `luxon` | immutable date time with zones for JavaScript | `time` module `ZonedDateTime` (zone database pending) |
| `dayjs` | small date library with plugins | `time` module formatting and arithmetic |
| `date-fns` | pure functions over dates | `time` module functions (`add_days`, `format`, differences) |
