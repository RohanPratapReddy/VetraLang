#!/bin/sh
# 01: build compl, pbc and the two launchers into $OUT (default ~/.tmp/laptop). About 5 minutes. Needs TMPDIR for scratch.
cd "$(dirname "$0")/../../.." || exit 2
OUT=${OUT:-$HOME/.tmp/laptop}; export TMPDIR=${TMPDIR:-$HOME/.tmp}; mkdir -p "$OUT" "$TMPDIR"
sh .dmp/.scripts/vdk/tools/vcmd/build_compl.sh "$OUT/compl" > "$OUT/build.log" 2>&1 || { echo "FAIL compiler build: see $OUT/build.log"; exit 1; }
for l in par_kernel cuda; do
  COMPL=$OUT/compl PBC=$OUT/pbc sh vetra/vdk/tools/vetrac/compile_native.sh --privilege=off vetra/vdk/vre/vvm/exec/fabric/launchers/$l.vtra -o "$OUT/launch_$l" > "$OUT/launch_$l.log" 2>&1 || { echo "FAIL launcher $l: see $OUT/launch_$l.log"; exit 1; }
done
echo "PASS built in $OUT: compl pbc launch_par_kernel launch_cuda (vbf_exec: copy it from a built tree, see the handoff)"
