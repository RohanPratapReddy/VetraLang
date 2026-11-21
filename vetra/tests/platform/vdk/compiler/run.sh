#!/bin/sh
# tests/platform/vdk/compiler/run.sh : the single bootstrap-compiler test runner (POSIX sh + coreutils + binutils + awk).
# Usage: sh tests/platform/vdk/compiler/run.sh [layer ...]     (default: every tests/platform/vdk/compiler/*/run.sh, in name order)
# Same protocol as tests/platform/vdk/seed/run.sh: builds the release/debug/selftest primitive compiler into a private temp dir unless
# PRIMITIVE, PRIMITIVE_DEBUG and PRIMITIVE_SELFTEST are preset (a preset one is kept, the others are built), exports them and TMPDIR
# (a private scratch dir removed on exit), runs each layer's run.sh and prints one summary line.
# Exit 0 only if every layer exited 0 and at least one layer ran.
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../.." && pwd)
BUILD=$ROOT/platform/vdk/seed/build.sh

base_tmp=${TMPDIR:-/tmp}
mkdir -p "$base_tmp" || exit 99
RUN_DIR=$(mktemp -d "$base_tmp/bootstrap-compiler-tests.XXXXXX") || exit 99
trap 'rm -rf "$RUN_DIR"' EXIT
trap 'exit 130' INT TERM
TMPDIR=$RUN_DIR/tmp
mkdir -p "$TMPDIR"
export TMPDIR

[ -f "$BUILD" ] || { echo "run.sh: build.sh not found at $BUILD" >&2; exit 99; }
if [ -z "${PRIMITIVE:-}" ]; then
    PRIMITIVE=$(sh "$BUILD" release "$RUN_DIR/build") || { echo "run.sh: release build FAILED" >&2; exit 1; }
fi
if [ -z "${PRIMITIVE_DEBUG:-}" ]; then
    PRIMITIVE_DEBUG=$(sh "$BUILD" debug "$RUN_DIR/build") || { echo "run.sh: debug build FAILED" >&2; exit 1; }
fi
if [ -z "${PRIMITIVE_SELFTEST:-}" ]; then
    PRIMITIVE_SELFTEST=$(sh "$BUILD" selftest "$RUN_DIR/build") || { echo "run.sh: selftest build FAILED" >&2; exit 1; }
fi
export PRIMITIVE PRIMITIVE_DEBUG PRIMITIVE_SELFTEST

if [ "$#" -gt 0 ]; then
    LAYERS=$*
else
    LAYERS=$(cd "$HERE" && find . -mindepth 2 -name run.sh | sed 's|^\./||; s|/run\.sh$||' | LC_ALL=C sort | awk '{ for (i = 1; i <= n; i++) if (index($0, d[i] "/") == 1) next; d[++n] = $0; print }')
fi

ran=0
failed=""
for l in $LAYERS; do
    script=$HERE/$l/run.sh
    if [ ! -f "$script" ]; then echo "run.sh: no such layer: $l" >&2; failed="$failed $l"; continue; fi
    ran=$((ran + 1))
    echo "== layer $l"
    if ! sh "$script"; then failed="$failed $l"; fi
done

echo "----"
if [ "$ran" -eq 0 ]; then echo "SUMMARY: no layer ran"; exit 1; fi
if [ -n "$failed" ]; then echo "SUMMARY: $ran layer(s) run, FAILED:$failed"; exit 1; fi
echo "SUMMARY: $ran layer(s) run, all passed"
exit 0
