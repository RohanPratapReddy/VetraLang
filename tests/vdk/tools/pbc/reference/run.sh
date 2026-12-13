#!/bin/sh
# Builds every conversion table with the pbc program and checks them with the programs of the host: the assembly rows with clang, the language rows by compiling
# and running them (clang, rustc, javac, java). The format itself is tested by tables.vtra (built with compl, see the comment of that file).
# usage: run.sh <pbc program> <scratch folder> [<mvc program>]      (scratch under /root/.tmp, never /tmp). Exit 0 when every check passed.
PBC=${1:?usage: run.sh <pbc program> <scratch folder>}
S=${2:?usage: run.sh <pbc program> <scratch folder>}
HERE=$(cd "$(dirname "$0")" && pwd)
rm -rf "$S"; mkdir -p "$S/tabs"
"$PBC" tables build "$S/tabs" > /dev/null || { echo "build of the tables failed"; exit 1; }
rc=0
for t in x86_64 x86_32 arm64 arm32 riscv64 riscv32 powerpc32 amdgcn amdgcn_rdna thumb mips32 msp430 avr m68k sparc loongarch64 xtensa hexagon wasm32; do
  "$PBC" tables dump "$S/tabs/$t.vref" > "$S/$t.tsv"
  python3 -I "$HERE/validate_rows.py" "$S/$t.tsv" "$t" > "$S/$t.out" 2>&1 || rc=1
  printf '%s: ' "$t"; tail -1 "$S/$t.out"
done
python3 -I "$HERE/validate_language.py" "$S/tabs" "$PBC tables" "$S/langv" > "$S/lang.out" 2>&1 || rc=1; tail -1 "$S/lang.out"
python3 -I "$HERE/validate_language_float.py" "$S/tabs" "$PBC tables" "$S/langf" > "$S/langf.out" 2>&1 || rc=1; tail -1 "$S/langf.out"
# the hook: riscv32 has no lowering of its own for floating point; with a chip that has the d extension the rows of the table are the lowering (needs mvc as the third word)
if [ -n "${3:-}" ]; then
  "$3" build --target=riscv32 --profile=firmware --build=production --float=scalar --rv32-float=double --emit-vbf -o "$S/f.vbf" "$HERE/riscv32_float.vtra" > /dev/null 2>&1 \
    && "$PBC" emit-asm "$S/f.vbf" --target riscv32 --chip "$HERE/float_chip.chip" -o "$S/f.s" > /dev/null 2>&1 \
    && clang --target=riscv32-unknown-elf -march=rv32imafdc_zicsr_zifencei -mabi=ilp32d -c -x assembler "$S/f.s" -o "$S/f.o" \
    && grep -q "fmul.d ft3, ft0, ft1" "$S/f.s" && grep -q "flt.d t0, ft0, ft1" "$S/f.s" && grep -q "fcvt.d.w ft3, t0" "$S/f.s" \
    && echo "riscv32 float through the table: assembled" || { echo "riscv32 float through the table: FAILED"; rc=1; }
fi
# the routines: split, table and stop (needs mvc)
if [ -n "${3:-}" ]; then
  sh "$HERE/routines.sh" "$PBC" "$3" "$S/routines" ${4:+"$4"} || rc=1
  sh "$HERE/mvc_dev_float_call.sh" "$3" "$S/mvc_dev" || rc=1
  sh "$HERE/soft_float.sh" "$PBC" "$3" "$S/soft_float" || rc=1
fi
exit $rc
