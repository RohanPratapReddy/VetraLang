#!/bin/sh
# normalize_batch.sh <target> <rows> <status> <out>
# Classifies the round-trip mismatches of a target by disassembling the compiled bytes and the re-assembled bytes with llvm-mc and comparing the instruction streams
# after removing alignment padding (nop family, trailing int3) and masking branch and call targets. Output: id|variant|class|cause|assembled_hex with
#   class equiv (same instructions: cause padding, relaxation or reloc_type) or mismatch (cause no_disassembler, instructions, relocs).
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/common.sh"; . "$HERE/batch_common.sh"
tgt=$1; rows=$2; status=$3; out=$4
target_setup "$tgt" || exit 2
new_work
: > "$out"
dis() { # dis <hexstring> : normalized instruction stream
  printf '%s\n' "$1" | awk '{ s = ""; for (i = 1; i <= length($0); i += 2) s = s "0x" substr($0, i, 2) " "; print s }' | \
    "$LLVM/llvm-mc" --disassemble -triple="$T_TRIPLE" $T_MCF 2>/dev/null | \
    awk '/^[ \t]*\./ { next } /warning|error|invalid/ { print "BAD"; next } { sub(/#.*/, ""); gsub(/[ \t]+/, " "); sub(/^ /, ""); sub(/ $/, ""); if ($0 == "") next
      if ($0 ~ /^(nop|xchg %ax, %ax|data16|cs nop|ds nop|nopw|nopl|fnop|c\.nop|mov r[0-9]+, r[0-9]+$|ori r0, r0, 0|trap$)/ && $0 ~ /^(nop|xchg %ax, %ax|data16|cs nop|ds nop|nopw|nopl|fnop|c\.nop|ori r0, r0, 0)/) next
      if ($0 ~ /^(j[a-z]+|b[a-z.]*|call[a-z]*|cb[a-z]*|tb[a-z]*|loop[a-z]*|bl[a-z]*|br[a-z]*|jal[a-z]*|c\.j[a-z]*|c\.b[a-z]*|beq|bne|j) /) gsub(/0x[0-9a-f]+|[0-9]+(f|b)?$/, "T")
      gsub(/-?[0-9a-fx]+\(%rip\)/, "T(%rip)"); gsub(/\[rip[^]]*\]/, "[rip+T]")
      if ($0 ~ /^(adrp|adr|ldr|ldrsw|prfm) / && $0 ~ /, 0x[0-9a-f]+$/) sub(/0x[0-9a-f]+$/, "T")
      print }' | awk '{ l[NR] = $0 } END { n = NR; while (n > 0 && l[n] ~ /^(int3|ud2|illegal|trap|unimp)/ && n > 1 && l[n-1] ~ /^(ret|retq|jmp|b |br |blr|ret)/) n--; for (i = 1; i <= n; i++) print l[i] }'
}
case $T_FMT in wasm|ptx|spirv) nodis=1;; esac
grep -v '|ok|' "$status" | while IFS='|' read -r id var st detail ah arel; do
  [ -n "$id" ] || continue
  case $st in assemble|missing) printf '%s|%s|mismatch|%s|\n' "$id" "$var" "$st" >> "$out"; continue;; esac
  hx=$(awk -F'|' -v i="$id" -v v="$var" '$1==i && $3==v {print $5; exit}' "$rows")
  if [ "$nodis" = 1 ]; then printf '%s|%s|mismatch|no_disassembler|\n' "$id" "$var" >> "$out"; continue; fi
  # trailing alignment bytes of the next function that the object listing attributes to this one (jump tables in text are followed by them)
  case $T_ARCH in x86_64|x86_32) hx2=$(printf '%s' "$hx" | awk -v rel="$arel" '{ n = length($0) / 2; for (i = 1; i <= n; i++) b[i] = substr($0, 2 * i - 1, 2); while (n > 1 && (b[n] == "66" || b[n] == "2e" || b[n] == "90" || b[n] == "0f" || b[n] == "1f" || b[n] == "00" || b[n] == "84" || b[n] == "40")) n--; m = split(rel, r, ","); for (i = 1; i <= m; i++) { split(r[i], q, ":"); if (q[1] + 4 > n) { n = length($0) / 2 } } o = ""; for (i = 1; i <= n; i++) o = o b[i]; print o }');; *) hx2=$hx;; esac
  if [ "$st" = bytes ] && [ ${#hx2} -lt ${#hx} ] && [ "${ah#"$hx2"}" != "$ah" ]; then printf '%s|%s|equiv|trailing_padding|%s|%s\n' "$id" "$var" "$hx2" "$arel" >> "$out"; continue; fi
  # constant pool and jump table holes: the compiler resolved a pc-relative field inside the object, the assembler leaves a relocation; equal outside the relocated fields
  if [ "$st" = bytes ] && [ -n "$arel" ]; then
    hz=$(awk -v h="$hx" -v a="$ah" -v rel="$arel" 'BEGIN { n = split(rel, r, ","); for (i = 1; i <= n; i++) { split(r[i], p, ":"); o = p[1] * 2; for (k = 1; k <= 8; k++) { m[o + k] = 1 } }
      if (length(a) < length(h)) { print "no"; exit } for (i = 1; i <= length(h); i++) if (!(i in m) && substr(h, i, 1) != substr(a, i, 1)) { print "no"; exit } print "yes" }')
    if [ "$hz" = yes ]; then printf '%s|%s|equiv|constant_pool_hole|%s|%s\n' "$id" "$var" "$(printf '%s' "$ah" | cut -c1-${#hx})" "$arel" >> "$out"; continue; fi
  fi
  if [ "$st" = relocs ]; then printf '%s|%s|mismatch|reloc_type|\n' "$id" "$var" >> "$out"; continue; fi
  a=$(dis "$hx"); b=$(dis "$ah")
  if [ -z "$a" ] || [ "$a" = BAD ] || printf '%s' "$a" | grep -q '^BAD$'; then printf '%s|%s|mismatch|no_disassembler|\n' "$id" "$var" >> "$out"; continue; fi
  if [ "$a" = "$b" ]; then
    # same stream: padding when the byte lengths of the streams without nops differ in raw form, otherwise relaxation
    case $detail in *) ;; esac
    cause=padding; [ ${#hx} -eq ${#ah} ] && cause=relaxation
    printf '%s|%s|equiv|%s|%s|%s\n' "$id" "$var" "$cause" "$ah" "$arel" >> "$out"
  else printf '%s|%s|mismatch|instructions|\n' "$id" "$var" >> "$out"; fi
done
clean_work
