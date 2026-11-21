#!/bin/sh
# scan_text.sh VETRA OUT : method 1, text patterns over every source file type (vtra sh awk table vasm s txt keep vrg vtramk).
# Output TSV: path line symbol kind severity method detail.   Generated amalgams (unit/) and dictionary data rows are skipped.
V=${1:-.}; O=${2:-/dev/stdout}
cd "$V" || exit 2
export LC_ALL=C
grep -rInE 'TODO|FIXME|\bXXX\b|\bHACK\b|\bplaceholders?\b|\bdummy\b|\bfake|\bcanned\b|\bskeletons?\b|not built|not implemented|unimplemented|not yet|later wave|to be built|\bstubs?\b|\bstubbed\b|\bmocks?\b|always ok|for now|not wired|always succeeds|returns a fixed|fixed answer|fixed output|no real|reserved for|not supported|unsupported' \
    --include='*.vtra' --include='*.sh' --include='*.awk' --include='*.vasm' --include='*.s' --include='*.txt' --include='*.keep' --include='*.vrg' --include='*.vtramk' --include='*.table' \
    std platform engines cli non_std engine_controls tests 2>/dev/null |
awk -F: -v OFS='\t' '
function trim(s){ gsub(/^[ \t]+|[ \t]+$/,"",s); return s }
{
  f=$1; ln=$2; t=$0; sub(/^[^:]*:[^:]*:/,"",t); gsub(/\t/," ",t); t=trim(t)
  if (f ~ /\/unit\/(compiler|vmtool)\.vtra$/) next
  if (f ~ /\/dictionary\/.*dictionary\.table$/ || f ~ /\/dictionary\/catalog\.table$/) next
  if (f ~ /\/stubs\.vtra$/ || f ~ /_stubs\.vtra$/) next          # covered by the function scan
  if (f ~ /\.table$/ && f !~ /(status|ledger|gaps|todo|coverage)/ && t !~ /\|(todo|stub|part|blocked|placeholder)\|/ ) next
  if (t ~ /mktemp/) next
  if (t ~ /\$var: [A-Za-z0-9_\[\]:]+ (dummy|todo|hdummy) *(<-|;)/ || t ~ /&dummy/ || t ~ /\bdummy[ )\]]*[;,)]/) next          # a variable named dummy is not a finding
  if (t ~ /scanned|pre-scanned/ && t !~ /not built|stub/) next
  if (t ~ /gt_canned|GXS_CANNED|GC_INT|cx_name/) next
  if (t ~ /FILE_ATTRIBUTE_TEMPORARY|Gosper/) next
  kind=""; sev="medium"
  if (t ~ /TODO|FIXME|\bXXX\b|\bHACK\b/ && t !~ /# TODO reason|TODO expected failure|\|todo\|/) { kind="todo" }
  else if (t ~ /not built|not implemented|unimplemented|not yet|later wave|to be built|not wired|\bstubs?\b|\bstubbed\b/) { kind="doc_claim" }
  else if (t ~ /\bplaceholders?\b|\bdummy\b|\bfake|\bcanned\b|\bskeletons?\b|\bmocks?\b|always ok|always succeeds|returns a fixed|fixed answer|fixed output/) { kind="placeholder" }
  else if (t ~ /not supported|unsupported|reserved for/ && t ~ /^#/) { kind="unsupported"; sev="low" }
  else next
  if (f ~ /^tests\// ) { if (kind=="doc_claim" || kind=="unsupported") next; if (kind=="placeholder" && t !~ /dummy|fake|canned|placeholder/) next; sev="low" }
  if (t ~ /^\$module: stubs;/) { sev="low" }
  if (t ~ /placeholder/ && t ~ /redact|<redacted>|r\.placeholder|fill char|pad/) next
  s=substr(t,1,200)
  print f, ln, substr(t,1,60), kind, sev, "text_pattern", s
}' > "$O"
