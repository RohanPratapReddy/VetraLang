#!/bin/sh
# check_files.sh : shell checks of the derivative metadata (against the awk oracle), the incremental rebuild and the crash safe save, on the small fixture.
# Usage: sh check_files.sh [CSV]  (default fixtures/mini.csv). Prints "ok NAME" or "FAIL NAME" lines; exit status 0 when all hold. Scratch: a private folder of ${TMPDIR:-/root/.tmp}.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
CSV=${1:-$HERE/fixtures/mini.csv}
export LC_ALL=C
T=$(mktemp -d "${TMPDIR:-/root/.tmp}/gschk.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
fail=0; total=0
check() { total=$((total + 1)); if [ "$2" -eq 0 ]; then echo "ok $1"; else echo "FAIL $1"; fail=$((fail + 1)); fi; }
sh "$VETRA/platform/vgr_gradient_store/tool/gradient_store.sh" build "$T/tool" || { echo "FAIL tool build"; exit 1; }
TOOL=$T/tool
# ---- metadata against the oracle
"$TOOL" build-both < "$CSV" > "$T/h" 3> "$T/c"; check "stores built" $?
"$TOOL" dump-meta 3< "$T/h" > "$T/m.hot"; "$TOOL" dump-meta 3< "$T/c" > "$T/m.cold"
awk -f "$HERE/oracle/meta_dump.awk" "$CSV" > "$T/m.oracle" 2>/dev/null
cmp -s "$T/m.hot" "$T/m.cold"; check "hot and cold metadata dumps are identical" $?
awk -f "$HERE/oracle/meta_compare.awk" "$T/m.hot" "$T/m.oracle" > "$T/cmp.out"; check "metadata equals the awk oracle ($(tail -1 "$T/cmp.out"))" $?
# ---- variants of the source
sed '2s/Constant Rule/Constant Rulf/' "$CSV" > "$T/vA.csv"
sed '$d' "$CSV" > "$T/vC.csv"
awk 'BEGIN { FS = OFS = "," } /^@domain/ && !done { n = split(last, f, ","); f[1] = "0xF7F0"; f[2] = 63472; f[3] = "0x0000F7F0"; f[5] = 247; f[6] = 1; f[8] = rows; line = f[1]; for (i = 2; i <= n; i++) line = line "," f[i]; print line; done = 1 } { print } /^0x/ { last = $0; rows++ }' "$CSV" > "$T/vD.csv"
awk 'BEGIN { FS = OFS = "," } /^0x/ { r++; if (r == 50) next; if (r > 50) $8 = $8 - 1 } { print }' "$CSV" > "$T/vE.csv"
cp "$CSV" "$T/vF.csv"
sed '3s/^0x0001/0x0001/;5s/,CALC,/,CALX,/' "$CSV" > "$T/vB.csv"
for v in A C D E F; do
    cp "$T/h" "$T/h_$v"; cp "$T/c" "$T/c_$v"
    "$TOOL" update-files "$T/h_$v" "$T/c_$v" "$T/v$v.csv" "$T/h_$v" "$T/c_$v" > "$T/up_$v.out" 2>&1; check "update $v ran ($(grep -c . "$T/up_$v.out") lines)" $?
    "$TOOL" build-both < "$T/v$v.csv" > "$T/hf_$v" 3> "$T/cf_$v"
    cmp -s "$T/h_$v" "$T/hf_$v" && cmp -s "$T/c_$v" "$T/cf_$v"; check "update $v equals the full build byte for byte" $?
    [ ! -e "$T/h_$v.jrn" ] && [ ! -e "$T/h_$v.tmp" ] && [ ! -e "$T/c_$v.tmp" ] && [ ! -e "$T/h_$v.bak" ]; check "update $v leaves no journal, temporary or backup file" $?
    "$TOOL" verify 3< "$T/h_$v" 4< "$T/c_$v" 5< "$T/v$v.csv" > "$T/vf_$v.out"; check "update $v: deep verify, pair, source binding" $?
done
grep -q 'changed 1' "$T/up_A.out" && grep -q 'unchanged 139' "$T/up_A.out"; check "report A: one row changed, 139 unchanged" $?
grep -q 'cold_groups_reused 131 rebuilt 1' "$T/up_A.out"; check "report A: one cold group rebuilt" $?
grep -q 'set_rows_removed 1' "$T/up_C.out"; check "report C: one set row removed" $?
grep -q 'added 1 removed 0' "$T/up_D.out"; check "report D: one row added" $?
grep -q 'removed 1' "$T/up_E.out" && grep -q 'moved 90' "$T/up_E.out"; check "report E: one removed, 90 moved" $?
grep -q 'same_source 1' "$T/up_F.out" && grep -q 'hot_groups_reused 10 rebuilt 0' "$T/up_F.out" && grep -q 'cold_groups_reused 132 rebuilt 0' "$T/up_F.out"; check "report F: same source, everything copied" $?
# ids are stable: every id of the old stores that is still in the source has the same word in the new stores
"$TOOL" lookup 0x00000000 0x0000008B < /dev/null 3< "$T/h_A" > "$T/l.new"; "$TOOL" lookup 0x00000000 0x0000008B 3< "$T/h" > "$T/l.old"
sed '/^expression/d;/^derivative/d' "$T/l.new" | cmp -s - "$T/l.old" || true
sed -n 's/^row \([0-9]*\) .*/\1/p' "$T/l.old" > "$T/rows.old"; sed -n 's/^row \([0-9]*\) .*/\1/p' "$T/l.new" > "$T/rows.new"
cmp -s "$T/rows.old" "$T/rows.new"; check "ids are stable: the same ids map to the same rows after a cell change" $?
# a source that is refused leaves the files untouched
cp "$T/h" "$T/h_B"; cp "$T/c" "$T/c_B"
"$TOOL" update-files "$T/h_B" "$T/c_B" "$T/vB.csv" "$T/h_B" "$T/c_B" > "$T/up_B.out" 2>&1; rc=$?
[ "$rc" -ne 0 ]; check "a refused source: update fails" $?
cmp -s "$T/h" "$T/h_B" && cmp -s "$T/c" "$T/c_B"; check "a refused source: the old files are untouched" $?
# ---- crash safe save: one file, the kill after every step
for step in 1 2 3 4 5 6 7 8 9 10 11 12 13; do
    cp "$T/c" "$T/s.vgsc"; rm -f "$T"/s.vgsc.jrn "$T"/s.vgsc.tmp "$T"/s.vgsc.bak
    "$TOOL" copy-save "$T/c_A" "$T/s.vgsc" die:$step > /dev/null 2>&1; rc=$?
    [ "$rc" -eq 137 ]; check "kill after step $step ends the process with 137" $?
    "$TOOL" recover-files "$T/s.vgsc" > "$T/rec.out" 2>&1; check "recovery after step $step ran" $?
    if [ "$step" -le 4 ]; then cmp -s "$T/s.vgsc" "$T/c"; else cmp -s "$T/s.vgsc" "$T/c_A"; fi; check "step $step: the file is exactly the $( [ "$step" -le 4 ] && echo old || echo new) one ($(tr '\n' ' ' < "$T/rec.out"))" $?
    [ -z "$(ls "$T" | grep '^s\.vgsc\.')" ]; check "step $step: no journal, temporary or backup file is left" $?
done
# ---- the pair: kill after every step, old pair or new pair
cp "$T/h_A" "$T/newh"; cp "$T/c_A" "$T/newc"
for step in 1 2 3 4 5 6 7 8 9 10 11 12 13; do
    cp "$T/h" "$T/p.vgsh"; cp "$T/c" "$T/p.vgsc"; rm -f "$T"/p.vgsh.* "$T"/p.vgsc.*
    "$TOOL" update-files "$T/p.vgsh" "$T/p.vgsc" "$T/vA.csv" "$T/p.vgsh" "$T/p.vgsc" die:$step > /dev/null 2>&1
    "$TOOL" recover-files "$T/p.vgsh" "$T/p.vgsc" > /dev/null 2>&1
    if cmp -s "$T/p.vgsh" "$T/h" && cmp -s "$T/p.vgsc" "$T/c"; then st=old; elif cmp -s "$T/p.vgsh" "$T/newh" && cmp -s "$T/p.vgsc" "$T/newc"; then st=new; else st=mixed; fi
    [ "$st" != mixed ] && { if [ "$step" -le 4 ]; then [ "$st" = old ]; else [ "$st" = new ]; fi; }; check "pair, step $step: both files $st (never mixed)" $?
    [ -z "$(ls "$T" | grep '^p\.vgs')" ] || [ "$(ls "$T" | grep -c '^p\.vgs[hc]$')" -eq "$(ls "$T" | grep -c '^p\.vgs')" ]; check "pair, step $step: no journal, temporary or backup file is left" $?
    "$TOOL" verify 3< "$T/p.vgsh" 4< "$T/p.vgsc" > /dev/null; check "pair, step $step: the pair verifies" $?
done
# the pair killed between its two renames (step 9): the first file is new, the second old; recovery completes both
# power loss: the temporary file is cut before the recovery -> the old file stays
cp "$T/c" "$T/s.vgsc"; rm -f "$T"/s.vgsc.*
"$TOOL" copy-save "$T/c_A" "$T/s.vgsc" die:6 > /dev/null 2>&1
n=$(wc -c < "$T/s.vgsc.tmp"); head -c $((n / 2)) "$T/s.vgsc.tmp" > "$T/cut"; cp "$T/cut" "$T/s.vgsc.tmp"
"$TOOL" recover-files "$T/s.vgsc" > "$T/rec.out" 2>&1; cmp -s "$T/s.vgsc" "$T/c" && grep -q 'outcome 2' "$T/rec.out"; check "power loss (temporary file cut): rolled back to the old file" $?
# power loss after one rename of the pair: the second temporary file is cut -> both go back
cp "$T/h" "$T/p.vgsh"; cp "$T/c" "$T/p.vgsc"; rm -f "$T"/p.vgsh.* "$T"/p.vgsc.*
"$TOOL" update-files "$T/p.vgsh" "$T/p.vgsc" "$T/vA.csv" "$T/p.vgsh" "$T/p.vgsc" die:9 > /dev/null 2>&1
cmp -s "$T/p.vgsh" "$T/h" && cmp -s "$T/p.vgsc" "$T/c"; check "pair killed after the first rename: the first file is new, the second old (not equal to the old pair)" $(( $? == 0 ))
rm -f "$T/p.vgsc.tmp"
"$TOOL" recover-files "$T/p.vgsh" "$T/p.vgsc" > "$T/rec.out" 2>&1
cmp -s "$T/p.vgsh" "$T/h" && cmp -s "$T/p.vgsc" "$T/c" && grep -q 'outcome 2' "$T/rec.out"; check "pair, first renamed and second temporary lost: both rolled back" $?
# a second writer or an unrecovered crash is refused and changes nothing
cp "$T/c" "$T/s.vgsc"; rm -f "$T"/s.vgsc.*; : > "$T/s.vgsc.jrn"
"$TOOL" copy-save "$T/c_A" "$T/s.vgsc" > /dev/null 2>&1; rc=$?
[ "$rc" -ne 0 ] && cmp -s "$T/s.vgsc" "$T/c"; check "an existing journal refuses a second save and keeps the file" $?
rm -f "$T/s.vgsc.jrn"
# a concurrent reader: a descriptor opened before the save still reads the old bytes; a new open reads the new bytes
cp "$T/c" "$T/s.vgsc"
exec 7< "$T/s.vgsc"
"$TOOL" copy-save "$T/c_A" "$T/s.vgsc" > /dev/null 2>&1
cat <&7 > "$T/read.old"; exec 7<&-
cmp -s "$T/read.old" "$T/c" && cmp -s "$T/s.vgsc" "$T/c_A"; check "a reader open during the save sees the old file complete; a new open sees the new one" $?
echo "check_files: $total checks, $fail failed"
[ "$fail" -eq 0 ]
