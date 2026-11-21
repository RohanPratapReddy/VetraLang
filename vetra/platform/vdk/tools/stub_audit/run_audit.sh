#!/bin/sh
# run_audit.sh [-r VETRA] [-d DOCS] [-o OUTDIR] : the repeatable stub and placeholder audit (POSIX sh + awk + grep + find).
# Runs every scanner of this folder over the vetra tree and the docs tree and writes
#   OUTDIR/stubs-and-placeholders.tsv   one row per finding (columns: id path line_or_symbol kind what_it_should_do severity owner_area linked_ledger_or_doc_ref suggested_package state found_by)
#   OUTDIR/counts.txt                   rows per kind, per severity, per state, per area, per scanner
#   OUTDIR/raw/                         the finding files of each scanner
# Nothing is written into the repository unless OUTDIR points there. Read-only on vetra and docs. Scratch lives under OUTDIR/work (default TMPDIR or /root/.tmp).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd); DOCS=$VETRA/../docs; OUT=
while getopts r:d:o: o; do case $o in r) VETRA=$OPTARG ;; d) DOCS=$OPTARG ;; o) OUT=$OPTARG ;; *) echo "usage: run_audit.sh [-r VETRA] [-d DOCS] [-o OUTDIR]" >&2; exit 2 ;; esac; done
[ -d "$VETRA" ] && [ -d "$DOCS" ] || { echo "run_audit.sh: no such tree" >&2; exit 2; }
[ -n "$OUT" ] || OUT=${TMPDIR:-/root/.tmp}/stub_audit_out
export LC_ALL=C
W=$OUT/work; R=$OUT/raw; mkdir -p "$W" "$R" || exit 2
export TMPDIR=$W LISTS=$W
cd "$VETRA" || exit 2
SRC="std platform engines cli non_std engine_controls"
# lists
( cd "$DOCS/.vetra" && find . -name GAPS.md | sed 's|^\./||; s|/GAPS.md$||' | sort ) > "$W/gaps_dirs.lst"
( cd "$DOCS" && find std engines platform conventions cli non-std others -name '*.md' 2>/dev/null | sort ) > "$W/doc_files.lst"
find $SRC -name '*.vtra' ! -path '*/unit/*' | sort > "$W/vtra.lst"
find $SRC -name '*.vtra' | sort | xargs awk -f "$HERE/fn_scan.awk" 2>/dev/null > "$W/fn_all.tsv"
( find $SRC -name '*stub*.vtra'; find $SRC \( -name surface.vtra -o -name catalog_rows.vtra -o -path std/core/platform_info/probe.vtra \)
  grep -rlE '^\$module: stubs;' --include=vpi.vtra $SRC | sed 's|/vpi.vtra$||' | while read d; do ls "$d"/*.vtra 2>/dev/null | grep -i stub; done ) | sort -u > "$W/stubfiles.lst"
awk -f "$HERE/fn_stubnames.awk" "$W/fn_all.tsv" | sort -u > "$W/stubfn.lst"
awk -f "$HERE/fn_classify.awk" "$W/stubfiles.lst" "$W/stubfn.lst" "$W/fn_all.tsv" > "$R/m2_fn.tsv"
awk -F'\t' '{print "x\tx\t" $3}' "$R/m2_fn.tsv" | sort -u > "$W/stnames3.tsv"
awk -f "$HERE/fn_extra.awk" "$W/stnames3.tsv" "$W/fn_all.tsv" > "$R/m8_fnextra.tsv"
cat "$R/m2_fn.tsv" "$R/m8_fnextra.tsv" | awk -F'\t' '{print $1":"$2}' | sort -u > "$W/covered.lst"
awk -f "$HERE/fn_focus.awk" "$W/stubfiles.lst" "$W/covered.lst" "$W/fn_all.tsv" > "$R/m11_focus.tsv"
sh "$HERE/scan_text.sh" . "$R/m1_text.tsv"
sh "$HERE/scan_errors.sh" . "$R/m3_err.tsv"
( cd "$DOCS/.vetra" && sh "$HERE/scan_docs.sh" . "$R/m4_doc.tsv" )
sh "$HERE/scan_ledgers.sh" . "$DOCS" "$R/m5_ledger.tsv"
sh "$HERE/scan_tests.sh" . "$R/m6_tests.tsv"
sh "$HERE/scan_structure.sh" . "$R/m7_struct.tsv"
sh "$HERE/scan_extra.sh" . "$R/m9_extra.tsv"
sh "$HERE/scan_pass4.sh" . "$R/m12_pass4.tsv"
awk -F'\t' '{print $3}' "$W/fn_all.tsv" | sort -u > "$W/allfn.lst"
( cd "$DOCS/.vetra" && find . -name INTERFACES.md | sort | xargs awk -f "$HERE/doc_names.awk" -v fns="$W/allfn.lst" | sort ) > "$W/docnames.tsv"
awk -F'\t' -v OFS='\t' '{ f=$1; sub(/^\.\//,"",f); print "docs/.vetra/" f, $2, substr($5,1,60), "doc_claim", "medium", "doc_names_without_definition", $3 " of " $4 " function names listed in the document have no definition anywhere in vetra: " $5 "; implement or correct the listing" }' "$W/docnames.tsv" > "$R/m10_docnames.tsv"
xargs awk -f "$HERE/export_check.awk" < "$W/vtra.lst" | sort | grep -v '^platform/vdk/frontend' |
  awk -F'\t' -v OFS='\t' '{ print $1, $2, "export_without_definition", "missing_file", "high", "export_list_check", $3 " name(s) listed in $export are defined nowhere in vetra: " substr($4,1,200) "; define them or drop the export" }' > "$R/m13_export.tsv"
sh "$HERE/merge.sh" "$R" "$OUT/stubs-and-placeholders.tsv"
T=$OUT/stubs-and-placeholders.tsv
{ echo "rows $(($(wc -l < "$T") - 1))"
  echo "-- per kind"; awk -F'\t' 'NR>1{c[$4]++} END{for(k in c) print c[k], k}' "$T" | sort -rn
  echo "-- per severity"; awk -F'\t' 'NR>1{c[$6]++} END{for(k in c) print c[k], k}' "$T" | sort -rn
  echo "-- per state"; awk -F'\t' 'NR>1{c[$10]++} END{for(k in c) print c[k], k}' "$T" | sort -rn
  echo "-- per scanner"; awk -F'\t' 'NR>1{n=split($11,a,"+"); for(i=1;i<=n;i++) c[a[i]]++} END{for(k in c) print c[k], k}' "$T" | sort -rn
  echo "-- per area"; awk -F'\t' 'NR>1{c[$7]++} END{for(k in c) print c[k], k}' "$T" | sort -rn
} > "$OUT/counts.txt"
echo "run_audit: $(($(wc -l < "$T") - 1)) findings in $T"
