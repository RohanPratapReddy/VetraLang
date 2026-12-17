#!/bin/sh
# 02: the loop with the pool "gpu" on the real GPU. Expect: exit 0, NO line "no gpu to run on", and the launcher is the one that did the work.
cd "$(dirname "$0")/../../.." || exit 2
OUT=${OUT:-$HOME/.tmp/laptop}; export TMPDIR=${TMPDIR:-$HOME/.tmp}
W=$OUT/smoke; rm -rf "$W"; mkdir -p "$W"
cp .temp/laptop/programs/loop.vtra "$W/"
sed -i "s#@REPO@#$(pwd)#" "$W/loop.vtra"
COMPL=$OUT/compl PBC=$OUT/pbc sh vetra/vdk/tools/vetrac/compile_native.sh --privilege=off "$W/loop.vtra" -o "$W/loop" > "$W/build.log" 2>&1 || { echo "FAIL build: $W/build.log"; exit 1; }
[ -s "$W/loop.par_kernel_1.ptx" ] || { echo "FAIL no PTX file beside the program"; exit 1; }
cp "$OUT/launch_par_kernel" "$W/vetra_par_kernel"
"$W/loop" 2> "$W/err.txt"; rc=$?
echo "exit $rc"; cat "$W/err.txt"
case $rc in
  0) grep -q "no gpu" "$W/err.txt" && { echo "FAIL ran on the cpu: the launcher said no gpu (see the exit code table in the handoff)"; exit 1; }; echo "PASS ran on the GPU, result checked by the program";;
  77) echo "FAIL the launch failed (launcher exit 7): the PTX loaded but the kernel did not run: see handoff, 'launch failed'";;
  74|75|76) echo "FAIL driver refused the PTX (74), no entry (75) or no device memory (76): see handoff";;
  *) echo "FAIL exit $rc";;
esac
[ "$rc" = 0 ]
