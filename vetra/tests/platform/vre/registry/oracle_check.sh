#!/bin/sh
# oracle_check.sh : the row bytes of the tiny registry written by registry_tool build equal the bytes computed independently by oracle.awk, and the
# tiny file has the documented size and header words. Needs REGISTRY_TOOL.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
T=$(mktemp -d "${TMPDIR:-/tmp}/regoracle.XXXXXX") || exit 99
trap 'rm -rf "$T"' EXIT
"$REGISTRY_TOOL" build "$HERE/tiny.seed" "$T/tiny.vrg" || { echo "oracle_check: build failed"; exit 1; }
want=$(awk -f "$HERE/oracle.awk" "$HERE/tiny.seed" | tr -d '\n')
got=$(od -A n -v -t x1 -j 416 -N 256 "$T/tiny.vrg" | tr -d ' \n')
[ "$want" = "$got" ] || { echo "oracle_check: row bytes differ"; echo "want $want"; echo "got  $got"; exit 1; }
size=$(wc -c < "$T/tiny.vrg" | tr -d ' ')
[ "$size" -eq 856 ] || { echo "oracle_check: size $size, want 856"; exit 1; }
magic=$(od -A n -v -t x1 -N 8 "$T/tiny.vrg" | tr -d ' \n')
[ "$magic" = "5652474552521a0a" ] || { echo "oracle_check: magic $magic"; exit 1; }
hdr=$(od -A n -v -t x1 -j 8 -N 24 "$T/tiny.vrg" | tr -d ' \n')
[ "$hdr" = "000000010000000000000002000000040000000400000004" ] || { echo "oracle_check: header words $hdr"; exit 1; }
"$REGISTRY_TOOL" verify "$T/tiny.vrg" > /dev/null || { echo "oracle_check: verify failed"; exit 1; }
[ "$("$REGISTRY_TOOL" code "$T/tiny.vrg" 1 7)" = "ALPHA_E_SEVEN" ] || { echo "oracle_check: code lookup"; exit 1; }
[ "$("$REGISTRY_TOOL" name "$T/tiny.vrg" BETA_ERR_LATE)" = "2 300" ] || { echo "oracle_check: name lookup"; exit 1; }
echo "oracle_check: ok"
