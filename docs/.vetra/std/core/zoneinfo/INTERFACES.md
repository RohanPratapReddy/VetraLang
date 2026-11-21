# zoneinfo: interfaces

Facade `vpi.vtra`; import `$import: $sc::zoneinfo;`. Statuses: int64, 0 success, positive kind (`ZONEINFO_ERR_*`: BAD_KEY 1, NOT_FOUND 2, BAD_FILE 3, BAD_FOOTER 4, TOO_LARGE 5, BAD_PATH 6, BUFFER_SHORT 7, PATH_FULL 8, RANGE 9, BAD_RULE 10).

Parts: `errors`, `posix_tz` (`ptz_parse`, `ptz_state`, `ptz_lookup`, calendar helpers `zi_days_from_civil`, `zi_year_of_days`), `tzif` (`zi_load_bytes`, record `ZoneInfo`), `lookup` (`zi_lookup_utc`, `zi_lookup_local`, `zi_local_kind`, `zi_resolve_local`, `zi_leap_to_posix`, `zi_posix_to_leap`, `zi_leap_correction`), `search_path` (`zs_default`, `zs_reset`, `zi_key_ok`, `zi_from_key`, `zi_from_file`, `zs_available`). The exact contracts are the header comments of each file.

Lookup path order (`zs_default`): environment `TZPATH` (colon separated absolute directories), else `TZDIR` (one directory), else `/usr/share/zoneinfo`, `/usr/lib/zoneinfo`, `/usr/share/lib/zoneinfo`, `/etc/zoneinfo`; relative entries are dropped and counted. The first directory that holds the key wins. Keys with `..`, `.`, empty segments, a leading or trailing slash, control bytes or NUL are refused before any open.

Instants are seconds since 1970 in the time scale of the file; wall readings are seconds of the local clock since 1970 (naive). Lookup answers: offset east of UTC in seconds, dst flag, dst delta (inferred per type as the reference reader does), abbreviation.
