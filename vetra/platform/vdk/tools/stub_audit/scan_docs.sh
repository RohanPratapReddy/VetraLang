#!/bin/sh
# scan_docs.sh DOCS_VETRA OUT : method 4, claims in docs/.vetra (GAPS.md, INTERFACES.md, README.md, WORK.md, FOLLOW_UP.md ...) that a facility is not built.
# One row per line that carries a claim word. Output TSV: path line symbol kind severity method detail
D=${1:-.}; O=${2:-/dev/stdout}
cd "$D" || exit 2
export LC_ALL=C
find . -name '*.md' | sed 's|^\./||' | sort | xargs grep -HnEi 'not built|not implemented|\bstubs?\b|stubbed|placeholder|not yet|unsupported|\bblocked\b|\bTODO\b|deferred|unbuilt|not done|\bdummy\b|canned|not wired|still to (write|build|do)|to be built|no real|\bfake\b|always returns|returns a fixed|reserved' 2>/dev/null |
awk -F: -v OFS='\t' '
{ f=$1; l=$2; t=$0; sub(/^[^:]*:[^:]*:/,"",t); gsub(/\t/," ",t); gsub(/^[ \t]+/,"",t)
  if (f ~ /RENAMES\.md$/) next
  sym=t; if (match(t,/^\|[^|]*\|/)) { sym=substr(t,2,RLENGTH-2); gsub(/^ +| +$/,"",sym) } else sym=substr(t,1,50)
  sev="medium"; if (tolower(t) ~ /not built|not implemented|stub/) sev="medium"; else sev="low"
  if (tolower(t) ~ /blocked/ && tolower(t) !~ /not built|stub|not implemented/) sev="low"
  print "docs/.vetra/" f, l, substr(sym,1,60), "doc_claim", sev, "doc_claim_scan", substr(t,1,240) }' > "$O"
