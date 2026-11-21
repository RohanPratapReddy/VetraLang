#!/bin/sh
# gen_pdf_inventory.sh : scan the owner documents, append ledger rows for the items the extracted ledger lacks, write docs/std/ledger/pdf_inventory.tsv.
# Usage: sh gen_pdf_inventory.sh [-o LEDGERDIR]       (LEDGERDIR default: <repo>/docs/std/ledger; the raw texts RAWDIR/<pdf>.txt must exist: pdftotext -layout output)
# Steps: (1) known names of c.tsv and cpp.tsv; (2) pdf_scan.awk over each text; (3) pdf_named_items.table; (4) extra rows = pdf_*.table rows (extract_pdf_tables.sh) +
#        header rows of c_headers.list + rows of the items that no row names (pdf_resolve.awk) -> RAWDIR/extra_c.tsv; (5) std_ledger.sh c merges them (append-only);
#        (6) inventory rows (pdf, page, name, kind, ledger_id, ...) are appended to pdf_inventory.tsv (existing rows are kept, rows of other documents too).
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../../../../.." && pwd)
OUT=$REPO/docs/std/ledger
while getopts o: o; do case $o in o) OUT=$OPTARG ;; *) echo "usage: gen_pdf_inventory.sh [-o LEDGERDIR]" >&2; exit 2 ;; esac; done
RAW=$OUT/raw
export LC_ALL=C
TMP=$(mktemp -d "${TMPDIR:-/tmp}/pdfinv.XXXXXX") || exit 99
trap 'rm -rf "$TMP"' EXIT
PDFS="libc_on_diff_os_kernels all_clibs standard_io_assembly"
for p in $PDFS; do [ -f "$RAW/$p.txt" ] || { echo "gen_pdf_inventory: missing $RAW/$p.txt" >&2; exit 2; }; done
LEDS="$OUT/c.tsv"; [ -f "$OUT/cpp.tsv" ] && LEDS="$OUT/c.tsv $OUT/cpp.tsv"
awk -F'\t' 'FNR > 1 { print $4 }' $LEDS | sort -u > "$TMP/known"
: > "$TMP/items0"
for p in $PDFS; do
    awk -v known="$TMP/known" -v stop="$HERE/pdf_stoplist.table" -f "$HERE/pdf_scan.awk" "$RAW/$p.txt" |
        awk -F'\t' -v pdf="$p" '{ print pdf "\t" $1 "\t" $2 "\t" $3 }' >> "$TMP/items0"
done
awk -F'|' '/^#/ || NF < 6 { next } { print $1 "\t" $2 "\t" $4 "\t" $5 }' "$HERE/pdf_named_items.table" >> "$TMP/items0"
sort -t "$(printf '\t')" -k1,1 -k3,3 -k4,4 -k2,2n "$TMP/items0" | awk -F'\t' '!s[$1 SUBSEP $3 SUBSEP $4]++' > "$TMP/items"
sh "$HERE/extract_pdf_tables.sh" "$RAW" > "$TMP/static"
cut -f2 "$TMP/static" | sort -u > "$TMP/skipnames"
awk -F'\t' -v mode=extras -v ledgers="$LEDS" -v skip="$TMP/skipnames" -f "$HERE/pdf_resolve.awk" "$TMP/items" > "$TMP/dynamic"
cut -f1 "$HERE/c_headers.list" | awk '{ print "c-headers\t<" $1 ">\theader\t<" $1 ">\t\tsource=pdf:c_headers_list" }' > "$TMP/hdrs"
cat "$TMP/static" "$TMP/dynamic" "$TMP/hdrs" | sort -u > "$RAW/extra_c.tsv"
sh "$HERE/std_ledger.sh" -o "$OUT" -R "$RAW" c || exit 1
awk -F'\t' -v mode=inventory -v ledgers="$LEDS" -f "$HERE/pdf_resolve.awk" "$TMP/items" | sort -t "$(printf '\t')" -k1,1 -k3,3 -k4,4 > "$TMP/inv"
INV=$OUT/pdf_inventory.tsv
[ -f "$INV" ] || printf 'pdf\tpage\tname\tkind\tledger_id\tvetra_module\tvetra_name\tstatus\tnotes\n' > "$INV"
awk -F'\t' 'NR == FNR { if (FNR > 1) have[$1 SUBSEP $3 SUBSEP $4] = 1; next } !(($1 SUBSEP $3 SUBSEP $4) in have)' "$INV" "$TMP/inv" >> "$INV"
echo "gen_pdf_inventory: $(awk -F'\t' 'NR > 1' "$INV" | wc -l) inventory rows, $(awk -F'\t' '$9 == "UNRESOLVED"' "$INV" | wc -l) unresolved"
