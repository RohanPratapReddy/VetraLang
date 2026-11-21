#!/bin/sh
# gen_calendar.sh [--check] : the civil calendar of std-time-library 5.1 and 5.2 against GNU date and an awk model. 250 day numbers from the fixed generator state 5150
# (years 1000 to 9999, plus the edge days of the Gregorian cycle) are given to Date_from_unix_days and compared with `date -u -d @N`: the date text, ISO weekday (%u), ordinal (%j),
# ISO week and year (%G %V); Date_from_iso_week and Date_from_ordinal must return the day number. Month and year arithmetic (add_months with end of month clamping, add_years,
# months_until) is compared with an awk model written from the Java ChronoUnit rules; nth_weekday_of_month with a weekday scan of GNU date for twelve months.
HERE=$(cd "$(dirname "$0")" && pwd)
GEN_LANG=6
. "$HERE/../../support/platform/gen_lib.sh"
export LC_ALL=C
for t in date gawk; do command -v $t > /dev/null || { echo "SKIP($t)"; exit 0; }; done
num() { printf '%s' "$1" | sed 's/^0*//; s/^$/0/'; }
OUT=$HERE; CHK=
if [ "${1:-}" = "--check" ]; then CHK=$(mktemp -d "${TMPDIR:-/tmp}/gencal.XXXXXX") || exit 99; OUT=$CHK; trap 'rm -rf "$CHK"' EXIT; fi
gen_init civil_calendar "$OUT"
gen_import '$stdlib::time;'
gen_pre '$buf[uint8:32] cb;
$fn:"pad"(&[uint8] b, uint64 at, uint64 v, uint64 width) -> uint64 {
    $var: uint64 w <- width;
    $var: uint64 x <- v;
    $while (w > 0) { w -= 1; b[at + w] <- (48 + x % 10) as uint8; x <- x // 10; }
    $ret at + width;
}
$fn:"ds"(&Date d) -> str {
    $var: uint64 w <- pad(cb[0:32], 0, d.year as uint64, 4);
    cb[w] <- 45; w <- pad(cb[0:32], w + 1, d.month, 2);
    cb[w] <- 45; w <- pad(cb[0:32], w + 1, d.day, 2);
    $ret cb[0:w];
}
$fn:"from_days"(int64 z) -> str {
    $var: Date d;
    $if (Date_from_unix_days(z, &d) < 0) { $ret "<error>"; }
    $ret ds(&d);
}
$fn:"info"(int64 z) -> int64 {
    $var: Date d;
    $var: int64 y <- 0;
    $var: uint64 w <- 0;
    Date_from_unix_days(z, &d);
    Date_iso_week(&d, &y, &w);
    $ret ((Date_weekday(&d) * 1000 + Date_ordinal(&d)) * 100000 + w) * 10000 + (y as uint64) as int64;
}
$fn:"from_iso"(int64 y, uint64 w, uint64 wd) -> int64 {
    $var: Date d;
    $if (Date_from_iso_week(y, w, wd, &d) < 0) { $ret -999999999; }
    $ret Date_to_unix_days(&d);
}
$fn:"from_ord"(int64 y, uint64 o) -> int64 {
    $var: Date d;
    $if (Date_from_ordinal(y, o, &d) < 0) { $ret -999999999; }
    $ret Date_to_unix_days(&d);
}
$fn:"add_m"(int64 y, uint64 m, uint64 dd, int64 n) -> str {
    $var: Date d;
    $var: Date o;
    Date_from_ymd(y, m, dd, &d);
    $if (Date_add_months(&d, n, &o) < 0) { $ret "<error>"; }
    $ret ds(&o);
}
$fn:"add_y"(int64 y, uint64 m, uint64 dd, int64 n) -> str {
    $var: Date d;
    $var: Date o;
    Date_from_ymd(y, m, dd, &d);
    $if (Date_add_years(&d, n, &o) < 0) { $ret "<error>"; }
    $ret ds(&o);
}
$fn:"months_between"(int64 y1, uint64 m1, uint64 d1, int64 y2, uint64 m2, uint64 d2) -> int64 {
    $var: Date a;
    $var: Date b;
    Date_from_ymd(y1, m1, d1, &a);
    Date_from_ymd(y2, m2, d2, &b);
    $ret Date_months_until(&a, &b);
}
$fn:"days_between"(int64 y1, uint64 m1, uint64 d1, int64 y2, uint64 m2, uint64 d2) -> int64 {
    $var: Date a;
    $var: Date b;
    Date_from_ymd(y1, m1, d1, &a);
    Date_from_ymd(y2, m2, d2, &b);
    $ret Date_days_until(&a, &b);
}
$fn:"nth"(int64 y, uint64 m, uint64 wd, int64 n) -> str {
    $var: Date d;
    $if (Date_nth_weekday_of_month(y, m, wd, n, &d) < 0) { $ret "<error>"; }
    $ret ds(&d);
}'
awk -v seed=5150 'function rnd(n) { seed = (seed * 16807) % 2147483647; return seed % n }
BEGIN { for (i = 1; i <= 250; i++) print rnd(2932896 + 1) + (-354285) ; print -354285; print 0; print 59; print 60; print 10956; print 11016; print 2932895; print 146096 - 719162; print 146097 - 719162; print -719162 + 36524; print -719162 + 36525 }' | awk '{ print $1 }' > "$OUT/days.list"
gen_group days_against_gnu_date
n=0
while read -r z; do
    n=$((n + 1))
    f=$(date -u -d "@$((z * 86400))" '+%Y-%m-%d %u %j %G %V')
    set -- $f
    ymd=$1; u=$2; j=$(num $3); g=$(num $4); v=$(num $5)
    case $ymd in [0-9][0-9][0-9][0-9]-*) ;; *) continue ;; esac
    gen_s "date_$n" "from_days($z)" "$ymd"
    gen_i "info_$n" "info($z)" "$(( ((u * 1000 + j) * 100000 + v) * 10000 + g ))"
    gen_i "iso_week_to_day_$n" "from_iso($g, $v, $u)" "$z"
    gen_i "ordinal_to_day_$n" "from_ord($(num ${ymd%%-*}), $j)" "$z"
