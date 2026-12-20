#!/bin/sh
# 05: is the GPU path worth it? 8 million items: the same loop with the pool "gpu" on the GPU and on the cpu threads (the cpu run is the same program with a PTX folder that does not exist, so it finds no kernel).
cd "$(dirname "$0")/../../.." || exit 2
OUT=${OUT:-$HOME/.tmp/laptop}; export TMPDIR=${TMPDIR:-$HOME/.tmp}; W=$OUT/bench; rm -rf "$W"; mkdir -p "$W"
# the import path is relative: a folder name in an import holds no dot, and the scratch folder is under ~/.tmp
cp .temp/laptop/programs/bench.vtra "$W/"; sed -i "s#@REPO@#$(realpath --relative-to="$W" .)#" "$W/bench.vtra"
VETRA_PTX_DIR=$W COMPL=$OUT/compl PBC=$OUT/pbc sh vetra/vdk/tools/vetrac/compile_native.sh --privilege=off "$W/bench.vtra" -o "$W/bench" > "$W/b.log" 2>&1 || { echo "FAIL build: $W/b.log"; exit 1; }
# run <PTX folder>
run() { t0=$(date +%s%N); VETRA_PTX_DIR=$1 "$W/bench" 2> "$W/err.txt"; rc=$?; t1=$(date +%s%N); echo "  exit $rc, $(( (t1 - t0) / 1000000 )) ms; $(head -1 "$W/err.txt")"; }
echo "cpu threads (no PTX folder, so there is no gpu path):"; run "$W/none"
echo "gpu:"; run "$W"
echo "Both must exit 0, and the gpu line must not say 'no gpu'. The PTX is unoptimised and the buffers are copied to the device and back, so the GPU may lose at first: that is the next thing to fix (handoff, 'speed')."
