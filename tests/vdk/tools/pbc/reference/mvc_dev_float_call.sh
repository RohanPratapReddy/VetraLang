#!/bin/sh
# Regression test of mvc: a development build of a program whose first function returns a float used to read before the start of the token list (declared_public of
# middle/findings.vtra) and stopped with a segmentation fault whenever the list lay at the start of a page, which the address layout decides. The build is repeated, so
# the layout changes. usage: mvc_dev_float_call.sh <mvc program> <scratch folder>      (scratch under /root/.tmp). Exit 0 when every build passed.
MVC=${1:?usage: mvc_dev_float_call.sh <mvc> <scratch>}
S=${2:?usage: mvc_dev_float_call.sh <mvc> <scratch>}
HERE=$(cd "$(dirname "$0")" && pwd)
rm -rf "$S"; mkdir -p "$S"; rc=0
ulimit -c 0
n=0
while [ $n -lt 12 ]; do
  "$MVC" build --float=scalar --emit-vbf -o "$S/n.vbf" "$HERE/routines_negate.vtra" > "$S/n.log" 2>&1 || { echo "FAILED: development build $n of routines_negate stopped (exit $?)"; rc=1; }
  n=$((n + 1))
done
[ $rc = 0 ] && echo "ok  development build with a float result, 12 times"
exit $rc
