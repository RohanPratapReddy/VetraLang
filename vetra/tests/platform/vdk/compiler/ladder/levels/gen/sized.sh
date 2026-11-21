#!/bin/sh
# gen/sized.sh : writes the generated cases of the category sized: 7 types x 12 operators = 84 programs with every pair of boundary operands
# (about 40,000 checks), expected values from the awk model (model.awk, u64.awk), nothing from the compiler.
# Usage: sh sized.sh [OUTDIR]   (default: ../cases/sized/generated)   REGEN_CHECK=1: regenerate into a scratch directory and fail when
# the files in OUTDIR differ. The files are generated at test time (tests/platform/vdk/compiler/ladder/types/run.sh) and not committed.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
ARITH=$HERE/../../../../seed/arith/u_sixty_four.awk
OUT=${1:-$HERE/../cases/sized/generated}
if [ -n "${REGEN_CHECK:-}" ]; then
    SCR=$(mktemp -d "${TMPDIR:-/tmp}/gensized.XXXXXX") || exit 99
    trap 'rm -rf "$SCR"' EXIT
    REGEN_CHECK= sh "$0" "$SCR" || exit 1
    diff -r "$SCR" "$OUT" > /dev/null || { echo "gen/sized.sh: the files differ from the generator output" >&2; exit 1; }
    exit 0
fi
mkdir -p "$OUT" || exit 99
HELP=$(mktemp "${TMPDIR:-/tmp}/genhelp.XXXXXX") || exit 99
trap 'rm -f "$HELP"' EXIT
sh "$HERE/printing_helpers.sh" > "$HELP"
awk -f "$ARITH" -f "$HERE/model.awk" -f "$HERE/sized.awk" -v OUT="$OUT" -v HELPERS="$HELP" /dev/null
