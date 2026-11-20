#!/bin/sh
# convert.sh CONVERT_BINARY INODE_FLAGS_BINARY VETRA_DIR : checks of full mode: fixture oracle, structure of larger cases, memory bound, rejection, mutation, tree census.
CF=$1; IFL=$2; VETRA=$3
HERE=$(cd "$(dirname "$0")" && pwd)
T=$(mktemp -d "${TMPDIR:-/tmp}/feconv.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
bad=0
check() { if [ "$2" = "$3" ]; then echo "ok $1"; else echo "fail $1: got '$2' want '$3'"; bad=$((bad+1)); fi; }
"$IFL" | grep -v '^ok ' | sed 's/^/inode flags: /'
"$CF" < "$HERE/convert_cases/demo_sum.vtra" > "$T/demo"
check "demo_sum status and size" "$(head -n 1 "$T/demo" | cut -d' ' -f1-2)" "ok 156"
tail -n +2 "$T/demo" > "$T/demo.vbfs"
check "demo_sum listing equals the committed fixture" "$(cmp -s "$T/demo.vbfs" "$VETRA/tests/platform/vbf/demo_sum.vbfs" && echo same || echo different)" same
# mutation: another operator must change the listing
sed 's/s <- s + i;/s <- s - i;/' "$HERE/convert_cases/demo_sum.vtra" | "$CF" | tail -n +2 > "$T/mut.vbfs"
check "mutated source gives a different listing" "$(cmp -s "$T/mut.vbfs" "$VETRA/tests/platform/vbf/demo_sum.vbfs" && echo same || echo different)" different
# larger cases: converted, verified, expected summary line
for f in "$HERE"/convert_cases/*.vtra; do
    n=$(basename "$f" .vtra)
    [ -f "${f%.vtra}.expect" ] || continue
    check "case $n" "$("$CF" < "$f" | head -n 1)" "$(cat "${f%.vtra}.expect")"
done
# rejection with a named construct
printf '$fn:"f"(int64 a) -> int64 { $for (i in 0..a) { } $ret a; }\n' | "$CF" | head -n 1 > "$T/rej"
check "unsupported statement is named" "$(cut -d' ' -f1,3- "$T/rej")" "err statement not in the converted subset"
printf '$fn:"f"(int64 a) -> int64 { $ret g(a); }\n' | "$CF" | head -n 1 > "$T/rej"
check "unknown call is rejected" "$(cut -d' ' -f1,3- "$T/rej")" "err call of an unknown function"
# memory bound: the peak working cells of one function do not depend on the number of functions
gen() { awk -v n="$1" 'BEGIN { for (i = 0; i < n; i++) { printf("$fn:\"w%s\"(int32 n) -> int32 {\n    $var: int32 s <- 0;\n    $var: int32 i <- 0;\n    $while (i < n) { s <- s + i; i += 1; }\n    $ret s;\n}\n", w(i)) } } function w(i, s, d) { s = ""; do { d = i % 10; s = substr("abcdefghij", d + 1, 1) s; i = int(i / 10) } while (i > 0); return s }'; }
gen 1 | "$CF" | head -n 1 | cut -d' ' -f5 > "$T/p1"
gen 60 | "$CF" | head -n 1 | cut -d' ' -f5 > "$T/p60"
check "peak working cells independent of function count" "$(cat "$T/p60")" "$(cat "$T/p1")"
check "sixty functions convert" "$(gen 60 | "$CF" | head -n 1 | cut -d' ' -f1,3)" "ok 60"
# imports: a call of a function of an imported unit (signature scan, import entity)
check "imported call converts and verifies" "$(sh "$VETRA/platform/vdk/frontend/units/resolve.sh" "$HERE/convert_cases/imports/main.vtra" | "$CF" | head -n 1 | cut -d' ' -f1-3)" "ok 194 1"
check "imported struct pointer, str parameter and str result convert" "$(sh "$VETRA/platform/vdk/frontend/units/resolve.sh" "$HERE/convert_cases/imports_typed/main.vtra" | "$CF" | head -n 1 | cut -d' ' -f1-3)" "ok 292 1"
# a string comparison is refused (a pair is not a scalar), a sys call and a char literal convert
printf '$fn:"f"(str a, str b) -> int64 { $if (a == b) { $ret 1; } $ret 0; }\n' | "$CF" | head -n 1 > "$T/rej"
check "string comparison is named" "$(cut -d' ' -f1,3- "$T/rej")" "err comparison of slice or str values not in the converted subset"
printf '$fn:"f"(int64 a) -> int64 { $sys_exit(a); $ret \0470\047 as int64; }\n' | "$CF" | head -n 1 > "$T/rej"
check "sys call and char literal convert" "$(cut -d' ' -f1,3 "$T/rej")" "ok 1"
# census of the tree: every .vtra file the converter accepts
find "$VETRA" -name '*.vtra' -type f | LC_ALL=C sort > "$T/files"
RES=$VETRA/platform/vdk/frontend/units/resolve.sh
xargs -P 8 -I{} sh -c 'r=$(sh "$1" "$2" | "$0" 2>&1 | head -n 1); echo "$2|$r"' "$CF" "$RES" {} < "$T/files" > "$T/census"
echo "tree census: $(wc -l < "$T/census") files, converted and verified $(awk -F'|' '$2 ~ /^ok/' "$T/census" | wc -l), outside the converted subset $(awk -F'|' '$2 ~ /^err/' "$T/census" | wc -l)"
awk -F'|' '$2 ~ /^err/ {sub(/^err [0-9]+ /, "", $2); print $2}' "$T/census" | sort | uniq -c | sort -rn | head -40 | sed 's/^/  /'
[ $bad -eq 0 ]
