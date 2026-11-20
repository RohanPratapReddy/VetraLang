#!/bin/sh
# perf.sh : native versus machine run time of the programs in perf/ (median of PERF_RUNS runs, default 5), printed as a markdown table.
# Usage: PRIMITIVE=... VMTOOL=... sh perf.sh        (not part of run.sh: wall-clock numbers depend on the host)
HERE=$(cd "$(dirname "$0")" && pwd)
RUNS=${PERF_RUNS:-5}
W=$(mktemp -d "${TMPDIR:-/tmp}/perf.XXXXXX"); trap 'rm -rf "$W"' EXIT
now() { date +%s%N; }
median() { sort -n | awk '{ a[NR] = $1 } END { print a[int((NR + 1) / 2)] }'; }
echo "| Program | Native ms | Machine ms | Machine / native | Exit status (equal) |"
echo "| :-- | --: | --: | --: | :-: |"
for src in "$HERE"/perf/*.vtra; do
    n=$(basename "$src" .vtra)
    "$PRIMITIVE" "$src" -o "$W/$n" || exit 1
    "$VMTOOL" compile "$src" -o "$W/$n.vmar" || exit 1
    : > "$W/nt"; : > "$W/vt"
    i=0
    while [ "$i" -lt "$RUNS" ]; do
        t0=$(now); "$W/$n" > /dev/null; nrc=$?; t1=$(now); echo $(( (t1 - t0) / 1000000 )) >> "$W/nt"
        t0=$(now); "$VMTOOL" run "$W/$n.vmar" > /dev/null; vrc=$?; t1=$(now); echo $(( (t1 - t0) / 1000000 )) >> "$W/vt"
        i=$((i + 1))
    done
    nm=$(median < "$W/nt"); vm=$(median < "$W/vt")
    ratio=$(awk -v a="$vm" -v b="$nm" 'BEGIN { if (b < 1) b = 1; printf "%.0fx", a / b }')
    same=no; [ "$nrc" = "$vrc" ] && same=yes
    echo "| $n | $nm | $vm | $ratio | $nrc ($same) |"
done
