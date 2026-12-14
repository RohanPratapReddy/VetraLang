#!/bin/sh
# The Zcb compression of pbc's assembler against clang (LLVM 21): the same source assembled by both, the code of both compared byte for byte.
# Written, not run. Usage: sh zcb_compare.sh PBC [CLANG]   (TMPDIR must name a scratch folder)
# The flags value 1048577 is the C bit (1) with the Zcb switch (bit 20); clang is told the extensions by -march.
set -u
PBC=${1:?usage: zcb_compare.sh PBC [CLANG]}
CLANG=${2:-clang}
W=$(mktemp -d "${TMPDIR:?set TMPDIR to a scratch folder}/zcb.XXXXXX")
trap 'rm -rf "$W"' EXIT
failed=0
check() {
    name=$1; bits=$2; target=$3; march=$4; mabi=$5
    "$PBC" assemble --target="$target" --flags=1048577 "$W/in.s" -o "$W/ours.o" >"$W/ours.log" 2>&1 || { echo "FAIL $name: pbc: $(head -2 "$W/ours.log")"; failed=1; return; }
    "$CLANG" --target="${target}-unknown-elf" -march="$march" -mabi="$mabi" -mno-relax -c "$W/in.s" -o "$W/theirs.o" >"$W/theirs.log" 2>&1 || { echo "FAIL $name: clang: $(head -2 "$W/theirs.log")"; failed=1; return; }
    objcopy -O binary --only-section=.text "$W/ours.o" "$W/ours.bin" && objcopy -O binary --only-section=.text "$W/theirs.o" "$W/theirs.bin" || { echo "FAIL $name: no code"; failed=1; return; }
    if cmp -s "$W/ours.bin" "$W/theirs.bin"; then echo "ok   $name"; else echo "FAIL $name: the code differs"; failed=1; fi
}
# forms that have a Zcb short form, and the neighbours that do not (offset too large, register outside x8 to x15, not the same register)
cat > "$W/in.s" <<'ASM'
    .text
    lbu a0, 0(a1)
    lbu a0, 3(a1)
    lbu a0, 4(a1)
    lbu t0, 0(a1)
    lhu a0, 0(a1)
    lhu a0, 2(a1)
    lhu a0, 1(a1)
    lh  a0, 0(a1)
    lh  a0, 2(a1)
    sb  a0, 0(a1)
    sb  a0, 3(a1)
    sb  a0, 4(a1)
    sh  a0, 0(a1)
    sh  a0, 2(a1)
    sh  a0, 4(a1)
    andi a0, a0, 255
    andi a0, a1, 255
    xori a0, a0, -1
    xori a0, a1, -1
    mul a0, a0, a1
    mul a0, a1, a0
    mul a0, a1, a2
ASM
check "rv64 zcb" 64 riscv64 rv64imac_zcb lp64
check "rv32 zcb" 32 riscv32 rv32imac_zcb ilp32
exit $failed
