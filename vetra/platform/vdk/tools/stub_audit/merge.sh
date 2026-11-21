#!/bin/sh
# merge.sh OUTDIR RESULT : merge every finding file of OUTDIR (m*.tsv) into RESULT (sorted, ids assigned)
O=${1:-out}; R=${2:-result.tsv}
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
awk -f "$HERE/merge.awk" -v gaps="${LISTS:-$HERE}/gaps_dirs.lst" -v docs="${LISTS:-$HERE}/doc_files.lst" "$O"/m*.tsv | sort -t "$(printf '\t')" -k1,1 -k2,2n -k4,4 -k3,3 |
  awk -F'\t' -v OFS='\t' 'BEGIN{print "id","path","line_or_symbol","kind","what_it_should_do","severity","owner_area","linked_ledger_or_doc_ref","suggested_package","state","found_by"} {printf "SP%05d\t%s\n", NR, $0}' > "$R"
