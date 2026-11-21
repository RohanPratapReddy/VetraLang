#!/bin/sh
# doc_census.sh SUITE_DIR DOC_STEM [--write] : the class census of the vetra blocks of the document of a crypto module, taken with
# tests/tools/doc_examples.sh and compared with SUITE_DIR/doc_census.counts (a drift of the document or of the classifier shows as a difference).
# Output lines: "<doc stem> <class> <count>".
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
export LC_ALL=C
SUITE=$1; STEM=$2
T=$(mktemp -d "${TMPDIR:-/tmp}/doccensus.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
sh "$VETRA/tests/tools/doc_examples.sh" index "$VETRA/../docs" "$T/blocks" 2> /dev/null \
    | awk -F'|' -v stem="$STEM" '{ n = split($2, p, "/"); s = p[n]; sub(/\.md$/, "", s); if (s == stem) c[s " " $8]++ } END { for (k in c) print k, c[k] }' | sort > "$T/census"
if [ "${3:-}" = "--write" ]; then cp "$T/census" "$SUITE/doc_census.counts"; exit 0; fi
cmp -s "$T/census" "$SUITE/doc_census.counts" && echo "doc census: ok" || { echo "doc census differs:"; diff "$T/census" "$SUITE/doc_census.counts"; exit 1; }
