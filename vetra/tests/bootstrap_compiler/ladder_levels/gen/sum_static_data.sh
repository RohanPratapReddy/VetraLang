#!/bin/sh
# gen/sum_static_data.sh : writes the cases of the category sum_static_data (NAME.vtra and NAME.rc) from gen/sum_static_data.specs by gen/sum_static_data.awk;
# the expected exit status is computed by an awk model of the layout and of the leaf records of a static initialiser. REGEN_CHECK=1 verifies the committed files.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
DEST=$HERE/../cases/sum_static_data
if [ -n "${REGEN_CHECK:-}" ]; then
    TMP=$(mktemp -d "${TMPDIR:-/tmp}/sum_static_data.XXXXXX") || exit 99
    trap 'rm -rf "$TMP"' EXIT
    awk -f "$HERE/sum_static_data.awk" -v OUT="$TMP" -v SPECS="$HERE/sum_static_data.specs" /dev/null || exit 1
    bad=0
    for f in "$TMP"/*; do cmp -s "$f" "$DEST/$(basename "$f")" || { echo "FAIL sum_static_data/$(basename "$f"): differs from the generator"; bad=1; }; done
    exit $bad
fi
awk -f "$HERE/sum_static_data.awk" -v OUT="$DEST" -v SPECS="$HERE/sum_static_data.specs" /dev/null
