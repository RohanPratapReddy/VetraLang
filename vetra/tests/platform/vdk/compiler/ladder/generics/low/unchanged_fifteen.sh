#!/bin/sh
# tests/platform/vdk/compiler/ladder/generics/base/low/unchanged_fifteen.sh : the baseline of docs/.vetra/platform/vdk/compiler/parts/ladder/contracts/LADDER_INTERFACES_Q.md. Every case of the categories below level 15 of
# ../ladder/levels/cases (read only) is compiled twice with its own options, once at the level of its category (1 when the CATEGORY file has no lang= key) and once at
#   --lang 15 (a --lang in the case .flags is replaced; a case that asks for --lang 0 is skipped): an accepted case must give identical bytes (and an identical token dump
#   when it has a .tok), a rejected case an identical exit status and diagnostic, unless the case is listed in allow_fifteen.list (case name, TAB, the exact first
#   diagnostic line at --lang 15 or the word accepted; the cases that define a function named like an intrinsic of level 4).
# Usage: sh unchanged_fifteen.sh [category ...]     Environment: CANDIDATE, PRIMITIVE, QUICK=1 (every QSTEP-th case, default 8), TMPDIR.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../../../..//" && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init unchanged_fifteen
REF=$PRIMITIVE
[ -x "$REF" ] || { echo "FAIL unchanged_fifteen: no executable reference compiler: $REF"; exit 99; }
if [ -z "${CANDIDATE:-}" ]; then
    "$REF" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$T_DIR/candidate" --arena-mb 64 > "$T_DIR/build.out" 2>&1 \
        || { t_fail build "the primitive compiler rejected the committed unit: $(head -c 300 "$T_DIR/build.out")"; t_summary; exit 1; }
    CANDIDATE=$T_DIR/candidate
