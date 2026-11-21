#!/bin/sh
# status_fill.sh : compute the status of every ledger row from evidence and write it into the ledger files (POSIX sh + awk).
# Usage: sh status_fill.sh [-s STD] [-g GAPS_DIR] [-t TESTS] [-d DOCS] [-n] [LEDGER_FILE...]
#   default files: every docs/std/ledger/*.tsv except pdf_inventory.tsv; -n = write nothing, print the status counts of the files
#   -s -g -t -d select the std tree, the folder of its GAPS.md documents (default docs/.vetra/std), the stdlib tests and the std docs (defaults: the repository ones; the tests use small fixtures)
# Writes vetra_module, vetra_name, status, test, notes (segments vstat=, vwhy=, vhint=) in place; rows and ids keep their order; two runs give identical files.
# Afterwards (unless -R) status_report.sh writes docs/std/ledger/coverage.md and reports/status_counts.tsv.
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../../.." && pwd)
export LC_ALL=C
STD=$ROOT/vetra/std; GAPSD=; TESTS=$ROOT/vetra/tests/stdlib; DOCS=$ROOT/docs/std; DRY=0; REPORT=1
while getopts s:g:t:d:nR o; do
    case $o in s) STD=$OPTARG ;; g) GAPSD=$OPTARG ;; t) TESTS=$OPTARG ;; d) DOCS=$OPTARG ;; n) DRY=1 ;; R) REPORT=0 ;; *) echo "usage: status_fill.sh [-s STD] [-g GAPS_DIR] [-t TESTS] [-d DOCS] [-n] [-R] [LEDGER_FILE...]" >&2; exit 2 ;; esac
done
shift $((OPTIND - 1))
LED=$ROOT/docs/std/ledger
if [ $# -eq 0 ]; then set -- $(ls "$LED"/*.tsv | grep -v '/pdf_inventory.tsv$' | sort); fi
TMP=$(mktemp -d "${TMPDIR:-/tmp}/stfill.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
trap 'exit 130' INT TERM
( cd "$STD" && find . -name vpi.vtra | sed 's|^\./||; s|/vpi.vtra$||' | sort ) > "$TMP/vpidirs"
( cd "$STD" && find . -name '*.vtra' | sed 's|^\./||' | sort ) > "$TMP/files"
( cd "$STD" && awk -v STD=. -v VPIDIRS="$TMP/vpidirs" -f "$HERE/status_defs.awk" "$TMP/vpidirs" $(cat "$TMP/files") /dev/null ) > "$TMP/defs"
[ -n "$GAPSD" ] || GAPSD=$ROOT/docs/.vetra/std
( cd "$GAPSD" && find . -name GAPS.md | sed 's|^\./||' | sort ) > "$TMP/gfiles"
( cd "$GAPSD" && awk -v STD=. -f "$HERE/status_gaps.awk" $(cat "$TMP/gfiles") /dev/null ) > "$TMP/gaps"
( cd "$DOCS" && find . -name '*.md' -not -path './ledger/*' -not -path './.vetra/*' | sed 's|^\./||' | sort ) > "$TMP/mdfiles"
( cd "$DOCS" && awk -v DOCS=. -f "$HERE/status_docmap.awk" $(cat "$TMP/mdfiles") /dev/null ) > "$TMP/docmap"
awk -F'\t' '$1 == "D" { print $3 }' "$TMP/defs" | sort -u > "$TMP/names"
( cd "$TESTS" && find . \( -name '*.vtra' -o -name '*.table' \) | sed 's|^\./||' | sort ) > "$TMP/tfiles"
( cd "$TESTS" && awk -v NAMES="$TMP/names" -v TESTS=. -f "$HERE/status_tests.awk" "$TMP/names" $(cat "$TMP/tfiles") /dev/null ) > "$TMP/tests"
for f in "$@"; do
    [ -f "$f" ] || { echo "status_fill.sh: no such file: $f" >&2; exit 2; }
    awk -v DEFS="$TMP/defs" -v GAPS="$TMP/gaps" -v TESTS="$TMP/tests" -v DOCMAP="$TMP/docmap" -v OOS="$HERE/out_of_scope.table" -f "$HERE/status_fill.awk" "$f" "$f" > "$TMP/out" || exit 1
    if [ "$DRY" = 1 ]; then
        echo "$f"; awk -F'\t' 'NR > 1 { c[$11]++ } END { for (s in c) print "  " s " " c[s] }' "$TMP/out" | sort
    else
        cp "$TMP/out" "$f"
    fi
done
if [ "$DRY" = 0 ] && [ "$REPORT" = 1 ]; then sh "$HERE/status_report.sh" "$@"; fi
