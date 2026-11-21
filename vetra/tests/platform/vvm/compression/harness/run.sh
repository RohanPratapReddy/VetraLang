#!/bin/sh
# run.sh : gate of the harness tests: the vector exchange over fixtures/*.json, and its negative control (a fixture with one input byte changed must FAIL the exchange). cross_host_determinism.sh and perf_report.sh are documented tools and are not run here. Environment: BOOT_COMPILER, TMPDIR.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../.." && pwd)
[ -n "${BOOT_COMPILER:-}" ] || BOOT_COMPILER=$(sh "$VETRA/tests/stdlib/support/runtime/toolchain.sh") || { echo "run.sh: no compiler"; exit 1; }
export BOOT_COMPILER
rc=0
sh "$HERE/vector_exchange.sh" || rc=1
T=$(mktemp -d "${TMPDIR:-/tmp}/harnessrun.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
# negative control: the frame of the second fixture no longer matches an input whose first byte differs
f=$HERE/fixtures/zero_table_uniform_text.json
sed 's/"input_hex": "61/"input_hex": "62/' "$f" > "$T/tampered_input.json"
if sh "$HERE/vector_exchange.sh" "$T/tampered_input.json" > "$T/neg.out" 2>&1; then echo "FAIL negative control: a tampered fixture passed"; rc=1; else echo "ok negative control: a tampered fixture fails"; fi
[ "$rc" -eq 0 ] && echo "harness: ok" || echo "harness: FAILED"
exit $rc
