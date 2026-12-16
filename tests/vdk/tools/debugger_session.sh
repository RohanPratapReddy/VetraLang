#!/bin/sh
# A scripted session of vdb on a small program: it stops at a breakpoint on the entry, at start, steps, shows registers and memory and
# ends with the status of the program. Usage: debugger_session.sh <vdb> <program built by pbc> <expected status of the program>
set -u
ulimit -c 0
VDB=${1:?vdb} PROGRAM=${2:?program} STATUS=${3:?status}
entry=$(readelf -h "$PROGRAM" | awk '/Entry/{print $4}')
fail=0
want() { case $out in *"$2"*) echo "ok $1" ;; *) echo "FAIL $1: no '$2' in: $out"; fail=1 ;; esac; }
out=$(printf 'break %s\nrun\ninfo regs\nsi\nbt\nx/4 %s\ncontinue\nquit\n' "$entry" "$entry" | timeout 30 "$VDB" "$PROGRAM" 2>&1)
want breakpoint_set "breakpoint 1 at $entry"
want breakpoint_hit "breakpoint 1 at $entry
(vdb) breakpoint 1 at $entry"
want registers "rip"
want finish "status $STATUS"
out=$(printf 'start\nprint $rip\nsi\ncontinue\nquit\n' | timeout 30 "$VDB" "$PROGRAM" 2>&1)
want start_stops "$entry"
want start_finish "status $STATUS"
exit $fail
