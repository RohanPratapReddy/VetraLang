# Time module: interfaces and conventions

Facade `../time.vtra`, parts in this folder. Import `$import: $stdlib::time;` (compile with `--root stdlib=<vetra>/std/core/src`). Every part also imports on its own. Language level 1c. The only operating system access is the six intrinsics through the `io` module: there is no `clock_gettime`, `nanosleep` or `rdtsc`, so clocks read the Linux proc file system (`TimeBackend_native`). Calendar arithmetic is the one of the utilities module (`util_days_from_civil`, `util_civil_from_days`, `util_is_leap`, `util_days_in_month`, `util_weekday_from_days`), imported and not repeated.

## Spelling of the document surface

| Document spelling | Spelling here | Removal condition |
| :--- | :--- | :--- |
| `Duration { secs, nanos }` | `TimeDuration { secs, nanos }` (the name `Duration` is the rational period record of the utilities chrono bridge; one global name space); `SignedDuration { secs, nanos }` keeps its name | a module namespace (rung 4a) |
| `u128`, `i128` results (`as_nanos_u128`, `from_nanos_i128`, `to_unix_nanos`) | a pair of 64 bit words `(hi, lo)`, `hi` signed for `i128` | wide integers (rung 11) |
| `Result[T, TimeError]` | `int64`: 0 or a count, or the negated code `TIME_E_*` (`0 - 13925`); values through out parameters | payload enums and generics |
| `Option[T]` | status or `bool` plus out parameter | `Option` |
| `$trait Clock`, the clock structs | one `TimeBackend` record `{ctx, gettime, sleep}` and clock ids `CLOCK_*` | traits (rung 5a) |
| `Date.from_ymd(...)` and the other `$impl` methods | `Date_from_ymd(...)`, `Date_add_months(&Date, ...)` (type name, underscore, method) | classes, UFCS (rung 2b) |
| `DateTimeUtc`, `OffsetDateTime`, `ZonedDateTime`, `TimeZone` | records of the same field names; `ZonedDateTime.zone` is a `TimeZone` (UTC or fixed offset) | zone database |
| `$handle[...]`, `sleep(...).await` | `time_sleep(&TimeBackend, &TimeDuration)` blocks (polling the monotonic clock) | async rung (G8), nanosleep |
| `f64` conversions (`as_secs_f64`, `from_secs_f64`, `mul_f64`) | not provided | floats (rung 2f) |
| `format_datetime(&dt, pattern)` and relatives | `time_format_datetime`, `time_to_rfc3339`, `time_to_http_date`, `time_parse_*` with caller storage | owned strings |

## Clocks (clock.vtra)

| Clock id | Source | Resolution |
| :--- | :--- | :--- |
| `CLOCK_MONOTONIC`, `_RAW`, `_COARSE`, `CLOCK_BOOTTIME` | `/proc/uptime` | 10 ms |
| `CLOCK_REALTIME`, `_COARSE` | `/proc/stat` `btime` plus `/proc/uptime` | within 1 s of the true time, 10 ms steps |
| `CLOCK_PROCESS_CPUTIME_ID`, `CLOCK_THREAD_CPUTIME_ID` | `utime + stime` of `/proc/self/stat` and `/proc/thread-self/stat` in 10 ms ticks | 10 ms |
| `CLOCK_TAI` and others | not available: `TIME_E_CLOCK_UNAVAILABLE` | |

`time_sleep` polls the monotonic clock (three system calls per poll) and burns CPU while it waits; its precision is the clock resolution. A test backend (scripted clock and sleep) drives Instant, Deadline, Stopwatch and Interval deterministically; `time_parse_uptime`, `time_parse_btime` and `time_parse_cpu_ticks` are the pure parsers of the proc files.

## Rules visible to callers

* Calendar: proleptic Gregorian, years -262143 .. 262142, no leap seconds (`:60` is refused by every parser), weekdays ISO (Monday 1). `Date_add_months` clamps to the end of the month. `Period_between` follows Java `Period.between`.
* Formats: `%f` is nine digits of nanoseconds, `%.f` the shortest of 3, 6 or 9 digits (nothing for zero), `%Z` prints `UTC` for a zero offset and `+HH:MM` otherwise, C locale names only. RFC 3339 output uses `Z` for a zero offset and `-00:00` when `unknown_local` is set.
* Parsers are strict: the whole input must match, a weekday name must agree with the date, an offset is required for `time_parse_datetime` (except with `%s`, which is UTC), seconds default to zero only when the pattern has no seconds field. `time_parse_rfc2822` also accepts the obsolete zone names (`UT GMT EST EDT CST CDT MST MDT PST PDT`).
* Human durations: `month` is 2630016 s and `year` 31557600 s (humantime); fractions are refused; a bare number is seconds only when it is the whole text.
* Rounding of durations (`floor_to`, `ceil_to`, `round_to`) is exact on 128 bit counts; round is nearest with ties to even.
`floatdur` (level 6): `TimeDuration_from_secs_f64/f32`, `_as_secs_f64/f32`, `_mul_f64`, `_div_f64`, `_div_duration_f64`, `SignedDuration_as_secs_f64`; TIME_E_INVALID_FLOAT on bad input. The facade is level 6.
