#!/bin/sh
# cover.sh : the traceability coverage gate between the documents, the module files and their tests (POSIX sh + awk).
#
# Usage: sh cover.sh [-d DOCS] [-m MAPDIR] [-r VETRA] [-M MANIFEST] [-w WAVE] [-c WAVE] [-e] [-q]
#   -d  documents root                                  (default: ../docs next to the vetra directory)
#   -m  folder of the trace maps *.map and expected_paths.table (default: <vetra>/tests/stdlib/trace)
#   -r  the vetra directory the module paths are relative to (default: the one that holds this tools directory)
#   -M  doc example manifest                            (default: <vetra>/tests/stdlib/doc_examples.manifest)
#   -w  scope: only the documents owned by this wave or an earlier one (W0..W8); default all documents
#   -c  current wave for the partial-row rule            (default: the scope wave, or none)
#   -e  expected-failing mode: exit 0 when the gate fails (the code is not built yet), exit 1 when it unexpectedly passes
#   -q  print only the summary and the violation counts, not every violation
# Trace map line (eight fields, "|"): doc stem | section id glob | kind (auto, normative, example, table, errors, informative,
#   gated-by-heading, informative:<justification>) | module path (file, folder/ or glob; "-" is not accepted) | symbols | test suite folder
#   under tests/ | status (done, partial, informative, gated:G.., external:<owner>) | lane A..E. First matching rule wins.
# Checks: (1) section list of every document, (2) UNMAPPED, (3) NOMODULE, (4) NOTEST, (5) ORPHAN, (6) ORPHANMODULE, (7) example check
# (EXAMPLES lines), (8) MISSINGSYM, (9) MISSINGCODE, (10) STALEPARTIAL and GATEOPEN, (11) summary per wave and per document whose total
# must equal the heading count (SUMMARY). BADRULE and BADINFO report malformed rules. Informative rows need no module or test.
# Exit 0: no violation; 1: violations (or the unexpected pass with -e); 2: usage error.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../.." && pwd)
AWK=${AWK:-awk}
export LC_ALL=C
DOCS=; MAPD=; MAN=; SCOPE=0; CUR=; EXPECT=0; QUIET=0
while getopts d:m:r:M:w:c:eq o; do
    case $o in
    d) DOCS=$OPTARG ;; m) MAPD=$OPTARG ;; r) VETRA=$OPTARG ;; M) MAN=$OPTARG ;;
    w) SCOPE=$(echo "$OPTARG" | sed 's/^W//') ;; c) CUR=$(echo "$OPTARG" | sed 's/^W//') ;;
    e) EXPECT=1 ;; q) QUIET=1 ;; *) echo "usage: cover.sh [-d DOCS] [-m MAPDIR] [-r VETRA] [-M MANIFEST] [-w WAVE] [-c WAVE] [-e] [-q]" >&2; exit 2 ;;
    esac
