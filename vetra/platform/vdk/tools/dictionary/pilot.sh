#!/bin/sh
# pilot.sh [--targets "id id"] [--snippets DIR] [--out DIR] [--roundtrip] [--jobs N]
# Harvests every snippet for every target that can compile (targets.table) and renders
#   <out>/<target_id>.csv      quoted rows: catalog_id,target,variant,asm,hex,relocations,clobbers
#   <out>/coverage.table       target_id|snippets_total|snippets_covered|functions|rows|failed_variants|roundtrip_rows|roundtrip_mismatch
#   <out>/failures.table       failed variant list (catalog_id|target|variant|reason)
#   <out>/roundtrip_mismatch.table   (with --roundtrip) mismatching rows
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/common.sh"

csv_render() { awk -F'|' 'BEGIN{print "catalog_id,target,variant,asm,hex,relocations,clobbers"}
  !/^#/ && NF>=7 { o=""; for (i=1;i<=7;i++) { f=$i; gsub(/"/,"\"\"",f); o=o (i>1?",":"") "\"" f "\"" } print o }' "$1"; }

if [ "$1" = --one ]; then
  tgt=$2; W=$3; SN=$4; OUT=$5; RT=$6
  : > "$W/$tgt.rows"; : > "$W/$tgt.fail"
  for s in "$SN"/*.c "$SN"/*.cpp; do
    [ -f "$s" ] || continue
    sh "$HERE/harvest.sh" "$s" "$tgt" > "$W/$tgt.one" 2>/dev/null
    grep '^#fail' "$W/$tgt.one" >> "$W/$tgt.fail"; grep -v '^#' "$W/$tgt.one" >> "$W/$tgt.rows"
  done
  csv_render "$W/$tgt.rows" > "$OUT/$tgt.csv"
  rtr=0; rtm=0
  if [ "$RT" = 1 ]; then
    sh "$HERE/roundtrip.sh" "$W/$tgt.rows" > "$W/$tgt.rt"
    grep '^mismatch' "$W/$tgt.rt" > "$W/$tgt.mis"
    set -- $(sed -n 's/^# summary rows=\([0-9]*\) skipped=\([0-9]*\) ok=\([0-9]*\) mismatch=\([0-9]*\).*/\1 \2 \4/p' "$W/$tgt.rt")
    rtr=$(( $1 - $2 )); rtm=$3
  fi
  nsn=$(ls "$SN"/*.c "$SN"/*.cpp 2>/dev/null | wc -l)
  cov=$(cut -d'|' -f1 "$W/$tgt.rows" | sed 's/^pilot\.\([^.]*\)\..*/\1/' | sort -u | wc -l)
  fn=$(cut -d'|' -f1 "$W/$tgt.rows" | sort -u | wc -l)
  printf '%s|%s|%s|%s|%s|%s|%s|%s\n' "$tgt" "$nsn" "$cov" "$fn" "$(wc -l < "$W/$tgt.rows")" "$(wc -l < "$W/$tgt.fail")" "$rtr" "$rtm" > "$W/$tgt.cov"
  exit 0
fi

SN=$HERE/snippets; OUT=$DICT/pilot; RT=0; JOBS=$(nproc 2>/dev/null || echo 4); LIST=""
while [ $# -gt 0 ]; do case $1 in
  --targets) LIST=$2; shift 2;; --snippets) SN=$2; shift 2;; --out) OUT=$2; shift 2;;
  --roundtrip) RT=1; shift;; --jobs) JOBS=$2; shift 2;; *) shift;; esac; done
mkdir -p "$OUT"
new_work
[ -z "$LIST" ] && LIST=$(awk -F'|' '!/^#/ && $9=="yes"{print $1}' "$TARGETS")
for t in $LIST; do echo "$t"; done > "$WORK/list"
tr '\n' '\0' < "$WORK/list" | xargs -0 -I{} -P"$JOBS" sh "$HERE/pilot.sh" --one {} "$WORK" "$SN" "$OUT" "$RT"
{ echo "# target_id|snippets_total|snippets_covered|functions|rows|failed_variants|roundtrip_rows|roundtrip_mismatch"
  for t in $LIST; do cat "$WORK/$t.cov"; done; } > "$OUT/coverage.table"
{ echo "# catalog_id|target|variant|reason"; for t in $LIST; do sed 's/^#fail|//' "$WORK/$t.fail"; done; } > "$OUT/failures.table"
if [ $RT = 1 ]; then { echo "# kind|catalog_id|target|variant|detail"; for t in $LIST; do awk -F'|' '{print $5 "|" $2 "|" $3 "|" $4 "|" $6}' "$WORK/$t.mis"; done; } > "$OUT/roundtrip_mismatch.table"; fi
awk -F'|' '!/^#/{t++; s+=$3; r+=$5; f+=$6; a+=$7; m+=$8} END{printf "targets=%d snippet_target_pairs_covered=%d rows=%d failed_variants=%d roundtrip_rows=%d roundtrip_mismatch=%d\n",t,s,r,f,a,m}' "$OUT/coverage.table"
clean_work
