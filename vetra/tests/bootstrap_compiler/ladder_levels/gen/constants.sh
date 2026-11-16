#!/bin/sh
# gen/constants.sh : writes the generated cases of the category constants: 50 programs of 8 random constant expressions (400 expressions),
# expected values from the awk model of the specification (model.awk, exprgen.awk, u64.awk), nothing from the compiler.
# Usage: sh constants.sh [OUTDIR]   (default: ../cases/constants/generated)   REGEN_CHECK=1: regenerate into a scratch directory and
# fail when the files in OUTDIR differ. No timestamps, paths or unseeded randomness.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
ARITH=$HERE/../../../primitive/arith/u_sixty_four.awk
OUT=${1:-$HERE/../cases/constants/generated}
if [ -n "${REGEN_CHECK:-}" ]; then
    SCR=$(mktemp -d "${TMPDIR:-/tmp}/genconst.XXXXXX") || exit 99
    trap 'rm -rf "$SCR"' EXIT
    REGEN_CHECK= sh "$0" "$SCR" || exit 1
    diff -r "$SCR" "$OUT" > /dev/null || { echo "gen/constants.sh: the committed files differ from the generator output" >&2; exit 1; }
    exit 0
fi
mkdir -p "$OUT" || exit 99
HELP=$(mktemp "${TMPDIR:-/tmp}/genhelp.XXXXXX") || exit 99
trap 'rm -f "$HELP"' EXIT
sh "$HERE/printing_helpers.sh" > "$HELP"
awk -f "$ARITH" -f "$HERE/model.awk" -f "$HERE/exprgen.awk" -f "$HERE/constants.awk" -v OUT="$OUT" -v HELPERS="$HELP" -v PROGRAMS=${PROGRAMS:-50} -v PER=${PER:-8} /dev/null
