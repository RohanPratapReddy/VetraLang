#!/bin/sh
# gen/sum_calls.sh : the long-parameter-list cases of the category sum_calls: a function with the largest allowed number of parameters (255), all payload
# enums, called with a distinct value in every position, and a function with 40 payload enum parameters weighted by their position. The expected exit
# statuses are computed here by awk from the values and weights written into the programs (the weighted sum modulo 256), never by a compiler.
# Usage: sh gen/sum_calls.sh      REGEN_CHECK=1 sh gen/sum_calls.sh   writes nothing and fails when a committed file differs.
HERE=$(cd "$(dirname "$0")/.." && pwd)
export LC_ALL=C
OUT=$HERE/cases/sum_calls
W=$(mktemp -d "${TMPDIR:-/tmp}/sumcalls.XXXXXX") || exit 99
trap 'rm -rf "$W"' EXIT

# the largest parameter count: the callee reads the first, the middle and the last parameter with weights 1, 2 and 3; the constant 77 is added after
# the awk-computed correction (1 * 1 + 128 * 2 + 255 * 3 = 1022), so a correct call returns 77
awk 'BEGIN {
    print "$enum: E { A(int64) }"
    print "$fn:\"v\"(E e) -> int64 { $match: e { E::A(x) => { $ret x; } } $ret 0; }"
    printf "$fn:\"wide\"("
    for (i = 1; i <= 255; i++) { if (i > 1) printf ", "; printf "E p%d", i }
    print ") -> int64 {"
    corr = 1 * 1 + 128 * 2 + 255 * 3
    printf "    $ret v(p1) + v(p128) * 2 + v(p255) * 3 - %d + 77;\n", corr
    print "}"
    print "$fn:\"main\"() -> int64 {"
    printf "    $ret wide("
    for (i = 1; i <= 255; i++) { if (i > 1) printf ", "; printf "E::A(%d)", i }
    print ");"
    print "}"
}' > "$W/boundary_largest_parameter_count_with_enums_keeps_every_position.vtra"
echo 77 > "$W/boundary_largest_parameter_count_with_enums_keeps_every_position.rc"

# forty enum parameters, parameter i carries the value i mod 7 and the weight i
awk 'BEGIN {
    print "$enum: E { A(int64) }"
    print "$fn:\"v\"(E e) -> int64 { $match: e { E::A(x) => { $ret x; } } $ret 0; }"
    printf "$fn:\"weigh\"("
    for (i = 1; i <= 40; i++) { if (i > 1) printf ", "; printf "E p%d", i }
    print ") -> int64 {"
    printf "    $ret "
    for (i = 1; i <= 40; i++) { if (i > 1) printf " + "; printf "v(p%d) * %d", i, i }
    print ";"
    print "}"
    print "$fn:\"main\"() -> int64 {"
    printf "    $ret weigh("
    for (i = 1; i <= 40; i++) { if (i > 1) printf ", "; printf "E::A(%d)", i % 7 }
    print ");"
    print "}"
}' > "$W/hostile_many_enum_arguments_weighted_by_position.vtra"
awk 'BEGIN { s = 0; for (i = 1; i <= 40; i++) s += (i % 7) * i; print s % 256 }' > "$W/hostile_many_enum_arguments_weighted_by_position.rc"

bad=0
for f in "$W"/*; do
    n=$(basename "$f")
    if [ -n "${REGEN_CHECK:-}" ]; then
        cmp -s "$f" "$OUT/$n" || { echo "FAIL sum_calls: $n differs from the generator"; bad=1; }
    else
        cp "$f" "$OUT/$n"
    fi
done
[ "$bad" = 0 ] && echo "sum_calls: ok"
exit "$bad"
