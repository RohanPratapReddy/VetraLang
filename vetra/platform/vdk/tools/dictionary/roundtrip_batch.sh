#!/bin/sh
# roundtrip_batch.sh <target> <rows_in> <status_out> [chunk]
# Re-assembles all harvested rows of one target with llvm-mc in chunks (one invocation per chunk and variant) and compares bytes and relocations.
# status_out lines: id|variant|status|detail with status ok, bytes, relocs, assemble, missing.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/common.sh"; . "$HERE/batch_common.sh"
tgt=$1; rows=$2; out=$3; chunk=${4:-250}
target_setup "$tgt" || exit 2
new_work
: > "$out"
syntax=""; case $T_ARCH in x86_64|x86_32) syntax="";; esac
grep -v '^#' "$rows" | awk -F'|' '{print $3}' | sort -u > "$WORK/variants"
while read -r var; do
  awk -F'|' -v v="$var" '$3==v' "$rows" > "$WORK/v.rows"
  split -l "$chunk" -d -a 4 "$WORK/v.rows" "$WORK/c."
  for c in "$WORK"/c.????; do
    : > "$WORK/skip"
    tries=0
    while :; do
      tries=$((tries+1))
      awk -F'|' -v fmt=$T_FMT -v arch=$T_ARCH -v bits=$T_BITS -v skip="$WORK/skip" -v mapf="$WORK/map" -f "$HERE/rt_gen.awk" "$c" > "$WORK/rt.s"
      if "$LLVM/llvm-mc" -triple="$T_TRIPLE" $T_MCF -filetype=obj "$WORK/rt.s" -o "$WORK/rt.o" 2>"$WORK/rt.err"; then break; fi
      bad=$(grep -o '^[^ :]*rt\.s:[0-9]*' "$WORK/rt.err" | sed 's/^.*://' | sort -un | tr '\n' ' ')
      [ -z "$bad" ] || [ $tries -ge 12 ] && { # whole chunk unusable
        awk -F'|' '{print $1 "|" $3 "|assemble|llvm-mc failed on the chunk"}' "$c" >> "$out"; : > "$WORK/rt.o"; skipall=1; break; }
      # map error lines to functions
      awk -v bad="$bad" 'BEGIN{n=split(bad,b," ")} {s[NR]=$1; id[NR]=$2; k=NR} END{for(i=1;i<=n;i++){ f=0; for(j=1;j<=k;j++) if (s[j]<=b[i]) f=j; if (f) print id[f] }}' "$WORK/map" | sort -u > "$WORK/newskip"
      [ -s "$WORK/newskip" ] || { awk -F'|' '{print $1 "|" $3 "|assemble|llvm-mc failed, no function located"}' "$c" >> "$out"; skipall=1; break; }
      while read -r sid; do echo "$sid" >> "$WORK/skip"; echo "$sid|$var|assemble|$(grep -m1 'error' "$WORK/rt.err" | sed 's/^[^ ]* error: //' | cut -c1-90)" >> "$out"; done < "$WORK/newskip"
    done
    [ "$skipall" = 1 ] && { skipall=0; continue; }
    symf=""
    if [ "$T_FMT" = macho ]; then "$LLVM/llvm-nm" -g --defined-only -n "$WORK/rt.o" | awk '{print $1,$3}' > "$WORK/rt.sym"; symf="-v symfile=$WORK/rt.sym"; fi
    "$LLVM/llvm-objdump" -d -r "$WORK/rt.o" 2>/dev/null | awk -v le=$T_LE $symf -f "$HERE/objrows.awk" > "$WORK/rt.obj"
    awk -F'|' -v sf="$WORK/skip" 'BEGIN{while((getline l<sf)>0) s[l]=1} !($1 in s)' "$c" > "$WORK/c.keep"
    awk -v rows="$WORK/c.keep" -f "$HERE/rt_cmp.awk" "$WORK/rt.obj" >> "$out"
  done
  find "$WORK" -maxdepth 1 -name 'c.????' -type f -exec rm -f {} +
done < "$WORK/variants"
clean_work
