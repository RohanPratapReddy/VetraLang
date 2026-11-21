#!/bin/sh
# doc_census.sh DOCSTEM EXPECT [--write] : the class census of the vetra blocks of one document (tests/tools/doc_examples.sh), compared with EXPECT (a drift of the document or of
# the classifier shows as a difference). Output lines "<doc stem> <class> <count>", sorted.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
export LC_ALL=C
STEM=$1; EXPECT=$2
T=$(mktemp -d "${TMPDIR:-/tmp}/doccensus.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
sh "$VETRA/tests/tools/doc_examples.sh" index "$VETRA/../docs" "$T/blocks" 2> /dev/null \
    | awk -F'|' -v stem="$STEM" '{ n = split($2, p, "/"); s = p[n]; sub(/\.md$/, "", s); if (s == stem) c[s " " $8]++ } END { for (k in c) print k, c[k] }' | sort > "$T/census"
if [ "${3:-}" = "--write" ]; then cp "$T/census" "$EXPECT"; exit 0; fi
cmp -s "$T/census" "$EXPECT" && echo "doc census: ok" || { echo "doc census differs:"; diff "$T/census" "$EXPECT"; exit 1; }
