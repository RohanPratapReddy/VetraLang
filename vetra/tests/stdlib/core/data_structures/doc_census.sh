#!/bin/sh
# doc_census.sh [--write] : the class census of the vetra blocks of sections 46 to 70 (collections) and 71 to 85 (fixed capacity containers) of the merged document, taken with tests/tools/doc_examples.sh and
# compared with doc_census.counts (a drift of a document or of the classifier shows as a difference). Output: "<section group> <class> <count>" lines.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../" && pwd)
export LC_ALL=C
T=$(mktemp -d "${TMPDIR:-/tmp}/doccensus.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
sh "$VETRA/tests/tools/doc_examples.sh" index "$VETRA/../docs" "$T/blocks" 2> /dev/null \
    | awk -F'|' '$1 ~ /^std-data-structures-library#/ { s = $1; sub(/^[^#]*#/, "", s); sub(/[.:].*/, "", s); s += 0; l = ""; if (s >= 46 && s <= 70) l = "collections-sections"; else if (s >= 71 && s <= 85) l = "fixed-capacity-sections"; if (l != "") c[l " " $8]++ } END { for (k in c) print k, c[k] }' | sort > "$T/census"
if [ "${1:-}" = "--write" ]; then cp "$T/census" "$HERE/doc_census.counts"; exit 0; fi
cmp -s "$T/census" "$HERE/doc_census.counts" && echo "doc census: ok" || { echo "doc census differs:"; diff "$T/census" "$HERE/doc_census.counts"; exit 1; }
