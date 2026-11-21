#!/bin/sh
# doc_census.sh : the class census of the vetra blocks of the four text module documents (hash, encoding, strings and format, utilities), taken with
# tests/tools/doc_examples.sh, compared with doc_census.expect (a drift of a document or of the classifier shows as a difference).
# Usage: sh doc_census.sh [--write]      Output: "<doc stem> <class> <count>" lines, sorted.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
export LC_ALL=C
T=$(mktemp -d "${TMPDIR:-/tmp}/doccensus.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
sh "$VETRA/tests/tools/doc_examples.sh" index "$VETRA/../docs" "$T/blocks" 2> /dev/null \
    | awk -F'|' '$2 ~ /std-(hash|encoding|strings-and-format|utilities)-library\.md$/ { n = split($2, p, "/"); s = p[n]; sub(/\.md$/, "", s); c[s " " $8]++ } END { for (k in c) print k, c[k] }' | sort > "$T/census"
if [ "${1:-}" = "--write" ]; then cp "$T/census" "$HERE/doc_census.expect"; exit 0; fi
cmp -s "$T/census" "$HERE/doc_census.expect" && echo "doc census: ok" || { echo "doc census differs:"; diff "$T/census" "$HERE/doc_census.expect"; exit 1; }
