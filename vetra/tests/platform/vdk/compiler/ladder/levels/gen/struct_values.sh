#!/bin/sh
# gen/struct_values.sh : writes the generated cases of the category struct_values (the value-struct programs NAME.vtra and their level-0 twins
# NAME.twin.vtra) from gen/struct_values.specs by gen/struct_values.awk. The expected output and exit status are produced from the twins by
# gen/twin_outputs.sh struct_values (the primitive compiler runs the twin). The rejected programs of the category (NAME.vtra with NAME.rej) are
# hand written files and are not touched. REGEN_CHECK=1 writes into a scratch directory and fails when a committed file differs.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
DEST=$HERE/../cases/struct_values
if [ -n "${REGEN_CHECK:-}" ]; then
    TMP=$(mktemp -d "${TMPDIR:-/tmp}/struct_values.XXXXXX") || exit 99
    trap 'rm -rf "$TMP"' EXIT
    awk -f "$HERE/struct_values.awk" -v OUT="$TMP" -v SPECS="$HERE/struct_values.specs" /dev/null || exit 1
    bad=0
    for f in "$TMP"/*; do
        cmp -s "$f" "$DEST/$(basename "$f")" || { echo "FAIL struct_values/$(basename "$f"): differs from the generator"; bad=1; }
    done
    exit $bad
fi
awk -f "$HERE/struct_values.awk" -v OUT="$DEST" -v SPECS="$HERE/struct_values.specs" /dev/null
