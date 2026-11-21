#!/bin/sh
# tests/platform/vdk/compiler/ladder/levels/unchanged_three.sh : the baseline of the category level_two_unchanged_at_level_three (docs/.vetra/tests/platform/vdk/compiler/ladder/levels/FORMAT.md section 11; the rule
# lad.e.pin of docs/.vetra/platform/vdk/compiler/parts/ladder/contracts/LADDER_INTERFACES_E.md). Every case of the categories below level 3 (every category whose CATEGORY file has no lang=
# key, which means level 1, or the key lang=1 or lang=2) is compiled twice with its own options, once at the level of its category and once at --lang 3 (a
# --lang in the case's .flags is replaced; a case that asks for --lang 0 is skipped):
#   accepted at its level  the --lang 3 build must be accepted and byte-identical; with a .tok file the token dump must be identical too;
#   rejected at its level  the --lang 3 exit status and diagnostic must be identical, unless the case is in
#                          cases/level_two_unchanged_at_level_three/allow.list (case name, TAB, the exact first diagnostic line expected at --lang 3,
#                          or the word accepted, with the directory removed from the file name): the allowed differences of level_three_semantics.md
#                          (a narrow local whose address may now be taken, $std as an import root, a function named like an intrinsic).
# Usage: sh unchanged_three.sh [category ...]     Environment: CANDIDATE, PRIMITIVE (as run.sh), QUICK=1 (every eighth case), TMPDIR.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../../../" && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init unchanged_three
REF=$PRIMITIVE
[ -x "$REF" ] || { echo "FAIL unchanged_three: no executable reference compiler: $REF"; exit 99; }
if [ -z "${CANDIDATE:-}" ]; then
    "$REF" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$T_DIR/candidate" --arena-mb 64 > "$T_DIR/build.out" 2>&1 \
        || { t_fail build "the primitive compiler rejected the committed unit: $(head -c 300 "$T_DIR/build.out")"; t_summary; exit 1; }
    CANDIDATE=$T_DIR/candidate
fi
CASES=${CASES:-$HERE/cases}
LIST=$CASES/level_two_unchanged_at_level_three/allow.list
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
    [ "$L" -ge 3 ] && continue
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
        i=0
        for lv in $L 3; do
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
            [ "$rc2" = 0 ] || { t_fail "$nm" "accepted at --lang $L, rejected at --lang 3: $(head -c 160 "$W/o2.err")"; continue; }
            cmp -s "$W/o1" "$W/o2" || { t_fail "$nm" "the --lang 3 binary differs from the --lang $L binary"; continue; }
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
                && t_pass "$nm" || t_fail "$nm" "the rejection differs at --lang 3: $(head -c 160 "$W/o2.err") (exit $rc2)"
        fi
    done
done
t_summary
