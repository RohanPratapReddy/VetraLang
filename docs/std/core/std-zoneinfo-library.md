# IANA ZONE INFORMATION LIBRARY (::zoneinfo)

- **NOTE**: Covers Python `zoneinfo` (public constants, functions, classes only): `ZoneInfo`, `reset_tzpath`, `available_timezones`, `TZPATH`, `ZoneInfoNotFoundError`, `InvalidTZPathWarning`. Decision document: the module is built as a registered not-implemented stub with the mapping below fixed.
- **NOTE**: Snake_case, no dunder names. Reference implementation: CPython `Lib/zoneinfo/_zoneinfo.py` and `_tzpath.py` (TZif v1-4 reader: header counts, transition times and indices, local time types, abbreviations, leap seconds ignored, POSIX TZ footer string for times after the last transition; search path from `PYTHONTZPATH` or the system paths).

## 1. Purpose and decision
Time zone support is the pending item `5.4 time zone database` of `std-time-library.md` (`TzDatabase`, TZif parsing, POSIX footer rules). This document fixes the Python names so that the time module work covers them; until then the module is a stub.

## 2. Python-to-Vetra mapping
| Python | Vetra | Status |
| :--- | :--- | :--- |
| `ZoneInfo(key)`, `ZoneInfo.from_file`, `.no_cache`, `.clear_cache`, `utcoffset/dst/tzname/fromutc` | `TimeZone_named`, `TzDatabase` of the time module | stub |
| `TZPATH`, `reset_tzpath(to)` | `tz_search_path()`, `tz_reset_search_path` | stub |
| `available_timezones()` | `tz_available(&TzDatabase) -> $list[str]` | stub |
| `ZoneInfoNotFoundError(KeyError)` | `ERR_TIME_TZ_UNKNOWN` of the time module | stub |
| `InvalidTZPathWarning` | warning code of the diagnostics library | stub |

## 3. Error band
`ERR_ZONEINFO_NOT_IMPLEMENTED` 1 (registry assigns). Probe: `zoneinfo_unavailable()`.

## 4. Reverse engineered design in Vetra code format
```vetra
$fn:"tz_load"(str key, &TzDatabase db) -> Result[Shared[TimeZone], TimeError];     # reads <path>/<key> as TZif
$fn:"tz_utc_offset"(&TimeZone z, Instant t) -> int32;                              # binary search of transition times, footer rule after the last
```

## 5. Edge cases, platform and security notes
Ambiguous and imaginary local times use the PEP 495 `fold` rule. Keys with `..` or absolute paths must be rejected (path traversal). Windows has no system database (a bundled copy is required).

## 6. Test plan
`tests/stdlib/misc_modules/decision_stubs` asserts the registered status; the real tests arrive with the implementation (after the time module database).
