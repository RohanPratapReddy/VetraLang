#!/bin/sh
# mark_docs.sh DOCS_DIR PLAN : rewrite the info string of ```vetra fences. PLAN rows: doc path relative to DOCS_DIR|fence line|new info (fragment, eol, eol fragment, invalid)|reason.
# Only the fence line changes; a row whose line is not a plain ```vetra fence is skipped and reported. Idempotent.
DOCS=$1; PLAN=$2
cut -d'|' -f1 "$PLAN" | sort -u | while read -r doc; do
    awk -F'|' -v d="$doc" '$1 == d {print $2 "|" $3}' "$PLAN" > "${TMPDIR:-/tmp}/mark.rows.$$"
    awk -v rows="${TMPDIR:-/tmp}/mark.rows.$$" 'BEGIN { while ((getline r < rows) > 0) { split(r, a, "|"); info[a[1]] = a[2] } }
        { if (FNR in info && ($0 == "```vetra" || $0 == "```vtra")) { sub(/[ \t]*$/, ""); print $0 " " info[FNR] } else { if (FNR in info) print "skipped " FILENAME ":" FNR > "/dev/stderr"; print } }' "$DOCS/$doc" > "$DOCS/$doc.marked" && mv "$DOCS/$doc.marked" "$DOCS/$doc"
    rm -f "${TMPDIR:-/tmp}/mark.rows.$$"
done
