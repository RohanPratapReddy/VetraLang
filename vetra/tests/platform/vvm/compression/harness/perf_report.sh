#!/bin/sh
# perf_report.sh : performance report of the engine on the fixed determinism inputs (no thresholds, never fails on speed; NOT part of the default gate). Builds determinism_encode, runs it REPEAT times (default 3) and prints per configuration and input: input bytes, frame bytes, ratio (frame / input) and the median wall time of the whole run in milliseconds (the run encodes every configuration once, so the time is for the program, not per frame). Numbers depend on this machine; they are to be compared with an earlier report of the same machine by a person.
# Environment: BOOT_COMPILER, TMPDIR, REPEAT.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../.." && pwd)
[ -n "${BOOT_COMPILER:-}" ] || BOOT_COMPILER=$(sh "$VETRA/tests/stdlib/support/runtime/toolchain.sh") || { echo "perf: no compiler"; exit 1; }
export BOOT_COMPILER
T=$(mktemp -d "${TMPDIR:-/tmp}/perfreport.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
sh "$HERE/build_unit.sh" "$HERE/determinism_encode.vtra" "$T/enc.bin" > "$T/build.log" 2>&1 || { echo "perf: build failed"; cat "$T/build.log"; exit 1; }
i=0; : > "$T/times"
while [ "$i" -lt "${REPEAT:-3}" ]; do
    s=$(date +%s%N)
    "$T/enc.bin" > "$T/out" 2>/dev/null || { echo "perf: run failed"; exit 1; }
    e=$(date +%s%N)
    echo $(( (e - s) / 1000000 )) >> "$T/times"
    i=$((i + 1))
done
med=$(sort -n "$T/times" | awk '{ a[NR] = $1 } END { print a[int((NR + 1) / 2)] }')
echo "configuration input input_bytes frame_bytes ratio"
awk '$1 == "input" { inb[$3] = $4 } $1 == "frame_digest" { printf "%s %s %s %s %.4f\n", $2, $3, inb[$3], $4, $4 / inb[$3] } $1 == "error" { printf "%s %s %s refused(%s) -\n", $2, $3, inb[$3], $4 }' "$T/out"
echo "median whole run: $med ms over ${REPEAT:-3} runs"
exit 0
