#!/bin/sh
# 04: the older launcher (one thread, a container whose entry is main) on the real GPU. Expect exit 0 for pure compute.
cd "$(dirname "$0")/../../.." || exit 2
OUT=${OUT:-$HOME/.tmp/laptop}; export TMPDIR=${TMPDIR:-$HOME/.tmp}; W=$OUT/cuda_work; rm -rf "$W"; mkdir -p "$W"
printf '$lang: 6;\n$fn: main(int64 argc, ptr argv) -> int64 { $var: int64 s <- 0; $var: int64 i <- 0; $while (i < 1000) { s <- s + i; i <- i + 1; } $ret 0; }\n' > "$W/pure.vtra"
COMPL=$OUT/compl PBC=$OUT/pbc sh vetra/vdk/tools/vetrac/compile_native.sh --privilege=off --emit-vbf "$W/pure.vbf" "$W/pure.vtra" -o "$W/pure" > "$W/b.log" 2>&1 || { echo "FAIL build: $W/b.log"; exit 1; }
VETRA_DEVICE=gpu:0 VETRA_PBC=$OUT/pbc "$OUT/launch_cuda" "$OUT/vbf_exec" "$W/pure.vbf"; rc=$?
echo "exit $rc"; [ "$rc" = 0 ] && echo "PASS" || echo "FAIL (81 no driver, 82 no device, 83 no context, 85 refused PTX, 86 no entry, 87 launch failed, 90 syscalls, 91 pbc)"
[ "$rc" = 0 ]
