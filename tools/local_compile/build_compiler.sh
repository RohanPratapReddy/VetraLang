#!/bin/sh
# build_compiler.sh [output]: builds the main compiler with a byte-for-byte fixpoint check
set -eu
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
export TMPDIR="${TMPDIR:-$HOME/.tmp}"
mkdir -p "$TMPDIR"
OUT=${1:-$TMPDIR/compl}
sh "$ROOT/vetra/vdk/tools/vcmd/build_compl.sh" "$OUT"
echo "compiler: $OUT"
