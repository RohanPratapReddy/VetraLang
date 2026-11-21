#!/bin/sh
# gen/slices.sh : the generated cases of the slices category (files cases/slices/generated_*.vtra with .out, .rc and .err). Single source of
# truth of those files: the programs are written by gen/slices.awk and every expected line is computed there by awk arithmetic (unsigned
# 64-bit comparisons on decimal strings), never by a compiler.
#   bound_grid    slicing an array, a slice and a buffer view with every pair (lo, hi) of a grid that holds 0, the length, one past it, 2^31,
#                 2^32, 2^63 and 2^64-1: the length, the pointer offset and the element sum, or the bounds trap
#   kind_grid     the same for the eight element kinds with a smaller grid
#   chain_grid    a slice of a slice: outer bounds, inner bounds relative to the outer slice, trap at the first failing check
#   straddle      two slices and scalars with the slice pointer in the sixth argument slot, for every number of leading scalars
#   many_params   functions of 255 parameters (every other one a slice; only slices; scalars then slices)
#   deep_chain    a buffer view sliced by [1:] 10, 100, 1000 and 10000 times
#   string_matrix str == and != over every pair of strings with embedded NUL bytes and different lengths
# Usage: sh slices.sh                    writes the files
#        REGEN_CHECK=1 sh slices.sh      writes into a scratch directory and fails when the committed files differ
HERE=$(cd "$(dirname "$0")/.." && pwd)
export LC_ALL=C
OUT=$HERE/cases/slices
if [ -n "${REGEN_CHECK:-}" ]; then
    OUT=$(mktemp -d "${TMPDIR:-/tmp}/genslices.XXXXXX") || exit 99
    trap 'rm -rf "$OUT"' EXIT
else
    rm -f "$OUT"/generated_*
fi
HELPER=$(sh "$HERE/gen/printing_helpers.sh")
export HELPER
awk -v out="$OUT" -f "$HERE/gen/slices.awk" || exit 1
if [ -n "${REGEN_CHECK:-}" ]; then
    for f in "$OUT"/generated_*; do
        cmp -s "$f" "$HERE/cases/slices/$(basename "$f")" || { echo "gen/slices.sh: $(basename "$f") differs from the committed file"; exit 1; }
    done
    [ "$(ls "$OUT" | wc -l)" = "$(ls "$HERE"/cases/slices/generated_* | wc -l)" ] || { echo "gen/slices.sh: file count differs"; exit 1; }
fi
