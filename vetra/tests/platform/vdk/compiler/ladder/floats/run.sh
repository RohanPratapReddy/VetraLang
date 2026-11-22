#!/bin/sh
# tests/platform/vdk/compiler/ladder/floats/run.sh : layer "ladder_floats" = language level 6 (floating-point numbers, rung A2 of the compiler ladder). Format: docs/.vetra/tests/platform/vdk/compiler/ladder/floats/FORMAT.md.
# Usage: sh run.sh      Environment: CANDIDATE (a ready compiler; default: the committed unit built by the primitive compiler), PRIMITIVE, TMPDIR, QUICK=1 (fewer baseline cases).
# Groups (every expectation comes from GNU as, hand values or a host oracle (IEEE 754 arithmetic of the host language, kept out of the repository), never from the compiler under test):
#   row/<id>           the row of ladder_templates_h.table == its text assembled by as (the whole text, ; as separator)
#   rows_used/<id>     the bytes of the row occur in the code of the compiled corpus
#   generator_*        the generator accepts the table, rejects a tampered copy and notices a stale part
#   case/<name>        the corpus below cases/: a .rej file is the exact diagnostic, an .rc file the exit status of the program, a .hex file the exact bytes the program writes to
#                      standard output (hexadecimal), no file only compiles
#   unchanged/<case>   the baseline lad.h.pin: sampled cases of levels 1 to 5 compile to the same bytes at their level and at --lang 6 (unchanged_six.sh)
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../../../" && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init ladder_floats
REF=$PRIMITIVE
TABLE=${FLOAT_TABLE:-$ROOT/platform/vdk/compiler/spec/ladder_templates_h.table}
TOOLS=$ROOT/platform/vdk/tools
if [ -z "${CANDIDATE:-}" ]; then
    "$REF" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$T_DIR/candidate" --arena-mb 64 > "$T_DIR/build.out" 2>&1 \
        || { t_fail build "the primitive compiler rejected the committed unit: $(head -c 300 "$T_DIR/build.out")"; t_summary; exit 1; }
    CANDIDATE=$T_DIR/candidate
fi
W=$T_DIR/w; mkdir -p "$W"
# ---- rows against GNU as
grep -v '^#' "$TABLE" | while IFS='	' read -r id holes hex text; do
    [ -n "$id" ] && printf '%s\t%s\t%s\n' "$id" "$holes" "$hex"
done > "$W/rows.txt"
while IFS='	' read -r id holes hex; do
    text=$(grep -v '^#' "$TABLE" | awk -F'\t' -v id="$id" '$1 == id { print $4 }')
    printf '%s\n' "$text" | awk '{ t = $0; sub(/ \(.*$/, "", t); n = split(t, parts, " ; "); for (i = 1; i <= n; i++) print parts[i] }' > "$W/row.lst"
    { echo ".intel_syntax noprefix"; echo ".text"; cat "$W/row.lst"; } > "$W/row.s"
    if as "$W/row.s" -o "$W/row.o" 2> "$W/as.err" && objcopy -O binary -j .text "$W/row.o" "$W/row.bin"; then
        got=$(od -An -v -tx1 "$W/row.bin" | tr -d ' \n')
        [ "$got" = "$hex" ] && t_pass "row/$id" || t_fail "row/$id" "row bytes $hex, GNU as gives $got"
    else
        t_fail "row/$id" "as rejects the text: $(head -c 200 "$W/as.err")"
    fi
    [ "$holes" = "-" ] || t_fail "row/$id" "a row of this table has no hole, found $holes"
