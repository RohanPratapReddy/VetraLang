#!/bin/sh
# tests/platform/vdk/seed/arith/run.sh : layer "arith" = differential arithmetic corpus .
# gen.sh emits ~30 programs (>= 60,000 operator cases: + - * // % & | ^ ~ -x <&s >&s == != < <= > >= && || !, signed and unsigned),
# each compiled with $PRIMITIVE, run, and compared with `cmp` against the exact expected output computed by u_sixty_four.awk.
# Env: ARITH_SEED (default 1), ARITH_NRAND (random pairs per operator, default 120), ARITH_ONLY=<category glob>.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init arith
. "$HERE/../end_to_end/common.sh"
D=$T_DIR
G=$D/gen
sh "$HERE/gen.sh" "$G" "${ARITH_SEED:-1}" "${ARITH_NRAND:-120}" 2>/dev/null || { t_fail generator "gen.sh failed"; t_summary; exit 1; }
total=0
for src in "$G"/${ARITH_ONLY:-*}.vtra; do
    [ -f "$src" ] || continue
    name=$(basename "$src" .vtra)
    n=$(wc -l < "$G/$name.exp" | tr -d ' ')
    total=$((total + n))
    vt_compile "$src" "$D/$name.exe"
    if [ "$C_RC" != 0 ]; then t_fail "$name.compile" "primitive exit $C_RC: $(head -c 200 "$D/cerr" | tr '\n' '|')"; continue; fi
    vt_run "$D/$name.exe"
    if [ "$R_RC" != 0 ]; then t_fail "$name.run" "exit status $R_RC (stderr: $(head -c 120 "$D/rerr" | tr '\n' '|'))"; continue; fi
    if cmp -s "$D/rout" "$G/$name.exp"; then t_pass "$name"; continue; fi
    # report the first differing cases (line number, case text, got, want)
    msg=$(paste -d'|' "$G/$name.cases" "$D/rout" "$G/$name.exp" 2>/dev/null | awk -F'|' -v max=3 '$2 != $3 { c++; if (c <= max) printf "[line %d: %s => got %s want %s] ", NR, $1, $2, $3 } END { if (c > max) printf "(+%d more)", c - max; if (c == 0) printf "(length differs)" }')
    t_fail "$name" "$msg"
done
[ -n "${ARITH_ONLY:-}" ] || [ "$total" -ge 400 ] || t_fail corpus.size "only $total cases"
t_summary
