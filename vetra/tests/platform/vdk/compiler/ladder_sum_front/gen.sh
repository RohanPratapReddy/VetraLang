#!/bin/sh
# gen.sh : the cases of ladder_sum_front that are too long to write by hand: a $match of 4097 arms (one past MATCH_ARM_MAX) is rejected at the first token of
# the last arm (4096 literal arms and a wildcard make 4097; the corpus category match_statements owns the accepted match of exactly 4096 arms).
# The line of the diagnostic follows from the layout of the generated text (arm i is on line i + 4),
# the counts are constants of the generator, never the result of a compiler. Usage: sh gen.sh      REGEN_CHECK=1 sh gen.sh   writes nothing and fails when
# a committed file differs.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
OUT=$HERE/cases
W=$(mktemp -d "${TMPDIR:-/tmp}/sumfrontgen.XXXXXX") || exit 99
trap 'rm -rf "$W"' EXIT

# arms N : the program with a $match of N arms, one integer literal per arm on its own line (line 1 is the function head, 2 the variable, 3 the match)
arms() {
    awk -v n="$1" 'BEGIN {
        print "$fn:\"main\"() -> int64 {"
        print "    $var: int64 x <- 0;"
        print "    $match: x {"
        for (i = 0; i < n; i++) printf "        %d => { },\n", i
        print "        _ => { }"
        print "    }"
        print "    $ret 0;"
        print "}"
    }'
}

arms 4096 > "$W/reject_match_over_the_arm_limit_reports_at_the_first_token_of_the_extra_arm.vtra"
# 4096 literal arms plus the wildcard is 4097 arms: the wildcard is the extra one, on line 4 + 4096 = 4100
printf 'ERR_BOOT_001\t-\t4100\ta $match has at most 4096 arms\n' > "$W/reject_match_over_the_arm_limit_reports_at_the_first_token_of_the_extra_arm.rej"

bad=0
for f in "$W"/*; do
    n=$(basename "$f")
    if [ -n "${REGEN_CHECK:-}" ]; then
        cmp -s "$f" "$OUT/$n" || { echo "FAIL gen: $n differs from the generator"; bad=1; }
    else
        cp "$f" "$OUT/$n"
    fi
done
[ "$bad" = 0 ] && echo "ladder_sum_front gen: ok"
exit "$bad"
