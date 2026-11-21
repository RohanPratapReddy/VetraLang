#!/bin/sh
# gen_timefmt.sh [--check] : formatting and parsing of std-time-library 5.6 against GNU date. 160 instants (fixed generator state 424242, nanoseconds included, years 1019 to 2096)
# at fixed offsets (TZ=<+hhmm>-h:mm POSIX strings give GNU date a fixed offset zone) are formatted with one pattern holding every specifier of the document table that GNU date
# shares (a A b B d e j H I M S p P y Y C u w U W V G g F T D R r z :z ::z s c x X n t % and the - _ 0 pad modifiers) and with RFC 3339 (9 digits), then parsed back: the RFC 3339
# text (T separator), the HTTP date, the RFC 850 and asctime forms (UTC, 1969 to 2068), and the RFC 2822 text of `date -R`. The fraction specifiers %f %.f %.3f %.6f %.9f are derived
# from GNU %N. Strict parse failures are typed from the grammar of RFC 3339.
HERE=$(cd "$(dirname "$0")" && pwd)
GEN_LANG=6
. "$HERE/../../support/platform/gen_lib.sh"
export LC_ALL=C
command -v date > /dev/null || { echo "SKIP(date)"; exit 0; }
date -u -d @0 '+%::z %P %G' > /dev/null 2>&1 || { echo "SKIP(date lacks %::z or %P)"; exit 0; }
OUT=$HERE; CHK=
if [ "${1:-}" = "--check" ]; then CHK=$(mktemp -d "${TMPDIR:-/tmp}/gentf.XXXXXX") || exit 99; OUT=$CHK; trap 'rm -rf "$CHK"' EXIT; fi
gen_init date_oracle "$OUT"
gen_import '$stdlib::time;'
gen_pre '$buf[uint8:600] fb;
$static: uint64 flen;
$fn:"fmt_at"(int64 secs, uint64 nanos, int64 off, str pat) -> str {
    $var: SystemTime t <- SystemTime_new(secs, nanos);
    $var: OffsetDateTime o;
    $if (OffsetDateTime_from_instant(&t, off, &o) < 0) { $ret "<range>"; }
    $if (time_format_datetime(&o, pat, fb[0:600], &flen) < 0) { $ret "<error>"; }
    $ret fb[0:flen];
}
$fn:"rfc_at"(int64 secs, uint64 nanos, int64 off, uint64 digits) -> str {
    $var: SystemTime t <- SystemTime_new(secs, nanos);
    $var: OffsetDateTime o;
    OffsetDateTime_from_instant(&t, off, &o);
    $if (time_to_rfc3339(&o, digits, fb[0:600], &flen) < 0) { $ret "<error>"; }
    $ret fb[0:flen];
}
$fn:"http_at"(int64 secs) -> str {
    $var: SystemTime t <- SystemTime_new(secs, 0);
    $if (time_to_http_date(&t, fb[0:600], &flen) < 0) { $ret "<error>"; }
    $ret fb[0:flen];
}
$fn:"rfc_parse"(str text) -> int64 {
    $var: OffsetDateTime o;
    $var: SystemTime t;
    $var: int64 st <- time_parse_rfc3339(text, &o);
    $if (st < 0) { $ret st; }
    OffsetDateTime_to_system_time(&o, &t);
    $ret t.unix_secs * 1000000000000 + (t.nanos as int64) * 1000 + o.offset_minutes + 1500;
}
$fn:"rfc2822_parse"(str text) -> int64 {
    $var: OffsetDateTime o;
    $var: SystemTime t;
    $var: int64 st <- time_parse_rfc2822(text, &o);
    $if (st < 0) { $ret st; }
    OffsetDateTime_to_system_time(&o, &t);
    $ret t.unix_secs * 10000 + o.offset_minutes + 1500;
}
$fn:"http_parse"(str text) -> int64 {
    $var: SystemTime t;
    $var: int64 st <- time_parse_http_date(text, &t);
    $if (st < 0) { $ret st; }
    $ret t.unix_secs;
}
$fn:"strict"(str text) -> int64 {
    $var: OffsetDateTime o;
    $ret time_parse_rfc3339(text, &o);
}'
awk -v seed=424242 'function rnd(n) { seed = (seed * 16807) % 2147483647; return seed % n }
BEGIN { split("0 330 -300 60 -570 840 -720 0 -60 345", O, " ")
    for (i = 1; i <= 160; i++) { s = rnd(4000000000) - 1500000000 - 1000000000 * (rnd(4) == 0 ? 0 : 0); n = rnd(1000000000); if (rnd(3) == 0) n = rnd(1000) * 1000000; if (rnd(5) == 0) n = 0; print s, n, O[rnd(10) + 1] } }' > "$OUT/inst.list"
