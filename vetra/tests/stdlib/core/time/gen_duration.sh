#!/bin/sh
# gen_duration.sh [--check] : TimeDuration and SignedDuration of std-time-library 7.2 against gawk -M (exact big integers): 120 random durations (fixed generator state 31)
# with seconds up to 2^64 - 1. Expected: nanoseconds, microseconds and milliseconds as 128 bit (hi, lo) pairs, the saturating 64 bit counts, checked add and sub (with the overflow
# status of 2^64 seconds), abs_diff, mul_u32, div_u32, floor, ceil and round (ties to even) to a unit; the 128 bit signed nanosecond count converted to seconds and nanoseconds with
# the sign on both fields and back; ISO 8601 and human text of 120 durations below 2^40 seconds and the round trip through the parsers.
HERE=$(cd "$(dirname "$0")" && pwd)
GEN_LANG=6
. "$HERE/../../support/platform/gen_lib.sh"
export LC_ALL=C
command -v gawk > /dev/null || { echo "SKIP(gawk)"; exit 0; }
gawk -M 'BEGIN { exit (2 ^ 70 == 1180591620717411303424 ? 0 : 1) }' 2> /dev/null || { echo "SKIP(gawk -M)"; exit 0; }
OUT=$HERE; CHK=
if [ "${1:-}" = "--check" ]; then CHK=$(mktemp -d "${TMPDIR:-/tmp}/gendur.XXXXXX") || exit 99; OUT=$CHK; trap 'rm -rf "$CHK"' EXIT; fi
gen_init duration_math "$OUT"
gen_import '$stdlib::time;'
gen_pre '$buf[uint8:200] tb;
$static: uint64 tlen;
$static: uint64 gh;
$static: uint64 gl;
$fn:"nanos_hi"(uint64 s, uint64 n) -> uint64 { $var: TimeDuration d <- TimeDuration_new(s, n); TimeDuration_as_nanos_u128(&d, &gh, &gl); $ret gh; }
$fn:"nanos_lo"(uint64 s, uint64 n) -> uint64 { $var: TimeDuration d <- TimeDuration_new(s, n); TimeDuration_as_nanos_u128(&d, &gh, &gl); $ret gl; }
$fn:"micros_hi"(uint64 s, uint64 n) -> uint64 { $var: TimeDuration d <- TimeDuration_new(s, n); TimeDuration_as_micros_u128(&d, &gh, &gl); $ret gh; }
$fn:"micros_lo"(uint64 s, uint64 n) -> uint64 { $var: TimeDuration d <- TimeDuration_new(s, n); TimeDuration_as_micros_u128(&d, &gh, &gl); $ret gl; }
$fn:"millis_hi"(uint64 s, uint64 n) -> uint64 { $var: TimeDuration d <- TimeDuration_new(s, n); TimeDuration_as_millis_u128(&d, &gh, &gl); $ret gh; }
$fn:"millis_lo"(uint64 s, uint64 n) -> uint64 { $var: TimeDuration d <- TimeDuration_new(s, n); TimeDuration_as_millis_u128(&d, &gh, &gl); $ret gl; }
$fn:"sat_nanos"(uint64 s, uint64 n) -> uint64 { $var: TimeDuration d <- TimeDuration_new(s, n); $ret TimeDuration_as_nanos(&d); }
$fn:"sat_millis"(uint64 s, uint64 n) -> uint64 { $var: TimeDuration d <- TimeDuration_new(s, n); $ret TimeDuration_as_millis(&d); }
$fn:"pair"(uint64 s, uint64 n, &TimeDuration o) { *o <- TimeDuration_new(s, n); $ret; }
$fn:"add_r"(uint64 s1, uint64 n1, uint64 s2, uint64 n2, uint64 which) -> int64 {
    $var: TimeDuration a; $var: TimeDuration b; $var: TimeDuration r; $var: int64 st <- 0;
    pair(s1, n1, &a); pair(s2, n2, &b);
    $if (which == 0) { st <- TimeDuration_checked_add(&a, &b, &r); }
    $if (which == 1) { st <- TimeDuration_checked_sub(&a, &b, &r); }
    $if (which == 2) { r <- TimeDuration_abs_diff(&a, &b); }
    $if (st < 0) { $ret st; }
    $ret 0;
}
$fn:"add_s"(uint64 s1, uint64 n1, uint64 s2, uint64 n2, uint64 which) -> uint64 {
    $var: TimeDuration a; $var: TimeDuration b; $var: TimeDuration r;
    pair(s1, n1, &a); pair(s2, n2, &b);
    $if (which == 0) { TimeDuration_checked_add(&a, &b, &r); }
    $if (which == 1) { TimeDuration_checked_sub(&a, &b, &r); }
    $if (which == 2) { r <- TimeDuration_abs_diff(&a, &b); }
    $ret r.secs;
}
$fn:"add_n"(uint64 s1, uint64 n1, uint64 s2, uint64 n2, uint64 which) -> uint64 {
    $var: TimeDuration a; $var: TimeDuration b; $var: TimeDuration r;
    pair(s1, n1, &a); pair(s2, n2, &b);
    $if (which == 0) { TimeDuration_checked_add(&a, &b, &r); }
    $if (which == 1) { TimeDuration_checked_sub(&a, &b, &r); }
    $if (which == 2) { r <- TimeDuration_abs_diff(&a, &b); }
    $ret r.nanos;
}
$fn:"scale_s"(uint64 s, uint64 n, uint64 k, uint64 which) -> uint64 {
    $var: TimeDuration a; $var: TimeDuration r;
    pair(s, n, &a);
    $if (which == 0) { $if (TimeDuration_mul_u32(&a, k, &r) < 0) { $ret 0xFFFFFFFFFFFFFFFF; } }
    $if (which == 1) { TimeDuration_div_u32(&a, k, &r); }
    $ret r.secs;
}
$fn:"scale_n"(uint64 s, uint64 n, uint64 k, uint64 which) -> uint64 {
    $var: TimeDuration a; $var: TimeDuration r;
    pair(s, n, &a);
    $if (which == 0) { TimeDuration_mul_u32(&a, k, &r); }
    $if (which == 1) { TimeDuration_div_u32(&a, k, &r); }
    $ret r.nanos;
}
$fn:"round_s"(uint64 s, uint64 n, uint64 us, uint64 un, uint64 mode) -> uint64 {
    $var: TimeDuration a; $var: TimeDuration u; $var: TimeDuration r;
    pair(s, n, &a); pair(us, un, &u);
    $if (mode == 1) { $if (TimeDuration_floor_to(&a, &u, &r) < 0) { $ret 0xFFFFFFFFFFFFFFFF; } }
    $if (mode == 2) { $if (TimeDuration_ceil_to(&a, &u, &r) < 0) { $ret 0xFFFFFFFFFFFFFFFF; } }
    $if (mode == 3) { $if (TimeDuration_round_to(&a, &u, &r) < 0) { $ret 0xFFFFFFFFFFFFFFFF; } }
    $ret r.secs;
}
$fn:"round_n"(uint64 s, uint64 n, uint64 us, uint64 un, uint64 mode) -> uint64 {
    $var: TimeDuration a; $var: TimeDuration u; $var: TimeDuration r;
    pair(s, n, &a); pair(us, un, &u);
    $if (mode == 1) { TimeDuration_floor_to(&a, &u, &r); }
    $if (mode == 2) { TimeDuration_ceil_to(&a, &u, &r); }
    $if (mode == 3) { TimeDuration_round_to(&a, &u, &r); }
    $ret r.nanos;
}
$fn:"cmp"(uint64 s1, uint64 n1, uint64 s2, uint64 n2) -> int64 {
    $var: TimeDuration a; $var: TimeDuration b;
    pair(s1, n1, &a); pair(s2, n2, &b);
    $ret TimeDuration_compare(&a, &b);
}
$fn:"sd_from_i128_secs"(int64 hi, uint64 lo) -> int64 { $var: SignedDuration s; $if (SignedDuration_from_nanos_i128(hi, lo, &s) < 0) { $ret -999999999999999999; } $ret s.secs; }
$fn:"sd_from_i128_nanos"(int64 hi, uint64 lo) -> int64 { $var: SignedDuration s; SignedDuration_from_nanos_i128(hi, lo, &s); $ret s.nanos; }
$fn:"sd_roundtrip_hi"(int64 hi, uint64 lo) -> int64 { $var: SignedDuration s; $var: int64 h <- 0; $var: uint64 l <- 0; SignedDuration_from_nanos_i128(hi, lo, &s); SignedDuration_as_nanos_i128(&s, &h, &l); $ret h; }
$fn:"sd_roundtrip_lo"(int64 hi, uint64 lo) -> uint64 { $var: SignedDuration s; $var: int64 h <- 0; $var: uint64 l <- 0; SignedDuration_from_nanos_i128(hi, lo, &s); SignedDuration_as_nanos_i128(&s, &h, &l); $ret l; }
$fn:"iso_of"(uint64 s, uint64 n) -> str { $var: TimeDuration d <- TimeDuration_new(s, n); time_format_iso8601_duration(&d, tb[0:200], &tlen); $ret tb[0:tlen]; }
$fn:"human_of"(uint64 s, uint64 n) -> str { $var: TimeDuration d <- TimeDuration_new(s, n); time_format_human_duration(&d, tb[0:200], &tlen); $ret tb[0:tlen]; }
$fn:"iso_round_trip"(uint64 s, uint64 n) -> uint64 {
    $var: TimeDuration d <- TimeDuration_new(s, n); $var: TimeDuration p;
    time_format_iso8601_duration(&d, tb[0:200], &tlen);
    $if (time_parse_iso8601_duration(tb[0:tlen], &p) < 0) { $ret 2; }
    $ret (TimeDuration_compare(&d, &p) == 0) as uint64;
}
$fn:"human_round_trip"(uint64 s, uint64 n) -> uint64 {
    $var: TimeDuration d <- TimeDuration_new(s, n); $var: TimeDuration p;
    time_format_human_duration(&d, tb[0:200], &tlen);
    $if (time_parse_human_duration(tb[0:tlen], &p) < 0) { $ret 2; }
    $ret (TimeDuration_compare(&d, &p) == 0) as uint64;
}'
cat > "$OUT/dur.awk" <<'XX'
function idiv(a, b,    r) { r = a % b; return (a - r) / b }
function rnd(n) { seed = (seed * 16807) % 2147483647; return seed % n }
function big(    k, v) { k = rnd(5); v = rnd(2147483647) * 4294967296 + rnd(4294967296); if (k == 0) return v; if (k == 1) return rnd(100000); if (k == 2) return v * 4 + rnd(4); if (k == 3) return 18446744073709551615 - rnd(1000); return rnd(1000000) * 1000000 }
BEGIN {
    seed = 31; M = 18446744073709551616; split("1 1000 1000000 1000000000 60000000000 3600000000000 999999937 7 123456789012", U, " ")
    for (i = 1; i <= 120; i++) {
        s = big(); if (s >= M) s = M - 1; n = rnd(1000000000); if (rnd(4) == 0) n = 0
        tot = s * 1000000000 + n
        printf "N %d %d %d %d\n", i, s, n, 0
        hi = idiv(tot, M); lo = tot % M
        printf "chk_u(\"nanos_hi_%d\", nanos_hi(%d, %d), %d);\nchk_u(\"nanos_lo_%d\", nanos_lo(%d, %d), %d);\n", i, s, n, hi, i, s, n, lo
        mic = idiv(tot, 1000); printf "chk_u(\"micros_hi_%d\", micros_hi(%d, %d), %d);\nchk_u(\"micros_lo_%d\", micros_lo(%d, %d), %d);\n", i, s, n, idiv(mic, M), i, s, n, mic % M
        mil = idiv(tot, 1000000); printf "chk_u(\"millis_hi_%d\", millis_hi(%d, %d), %d);\nchk_u(\"millis_lo_%d\", millis_lo(%d, %d), %d);\n", i, s, n, idiv(mil, M), i, s, n, mil % M
        sat = (tot >= M) ? M - 1 : tot; printf "chk_u(\"sat_nanos_%d\", sat_nanos(%d, %d), %d);\n", i, s, n, sat
        sat = (mil >= M) ? M - 1 : mil; printf "chk_u(\"sat_millis_%d\", sat_millis(%d, %d), %d);\n", i, s, n, sat
        s2 = big(); if (s2 >= M) s2 = M - 1; n2 = rnd(1000000000); tot2 = s2 * 1000000000 + n2
        # add
        sum = tot + tot2; ovf = (sum >= M * 1000000000)
        printf "chk_i(\"add_status_%d\", add_r(%d, %d, %d, %d, 0), %d);\n", i, s, n, s2, n2, ovf ? -13923 : 0
        if (!ovf) printf "chk_u(\"add_secs_%d\", add_s(%d, %d, %d, %d, 0), %d);\nchk_u(\"add_nanos_%d\", add_n(%d, %d, %d, %d, 0), %d);\n", i, s, n, s2, n2, idiv(sum, 1000000000), i, s, n, s2, n2, sum % 1000000000
        # sub
        printf "chk_i(\"sub_status_%d\", add_r(%d, %d, %d, %d, 1), %d);\n", i, s, n, s2, n2, (tot < tot2) ? -13923 : 0
        if (tot >= tot2) { d = tot - tot2; printf "chk_u(\"sub_secs_%d\", add_s(%d, %d, %d, %d, 1), %d);\nchk_u(\"sub_nanos_%d\", add_n(%d, %d, %d, %d, 1), %d);\n", i, s, n, s2, n2, idiv(d, 1000000000), i, s, n, s2, n2, d % 1000000000 }
        d = (tot >= tot2) ? tot - tot2 : tot2 - tot
        printf "chk_u(\"abs_diff_secs_%d\", add_s(%d, %d, %d, %d, 2), %d);\nchk_u(\"abs_diff_nanos_%d\", add_n(%d, %d, %d, %d, 2), %d);\n", i, s, n, s2, n2, idiv(d, 1000000000), i, s, n, s2, n2, d % 1000000000
        printf "chk_i(\"compare_%d\", cmp(%d, %d, %d, %d), %d);\n", i, s, n, s2, n2, (tot < tot2) ? -1 : (tot > tot2) ? 1 : 0
        # scale
        k = rnd(4294967295) + 1; if (rnd(3) == 0) k = rnd(20) + 1
        p = tot * k; po = (p >= M * 1000000000)
        printf "chk_u(\"mul_secs_%d\", scale_s(%d, %d, %d, 0), %s);\n", i, s, n, k, po ? "18446744073709551615" : sprintf("%d", idiv(p, 1000000000))
        if (!po) printf "chk_u(\"mul_nanos_%d\", scale_n(%d, %d, %d, 0), %d);\n", i, s, n, k, p % 1000000000
        q = idiv(tot, k); printf "chk_u(\"div_secs_%d\", scale_s(%d, %d, %d, 1), %d);\nchk_u(\"div_nanos_%d\", scale_n(%d, %d, %d, 1), %d);\n", i, s, n, k, idiv(q, 1000000000), i, s, n, k, q % 1000000000
        # rounding
        u = U[rnd(9) + 1]; us = idiv(u, 1000000000); un = u % 1000000000
        r = tot % u; fl = tot - r; ce = (r == 0) ? tot : fl + u
        two = 2 * r; rd = fl; if (r != 0 && (two > u || (two == u && (idiv(tot, u) % 2 == 1)))) rd = fl + u
        # a unit that does not divide into 1e9 ns pieces exactly still has secs and nanos fields
        mx = M * 1000000000
        for (m = 1; m <= 3; m++) {
            v = (m == 1) ? fl : (m == 2) ? ce : rd
            if (v >= mx) printf "chk_u(\"round_overflow_%d_%d\", round_s(%d, %d, %d, %d, %d), 18446744073709551615);\n", i, m, s, n, us, un, m
            else printf "chk_u(\"round_secs_%d_%d\", round_s(%d, %d, %d, %d, %d), %d);\nchk_u(\"round_nanos_%d_%d\", round_n(%d, %d, %d, %d, %d), %d);\n", i, m, s, n, us, un, m, idiv(v, 1000000000), i, m, s, n, us, un, m, v % 1000000000
        }
    }
    # signed 128 bit nanoseconds
    seed = 77
    for (i = 1; i <= 80; i++) {
        mag = (rnd(2147483647) * 4294967296 + rnd(4294967296)) * (rnd(3) == 0 ? 1 : (rnd(2) == 0 ? 1000 : 16777216)) + rnd(1000000000)
        if (rnd(2) == 0) mag = rnd(1000000000)
        neg = rnd(2); nv = neg ? -mag : mag
        secs = idiv(mag, 1000000000); ns = mag % 1000000000
        if (neg) { secs = -secs; ns = -ns }
        u = nv < 0 ? nv + M * M : nv
        hi = idiv(u, M); lo = u % M; if (hi >= M / 2) hi = hi - M
        printf "chk_i(\"i128_secs_%d\", sd_from_i128_secs(%d, %d), %d);\nchk_i(\"i128_nanos_%d\", sd_from_i128_nanos(%d, %d), %d);\n", i, hi, lo, secs, i, hi, lo, ns
        printf "chk_i(\"i128_roundtrip_hi_%d\", sd_roundtrip_hi(%d, %d), %d);\nchk_u(\"i128_roundtrip_lo_%d\", sd_roundtrip_lo(%d, %d), %d);\n", i, hi, lo, hi, i, hi, lo, lo
    }
    # text forms
    seed = 9
    for (i = 1; i <= 120; i++) {
        t = rnd(1100000) * rnd(1000000) + rnd(100); n = rnd(1000000000); k = rnd(6); if (k == 0) n = 0; if (k == 1) n = rnd(1000) * 1000000; if (k == 2) { t = rnd(100); }
        h = idiv(t, 3600); mi = idiv(t, 60) % 60; se = t % 60
        iso = "PT"; if (t == 0 && n == 0) iso = iso "0S"
        else { if (h > 0) iso = iso h "H"; if (mi > 0) iso = iso mi "M"
            if (se > 0 || n > 0) { iso = iso se; if (n > 0) { f = sprintf("%09d", n); sub(/0+$/, "", f); iso = iso "." f } iso = iso "S" } }
        d = idiv(t, 86400); hh = idiv(t, 3600) % 24
        hum = ""; if (d > 0) hum = hum (hum == "" ? "" : " ") d "d"; if (hh > 0) hum = hum (hum == "" ? "" : " ") hh "h"; if (mi > 0) hum = hum (hum == "" ? "" : " ") mi "m"; if (se > 0) hum = hum (hum == "" ? "" : " ") se "s"
        ms = idiv(n, 1000000); us = idiv(n, 1000) % 1000; nn = n % 1000
        if (ms > 0) hum = hum (hum == "" ? "" : " ") ms "ms"; if (us > 0) hum = hum (hum == "" ? "" : " ") us "us"; if (nn > 0) hum = hum (hum == "" ? "" : " ") nn "ns"
        if (hum == "") hum = "0s"
        printf "chk_str(\"iso_%d\", iso_of(%d, %d), \"%s\");\nchk_str(\"human_%d\", human_of(%d, %d), \"%s\");\n", i, t, n, iso, i, t, n, hum
        printf "chk_u(\"iso_round_trip_%d\", iso_round_trip(%d, %d), 1);\nchk_u(\"human_round_trip_%d\", human_round_trip(%d, %d), 1);\n", i, t, n, i, t, n
    }
}
XX
gawk -M -f "$OUT/dur.awk" > "$OUT/dur.lines"
gen_group duration_arithmetic_against_gawk
while IFS= read -r line; do case $line in N\ *) continue ;; esac; gen_check "$line"; done < "$OUT/dur.lines"
rm -f "$OUT/dur.awk" "$OUT/dur.lines"
gen_finish
if [ -n "$CHK" ]; then gen_compare duration_math "$OUT" "$HERE" || exit 1; echo "gen_duration: current"; fi
