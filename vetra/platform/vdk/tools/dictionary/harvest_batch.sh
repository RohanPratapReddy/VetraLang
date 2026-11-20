#!/bin/sh
# harvest_batch.sh <target> <snippet_dir> <rows_out> <fail_out> [--gcc]
# Compiles every snippet file of a directory for one target (dropping, line by line, the functions the target rejects), then runs harvest.sh on the
# surviving files for c_zero, c_two and (ELF, Mach-O) c_pic; with --gcc (x86_64 Linux) also gcc at -O0 and -O2 on a gcc-clean copy.
# rows_out: harvest rows; fail_out: rows `function|target|reason` of dropped functions.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/common.sh"; . "$HERE/batch_common.sh"
tgt=$1; dir=$2; rows=$3; fails=$4; gcc=$5
target_setup "$tgt" || exit 2
new_work
: > "$rows"; : > "$fails"
variants="c_zero c_two"
case "$T_FMT" in elf|macho) case "$T_ARCH" in bpf|amdgcn|avr|msp430|xtensa|hexagon) ;; *) variants="$variants c_pic";; esac;; esac
fname() { sed -n "$1p" "$2" | grep -o 'c[0-9][0-9]*_[A-Za-z0-9_]*' | head -n 1; }
for f in "$dir"/*.c; do
  base=$(basename "$f" .c); w=$WORK/$base.c; [ -n "$DICT_TRACE" ] && echo "$tgt $base $(date +%s)" >&2
  cp "$f" "$w"
  HDR=$(grep -n "^/\* functions \*/" "$w" | head -n 1 | cut -d: -f1); [ -n "$HDR" ] || HDR=9
  # pass 1: syntax and semantic errors by line (clang), up to eight rounds
  r=0
  while [ $r -lt 8 ]; do
    r=$((r+1))
    clang $T_CLANGFLAGS -x c -std=gnu17 -O0 -fsyntax-only "$w" 2>"$WORK/err" && break
    lines=$(grep -o "^$w:[0-9]*:[0-9]*: \(error\|fatal error\)" "$WORK/err" | cut -d: -f2 | sort -un | tr '\n' ' ')
    [ -z "$lines" ] && break
    for l in $lines; do n=$(fname "$l" "$w"); reason=$(grep -m1 "^$w:$l:[0-9]*: error" "$WORK/err" | sed 's/^[^ ]* error: //' | cut -c1-70); [ -n "$n" ] && echo "$n|$tgt|$reason" >> "$fails"; done
    awk -v lines="$lines" -v hdr=$HDR -f "$HERE/blank_lines.awk" "$w" > "$w.n" && mv "$w.n" "$w"
  done
  # pass 2: backend failures; bisect the function lines (they are independent) until each failing line is found, then drop it
  if ! compiles_ok "$w"; then
    awk -v hdr=$HDR 'FNR > hdr && $0 != "" { print FNR }' "$w" > "$WORK/cand"
    : > "$WORK/bad"
    bis() { # bis <file of line numbers>
      n=$(wc -l < "$1"); [ "$n" -eq 0 ] && return
      awk -v kf="$1" -v hdr=$HDR 'BEGIN { while ((getline l < kf) > 0) k[l] = 1 } FNR <= hdr || (FNR in k) { print; next } { print "" }' "$w" > "$WORK/b.c"
      compiles_ok "$WORK/b.c" && return
      if [ "$n" -eq 1 ]; then cat "$1" >> "$WORK/bad"; return; fi
      h=$((n / 2)); head -n $h "$1" > "$1.a"; tail -n +$((h + 1)) "$1" > "$1.b"
      bis "$1.a"; bis "$1.b"
    }
    bis "$WORK/cand"
    bad=$(tr '\n' ' ' < "$WORK/bad")
    for l in $bad; do n=$(fname "$l" "$w"); echo "$n|$tgt|backend failure" >> "$fails"; done
    [ -n "$bad" ] && awk -v lines="$bad" -v hdr=$HDR -f "$HERE/blank_lines.awk" "$w" > "$w.n" && mv "$w.n" "$w"
  fi
  [ "$(awk -v hdr=$HDR 'FNR>hdr && $0!=""' "$w" | wc -l)" -eq 0 ] && continue
  cp "$w" "$WORK/${base}_pruned.c"
  sh "$HERE/harvest.sh" "$WORK/${base}_pruned.c" "$tgt" --variants "$variants" > "$WORK/h.rows" 2>/dev/null
  grep '^#fail' "$WORK/h.rows" | sed "s/^#fail|[^|]*|[^|]*|/$base|$tgt|variant /" >> "$fails"
  grep -v '^#' "$WORK/h.rows" | sed "s/^pilot\.[A-Za-z_0-9]*\.//" >> "$rows"
  if [ "$gcc" = --gcc ]; then
    cp "$WORK/${base}_pruned.c" "$WORK/${base}_g.c"
    r=0
    while [ $r -lt 8 ]; do r=$((r+1))
      gcc -ffreestanding -fno-pic -fno-pie -fno-stack-protector -fno-exceptions -fcf-protection=none -w -x c -std=gnu17 -O2 -c "$WORK/${base}_g.c" -o "$WORK/g.o" 2>"$WORK/gerr" && break
      lines=$(grep -o "^$WORK/${base}_g.c:[0-9]*:[0-9]*: error" "$WORK/gerr" | cut -d: -f2 | sort -un | tr '\n' ' ')
      [ -z "$lines" ] && { : > "$WORK/${base}_g.c"; break; }
      awk -v lines="$lines" -v hdr=$HDR -f "$HERE/blank_lines.awk" "$WORK/${base}_g.c" > "$WORK/g.n" && mv "$WORK/g.n" "$WORK/${base}_g.c"
    done
    sh "$HERE/harvest.sh" "$WORK/${base}_g.c" "$tgt" --variants "gcc_zero gcc_two" 2>/dev/null | grep -v '^#' | sed "s/^pilot\.[A-Za-z_0-9]*\.//" >> "$rows"
  fi
done
clean_work
