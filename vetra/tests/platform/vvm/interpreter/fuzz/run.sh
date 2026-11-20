#!/bin/sh
# tests/platform/vvm/interpreter/fuzz/run.sh : layer "fuzz" = mutation fuzzing of the verifier (and of the machine on accepted mutants) over native-free containers of the
# accept corpus. Each run must exit 0 (no crash, no hang under timeout), print its counters, and repeat exactly for the same seed. Total mutants:
# FUZZ_COUNT (default 12000) per file and seed, 8 files, 2 seeds = 192000 by default.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init fuzz
D=$T_DIR
COUNT=${FUZZ_COUNT:-12000}
total=0
for name in minimal arithmetic_chain loop_with_osr nested_loops_two_osr calls_and_windows recursion wide_function exception_ranges; do
    src=$HERE/../verifier/accept/$name.vasm
    t_asm "$src" "$D/$name.vmar" || { t_fail "$name.assemble"; continue; }
    for seed in 1 2; do
        T_TIMEOUT=300 t_exec "$VMTOOL" fuzz "$D/$name.vmar" "$seed" "$COUNT" 3000
        if [ "$T_RC" != 0 ]; then t_fail "$name.seed$seed" "exit $T_RC (stderr: $(head -c 120 "$D/err" | tr '\n' '|'))"; continue; fi
        first=$(cat "$D/out")
        case $first in "mutants=$COUNT accepted="*) ;; *) t_fail "$name.seed$seed" "unexpected output '$first'"; continue ;; esac
        total=$((total + COUNT))
        if [ "$seed" = 1 ]; then
            T_TIMEOUT=300 t_exec "$VMTOOL" fuzz "$D/$name.vmar" 1 "$COUNT" 3000
            t_assert_eq "$name.repeatable" "$(cat "$D/out")" "$first"
        fi
        t_pass "$name.seed$seed"
    done
done
echo "fuzz: $total mutants verified without crash or hang"
t_summary
