#!/bin/sh
# run_full.sh [CSV] : the catalog gate of the gradient stores (about five minutes). Builds both stores from derivatives-unified.csv with the tool, then checks
#   1 determinism (a second build is byte identical)           2 deep verify of both images, hot and cold pairing, source binding
#   3 the cold store exports the source byte for byte           4 every cell of the cold store equals the independent awk oracle (all 44 columns of all rows)
#   5 every hot covered cell equals the awk oracle              6 row counts of the source by class equal the counts of the stores
#   7 migration over the whole hot store: pack every group, swap every group out, promote all back, pair check
#   8 derivative metadata equals the awk oracle (rows, branches, counts)   9 incremental update equals the full build, crash recovery of a pair
# Prints "ok <check>" lines; exit status 0 only when every check holds. Scratch files live in a private folder of ${TMPDIR:-/root/.tmp} and are removed at the end.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
CSV=${1:-$VETRA/../docs/adv-math-calc/calculus/grad/derivatives-unified.csv}
export LC_ALL=C
export TMPDIR=${TMPDIR:-/root/.tmp}
T=$(mktemp -d "${TMPDIR:-/root/.tmp}/vgrfull.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
fail=0
check() { if [ "$2" -eq 0 ]; then echo "ok $1"; else echo "FAIL $1"; fail=1; fi; }
sh "$VETRA/platform/vgr_gradient_store/tool/gradient_store.sh" build "$T/tool" || { echo "FAIL tool build"; exit 1; }
"$T/tool" build-both < "$CSV" > "$T/hot" 3> "$T/cold"; check "both stores built" $?
"$T/tool" build-both < "$CSV" > "$T/hot2" 3> "$T/cold2"; check "second build ran" $?
cmp -s "$T/hot" "$T/hot2" && cmp -s "$T/cold" "$T/cold2"; check "two builds are byte identical" $?
rm -f "$T/hot2" "$T/cold2"
"$T/tool" verify 3< "$T/hot" 4< "$T/cold" 5< "$CSV" > "$T/verify.out"; check "deep verify, pair check and source binding" $?
[ "$(grep -c '^ok' "$T/verify.out")" -eq 4 ]; check "four verify stages reported" $?
"$T/tool" export-csv 3< "$T/cold" > "$T/export.csv"; check "export ran" $?
cmp -s "$T/export.csv" "$CSV"; check "cold export equals the source byte for byte" $?
rm -f "$T/export.csv"
"$T/tool" dump-cold 3< "$T/cold" > "$T/dump.cold"
awk -v mode=cold -f "$HERE/oracle/cell_dump.awk" "$CSV" > "$T/oracle.cold"
cmp -s "$T/dump.cold" "$T/oracle.cold"; check "every cell of the cold store equals the oracle" $?
[ "$(wc -l < "$T/oracle.cold")" -eq $(( $(awk 'END { print NR - 1 }' "$CSV") * 44 )) ]; check "the oracle covered rows times 44 cells" $?
rm -f "$T/dump.cold" "$T/oracle.cold"
"$T/tool" dump-hot 3< "$T/hot" > "$T/dump.hot"
awk -v mode=hot -f "$HERE/oracle/cell_dump.awk" "$CSV" > "$T/oracle.hot"
cmp -s "$T/dump.hot" "$T/oracle.hot"; check "every hot covered cell equals the oracle" $?
rm -f "$T/dump.hot" "$T/oracle.hot"
"$T/tool" stats 3< "$T/hot" 4< "$T/cold" > "$T/stats.out"
want_e=$(grep -c '^0x' "$CSV"); want_d=$(grep -c '^@domain' "$CSV"); want_s=$(grep -c '^@set' "$CSV")
[ "$(sed -n 's/^entry rows //p' "$T/stats.out")" -eq "$want_e" ] && [ "$(sed -n 's/^domain rows //p' "$T/stats.out")" -eq "$want_d" ] && [ "$(sed -n 's/^set rows //p' "$T/stats.out")" -eq "$want_s" ]; check "row counts by class equal the source ($want_e, $want_d, $want_s)" $?
"$T/tool" lookup 0x00000000 0x0000008B 0x0000F7FF 3< "$T/hot" > "$T/lookup.out"
grep -q '^row 0 tag 1$' "$T/lookup.out" && grep -q '^expression Constant Rule' "$T/lookup.out"; check "lookup of known ids" $?
"$T/tool" migrate-check 3< "$T/hot" 4< "$T/cold" > "$T/migrate.out"; check "migration over every group" $?
grep -q '^ok pair after promote$' "$T/migrate.out" && grep -q '^ok deep with swapped groups$' "$T/migrate.out"; check "migration results verified" $?
# 8 derivative metadata: both stores equal each other and the awk oracle on every row, branch and count line
"$T/tool" dump-meta 3< "$T/hot" > "$T/m.hot"; "$T/tool" dump-meta 3< "$T/cold" > "$T/m.cold"
cmp -s "$T/m.hot" "$T/m.cold"; check "hot and cold metadata dumps are identical" $?
awk -f "$HERE/oracle/meta_dump.awk" "$CSV" > "$T/m.oracle" 2>/dev/null
awk -f "$HERE/oracle/meta_compare.awk" "$T/m.hot" "$T/m.oracle" > "$T/m.cmp"; check "metadata of all rows, branches and counts equals the awk oracle ($(tail -1 "$T/m.cmp"))" $?
grep '^counts' "$T/m.hot" | awk -F'\t' '{ print "metadata counts: symbolic " $2 ", numeric_fallback " $3 ", not_applicable " $4 ", agreeing with the catalog text " $5 }'
awk -F'\t' '$1 == "row" { n[$3]++ } END { exit !(n[1] + n[2] + n[0] == '"$want_e"') }' "$T/m.hot"; check "every entry row has a method" $?
rm -f "$T/m.hot" "$T/m.cold" "$T/m.oracle"
# 9 incremental rebuild and crash safe save on the whole catalog: one corrected cell, update against the full build, then a pair killed after the first rename
sed '2s/Constant Rule/Constant Rulf/' "$CSV" > "$T/vA.csv"
cp "$T/hot" "$T/uh"; cp "$T/cold" "$T/uc"
s0=$(date +%s); "$T/tool" update-files "$T/uh" "$T/uc" "$T/vA.csv" "$T/uh" "$T/uc" > "$T/update.out"; check "update of one cell ran" $?; s1=$(date +%s)
"$T/tool" build-both < "$T/vA.csv" > "$T/fh" 3> "$T/fc"; s2=$(date +%s)
cmp -s "$T/uh" "$T/fh" && cmp -s "$T/uc" "$T/fc"; check "update equals the full build byte for byte (update $((s1 - s0)) s, full build $((s2 - s1)) s)" $?
grep -q 'changed 1' "$T/update.out" && grep -q 'unchanged 48960' "$T/update.out"; check "one row changed, 48960 unchanged" $?
grep -E 'groups_reused' "$T/update.out" | tr '\n' ' '; echo
rm -f "$T/fh" "$T/fc"
"$T/tool" verify 3< "$T/uh" 4< "$T/uc" 5< "$T/vA.csv" > /dev/null; check "updated pair verifies deep and against the new source" $?
cp "$T/hot" "$T/ph"; cp "$T/cold" "$T/pc"
"$T/tool" update-files "$T/ph" "$T/pc" "$T/vA.csv" "$T/ph" "$T/pc" die:9 > /dev/null 2>&1; [ $? -eq 137 ]; check "pair killed after the first rename" $?
"$T/tool" recover-files "$T/ph" "$T/pc" > /dev/null; cmp -s "$T/ph" "$T/uh" && cmp -s "$T/pc" "$T/uc"; check "recovery completes the pair to the new stores" $?
cp "$T/stats.out" "${GS_STATS_OUT:-/dev/null}" 2>/dev/null
cat "$T/stats.out" | sed -n '1,8p'
[ "$fail" -eq 0 ] && echo "run_full: all checks passed"
exit $fail
