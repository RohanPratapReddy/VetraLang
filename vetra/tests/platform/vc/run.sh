#!/bin/sh
# run.sh : the small tests of platform/vc/src (format_vectors: three certificates, armor, tampering; chain_vectors: CSR, issuance, VRL, approval, validation walk-through and negative vectors of
# docs/platform/seal/20). Builds the bootstrap compiler from the committed unit unless BOOT_COMPILER names a ready one. Path A only (the interpreter engine handles the primitive level).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/vctest.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
trap 'exit 130' INT TERM
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/bootstrap/primitive/build.sh" release "$RUN/prim") || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/bootstrap/src/bootstrap_compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
sh "$VETRA/tests/tools/vtest.sh" "$HERE"
