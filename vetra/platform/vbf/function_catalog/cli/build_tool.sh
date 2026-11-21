# build_tool.sh : defines build_tool UNIT OUT WORKDIR, which builds a driver of this folder with the bootstrap compiler (sourced by build_index.sh and identify.sh).
build_tool() {
    _V=$VETRA
    if [ -z "${BOOT_COMPILER:-}" ]; then
        _P=$(sh "$_V/platform/vdk/seed/build.sh" release "$3/prim") || return 1
        "$_P" "$_V/platform/vdk/compiler/unit/compiler.vtra" -o "$3/boot" --arena-mb 64 || return 1
        BOOT_COMPILER=$3/boot; export BOOT_COMPILER
    fi
    sh "$_V/tests/tools/boot_vpi.sh" "$1" -o "$2" --arena-mb 64 --root sc="$_V/std/core" --root vbf="$_V/platform/vbf" --root vdk="$_V/platform/vdk" --root bt="$_V/platform/vdk/lib"
}
