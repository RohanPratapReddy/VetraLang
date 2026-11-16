#!/bin/sh
# arith/gen.sh <outdir> [seed] [nrand] : emit the arithmetic differential corpus into <outdir>.
# POSIX sh + awk. Exact 64-bit arithmetic comes from u_sixty_four.awk (awk doubles are NOT exact above 2^53); nothing here uses
# the compiler or bc/dc. Per category X: X.vtra (program), X.exp (expected stdout, decimal, one result per line),
# X.cases (human-readable case per output line). Defaults: seed 1, 120 random pairs per operator.
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=${1:?usage: gen.sh <outdir> [seed] [nrand]}
SEED=${2:-${ARITH_SEED:-1}}
NRAND=${3:-${ARITH_NRAND:-120}}
mkdir -p "$OUT" || exit 1
awk -v OUT="$OUT" -v SEED="$SEED" -v NRAND="$NRAND" -v LIBDIR="$HERE/../end_to_end/lib" -f "$HERE/u_sixty_four.awk" -f "$HERE/gen.awk" /dev/null
