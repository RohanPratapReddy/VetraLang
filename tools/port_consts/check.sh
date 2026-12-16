#!/bin/sh
# usage: COMPL=path/to/compl sh tools/port_consts/check.sh <language>   compile every generated module of a language
cd "$(dirname "$0")/../../vetra/vdk/vre/vlib/ports/$1" || exit 1
o=$(mktemp) log=$(mktemp) n=0 bad=0
for f in *.vtra; do
    n=$((n + 1))
    if ! timeout 300 "$COMPL" --lib "$f" -o "$o" >"$log" 2>&1; then
        bad=$((bad + 1)); echo "FAIL $f"; grep -m2 error "$log" | cut -c1-200
    fi
done
rm -f "$o" "$log"
echo "$n modules, $bad failed"
[ $bad = 0 ]
