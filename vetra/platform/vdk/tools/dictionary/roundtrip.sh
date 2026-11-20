#!/bin/sh
# roundtrip.sh [rows-file ...]   (stdin when no file) : reassembles every harvested row with llvm-mc for the same target
# and requires byte equality with the compiled bytes (and equal relocation offsets and types).
# Prints "mismatch|catalog_id|target|variant|kind|detail" for each difference (kind: assemble, bytes, padding, hole_field, relocs)
# and a final "# summary rows=N skipped=S ok=K mismatch=M rate=P" line.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/common.sh"
new_work
cat "$@" > "$WORK/rows" 2>/dev/null
tot=0; ok=0; skip=0; bad=0
prev=""
while IFS='|' read -r cid tgt var asm hex rel regs; do
  case $cid in '#'*|'') continue;; esac
  tot=$((tot+1))
  [ -n "$hex" ] && [ -n "$asm" ] || { skip=$((skip+1)); continue; }
  if [ "$tgt" != "$prev" ]; then
    prev=$tgt; row=$(grep "^$tgt|" "$TARGETS")
    oldifs=$IFS; IFS='|'; set -- $row; IFS=$oldifs
    arch=$2; triple=$4; fmt=$5; bits=$7; en=$8; feat=${12}
    cpu=$(feature_value "$feat" cpu); attr=$(feature_value "$feat" attr)
    mcf=""; [ -n "$cpu" ] && mcf="-mcpu=$cpu"; [ -n "$attr" ] && mcf="$mcf -mattr=$attr"
    le=0; [ "$en" = little ] && le=1
  fi
  fn=${cid##*.}
  sym=$fn; [ "$fmt" = macho ] && sym=_$fn
  printf '%s\n' "$asm" | awk -v fmt="$fmt" -v sym="$sym" -v bits="$bits" -v arch="$arch" '
    BEGIN { if (fmt != "wasm") { print "\t.text"; print "\t.globl " sym }
      if (arch ~ /^(arm32|thumb)$/) print "\t.syntax unified" }
    { n = length($0); out = ""; i = 1
      while (i <= n) { c = substr($0, i, 1)
        if (c == "\\" ) { d = substr($0, i + 1, 1); if (d == "n") out = out "\n"; else if (d == "p") out = out "|"; else out = out "\\" d; i += 2 } else { out = out c; i++ } }
      body = out }
    END {
      if (fmt == "wasm") {
        if (body ~ /__stack_pointer/) print "\t.globaltype __stack_pointer, i" bits
        m = split(body, W, "\n")
        for (i = 1; i <= m; i++) if (match(W[i], /^ *(call|return_call) [A-Za-z_][A-Za-z0-9_$.]*/)) { x = W[i]; sub(/^ *(call|return_call) /, "", x); sub(/[ \t].*/, "", x); if (x != sym && body !~ ("\\.functype " x " ")) imp[x] = 1 }
        for (x in imp) print "\t.functype " x " () -> ()"
        print "\t.globl " sym
      }
      print body
      if (fmt == "wasm") print "\tend_function"
      m = split(body, L, "\n")
      for (i = 1; i <= m; i++) { t = L[i]
        if (t ~ /^[A-Za-z_.$][A-Za-z0-9_.$]*:/) { x = t; sub(/:.*/, "", x); def[x] = 1 }
        while (match(t, /(\.L[A-Za-z0-9_.$]*|\$(CPI|JTI)[0-9_]+|L(CPI|JTI)[0-9_]+)/)) { x = substr(t, RSTART, RLENGTH); use[x] = 1; t = substr(t, RSTART + RLENGTH) } }
      k = 0
      for (x in use) if (!(x in def) && x !~ /^\.Lfunc_/) { k++
        if (fmt == "elf") print "\t.section .vdkhole" k ",\"a\""; else print "\t.data"
        print x ":"; print "\t.space 16" } }' > "$WORK/rt.s"
  if ! "$LLVM/llvm-mc" -triple="$triple" $mcf -filetype=obj "$WORK/rt.s" -o "$WORK/rt.o" 2>"$WORK/rt.err"; then
    bad=$((bad+1)); printf 'mismatch|%s|%s|%s|assemble|%s\n' "$cid" "$tgt" "$var" "$(grep -m1 'error' "$WORK/rt.err" | sed 's/^[^ ]*: //' | cut -c1-100)"; continue
  fi
  symf=""
  if [ "$fmt" = macho ]; then "$LLVM/llvm-nm" -g --defined-only -n "$WORK/rt.o" | awk '{print $1,$3}' > "$WORK/rt.sym"; symf="-v symfile=$WORK/rt.sym"; fi
  "$LLVM/llvm-objdump" -d -r "$WORK/rt.o" 2>/dev/null | awk -v le=$le $symf -f "$HERE/objrows.awk" > "$WORK/rt.obj"
  hashole=0; grep -q 'vdkhole\|^\.data' "$WORK/rt.s" 2>/dev/null && hashole=1
  case $fmt in elf) ;; *) grep -q '^	.data' "$WORK/rt.s" && hashole=1;; esac
  haspad=0; case $asm in *'.p2align'*|*'.align'*|*'.balign'*) haspad=1;; esac
  res=$(awk -F'\t' -v n="$fn" -v hex="$hex" -v rel="$rel" -v pad=$haspad -v hole=$hashole '
    function norm(r,   a, k, i, o, p) { k = split(r, a, ","); o = ""; for (i = 1; i <= k; i++) { split(a[i], p, ":"); o = o p[1] ":" p[2] "," } return o }
    NR == 1 { h = $2; r = $3 } $1 == n { h = $2; r = $3; found = 1; exit }
    END {
      if (h != hex) { print (hole ? "hole_field" : pad ? "padding" : "bytes") "|compiled=" substr(hex, 1, 48) " assembled=" substr(h, 1, 48) }
      else if (norm(rel) != norm(r)) print "relocs|compiled=" substr(norm(rel), 1, 60) " assembled=" substr(norm(r), 1, 60)
      else print "ok" }' "$WORK/rt.obj")
  if [ "$res" = ok ]; then ok=$((ok+1)); else bad=$((bad+1)); printf 'mismatch|%s|%s|%s|%s\n' "$cid" "$tgt" "$var" "$res"; fi
done < "$WORK/rows"
cnt=$((tot-skip))
rate=0; [ $cnt -gt 0 ] && rate=$(awk -v b=$bad -v c=$cnt 'BEGIN{printf "%.2f%%", 100*b/c}')
echo "# summary rows=$tot skipped=$skip ok=$ok mismatch=$bad rate=$rate"
clean_work
