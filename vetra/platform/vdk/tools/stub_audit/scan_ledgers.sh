#!/bin/sh
# scan_ledgers.sh VETRA DOCS OUT : method 5, ledgers and status tables.
#  docs/std/ledger/*.tsv  rows with status stub, blocked, subset;  docs/engines/ledger/*.tsv  rows with status not_built, not_started, partial, subset, design_done;
#  vetra tables: platform/vdk/frontend/handlers.table (todo, part), tests/tools/rungs.table (pending), tests/tools/compiler_requests.table (rows without "resolved:").
V=${1:-.}; D=${2:-../docs}; O=${3:-/dev/stdout}
export LC_ALL=C
: > "$O"
for f in "$D"/std/ledger/*.tsv; do
  b=$(basename "$f")
  case $b in pdf_inventory.tsv) continue;; esac
  awk -F'\t' -v OFS='\t' -v b="$b" 'NR==1{next} $11=="stub"||$11=="blocked"||$11=="subset" {
      k=($11=="stub")?"stub":(($11=="blocked")?"unsupported":"doc_claim"); sv=($11=="subset")?"low":"medium"
      sym=$1; mod=$9; if (mod=="") mod=$8
      print "docs/std/ledger/" b, NR, sym, k, sv, "std_ledger_status_" $11, "ledger row " $1 " (" $5 ") status " $11 ": implement " $4 " in std/" mod " as " (($10!="")?$10:"its mapped name") " with a differential test, then let the status tool mark it built; notes: " substr($13,1,80) }' "$f" >> "$O"
done
for f in compress_sources memory_safety vmem_store; do
  fp="$D/engines/ledger/$f.tsv"; [ -f "$fp" ] || continue
  awk -F'\t' -v OFS='\t' -v b="$f" 'NR==1{next}
    { st=(b=="compress_sources")?$6:$8; id=$1; req=(b=="compress_sources")?$5:$6; mod=(b=="compress_sources")?$7:$7
      if (st!="not_built" && st!="not_started" && st!="partial" && st!="subset" && st!="design_done") next
      k=(st=="not_built"||st=="not_started")?"missing_file":"doc_claim"; sv=(st=="not_built"||st=="not_started")?"medium":"low"
      if (b=="compress_sources" && st=="design_done") {k="doc_claim"}
      print "docs/engines/ledger/" b ".tsv", NR, id, k, sv, "engine_ledger_status_" st, "ledger row " id " status " st ": " substr(req,1,170) }' "$fp" >> "$O"
done
awk -F'|' -v OFS='\t' '/^#/||NF<6{next} $5=="todo"||$5=="part" { print "platform/vdk/frontend/handlers.table", NR, $1, ($5=="todo")?"stub":"placeholder", ($5=="todo")?"medium":"low", "handlers_table_status_" $5, "front end handler for word " $1 " (" $3 ") has status " $5 ": lower it completely through every level" }' "$V/platform/vdk/frontend/handlers.table" >> "$O"
awk -F'|' -v OFS='\t' '/^#/||NF<3{next} $2=="pending" { print "tests/tools/rungs.table", NR, $1, "stub", "medium", "rungs_table_pending", "language rung " $1 " is pending in the bootstrap compiler; tests gated on it prove nothing yet" }' "$V/tests/tools/rungs.table" >> "$O"
awk -F'|' -v OFS='\t' '/^#/||NF<3{next} $0 !~ /resolved:/ { print "tests/tools/compiler_requests.table", NR, substr($1,1,60), "unsupported", "medium", "compiler_requests_unresolved", "construct needs a compiler feature that no rung offers; std module works around it with: " substr($3,1,120) }' "$V/tests/tools/compiler_requests.table" >> "$O"
