#!/bin/sh
# gen_stack_fsm_expect.sh [--check] : writes stack_fsm_doc.expect from the transitions of SysDesignStackOrchestratorFSM in the sysdesign document
# (phase list of the state struct and event list give the numbers; a pair without a transition is -1). --check compares instead of writing.
HERE=$(cd "$(dirname "$0")" && pwd)
DOC=${SD_DOC:-$HERE/../../../../docs/std/sysdesign/std-sysdesign-library.md}
T=$(mktemp "${TMPDIR:-/tmp}/sdfsm.XXXXXX") || exit 99
trap 'rm -f "$T"' EXIT
awk '
/stack_phase/ && /UNINITIALIZED/ { l = $0; sub(/.*\/\/ */, "", l); gsub(/"/, "", l); n = split(l, a, " \\| "); for (i = 1; i <= n; i++) st[a[i]] = i - 1 }
/\$events:: \[/ { ev = 1; next }
ev == 1 && /^ *"EV_/ { l = $0; gsub(/[ ",]/, "", l); e[l] = ++ne; next }
ev == 1 && /\]/ { ev = 2 }
/^ *"[A-Z_]+" *\+ *"EV_[A-Z_]+" *-> *"[A-Z_]+";/ { l = $0; gsub(/[ ";]/, "", l); split(l, p, /\+|->/); nx[st[p[1]] "," e[p[2]]] = st[p[3]] }
END { for (s = 0; s < 7; s++) for (k = 1; k < 8; k++) { r = (s "," k) in nx ? nx[s "," k] : -1; print s k r } print "-1" "-1" "-1" "-1"; print "ok guard" }
' "$DOC" > "$T"
case ${1:-} in --check) cmp "$T" "$HERE/stack_fsm_doc.expect" ;; *) cp "$T" "$HERE/stack_fsm_doc.expect" ;; esac
