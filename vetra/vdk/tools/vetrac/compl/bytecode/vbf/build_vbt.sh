#!/bin/sh
# Converts operational-bytecodes.vcf into the binary bytecode table with the main compiler (vcf2bin.vtra) and checks the row count against
# the table's own total_opcodes. usage: build_vbt.sh <compl> <output.vbt>
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
COMPL=${1:?compiler}
OUT=${2:?output}
TMP=${TMPDIR:-/root/.tmp}/vcf2bin.$$
"$COMPL" --profile=release "$HERE/vcf2bin.vtra" -o "$TMP"
"$TMP" "$HERE/operational-bytecodes.vcf" "$OUT"
rm -f "$TMP"
want=$(sed -n 's/^total_opcodes = //p' "$HERE/operational-bytecodes.vcf" | head -1)
got=$(od -An -tu4 -j8 -N4 "$OUT" | tr -d ' ')
if [ "$want" != "$got" ]; then echo "vbt: $got rows, the table declares $want" >&2; exit 1; fi
echo "vbt: $got rows"