tz_of() { # offset minutes -> POSIX TZ with the inverted sign
    m=$1; sign=+; psign=-; [ "$m" -lt 0 ] && { sign=-; psign=+; m=$((0 - m)); }
    printf '<%s%02d%02d>%s%d:%02d' "$sign" $((m / 60)) $((m % 60)) "$psign" $((m / 60)) $((m % 60))
}
PAT='%a|%A|%b|%B|%d|%e|%j|%H|%I|%M|%S|%p|%P|%y|%Y|%C|%u|%w|%U|%W|%V|%G|%g|%F|%T|%D|%R|%r|%z|%:z|%::z|%s|%c|%x|%X|%%|%-d|%_d|%-m|%_H|%0e|%-j|%_y'
gen_group strftime_against_gnu_date
n=0
while read -r s ns off; do
    n=$((n + 1))
    tz=$(tz_of "$off")
    want=$(TZ="$tz" date -d "@$s" "+$PAT")
    case $want in *[!\ -~]*) continue ;; esac
    gen_s "strftime_$n" "fmt_at($s, $ns, $off, $(gen_lit "$PAT"))" "$want"
    nn=$(printf '%09d' "$ns")
    gen_s "fraction_f_$n" "fmt_at($s, $ns, $off, \"%f|%.3f|%.6f|%.9f\")" "$nn|.$(printf %s "$nn" | cut -c1-3)|.$(printf %s "$nn" | cut -c1-6)|.$nn"
    if [ "$ns" -eq 0 ]; then dot=; elif [ $((ns % 1000000)) -eq 0 ]; then dot=.$(printf %s "$nn" | cut -c1-3); elif [ $((ns % 1000)) -eq 0 ]; then dot=.$(printf %s "$nn" | cut -c1-6); else dot=.$nn; fi
    gen_s "fraction_dot_f_$n" "fmt_at($s, $ns, $off, \"[%.f]\")" "[$dot]"
done < "$OUT/inst.list"
gen_group rfc3339_against_gnu_date
n=0
while read -r s ns off; do
    n=$((n + 1))
    tz=$(tz_of "$off")
    nn=$(printf '%09d' "$ns")
    base=$(TZ="$tz" date -d "@$s" '+%Y-%m-%dT%H:%M:%S')
    if [ "$off" -eq 0 ]; then zone=Z; else zone=$(TZ="$tz" date -d "@$s" '+%:z'); fi
    text="$base.$nn$zone"
    year=${base%%-*}
    case $year in [0-9][0-9][0-9][0-9]) ;; *) continue ;; esac
    gen_s "to_rfc3339_$n" "rfc_at($s, $ns, $off, 9)" "$text"
    gen_s "to_rfc3339_no_fraction_$n" "rfc_at($s, $ns, $off, 0)" "$base$zone"
    gen_s "to_rfc3339_three_digits_$n" "rfc_at($s, $ns, $off, 3)" "$base.$(printf %s "$nn" | cut -c1-3)$zone"
    gen_i "parse_rfc3339_$n" "rfc_parse($(gen_lit "$text"))" "$((s * 1000000000000 + ns * 1000 + off + 1500))"
    lower=$(printf %s "$text" | tr 'TZ' 'tz')
    gen_i "parse_rfc3339_lower_case_$n" "rfc_parse($(gen_lit "$lower"))" "$((s * 1000000000000 + ns * 1000 + off + 1500))"
    sp=$(printf %s "$text" | tr 'T' ' ')
    gen_i "parse_rfc3339_space_$n" "rfc_parse($(gen_lit "$sp"))" "$((s * 1000000000000 + ns * 1000 + off + 1500))"
    r2822=$(TZ="$tz" date -d "@$s" -R)
    gen_i "parse_rfc2822_$n" "rfc2822_parse($(gen_lit "$r2822"))" "$((s * 10000 + off + 1500))"
