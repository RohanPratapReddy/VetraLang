#!/bin/sh
# 03: the PTX of the loop, checked on its own. The version and target lines must suit the driver (the first thing that fails on a new GPU).
cd "$(dirname "$0")/../../.." || exit 2
OUT=${OUT:-$HOME/.tmp/laptop}; P=$OUT/smoke/loop.par_kernel_1.ptx
[ -f "$P" ] || { echo "FAIL run 02 first"; exit 1; }
sed -n 1,12p "$P"
if command -v ptxas >/dev/null; then ptxas -arch=sm_89 "$P" -o /dev/null && echo "PASS ptxas accepts the PTX for sm_89 (RTX 4070)" || { echo "FAIL ptxas refused it: the message names the line; fix in vetra/vdk/tools/vetrac/pbc/compile/gpu/ptx/code.vtra"; exit 1; }
else echo "no ptxas: skipped"; fi
