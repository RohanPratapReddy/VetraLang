#!/bin/sh
# gen/struct_layout.sh : writes the cases of the category struct_layout (NAME.vtra and NAME.rc) from gen/struct_layout.specs by gen/struct_layout.awk;
# the expected exit status is computed by an awk model of the natural layout. REGEN_CHECK=1 verifies the committed files.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
DEST=$HERE/../cases/struct_layout
if [ -n "${REGEN_CHECK:-}" ]; then
    TMP=$(mktemp -d "${TMPDIR:-/tmp}/struct_layout.XXXXXX") || exit 99
    trap 'rm -rf "$TMP"' EXIT
    awk -f "$HERE/struct_layout.awk" -v OUT="$TMP" -v SPECS="$HERE/struct_layout.specs" /dev/null || exit 1
    bad=0
    for f in "$TMP"/*; do cmp -s "$f" "$DEST/$(basename "$f")" || { echo "FAIL struct_layout/$(basename "$f"): differs from the generator"; bad=1; }; done
    exit $bad
fi
awk -f "$HERE/struct_layout.awk" -v OUT="$DEST" -v SPECS="$HERE/struct_layout.specs" /dev/null
