#!/bin/sh
# run.sh : build the bootstrap compiler from the committed unit and run the suites of tests/stdlib/core (POSIX sh).
# Usage: sh run.sh [suite ...]      default: every suite folder next to this script that has a gen.sh or expect files.
# For each suite: (1) `gen.sh --check` when present: regenerate the expectation files from the independent oracles into a scratch
# folder and compare them with the committed ones; (2) the suite's own selftest when present; (3) vtest.sh on path A (the bootstrap
# compiler). Path B (the interpreter engine) handles the primitive level only and is reported as SKIP(path-b).
# Environment: BOOT_COMPILER (a ready compiler, skips the build), ARENA_MB.
HERE=$(cd "$(dirname "$0")" && pwd)
VETRA=$(cd "$HERE/../../.." && pwd)
export LC_ALL=C
RUN=$(mktemp -d "${TMPDIR:-/tmp}/stdcore.XXXXXX") || exit 99
trap 'rm -rf "$RUN"' EXIT
trap 'exit 130' INT TERM
if [ -z "${BOOT_COMPILER:-}" ]; then
    PRIM=$(sh "$VETRA/bootstrap/primitive/build.sh" release "$RUN/prim") || { echo "run.sh: primitive build failed"; exit 1; }
    "$PRIM" "$VETRA/bootstrap/src/bootstrap_compiler.vtra" -o "$RUN/boot" --arena-mb 24 || { echo "run.sh: compiler build failed"; exit 1; }
    BOOT_COMPILER=$RUN/boot
fi
export BOOT_COMPILER
export VTEST_PATH_A="sh $HERE/build_unit.sh"
unset VTEST_PATH_B
sh "$HERE/doc_census.sh" || fail_pre=1
sh "$VETRA/tests/tools/stamp_check.sh" | tail -1
if [ "$#" -gt 0 ]; then SUITES=$*; else SUITES=$(cd "$HERE" && for d in */; do ls "$d"*.expect > /dev/null 2>&1 && echo "${d%/}"; done); fi
fail=0; ran=0; [ -z "${fail_pre:-}" ] || fail=1
for s in $SUITES; do
    [ -d "$HERE/$s" ] || { echo "no such suite: $s"; fail=1; continue; }
    ran=$((ran + 1))
    echo "== suite $s"
    if [ -f "$HERE/$s/gen.sh" ]; then sh "$HERE/$s/gen.sh" --check || { echo "FAIL $s: expectation files differ from the oracles"; fail=1; }; fi
    if [ -f "$HERE/$s/selftest.sh" ]; then sh "$HERE/$s/selftest.sh" || { echo "FAIL $s: selftest"; fail=1; }; fi
    sh "$VETRA/tests/tools/vtest.sh" "$HERE/$s" || fail=1
done
[ "$ran" -gt 0 ] || { echo "no suite ran"; exit 1; }
[ "$fail" -eq 0 ] && echo "stdlib core: all suites passed" || echo "stdlib core: FAILURES"
exit $fail
