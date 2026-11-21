#!/bin/sh
# tests/platform/vdk/compiler/ladder/levels/unchanged_two.sh : the baseline of the category level_one_unchanged_at_level_two (docs/.vetra/tests/platform/vdk/compiler/ladder/levels/FORMAT.md section 10; the rule
# lad.d.pin of docs/.vetra/platform/vdk/compiler/parts/ladder/contracts/LADDER_INTERFACES_D.md). Every case of the categories of levels 1a, 1b and 1c (every category whose CATEGORY file has
# no lang= key) is compiled twice with its own options, once at --lang 1 and once at --lang 2 (a --lang in the case's .flags is replaced; a case that asks
# for --lang 0 is skipped):
#   accepted at --lang 1   the --lang 2 build must be accepted and byte-identical; with a .tok file the token dump must be identical too;
#   rejected at --lang 1   the --lang 2 exit status and diagnostic must be identical, unless the case is in
#                          cases/level_one_unchanged_at_level_two/allow.list (case name, TAB, the exact first diagnostic line expected at --lang 2,
#                          with the directory removed from the file name): the allowed differences of level_two_semantics.md section 13.
# Usage: sh unchanged_two.sh [category ...]     Environment: CANDIDATE, PRIMITIVE (as run.sh), QUICK=1 (every eighth case), TMPDIR.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../../../" && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init unchanged_two
REF=$PRIMITIVE
[ -x "$REF" ] || { echo "FAIL unchanged_two: no executable reference compiler: $REF"; exit 99; }
if [ -z "${CANDIDATE:-}" ]; then
    "$REF" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$T_DIR/candidate" --arena-mb 64 > "$T_DIR/build.out" 2>&1 \
        || { t_fail build "the primitive compiler rejected the committed unit: $(head -c 300 "$T_DIR/build.out")"; t_summary; exit 1; }
    CANDIDATE=$T_DIR/candidate
fi
CASES=${CASES:-$HERE/cases}
LIST=$CASES/level_one_unchanged_at_level_two/allow.list
W=$T_DIR/w; mkdir -p "$W"
want_cats=$*
n=0
for cdir in "$CASES"/*/; do
    cat=$(basename "$cdir")
    if [ -n "$want_cats" ]; then case " $want_cats " in *" $cat "*) ;; *) continue ;; esac; fi
    [ -f "$cdir/CATEGORY" ] && grep -q '^lang=' "$cdir/CATEGORY" && continue
    for f in "$cdir"*.vtra "$cdir"*.case/main.vtra; do
        [ -f "$f" ] || continue
        case $f in *.twin.vtra) continue ;; esac
        n=$((n + 1))
        [ -n "${QUICK:-}" ] && [ $((n % 8)) -ne 0 ] && continue
        d=$(dirname "$f"); b=$(basename "$f"); base=${b%.vtra}
        nm=$cat/$base; case $d in *.case) nm=$cat/$(basename "$d")/$b; nm=${nm%.vtra} ;; esac
        fl=; [ -f "$d/$base.flags" ] && fl=$(cat "$d/$base.flags")
        case " $fl " in *" --lang 0 "*) continue ;; esac
        fl=$(echo " $fl " | sed 's/ --lang [0-9]* / /g')
        for lv in 1 2; do
            rm -f "$W/o$lv"
            # shellcheck disable=SC2086
            ( cd "$d" && env -i "$CANDIDATE" "$b" -o "$W/o$lv" --lang $lv $fl > "$W/o$lv.out" 2> "$W/o$lv.err" < /dev/null ); eval "rc$lv=\$?"
            if [ -f "$d/$base.tok" ]; then
                # shellcheck disable=SC2086
                ( cd "$d" && env -i "$CANDIDATE" "$b" -o "$W/t$lv" --lang $lv $fl --dump-tokens > "$W/t$lv.out" 2> /dev/null < /dev/null )
            fi
        done
        if [ "$rc1" = 0 ]; then
            [ "$rc2" = 0 ] || { t_fail "$nm" "accepted at --lang 1, rejected at --lang 2: $(head -c 160 "$W/o2.err")"; continue; }
            cmp -s "$W/o1" "$W/o2" || { t_fail "$nm" "the --lang 2 binary differs from the --lang 1 binary"; continue; }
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
                && t_pass "$nm" || t_fail "$nm" "the rejection differs at --lang 2: $(head -c 160 "$W/o2.err") (exit $rc2)"
        fi
    done
done
t_summary
