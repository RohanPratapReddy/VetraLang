#!/bin/sh
# 06: the suites that must still pass after any fix: compl lang tests and the fabric host. Shows a progress bar.
cd "$(dirname "$0")/../../.." || exit 2
OUT=${OUT:-$HOME/.tmp/laptop}; export TMPDIR=${TMPDIR:-$HOME/.tmp} PROGRESS_FILE=${PROGRESS_FILE:-$HOME/.tmp/test_progress}
sh tests/vetrac/compl/run_tests.sh "$OUT/compl" 2>&1 | tail -3
echo "(expected: pass=558 fail=15; the 15 failures are older and listed in the handoff)"
[ -x "$OUT/vbf_exec" ] && [ -x "$OUT/job_host" ] && sh tests/vdk/vre/vvm/fabric_host.sh "$OUT/compl" "$OUT/pbc" "$OUT/vbf_exec" "$OUT/job_host" 2>&1 | tail -3 || echo "fabric host skipped: needs $OUT/vbf_exec and $OUT/job_host (build the job host from vetra/vdk/vre/vvm/exec/kernel_host/main.vtra)"
