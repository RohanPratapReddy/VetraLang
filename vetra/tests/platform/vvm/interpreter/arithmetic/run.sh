#!/bin/sh
# tests/platform/vvm/interpreter/arithmetic/run.sh : layer "arithmetic" = for every generated <op>_<set>.vasm: assemble, verify, run, compare the 8-byte results with the
# expectation computed by u64.awk (see gen.awk). ARITHMETIC_REGEN_CHECK=1 regenerates the corpus into a temp directory and compares it with the committed files.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init arithmetic
D=$T_DIR
if [ -n "${ARITHMETIC_REGEN_CHECK:-}" ]; then
    mkdir -p "$D/regen"
    sh "$HERE/gen.sh" "$D/regen" || t_fail regen "gen.sh failed"
    for f in "$HERE"/*.vasm "$HERE"/*.out; do
        b=$(basename "$f")
        if cmp -s "$f" "$D/regen/$b"; then t_pass "regen.$b"; else t_fail "regen.$b" "committed file differs from gen.sh output"; fi
    done
    t_summary
    exit
fi
for src in "$HERE"/${ARITHMETIC_ONLY:-*}.vasm; do
    [ -f "$src" ] || continue
    name=$(basename "$src" .vasm)
    if ! t_asm "$src" "$D/$name.vmar"; then t_fail "$name.assemble" "$(head -c 200 "$D/aerr" | tr '\n' '|')"; continue; fi
    t_exec "$VMTOOL" verify "$D/$name.vmar"
    if [ "$T_RC" != 0 ]; then t_fail "$name.verify" "$(head -c 200 "$D/out" | tr '\n' '|')"; continue; fi
    t_exec "$VMTOOL" run "$D/$name.vmar"
    if [ "$T_RC" != 0 ]; then t_fail "$name.rc" "exit status $T_RC (stderr: $(head -c 200 "$D/err" | tr '\n' '|'))"; continue; fi
    if cmp -s "$D/out" "$HERE/$name.out"; then t_pass "$name"; else t_fail "$name.stdout" "results differ from $name.out ($(cmp "$D/out" "$HERE/$name.out" 2>&1 | head -1))"; fi
done
t_summary
