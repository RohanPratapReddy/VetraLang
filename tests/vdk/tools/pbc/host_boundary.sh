#!/bin/sh
# The host boundary: outside pbc nothing calls the system raw. Every file under vetra/ except pbc may hold at most the number of raw
# system calls ("$sys_call(") that host_boundary_allow.txt lists for it, and a file not listed holds none. The list only shrinks:
# a count below the allowance is reported so that the allowance is lowered with the migration (sh host_boundary.sh --update).
# What stays on the list on purpose: the user library and the development runtime of mvc (vetrac/library), and the small programs mvc builds (tools/mvc_cmd,
# tools/mvc_testing): mvc does not know the $host_ names, and its $sys_call takes the program's own numbers per architecture by design (a name table for mvc
# would copy pbc's); the guest-call forwarding of the executor (computed numbers); a number of pbc's own
# (spawn on Windows). Everything else is meant to reach zero.
# Runs from anywhere.
set -u
here=$(cd "$(dirname "$0")" && pwd)
cd "$here/../../../.." || exit 1
allow=$here/host_boundary_allow.txt
now=$(grep -rIc --include='*.vtra' '\$sys_call(' vetra | grep -v ':0$' | grep -v '^vetra/vdk/tools/vetrac/pbc/' | sed 's/:\([0-9]*\)$/ \1/' | sort)
if [ "${1:-}" = "--update" ]; then printf '%s\n' "$now" > "$allow"; echo "written: $(wc -l < "$allow") files"; exit 0; fi
failed=0; lower=0
printf '%s\n' "$now" | while read -r f n; do
    a=$(grep -F "$f " "$allow" | awk -v f="$f" '$1 == f { print $2 }')
    [ -n "$a" ] || a=0
    if [ "$n" -gt "$a" ]; then echo "FAIL $f: $n raw system calls, $a allowed"; echo x >> "$here/.fail.$$"; fi
    if [ "$n" -lt "$a" ]; then echo "note $f: $n now, $a allowed: lower the allowance" ; fi
done
if [ -f "$here/.fail.$$" ]; then rm -f "$here/.fail.$$"; echo "host boundary: failed"; exit 1; fi
total=$(printf '%s\n' "$now" | awk '{s += $2} END {print s + 0}')
echo "host boundary: passed ($total raw system calls outside pbc, in $(printf '%s\n' "$now" | wc -l) files)"