done < "$W/rows.txt"
# ---- the corpus
: > "$W/dumps.txt"
for f in "$HERE"/cases/*.vtra; do
    b=$(basename "$f" .vtra); d=$HERE/cases
    fl=--lang\ 6; [ -f "$d/$b.flags" ] && fl=$(cat "$d/$b.flags")
    rm -f "$W/prog"
    # shellcheck disable=SC2086
    ( cd "$d" && env -i "$CANDIDATE" "$b.vtra" -o "$W/prog" $fl > "$W/c.out" 2> "$W/c.err" < /dev/null ); rc=$?
    if [ -f "$d/$b.rej" ]; then
        want=$(awk -F'\t' -v f="$b.vtra" '{ printf "[%s] %s (%s:%s)", $1, $4, ($2 == "-" ? f : $2), $3 }' "$d/$b.rej")
        got=$(cat "$W/c.err")
        if [ "$rc" = 1 ] && [ ! -e "$W/prog" ] && [ "$got" = "$want" ]; then t_pass "case/$b"; else t_fail "case/$b" "want exit 1 and '$want', got exit $rc and '$got'"; fi
        continue
    fi
    [ "$rc" = 0 ] || { t_fail "case/$b" "rejected: $(head -c 200 "$W/c.err")"; continue; }
    ( cd "$d" && env -i "$CANDIDATE" "$b.vtra" -o "$W/o" $fl --dump-code 2> /dev/null < /dev/null ) | tr -d '\n' >> "$W/dumps.txt"
    if [ -f "$d/$b.rc" ]; then
        ( cd "$W" && env -i timeout 5 ./prog > "$W/p.out" 2> /dev/null < /dev/null ); prc=$?
        [ "$prc" = "$(cat "$d/$b.rc")" ] && t_pass "case/$b" || t_fail "case/$b" "exit status $prc, want $(cat "$d/$b.rc")"
    elif [ -f "$d/$b.hex" ]; then
        got=$( cd "$W" && env -i timeout 5 ./prog 2> /dev/null < /dev/null | od -An -v -tx1 | tr -d ' \n' )
        [ "$got" = "$(cat "$d/$b.hex")" ] && t_pass "case/$b" || t_fail "case/$b" "output $got, want $(cat "$d/$b.hex")"
    else t_pass "case/$b"; fi
done
# ---- the integer exponent grid against the awk replay of the algorithm of 15.10.1 (power_grid.awk): bit exact, both widths
for pw in double single; do
    awk -v mode=src -v width=$pw -f "$HERE/power_grid.awk" > "$W/grid_$pw.vtra" 2> "$W/grid.err" || { t_fail "power_grid/$pw" "the generator failed: $(head -c 200 "$W/grid.err")"; continue; }
    want=$(awk -v mode=hex -v width=$pw -f "$HERE/power_grid.awk")
    rm -f "$W/grid_$pw"
    if ! ( cd "$W" && env -i "$CANDIDATE" "grid_$pw.vtra" -o "$W/grid_$pw" --lang 6 > "$W/c.out" 2> "$W/c.err" < /dev/null ); then t_fail "power_grid/$pw" "rejected: $(head -c 200 "$W/c.err")"; continue; fi
    got=$( cd "$W" && env -i timeout 5 "./grid_$pw" 2> /dev/null < /dev/null | od -An -v -tx1 | tr -d ' \n' )
    if [ "$got" = "$want" ]; then t_pass "power_grid/$pw"; else t_fail "power_grid/$pw" "the output differs from the awk replay (first difference at byte $(printf '%s\n%s\n' "$got" "$want" | awk 'NR == 1 { a = $0 } NR == 2 { n = length(a); for (i = 1; i <= n; i += 2) if (substr(a, i, 2) != substr($0, i, 2)) { print (i - 1) / 2; exit } }'))"; fi
done
# ---- every row is emitted by a program of the corpus
while IFS='	' read -r id holes hex; do
    if grep -q "$hex" "$W/dumps.txt"; then t_pass "rows_used/$id"; else t_fail "rows_used/$id" "the bytes $hex of the row never occur in the compiled corpus"; fi
done < "$W/rows.txt"
# ---- the generator
awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "negate_double" { $3 = $3 "0" } { print }' "$TABLE" > "$W/table.bad"
if sh "$TOOLS/generate_templates.sh" --float-table "$W/table.bad" --float-stdout > /dev/null 2> "$W/g.err"; then t_fail generator_tamper "generator accepted a tampered table"; else t_pass generator_tamper; fi
{ cat "$TABLE"; printf 'extra_row\t-\t90\tnop\n'; } > "$W/table.more"
if sh "$TOOLS/generate_templates.sh" --check --float-table "$W/table.more" > /dev/null 2>&1; then t_fail generator_stale "--check accepted a part that lacks a row"; else t_pass generator_stale; fi
if sh "$TOOLS/generate_templates.sh" --check > "$W/g.out" 2>&1 && grep -q 'float part is up to date' "$W/g.out"; then t_pass generator_current; else t_fail generator_current "$(tail -n 3 "$W/g.out")"; fi
# ---- the baseline: sampled cases of levels 1 to 5 at their level and at --lang 6
if CANDIDATE=$CANDIDATE PRIMITIVE=$PRIMITIVE QUICK=${QUICK:-1} QSTEP=${QSTEP:-24} sh "$HERE/unchanged_six.sh" > "$W/u6.out" 2>&1; then
    t_pass "unchanged/$(tail -n 1 "$W/u6.out" | tr -d '\n')"
else t_fail unchanged "$(grep -m 3 '^FAIL' "$W/u6.out" | tr '\n' ' ') $(tail -n 1 "$W/u6.out")"; fi
t_summary
