#!/bin/sh
# run.sh : build the bootstrap compiler, compile check.vtra against std/core and platform/vbf and run it in this folder (the fixtures are read from here).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/vbftest.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/bootstrap/primitive/build.sh" release "$RUN/prim") || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/bootstrap/src/bootstrap_compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot; export BOOT_COMPILER
fi
sh "$HERE/../../tools/boot_vpi.sh" "$HERE/check.vtra" -o "$RUN/check" --arena-mb 64 --root sc="$VETRA/std/core/src" --root vbf="$VETRA/platform/vbf/src" --root bt="$VETRA/bootstrap/lib" --root tk="$VETRA/tests/stdlib/support_text" || { echo "run.sh: build failed"; exit 1; }
cd "$HERE" && "$RUN/check" < /dev/null || exit 1
sh "$HERE/../../tools/boot_vpi.sh" "$HERE/check_version.vtra" -o "$RUN/check_version" --arena-mb 64 --root sc="$VETRA/std/core/src" --root vbf="$VETRA/platform/vbf/src" --root bt="$VETRA/bootstrap/lib" --root tk="$VETRA/tests/stdlib/support_text" || { echo "run.sh: version build failed"; exit 1; }
"$RUN/check_version" < /dev/null || exit 1
sh "$HERE/../../tools/boot_vpi.sh" "$HERE/check_fill.vtra" -o "$RUN/check_fill" --arena-mb 64 --root sc="$VETRA/std/core/src" --root vbf="$VETRA/platform/vbf/src" --root bt="$VETRA/bootstrap/lib" --root tk="$VETRA/tests/stdlib/support_text" || { echo "run.sh: fill build failed"; exit 1; }
"$RUN/check_fill" < /dev/null
sh "$HERE/../../tools/boot_vpi.sh" "$HERE/check_rigorous.vtra" -o "$RUN/check_rigorous" --arena-mb 64 --root sc="$VETRA/std/core/src" --root vbf="$VETRA/platform/vbf/src" --root bt="$VETRA/bootstrap/lib" --root tk="$VETRA/tests/stdlib/support_text" || { echo "run.sh: rigorous build failed"; exit 1; }
(cd "$HERE" && "$RUN/check_rigorous" < /dev/null) > "$RUN/rig.out" || { cat "$RUN/rig.out"; exit 1; }
grep -c '^ok ' "$RUN/rig.out" | sed 's/^/rigorous ok: /'
# mutation check: a wrong expected checksum must make the rigorous harness fail
sed 's/^\(\$fn:"main"() -> int64 {\)$/\1/; s/var: uint64 want <- [0-9]*;/var: uint64 want <- 1;/' "$HERE/check_rigorous.vtra" > "$RUN/mut.vtra"
sh "$HERE/../../tools/boot_vpi.sh" "$RUN/mut.vtra" -o "$RUN/mut" --arena-mb 64 --root sc="$VETRA/std/core/src" --root vbf="$VETRA/platform/vbf/src" --root bt="$VETRA/bootstrap/lib" --root tk="$VETRA/tests/stdlib/support_text" || { echo "run.sh: mutant build failed"; exit 1; }
if (cd "$HERE" && "$RUN/mut" < /dev/null > /dev/null); then echo "FAIL mutant passed"; exit 1; else echo "ok mutant rejected"; fi
