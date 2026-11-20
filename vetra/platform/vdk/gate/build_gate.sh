#!/bin/sh
# build_gate.sh : build the gate programs with the primitive compiler (Vetra-0 has no import, so each program is the
# concatenation of its parts; declarations may appear in any order, so the parts are simply appended).
# Usage: sh build_gate.sh <primitive-compiler> <outdir> [sha256sum|compare_files|verify_reproducibility ...]
# With no program names all three are built. Each program <p> is written to <outdir>/<p>; the concatenated source
# is kept as <outdir>/<p>.vtra for inspection.
#   sha256sum              = sha256.vtra + gate_common.vtra + gate/sha256sum.vtra
#   compare_files          = gate_common.vtra + gate/compare_files.vtra
#   verify_reproducibility = sha256.vtra + gate_common.vtra + ../src/verify_reproducibility.vtra
# The compiler is used only to compile these files; nothing here depends on any later compiler of the chain.
set -eu
[ "$#" -ge 2 ] || { echo "usage: build_gate.sh <primitive-compiler> <outdir> [program ...]" >&2; exit 2; }
HERE=$(cd "$(dirname "$0")" && pwd)
CC=$1
OUT=$2
shift 2
mkdir -p "$OUT"
[ "$#" -gt 0 ] || set -- sha256sum compare_files verify_reproducibility
for p in "$@"; do
    case $p in
        sha256sum)              parts="$HERE/sha256.vtra $HERE/gate_common.vtra $HERE/sha256sum.vtra" ;;
        compare_files)          parts="$HERE/gate_common.vtra $HERE/compare_files.vtra" ;;
        verify_reproducibility) parts="$HERE/sha256.vtra $HERE/gate_common.vtra $HERE/../compiler/unit/verify_reproducibility.vtra" ;;
        *) echo "build_gate.sh: unknown program $p" >&2; exit 2 ;;
    esac
    cat $parts > "$OUT/$p.vtra"
    "$CC" "$OUT/$p.vtra" -o "$OUT/$p" --arena-mb 24
done
