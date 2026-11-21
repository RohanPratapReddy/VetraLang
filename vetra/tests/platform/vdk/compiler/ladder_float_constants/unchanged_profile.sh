#!/bin/sh
# tests/platform/vdk/compiler/ladder_float_constants/unchanged_profile.sh : the baseline of the option --profile std. Every case of the categories below level 13 of
# ../ladder_levels/cases (read only) is compiled twice with its own options, once as it is and once with --profile std added: a program that uses none of the
# constructs the profile opens (floats, float constants, string values, generic functions below their own level) gives identical bytes and an identical diagnostic,
# unless the case is listed in allow_profile.list (case name, TAB, the exact first diagnostic line with the profile or the word accepted).
# Usage: sh unchanged_profile.sh [category ...]     Environment: CANDIDATE, PRIMITIVE, QUICK=1 (every QSTEP-th case, default 8), TMPDIR.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init unchanged_profile
REF=$PRIMITIVE
if [ -z "${CANDIDATE:-}" ]; then
    "$REF" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$T_DIR/candidate" --arena-mb 64 > "$T_DIR/build.out" 2>&1 \
        || { t_fail build "the primitive compiler rejected the committed unit: $(head -c 300 "$T_DIR/build.out")"; t_summary; exit 1; }
    CANDIDATE=$T_DIR/candidate
fi
CASES=${CASES:-$HERE/../ladder_levels/cases}
LIST=${ALLOW_LIST:-$HERE/allow_profile.list}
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
    [ "$L" -ge 13 ] && continue
    for f in "$cdir"*.vtra "$cdir"*.case/main.vtra; do
        [ -f "$f" ] || continue
        case $f in *.twin.vtra) continue ;; esac
        n=$((n + 1))
        [ -n "${QUICK:-}" ] && [ $((n % ${QSTEP:-8})) -ne 0 ] && continue
        d=$(dirname "$f"); b=$(basename "$f"); base=${b%.vtra}
        nm=$cat/$base; case $d in *.case) nm=$cat/$(basename "$d")/$b; nm=${nm%.vtra} ;; esac
        fl=; [ -f "$d/$base.flags" ] && fl=$(cat "$d/$base.flags")
        case " $fl " in *" --lang 0 "*) continue ;; esac
        case " $fl " in *" --lang "*) ;; *) fl="--lang $L $fl" ;; esac
        i=0
        for extra in "" "--profile std"; do
            i=$((i + 1))
            rm -f "$W/o$i"
            # shellcheck disable=SC2086
            ( cd "$d" && env -i "$CANDIDATE" "$b" -o "$W/o$i" $fl $extra > "$W/o$i.out" 2> "$W/o$i.err" < /dev/null ); eval "rc$i=\$?"
        done
        if [ "$rc1" = 0 ]; then
            [ "$rc2" = 0 ] || { t_fail "$nm" "accepted without the profile, rejected with it: $(head -c 160 "$W/o2.err")"; continue; }
            cmp -s "$W/o1" "$W/o2" && t_pass "$nm" || t_fail "$nm" "the binary differs with --profile std"
        else
            want=$(awk -F'\t' -v p="$nm" '$1 == p { print $2 }' "$LIST" 2> /dev/null)
            if [ -n "$want" ]; then
                got=$(head -n 1 "$W/o2.err"); [ "$rc2" = 0 ] && got=accepted
                [ "$got" = "$want" ] && t_pass "$nm" || t_fail "$nm" "listed difference not met: got '$got', want '$want'"
                continue
            fi
            [ "$rc1" = "$rc2" ] && cmp -s "$W/o1.err" "$W/o2.err" && [ ! -e "$W/o2" ] \
                && t_pass "$nm" || t_fail "$nm" "the rejection differs with --profile std: $(head -c 160 "$W/o2.err") (exit $rc2)"
        fi
    done
done
t_summary