done
[ -n "$DOCS" ] || DOCS=$VETRA/../docs
[ -n "$MAPD" ] || MAPD=$VETRA/tests/stdlib/trace
[ -n "$MAN" ] || MAN=$VETRA/tests/stdlib/doc_examples.manifest
[ -n "$CUR" ] || CUR=$SCOPE
case $SCOPE$CUR in *[!0-9]*) echo "cover.sh: bad wave" >&2; exit 2 ;; esac
[ -d "$DOCS" ] || { echo "cover.sh: no such documents directory: $DOCS" >&2; exit 2; }
[ -d "$VETRA" ] || { echo "cover.sh: no such vetra directory: $VETRA" >&2; exit 2; }
WAVES=${COVER_WAVES:-$HERE/doc_waves.table}
RUNGS=${COVER_RUNGS:-$HERE/rungs.table}
TMP=$(mktemp -d "${TMPDIR:-/tmp}/cover.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
trap 'exit 130' INT TERM

DIRS=${DOC_DIRS:-cli conventions engines others std}
( cd "$DOCS" && for d in $DIRS; do [ -d "$d" ] && find "$d" -name '*.md' -type f; done | sort ) > "$TMP/docfiles"
[ -s "$TMP/docfiles" ] || { echo "cover.sh: no documents under $DOCS" >&2; exit 2; }
# (1) sections and the exports/error oracle
# shellcheck disable=SC2046
( cd "$DOCS" && $AWK -f "$HERE/doc_common.awk" -f "$HERE/doc_sections.awk" $(cat "$TMP/docfiles") ) > "$TMP/sections"
# shellcheck disable=SC2046
( cd "$DOCS" && $AWK -f "$HERE/doc_common.awk" -f "$HERE/doc_exports.awk" $(cat "$TMP/docfiles") ) | sort > "$TMP/exports"
# rules: "<map file>:<line>|<eight fields>"
: > "$TMP/rules"
for m in $(ls "$MAPD"/*.map 2>/dev/null | sort); do
    b=$(basename "$m")
    $AWK -v b="$b" '/^#/ || /^[ \t]*$/ { next } { print b ":" FNR "|" $0 }' "$m" >> "$TMP/rules"
done
if [ -f "$MAPD/expected_paths.table" ]; then cp "$MAPD/expected_paths.table" "$TMP/planned"; else : > "$TMP/planned"; fi
( cd "$VETRA" && find . -path ./.git -prune -o -type f -print | sed 's|^\./||' | sort ) > "$TMP/files"
# declared symbols and codes of module files and tests
( cd "$VETRA" && grep -E '^(std/[^/]+/src/|cli/src/|engines/[^/]+/(src|rules)/)' "$TMP/files" | grep '\.vtra$' ) > "$TMP/modfiles"
: > "$TMP/decls"
while read -r f; do
    $AWK -v f="$f" '{ s = $0
        while (match(s, /\$(fn|struct|enum|cls|class|trait|stmac|obj|alias|const|type|union|concept):[ \t]*"?[A-Za-z_][A-Za-z0-9_]*/)) {
            w = substr(s, RSTART, RLENGTH); sub(/^[^:]*:[ \t]*"?/, "", w); print f "|" w; s = substr(s, RSTART + RLENGTH) } }' "$VETRA/$f" >> "$TMP/decls"
done < "$TMP/modfiles"
( cd "$VETRA" && { cat "$TMP/modfiles"; grep -E '^tests/(stdlib|conventions|engines|cli)/' "$TMP/files"; } | sort -u | xargs -r grep -IoHE 'E[0-9]{4,5}|ERR_[A-Z0-9_]+' 2>/dev/null | sed 's/:/|/' | sort -u ) > "$TMP/codes"
$AWK -f "$HERE/cover.awk" -v sections="$TMP/sections" -v rules="$TMP/rules" -v files="$TMP/files" -v rungs="$RUNGS" -v waves="$WAVES" \
    -v planned="$TMP/planned" -v exports="$TMP/exports" -v decls="$TMP/decls" -v codes="$TMP/codes" -v vout="$TMP/viol" \
    -v scope="$SCOPE" -v curwave="$CUR" /dev/null > "$TMP/summary"
sort "$TMP/viol" > "$TMP/viol.sorted"
nv=$(sed -n 's/^#violations //p' "$TMP/summary")
# (7) examples
ex=0
if [ -f "$MAN" ]; then
    sh "$HERE/doc_examples_check.sh" "$DOCS" "$MAN" "$TMP/blocks" > "$TMP/examples" 2>&1 || ex=1
else
    echo "NOMANIFEST $MAN" > "$TMP/examples"; ex=1
fi
exv=$(grep -vc '^doc_examples_check:' "$TMP/examples" || true)
[ "$exv" -gt 0 ] || ex=0
[ "$QUIET" -eq 1 ] || { cat "$TMP/viol.sorted"; grep -v '^doc_examples_check:' "$TMP/examples" | sed 's/^/EXAMPLES /'; }
grep -v '^#violations' "$TMP/summary"
total=$((nv + exv))
echo "cover: $total violations ($nv trace, $exv examples)"
if [ "$EXPECT" -eq 1 ]; then
    if [ "$total" -gt 0 ]; then echo "cover: failure expected and confirmed"; exit 0; fi
    echo "cover: failure expected but the gate passed; drop -e"; exit 1
fi
[ "$total" -eq 0 ]
