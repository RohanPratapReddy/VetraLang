#!/bin/sh
# gen/missing_lists.sh : writes the match.missing cases of the category match_exhaustiveness (the files generated_missing_*: NAME.vtra and NAME.rej) with
# gen/missing_lists.awk; the expected message is computed from the declaration by awk, never by a compiler. REGEN_CHECK=1 verifies the committed files.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
DEST=$HERE/../cases/match_exhaustiveness
if [ -n "${REGEN_CHECK:-}" ]; then
    TMP=$(mktemp -d "${TMPDIR:-/tmp}/missing_lists.XXXXXX") || exit 99
    trap 'rm -rf "$TMP"' EXIT
    awk -f "$HERE/missing_lists.awk" -v OUT="$TMP" /dev/null || exit 1
    bad=0
    for f in "$TMP"/*; do cmp -s "$f" "$DEST/$(basename "$f")" || { echo "FAIL match_exhaustiveness/$(basename "$f"): differs from the generator"; bad=1; }; done
    exit $bad
fi
awk -f "$HERE/missing_lists.awk" -v OUT="$DEST" /dev/null
