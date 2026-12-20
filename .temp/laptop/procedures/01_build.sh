#!/bin/sh
# 01: build compl and pbc, then the programs the later steps need (launch_cuda, vbf_exec, job_host) into $OUT (default ~/.tmp/laptop). Needs TMPDIR for scratch.
cd "$(dirname "$0")/../../.." || exit 2
OUT=${OUT:-$HOME/.tmp/laptop}; export TMPDIR=${TMPDIR:-$HOME/.tmp}; mkdir -p "$OUT" "$TMPDIR"
sh .dmp/.scripts/vdk/tools/vcmd/build_compl.sh "$OUT/compl" > "$OUT/build.log" 2>&1 || { echo "FAIL compiler build: see $OUT/build.log"; exit 1; }
export COMPL=$OUT/compl PBC=$OUT/pbc
NATIVE=vetra/vdk/tools/vetrac/compile_native.sh
# the three do not depend on each other, so they are built at the same time
sh "$NATIVE" --privilege=off vetra/vdk/vre/vvm/exec/fabric/launchers/cuda.vtra -o "$OUT/launch_cuda" > "$OUT/launch_cuda.log" 2>&1 & cuda=$!
sh "$NATIVE" --privilege=off vetra/vdk/vre/vvm/exec/kernel_host/main.vtra -o "$OUT/job_host" > "$OUT/job_host.log" 2>&1 & host=$!
sh .dmp/.scripts/vdk/vre/vvm/build_exec.sh "$OUT/vbf_exec" "$OUT/compl" "$OUT/pbc_core" > "$OUT/vbf_exec.log" 2>&1 & exec_=$!
bad=0
wait "$cuda" || { echo "FAIL launch_cuda: see $OUT/launch_cuda.log"; bad=1; }
wait "$host" || { echo "FAIL job_host: see $OUT/job_host.log"; bad=1; }
wait "$exec_" || { echo "FAIL vbf_exec: see $OUT/vbf_exec.log"; bad=1; }
[ "$bad" = 0 ] || exit 1
echo "PASS built in $OUT: compl pbc launch_cuda job_host vbf_exec"
