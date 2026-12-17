#!/bin/sh
# Joins shared x86_64/LINUX v0.0.1 parts with MACOS OS/Mach-O overrides into vetrac1.vtra.
set -eu
D=$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
L=$D/../LINUX
OUT=${1:-$D/vetrac1.vtra}
: > "$OUT.new"
while read -r p; do
  [ -n "$p" ] || continue
  if [ "$p" = shared_emit ]; then
    cat "$D/parts/macos_os.vtra" >> "$OUT.new"
    printf '\n' >> "$OUT.new"
    cat "$D/parts/shared_emit.vtra" >> "$OUT.new"
  elif [ "$p" = backend ]; then
    sed 's/store_i64(st + 0x1000000 + load_i64(sp + 0), 0x400078 + cpos + load_i64(sp + 8));/mac_patch_str(st, load_i64(sp + 0), cpos, load_i64(sp + 8));/g' \
        "$L/parts/backend.vtra" >> "$OUT.new"
  elif [ "$p" = decls ]; then
    sed -e 's/store_i64(st + 0x1000000 + load_i64(sp + 0), 0x400078 + cpos + load_i64(sp + 8));/mac_patch_str(st, load_i64(sp + 0), cpos, load_i64(sp + 8));/g' \
        -e '/^\$fn: write_elf64(/,/^\$fn: main(/{ /^\$fn: main(/!d; }' \
        "$L/parts/decls.vtra" >> "$OUT.new"
  else
    cat "$L/parts/$p.vtra" >> "$OUT.new"
  fi
done < "$L/parts.list"
for f in mac_emit_sys_open mac_emit_sys_mmap mac_patch_str mac_sha256 write_elf64 x_entry main; do
  [ "$(grep -c "^\$fn: $f(" "$OUT.new")" = 1 ] || { echo "assemble: $f count != 1" >&2; exit 1; }
done
mv "$OUT.new" "$OUT"
