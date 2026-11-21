#!/bin/sh
# scan_pass4.sh VETRA OUT : further tables: the compiler-request tables of the std support tests (rows without "resolved:"), waiver lists of the ladder and differential tests.
V=${1:-.}; O=${2:-/dev/stdout}
cd "$V" || exit 2
export LC_ALL=C
: > "$O"
for f in tests/stdlib/support/*/compiler_requests*.table; do
  awk -F'|' -v OFS='\t' -v f="$f" '/^#/||NF<3{next} $0 !~ /resolved:/ { print f, NR, substr($1,1,60), "unsupported", "medium", "compiler_requests_unresolved", "construct needs a compiler feature that no rung offers; the std module works around it with: " substr($3,1,120) }' "$f" >> "$O"
done
for f in tests/platform/vdk/compiler/differential/waivers.list tests/platform/vdk/compiler/ladder/*/allow*.list tests/platform/vdk/compiler/ladder/*/*/allow*.list; do
  [ -f "$f" ] || continue
  awk -v OFS='\t' -v f="$f" '/^#/||NF==0{next} { n++ } END { if (n>0) print f, 1, "waivers", "weak_test", "low", "waiver_list", n " accepted difference(s) or waived case(s): each is a place where a candidate may deviate from the reference without failing; review that every one is still needed" }' "$f" >> "$O"
done
