# IANA ZONE INFORMATION LIBRARY (::zoneinfo)

- **NOTE**: Covers Python `zoneinfo` (public constants, functions, classes only): `ZoneInfo`, `reset_tzpath`, `available_timezones`, `TZPATH`, `ZoneInfoNotFoundError`, `InvalidTZPathWarning`. The module is built: TZif reader, POSIX rules, local resolution, leap seconds, search path.
- **NOTE**: Snake_case, no dunder names. Reference implementation: CPython `Lib/zoneinfo/_zoneinfo.py` and `_tzpath.py` (TZif v1-4 reader: header counts, transition times and indices, local time types, abbreviations, leap seconds ignored, POSIX TZ footer string for times after the last transition; search path from `PYTHONTZPATH` or the system paths).

## 1. Purpose and decision
The module reads the system IANA database itself (TZif versions one to four, POSIX footer rules, leap seconds); it does not depend on the TzDatabase of the time module.

## 2. Python-to-Vetra mapping
| Python | Vetra | Status |
| :--- | :--- | :--- |
| `zoneinfo.ZoneInfo(key)`, `.from_file`, `.no_cache`, `.clear_cache`, `utcoffset/dst/tzname/fromutc` | `zi_from_key`, `zi_from_file`, `zi_lookup_utc`, `zi_lookup_local`, `zi_resolve_local` | built |
| `zoneinfo.TZPATH` | `zs_default`, `zs_entry`, `zs_count` | built |
| `zoneinfo.reset_tzpath(to)` | `zs_reset` | built |
| `zoneinfo.available_timezones()` | `zs_available` | built |
| `zoneinfo.ZoneInfoNotFoundError(KeyError)` | `ZONEINFO_ERR_NOT_FOUND` | built |
| `zoneinfo.InvalidTZPathWarning` | `ZoneSearch.invalid` count and `ZONEINFO_ERR_BAD_PATH` | built |

## 3. Error band
`ZONEINFO_ERR_*` 1 to 10, local values (see docs/.vetra/std/core/zoneinfo/INTERFACES.md).

## 4. Reverse engineered design in Vetra code format
```vetra
$fn:"zi_from_key"(&ZoneSearch s, &[uint8] key, &ZoneInfo z) -> int64;               # reads <path>/<key> as TZif
$fn:"zi_lookup_utc"(&ZoneInfo z, int64 t, &ZoneLocal out) -> int64;                 # binary search of transition times, footer rule after the last
```

## 5. Edge cases, platform and security notes
Ambiguous and imaginary local times use the PEP 495 `fold` rule. Keys with `..` or absolute paths must be rejected (path traversal). Windows has no system database (a bundled copy is required).

## 6. Test plan
`vetra/tests/stdlib/core/zoneinfo`: lookups and rule strings against GNU date, zic built fixtures, hostile bytes, search path and keys, fold answers, available zones against find.
