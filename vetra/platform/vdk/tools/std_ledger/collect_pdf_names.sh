#!/bin/sh
# collect_pdf_names.sh : every name of the owner documents as rows "pdf<TAB>page<TAB>name<TAB>ecosystem<TAB>kind" (POSIX sh + awk).
# Sources under docs/std/ledger/raw: stdlib_pdf_transcription.txt (page by page transcription of the image only stdlib document, pdf id stdlib),
# smoothening_pdf_transcription.txt (image only), pdf_text/<id>.txt (extracted text of the text documents: scan_pdf_text.sh) and <id>_pdf_curated.tsv
# (curated names "name<TAB>kind<TAB>ecosystem"; the page is the first page of the text that contains the name, hyphens also tried as spaces).
HERE=$(cd "$(dirname "$0")" && pwd)
RAW=$(cd "$HERE/../../../../.." && pwd)/docs/std/ledger/raw
export LC_ALL=C
awk -F'\t' '{ print "stdlib\t" $1 "\t" $2 "\t" $3 "\t" $4 }' "$RAW/stdlib_pdf_transcription.txt"
[ -f "$RAW/smoothening_pdf_transcription.txt" ] && awk -F'\t' '{ print "smoothening\t" $1 "\t" $2 "\t" $3 "\t" $4 }' "$RAW/smoothening_pdf_transcription.txt"
for T in "$RAW"/pdf_text/*.txt; do
    id=$(basename "$T" .txt)
    sh "$HERE/scan_pdf_text.sh" "$T" | awk -F'\t' -v id="$id" '{ print id "\t" $1 "\t" $2 "\t" $3 "\t" $4 }'
    C=$RAW/${id}_pdf_curated.tsv
    [ -f "$C" ] && awk -F'\t' -v id="$id" -v T="$T" '
        BEGIN { RS_save = RS; RS = "\f"; n = 0; while ((getline pg < T) > 0) { n++; gsub(/[ \t\n]+/, " ", pg); page[n] = tolower(pg) } close(T); RS = RS_save; np = n }
        { name = $1; low = tolower(name); alt = low; gsub(/-/, " ", alt); alt2 = low; gsub(/_/, " ", alt2); alt3 = low; gsub(/-/, "- ", alt3); p = 0
          for (i = 1; i <= np && !p; i++) if (index(page[i], low) || index(page[i], alt) || index(page[i], alt2) || index(page[i], alt3)) p = i
          if (!p) { printf "collect_pdf_names: name not found in the text of %s: %s\n", id, name > "/dev/stderr"; p = 1 }
          print id "\t" p "\t" name "\t" $3 "\t" $2 }' "$C"
done | sort -u -t '	' -k1,1 -k3,3 -k4,4 -k5,5 -k2,2n
