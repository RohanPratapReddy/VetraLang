#!/bin/sh
# 07: the same small programs through pbc for each target. Nothing is run; a line says ok or the first error. Needs the compiler of step 01.
cd "$(dirname "$0")/../../.." || exit 2
OUT=${OUT:-$HOME/.tmp/laptop}; export TMPDIR=${TMPDIR:-$HOME/.tmp}; W=$OUT/portable; mkdir -p "$W"; export VETRA_PTX_DIR=$W
cat > "$W/plain.vtra" <<EOT
\$lang: 6;
\$unsafe \$fn: main(argc: int64, argv: ptr) -> int64 { \$var: ptr a <- \$sys_mmap(4096) as ptr; store_i64(a, 5); \$sys_write(1, "hi\\n", 3); \$ret 0; }
EOT
cat > "$W/threads.vtra" <<EOT
\$lang: 6;
\$import: $(realpath --relative-to="$W" .)/vetra/vdk/vre/vlib/_base/concurrency/execution/par;
\$unsafe \$fn: main(argc: int64, argv: ptr) -> int64 { \$var: ptr a <- \$sys_mmap(4096) as ptr; \$par_for: (x in 0..100) { store_i64(a + x * 8, x); } \$ret 0; }
EOT
for t in x86_64-linux aarch64-linux riscv64-linux x86_64-windows aarch64-windows aarch64-macos x86_64-macos x86_64-freebsd aarch64-freebsd x86_64-openbsd x86_64-netbsd aarch64-android; do
  for p in plain threads; do
    r=$(COMPL=$OUT/compl PBC=$OUT/pbc sh vetra/vdk/tools/vetrac/compile_native.sh --privilege=off --target=$t "$W/$p.vtra" -o "$W/$p.$t" 2>&1 | grep -v "E12475\|E11330\|note:" | head -1 | cut -c1-120)
    printf '%-18s %-8s %s\n' "$t" "$p" "${r:-ok}"
  done
done
