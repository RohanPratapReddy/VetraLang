#!/bin/sh
# 03: the PTX of the loop, checked on its own. The version and target lines must suit the driver (the first thing that fails on a new GPU).
# The assembler is $PTXAS, else ptxas of the PATH, else (under WSL) the newest ptxas.exe of the toolkits installed in Windows.
cd "$(dirname "$0")/../../.." || exit 2
OUT=${OUT:-$HOME/.tmp/laptop}; P=$OUT/smoke/par_kernel_1.ptx
[ -f "$P" ] || { echo "FAIL run 02 first"; exit 1; }
sed -n 1,12p "$P"
A=${PTXAS:-$(command -v ptxas)}
[ -n "$A" ] || A=$(ls -d "/mnt/c/Program Files/NVIDIA GPU Computing Toolkit/CUDA/"v*/bin/ptxas.exe 2>/dev/null | sort -V | tail -1)
[ -n "$A" ] || { echo "no ptxas: skipped"; exit 0; }
"$A" --version > /dev/null 2>&1 || { echo "skipped: $A does not start here (WSL without Windows interop?); run it from Windows on $P"; exit 0; }
I=$P; O=$OUT/smoke/par_kernel_1.cubin
case $A in *.exe) I=$(wslpath -w "$I"); O=$(wslpath -w "$O");; esac
echo "assembler: $A"
"$A" -arch=sm_89 "$I" -o "$O" || { echo "FAIL ptxas refused it: the message names the line; fix in vetra/vdk/tools/vetrac/pbc/compile/gpu/ptx/code.vtra"; exit 1; }
echo "PASS ptxas accepts the PTX for sm_89 (RTX 4070)"
