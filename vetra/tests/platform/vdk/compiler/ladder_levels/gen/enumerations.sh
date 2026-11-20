#!/bin/sh
# gen/enumerations.sh : writes the width and boundary grid of the category enumerations (NAME.vtra and NAME.rc) by gen/enumerations.awk; the expected exit
# status is computed from the underlying type rule by awk. The other cases of the category are hand written files. REGEN_CHECK=1 verifies the grid files.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
DEST=$HERE/../cases/enumerations
if [ -n "${REGEN_CHECK:-}" ]; then
    TMP=$(mktemp -d "${TMPDIR:-/tmp}/enumerations.XXXXXX") || exit 99
    trap 'rm -rf "$TMP"' EXIT
    awk -f "$HERE/enumerations.awk" -v OUT="$TMP" /dev/null || exit 1
    bad=0
    for f in "$TMP"/*; do cmp -s "$f" "$DEST/$(basename "$f")" || { echo "FAIL enumerations/$(basename "$f"): differs from the generator"; bad=1; }; done
    exit $bad
fi
awk -f "$HERE/enumerations.awk" -v OUT="$DEST" /dev/null
