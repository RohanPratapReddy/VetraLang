#!/bin/sh
# gen/payload_layout.sh : writes the cases of the category payload_layout (NAME.vtra and NAME.rc) from gen/payload_layout.specs (the hand cases) and from the
# grids of gen/payload_layout.awk (the files named generated_*); the expected exit status is computed by an awk model of the layout rule. REGEN_CHECK=1
# verifies the committed files (and that no file of the generator is missing).
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
DEST=$HERE/../cases/payload_layout
if [ -n "${REGEN_CHECK:-}" ]; then
    TMP=$(mktemp -d "${TMPDIR:-/tmp}/payload_layout.XXXXXX") || exit 99
    trap 'rm -rf "$TMP"' EXIT
    awk -f "$HERE/payload_layout.awk" -v OUT="$TMP" -v SPECS="$HERE/payload_layout.specs" -v GRID=1 /dev/null || exit 1
    bad=0
    for f in "$TMP"/*; do cmp -s "$f" "$DEST/$(basename "$f")" || { echo "FAIL payload_layout/$(basename "$f"): differs from the generator"; bad=1; }; done
    exit $bad
fi
awk -f "$HERE/payload_layout.awk" -v OUT="$DEST" -v SPECS="$HERE/payload_layout.specs" -v GRID=1 /dev/null
