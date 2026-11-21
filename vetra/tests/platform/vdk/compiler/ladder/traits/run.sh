#!/bin/sh
# tests/platform/vdk/compiler/ladder/traits/run.sh : layer "ladder_traits" = language level 8 (traits, methods and closures, rung A4 of the compiler ladder). Format: docs/.vetra/tests/platform/vdk/compiler/ladder/traits/FORMAT.md.
# Usage: sh run.sh      Environment: CANDIDATE (a ready compiler; default: the committed unit built by the primitive compiler), PRIMITIVE, TMPDIR, QUICK=1 (fewer baseline cases).
# Groups (every expectation is a hand value, an exact diagnostic text or a hand written twin program, never an output of the compiler under test):
#   case/<name>        the corpus below cases/: a .rej file is the exact diagnostic, an .rc file the exit status of the program, no file only compiles
#   twin/<name>        cases/<name>.vtra (lowered by the compiler) and cases/<name>.twin.vtra (the same program written by hand with the names that the lowering generates, the generated
#                      declarations after the main stream in the order of creation) compile to identical bytes
#   unchanged/<case>   the baseline lad.j.pin: sampled cases of levels 1 to 7 compile to the same bytes at their level and at --lang 8 (unchanged_eight.sh)
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../../../" && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init ladder_traits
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
    case $b in *.twin) continue ;; esac
    fl=--lang\ 8; [ -f "$d/$b.flags" ] && fl=$(cat "$d/$b.flags")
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
# ---- the twins
for f in "$d"/*.twin.vtra; do
    b=$(basename "$f" .twin.vtra)
    rm -f "$W/g1" "$W/g2"
    ( cd "$d" && env -i "$CANDIDATE" "$b.vtra" -o "$W/g1" --lang 8 > /dev/null 2> "$W/g1.err" < /dev/null ) \
        && ( cd "$d" && env -i "$CANDIDATE" "$b.twin.vtra" -o "$W/g2" --lang 8 > /dev/null 2> "$W/g2.err" < /dev/null ) \
        || { t_fail "twin/$b" "a program is rejected: $(head -c 200 "$W/g1.err" "$W/g2.err")"; continue; }
    cmp -s "$W/g1" "$W/g2" && t_pass "twin/$b" || t_fail "twin/$b" "the generic program and its hand written twin differ"
done
# ---- the baseline: sampled cases of levels 1 to 7 at their level and at --lang 8
if CANDIDATE=$CANDIDATE PRIMITIVE=$PRIMITIVE QUICK=${QUICK:-1} QSTEP=${QSTEP:-24} sh "$HERE/unchanged_eight.sh" > "$W/u7.out" 2>&1; then
    t_pass "unchanged/$(tail -n 1 "$W/u7.out" | tr -d '\n')"
else t_fail unchanged "$(grep -m 3 '^FAIL' "$W/u7.out" | tr '\n' ' ') $(tail -n 1 "$W/u7.out")"; fi
t_summary
