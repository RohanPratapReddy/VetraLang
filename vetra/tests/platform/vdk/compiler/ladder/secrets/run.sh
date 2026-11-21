#!/bin/sh
# tests/platform/vdk/compiler/ladder/secrets/run.sh : layer "ladder_secrets" = language level 4 (constant time and secrets, rung A1b of the compiler ladder). Format: docs/.vetra/tests/platform/vdk/compiler/ladder/secrets/FORMAT.md.
# Usage: sh run.sh      Environment: CANDIDATE (a ready compiler; default: the committed unit built by the primitive compiler), PRIMITIVE, TMPDIR, QUICK=1 (fewer baseline cases).
# Groups (every expectation comes from GNU as, objdump, hand values or shell arithmetic, never from the compiler under test):
#   row/<id>           the row of ladder_templates_f.table == its text assembled by as (the whole text, ; as separator)
#   branch_free/<id>   objdump decodes the row without a jump, call, return or conditional move
#   rows_used/<id>     the bytes of the row occur in the code of the compiled corpus
#   generator_*        the generator accepts the table, rejects a tampered copy and notices a stale part
#   case/<name>        the corpus below cases/: a .rej file is the exact diagnostic, an .rc file the exit status of the program, no file only compiles
#   timing             informational: cycles of the constant time and of the early exit compare for equal and unequal inputs (never fails)
#   unchanged/<case>   the baseline lad.f.pin: sampled cases of levels 1 to 3 compile to the same bytes at their level and at --lang 4 (unchanged_four.sh)
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../../../" && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init ladder_secrets
REF=$PRIMITIVE
TABLE=${SECRET_TABLE:-$ROOT/platform/vdk/compiler/spec/ladder_templates_f.table}
TOOLS=$ROOT/platform/vdk/tools
if [ -z "${CANDIDATE:-}" ]; then
    "$REF" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$T_DIR/candidate" --arena-mb 64 > "$T_DIR/build.out" 2>&1 \
        || { t_fail build "the primitive compiler rejected the committed unit: $(head -c 300 "$T_DIR/build.out")"; t_summary; exit 1; }
    CANDIDATE=$T_DIR/candidate
fi
W=$T_DIR/w; mkdir -p "$W"
# ---- rows against GNU as, and the branch free property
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
        if objdump -d -M intel "$W/row.o" | awk '/^ +[0-9a-f]+:/ { for (i = 1; i <= NF; i++) if ($i ~ /^(j[a-z]+|call|ret|loop[a-z]*|cmov[a-z]+)$/) bad = 1 } END { exit bad }'; then
            t_pass "branch_free/$id"
        else t_fail "branch_free/$id" "the decoded row holds a jump, call, return or conditional move"; fi
    else
        t_fail "row/$id" "as rejects the text: $(head -c 200 "$W/as.err")"
    fi
    [ "$holes" = "-" ] || t_fail "row/$id" "a row of this table has no hole, found $holes"
done < "$W/rows.txt"
# ---- every row is emitted by a program of the corpus
: > "$W/dumps.txt"
for f in "$HERE"/cases/ct_masks_select_and_zero_agree_with_arithmetic.vtra "$HERE"/cases/secret_data_flows_through_const_time_code.vtra; do
    ( cd "$HERE/cases" && env -i "$CANDIDATE" "$f" -o "$W/o" --lang 4 --dump-code 2> /dev/null < /dev/null ) | tr -d '\n' >> "$W/dumps.txt"
done
while IFS='	' read -r id holes hex; do
    if grep -q "$hex" "$W/dumps.txt"; then t_pass "rows_used/$id"; else t_fail "rows_used/$id" "the bytes $hex of the row never occur in the compiled corpus"; fi
done < "$W/rows.txt"
# ---- the generator
awk -F'\t' 'BEGIN { OFS = "\t" } $1 == "ct_not" { $3 = $3 "0" } { print }' "$TABLE" > "$W/table.bad"
if sh "$TOOLS/generate_templates.sh" --secret-table "$W/table.bad" --secret-stdout > /dev/null 2> "$W/g.err"; then t_fail generator_tamper "generator accepted a tampered table"; else t_pass generator_tamper; fi
{ cat "$TABLE"; printf 'extra_row\t-\t90\tnop\n'; } > "$W/table.more"
if sh "$TOOLS/generate_templates.sh" --check --secret-table "$W/table.more" > /dev/null 2>&1; then t_fail generator_stale "--check accepted a part that lacks a row"; else t_pass generator_stale; fi
if sh "$TOOLS/generate_templates.sh" --check > "$W/g.out" 2>&1 && grep -q 'secret part is up to date' "$W/g.out"; then t_pass generator_current; else t_fail generator_current "$(tail -n 3 "$W/g.out")"; fi
# ---- the corpus
for f in "$HERE"/cases/*.vtra; do
    b=$(basename "$f" .vtra); d=$HERE/cases
    fl=--lang\ 4; [ -f "$d/$b.flags" ] && fl=$(cat "$d/$b.flags")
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
    if [ -f "$d/$b.rc" ]; then
        ( cd "$W" && env -i timeout 5 ./prog > "$W/p.out" 2> /dev/null < /dev/null ); prc=$?
        [ "$prc" = "$(cat "$d/$b.rc")" ] && t_pass "case/$b" || t_fail "case/$b" "exit status $prc, want $(cat "$d/$b.rc")"
    else t_pass "case/$b"; fi
done
# ---- timing (informational)
if ( cd "$W" && env -i "$CANDIDATE" "$HERE/programs/timing_compare.vtra" -o timing --lang 4 > /dev/null 2> timing.err < /dev/null ) && [ -x "$W/timing" ]; then
    set -- $(cd "$W" && env -i ./timing < /dev/null)
    if [ "$#" = 4 ]; then
        echo "INFO ladder_secrets/timing: 20000 compares of 64 bytes, cycles: const time equal $1 unequal $2; early exit equal $3 unequal $4 (informational, microarchitectural effects are not proved)"
        t_pass timing
    else t_fail timing "the program printed $# numbers, want 4"; fi
else t_fail timing "compile failed: $(head -c 200 "$W/timing.err")"; fi
# ---- the baseline: sampled cases of levels 1 to 3 at their level and at --lang 4
if CANDIDATE=$CANDIDATE PRIMITIVE=$PRIMITIVE QUICK=${QUICK:-1} QSTEP=${QSTEP:-24} sh "$HERE/unchanged_four.sh" > "$W/u4.out" 2>&1; then
    t_pass "unchanged/$(tail -n 1 "$W/u4.out" | tr -d '\n')"
else t_fail unchanged "$(grep -m 3 '^FAIL' "$W/u4.out" | tr '\n' ' ') $(tail -n 1 "$W/u4.out")"; fi
t_summary
