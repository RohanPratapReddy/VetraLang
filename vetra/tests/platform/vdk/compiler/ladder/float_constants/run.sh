#!/bin/sh
# tests/platform/vdk/compiler/ladder/float_constants/run.sh : layer "ladder_float_constants" = language level 13 (the std profile for floats: floats at every level, hexadecimal float literals, $inf and $nan). Format: docs/.vetra/tests/platform/vdk/compiler/ladder/float_constants/FORMAT.md.
# Usage: sh run.sh      Environment: CANDIDATE (a ready compiler; default: the committed unit built by the primitive compiler), PRIMITIVE, TMPDIR, QUICK=1 (fewer baseline cases).
# Groups (every expectation is a hand value, a host IEEE 754 oracle kept out of the repository, or an exact diagnostic text, never an output of the compiler under test):
#   case/<name>        the corpus below cases/: a .rej file is the exact diagnostic, an .rc file the exit status of the program, a .hex file the exact bytes the program writes to standard output
#   option/<name>      the ladder option --profile: only the value std exists
#   unchanged/<case>   the baseline of the levels below 13 at their level and at --lang 13, and with and without --profile std (unchanged_thirteen.sh)
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../../../" && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init ladder_float_constants
REF=$PRIMITIVE
if [ -z "${CANDIDATE:-}" ]; then
    "$REF" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$T_DIR/candidate" --arena-mb 64 > "$T_DIR/build.out" 2>&1 \
        || { t_fail build "the primitive compiler rejected the committed unit: $(head -c 300 "$T_DIR/build.out")"; t_summary; exit 1; }
    CANDIDATE=$T_DIR/candidate
fi
W=$T_DIR/w; mkdir -p "$W"
d=$HERE/cases
# ---- the corpus
for f in "$d"/*.vtra; do
    b=$(basename "$f" .vtra)
    fl=--lang\ 13; [ -f "$d/$b.flags" ] && fl=$(cat "$d/$b.flags")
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
    elif [ -f "$d/$b.hex" ]; then
        got=$( cd "$W" && env -i timeout 5 ./prog 2> /dev/null < /dev/null | od -An -v -tx1 | tr -d ' \n' )
        [ "$got" = "$(cat "$d/$b.hex")" ] && t_pass "case/$b" || t_fail "case/$b" "output $got, want $(cat "$d/$b.hex")"
    else t_pass "case/$b"; fi
done
# ---- the option --profile
printf '$fn:"main"() -> int64 { $ret 3; }\n' > "$W/ok.vtra"
( cd "$W" && env -i "$CANDIDATE" ok.vtra -o o1 --profile std > /dev/null 2>&1 < /dev/null ); [ $? = 0 ] && t_pass option/std || t_fail option/std "--profile std was refused"
( cd "$W" && env -i "$CANDIDATE" ok.vtra -o o2 --profile wide > /dev/null 2>&1 < /dev/null ); [ $? = 2 ] && t_pass option/other_value_is_a_usage_error || t_fail option/other_value_is_a_usage_error "exit status is not 2"
( cd "$W" && env -i "$CANDIDATE" ok.vtra -o o3 --profile > /dev/null 2>&1 < /dev/null ); [ $? = 2 ] && t_pass option/missing_value_is_a_usage_error || t_fail option/missing_value_is_a_usage_error "exit status is not 2"
cmp -s "$W/o1" "$W/o2" 2> /dev/null; ( cd "$W" && env -i "$CANDIDATE" ok.vtra -o o4 > /dev/null 2>&1 < /dev/null ); cmp -s "$W/o1" "$W/o4" && t_pass option/std_alone_changes_no_byte || t_fail option/std_alone_changes_no_byte "bytes differ"
# ---- the baseline
if CANDIDATE=$CANDIDATE PRIMITIVE=$PRIMITIVE QUICK=${QUICK:-1} QSTEP=${QSTEP:-24} sh "$HERE/unchanged_thirteen.sh" > "$W/u13.out" 2>&1; then
    t_pass "unchanged/$(tail -n 1 "$W/u13.out" | tr -d '\n')"
else t_fail unchanged "$(grep -m 3 '^FAIL' "$W/u13.out" | tr '\n' ' ') $(tail -n 1 "$W/u13.out")"; fi
if CANDIDATE=$CANDIDATE PRIMITIVE=$PRIMITIVE QUICK=${QUICK:-1} QSTEP=${QSTEP:-24} sh "$HERE/unchanged_profile.sh" > "$W/up.out" 2>&1; then
    t_pass "unchanged_profile/$(tail -n 1 "$W/up.out" | tr -d '\n')"
else t_fail unchanged_profile "$(grep -m 3 '^FAIL' "$W/up.out" | tr '\n' ' ') $(tail -n 1 "$W/up.out")"; fi
t_summary
