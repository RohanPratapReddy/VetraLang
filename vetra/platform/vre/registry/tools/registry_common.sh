# registry_common.sh : sourced by build_registry.sh and error_registry_check.sh. Sets REGISTRY_TOOL to a built registry_tool (the unit of this folder
# compiled with the bootstrap compiler) and WORK to a scratch directory (removed on exit). Needs HERE (this folder) and VETRA (the tree that holds the tool sources).
# BOOT_COMPILER (an executable bootstrap compiler) is used when set, else REGISTRY_TOOL when set; otherwise the compiler is built from the committed seed.
TOOLVETRA=$(cd "$HERE/../../../.." && pwd)
WORK=$(mktemp -d "${TMPDIR:-/tmp}/errreg.XXXXXX") || exit 99
trap 'rm -rf "$WORK"' EXIT
trap 'exit 130' INT TERM
if [ -z "${REGISTRY_TOOL:-}" ]; then
    if [ -z "${BOOT_COMPILER:-}" ]; then
        PRIM=$(sh "$TOOLVETRA/platform/vdk/seed/build.sh" release "$WORK/prim") || { echo "registry: primitive build failed" >&2; exit 99; }
        "$PRIM" "$TOOLVETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$WORK/boot" --arena-mb 64 || { echo "registry: compiler build failed" >&2; exit 99; }
        BOOT_COMPILER=$WORK/boot
    fi
    export BOOT_COMPILER
    sh "$TOOLVETRA/tests/tools/boot_vpi.sh" "$HERE/registry_tool.vtra" -o "$WORK/registry_tool" --arena-mb 64 --root sc="$TOOLVETRA/std/core" --root bt="$TOOLVETRA/platform/vdk/lib" --root vr="$TOOLVETRA/platform/vre" || { echo "registry: tool build failed" >&2; exit 99; }
    REGISTRY_TOOL=$WORK/registry_tool
fi
