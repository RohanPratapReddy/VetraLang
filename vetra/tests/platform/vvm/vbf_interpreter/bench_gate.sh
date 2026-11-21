#!/bin/sh
# bench_gate.sh : the benchmark gate of docs/platform/vvm/37 section 14. Every program of bench/ is run in every mode with two problem sizes; the whole process is timed (start-up included), the median of RUNS
# samples (default 5; the document asks for 15 on a quiet host) is printed per program and mode with the ratio to native and to interpret, and the difference of the two sizes gives the start-up cost.
# Modes: native (the lowering of the front end output, run directly), oracle (the bootstrap compiler), interpret, tiered (the controller counts and compiles nothing the interpreter does not run: the cell is
# simulated, see GAPS.md), launcher native (vbfx.sh, the cached ELF). Output: a table on standard output; with WRITE_RESULTS=1 also docs/.vetra/tests/platform/vvm/vbf_interpreter/RESULTS.md (measured numbers, host, date, samples). No target is
# reported as a measurement. Environment: BOOT_COMPILER, RUNS, SMALL (default 2000), LARGE (default scaled per program in the table below), TMPDIR (scratch on disk, never /tmp).
RUN=$(mktemp -d "${TMPDIR:-/root/.tmp}/vbfxbench.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
. "$(dirname "$0")/tools_env.sh"
RUNS=${RUNS:-5}
export LC_ALL=C
now_ns() { date +%s%N; }
# median wall time in milliseconds of RUNS runs of the command
median_ms() {
    i=0; : > "$RUN/samples"
    while [ "$i" -lt "$RUNS" ]; do
        s=$(now_ns); "$@" > /dev/null 2>&1; e=$(now_ns)
        echo $(( (e - s) / 1000 )) >> "$RUN/samples"; i=$((i + 1))
    done
    sort -n "$RUN/samples" | awk '{ a[NR] = $1 } END { printf "%.2f", a[int((NR + 1) / 2)] / 1000 }'
}
sizes() { case $1 in
    bench_loop_sum) echo "20000 1000000" ;; bench_loop_calls) echo "20000 1000000" ;; bench_loop_nested) echo "20000 1000000" ;; bench_call_fib) echo "15 23" ;; bench_call_chain) echo "5000 200000" ;;
    bench_float_poly) echo "5000 200000" ;; bench_float_math) echo "5000 200000" ;; bench_container_fill) echo "65536 655360" ;; bench_string_scan) echo "65536 655360" ;;
    bench_callable_dispatch) echo "5000 200000" ;; esac; }
HOST=$(uname -srm)
OUT=$RUN/table
{
echo "# measured $(date -u +%Y-%m-%d) on $HOST, $RUNS samples per cell, median wall time of the whole process in milliseconds"
printf '%-24s %-8s %-10s %10s %10s %10s %10s %10s\n' program size mode ms x_native x_interp startup_ms ok
} > "$OUT"
total=0; bad=0
for p in "$HERE"/bench/*.vtra; do
    n=$(basename "$p" .vtra); set -- $(sizes "$n"); small=$1; large=$2
    for sz in $small $large; do
        sed "s/SIZE/$sz/g" "$p" > "$RUN/src.vtra"
        "$CONVERT" < "$RUN/src.vtra" > "$RUN/conv" 2>/dev/null; tail -n +2 "$RUN/conv" > "$RUN/list"
        awk -f "$LOWDIR/bindings.awk" "$RUN/src.vtra" > "$RUN/bind"
        sh "$LOWDIR/lower_listing.sh" "$RUN/list" "$RUN/bind" "$RUN/nat.elf" 2>/dev/null || { echo "$n: lowering refused" >> "$OUT"; continue; }
        rm -f "$RUN/orc.elf"; ( cd "$RUN" && "$BOOT_COMPILER" "$RUN/src.vtra" -o "$RUN/orc.elf" --lang 1 > /dev/null 2>&1 )
        "$RUN/nat.elf" > "$RUN/ref.out" 2>&1; ref=$?
        t_nat=$(median_ms "$RUN/nat.elf")
        t_int=$(median_ms "$VBFX" --exec-mode=interpret --bindings="$RUN/bind" "$RUN/list")
        t_tie=$(median_ms "$VBFX" --exec-mode=tiered --tierup=10:100 --bindings="$RUN/bind" "$RUN/list")
        t_orc=-; [ -x "$RUN/orc.elf" ] && t_orc=$(median_ms "$RUN/orc.elf")
        for mode in native oracle interpret tiered; do
            case $mode in native) t=$t_nat ;; oracle) t=$t_orc ;; interpret) t=$t_int ;; tiered) t=$t_tie ;; esac
            [ "$t" = - ] && continue
            case $mode in
                interpret) "$VBFX" --exec-mode=interpret --bindings="$RUN/bind" "$RUN/list" > /dev/null 2>&1; rc=$? ;;
                tiered) "$VBFX" --exec-mode=tiered --tierup=10:100 --bindings="$RUN/bind" "$RUN/list" > /dev/null 2>&1; rc=$? ;;
                oracle) "$RUN/orc.elf" > /dev/null 2>&1; rc=$? ;;
                native) rc=$ref ;;
            esac
            ok=ok; total=$((total + 1)); [ "$rc" = "$ref" ] || { ok=DIFF; bad=$((bad + 1)); }
            xn=$(awk -v a="$t" -v b="$t_nat" 'BEGIN { if (b > 0) printf "%.1f", a / b; else print "-" }')
            xi=$(awk -v a="$t" -v b="$t_int" 'BEGIN { if (b > 0) printf "%.2f", a / b; else print "-" }')
            st=-
            if [ "$sz" = "$small" ]; then echo "$t" > "$RUN/small_$mode"; else
                st=$(awk -v ts="$(cat "$RUN/small_$mode")" -v tl="$t" -v s="$small" -v l="$large" 'BEGIN { printf "%.2f", ts - (tl - ts) * s / (l - s) }'); fi
            printf '%-24s %-8s %-10s %10s %10s %10s %10s %10s\n' "$n" "$sz" "$mode" "$t" "$xn" "$xi" "$st" "$ok" >> "$OUT"
        done
    done
done
cat "$OUT"
echo "gate: $total cells, $bad with a result different from native"
if [ "${WRITE_RESULTS:-0}" = 1 ]; then
    { echo "# RESULTS: benchmark gate of the VBF executor"; echo; echo "Written by bench_gate.sh. Every figure below is **measured** (host and date in the first line of the table); the targets of docs/platform/vvm/37 section 14 are guidance and are not repeated here."; echo; echo '```text'; cat "$OUT"; echo '```'; cat "$HERE/results_notes.txt" 2> /dev/null; } > "$HERE/../../../../../docs/.vetra/tests/platform/vvm/vbf_interpreter/RESULTS.md"
fi
[ "$bad" = 0 ]
