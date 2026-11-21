#!/bin/sh
# tests/platform/vdk/compiler/ladder/levels/full_corpus.sh : the level-0 guarantee over the whole primitive corpus (docs/.vetra/tests/platform/vdk/compiler/ladder/levels/FORMAT.md section 5, rules 1 and 2).
# Every .vtra program under tests/platform/vdk/seed is compiled by the primitive compiler (PRIMITIVE) and by the candidate without a level option, with
# --lang 0 and with --lang 1 (the options of the program's .flags file are added to every run):
#   accepted programs      the four binaries are byte identical;
#   rejected programs      the candidate's diagnostic and exit status without a level and with --lang 0 are identical, and with --lang 1 they are
#                          identical or the program is listed in level_zero_twins/lang_one_differences.list (program, TAB, the exact line
#                          expected from the candidate at --lang 1; a listed program must give exactly that line).
# A listed line is the first diagnostic line with the directory removed from the file name, or the word accepted.
# Usage: sh full_corpus.sh [layer ...]     Environment: CANDIDATE, PRIMITIVE (as run.sh), QUICK=1 (every eighth program), TMPDIR.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
PRIM=$(cd "$HERE/../../../seed" && pwd)
ROOT=$(cd "$HERE/../../../../../../" && pwd)
: "${PRIMITIVE_SELFTEST:=unused}" "${PRIMITIVE_DEBUG:=unused}"
export PRIMITIVE_SELFTEST PRIMITIVE_DEBUG
. "$PRIM/lib.sh"
t_init level_zero_full
REF=$PRIMITIVE
[ -x "$REF" ] || { echo "FAIL level_zero_full: no executable reference compiler: $REF"; exit 99; }
if [ -z "${CANDIDATE:-}" ]; then
    "$REF" "$ROOT/platform/vdk/compiler/unit/compiler.vtra" -o "$T_DIR/candidate" --arena-mb 64 > "$T_DIR/build.out" 2>&1 \
        || { t_fail build "the primitive compiler rejected the committed unit: $(head -c 300 "$T_DIR/build.out")"; t_summary; exit 1; }
    CANDIDATE=$T_DIR/candidate
fi
LIST=$HERE/cases/level_zero_twins/lang_one_differences.list
LAYERS=${*:-"arith base bytes codegen determinism diag disasm end_to_end fuzz lex limits parse scale selfhost symtab"}
W=$T_DIR/w; mkdir -p "$W"
n=0
for layer in $LAYERS; do
    for src in "$PRIM/$layer"/*.vtra; do
        [ -f "$src" ] || continue
        n=$((n + 1))
        [ -n "${QUICK:-}" ] && [ $((n % 8)) -ne 0 ] && continue
        b=${src%.vtra}; nm=$layer/$(basename "$b")
        fl=; [ -f "$b.flags" ] && fl=$(cat "$b.flags")
        # shellcheck disable=SC2086
        ( cd "$(dirname "$src")" && "$REF" "$src" -o "$W/ref" $fl > /dev/null 2> "$W/ref.err" < /dev/null ); rrc=$?
        for lv in none zero one; do
            case $lv in none) o= ;; zero) o="--lang 0" ;; one) o="--lang 1" ;; esac
            rm -f "$W/$lv"
            # shellcheck disable=SC2086
            ( cd "$(dirname "$src")" && "$CANDIDATE" "$src" -o "$W/$lv" $fl $o > "$W/$lv.out" 2> "$W/$lv.err" < /dev/null ); eval "rc_$lv=\$?"
        done
        if [ "$rrc" = 0 ]; then
            for lv in none zero one; do
                eval "rc=\$rc_$lv"
                [ "$rc" = 0 ] || { t_fail "$nm" "candidate ($lv) rejected a program the primitive compiler accepts: $(head -c 160 "$W/$lv.err")"; continue 2; }
                cmp -s "$W/ref" "$W/$lv" || { t_fail "$nm" "binary at level '$lv' differs from the primitive compiler's"; continue 2; }
            done
            t_pass "$nm"
        else
            [ "$rc_none" = "$rc_zero" ] && cmp -s "$W/none.err" "$W/zero.err" && cmp -s "$W/none.out" "$W/zero.out" \
                || { t_fail "$nm" "default level and --lang 0 differ for a rejected program"; continue; }
            [ ! -e "$W/none" ] && [ ! -e "$W/zero" ] || { t_fail "$nm" "an output file exists for a rejected program"; continue; }
            if [ "$rc_one" = "$rc_none" ] && cmp -s "$W/none.err" "$W/one.err"; then t_pass "$nm"; continue; fi
            want=$(awk -F'\t' -v p="$nm" '$1 == p { print $2 }' "$LIST" 2> /dev/null)
            got=$(head -n 1 "$W/one.err" | sed "s#($src:#($(basename "$src"):#")
            [ "$rc_one" = 0 ] && got=accepted
            if [ -n "$want" ] && [ "$got" = "$want" ]; then t_pass "$nm"
            else t_fail "$nm" "--lang 1 differs from level 0 and is not a listed difference: got '$got' (exit $rc_one)"; fi
        fi
    done
done
t_summary
