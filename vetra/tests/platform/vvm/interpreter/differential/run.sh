#!/bin/sh
# tests/platform/vvm/interpreter/differential/run.sh : layer "differential" = the bytecode compiler and the machine against the primitive compiler (see docs/.vetra/tests/platform/vvm/interpreter/differential/FORMAT.md).
# Every runnable program of the primitive corpora runs natively and on the machine; stdout, stderr, exit status and left-behind files must be
# identical. Every program of the diagnostic corpora is compiled by both compilers; exit status and diagnostics must be identical.
# Environment: QUICK=1 runs a deterministic subset (about one fifth); DIFF_VM_TIMEOUT, DIFF_NATIVE_TIMEOUT (seconds).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
. "$HERE/../compare.sh"
t_init differential
D=$T_DIR
P=${PRIMITIVE_CORPUS:-$(cd "$HERE/../../../vdk/seed" && pwd)}
QUICK=${QUICK:-}
# want <section>: 1 when the section is selected (DIFF_ONLY is a blank separated list of end_to_end disasm codegen arith selfhost parity; empty = all)
want() { [ -z "${DIFF_ONLY:-}" ] || case " $DIFF_ONLY " in *" $1 "*) return 0 ;; *) return 1 ;; esac; }
mkdir -p "$D/gen"

# skipped <corpus/name> -> the reason from skip.txt (empty when the program is not skipped)
skipped() { awk -v k="$1" '$1 == k { $1 = ""; sub(/^ /, ""); print; exit }' "$HERE/skip.txt"; }
# pick <index>: in QUICK mode keep every fifth item
pick() { [ -z "$QUICK" ] || [ $(( $1 % 5 )) -eq 0 ]; }

i=0
for src in $(want end_to_end && echo "$P"/end_to_end/*.vtra); do
    n=$(basename "$src" .vtra); i=$((i + 1)); pick "$i" || continue
    a=; [ -f "$P/end_to_end/$n.args" ] && a=$P/end_to_end/$n.args
    s=/dev/null; [ -f "$P/end_to_end/$n.in" ] && s=$P/end_to_end/$n.in
    d=; [ -f "$P/end_to_end/$n.dat" ] && d=$P/end_to_end/$n.dat
    cmp_prog "end_to_end.$n" "$src" "$a" "$s" "$d" "$(skipped end_to_end/$n)"
done

i=0
for src in $(want disasm && echo "$P"/disasm/*.vtra); do
    n=$(basename "$src" .vtra); i=$((i + 1)); pick "$i" || continue
    cmp_prog "disasm.$n" "$src" "" /dev/null "" "$(skipped disasm/$n)"
done

i=0
for src in $(want codegen && echo "$P"/codegen/*.vtra); do
    n=$(basename "$src" .vtra); i=$((i + 1)); pick "$i" || continue
    cmp_prog "codegen.$n" "$src" "" /dev/null "" "$(skipped codegen/$n)"
done

# generated arithmetic programs: the machine must also equal the awk oracle (.exp)
if want arith; then
sh "$P/arith/gen.sh" "$D/gen" 1 120 >/dev/null 2>&1 || t_fail arith.generate "gen.sh failed"
fi
i=0
for src in "$D"/gen/*.vtra; do
    want arith || break
    [ -f "$src" ] || continue
    n=$(basename "$src" .vtra); i=$((i + 1)); pick "$i" || continue
    cmp_prog "arith.$n" "$src" "" /dev/null "" "$(skipped arith/$n)"
    ( cd "$D" && timeout 120 "$VMTOOL" exec "$src" ) > "$D/arith.out" 2>/dev/null </dev/null
    t_assert_cmp "arith.$n.oracle" "$D/arith.out" "$D/gen/$n.exp"
done

# selfhost workloads
for p in $(want selfhost && echo lexer symtab_fnv elfhdr); do
    src=$P/selfhost/$p.vtra
    case $p in
        lexer) pat=lex_ ;;
        symtab_fnv) pat=sym_ ;;
        *) pat= ;;
    esac
    if [ -z "$pat" ]; then cmp_prog "selfhost.$p" "$src" "" /dev/null "" "$(skipped selfhost/$p)"; continue; fi
    j=0
    for inp in "$P"/selfhost/in/$pat*.src; do
        n=$(basename "$inp" .src); j=$((j + 1)); pick "$j" || continue
        cmp_prog "selfhost.$p.$n" "$src" "" "$inp" "" "$(skipped selfhost/$p.$n)"
    done
done
for n in $(want selfhost && echo lex_self lex_prec_table lex_comments); do
    printf '%s\n' "$n.src" > "$D/args.$n"
    cmp_prog "selfhost.lexer.argv.$n" "$P/selfhost/lexer.vtra" "$D/args.$n" /dev/null "$P/selfhost/in/$n.src" "$(skipped selfhost/lexer.argv.$n)"
done

# compile parity with the primitive compiler: accepted and rejected programs
for corpus in $(want parity && echo diag parse lex); do
    i=0
    for src in "$P"/$corpus/*.vtra; do
        n=$(basename "$src" .vtra); i=$((i + 1)); pick "$i" || continue
        fl=
        [ -f "$P/$corpus/$n.flags" ] && fl=$(cat "$P/$corpus/$n.flags")
        why=$(skipped "$corpus/$n")
        if [ -n "$why" ]; then t_skip "$corpus.$n" "$why"; continue; fi
        cmp_compile "parity.$corpus.$n" "$src" $fl
    done
done
t_summary
