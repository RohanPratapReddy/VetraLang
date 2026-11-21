# zoneinfo: status

Built (no stubs left): the TZif reader (versions one to four, validated), the POSIX TZ rule parser and evaluator, offsets, abbreviations and dst deltas, PEP 495 local resolution (fold 0 and 1, gap and overlap kinds), leap second tables and conversions, the search path (environment and system order), key checks, loading by key or file, the list of available zones.

| Name of the document | Vetra name | Status |
| :--- | :--- | :--- |
| `ZoneInfo(key)` | `zi_from_key`, `zi_from_file`, `zi_load_bytes` (record `ZoneInfo`) | built, tested |
| `utcoffset`, `dst`, `tzname`, `fromutc` | `zi_lookup_utc`, `zi_lookup_local`, `zi_resolve_local`, `zi_local_kind` (record `ZoneLocal`) | built, tested |
| `TZPATH`, `reset_tzpath` | `zs_default`, `zs_reset`, `zs_count`, `zs_entry` (record `ZoneSearch`) | built, tested |
| `available_timezones` | `zs_available` | built, tested |
| `ZoneInfoNotFoundError` | `ZONEINFO_ERR_NOT_FOUND` | built |
| `InvalidTZPathWarning` | `ZoneSearch.invalid` (count of dropped relative entries), `ZONEINFO_ERR_BAD_PATH` | built |

Not built, with the reason:

- `ZoneInfo.no_cache`, `clear_cache`, the instance cache and weak references: a zone is a caller owned record, there is nothing to cache (language: no heap objects, no weak references).
- The `tzdata` package fallback of the reference reader: no such package exists; the lookup path order is in `search_path.vtra`.
- Windows: there is no system database; a bundled copy must be given with `zs_reset` (the loader itself is portable code over `io_open`).
- Leap second files: local wall readings of a file that has leap records are interpreted in the file scale (the instant lookups convert with `zi_leap_to_posix`).

Capacities (a larger file answers `ZONEINFO_ERR_TOO_LARGE`): 2048 transitions, 256 types, 512 abbreviation bytes, 128 leap records, file size 64 KiB; the loader keeps static buffers and is not thread safe.

Tests: `vetra/tests/stdlib/core/zoneinfo` (seven cases: lookups against GNU date, rule strings against GNU date, zic built fixtures with leap seconds and a version one cut, hostile bytes, search path and keys, fold known answers, available zones against find). A differential run over every zone of the host against the reference reader (24531 lookups: UTC, wall fold 0 and 1, all transitions) was clean.
