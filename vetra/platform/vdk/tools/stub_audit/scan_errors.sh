#!/bin/sh
# scan_errors.sh VETRA OUT : method 3, error-code tables and message tables. Rows:
#  - an error constant whose name says not implemented / not built / unsupported / nosys / gate, with its call-site counts (code site only, no tests);
#  - a message string that says not built / not implemented / unsupported in the product code.
V=${1:-.}; O=${2:-/dev/stdout}
cd "$V" || exit 2
export LC_ALL=C
T=${TMPDIR:-/root/.tmp}/scan_errors.$$; mkdir -p "$T"; trap 'rm -rf "$T"' EXIT
find std platform engines cli non_std engine_controls -name '*.vtra' ! -path '*/unit/*' > "$T/files"
# constants
xargs grep -aHnE '^\$const: [A-Za-z0-9_]+ [A-Z][A-Z0-9_]*(NOT_IMPL|NOT_BUILT|NYI|UNIMPL|UNSUPPORTED|NOT_SUPPORTED|NOSYS|E_GATE|STUB)[A-Z0-9_]* *<-' < "$T/files" 2>/dev/null |
  awk -F: '{ f=$1; l=$2; t=$0; sub(/^[^:]*:[^:]*:/,"",t); n=t; sub(/^\$const: [A-Za-z0-9_]+ /,"",n); sub(/ .*/,"",n); print n "\t" f "\t" l }' > "$T/consts"
# word counts of every name over product code (all files concatenated once)
xargs cat < "$T/files" 2>/dev/null | grep -aoE '[A-Z][A-Z0-9_]*(NOT_IMPL|NOT_BUILT|NYI|UNIMPL|UNSUPPORTED|NOT_SUPPORTED|NOSYS|E_GATE|STUB)[A-Z0-9_]*' | sort | uniq -c | awk '{print $2 "\t" $1}' > "$T/uses"
find tests -type f \( -name '*.vtra' -o -name '*.table' -o -name '*.expect' \) 2>/dev/null | xargs cat 2>/dev/null | grep -aoE '[A-Z][A-Z0-9_]*(NOT_IMPL|NOT_BUILT|NYI|UNIMPL|UNSUPPORTED|NOT_SUPPORTED|NOSYS|E_GATE|STUB)[A-Z0-9_]*' | sort | uniq -c | awk '{print $2 "\t" $1}' > "$T/tuses"
awk -F'\t' -v OFS='\t' 'FILENAME==ARGV[1]{u[$1]=$2;next} FILENAME==ARGV[2]{t[$1]=$2;next}
  { n=$1; uses=(n in u)?u[n]-1:0; tu=(n in t)?t[n]:0
    if (n ~ /(NOT_IMPL|NOT_BUILT|NYI|UNIMPL|NOSYS|STUB|E_GATE)/) { k="stub"; sv=(uses>0)?"high":"low"; why=(uses>0)?"code answers " n " at " uses " sites (tests naming it: " tu "); replace those sites by real behaviour":"error code " n " is defined but no product code answers it (dead code or reserved); remove or give it a user" }
    else { k="unsupported"; sv="low"; why=n " is answered at " uses " product sites (tests naming it: " tu "); check that each site is a real rejection and not a stand-in" }
    print $2, $3, n, k, sv, "error_table_const", why }' "$T/uses" "$T/tuses" "$T/consts" > "$O"
# messages
xargs grep -aHnE '"[^"]*(not implemented|not built|unimplemented|not supported|unsupported|not available|stub)[^"]*"' < "$T/files" 2>/dev/null |
  awk -F: -v OFS='\t' '{ f=$1; l=$2; t=$0; sub(/^[^:]*:[^:]*:/,"",t); gsub(/\t/," ",t); if (f ~ /\/stubs?\.vtra$/ || f ~ /errno|strerror/) next; match(t,/"[^"]*(not implemented|not built|unimplemented|not supported|unsupported|not available|stub)[^"]*"/); m=substr(t,RSTART,RLENGTH); if (m ~ /^"[A-Z]/) next; if (length(m)>110) m=substr(m,1,110) "..."; print f, l, m, "stub", "medium", "error_message_table", "message text says the facility is not built: " m "; the call site must do the work instead of reporting it" }' >> "$O"
