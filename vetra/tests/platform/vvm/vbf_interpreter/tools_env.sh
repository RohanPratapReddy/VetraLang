#!/bin/sh
# tools_env.sh : sourced by run.sh and bench_gate.sh. Builds into $RUN (a scratch directory the caller made, on disk) the tools the tests need: the bootstrap compiler (unless BOOT_COMPILER is set),
# the front end converter (CONVERT), the lowering driver (LOWER) and the executor driver (VBFX). Sets HERE, VETRA, LOWDIR, DD (the dictionary folder).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
LOWDIR=$VETRA/tests/platform/vdk/lowering
DD=$VETRA/platform/vdk/dictionary
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$RUN/prim" | tail -n 1) || { echo "tools_env: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "tools_env: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
# build_unit UNIT OUTPUT [ROOT-NAME=DIR ...] : compile one unit against std/core, platform/vbf, the VDK and the VVM
build_unit() {
    u=$1; o=$2; shift 2
    sh "$VETRA/tests/tools/boot_vpi.sh" "$u" -o "$o" --arena-mb 64 --root sc="$VETRA/std/core" --root vbf="$VETRA/platform/vbf" --root cr="$VETRA/std/crypto" --root vdk="$VETRA/platform/vdk" \
        --root vvm="${VVM_ROOT:-$VETRA/platform/vvm}" --root sm="$VETRA/std/math" --root stdlib="$VETRA/std/core" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support/text" "$@"
}
# build_unit_float UNIT OUTPUT : a root at level six with the float features (the interpreter imports std/math/numerics_float for the float math operations), without the secrets features
build_unit_float() {
    u=$1; o=$2
    t=${u%.vtra}.floatroot.vtra
    sed '1,3s/^\$lang:[ 	]*[0-9]*;[ 	]*$/#/' "$u" > "$t" || return 2
    "$BOOT_COMPILER" "$t" -o "$o" --arena-mb 64 --root sc="$VETRA/std/core" --root vbf="$VETRA/platform/vbf" --root cr="$VETRA/std/crypto" --root vdk="$VETRA/platform/vdk" \
        --root vvm="${VVM_ROOT:-$VETRA/platform/vvm}" --root sm="$VETRA/std/math" --root stdlib="$VETRA/std/core" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support/text" \
        --lang 6 --feat F1.01,F1.02,F1.03,F1.04,F1.05,F1.06,F1.07,F1.08,F1.09,F1.10,F1.11,F1.12,F1.20,F1.21,F1.22,F1.23,F1.24,F1.25,F1.26,F1.30,F1.31,F1.32,F1.33,F1.34,F2.01,F2.02,F2.03,F2.04,F2.05,F2.06,F2.07,F3.01,F3.02,F3.03,F3.04,F3.05,F3.06,F3.07,F5.01,F5.02,F6.01,F6.02,F6.03
    r=$?; rm -f "$t"; return $r
}
sh "$VETRA/tests/platform/vdk/frontend/build_unit.sh" "$VETRA/tests/platform/vdk/frontend/convert_file.vtra" "$RUN/convert_file" || { echo "tools_env: converter build failed"; exit 1; }
sh "$LOWDIR/build_unit.sh" "$LOWDIR/lower_file.vtra" "$RUN/lower_file" || { echo "tools_env: lowering driver build failed"; exit 1; }
build_unit_float "$HERE/vbfx_main.vtra" "$RUN/vbfx" || { echo "tools_env: executor driver build failed"; exit 1; }
# the core driver: the same unit without the lines marked `# float` (no float math module), built without the roots of std/math
grep -v '# float$' "$HERE/vbfx_main.vtra" > "$RUN/vbfx_core_main.vtra"
t=$RUN/vbfx_core_main.floatroot.vtra
sed '1,3s/^\$lang:[ 	]*[0-9]*;[ 	]*$/#/' "$RUN/vbfx_core_main.vtra" > "$t"
"$BOOT_COMPILER" "$t" -o "$RUN/vbfx_core" --arena-mb 64 --root sc="$VETRA/std/core" --root vbf="$VETRA/platform/vbf" --root cr="$VETRA/std/crypto" --root vdk="$VETRA/platform/vdk" \
    --root vvm="${VVM_ROOT:-$VETRA/platform/vvm}" --root bt="$VETRA/platform/vdk/lib" --root tk="$VETRA/tests/stdlib/support/text" \
    --lang 6 --feat F1.01,F1.02,F1.03,F1.04,F1.05,F1.06,F1.07,F1.08,F1.09,F1.10,F1.11,F1.12,F1.20,F1.21,F1.22,F1.23,F1.24,F1.25,F1.26,F1.30,F1.31,F1.32,F1.33,F1.34,F2.01,F2.02,F2.03,F2.04,F2.05,F2.06,F2.07,F3.01,F3.02,F3.03,F3.04,F3.05,F3.06,F3.07,F5.01,F5.02,F6.01,F6.02,F6.03 || { echo "tools_env: core driver build failed"; exit 1; }
rm -f "$t"
CONVERT=$RUN/convert_file; LOWER=$RUN/lower_file; VBFX=$RUN/vbfx; VBFX_CORE=$RUN/vbfx_core
export CONVERT LOWER VBFX VBFX_CORE
export VBFX_DICT_DIR=${VBFX_DICT_DIR:-$DD}
