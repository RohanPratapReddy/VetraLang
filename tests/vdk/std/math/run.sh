#!/bin/sh
# the scalar math library against a reference of 80 decimal digits, and its float operations as integer instructions against the float unit
# usage: run.sh <compl> <pbc> <scratch folder>      (scratch under /root/.tmp). Exit 0 when every function is below one unit in the last place
COMPL=${1:?usage: run.sh <compl> <pbc> <scratch>}
PBC=${2:?usage: run.sh <compl> <pbc> <scratch>}
S=${3:?usage: run.sh <compl> <pbc> <scratch>}
HERE=$(cd "$(dirname "$0")" && pwd)
rm -rf "$S"; mkdir -p "$S"; ulimit -c 0
"$COMPL" -o "$S/accuracy.vbf" "$HERE/accuracy_check.vtra" > "$S/compl.log" 2>&1 || { echo "FAILED: the check did not compile"; exit 1; }
"$PBC" build "$S/accuracy.vbf" --target x86_64 -o "$S/accuracy" > "$S/pbc.log" 2>&1 || { echo "FAILED: the check did not build"; exit 1; }
"$S/accuracy" > "$S/records" || { echo "FAILED: the check did not run"; exit 1; }
python3 -B "$HERE/check.py" < "$S/records" || exit 1
"$COMPL" -o "$S/special.vbf" "$HERE/special_values_check.vtra" >> "$S/compl.log" 2>&1 || { echo "FAILED: the special values check did not compile"; exit 1; }
"$PBC" build "$S/special.vbf" --target x86_64 -o "$S/special" >> "$S/pbc.log" 2>&1 || { echo "FAILED: the special values check did not build"; exit 1; }
"$S/special"; rc=$?
[ $rc = 0 ] && echo "ok   the special values (not a number, zeros, infinities, domain edges, exact results)" || { echo "FAILED: special values case $rc"; exit 1; }
"$PBC" build "$S/accuracy.vbf" --target x86_64 --refuse-direct=soft_float -o "$S/accuracy_integer" >> "$S/pbc.log" 2>&1 || { echo "FAILED: the integer build did not build"; exit 1; }
"$S/accuracy_integer" > "$S/records_integer"
"$PBC" build "$S/special.vbf" --target x86_64 --refuse-direct=soft_float -o "$S/special_integer" >> "$S/pbc.log" 2>&1 && "$S/special_integer" && echo "ok   the special values as integer instructions" || { echo "FAILED: special values as integer instructions"; exit 1; }
cmp -s "$S/records" "$S/records_integer" && echo "ok   the float operations as integer instructions give the same bits as the float unit" || { echo "FAILED: the integer build differs from the float unit"; exit 1; }
