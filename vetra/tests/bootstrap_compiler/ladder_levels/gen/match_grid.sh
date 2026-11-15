#!/bin/sh
# gen/match_grid.sh : writes the grid_* cases of the category match_statements (NAME.vtra and NAME.rc) with gen/match_grid.awk: enums of 1, 2, 3, 16 and 255
# variants with every arm order (all permutations for up to three variants), each arm adding its own weight to the exit status, integer matches over the limits of
# each type and bool matches; every expected status is computed by awk, never by a compiler. REGEN_CHECK=1 regenerates into a scratch directory and fails when a
# committed file differs.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
DEST=$HERE/../cases/match_statements
if [ -n "${REGEN_CHECK:-}" ]; then
    TMP=$(mktemp -d "${TMPDIR:-/tmp}/match_grid.XXXXXX") || exit 99
    trap 'rm -rf "$TMP"' EXIT
    awk -f "$HERE/match_grid.awk" -v OUT="$TMP" /dev/null || exit 1
    bad=0
    for f in "$TMP"/*; do cmp -s "$f" "$DEST/$(basename "$f")" || { echo "FAIL match_statements/$(basename "$f"): differs from the generator"; bad=1; }; done
    exit $bad
fi
awk -f "$HERE/match_grid.awk" -v OUT="$DEST" /dev/null
