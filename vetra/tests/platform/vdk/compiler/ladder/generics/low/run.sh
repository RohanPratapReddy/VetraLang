#!/bin/sh
# tests/platform/vdk/compiler/ladder/generics/base/low/run.sh : layer "ladder_generics_low" = language level 15 (generics at the lowest levels: the std profile opens the level 7 generics from level 1). Format: docs/.vetra/tests/platform/vdk/compiler/ladder/generics_low/FORMAT.md.
# Usage: sh run.sh      Environment: CANDIDATE (a ready compiler; default: the committed unit built by the primitive compiler), PRIMITIVE, TMPDIR, QUICK=1 (fewer baseline cases).
# Groups (every expectation is a hand value or an exact diagnostic text, never an output of the compiler under test):
#   case/<name>        the corpus below cases/: a .rej file is the exact diagnostic, an .rc file the exit status of the program; a .twin.vtra file must give the same bytes
#   corpus_seven/<name> every case of ../ladder_generics (level 7) with its pragma replaced by level 2 and --profile std gives the same exit status or the same diagnostic
#   unchanged/<case>   the baseline of the levels below 15 at their level and at --lang 15 (unchanged_fifteen.sh)
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../../../..//" && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init ladder_generics_low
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
    fl=--lang\ 15; [ -f "$d/$b.flags" ] && fl=$(cat "$d/$b.flags")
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
# ---- twins: the instance and the hand written function give the same bytes
for f in "$d"/*.twin.vtra; do
    [ -f "$f" ] || continue
    b=$(basename "$f" .twin.vtra); fl=--lang\ 15; [ -f "$d/$b.flags" ] && fl=$(cat "$d/$b.flags")
    rm -f "$W/o1" "$W/o2"
    # shellcheck disable=SC2086
    ( cd "$d" && env -i "$CANDIDATE" "$b.vtra" -o "$W/o1" $fl > /dev/null 2>&1 < /dev/null ); ( cd "$d" && env -i "$CANDIDATE" "$b.twin.vtra" -o "$W/o2" $fl > /dev/null 2>&1 < /dev/null )
    [ -f "$W/o1" ] && cmp -s "$W/o1" "$W/o2" && t_pass "twin/$b" || t_fail "twin/$b" "the instance and the hand written function differ"
done
# ---- the level 7 corpus at the lowest level that has its other features (level 2: payload enums), with the profile
for f in "$HERE"/../base/cases/*.vtra; do
    b=$(basename "$f" .vtra); gd=$(dirname "$f")
    case $b in *.twin|twin_*|feature_off_*|reject_generic_syntax_below_level_seven) continue ;; esac
    [ -f "$gd/$b.flags" ] && continue
    sed 's/^\$lang: 7;/$lang: 2;/' "$f" > "$W/seven.vtra"
    rm -f "$W/prog"
    ( cd "$W" && env -i "$CANDIDATE" seven.vtra -o "$W/prog" --profile std > "$W/c.out" 2> "$W/c.err" < /dev/null ); rc=$?
    if [ -f "$gd/$b.rej" ]; then
        want=$(awk -F'\t' '{ printf "[%s] %s (seven.vtra:%s)", $1, $4, $3 }' "$gd/$b.rej")
        [ "$rc" = 1 ] && [ "$(cat "$W/c.err")" = "$want" ] && t_pass "corpus_seven/$b" || t_fail "corpus_seven/$b" "want '$want', got exit $rc and '$(cat "$W/c.err")'"
    else
        [ "$rc" = 0 ] || { t_fail "corpus_seven/$b" "rejected: $(head -c 200 "$W/c.err")"; continue; }
        ( cd "$W" && env -i timeout 5 ./prog > /dev/null 2>&1 < /dev/null ); prc=$?
        [ "$prc" = "$(cat "$gd/$b.rc")" ] && t_pass "corpus_seven/$b" || t_fail "corpus_seven/$b" "exit status $prc, want $(cat "$gd/$b.rc")"
    fi
done
# ---- the baseline
if CANDIDATE=$CANDIDATE PRIMITIVE=$PRIMITIVE QUICK=${QUICK:-1} QSTEP=${QSTEP:-24} sh "$HERE/unchanged_fifteen.sh" > "$W/u15.out" 2>&1; then
    t_pass "unchanged/$(tail -n 1 "$W/u15.out" | tr -d '\n')"
else t_fail unchanged "$(grep -m 3 '^FAIL' "$W/u15.out" | tr '\n' ' ') $(tail -n 1 "$W/u15.out")"; fi
t_summary
