#!/bin/sh
# tests/platform/vvm/interpreter/determinism/run.sh : layer "determinism" = identical bytes and outputs regardless of directory, umask, environment and address
# space layout: the assembler output, the canonical rewrite, the verifier payload, program output and the fuzz counters.
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/../lib.sh"
t_init determinism
D=$T_DIR
mkdir -p "$D/a" "$D/b"
for name in fib_recursive floor_division file_roundtrip; do
    src=$HERE/../machine/$name.vasm
    ( cd "$D/a" && umask 022 && $ASM "$src" "$D/a/$name.vmar" ) ; ( cd "$D/b" && umask 077 && env -i PATH="$PATH" $ASM "$src" "$D/b/$name.vmar" )
    t_assert_cmp "$name.assemble" "$D/a/$name.vmar" "$D/b/$name.vmar"
    "$VMTOOL" canon "$D/a/$name.vmar" "$D/a/c.vmar"; t_assert_cmp "$name.canon" "$D/a/$name.vmar" "$D/a/c.vmar"
    ( cd "$D/a" && "$VMTOOL" run "$D/a/$name.vmar" ) > "$D/o1" 2>&1
    ( cd "$D/b" && env -i setarch -R "$VMTOOL" run "$D/b/$name.vmar" ) > "$D/o2" 2>&1
    t_assert_cmp "$name.run" "$D/o1" "$D/o2"
    "$VMTOOL" run --trace --max-steps 500 "$D/a/$name.vmar" > /dev/null 2> "$D/t1"
    env -i setarch -R "$VMTOOL" run --trace --max-steps 500 "$D/a/$name.vmar" > /dev/null 2> "$D/t2"
    t_assert_cmp "$name.trace" "$D/t1" "$D/t2"
done
# different arena sizes must not change a program's output (guest addresses are arena relative)
src=$HERE/../machine/mmap_native.vasm; t_asm "$src" "$D/m.vmar"
"$VMTOOL" run --arena-mb 8 --stack-mb 2 "$D/m.vmar" > "$D/r1"; "$VMTOOL" run --arena-mb 200 --stack-mb 50 "$D/m.vmar" > "$D/r2"
t_assert_cmp arena_size "$D/r1" "$D/r2"
t_asm "$HERE/../verifier/reject/exc_depth.vasm" "$D/e.vmar"
"$VMTOOL" verify "$D/e.vmar" > "$D/v1"; env -i setarch -R "$VMTOOL" verify "$D/e.vmar" > "$D/v2"
t_assert_cmp verify_payload "$D/v1" "$D/v2"
t_summary
