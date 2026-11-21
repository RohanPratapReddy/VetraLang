#!/bin/sh
# gen_errors.sh [--check] : TimeError (std-time-library 7.6) against the document: the 19 codes E13920..E13938 are read from the enum block of the document itself, their names and
# legacy ERR_TIME_001..008 aliases checked, the negated status constants, and the calendar constants of 5.1.
HERE=$(cd "$(dirname "$0")" && pwd)
GEN_LANG=6
. "$HERE/../support/platform/gen_lib.sh"
export LC_ALL=C
DOC=$HERE/../../../../docs/std/core/std-time-library.md
[ -f "$DOC" ] || { echo "SKIP(doc)"; exit 0; }
OUT=$HERE; CHK=
if [ "${1:-}" = "--check" ]; then CHK=$(mktemp -d "${TMPDIR:-/tmp}/generr.XXXXXX") || exit 99; OUT=$CHK; trap 'rm -rf "$CHK"' EXIT; fi
gen_init time_errors "$OUT"
gen_import '$stdlib::time;'
gen_group codes_from_the_document
awk '/^\$enum: TimeError/ { on = 1; next } on && /^\}/ { exit } on && /ERR_TIME_[A-Z_]+ *= *[0-9]+/ { n = $1; sub(/,$/, "", n); c = $3; sub(/,$/, "", c); legacy = ""; if (match($0, /legacy ERR_TIME_[0-9]+/)) legacy = substr($0, RSTART + 7, RLENGTH - 7); print n "|" c "|" legacy }' "$DOC" > "$OUT/codes.list"
[ "$(wc -l < "$OUT/codes.list" | tr -d ' ')" = 19 ] || { echo "gen_errors: the document lists $(wc -l < "$OUT/codes.list") codes"; exit 1; }
while IFS='|' read -r name code legacy; do
    gen_s "name_$code" "TimeError_name(0 - $code)" "$name"
    gen_u "enum_$name" "TimeError::$name as uint64" "$code"
    gen_s "legacy_$code" "TimeError_legacy_name(0 - $code)" "$legacy"
done < "$OUT/codes.list"
rm -f "$OUT/codes.list"
gen_s unknown_code_has_no_name 'TimeError_name(0 - 13939)' ''
gen_s success_has_no_name 'TimeError_name(0)' ''
gen_group status_constants
gen_i tsc 'TIME_E_TSC_NOT_INVARIANT' -13920
gen_i unavailable 'TIME_E_CLOCK_UNAVAILABLE' -13921
gen_i invalid_float 'TIME_E_INVALID_FLOAT' -13922
gen_i overflow 'TIME_E_OVERFLOW' -13923
gen_i specifier 'TIME_E_UNKNOWN_SPECIFIER' -13924
gen_i parse 'TIME_E_PARSE' -13925
gen_i range 'TIME_E_RANGE' -13926
gen_i offset 'TIME_E_OFFSET' -13927
gen_i tz_unknown 'TIME_E_TZ_UNKNOWN' -13928
gen_i tz_corrupt 'TIME_E_TZ_CORRUPT' -13929
gen_i nonexistent 'TIME_E_NONEXISTENT' -13930
gen_i ambiguous 'TIME_E_AMBIGUOUS' -13931
gen_i backwards 'TIME_E_BACKWARDS' -13932
gen_i timed_out 'TIME_E_TIMED_OUT' -13933
gen_i cancelled 'TIME_E_CANCELLED' -13934
gen_i permission 'TIME_E_PERMISSION' -13935
gen_i capacity 'TIME_E_CAPACITY' -13936
gen_i leap_expired 'TIME_E_LEAP_EXPIRED' -13937
gen_i field 'TIME_E_FIELD' -13938
gen_group calendar_constants
gen_i min_year 'TIME_MIN_YEAR' -262143
gen_i max_year 'TIME_MAX_YEAR' 262142
gen_i secs_per_min 'SECS_PER_MIN' 60
gen_i secs_per_hour 'SECS_PER_HOUR' 3600
gen_i secs_per_day 'SECS_PER_DAY' 86400
gen_i days_per_400y 'DAYS_PER_400Y' 146097
for pair in Monday:1 Tuesday:2 Wednesday:3 Thursday:4 Friday:5 Saturday:6 Sunday:7; do gen_u "weekday_${pair%%:*}" "Weekday::${pair%%:*} as uint64" "${pair##*:}"; done
i=0
for m in January February March April May June July August September October November December; do i=$((i + 1)); gen_u "month_$m" "Month::$m as uint64" "$i"; gen_s "month_name_$m" "Month_name($i)" "$m"; gen_s "month_short_$m" "Month_short_name($i)" "$(printf %s "$m" | cut -c1-3)"; done
i=0
for w in Monday Tuesday Wednesday Thursday Friday Saturday Sunday; do i=$((i + 1)); gen_s "weekday_name_$w" "Weekday_name($i)" "$w"; gen_s "weekday_short_$w" "Weekday_short_name($i)" "$(printf %s "$w" | cut -c1-3)"; done
gen_u weekday_succ_sunday 'Weekday_succ(7)' 1
gen_u weekday_pred_monday 'Weekday_pred(1)' 7
gen_u weekday_succ_monday 'Weekday_succ(1)' 2
gen_u days_from_monday_sunday 'Weekday_num_days_from_monday(7)' 6
gen_u days_from_sunday_sunday 'Weekday_num_days_from_sunday(7)' 0
gen_u days_from_sunday_monday 'Weekday_num_days_from_sunday(1)' 1
gen_u month_length_feb_leap 'Month_length(2024, 2)' 29
gen_u month_length_feb 'Month_length(2023, 2)' 28
gen_u month_length_feb_1900 'Month_length(1900, 2)' 28
gen_u month_length_feb_2000 'Month_length(2000, 2)' 29
gen_s month_name_zero 'Month_name(0)' ''
gen_s weekday_name_eight 'Weekday_name(8)' ''
gen_finish
if [ -n "$CHK" ]; then gen_compare time_errors "$OUT" "$HERE" || exit 1; echo "gen_errors: current"; fi
