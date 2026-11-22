#!/bin/sh
# run.sh : the small gate of std/systems/supervisor_sync.vtra. Builds the bootstrap compiler (or uses BOOT_COMPILER), compiles every test unit of this
# folder and runs it; a unit passes when it exits with status 0. Single thread step tests first, then the real multi thread tests (raw clone threads).
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../../../" && pwd)
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/ssync.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$RUN/prim") || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
rc=0
for u in single_thread real_forms closure_model threads_gate threads_join threads_ring threads_seq threads_ipi threads_lease; do
    sh "$HERE/../../../tools/boot_vpi.sh" "$HERE/$u.vtra" -o "$RUN/$u" --arena-mb 48 --root stdlib="$VETRA/std/systems" --root sc="$VETRA/std/core" --root ts="$HERE" || { echo "FAIL $u: compile"; rc=1; continue; }
    timeout 60 "$RUN/$u"; st=$?
    if [ "$st" -eq 0 ]; then echo "ok   $u"; else echo "FAIL $u: status $st"; rc=1; fi
done
[ "$rc" -eq 0 ] && echo "supervisor_sync: all units passed" || echo "supervisor_sync: FAILURES"
exit $rc
