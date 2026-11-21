#!/bin/sh
# gen_tables.sh : writes the table driven units of the math suite (and their expectation files) from independent oracles (gawk -M exact integers).
# Usage: sh gen_tables.sh            write into this folder       sh gen_tables.sh --check   write into a scratch folder and compare
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
command -v gawk > /dev/null || { echo "SKIP(gawk)"; exit 0; }
MODE=write
[ "${1:-}" = "--check" ] && MODE=check
OUT=$HERE/math
if [ $MODE = check ]; then OUT=$(mktemp -d "${TMPDIR:-/tmp}/mathgen.XXXXXX") || exit 99; trap 'rm -rf "$OUT"' EXIT; fi
UNITS="int_table division_table numtheory_table counting_table prime_table bitutil_table"
for u in $UNITS; do
    gawk -M -f "$HERE/oracle.awk" -f "$HERE/gen_tables.awk" -f "$HERE/gen_numtheory.awk" -f "$HERE/gen_main.awk" -v unit=$u -v out="$OUT" || { echo "gen_tables.sh: generator failed for $u"; exit 1; }
done
if [ $MODE = check ]; then
    rc=0
    for u in $UNITS; do for ext in vtra expect; do cmp -s "$OUT/$u.$ext" "$HERE/math/$u.$ext" || { echo "gen_tables.sh --check: $u.$ext differs"; rc=1; }; done; done
    exit $rc
fi
echo "gen_tables.sh: wrote $UNITS"
