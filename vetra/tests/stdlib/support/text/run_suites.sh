#!/bin/sh
# run_suites.sh [--selftest] SUITE... : build the bootstrap compiler from the committed unit and run the named suites of
# tests/stdlib/<SUITE> (the text modules encoding, hash, strings_format, utilities), POSIX sh.
# For each suite: (1) `gen.sh --check` when present: regenerate the expectation files from the independent oracles into a scratch
# folder and compare them with the committed ones; (2) the suite's own selftest.sh when present; (3) vtest.sh on path A (the bootstrap
# compiler). Path B (the interpreter engine) handles the primitive level only and is reported as SKIP(path-b).
# --selftest runs only step (2) of every suite.
# Environment: BOOT_COMPILER (a ready compiler, skips the build), ARENA_MB.
HERE=$(cd "$(dirname "$0")" && pwd)
STD=$(cd "$HERE/../.." && pwd)
VETRA=$(cd "$HERE/../../../.." && pwd)
export LC_ALL=C
SELFONLY=
if [ "${1:-}" = "--selftest" ]; then SELFONLY=1; shift; fi
[ "$#" -gt 0 ] || { echo "usage: run_suites.sh [--selftest] SUITE..." >&2; exit 2; }
RUN=$(mktemp -d "${TMPDIR:-/tmp}/stdtext.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
trap 'exit 130' INT TERM
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/platform/vdk/seed/build.sh" release "$RUN/prim") || { echo "run_suites.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/platform/vdk/compiler/unit/compiler.vtra" -o "$RUN/boot" --arena-mb 64 || { echo "run_suites.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
fail=0; ran=0
for s in "$@"; do
    [ -d "$STD/$s" ] || { echo "no such suite: $s"; fail=1; continue; }
    ran=$((ran + 1))
    echo "== suite $s"
    if [ -z "$SELFONLY" ] && [ -f "$STD/$s/gen.sh" ]; then sh "$STD/$s/gen.sh" --check || { echo "FAIL $s: expectation files differ from the oracles"; fail=1; }; fi
    if [ -f "$STD/$s/selftest.sh" ]; then sh "$STD/$s/selftest.sh" || { echo "FAIL $s: selftest"; fail=1; }; fi
    [ -n "$SELFONLY" ] || sh "$VETRA/tests/tools/vtest.sh" "$STD/$s" || fail=1
done
[ "$ran" -gt 0 ] || { echo "no suite ran"; exit 1; }
[ "$fail" -eq 0 ] && echo "stdlib $*: all suites passed" || echo "stdlib $*: FAILURES"
exit $fail
