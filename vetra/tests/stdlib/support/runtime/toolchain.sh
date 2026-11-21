#!/bin/sh
# toolchain.sh : print the path of the bootstrap compiler used by the stdlib suites, building it when needed (POSIX sh + GNU as/ld).
# The compiler is built by the primitive compiler from the committed unit platform/vdk/compiler/unit/compiler.vtra and cached outside the
# repository, keyed by the sha256 of that unit. Environment: VETRA_BTC (a ready compiler, used as is), VETRA_TOOLCHAIN_DIR (cache folder).
# Optional second output: with the argument "interp" the path of the interpreter tool vmtool is printed instead (level 0 programs only).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
what=${1:-compiler}
if [ "$what" = compiler ] && [ -n "${VETRA_BTC:-}" ]; then echo "$VETRA_BTC"; exit 0; fi
unit=$VETRA/platform/vdk/compiler/unit/compiler.vtra
key=$(sha256sum "$unit" | cut -c1-12)
dir=${VETRA_TOOLCHAIN_DIR:-${TMPDIR:-/tmp}/vetra-stdlib-toolchain-$key}
mkdir -p "$dir" || exit 1
if [ ! -x "$dir/primitive" ]; then
    sh "$VETRA/platform/vdk/seed/build.sh" release "$dir/prim" > /dev/null || exit 1
    cp "$dir/prim/primitive_x86_64" "$dir/primitive" || exit 1
fi
if [ "$what" = compiler ]; then
    if [ ! -x "$dir/btc" ]; then
        "$dir/primitive" "$unit" -o "$dir/btc.tmp" --arena-mb 24 || exit 1
        mv "$dir/btc.tmp" "$dir/btc"
    fi
    echo "$dir/btc"
else
    if [ ! -x "$dir/vmtool" ]; then
        cat "$VETRA/platform/vvm/interpreter/unit/vmtool.vtra" "$VETRA/platform/vvm/interpreter/unit/entry.vtra" > "$dir/vmtool_full.vtra" || exit 1
        "$dir/primitive" "$dir/vmtool_full.vtra" -o "$dir/vmtool.tmp" --arena-mb 48 || exit 1
        mv "$dir/vmtool.tmp" "$dir/vmtool"
    fi
    echo "$dir/vmtool"
fi
