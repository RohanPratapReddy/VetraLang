#!/bin/sh
# Joins the one source of v0.0.1 on ARM64: the parts of the x86-64 stage in their order (without its ELF writer and command line, which are the
# tail of decls.vtra), the ARM64 word bodies of the first stage, and the ARM64 parts of this folder.
set -eu
D=$(cd "$(dirname "$0")" && pwd | sed 's|^\(.*\)/\.dmp/\.scripts/vdk/|\1/vetra/vdk/|')
X=$D/../../x86_64/LINUX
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
cat "$D/parts/a64.vtra" "$D/parts/a64_backend.vtra" >> "$OUT.new"
mv "$OUT.new" "$OUT"
