#!/bin/sh
# Joins shared x86_64/LINUX v0.0.1 front end + aarch64/LINUX A64 emitter with OPENBSD AArch64 OS/ELF overrides into vetrac1.vtra.
set -eu
D=$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
X=$D/../../x86_64/LINUX
AL=$D/../LINUX
OUT=${1:?usage: assemble.sh output}
: > "$OUT.new"
while read -r p; do
  [ -n "$p" ] || continue
  if [ "$p" = decls ]; then
    sed '/^\$fn: write_elf64(/,$d' "$X/parts/$p.vtra" >> "$OUT.new"
  else
    cat "$X/parts/$p.vtra" >> "$OUT.new"
  fi
done < "$X/parts.list"
cat "$D/../../../v_0_0_0/x86_64/LINUX/parts/wtab_targets.vtra" >> "$OUT.new"
printf '\n' >> "$OUT.new"
sed '/^# --- the system words/,/^# --- places filled in later ---/{ /^# --- places filled in later ---/!d; }' "$AL/parts/a64.vtra" >> "$OUT.new"
printf '\n' >> "$OUT.new"
cat "$D/parts/bsd_os.vtra" >> "$OUT.new"
printf '\n' >> "$OUT.new"
sed -e 's/0x400078 + tgt/bsd_code_vaddr() + tgt/g' \
    -e 's/0x400078 + cpos/bsd_rodata_vaddr(cpos)/g' \
    -e '/^\$fn: write_elf64(/,/^\$fn: a64_compile_source(/{ /^\$fn: a64_compile_source(/!d; }' \
    "$AL/parts/a64_backend.vtra" >> "$OUT.new"
for f in a64_sys_openat a64_sys_io a64_sys_mmap a64_entry_args bsd_code_vaddr bsd_rodata_vaddr write_elf64 a64_lower_vbf main; do
  [ "$(grep -c "^\$fn: $f(" "$OUT.new")" = 1 ] || { echo "assemble: $f count != 1" >&2; exit 1; }
done
mv "$OUT.new" "$OUT"