done < "$OUT/inst.list"
gen_group http_dates_against_gnu_date
n=0
while read -r s ns off; do
    n=$((n + 1))
    year=$(date -u -d "@$s" +%Y)
    case $year in [0-9][0-9][0-9][0-9]) ;; *) continue ;; esac
    imf=$(date -u -d "@$s" '+%a, %d %b %Y %H:%M:%S GMT')
    gen_s "to_http_date_$n" "http_at($s)" "$imf"
    gen_i "parse_imf_$n" "http_parse($(gen_lit "$imf"))" "$s"
    asc=$(date -u -d "@$s" '+%a %b %e %H:%M:%S %Y')
    gen_i "parse_asctime_$n" "http_parse($(gen_lit "$asc"))" "$s"
    if [ "$year" -ge 1969 ] && [ "$year" -le 2068 ]; then
        r850=$(date -u -d "@$s" '+%A, %d-%b-%y %H:%M:%S GMT')
        gen_i "parse_rfc850_$n" "http_parse($(gen_lit "$r850"))" "$s"
    fi
done < "$OUT/inst.list"
rm -f "$OUT/inst.list"
gen_group rfc3339_strictness
for row in '2026-11-12T19:42:26Z|0' '2026-11-12T19:42:26.5Z|0' '2026-11-12T19:42:26+01:00|0' '2026-11-12T19:42:26-00:00|0' '2026-11-12 19:42:26z|0' \
           '2026-11-12T19:42:26|-13925' '2026-11-12T19:42:26.Z|-13925' '2026-11-12T19:42:26.1234567890Z|-13925' '2026-11-12T19:42:26+24:00|-13925' '2026-11-12T19:42:26+01:60|-13925' \
           '2026-11-12T19:42:26+0100|-13925' '2026-11-12T19:42:26Zjunk|-13925' ' 2026-11-12T19:42:26Z|-13925' '202-11-12T19:42:26Z|-13925' '2026-11-12T19:42Z|-13925' \
           '2026-13-01T00:00:00Z|-13926' '2026-00-10T00:00:00Z|-13926' '2026-02-30T00:00:00Z|-13926' '2023-02-29T00:00:00Z|-13926' '2024-02-29T00:00:00Z|0' \
           '2026-11-12T24:00:00Z|-13938' '2026-11-12T23:59:60Z|-13938' '2026-11-12T23:60:00Z|-13938' '2026-11-12T23:59:59Z|0' '2026-11-12X19:42:26Z|-13925' ''"|-13925"; do
    text=${row%|*}; want=${row##*|}
    gen_i "strict_$(printf %s "$text" | tr -c 'A-Za-z0-9' _)" "strict($(gen_lit "$text"))" "$want"
done
gen_pre '$fn:"unknown_local"() -> int64 {
    $var: OffsetDateTime o;
    time_parse_rfc3339("2026-11-12T19:42:26-00:00", &o);
    $ret (o.unknown_local as int64) * 10 + o.offset_minutes;
}
$fn:"unknown_local_prints"() -> str {
    $var: OffsetDateTime o;
    time_parse_rfc3339("2026-11-12T19:42:26-00:00", &o);
    time_to_rfc3339(&o, 0, fb[0:600], &flen);
    $ret fb[0:flen];
}
$fn:"year_out_of_range"() -> int64 {
    $var: OffsetDateTime o;
    $var: SystemTime t <- SystemTime_new(300000000000, 0);
    OffsetDateTime_from_instant(&t, 0, &o);
    $ret time_to_rfc3339(&o, 0, fb[0:600], &flen);
}'
gen_i negative_zero_offset_flag unknown_local\(\) 10
gen_s negative_zero_offset_prints unknown_local_prints\(\) "2026-11-12T19:42:26-00:00"
gen_i year_above_9999_refused year_out_of_range\(\) -13926
gen_finish
if [ -n "$CHK" ]; then gen_compare date_oracle "$OUT" "$HERE" || exit 1; echo "gen_timefmt: current"; fi