done < "$OUT/days.list"
rm -f "$OUT/days.list"
gen_group month_arithmetic_model
awk -v seed=808 '
function rnd(n) { seed = (seed * 16807) % 2147483647; return seed % n }
function leap(y) { return (y % 4 == 0 && (y % 100 != 0 || y % 400 == 0)) }
function dim(y, m) { if (m == 2) return leap(y) ? 29 : 28; if (m == 4 || m == 6 || m == 9 || m == 11) return 30; return 31 }
BEGIN {
    for (i = 1; i <= 150; i++) {
        y = 1800 + rnd(400); m = rnd(12) + 1; d = rnd(dim(y, m)) + 1; n = rnd(400) - 200
        t = y * 12 + (m - 1) + n; y2 = int(t / 12); m2 = t - y2 * 12 + 1; d2 = d; if (d2 > dim(y2, m2)) d2 = dim(y2, m2)
        printf "M %d %d %d %d %04d-%02d-%02d\n", y, m, d, n, y2, m2, d2
        ny = rnd(60) - 30
        y3 = y + ny; d3 = d; if (d3 > dim(y3, m)) d3 = dim(y3, m)
        printf "Y %d %d %d %d %04d-%02d-%02d\n", y, m, d, ny, y3, m, d3
        y4 = 1800 + rnd(400); m4 = rnd(12) + 1; d4 = rnd(dim(y4, m4)) + 1
        tm = (y4 * 12 + m4) - (y * 12 + m)
        if (tm > 0 && d4 < d) tm--; if (tm < 0 && d4 > d) tm++
        printf "D %d %d %d %d %d %d %d\n", y, m, d, y4, m4, d4, tm
    }
}' > "$OUT/months.list"
n=0
while read -r k a b c d e f g; do
    n=$((n + 1))
    case $k in
        M) gen_s "add_months_$n" "add_m($a, $b, $c, $d)" "$e" ;;
        Y) gen_s "add_years_$n" "add_y($a, $b, $c, $d)" "$e" ;;
        D) gen_i "months_until_$n" "months_between($a, $b, $c, $d, $e, $f)" "$g" ;;
    esac
done < "$OUT/months.list"
rm -f "$OUT/months.list"
gen_s jan31_plus_one_month "add_m(2023, 1, 31, 1)" "2023-02-28"
gen_s jan31_plus_one_month_leap "add_m(2024, 1, 31, 1)" "2024-02-29"
gen_s feb29_plus_one_year "add_y(2024, 2, 29, 1)" "2025-02-28"
gen_s feb29_plus_four_years "add_y(2024, 2, 29, 4)" "2028-02-29"
gen_s minus_thirteen_months "add_m(2024, 3, 31, -13)" "2023-02-28"
gen_i days_until_one_year "days_between(2023, 1, 1, 2024, 1, 1)" 365
gen_i days_until_leap_year "days_between(2024, 1, 1, 2025, 1, 1)" 366
gen_i days_until_negative "days_between(2024, 3, 1, 2024, 2, 1)" -29
gen_group nth_weekday_against_gnu_date
for ym in 2023-01 2023-02 2024-02 2024-03 2024-09 2025-12 2026-11 2000-02 1900-02 2038-01 1999-08 2021-05; do
    y=${ym%-*}; m=${ym#*-}
    for wd in 1 4 7; do
        # the days of the month with that ISO weekday, in order
        days=$(for d in 01 02 03 04 05 06 07 08 09 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31; do
            x=$(date -u -d "$ym-$d" +%u 2> /dev/null) || continue
            [ "$x" = "$wd" ] && echo "$ym-$d"
        done)
        k=0; last=
        for day in $days; do
            k=$((k + 1)); last=$day
            gen_s "nth_${ym}_${wd}_$k" "nth($(num $y), $(num $m), $wd, $k)" "$day"
        done
        gen_s "last_${ym}_$wd" "nth($(num $y), $(num $m), $wd, -1)" "$last"
        [ "$k" -lt 5 ] && gen_s "fifth_missing_${ym}_$wd" "nth($(num $y), $(num $m), $wd, 5)" "<error>"
    done
done
gen_s nth_zero_is_an_error "nth(2024, 1, 1, 0)" "<error>"
gen_s nth_six_is_an_error "nth(2024, 1, 1, 6)" "<error>"
gen_s nth_weekday_eight_is_an_error "nth(2024, 1, 8, 1)" "<error>"
gen_s nth_month_thirteen_is_an_error "nth(2024, 13, 1, 1)" "<error>"
gen_finish
if [ -n "$CHK" ]; then gen_compare civil_calendar "$OUT" "$HERE" || exit 1; echo "gen_calendar: current"; fi
