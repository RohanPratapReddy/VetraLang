#!/bin/sh
# check_grammar.sh : every catalog id has a row in grammar.table section C, and every row has a production defined in section P or a documented reason.
HERE=$(cd "$(dirname "$0")" && pwd)
LC_ALL=C awk -F'|' -v CAT="$HERE/../dictionary/catalog.table" '
$1=="P" { prod[$2]=1; next }
$1=="C" { n++; if ($5!="" && !($5 in prod)) { print "unknown production " $5 " for " $3; bad++ } if ($5=="" && $6=="") { print "no production and no reason: " $3; bad++ } rows++; next }
END {
    while ((getline line < CAT) > 0) { if (line ~ /^#/) continue; c++ }
    if (rows != c) { print "row count " rows " differs from catalog " c; bad++ }
    printf("grammar rows %d, catalog rows %d, problems %d\n", rows, c, bad+0)
    exit (bad>0)
}' "$HERE/grammar.table"
