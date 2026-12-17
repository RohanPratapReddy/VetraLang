#!/bin/sh
# 05: is the GPU path worth it? 64 million items: the same loop with the pool "gpu" on the GPU and on the cpu threads (VETRA_NO_GPU is not a switch: the cpu run is the program without the launcher beside it).
cd "$(dirname "$0")/../../.." || exit 2
OUT=${OUT:-$HOME/.tmp/laptop}; export TMPDIR=${TMPDIR:-$HOME/.tmp}; W=$OUT/bench; rm -rf "$W"; mkdir -p "$W"
cp .temp/laptop/programs/bench.vtra "$W/"; sed -i "s#@REPO@#$(pwd)#" "$W/bench.vtra"
COMPL=$OUT/compl PBC=$OUT/pbc sh vetra/vdk/tools/vetrac/compile_native.sh --privilege=off "$W/bench.vtra" -o "$W/bench" > "$W/b.log" 2>&1 || { echo "FAIL build: $W/b.log"; exit 1; }
run() { t0=$(date +%s%N); "$W/bench" 2> "$W/err.txt"; rc=$?; t1=$(date +%s%N); echo "  exit $rc, $(( (t1 - t0) / 1000000 )) ms; $(head -1 "$W/err.txt")"; }
echo "cpu threads (no launcher beside the program):"; run
cp "$OUT/launch_par_kernel" "$W/vetra_par_kernel"
echo "gpu (through vetra_par_kernel):"; run
echo "Both must exit 0, and the gpu line must not say 'no gpu'. The PTX is unoptimised and the buffers cross the memory file twice, so the GPU may lose at first: that is the next thing to fix (handoff, 'speed')."
