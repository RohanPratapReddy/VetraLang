#!/bin/sh
# sysrows.sh <target> <rows_out> [dictionary_dir] : rows of the system tables (instruction groups, syscall families) for one target, assembled with llvm-mc.
# Takes the sampled rows of sysins_samples.table whose architecture and os fit the target, assembles each with the maximal feature set of the architecture (sysins_attr.table) and writes
#   fnid|target|sysins|asm|hex|relocs|clobbers|source   with fnid c<catalog id>_s<k>, hex from llvm-mc (equal to the table's own bytes when the source check says so).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/common.sh"; . "$HERE/batch_common.sh"
tgt=$1; out=$2; DD=${3:-$DICT}
target_setup "$tgt" || exit 2
case $T_ARCH in nvptx64|spirv64) : > "$out"; exit 0;; esac
new_work
cpu=$T_CPU; [ "$T_ARCH" = amdgcn ] && cpu=$T_CPU
attrline=$(awk -F'|' -v a="$T_ARCH" '$1==a' "$HERE/sysins_attr.table")
mcpu=$(echo "$attrline" | cut -d'|' -f2); mattr=$(echo "$attrline" | cut -d'|' -f3); syn=$(echo "$attrline" | cut -d'|' -f4)
[ "$mcpu" = CPU ] && mcpu=$T_CPU
mcf=""; [ -n "$mcpu" ] && mcf="-mcpu=$mcpu"; [ -n "$mattr" ] && mcf="$mcf -mattr=$mattr"
# candidate rows: catalog id by group name
awk -F'|' -v arch="$T_ARCH" -v os="$T_OS" -v cpu="$cpu" -v cat="$DD/catalog.table" -f "$HERE/applic.awk" -f "$HERE/sysrows_sel.awk" "$DD/sysins_samples.table" > "$WORK/cand" || true
[ -s "$WORK/cand" ] || { : > "$out"; clean_work; exit 0; }
# $WORK/cand : fnid|index|source_check|hexcsv|asm. Assembled in chunks; errors drop the sample on the reported line, a crash of llvm-mc falls back to single samples.
: > "$out"
mcrun() { # mcrun <cand file> : prints encoded rows of the samples that assemble
  awk -F'|' -v syn="$syn" 'BEGIN { n = split(syn, a, ";"); for (i = 1; i <= n; i++) if (a[i] != "") print a[i] }
    { print "L" NR ":"; if ($6 == "x86_16") print ".code16"; asm = $5; gsub(/; ?/, "\n", asm); print asm; if ($6 == "x86_16") print ".code32" }' "$1" > "$WORK/s.s"
  rm -f "$WORK/s.out"
  "$LLVM/llvm-mc" -triple="$T_TRIPLE" $mcf -show-encoding -filetype=asm "$WORK/s.s" -o "$WORK/s.out" 2>"$WORK/s.err" && [ -s "$WORK/s.out" ] && return 0
  return 1
}
encode() { awk -F'|' -v tgt="$tgt" -f "$HERE/sysrows_enc.awk" "$1" "$WORK/s.out" >> "$out"; }
split -l 25 -d -a 4 "$WORK/cand" "$WORK/q."
for q in "$WORK"/q.????; do
  cp "$q" "$WORK/cur"; tries=0
  while [ -s "$WORK/cur" ] && [ $tries -lt 8 ]; do
    tries=$((tries+1))
    if mcrun "$WORK/cur"; then encode "$WORK/cur"; break; fi
    bad=$(grep -o '^[^ :]*s\.s:[0-9]*' "$WORK/s.err" | sed 's/^.*://' | sort -un | tr '\n' ' ')
    awk -v bad="$bad" 'BEGIN{n=split(bad,b," ")} /^L[0-9]+:$/ {cur=substr($0,2,length($0)-2)+0} {line[NR]=cur} END{for(i=1;i<=n;i++) print line[b[i]]}' "$WORK/s.s" | sort -un | grep -v '^0$' > "$WORK/badn"
    if [ -s "$WORK/badn" ]; then
      awk -F'|' -v sf="$WORK/badn" 'BEGIN{while((getline l<sf)>0) d[l]=1} !(FNR in d)' "$WORK/cur" > "$WORK/cur.n" && mv "$WORK/cur.n" "$WORK/cur"
    else
      # crash or error without a line: one sample at a time
      while IFS= read -r one; do printf '%s\n' "$one" > "$WORK/one"; mcrun "$WORK/one" && encode "$WORK/one"; done < "$WORK/cur"
      break
    fi
  done
done
clean_work
