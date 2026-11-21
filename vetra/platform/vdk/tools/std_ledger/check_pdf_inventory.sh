#!/bin/sh
# check_pdf_inventory.sh : coverage check of docs/std/ledger/pdf_inventory.tsv (POSIX sh + awk).
# Usage: sh check_pdf_inventory.sh [-d LEDGERDIR]
# Fails (exit 1) when (1) an inventory row has an empty ledger_id or a ledger_id that no row of a ledger file of LEDGERDIR carries, (2) an independent regex scan of the
# raw text LEDGERDIR/raw/<pdf>.txt of an inventory document (check_pdf_inventory.awk) finds a name that the inventory does not list for that document.
# Prints, per document, the counts "items found by the scan / covered by the inventory" and the totals; exit 0 at 100 percent, 2 on usage errors.
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../../../../.." && pwd)
OUT=$REPO/docs/std/ledger
while getopts d: o; do case $o in d) OUT=$OPTARG ;; *) echo "usage: check_pdf_inventory.sh [-d LEDGERDIR]" >&2; exit 2 ;; esac; done
INV=$OUT/pdf_inventory.tsv
[ -f "$INV" ] || { echo "check_pdf_inventory: missing $INV" >&2; exit 2; }
export LC_ALL=C
TMP=$(mktemp -d "${TMPDIR:-/tmp}/pdfchk.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
for f in "$OUT"/*.tsv; do case $f in */pdf_inventory.tsv) continue ;; esac; awk -F'\t' 'FNR > 1 { print $1 }' "$f"; done | sort -u > "$TMP/ids"
awk -F'\t' 'NR == FNR { id[$1] = 1; next } FNR == 1 { next } { if ($5 == "") print "no ledger_id\t" $1 "\t" $3; else if (!($5 in id)) print "unknown ledger_id\t" $1 "\t" $3 "\t" $5 }' "$TMP/ids" "$INV" > "$TMP/bad"
rows=$(awk 'END { print NR - 1 }' "$INV")
bad=$(wc -l < "$TMP/bad")
tf=0; tc=0; miss=0
for p in $(awk -F'\t' 'NR > 1 { print $1 }' "$INV" | sort -u); do
    [ -f "$OUT/raw/$p.txt" ] || continue
    awk -v pdf="$p" -v inv="$INV" -v stop="$HERE/pdf_stoplist.table" -f "$HERE/check_pdf_inventory.awk" "$OUT/raw/$p.txt" > "$TMP/scan.$p"
    f=$(awk -F'\t' '$1 == "found" { print $2 }' "$TMP/scan.$p")
    m=$(awk -F'\t' '$1 == "missing"' "$TMP/scan.$p" | sort -u | wc -l)
    echo "$p: $f items found, $((f - m)) covered, $m missing"
    awk -F'\t' '$1 == "missing" { print $2 }' "$TMP/scan.$p" | sort -u | sed "s/^/  missing in $p: /" | head -20
    tf=$((tf + f)); miss=$((miss + m))
done
# documents of the language library ledgers (collect_pdf_names.sh): the names found by scan_pdf_text.sh on raw/pdf_text/<id>.txt, the transcription files of the image only documents and the curated names
# must all be in the inventory of that document
if [ -d "$OUT/raw/pdf_text" ] && [ -f "$OUT/raw/stdlib_pdf_transcription.txt" ]; then
    for T in "$OUT"/raw/pdf_text/*.txt; do
        p=$(basename "$T" .txt)
        sh "$HERE/scan_pdf_text.sh" "$T" | awk -F'\t' '{ print $2 "\t" $3 "\t" $4 }' | sort -u > "$TMP/s.$p"
        awk -F'\t' -v pdf="$p" '$1 == pdf { lg = ""; if (match($9, /lang=[a-z]+/)) lg = substr($9, RSTART + 5, RLENGTH - 5); print $3 "\t" lg "\t" $4 }' "$INV" | sort -u > "$TMP/i.$p"
        f=$(wc -l < "$TMP/s.$p")
        m=$(awk -F'\t' 'NR == FNR { have[$1 SUBSEP $2 SUBSEP $3] = 1; next } !(($1 SUBSEP $2 SUBSEP $3) in have) { print $1 }' "$TMP/i.$p" "$TMP/s.$p" | sort -u | wc -l)
        echo "$p: $f items found, $((f - m)) covered, $m missing"
        awk -F'\t' 'NR == FNR { have[$1 SUBSEP $2 SUBSEP $3] = 1; next } !(($1 SUBSEP $2 SUBSEP $3) in have) { print $1 }' "$TMP/i.$p" "$TMP/s.$p" | sort -u | sed "s/^/  missing in $p: /" | head -20
        tf=$((tf + f)); miss=$((miss + m))
    done
    for TR in stdlib:stdlib_pdf_transcription.txt smoothening:smoothening_pdf_transcription.txt; do
        p=${TR%%:*}; T=$OUT/raw/${TR#*:}
        [ -f "$T" ] || continue
        awk -F'\t' '{ print $2 "\t" $3 "\t" $4 }' "$T" | sort -u > "$TMP/s.$p"
        awk -F'\t' -v pdf="$p" '$1 == pdf { lg = ""; if (match($9, /lang=[a-z]+/)) lg = substr($9, RSTART + 5, RLENGTH - 5); print $3 "\t" lg "\t" $4 }' "$INV" | sort -u > "$TMP/i.$p"
        f=$(wc -l < "$TMP/s.$p")
        m=$(awk -F'\t' 'NR == FNR { have[$1 SUBSEP $2 SUBSEP $3] = 1; next } !(($1 SUBSEP $2 SUBSEP $3) in have) { print $1 }' "$TMP/i.$p" "$TMP/s.$p" | sort -u | wc -l)
        echo "$p: $f items found (transcription), $((f - m)) covered, $m missing"
        awk -F'\t' 'NR == FNR { have[$1 SUBSEP $2 SUBSEP $3] = 1; next } !(($1 SUBSEP $2 SUBSEP $3) in have) { print $1 }' "$TMP/i.$p" "$TMP/s.$p" | sort -u | sed "s/^/  missing in $p: /" | head -20
        tf=$((tf + f)); miss=$((miss + m))
    done
fi
echo "check_pdf_inventory: $rows inventory rows, $bad without a valid ledger id, $tf items found, $((tf - miss)) covered, $miss missing"
[ "$bad" -gt 0 ] && head -20 "$TMP/bad"
[ "$bad" -eq 0 ] && [ "$miss" -eq 0 ]
