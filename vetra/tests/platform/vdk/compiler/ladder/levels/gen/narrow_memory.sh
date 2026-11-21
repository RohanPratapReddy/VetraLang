#!/bin/sh
# gen/narrow_memory.sh : writes the generated cases of the category narrow_memory (one program per intrinsic, exit status 0 when every check holds). A load is
# checked for several byte patterns and unaligned offsets against the value that shell arithmetic extracts (zero or sign extended); a store is checked by
# reading the whole 64 bit slot back and comparing it with the slot that shell arithmetic computes (the bytes outside the width keep a sentinel). REGEN_CHECK=1
# verifies the committed files.
HERE=$(cd "$(dirname "$0")" && pwd)
export LC_ALL=C
DEST=$HERE/../cases/narrow_memory
if [ -n "${REGEN_CHECK:-}" ]; then
    OUT=$(mktemp -d "${TMPDIR:-/tmp}/narrow_memory.XXXXXX") || exit 99
    trap 'rm -rf "$OUT"' EXIT
else
    OUT=$DEST
fi
PATTERNS="0 1 -1 255 128 32768 2147483648 -2147483648 81985529216486895 -81985529216486896 9223372036854775807 -9223372036854775807"
OFFSETS="0 1 3 5"
head_() { printf '$lang: 3;\n$buf[uint8:64] cell;\n$fn:"main"() -> int64 {\n    $var: ptr p <- cell;\n'; }
for spec in load_u16:2:u load_u32:4:u load_i8:1:s load_i16:2:s load_i32:4:s; do
    op=${spec%%:*}; rest=${spec#*:}; bytes=${rest%%:*}; sign=${rest#*:}
    bits=$((bytes * 8)); mask=$(( (1 << bits) - 1 )); half=$(( 1 << (bits - 1) )); full=$(( 1 << bits ))
    { head_
      n=0
      for off in $OFFSETS; do for x in $PATTERNS; do
          n=$((n + 1))
          # bytes of x at the offset (the bytes past the 8 byte slot are zero); the logical shift is emulated by masking after the arithmetic one
          avail=$(( (8 - off) * 8 )); lim=$mask; [ "$avail" -lt "$bits" ] && lim=$(( (1 << avail) - 1 ))
          v=$(( (x >> (8 * off)) & lim ))
          if [ "$sign" = s ] && [ "$v" -ge "$half" ]; then v=$((v - full)); fi
          printf '    store_i64(p, %d);\n' "$x"
          [ "$off" -ge 1 ] && [ "$off" -le 7 ] || true
          printf '    $if (%s(p + %d) != %d) { $ret %d; }\n' "$op" "$off" "$v" "$n"
          # a second read of the same bytes through the 64 bit load keeps the slot unchanged
          printf '    $if (load_i64(p) != %d) { $ret %d; }\n' "$x" "$n"
      done; done
      printf '    $ret 0;\n}\n'
    } > "$OUT/generated_$op.vtra"
done
for spec in store_u16:2 store_u32:4; do
    op=${spec%%:*}; bytes=${spec#*:}
    bits=$((bytes * 8)); mask=$(( (1 << bits) - 1 ))
    { head_
      n=0
      for off in $OFFSETS; do for x in $PATTERNS; do
          n=$((n + 1))
          new=$(( (-1 & ~(mask << (8 * off))) | ((x & mask) << (8 * off)) ))
          printf '    store_i64(p, -1);\n    %s(p + %d, %d);\n' "$op" "$off" "$x"
          printf '    $if (load_i64(p) != %d) { $ret %d; }\n' "$new" "$n"
      done; done
      printf '    $ret 0;\n}\n'
    } > "$OUT/generated_$op.vtra"
done
if [ -n "${REGEN_CHECK:-}" ]; then
    bad=0
    for f in "$OUT"/*; do cmp -s "$f" "$DEST/$(basename "$f")" || { echo "FAIL narrow_memory/$(basename "$f"): differs from the generator"; bad=1; }; done
    exit $bad
fi
