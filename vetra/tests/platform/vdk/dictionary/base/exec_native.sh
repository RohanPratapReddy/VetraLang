#!/bin/sh
# exec_native.sh <dictionary_dir> <snippet_file_list> : runs dictionary rows of x86_64 Linux natively and compares them with the same functions compiled by gcc and by clang.
# Exit 0 when every call equals the reference in both builds and both builds print the same result hash. Prints SKIP when the host cannot execute them.
HERE=$(cd "$(dirname "$0")" && pwd)
DD=$1; SN=$2
. "$DD/../tools/dictionary/target_path.sh"
T=$(mktemp -d "${TMPDIR:-/tmp}/dictexec.XXXXXX")
trap 'find "$T" -type f -exec rm -f {} + 2>/dev/null; find "$T" -depth -type d -exec rmdir {} + 2>/dev/null' EXIT
[ "$(uname -m)" = x86_64 ] || { echo "SKIP not an x86_64 host"; exit 0; }
want="add.wrap sub.wrap mul.wrap and or xor not neg.wrap shl.def lshr.def ashr.def rotl rotr popcnt clz ctz bswap icmp.eq icmp.ne icmp.ult icmp.ule icmp.ugt icmp.uge icmp.slt icmp.sle icmp.sgt icmp.sge select add.sat.u sub.sat.u add.sat.s sub.sat.s mulhi.u mulhi.s add.carry.sum add.carry.out sub.borrow.diff sub.borrow.out ct.select"
awk -F'|' -v snip="$SN" -v dict="$DD/x86_64/linux/gnu/dictionary.table" -v cat="$DD/catalog.table" -v want="$want" -f "$HERE/exec_harness.awk" /dev/null > "$T/h.c" || exit 1
for cc in gcc clang; do
  $cc -O2 -w -o "$T/exe_$cc" "$T/h.c" 2> "$T/err_$cc" || { echo "FAIL compile with $cc"; head -5 "$T/err_$cc"; exit 1; }
  "$T/exe_$cc" > "$T/out_$cc"; rc=$?
  grep -q '^SKIP' "$T/out_$cc" && { cat "$T/out_$cc"; exit 0; }
  [ $rc -eq 0 ] || { echo "FAIL $cc build: dictionary rows differ from the native functions"; grep '^FAIL' "$T/out_$cc" | head -5; exit 1; }
done
a=$(grep '^SUMMARY' "$T/out_gcc" | sed 's/.*hash=//'); b=$(grep '^SUMMARY' "$T/out_clang" | sed 's/.*hash=//')
[ "$a" = "$b" ] || { echo "FAIL gcc and clang builds disagree ($a $b)"; exit 1; }
echo "PASS $(grep '^SUMMARY' "$T/out_gcc")"
