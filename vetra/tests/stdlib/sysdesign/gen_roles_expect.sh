#!/bin/sh
# gen_roles_expect.sh [--check] : writes roles_doc.expect from the HubNodeRole enum of the sysdesign nodes document: the comment groups give the
# domain (1 control, 2 compute, 3 edge, 4 security, 5 state, 6 platform), resolve_default_port gives the ports (default 7443); roles 1 to 40 are valid.
HERE=$(cd "$(dirname "$0")" && pwd)
DOC=${SD_NODES_DOC:-$HERE/../../../../docs/std/sysdesign/std-sysdesign-nodes-daemons-and-dcompute-library.md}
T=$(mktemp "${TMPDIR:-/tmp}/sdroles.XXXXXX") || exit 99
trap 'rm -f "$T"' EXIT
awk '
/\$enum: HubNodeRole/ { inenum = 1; next }
inenum && /^}/ { inenum = 0 }
inenum && /^ *\/\// { dom++; next }
inenum { l = $0; while (match(l, /ROLE_[A-Z]+ *= *[0-9]+;/)) { t = substr(l, RSTART, RLENGTH); l = substr(l, RSTART + RLENGTH); split(t, p, / *= */); n = p[2]; sub(/;/, "", n); name[p[1]] = n; domain[n + 0] = dom } }
/HubNodeRole\.ROLE_[A-Z]+ *\{ \$ret [0-9]+;/ { t = $0; sub(/.*HubNodeRole\./, "", t); r = t; sub(/ .*/, "", r); pt = t; sub(/.*\$ret /, "", pt); sub(/;.*/, "", pt); port[name[r] + 0] = pt; havep = 1 }
END { for (r = 0; r < 42; r++) { v = (r >= 1 && r <= 40) ? 1 : 0; d = v ? domain[r] : 0; po = (r in port) ? port[r] : 7443; print r d po v } print 40 }
' "$DOC" > "$T"
case ${1:-} in --check) cmp "$T" "$HERE/roles_doc.expect" ;; *) cp "$T" "$HERE/roles_doc.expect" ;; esac
