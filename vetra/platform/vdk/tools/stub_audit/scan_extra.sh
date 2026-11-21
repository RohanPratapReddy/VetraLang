#!/bin/sh
# scan_extra.sh VETRA OUT : second text pass with other patterns (stand-in wording, simulated/emulated answers, archetype modules without bodies,
# swallowed failures in scripts).
V=${1:-.}; O=${2:-/dev/stdout}
cd "$V" || exit 2
export LC_ALL=C
: > "$O"
grep -rInE 'stand-in|standin|\btoy\b|not real|only supports|currently only|simplified|emulated|simulated answer|pretend|dummy value|hard-coded|hardcoded|always returns|returns 0 always|no effect|does nothing|ignored for now|is ignored|not enforced|not checked|trusts the caller|accepts anything' \
   --include='*.vtra' --include='*.sh' --include='*.awk' std platform engines cli non_std engine_controls 2>/dev/null |
 awk -F: -v OFS='\t' '{ f=$1; l=$2; t=$0; sub(/^[^:]*:[^:]*:/,"",t); gsub(/\t/," ",t); gsub(/^ +/,"",t)
   if (f ~ /\/unit\/(compiler|vmtool)\.vtra$/ || f ~ /dictionary/) next
   if (t !~ /^#/ && t !~ /^\/\//) next
   print f, l, substr(t,1,60), "placeholder", "low", "text_pattern_weak", substr(t,1,220) }' >> "$O"
# archetype modules: a method table without implementations of the listed methods (std/loom)
grep -rlE '^\$fn:"[a-z_]+_method_count"' --include='*.vtra' std 2>/dev/null | sort | while read f; do
  n=$(grep -c '^\$fn' "$f"); m=$(sed -n 's/.*_method_count"() -> uint64 { \$ret \([0-9]*\);.*/\1/p' "$f" | head -1)
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$f" 1 "method_table" placeholder medium archetype_without_method_bodies "archetype module lists ${m:-?} method names in a table but holds only constants, an FSM step table and a config check ($n functions); the listed methods have no implementation: write them" >> "$O"
done
# scripts that swallow failures
grep -rnE '\|\| true|\|\| :$|2>/dev/null \|\| echo ok|set \+e' --include='*.sh' tests 2>/dev/null | awk -F: -v OFS='\t' '{ t=$0; sub(/^[^:]*:[^:]*:/,"",t); gsub(/\t/," ",t); print $1, $2, substr(t,1,60), "weak_test", "low", "script_swallows_failure", "test script ignores a failing command (" substr(t,1,120) "); a failure here cannot fail the test" }' >> "$O"
# unconditional early exit 0 in runners
for f in $(find tests -name 'run*.sh'); do
  awk -v f="$f" -v OFS='\t' 'NR<=40 && /^exit 0$/ {print f, NR, "exit 0", "weak_test", "high", "runner_exits_early", "runner exits 0 unconditionally near the top; nothing after it runs"}' "$f"
done >> "$O"