fi
CASES=${CASES:-$HERE/../../levels/cases}
LIST=${ALLOW_LIST:-$HERE/allow_fifteen.list}
W=$T_DIR/w; mkdir -p "$W"
want_cats=$*
n=0
for cdir in "$CASES"/*/; do
    cat=$(basename "$cdir")
    if [ -n "$want_cats" ]; then case " $want_cats " in *" $cat "*) ;; *) continue ;; esac; fi
    L=1
    if [ -f "$cdir/CATEGORY" ]; then
        cl=$(sed -n 's/^lang=//p' "$cdir/CATEGORY" | head -n 1)
        case $cl in ''|*[!0-9]*) ;; *) L=$cl ;; esac
    fi
    [ "$L" -ge 15 ] && continue
    for f in "$cdir"*.vtra "$cdir"*.case/main.vtra; do
        [ -f "$f" ] || continue
        case $f in *.twin.vtra) continue ;; esac
        n=$((n + 1))
        [ -n "${QUICK:-}" ] && [ $((n % ${QSTEP:-8})) -ne 0 ] && continue
        d=$(dirname "$f"); b=$(basename "$f"); base=${b%.vtra}
        nm=$cat/$base; case $d in *.case) nm=$cat/$(basename "$d")/$b; nm=${nm%.vtra} ;; esac
        fl=; [ -f "$d/$base.flags" ] && fl=$(cat "$d/$base.flags")
        case " $fl " in *" --lang 0 "*) continue ;; esac
        fl=$(echo " $fl " | sed 's/ --lang [0-9]* / /g')
        i=0
        for lv in $L 15; do
            i=$((i + 1))
            rm -f "$W/o$i"
            # shellcheck disable=SC2086
            ( cd "$d" && env -i "$CANDIDATE" "$b" -o "$W/o$i" --lang $lv $fl > "$W/o$i.out" 2> "$W/o$i.err" < /dev/null ); eval "rc$i=\$?"
            if [ -f "$d/$base.tok" ]; then
                # shellcheck disable=SC2086
                ( cd "$d" && env -i "$CANDIDATE" "$b" -o "$W/t$i" --lang $lv $fl --dump-tokens > "$W/t$i.out" 2> /dev/null < /dev/null )
            fi
        done
        if [ "$rc1" = 0 ]; then
            [ "$rc2" = 0 ] || { t_fail "$nm" "accepted at --lang $L, rejected at --lang 15: $(head -c 160 "$W/o2.err")"; continue; }
            cmp -s "$W/o1" "$W/o2" || { t_fail "$nm" "the --lang 15 binary differs from the --lang $L binary"; continue; }
            if [ -f "$d/$base.tok" ]; then cmp -s "$W/t1.out" "$W/t2.out" || { t_fail "$nm" "the token dump differs"; continue; }; fi
            t_pass "$nm"
        else
            want=$(awk -F'\t' -v p="$nm" '$1 == p { print $2 }' "$LIST" 2> /dev/null)
            if [ -n "$want" ]; then
                got=$(head -n 1 "$W/o2.err"); [ "$rc2" = 0 ] && got=accepted
                [ "$got" = "$want" ] && t_pass "$nm" || t_fail "$nm" "listed difference not met: got '$got', want '$want'"
                continue
            fi
            [ "$rc1" = "$rc2" ] && cmp -s "$W/o1.err" "$W/o2.err" && [ ! -e "$W/o2" ] \
                && t_pass "$nm" || t_fail "$nm" "the rejection differs at --lang 15: $(head -c 160 "$W/o2.err") (exit $rc2)"
        fi
    done
done
# the corpus of level 6 (read only): every case without its own flags compiles to the same bytes (or the same diagnostic) at --lang 6 and at --lang 15
for f in "$HERE"/../ladder/floats/cases/*.vtra; do
    b=$(basename "$f" .vtra); d=$(dirname "$f")
    [ -f "$d/$b.flags" ] && continue
    n=$((n + 1))
    [ -n "${QUICK:-}" ] && [ $((n % ${QSTEP:-8})) -ne 0 ] && continue
    sed 's/^\$lang: 6;/$lang: 15;/' "$f" > "$W/fifteen.vtra"
    rm -f "$W/o1" "$W/o2"
    ( cd "$d" && env -i "$CANDIDATE" "$b.vtra" -o "$W/o1" --lang 6 > "$W/o1.out" 2> "$W/o1.err" < /dev/null ); rc1=$?
    ( cd "$W" && env -i "$CANDIDATE" fifteen.vtra -o "$W/o2" --lang 15 > "$W/o2.out" 2> "$W/o2.err" < /dev/null ); rc2=$?
    sed 's/fifteen.vtra/x/; s/'"$b"'.vtra/x/' "$W/o1.err" > "$W/o1.cmp"; sed 's/fifteen.vtra/x/' "$W/o2.err" > "$W/o2.cmp"
    if [ "$rc1" = "$rc2" ] && cmp -s "$W/o1.cmp" "$W/o2.cmp" && { [ ! -e "$W/o1" ] || cmp -s "$W/o1" "$W/o2"; }; then t_pass "floats/$b"; else t_fail "floats/$b" "differs at --lang 15 (exit $rc1, $rc2)"; fi
done
# the corpus of level 7 (read only): every case without its own flags compiles to the same bytes (or the same diagnostic) at --lang 7 and at --lang 15
for f in "$HERE"/../ladder/generics/cases/*.vtra; do
    b=$(basename "$f" .vtra); d=$(dirname "$f")
    case $b in *.twin) continue ;; esac
    [ -f "$d/$b.flags" ] && continue
    n=$((n + 1))
    [ -n "${QUICK:-}" ] && [ $((n % ${QSTEP:-8})) -ne 0 ] && continue
    sed 's/^\$lang: 7;/$lang: 15;/' "$f" > "$W/fifteen.vtra"
    rm -f "$W/o1" "$W/o2"
    ( cd "$d" && env -i "$CANDIDATE" "$b.vtra" -o "$W/o1" --lang 7 > "$W/o1.out" 2> "$W/o1.err" < /dev/null ); rc1=$?
    ( cd "$W" && env -i "$CANDIDATE" fifteen.vtra -o "$W/o2" --lang 15 > "$W/o2.out" 2> "$W/o2.err" < /dev/null ); rc2=$?
    sed 's/'"$b"'.vtra/x/' "$W/o1.err" > "$W/o1.cmp"; sed 's/fifteen.vtra/x/' "$W/o2.err" > "$W/o2.cmp"
    want=$(awk -F'\t' -v p="generics/$b" '$1 == p { print $2 }' "$LIST" 2> /dev/null)
    if [ -n "$want" ]; then
        got=$(head -n 1 "$W/o2.err" | sed 's/fifteen.vtra/x/'); [ "$rc2" = 0 ] && got=accepted
        [ "$got" = "$want" ] && t_pass "generics/$b" || t_fail "generics/$b" "listed difference not met: got '$got', want '$want'"
        continue
    fi
    if [ "$rc1" = "$rc2" ] && cmp -s "$W/o1.cmp" "$W/o2.cmp" && { [ ! -e "$W/o1" ] || cmp -s "$W/o1" "$W/o2"; }; then t_pass "generics/$b"; else t_fail "generics/$b" "differs at --lang 15 (exit $rc1, $rc2)"; fi
done
# the corpus of level 8 (read only): every case without its own flags compiles to the same bytes (or the same diagnostic) at --lang 8 and at --lang 15
for f in "$HERE"/../ladder/traits/cases/*.vtra; do
    b=$(basename "$f" .vtra); d=$(dirname "$f")
    case $b in *.twin) continue ;; esac
    [ -f "$d/$b.flags" ] && continue
    n=$((n + 1))
    [ -n "${QUICK:-}" ] && [ $((n % ${QSTEP:-8})) -ne 0 ] && continue
    rm -f "$W/o1" "$W/o2"
    ( cd "$d" && env -i "$CANDIDATE" "$b.vtra" -o "$W/o1" --lang 8 > "$W/o1.out" 2> "$W/o1.err" < /dev/null ); rc1=$?
    ( cd "$d" && env -i "$CANDIDATE" "$b.vtra" -o "$W/o2" --lang 15 > "$W/o2.out" 2> "$W/o2.err" < /dev/null ); rc2=$?
    if [ "$rc1" = "$rc2" ] && cmp -s "$W/o1.err" "$W/o2.err" && { [ ! -e "$W/o1" ] || cmp -s "$W/o1" "$W/o2"; }; then t_pass "traits/$b"; else t_fail "traits/$b" "differs at --lang 15 (exit $rc1, $rc2)"; fi
done
# the corpus of level 9 (read only): every case without its own flags compiles to the same bytes (or the same diagnostic) at --lang 9 and at --lang 15
for f in "$HERE"/../ladder/async/cases/*.vtra; do
    b=$(basename "$f" .vtra); d=$(dirname "$f")
    case $b in *.twin) continue ;; esac
    [ -f "$d/$b.flags" ] && continue
    n=$((n + 1))
    [ -n "${QUICK:-}" ] && [ $((n % ${QSTEP:-8})) -ne 0 ] && continue
    rm -f "$W/o1" "$W/o2"
    ( cd "$d" && env -i "$CANDIDATE" "$b.vtra" -o "$W/o1" --lang 9 > "$W/o1.out" 2> "$W/o1.err" < /dev/null ); rc1=$?
    ( cd "$d" && env -i "$CANDIDATE" "$b.vtra" -o "$W/o2" --lang 15 > "$W/o2.out" 2> "$W/o2.err" < /dev/null ); rc2=$?
    if [ "$rc1" = "$rc2" ] && cmp -s "$W/o1.err" "$W/o2.err" && { [ ! -e "$W/o1" ] || cmp -s "$W/o1" "$W/o2"; }; then t_pass "async/$b"; else t_fail "async/$b" "differs at --lang 15 (exit $rc1, $rc2)"; fi
done
# the corpus of level 10 (read only): every case without its own flags compiles to the same bytes (or the same diagnostic) at --lang 10 and at --lang 15
for f in "$HERE"/../ladder/machines/cases/*.vtra; do
    b=$(basename "$f" .vtra); d=$(dirname "$f")
    case $b in *.twin) continue ;; esac
    [ -f "$d/$b.flags" ] && continue
    n=$((n + 1))
    [ -n "${QUICK:-}" ] && [ $((n % ${QSTEP:-8})) -ne 0 ] && continue
    rm -f "$W/o1" "$W/o2"
    ( cd "$d" && env -i "$CANDIDATE" "$b.vtra" -o "$W/o1" --lang 10 > "$W/o1.out" 2> "$W/o1.err" < /dev/null ); rc1=$?
    ( cd "$d" && env -i "$CANDIDATE" "$b.vtra" -o "$W/o2" --lang 15 > "$W/o2.out" 2> "$W/o2.err" < /dev/null ); rc2=$?
    if [ "$rc1" = "$rc2" ] && cmp -s "$W/o1.err" "$W/o2.err" && { [ ! -e "$W/o1" ] || cmp -s "$W/o1" "$W/o2"; }; then t_pass "machines/$b"; else t_fail "machines/$b" "differs at --lang 15 (exit $rc1, $rc2)"; fi
done
# the corpus of level 11 (read only): every case without its own flags compiles to the same bytes (or the same diagnostic) at --lang 11 and at --lang 15
for f in "$HERE"/../ladder/callables/cases/*.vtra; do
    b=$(basename "$f" .vtra); d=$(dirname "$f")
    case $b in *.twin) continue ;; esac
    [ -f "$d/$b.flags" ] && continue
    n=$((n + 1))
    [ -n "${QUICK:-}" ] && [ $((n % ${QSTEP:-8})) -ne 0 ] && continue
    rm -f "$W/o1" "$W/o2"
    ( cd "$d" && env -i "$CANDIDATE" "$b.vtra" -o "$W/o1" --lang 11 > "$W/o1.out" 2> "$W/o1.err" < /dev/null ); rc1=$?
    ( cd "$d" && env -i "$CANDIDATE" "$b.vtra" -o "$W/o2" --lang 15 > "$W/o2.out" 2> "$W/o2.err" < /dev/null ); rc2=$?
    if [ "$rc1" = "$rc2" ] && cmp -s "$W/o1.err" "$W/o2.err" && { [ ! -e "$W/o1" ] || cmp -s "$W/o1" "$W/o2"; }; then t_pass "callables/$b"; else t_fail "callables/$b" "differs at --lang 15 (exit $rc1, $rc2)"; fi
done
# the corpus of level 12 (read only): every case without its own flags compiles to the same bytes (or the same diagnostic) at --lang 12 and at --lang 15
for f in "$HERE"/../ladder/packs/cases/*.vtra; do
    b=$(basename "$f" .vtra); d=$(dirname "$f")
    case $b in *.twin) continue ;; esac
    [ -f "$d/$b.flags" ] && continue
    n=$((n + 1))
    [ -n "${QUICK:-}" ] && [ $((n % ${QSTEP:-8})) -ne 0 ] && continue
    rm -f "$W/o1" "$W/o2"
    ( cd "$d" && env -i "$CANDIDATE" "$b.vtra" -o "$W/o1" --lang 12 > "$W/o1.out" 2> "$W/o1.err" < /dev/null ); rc1=$?
    ( cd "$d" && env -i "$CANDIDATE" "$b.vtra" -o "$W/o2" --lang 15 > "$W/o2.out" 2> "$W/o2.err" < /dev/null ); rc2=$?
    if [ "$rc1" = "$rc2" ] && cmp -s "$W/o1.err" "$W/o2.err" && { [ ! -e "$W/o1" ] || cmp -s "$W/o1" "$W/o2"; }; then t_pass "packs/$b"; else t_fail "packs/$b" "differs at --lang 15 (exit $rc1, $rc2)"; fi
done
# the corpus of level 13 (read only): every case without its own flags compiles to the same bytes (or the same diagnostic) at --lang 13 and at --lang 15
for f in "$HERE"/../ladder/float_constants/cases/*.vtra; do
    b=$(basename "$f" .vtra); d=$(dirname "$f")
    [ -f "$d/$b.flags" ] && continue
    n=$((n + 1))
    [ -n "${QUICK:-}" ] && [ $((n % ${QSTEP:-8})) -ne 0 ] && continue
    sed 's/^\$lang: 13;/$lang: 15;/' "$f" > "$W/fifteen.vtra"
    rm -f "$W/o1" "$W/o2"
    ( cd "$d" && env -i "$CANDIDATE" "$b.vtra" -o "$W/o1" --lang 13 > "$W/o1.out" 2> "$W/o1.err" < /dev/null ); rc1=$?
    ( cd "$W" && env -i "$CANDIDATE" fifteen.vtra -o "$W/o2" --lang 15 > "$W/o2.out" 2> "$W/o2.err" < /dev/null ); rc2=$?
    sed 's/'"$b"'.vtra/x/' "$W/o1.err" > "$W/o1.cmp"; sed 's/fifteen.vtra/x/' "$W/o2.err" > "$W/o2.cmp"
    if [ "$rc1" = "$rc2" ] && cmp -s "$W/o1.cmp" "$W/o2.cmp" && { [ ! -e "$W/o1" ] || cmp -s "$W/o1" "$W/o2"; }; then t_pass "float_constants/$b"; else t_fail "float_constants/$b" "differs at --lang 15 (exit $rc1, $rc2)"; fi
done
# the corpus of level 14 (read only): every case without its own flags compiles to the same bytes (or the same diagnostic) at --lang 14 and at --lang 15
for f in "$HERE"/../ladder/string_values/cases/*.vtra; do
    b=$(basename "$f" .vtra); d=$(dirname "$f")
    [ -f "$d/$b.flags" ] && continue
    n=$((n + 1))
    [ -n "${QUICK:-}" ] && [ $((n % ${QSTEP:-8})) -ne 0 ] && continue
    sed 's/^\$lang: 14;/$lang: 15;/' "$f" > "$W/fifteen.vtra"
    rm -f "$W/o1" "$W/o2"
    ( cd "$d" && env -i "$CANDIDATE" "$b.vtra" -o "$W/o1" --lang 14 > "$W/o1.out" 2> "$W/o1.err" < /dev/null ); rc1=$?
    ( cd "$W" && env -i "$CANDIDATE" fifteen.vtra -o "$W/o2" --lang 15 > "$W/o2.out" 2> "$W/o2.err" < /dev/null ); rc2=$?
    sed 's/'"$b"'.vtra/x/' "$W/o1.err" > "$W/o1.cmp"; sed 's/fifteen.vtra/x/' "$W/o2.err" > "$W/o2.cmp"
    if [ "$rc1" = "$rc2" ] && cmp -s "$W/o1.cmp" "$W/o2.cmp" && { [ ! -e "$W/o1" ] || cmp -s "$W/o1" "$W/o2"; }; then t_pass "string_values/$b"; else t_fail "string_values/$b" "differs at --lang 15 (exit $rc1, $rc2)"; fi
done
t_summary
